"""Does the Viewer's drawing API run on a hardware GPU in Chrome, started through Playwright?

The rule and the choice are those of gpu.R: the Viewer draws with WebGPU when Chrome gives it an adapter, else with
WebGL2; Chrome is started headless when that runs on the GPU, else with a window, WebGPU on unless its adapter is a
software one. tool_comparison's timing starts Chrome as setup() decides (once per run, passed on in CNX_CHROME_MODE
and CNX_CHROME_WEBGPU). viewer_performance's spatial suite always opens a window with its own arguments (--headed
checks only that).
Exit 0 and print the way and the renderer; exit 1 when Chrome draws in software or has no WebGL.

    python topics/_shared/gpu_check.py [--headed] [--chrome-args "..."]
"""
import argparse, json, os, re, sys

SOFTWARE = re.compile(r"^none|^unknown$|swiftshader|llvmpipe|lavapipe|softpipe|basic render|software|fallback adapter", re.I)
JS = """async () => { const o = {webgl: 'none', webgpu: 'none'}; const g = document.createElement('canvas').getContext('webgl2');
  if (g) { const x = g.getExtension('WEBGL_debug_renderer_info'); o.webgl = x ? g.getParameter(x.UNMASKED_RENDERER_WEBGL) : g.getParameter(g.RENDERER); }
  if (navigator.gpu) { try { const a = await navigator.gpu.requestAdapter({powerPreference: 'high-performance'});
    if (a) { const i = a.info || {}; const fb = i.isFallbackAdapter === undefined ? a.isFallbackAdapter : i.isFallbackAdapter;
      o.webgpu = [i.vendor, i.architecture, i.description].filter(Boolean).join(' ') + (fb ? ' (fallback adapter)' : '');
      if (!o.webgpu.trim()) o.webgpu = 'unknown'; } } catch (e) {} }
  return JSON.stringify(o); }"""
NO_GPU = ("Chrome has no hardware GPU here (%s). Timings of what the browser draws need one: install the GPU driver; "
          "in WSL or on a Linux desktop Chrome reaches the GPU with a window, so run with a display; a virtual machine "
          "usually has no GPU for Chrome.")
PAGE = "http://127.0.0.1/cnx-gpu-probe"   # a secure origin, answered by Playwright itself (WebGPU needs one)


def chrome_args(webgpu):
    """The GPU arguments of gpu.R's cnx_chrome_gpu_args(), without chromote's own."""
    a = ["--ignore-gpu-blocklist"] + (["--enable-unsafe-webgpu"] if webgpu else [])
    if os.name != "nt":
        a += ["--use-gl=angle", "--use-angle=gl"]
    return a + os.environ.get("PERF_CHROME_ARGS", "").split()


def has_display():
    return os.name == "nt" or bool(os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"))


def probe(headless, args):
    """{webgl, webgpu} of a fresh Chrome started through Playwright, headless or with a window, with `args`."""
    from playwright.sync_api import sync_playwright
    try:
        with sync_playwright() as pw:
            b = pw.chromium.launch(channel="chrome", headless=headless, args=args)
            try:
                page = b.new_page()
                page.route(PAGE, lambda route: route.fulfill(status=200, content_type="text/html",
                                                             body="<!doctype html><title>gpu</title>"))
                page.goto(PAGE)
                return json.loads(page.evaluate(JS))
            finally:
                b.close()
    except Exception as e:
        none = "none (%s)" % str(e).splitlines()[0][:200]
        return {"webgl": none, "webgpu": none}


def software(r):
    return not r or bool(SOFTWARE.search(r))


def effective(p):
    """(api, renderer) the Viewer takes: WebGPU when there is an adapter, else WebGL2."""
    if p.get("webgpu") and not p["webgpu"].startswith("none"):
        return "WebGPU", p["webgpu"]
    return "WebGL", p.get("webgl")


def pick():
    """(mode, webgpu, api, renderer) as cnx_pick_chrome() in gpu.R; mode None and what was tried when none works."""
    tried = []
    for mode in ("headless", "headed"):
        if mode == "headed" and not has_display():
            tried.append("with a window: no display")
            continue
        for webgpu in (True, False):
            api, r = effective(probe(mode == "headless", chrome_args(webgpu)))
            if not software(r):
                return mode, webgpu, api, r
            tried.append("%s, WebGPU %s: %s %s" % ("headless" if mode == "headless" else "with a window",
                                                  "on" if webgpu else "off", api, r))
    return None, None, None, "; ".join(tried)


_setup = None


def setup():
    """(mode, webgpu) of this run: CNX_CHROME_MODE and CNX_CHROME_WEBGPU when set, else decided once and set."""
    global _setup
    if _setup is None:
        m, w = os.environ.get("CNX_CHROME_MODE", ""), os.environ.get("CNX_CHROME_WEBGPU", "")
        if m or w:
            if m not in ("headless", "headed") or w not in ("on", "off"):
                raise SystemExit("CNX_CHROME_MODE must be headless or headed and CNX_CHROME_WEBGPU on or off "
                                 "(got %r, %r)" % (m, w))
            _setup = (m, w == "on")
        else:
            m, webgpu, _, r = pick()
            if m is None:
                raise SystemExit(NO_GPU % r)
            os.environ["CNX_CHROME_MODE"], os.environ["CNX_CHROME_WEBGPU"] = m, "on" if webgpu else "off"
            _setup = (m, webgpu)
    return _setup


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--headed", action="store_true", help="only Chrome with a window and --chrome-args (spatial)")
    ap.add_argument("--chrome-args", default="")
    ap.add_argument("--print-setup", action="store_true", help="print 'MODE WEBGPU' (on/off) only")
    a = ap.parse_args()
    if a.headed:
        api, r = effective(probe(False, a.chrome_args.split()))
        mode = None if software(r) else "headed"
    else:
        mode, webgpu, api, r = pick()
    if mode is None:
        print(NO_GPU % r, file=sys.stderr)
        sys.exit(1)
    if a.print_setup:
        print(mode, "on" if webgpu else "off")
        return
    print("Chrome (%s, %s) draws on %s" % ("headless" if mode == "headless" else "with a window", api, r))


if __name__ == "__main__":
    main()
