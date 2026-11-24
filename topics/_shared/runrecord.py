"""The run record every measurement topic writes: facts about the machine and the harness, an idle gate, and
`manifest.tsv` (`key<TAB>value` lines, the same file the R harnesses write). See STANDARDS.md section 4."""
import os, platform, subprocess, time


def machine():
    """Host, OS, CPU, cores and memory of this machine, for the manifest."""
    info = dict(host=platform.node(), os=platform.platform(), cpu=platform.processor(), cores=os.cpu_count())
    try:
        import psutil
        info["mem_total_mib"] = round(psutil.virtual_memory().total / 2**20)
    except ImportError:
        info["mem_total_mib"] = ""
    info["python"] = platform.python_version()
    return info


def harness_commit(topic_dir):
    """The commit of this repository, with `-dirty` when the topic folder has uncommitted changes."""
    def git(*a):
        r = subprocess.run(["git", "-C", topic_dir, *a], capture_output=True, text=True)
        return r.stdout.strip() if r.returncode == 0 else ""
    sha = git("rev-parse", "HEAD")
    if not sha:
        return ""
    return sha + ("-dirty" if git("status", "--porcelain", "--", ".", ":(exclude)results") else "")


def wait_idle(below=15.0, limit=60.0, need=3):
    """Wait until the whole machine has been below `below` % CPU for `need` one-second readings in a row, at most
    `limit` seconds. Returns (idle, last reading in %). Without psutil: (None, None)."""
    try:
        import psutil
    except ImportError:
        return None, None
    t0, run, cpu = time.perf_counter(), 0, 100.0
    while time.perf_counter() - t0 < limit:
        cpu = psutil.cpu_percent(interval=1.0)
        run = run + 1 if cpu < below else 0
        if run >= need:
            return True, cpu
    return False, cpu


def write_manifest(path, entries):
    """`entries`: a dict (lists are joined by commas); written as key<TAB>value lines, header first."""
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("key\tvalue\n")
        for k, v in entries.items():
            f.write("%s\t%s\n" % (k, ",".join(map(str, v)) if isinstance(v, (list, tuple)) else v))
