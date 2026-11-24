"""The one CerebroNexus revision of every topic: topics/cerebronexus.pin.

    import pin
    pin.commit()      # the full commit hash
    pin.read()        # dict with ref, commit, version, repo
"""
import os

PIN_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "cerebronexus.pin")


def read():
    out = {}
    for line in open(PIN_FILE, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            out[k.strip()] = v.strip()
    if not out.get("commit"):
        raise SystemExit("no commit= in " + PIN_FILE)
    return out


def commit():
    return read()["commit"]
