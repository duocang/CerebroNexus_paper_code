"""Verify the display cohort independently of the movie gesture."""
import csv, json, os, sys
from pathlib import Path
from playwright.sync_api import sync_playwright

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent / "manuscript/capture"))
from replay import restore_view

with (Path(os.environ["SLIDE_BUILDER"]) / "cd8.csv").open(encoding="utf-8-sig") as f:
    ids = {r["barcode"] for r in csv.DictReader(f) if r["beta"] == "CASRASNEQFF"}
with sync_playwright() as pw:
    browser = pw.chromium.launch(channel="chrome", headless=True)
    page = browser.new_page(viewport={"width":1580,"height":1000}, device_scale_factor=2)
    page.goto(os.environ["SLIDE_URL"] + "/?dataset=Slide-tags+melanoma+%28RNA%2C+spatial+and+TCR%29&page=linked_views")
    page.wait_for_function("document.body.innerText.includes('410 clonotypes')")
    page.evaluate("document.getElementById('cv-pick-color').selectize.setValue('compartment',false)")
    page.wait_for_timeout(2000)
    for width,height in [(1280,900),(1580,1000)]:
        got = restore_view(page, here/"inputs/linked-tracing.json", width, height)
        if len(ids) != 83 or got != ids:
            raise ValueError("Slide-tags selection differs from the TRB table")
    page.set_viewport_size({"width":1580,"height":746})
    page.locator("#cv-clear").click()
    page.locator(".cv-library-chip").filter(has_text="CASRASNEQFF").click()
    page.locator(".cv-selection-links path").nth(82).wait_for(state="attached")
    page.wait_for_timeout(800)
    # Hover a real curve in the first inter-panel interval.
    x,y = page.locator(".cv-selection-links path").nth(12).evaluate("""e=>{
      const b=e.ownerSVGElement.getBoundingClientRect(), q=e.getPointAtLength(215);
      return [b.left+q.x,b.top+q.y]}""")
    page.mouse.move(x,y)
    page.locator(".cv-trace-line").wait_for(state="attached")
    page.wait_for_timeout(300)
    pane = page.locator(".cv-panes:visible").first.bounding_box()
    top = page.locator(".cv-library-launch").bounding_box()["y"]-6
    page.screenshot(path="linked.png", clip=dict(x=pane["x"],y=top,width=pane["width"],
        height=pane["y"]+pane["height"]-top))
    # Store real Bezier coordinates in a common frame for the print detail.
    geometry = page.evaluate("""() => {
      const layer = document.querySelector('.cv-selection-links');
      const box = layer.getBoundingClientRect();
      const path = e => Array.from(e.getAttribute('d').matchAll(/[-+]?[0-9.]+(?:e[-+]?[0-9]+)?/gi), m=>Number(m[0]));
      return {links: Array.from(layer.querySelectorAll('path'),path),
              hover:path(document.querySelector('.cv-trace-line')).map((n,i)=>n-(i%2?box.top:box.left))};
    }""")
    if len(geometry['links']) != 83 or any(len(d)!=16 for d in geometry['links']):
        raise ValueError("Expected 83 paths with three linked positions each")
    Path("geometry.json").write_text(json.dumps(geometry))
    browser.close()
