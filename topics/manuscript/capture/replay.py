"""Round-trip a saved Linked views selection through the real Viewer."""
from pathlib import Path
import json


def restore_view(page, reference, width, height):
    cfg = json.loads(reference.read_text(encoding="utf8"))
    ids = cfg["selection"]["cells"]
    if not ids or len(ids) != len(set(ids)):
        raise ValueError("Invalid reference membership")
    if page.locator("#cv-clear").is_visible():
        page.locator("#cv-clear").click()
        page.locator("#cv-clear").wait_for(state="hidden")
    page.set_viewport_size({"width":width, "height":height})
    page.locator("#cv-config-open").click()
    page.locator("#cv-config-download").wait_for()
    page.evaluate("document.getElementById('cv-config-status').className='cv-config-status'")
    page.locator("#coordviews_config_upload").set_input_files(reference)
    status = page.locator("#cv-config-status.is-success,#cv-config-status.is-error")
    status.wait_for()
    if page.locator("#cv-config-status.is-error").count():
        raise ValueError(status.inner_text())
    with page.expect_download() as ev:
        page.locator("#cv-config-download").click()
    path = Path(f"restored-{width}-{height}.json")
    ev.value.save_as(path)
    got = json.loads(path.read_text(encoding="utf-8-sig"))
    selected = got["selection"]["cells"]
    if (got["dataset"] != cfg["dataset"] or len(selected) != len(ids)
            or set(selected) != set(ids)
            or got["selection"]["geometry"] != cfg["selection"]["geometry"]
            or got["view"]["spatial_sections"] != cfg["view"]["spatial_sections"]):
        raise ValueError(f"Linked view round trip failed at {width} x {height}")
    print(width, height, len(selected), "IDs and geometry verified", flush=True)
    page.locator("#cv-config-close").click()
    page.wait_for_timeout(1200)
    return set(selected)
