"""Smoke-test a LOCAL Web export without opening a desktop window or playing audio.

python tests/web_dlc3_smoke.py .godot/dlc3-conversion/web
Requires an installed Playwright Chromium. SwiftShader is not an FPS benchmark.
"""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import sync_playwright


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *_args):
        pass


def smoke(folder):
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(QuietHandler, directory=str(folder)))
    Thread(target=server.serve_forever, daemon=True).start()
    errors, warnings = [], []

    def console(message):
        text = message.text
        # Godot prints this known Web build warning on console.error, including
        # its native stack line. Keep it visible; fail on all other errors.
        known = (text.startswith("WARNING: Occlusion culling is disabled at build-time.")
                 or "at: _print_warning (./servers/rendering/renderer_scene_occlusion_cull.h:211)" in text)
        if message.type == "error":
            (warnings if known else errors).append(text)
        print(message.type, text[:400], flush=True)

    try:
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(headless=True, args=[
                "--mute-audio", "--enable-webgl", "--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
            try:
                page = browser.new_page(viewport={"width": 1280, "height": 720})
                page.on("console", console)
                page.on("pageerror", lambda error: errors.append(str(error)))
                page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
                for _ in range(120):
                    if page.evaluate("!!(window.cazandoMenuReady || window.cazandoCityReady)"):
                        break
                    page.wait_for_timeout(500)
                if not page.evaluate("window.cazandoCityReady"):
                    page.locator("canvas").first.focus()
                    page.keyboard.press("Enter")
                for _ in range(120):
                    if page.evaluate("!!window.cazandoCityReady"):
                        break
                    page.wait_for_timeout(500)
                assert page.evaluate("!!window.cazandoCityReady"), "District did not load"
                page.wait_for_timeout(1200)
                assert page.title() == "Cazador", page.title()
                page.mouse.click(640, 360)
                page.keyboard.press("2")
                page.wait_for_timeout(650)
                page.mouse.down()
                page.wait_for_timeout(1800)
                page.mouse.up()
                page.screenshot(path=str(folder.parent / "web-dlc3.png"))
                print("WEB DLC3 READY", page.evaluate("window.cazandoLoadTimings"), flush=True)
            finally:
                browser.close()
        assert not errors, "\n".join(errors)
    finally:
        server.shutdown()
        server.server_close()
    print(f"WEB DLC3 SMOKE: OK; known engine warnings={len(warnings)}; headless Chromium / SwiftShader", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("export_folder", type=Path)
    args = parser.parse_args()
    smoke(args.export_folder.resolve(strict=True))
