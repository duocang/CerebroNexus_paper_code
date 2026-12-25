from playwright.sync_api import sync_playwright
import base64, json, os, pathlib, subprocess, time

pw = sync_playwright().start()
b = pw.chromium.launch(channel="chrome", headless=True)
p = b.new_page(viewport={"width": 1580, "height": 1000})
p.set_default_timeout(20000)
p.goto(os.environ["SLIDE_URL"] + "/?dataset=Slide-tags+melanoma+%28RNA%2C+spatial+and+TCR%29&page=linked_views")
p.locator("#cv-cv-c").wait_for()
p.wait_for_function(
    'document.body.innerText.includes("761 receptor-bearing") && document.body.innerText.includes("410 clonotypes")'
)
p.wait_for_timeout(1200)

D = pathlib.Path("frames" + str(int(time.time())))
D.mkdir()
c = p.context.new_cdp_session(p)
frames = []


def frame(e):
    c.send("Page.screencastFrameAck", {"sessionId": e["sessionId"]})
    file = D / ("%05d.jpg" % len(frames))
    file.write_bytes(base64.b64decode(e["data"]))
    frames.append((e["metadata"]["timestamp"], file))


c.on("Page.screencastFrame", frame)
p.evaluate("""()=>{
const el=document.createElement('div');document.body.appendChild(el);
el.style.cssText='position:fixed;z-index:2147483647;pointer-events:none;border:3px solid #e35228;background:#ffb84545;width:25px;height:25px;border-radius:50%;transform:translate(-50%,-50%);box-shadow:0 0 0 2px white';
document.addEventListener('pointermove',e=>{el.style.left=e.clientX+'px';el.style.top=e.clientY+'px'},true);
document.addEventListener('pointerdown',()=>el.style.background='#f05b32aa',true);
document.addEventListener('pointerup',()=>el.style.background='#ffb84545',true);
$(document).on('shiny:message.movie',e=>{let v=e.message.custom?.coordviews_geneval;if(v?.ok)window.gv=v});
}""")
wait = p.wait_for_timeout


def move(x, y, n=24):
    p.mouse.move(x, y, steps=n)


def click(l):
    l.scroll_into_view_if_needed()
    a = l.bounding_box()
    move(a["x"] + a["width"] / 2, a["y"] + a["height"] / 2)
    wait(350)
    l.click()


def color(s):
    click(p.locator("#cv-pick-color-selectized").locator(".."))
    wait(300)
    click(p.locator('.option:visible[data-value="' + s + '"]').first)


move(940, 192, 1)
c.send("Page.startScreencast", {"format": "jpeg", "quality": 97, "everyNthFrame": 1})
t = time.time()
marks = [0]


def mark():
    marks.append(time.time() - t)


wait(2100)
color("compartment")
wait(1600)
mark()
def chip(name):
    return p.locator(".cv-library-chip").filter(has_text=name).first

def count(n):
    p.wait_for_function("n=>document.querySelector('#cv-seltext b')?.textContent===String(n)",arg=n)
    wait(900)

click(chip("CASRASNEQFF"))
count(83)
wait(2400)
mark()
paths=p.locator(".cv-selection-links path")
if paths.count() != 83:
    raise ValueError("Missing linked paths")
for j in [12,16,24]:
    x,y=paths.nth(j).evaluate("""e=>{let b=e.ownerSVGElement.getBoundingClientRect(),
        q=e.getPointAtLength(215);return [b.left+q.x,b.top+q.y]}""")
    move(x,y,18)
    p.locator(".cv-trace-line").wait_for(state="attached")
    wait(1500)
mark()
click(p.locator("#cv-clone-results"))
wait(3200)
click(p.locator(".cv-clone-close"))
wait(500)
mark()
color("__gene__")
wait(650)
g = p.locator("#coordviews_gene-selectized")
g.click()
g.press("Backspace")
g.press_sequentially("GZMB", delay=230)
click(p.locator('.option:visible[data-value="GZMB"]').first)
wait(280)
p.keyboard.press("Escape")
move(1050, 182)
wait(1500)
p.wait_for_function('window.gv?.gene==="GZMB"')
mark()
p.screenshot(path="expression.png")
v = p.evaluate("gv")
print(v.keys(), len(v["v"]), v["max"])
pathlib.Path("GZMB.json").write_text(json.dumps(v))
wait(3600)
mark()
click(p.locator(".cv-library-launch"))
dlg=p.locator("dialog[open]")
click(dlg.get_by_text("Set operations",exact=True))
wait(800)
dlg.get_by_label("Set B").select_option(label="CD8 · GZMB > 0, TOX = 0")
wait(1400)
dlg.get_by_label("Selection name").press_sequentially("TRB subset",delay=100)
wait(800)
click(dlg.get_by_text("Save & apply",exact=True))
count(40)
wait(1700)
mark()
click(p.locator("#cv-clear"))
wait(900)
click(chip("TRB subset"))
count(40)
move(950,190)
wait(2400)
mark()
end = time.time()
c.send("Page.stopScreencast")
with open("movie.txt", "w") as f:
    for i, (stamp, file) in enumerate(frames):
        f.write(
            "file '%s'\nduration %f\n"
            % (
                file.as_posix(),
                (frames[i + 1][0] if i + 1 < len(frames) else end) - stamp,
            )
        )
    f.write("file '%s'\n" % frames[-1][1].as_posix())
def export(name):
    p.locator("#cv-config-open").click()
    with p.expect_download() as ev:
        p.locator("#cv-config-download").click()
    ev.value.save_as(name)
    p.locator("#cv-config-close").click()
    return json.loads(pathlib.Path(name).read_text(encoding="utf-8-sig"))["selection"]["cells"]

subset=export("subset.json")
click(chip("CASRASNEQFF"))
count(83)
selected=export("selected.json")
if len(subset)!=40 or not set(subset)<set(selected) or len(selected)!=83:
    raise ValueError("Unexpected restored subset")
b.close()
pw.stop()


def stamp(seconds):
    return f"0:{int(seconds // 60):02}:{seconds % 60:05.2f}"


template = pathlib.Path(__file__).with_name("captions.ass").read_text(encoding="utf8")
with open("movie.ass", "w", encoding="utf8") as f:
    k = 0
    for line in template.splitlines():
        if line.startswith("Dialogue:"):
            fields = line.split(",", 3)
            fields[1:3] = [stamp(marks[k]), stamp(marks[k + 1])]
            line = ",".join(fields)
            k += 1
        print(line, file=f)

if k != len(marks)-1:
    raise ValueError("Caption and gesture counts differ")
subprocess.run(
    [
        "ffmpeg",
        "-v",
        "error",
        "-y",
        "-f",
        "concat",
        "-safe",
        "0",
        "-i",
        "movie.txt",
        "-vf",
        "fps=30,pad=1580:1080:0:0:0x142C39,ass=movie.ass",
        "-t",
        str(marks[-1]),
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        "15",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        "Supplementary-Movie-1.mp4",
    ],
    check=True,
)
