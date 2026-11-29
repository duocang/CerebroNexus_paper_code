"""Unified CerebroNexus revision resolution, worktree dirty check, isolated installation,
and standard run-folder naming for Python benchmark harnesses.

Mirrors `topics/_shared/revision.R` so R, Python, and Bash scripts follow identical rules:
  1. No default revision: `--ref <branch|tag|sha>` (or batch `CNX_RESOLVED_SHA`) is required.
  2. Worktree-aware dirty check via `git worktree list --porcelain`.
  3. Isolated install into `<cache>/lib/<sha12>` with `CNX_STAMP` (`sha` + `version`).
"""
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time


def default_repo(start_dir=None):
    for k in ("CEREBRONEXUS_REPO", "CEREBRONEXUS_CLONE"):
        v = os.environ.get(k, "").strip()
        if v:
            return os.path.abspath(v)
    d = os.path.abspath(start_dir or os.path.dirname(__file__))
    while True:
        cand = os.path.join(os.path.dirname(d), "CerebroNexus")
        if os.path.isdir(os.path.join(d, "topics")) and os.path.exists(os.path.join(cand, ".git")):
            return os.path.abspath(cand)
        parent = os.path.dirname(d)
        if parent == d:
            break
        d = parent
    return os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", "CerebroNexus"))


def default_cache():
    for k in ("CNX_CACHE", "PERF_CACHE"):
        v = os.environ.get(k, "").strip()
        if v:
            return os.path.abspath(v)
    if os.name == "nt":
        base = os.environ.get("LOCALAPPDATA", tempfile.gettempdir())
    else:
        base = os.environ.get("XDG_CACHE_HOME", os.path.join(os.path.expanduser("~"), ".cache"))
    return os.path.abspath(os.path.join(base, "cerebronexus-paper-cache"))


def _git(repo, *args):
    return subprocess.run(
        ["git", "-c", "safe.directory=*", "-C", repo, *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def _adapt_worktree_path(p):
    p = p.strip()
    if os.name != "nt" and re.match(r"^[A-Za-z]:/", p) and not os.path.isdir(p):
        wsl = shutil.which("wslpath")
        if wsl:
            r = subprocess.run([wsl, "-u", p], capture_output=True, text=True)
            if r.returncode == 0 and r.stdout.strip():
                return r.stdout.strip()
    return p


def find_branch_worktree(repo, branch_name):
    r = _git(repo, "worktree", "list", "--porcelain")
    if r.returncode != 0:
        return None
    target = f"refs/heads/{branch_name}"
    cur_wt = None
    for line in r.stdout.splitlines() + [""]:
        line = line.strip()
        if not line:
            cur_wt = None
        elif line.startswith("worktree "):
            cur_wt = _adapt_worktree_path(line[9:])
        elif line.startswith("branch ") and line[7:] == target:
            return cur_wt
    return None


def resolve_cerebronexus(ref=None, repo=None, allow_dirty=False):
    batch_sha = os.environ.get("CNX_RESOLVED_SHA", "").strip()
    batch_ref = os.environ.get("CNX_RESOLVED_REF", "").strip()
    if not ref or not str(ref).strip():
        if batch_sha:
            ref = batch_sha
        else:
            raise SystemExit("ERROR: --ref <branch|tag|sha> is required (no default CerebroNexus revision).")
    ref = str(ref).strip()
    allow_dirty = bool(allow_dirty) or os.environ.get("CNX_ALLOW_DIRTY", "") == "1"
    repo = os.path.abspath(repo) if repo else default_repo()
    if not os.path.exists(os.path.join(repo, ".git")):
        raise SystemExit(f"ERROR: CerebroNexus git repository not found at {repo} (pass --cerebro-repo or set CEREBRONEXUS_REPO)")

    r = _git(repo, "rev-parse", "--verify", "--quiet", f"{ref}^{{commit}}")
    sha = r.stdout.strip() if r.returncode == 0 else ""
    if not re.match(r"^[0-9a-f]{40}$", sha):
        raise SystemExit(f"ERROR: Cannot resolve CerebroNexus revision '{ref}' in {repo}")

    dirty = os.environ.get("CNX_WORKTREE_DIRTY", "") == "1"
    worktree_checked = None
    check_branch = batch_ref if (batch_ref and ref == batch_sha) else ref
    branch_clean = re.sub(r"^refs/heads/", "", check_branch)
    if _git(repo, "show-ref", "--verify", "--quiet", f"refs/heads/{branch_clean}").returncode == 0:
        wt = find_branch_worktree(repo, branch_clean)
        if wt and os.path.isdir(wt):
            worktree_checked = wt
            st = _git(wt, "status", "--porcelain", "--untracked-files=no")
            if st.returncode == 0 and st.stdout.strip():
                if not allow_dirty:
                    raise SystemExit(
                        f"ERROR: Branch '{branch_clean}' has uncommitted changes in worktree {wt}. "
                        f"Commit them first so measured code matches a commit SHA, or pass --allow-dirty."
                    )
                dirty = True
                print(
                    f"WARNING: worktree {wt} has uncommitted changes; measuring committed HEAD {sha[:12]} (marked dirty).",
                    file=sys.stderr,
                    flush=True,
                )

    desc = _git(repo, "show", f"{sha}:DESCRIPTION")
    if desc.returncode != 0:
        raise SystemExit(f"ERROR: Cannot read DESCRIPTION at {sha} in {repo}")
    m = re.search(r"^Version:\s*(\S+)", desc.stdout, re.M)
    if not m:
        raise SystemExit(f"ERROR: No Version field in DESCRIPTION at {sha}")
    version = m.group(1).strip()

    return dict(
        ref=batch_ref if (batch_ref and ref == batch_sha) else ref,
        sha=sha,
        s12=sha[:12],
        s7=sha[:7],
        version=version,
        repo=repo,
        dirty=dirty,
        worktree=worktree_checked,
    )


def _read_stamp(pkg_dir):
    sf = os.path.join(pkg_dir, "CNX_STAMP")
    if not os.path.isfile(sf):
        return {}
    out = {}
    for line in open(sf, encoding="utf-8", errors="replace"):
        if "=" in line:
            k, v = line.strip().split("=", 1)
            out[k] = v
    return out


def install_cerebronexus(ref=None, repo=None, cache=None, rbin=None, extra_libs=None, allow_dirty=False):
    info = ref if isinstance(ref, dict) and "sha" in ref else resolve_cerebronexus(ref=ref, repo=repo, allow_dirty=allow_dirty)
    cache = os.path.abspath(cache) if cache else default_cache()
    src = os.path.join(cache, "src", info["s12"])
    lib = os.path.join(cache, "lib", info["s12"])
    os.makedirs(cache, exist_ok=True)

    if not os.path.isfile(os.path.join(src, "DESCRIPTION")):
        shutil.rmtree(src, ignore_errors=True)
        os.makedirs(src, exist_ok=True)
        fd, tar_path = tempfile.mkstemp(prefix=f"cnx_{info['s12']}_", suffix=".tar")
        os.close(fd)
        try:
            subprocess.run(
                ["git", "-c", "safe.directory=*", "-C", info["repo"], "archive", "--format=tar", "-o", tar_path, info["sha"]],
                check=True,
            )
            with tarfile.open(tar_path) as tf:
                tf.extractall(src)
        finally:
            if os.path.exists(tar_path):
                os.remove(tar_path)

    pkg_dir = os.path.join(lib, "CerebroNexus")
    stamp = _read_stamp(pkg_dir)
    has_rdb = os.path.isfile(os.path.join(pkg_dir, "R", "CerebroNexus.rdb"))
    if has_rdb and not stamp.get("sha"):
        desc_path = os.path.join(pkg_dir, "DESCRIPTION")
        if os.path.isfile(desc_path):
            m = re.search(r"^Version:\s*(\S+)", open(desc_path, encoding="utf-8", errors="replace").read(), re.M)
            if m and m.group(1).strip() == info["version"] and os.path.basename(lib) == info["s12"]:
                with open(os.path.join(pkg_dir, "CNX_STAMP"), "w", encoding="utf-8", newline="\n") as f:
                    f.write(f"sha={info['sha']}\nversion={info['version']}\n")
                stamp = _read_stamp(pkg_dir)

    if not has_rdb or stamp.get("sha") != info["sha"] or stamp.get("version") != info["version"]:
        shutil.rmtree(pkg_dir, ignore_errors=True)
        os.makedirs(lib, exist_ok=True)
        if not rbin:
            rscript = os.environ.get("TC_RSCRIPT") or shutil.which("Rscript") or ("C:/R/R-4.6.1/bin/Rscript.exe" if os.name == "nt" else "Rscript")
            rbin = os.path.join(os.path.dirname(rscript), "R.exe" if os.name == "nt" else "R") if os.path.dirname(rscript) else ("R.exe" if os.name == "nt" else "R")
        env = dict(os.environ)
        if extra_libs:
            sep = ";" if os.name == "nt" else ":"
            libs = [x for x in extra_libs if x and os.path.isdir(x)]
            if env.get("R_LIBS"):
                libs.append(env["R_LIBS"])
            env["R_LIBS"] = sep.join(libs)
        log_path = os.path.join(cache, f"install-{info['s12']}.log")
        print(f"Installing CerebroNexus {info['version']} ({info['s12']}) into {lib} ...", flush=True)
        with open(log_path, "w", encoding="utf-8", errors="replace") as lf:
            rc = subprocess.run([rbin, "CMD", "INSTALL", "--no-docs", "--no-multiarch", f"--library={lib}", src], env=env, stdout=lf, stderr=subprocess.STDOUT).returncode
        if rc != 0:
            shutil.rmtree(pkg_dir, ignore_errors=True)
            raise SystemExit(f"ERROR: R CMD INSTALL failed for {info['s12']}; see {log_path}")
        with open(os.path.join(pkg_dir, "CNX_STAMP"), "w", encoding="utf-8", newline="\n") as f:
            f.write(f"sha={info['sha']}\nversion={info['version']}\n")

    out = dict(info)
    out["src"] = os.path.abspath(src)
    out["lib"] = os.path.abspath(lib)
    return out


def format_run_id(version, sha, ts=None, tag="", dirty=False, partial=False):
    stamp = time.strftime("%Y%m%d-%H%M%S", ts or time.localtime())
    return (
        f"{stamp}_{version}_{sha[:7]}"
        + (f"_{tag}" if tag else "")
        + ("_dirty" if dirty else "")
        + ("_partial" if partial else "")
    )


def latest_complete_run(dir_path, required_file=None):
    if not os.path.isdir(dir_path):
        raise SystemExit(f"Results directory does not exist: {dir_path}")
    runs = []
    for name in sorted(os.listdir(dir_path)):
        full = os.path.join(dir_path, name)
        if not os.path.isdir(full) or name.startswith("_") or name.endswith("_partial"):
            continue
        if required_file and not os.path.isfile(os.path.join(full, required_file)):
            continue
        runs.append(full)
    if not runs:
        raise SystemExit(f"No complete run found in: {dir_path}")
    return runs[-1]
