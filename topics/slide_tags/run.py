"""Recreate the linked selection in a fresh local Viewer and render its figure."""

import argparse, os, socket, subprocess, sys, time, shutil, json, hashlib
from pathlib import Path

here = Path(__file__).resolve().parent
ap = argparse.ArgumentParser()
ap.add_argument("data", type=Path, help="large-examples root")
ap.add_argument(
    "--cnx",
    type=Path,
    help="CerebroNexus source tree containing the Slide-tags run-demo recipe",
)
mode = ap.add_mutually_exclusive_group()
mode.add_argument("--verify-only",action="store_true",help="Check saved IDs without recording a movie")
ap.add_argument("--reuse", action="store_true", help="Reuse an existing run-demo build")
mode.add_argument("--all", action="store_true", help="Capture, verify and render both outputs (default)")
mode.add_argument("--render", type=Path, help="Replot from a completed capture folder")
args = ap.parse_args()
if not args.render and not args.cnx:
    ap.error("Supply --cnx pointing to the Linked views checkout")
os.environ.update(LC_ALL="en_US.UTF-8", PYTHONUTF8="1")

data = args.data.resolve()
def publish(out, viewer_commit):
    movie = out / "Supplementary-Movie-1.mp4"
    info = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_streams",
        "-of", "json", movie]))["streams"][0]
    if (info["codec_name"], info["width"], info["height"], info["avg_frame_rate"]) != ("h264",1580,1080,"30/1"):
        raise ValueError("Unexpected video format")
    subprocess.run(["ffmpeg","-v","error","-xerror","-i",movie,"-f","null","-"],check=True)
    outputs = here / "figures"
    outputs.mkdir(parents=True, exist_ok=True)
    files = ["Slide-tags.pdf", "Slide-tags.png", "Supplementary-Movie-1.mp4",
             "expression_summary.tsv", "enrichment.tsv"]
    meta = {"viewer_commit": viewer_commit,
        "sha256": {f: hashlib.sha256((out/f).read_bytes()).hexdigest() for f in files}}
    for f in files:
        shutil.copyfile(out/f, outputs/f)
    (outputs/"provenance.json").write_text(json.dumps(meta,indent=2)+"\n")

if args.render:
    out = args.render.resolve()
    viewer_commit = (out / "viewer_commit.txt").read_text().strip()
    subprocess.run(["Rscript", "--vanilla", here / "figure.R", data, out], cwd=out, check=True)
    publish(out, viewer_commit)
    sys.exit(0)

viewer_commit = subprocess.check_output(
    ["git","-C",args.cnx,"rev-parse","HEAD"],text=True).strip()
if not args.reuse:
    subprocess.run(
        [
            "Rscript",
            "--vanilla",
            "run-demo.R",
            "--data=slide-tags-melanoma",
            "--stage=viewer",
            "--data-dir=" + str(data),
        ],
        cwd=args.cnx,
        check=True,
    )
root = data / "slide-tags-melanoma"
artifact = root / "viewer/h5/cerebro_slide_tags_melanoma.crb"
if not artifact.exists():
    ap.error("Missing Viewer data. Supply --cnx to prepare them.")
out = here / "build" / time.strftime("%Y%m%d-%H%M%S")
out.mkdir(parents=True)
(out / "viewer_commit.txt").write_text(viewer_commit + "\n")
with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    port = sock.getsockname()[1]
os.environ.update(
    SLIDE_URL=f"http://127.0.0.1:{port}",
    SLIDE_BUILDER=str(root / "builder"),
    CEREBRO_SLIDE_TAGS_DEMO_CRB=str(artifact),
    SLIDE_CNX=str(args.cnx.resolve()),
)
cmd = """setwd(Sys.getenv('SLIDE_CNX'))
pkgload::load_all('.', export_all=FALSE, quiet=TRUE, helpers=FALSE)
shiny::runApp('inst',port=%s,host='127.0.0.1',launch.browser=FALSE)""" % port
with (out / "server.log").open("w") as log:
    proc = subprocess.Popen(
        ["Rscript", "--vanilla", "-e", cmd],
        stdout=log,
        stderr=subprocess.STDOUT,
        cwd=out,
    )
    try:
        for i in range(600):
            if "Listening on" in (out / "server.log").read_text(errors="replace"):
                break
            if proc.poll() is not None:
                raise RuntimeError(out / "server.log")
            time.sleep(0.1)
        else:
            raise TimeoutError(out / "server.log")
        subprocess.run([sys.executable, here / "verify.py"], cwd=out, check=True)
        if not args.verify_only:
            subprocess.run([sys.executable, here / "record.py"], cwd=out, check=True)
    finally:
        if proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=15)
if not args.verify_only:
    subprocess.run(["Rscript", "--vanilla", here / "figure.R", data, out], cwd=out, check=True)
    publish(out, viewer_commit)
print(out)
