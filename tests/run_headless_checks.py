"""Run source regressions silently; treat engine script errors as failures even
when an older test mistakenly returns exit code zero after a dependency error.
"""
import argparse
import re
import subprocess
from pathlib import Path


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot")
    parser.add_argument("output",type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True,exist_ok=True)
    failed = []
    checks = [
        ("humanoid_conversion", []), ("dlc3_catalog", []),
        ("hitbox_animation_sync", []), ("dlc3", []), ("reactions", []),
        ("graphics", []), ("dlc", []), ("menu_smoke", []),
        ("smoke", []), ("controles", ["--", "--partida"]),
        ("navigation", []), ("detection", []), ("skins_gallery", []),
    ]
    for name, extra in checks:
        result = subprocess.run([args.godot,"--headless","--audio-driver","Dummy","--path",".",
                                 "--script",f"tests/{name}.gd",*extra],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                                text=True,encoding="utf8",errors="replace",timeout=60)
        (args.output/f"{name}.log").write_text(result.stdout,encoding="utf8")
        ok = result.returncode == 0 and not re.search(r"SCRIPT ERROR:|^ERROR:",result.stdout,re.M)
        print(f"{name}: {'OK' if ok else 'FAIL'}",flush=True)
        if not ok:
            failed.append(name)
            print(result.stdout[-2500:],flush=True)
    print(f"CHECKS: {len(checks)-len(failed)}/{len(checks)} OK",flush=True)
    raise SystemExit(1 if failed else 0)
