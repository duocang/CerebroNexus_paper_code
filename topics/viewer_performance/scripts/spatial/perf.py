"""Viewer speed: how long the main things take in one or more revisions of CerebroNexus.

    python topics/viewer_performance/scripts/spatial/perf.py --cerebro-repo DIR --data DIR --ref REF              # one revision
    python topics/viewer_performance/scripts/spatial/perf.py --cerebro-repo DIR --data DIR --versions A B         # a comparison

Every round starts a Viewer of each version (taking turns, so each meets the same state of the machine), opens a
fresh Chrome page on it and times the scenarios below. The first round of each version is a warm-up and is not
counted. The table has the median of the other rounds; with more than one version it also gives the change against
the first. The numbers of every round are written to a CSV file (--out) for plot.R. No statistics are tested: look
at the rounds (--show-rounds) before believing a small change, and do not compare numbers of different runs closer
than the machine's own drift (it moved 7 s to 15 s once when another job was running).

Needs: Python with `playwright`, Chrome, R with `pkgload` and the packages of CerebroNexus, a CerebroNexus git
checkout (--cerebro-repo or CEREBRONEXUS_REPO, required) and the prepared datasets (--data or CNX_LARGE_EXAMPLES,
required; see README.md). Close other work
first: a busy machine moves every number.
"""
import argparse, json, os, re, shutil, socket, statistics, subprocess, sys, tempfile, time
SHARED = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "_shared"))
sys.path.insert(0, SHARED)
import revision    # unified revision resolution + isolated <sha12> R library installation
import runrecord   # machine facts, idle gate and manifest.tsv shared by the measurement topics
from playwright.sync_api import sync_playwright, TimeoutError as PlaywrightTimeout

# dataset -> (file below --data, scenarios it takes part in)
DATASETS = {
    "1m":    ("1m/prepared/cerebro_mouse_brain_1m.crb",          ["load", "overview", "linked"]),
    "cosmx": ("cosmx/prepared/cerebro_cosmx_nsclc.crb",          ["load", "overview", "linked", "grid", "scaling", "zoom", "enlarge"]),
    "allen": ("allen/prepared/cerebro_allen_merfish.crb",        ["load", "overview", "linked", "grid", "scaling", "zoom", "enlarge"]),
    "eae":   ("eae/prepared/cerebro_kukanja_eae.crb",            ["load", "overview", "linked", "grid", "scaling", "zoom", "enlarge"]),
}
SCENARIOS = {
    "load":    "page loaded: the Viewer opened on the dataset until its pages are listed (ms)",
    "overview": "Projection tab: click until the first points are drawn (ms)",
    "linked":  "Linked views: click until it is ready (ms)",
    "grid":    "Spatial: click until the first panel / the panels on screen are drawn (ms)",
    "scaling": "Spatial grid, on the page that drew all sections: switch to 1, 4, 16 sections and back to all (cached) until the panels on screen are drawn (ms), grid_n<N> and grid_all",
    "zoom":    "Spatial grid: longest frame gap while one panel is zoomed with the wheel (the others follow when Sync zoom is on) (ms)",
    "enlarge": "Spatial grid: longest frame gap while one panel is enlarged / restored (ms)",
}
# metrics whose values are not times: name prefix -> unit
UNITS = {"mem_": "MiB", "sections": "n"}
SCALING_STEPS = (1, 4, 16)   # the numbers of sections shown, then all of them

# ---- Chrome-side scripts ---------------------------------------------------------------------------------------
POINTS = """(tab) => { const root = document.querySelector('#shiny-tab-' + tab); if (!root) return [0, 0, 0];
  const panes = [...root.querySelectorAll('.cv-pane:not(.cv-hidden)')];
  const drawn = p => { const c = p.querySelector('canvas[data-point-count]'); return !!c && c.style.display !== 'none' && Number(c.dataset.pointCount) > 0 && !p.classList.contains('cv-pane-pending'); };
  const onScreen = panes.filter(p => { const r = p.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight && r.width > 0; });
  return [panes.filter(drawn).length, onScreen.length, onScreen.filter(drawn).length]; }"""
PANES = """() => document.querySelectorAll('#shiny-tab-spatial .cv-pane:not(.cv-hidden)').length"""
SECTIONS = """() => { const el = document.getElementById('spatial_projection_sections'); const s = el && el.selectize;
  return s ? Object.keys(s.options) : []; }"""
SET_SECTIONS = """(n) => { const s = document.getElementById('spatial_projection_sections').selectize;
  const all = Object.keys(s.options); s.setValue(all.slice(0, n)); return all.length; }"""
FRAMES = """async ([action, ms]) => {
  const frames = []; let stop = false;
  const tick = t => { frames.push(t); if (!stop) requestAnimationFrame(tick); };
  requestAnimationFrame(tick);
  await new Promise(r => requestAnimationFrame(r));
  (new Function(action))();
  await new Promise(r => setTimeout(r, ms));
  stop = true;
  let worst = 0; for (let i = 1; i < frames.length; i++) worst = Math.max(worst, frames[i] - frames[i - 1]);
  return Math.round(worst); }"""


def frames_during(page, act, ms):
    """The longest gap between two animation frames (ms) while `act()` (a Playwright call) runs and for `ms` after it."""
    page.evaluate("""() => { window.__f = []; window.__stop = false;
        const tick = t => { window.__f.push(t); if (!window.__stop) requestAnimationFrame(tick); }; requestAnimationFrame(tick); }""")
    page.wait_for_timeout(100)
    act()
    page.wait_for_timeout(ms)
    return page.evaluate("""() => { window.__stop = true; let w = 0; const f = window.__f;
        for (let i = 1; i < f.length; i++) w = Math.max(w, f[i] - f[i - 1]); return Math.round(w); }""")


class Memory:
    """Peak resident memory (MiB) of the R server tree and of the Chrome processes of one session, sampled in a thread."""
    def __init__(self, server_pid):
        import threading
        import psutil
        self.ps, self.pid, self.peak = psutil, server_pid, {"server": 0.0, "chrome": 0.0}
        self.before = self.chrome_pids()
        self.stop_flag = threading.Event()
        self.thread = threading.Thread(target=self.run, daemon=True)
        self.thread.start()

    def chrome_pids(self):
        out = set()
        for q in self.ps.process_iter(["pid", "name", "cmdline"]):
            try:
                if (q.info["name"] or "").lower().startswith("chrome") and "playwright_chromiumdev_profile" in " ".join(q.info["cmdline"] or []):
                    out.add(q.info["pid"])
            except Exception:
                pass
        return out

    def rss(self, pids):
        total = 0
        for pid in pids:
            try:
                total += self.ps.Process(pid).memory_info().rss
            except Exception:
                pass
        return total / 2**20

    def run(self):
        while not self.stop_flag.is_set():
            try:
                server = {self.pid}
                server.update(c.pid for c in self.ps.Process(self.pid).children(recursive=True))
            except Exception:
                server = set()
            chrome = self.chrome_pids() - self.before
            self.peak["server"] = max(self.peak["server"], self.rss(server))
            self.peak["chrome"] = max(self.peak["chrome"], self.rss(chrome))
            self.stop_flag.wait(0.5)

    def stop(self):
        self.stop_flag.set()
        self.thread.join(2)
        return {"mem_server": self.peak["server"], "mem_chrome": self.peak["chrome"]}


def version_of(src):
    for line in open(os.path.join(src, "DESCRIPTION"), encoding="utf-8"):
        if line.startswith("Version:"):
            return line.split(":", 1)[1].strip()
    return "?"


def free_port():
    s = socket.socket(); s.bind(("127.0.0.1", 0)); port = s.getsockname()[1]; s.close(); return port


class Viewer:
    """One Viewer process, from an isolated installed <sha12> R library, with runtime version/SHA assertion."""
    def __init__(self, cnx_info, crb, work, rscript):
        self.port = free_port()
        cache = os.path.join(work, "rcache")
        os.makedirs(cache, exist_ok=True)
        rev_r = os.path.join(SHARED, "revision.R").replace("\\", "/")
        lib_p = cnx_info["lib"].replace("\\", "/")
        code = (
            ".libPaths(c('%s', .libPaths())); "
            "source('%s'); "
            "assert_cerebronexus('%s', '%s'); "
            "app <- CerebroNexus::launchCerebro(mode = 'closed', crb_file_to_load = c('Dataset' = '%s')); "
            "shiny::runApp(app, host = '127.0.0.1', port = %d, launch.browser = FALSE)"
            % (lib_p, rev_r, cnx_info["sha"], cnx_info["version"], crb.replace("\\", "/"), self.port)
        )
        self.log = open(os.path.join(work, "viewer.log"), "w", encoding="utf-8", errors="replace")
        env = dict(os.environ, R_USER_CACHE_DIR=cache, R_LIBS=cnx_info["lib"],
                   CNX_EXPECTED_SHA=cnx_info["sha"], CNX_EXPECTED_VERSION=cnx_info["version"])
        self.proc = subprocess.Popen([rscript, "--vanilla", "-e", code], stdout=self.log, stderr=subprocess.STDOUT, env=env)
        for _ in range(900):
            try:
                socket.create_connection(("127.0.0.1", self.port), 0.2).close(); return
            except OSError:
                if self.proc.poll() is not None:
                    raise RuntimeError("the Viewer stopped: see " + self.log.name)
                time.sleep(0.2)
        raise RuntimeError("the Viewer did not start")

    def last_error(self):
        self.log.flush()
        lines = [l.strip() for l in open(self.log.name, errors="replace") if l.strip()]
        bad = [l for l in lines if l.startswith("Error") or "error" in l.lower()]
        return (bad or lines or ["no output"])[-1][:140]

    def stop(self):
        subprocess.run(["taskkill", "/PID", str(self.proc.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) \
            if os.name == "nt" else self.proc.kill()
        self.log.close()


def wait(page, viewer, expr, arg=None, timeout=600000):
    """Wait for `expr` in the page; fails at once when the Viewer process dies (its log says why)."""
    end = time.time() + timeout / 1000
    while True:
        if viewer.proc.poll() is not None:
            raise RuntimeError("the Viewer stopped: " + viewer.last_error())
        try:
            page.wait_for_function(expr, arg=arg, timeout=1000, polling=50)
            return
        except PlaywrightTimeout:
            if time.time() > end:
                raise


def measure(browser, viewer, scenarios, failures, renderer="default"):
    """The scenarios on a fresh page; a dict name -> ms (missing when it does not apply or failed; a failure adds its
    name to `failures`)."""
    out = {}
    page = browser.new_page(viewport={"width": 1600, "height": 1000})
    if renderer == "webgl2":   # the Viewer draws through WebGPU when the page has it: take it away
        page.add_init_script("Object.defineProperty(navigator, 'gpu', {get: () => undefined});")
    t0 = time.time()
    page.goto("http://127.0.0.1:%d/" % viewer.port, timeout=600000)
    wait(page, viewer, "window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()")
    wait(page, viewer, "document.querySelector('a[data-value=\"overview\"]') !== null")
    out["load"] = (time.time() - t0) * 1000
    page.wait_for_timeout(3000)

    def timed(name, tab, ready):
        if name not in scenarios:
            return
        try:
            tab_link = page.locator('a[data-value="%s"]' % tab)
            if tab_link.count() == 0:
                return
            t = time.time()
            tab_link.evaluate("a => a.click()")
            wait(page, viewer, ready, timeout=120000)
            out[name] = (time.time() - t) * 1000
        except Exception as error:
            failures.append(name)
            print("   %s failed: %s" % (name, str(error).splitlines()[0][:100]), flush=True)

    timed("overview", "overview", "() => document.querySelector('#shiny-tab-overview canvas[data-point-count]') !== null && Number(document.querySelector('#shiny-tab-overview canvas[data-point-count]').dataset.pointCount) > 0")
    timed("linked", "coordinated_views", "() => window.cerebroLinkedViewsState && window.cerebroLinkedViewsState.ready()")
    if "grid" in scenarios and page.locator('a[data-value="spatial"]').count():
        try:
            t = time.time()
            page.locator('a[data-value="spatial"]').evaluate("a => a.click()")
            first = None
            deadline = time.time() + 120
            while time.time() < deadline:
                drawn, shown, shown_drawn = page.evaluate(POINTS, "spatial")
                if drawn and first is None:
                    first = (time.time() - t) * 1000
                if shown and shown_drawn >= shown:
                    out["grid_first"] = first
                    out["grid_screen"] = (time.time() - t) * 1000
                    break
                page.wait_for_timeout(50)
        except Exception as error:
            failures.append("grid")
            print("   grid failed: %s" % str(error).splitlines()[0][:100], flush=True)
    if "scaling" in scenarios and "grid_screen" in out:
        try:
            total = len(page.evaluate(SECTIONS))
            out["sections_total"] = total   # how many sections "all" is on this dataset
            for n in [k for k in SCALING_STEPS if k < total] + [total]:
                t = time.time()
                page.evaluate(SET_SECTIONS, n)
                end = time.time() + 120
                while time.time() < end:
                    panes = page.evaluate(PANES)
                    drawn, shown, shown_drawn = page.evaluate(POINTS, "spatial")
                    if panes == n and shown and shown_drawn >= shown:
                        out["grid_all" if n == total else "grid_n%d" % n] = (time.time() - t) * 1000
                        break
                    page.wait_for_timeout(50)
                page.wait_for_timeout(1500)
        except Exception as error:
            failures.append("scaling")
            print("   scaling failed: %s" % str(error).splitlines()[0][:100], flush=True)
    if "zoom" in scenarios and "grid_screen" in out:
        try:
            box = page.locator('#shiny-tab-spatial .cv-pane:not(.cv-hidden) canvas[data-point-count]').first.bounding_box()
            page.mouse.move(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
            out["zoom"] = frames_during(page, lambda: page.mouse.wheel(0, -600), 1500)
        except Exception as error:
            failures.append("zoom")
            print("   zoom failed: %s" % str(error).splitlines()[0][:100], flush=True)
    if ("enlarge" in scenarios and "grid_screen" in out
            and page.evaluate("document.querySelectorAll('#shiny-tab-spatial .cv-pane:not(.cv-hidden) .cv-focus-btn').length") > 1):
        try:
            page.wait_for_timeout(3000)
            enlarge = "document.querySelectorAll('#shiny-tab-spatial .cv-pane:not(.cv-hidden) .cv-focus-btn')[1].click()"
            restore = "document.querySelector('#shiny-tab-spatial .cv-pane.cv-focus-primary .cv-focus-btn').click()"
            out["enlarge"] = page.evaluate(FRAMES, [enlarge, 2500])
            page.wait_for_timeout(1500)
            out["restore"] = page.evaluate(FRAMES, [restore, 2500])
        except Exception as error:
            failures.append("enlarge")
            print("   enlarge failed: %s" % str(error).splitlines()[0][:100], flush=True)
    page.close()
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", default=os.environ.get("CNX_LARGE_EXAMPLES"), help="folder with 1m/, cosmx/, allen/, eae/ (or CNX_LARGE_EXAMPLES); required")
    ap.add_argument("--baseline-data", default=None, help="data folder prepared with the first (baseline) revision; required with two or more --versions")
    ap.add_argument("--ref", default=None, help="single git revision to measure (when --versions is not passed)")
    ap.add_argument("--versions", nargs="+", default=None, help="git revisions to measure side by side, e.g. 8.4.10 8.5.7")
    ap.add_argument("--allow-dirty", action="store_true", help="allow measuring committed HEAD when branch worktree has uncommitted edits")
    ap.add_argument("--cerebro-repo", default=os.environ.get("CEREBRONEXUS_REPO"), help="CerebroNexus checkout (or CEREBRONEXUS_REPO); required")
    ap.add_argument("--datasets", default="allen,cosmx,1m", help="comma list of: " + ", ".join(DATASETS))
    ap.add_argument("--rounds", type=int, default=5, help="measured rounds after one warm-up round (5: with fewer no outcome can reach p <= 0.05)")
    ap.add_argument("--out", help="run folder (default: results/spatial/<YYYYMMDD-HHMMSS>_<versions>/): raw.tsv, manifest.tsv, summary.md")
    ap.add_argument("--work", default=os.environ.get("PERF_WORK", os.path.join(tempfile.gettempdir(), "viewer-perf")))
    ap.add_argument("--rscript", default=shutil.which("Rscript") or "Rscript")
    ap.add_argument("--chrome-args", default="", help='e.g. "--use-adapter-luid=0,84313" for the second GPU')
    ap.add_argument("--renderer", choices=["default", "webgl2", "both"], default="default",
                    help="default: the page uses WebGPU when Chrome has an adapter; webgl2: WebGPU is taken away from the page; both: every revision is measured with each")
    ap.add_argument("--show-rounds", action="store_true")
    args = ap.parse_args()
    if not args.data:
        sys.exit("--data (or CNX_LARGE_EXAMPLES) is required")
    if not args.cerebro_repo:
        sys.exit("--cerebro-repo (or CEREBRONEXUS_REPO) is required")
    if args.versions and len(args.versions) > 1 and not args.baseline_data:
        # the first (baseline) revision reads the data prepared with it; nothing is assumed
        sys.exit("--versions with two or more revisions needs --baseline-data DIR: the data prepared with the first "
                 "revision (the same folder as --data for a noise run)")
    os.makedirs(args.work, exist_ok=True)
    stamp = time.strftime("%Y%m%d-%H%M%S")
    started = time.strftime("%Y-%m-%d %H:%M:%S")
    repo = os.path.abspath(args.cerebro_repo)
    rbin = os.path.join(os.path.dirname(args.rscript), "R.exe" if os.name == "nt" else "R") if os.path.dirname(args.rscript) else None
    refs = args.versions or ([args.ref] if args.ref else [None])
    found = [revision.install_cerebronexus(ref=r, repo=repo, rbin=rbin, allow_dirty=args.allow_dirty) for r in refs]
    renderers = {"default": [""], "webgl2": ["webgl2"], "both": ["", "webgl2"]}[args.renderer]
    versions = []   # (label, cnx_info, renderer, is_first)
    for k, info in enumerate(found):
        ver, sha = info["version"], info["sha"]
        same_ver = [f for f in found if f["version"] == ver]
        distinct = {f["sha"] for f in same_ver}
        label = ver if len(same_ver) == 1 else ("%s (%s)" % (ver, sha[:7]) if len(distinct) > 1 else "%s@%d" % (ver, sum(1 for f in found[:k + 1] if f["sha"] == sha)))
        for rend in renderers:
            suffix = (" [%s]" % (rend or "default")) if len(renderers) > 1 else (" [webgl2]" if rend else "")
            versions.append((label + suffix, info, rend or "default", k == 0))
            print("%s = %s" % (label + suffix, sha[:9]), flush=True)
    here = os.path.dirname(os.path.abspath(__file__))
    topic = os.path.dirname(os.path.dirname(here))
    any_dirty = any(f["dirty"] for f in found)
    if len(versions) == 1:
        run_slug = "%s_%s_%s%s" % (stamp, found[0]["version"], found[0]["s7"], "_dirty" if any_dirty else "")
    else:
        parts = ["%s-%s" % (re.sub("[^A-Za-z0-9._]+", "-", v[0]).strip("-"), v[1]["s7"]) for v in versions]
        run_slug = "%s_%s%s" % (stamp, "_vs_".join(parts), "_dirty" if any_dirty else "")
    out = args.out or os.path.join(topic, "results", "spatial", run_slug)
    os.makedirs(out, exist_ok=True)

    rows = []      # (dataset, version, round, measure, ms, host_cpu_pct)
    busy, failed, chrome = 0, 0, ""
    try:
        import psutil   # the idle gate reads the CPU load of the whole machine through it
        idle_gate = "psutil"
    except ImportError:
        idle_gate = "unavailable"
        print("warning: psutil is missing, so the machine is not checked for being idle (pip install psutil)", flush=True)
    with sync_playwright() as pw:
        for name in [d for d in args.datasets.split(",") if d]:
            crb_main = os.path.join(args.data, DATASETS[name][0])
            if not os.path.exists(crb_main):
                print("skip %s: %s is missing" % (name, crb_main)); continue
            scenarios = DATASETS[name][1]
            for rnd in range(args.rounds + 1):
                turn = rnd % len(versions)                       # the order rotates, so none is always first
                for label, info, renderer, is_first in versions[turn:] + versions[:turn]:
                    data_root = args.baseline_data if (is_first and args.baseline_data) else args.data
                    crb = os.path.join(data_root, DATASETS[name][0])
                    idle, cpu = runrecord.wait_idle(limit=float(os.environ.get("PERF_IDLE_MAX_S", "600")))    # the whole machine quiet before each session
                    busy += (idle is False) and rnd > 0   # the warm-up round is dropped, so it is not counted
                    viewer = browser = mem = None
                    got, fails = {}, []
                    try:
                        viewer = Viewer(info, crb, args.work, args.rscript)
                        mem = Memory(viewer.proc.pid) if idle_gate == "psutil" else None
                        browser = pw.chromium.launch(channel="chrome", headless=False, args=args.chrome_args.split())
                        chrome = browser.version
                        got = measure(browser, viewer, scenarios, fails, renderer)
                    except Exception as error:
                        print("   %s %s round %d failed: %s" % (name, label, rnd, str(error).splitlines()[0][:120]), flush=True)
                        fails.append("session")
                    finally:
                        if browser:
                            browser.close()
                        if mem:
                            got.update(mem.stop())
                        if viewer:
                            viewer.stop()
                    failed += len(fails) if rnd > 0 else 0
                    print("%s %s %s: %s" % (name, label, "warm-up" if rnd == 0 else "round %d" % rnd,
                                            json.dumps({k: round(v) for k, v in got.items()})), flush=True)
                    if rnd:
                        rows += [(name, label, rnd, k, v, cpu) for k, v in got.items()]

    order = {v[0]: i for i, v in enumerate(versions)}   # rows in the order the revisions were named
    with open(os.path.join(out, "raw.tsv"), "w", encoding="utf-8", newline="\n") as f:
        f.write("round\tscenario\trevision\tmetric\tvalue\tunit\tstatus\thost_cpu_pct\n")
        for d, v, rnd, k, val, cpu in sorted(rows, key=lambda r: (r[2], r[0], order[r[1]], r[3])):
            unit = next((u for pre, u in UNITS.items() if k.startswith(pre)), "ms")
            f.write("%d\t%s\t%s\t%s\t%.1f\t%s\tok\t%s\n" % (rnd, d, v, k, val, unit, "" if cpu is None else "%.1f" % cpu))
    data_files = ["%s=%d" % (n, os.path.getsize(os.path.join(args.data, DATASETS[n][0]))) for n in args.datasets.split(",") if n and os.path.exists(os.path.join(args.data, DATASETS[n][0]))]
    runrecord.write_manifest(os.path.join(out, "manifest.tsv"), dict(
        run_id=os.path.basename(out), contract="viewer-perf-v1", platform=sys.platform, started=started,
        revisions=["%s=%s" % (v[0], v[1]["sha"]) for v in versions], renderer=args.renderer, rounds=args.rounds, warmup_rounds=1,
        datasets=args.datasets, dataset_bytes=data_files, chrome=chrome, chrome_args=args.chrome_args,
        failed_sessions=failed, host_busy_sessions=busy, host_idle_pct=15, idle_gate=idle_gate,
        harness_commit=runrecord.harness_commit(topic), **runrecord.machine()))
    print("\nrun record written to %s" % out)
    compare = os.path.join(here, "compare.R")
    if os.path.exists(compare):   # the rank-sum verdicts and summary.md (R, shared with the other topics)
        subprocess.run([args.rscript, compare, out], check=False)

    results = {}
    for d, v, _, k, ms, _cpu in rows:
        results.setdefault((d, k, v), []).append(ms)
    labels = [v[0] for v in versions]
    order = list(SCENARIOS) + ["grid_first", "grid_screen", "restore"]
    names = sorted({(d, k) for d, k, _ in results},
                   key=lambda dk: (list(DATASETS).index(dk[0]), order.index(dk[1]) if dk[1] in order else 99))
    head = "| dataset | measure | " + " | ".join(l + " (ms)" for l in labels) + (" | change vs " + labels[0] if len(labels) > 1 else "") + " |"
    print("\n" + head)
    print("|" + "---|" * (head.count("|") - 1))
    for d, k in names:
        meds = [statistics.median(results[(d, k, l)]) if (d, k, l) in results else None for l in labels]
        cells = ["%.0f" % m if m else "-" for m in meds]
        change = ""
        if len(labels) > 1:
            change = " | " + " ".join("%+.0f %%" % ((m - meds[0]) / meds[0] * 100) if m and meds[0] and i else "" for i, m in enumerate(meds)).strip()
        print("| %s | %s | %s%s |" % (d, k, " | ".join(cells), change))
        if args.show_rounds:
            print("|  | rounds | %s |%s" % (" | ".join(" ".join("%.0f" % v for v in results.get((d, k, l), [])) for l in labels), " |" if len(labels) > 1 else ""))


if __name__ == "__main__":
    main()
