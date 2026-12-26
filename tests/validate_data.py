#!/usr/bin/env python3
"""Static validator for BLACKTRACE mission data, renderer config, and gameplay isolation."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FORBIDDEN_CALLS = re.compile(r"\b(OS\.execute|HTTPRequest|StreamPeerTCP|PacketPeerUDP|WebSocketPeer)\b")


def main() -> int:
    errors = []

    godot_cfg = (ROOT / "project.godot").read_text(encoding="utf-8")
    if 'renderer/rendering_method="mobile"' not in godot_cfg:
        errors.append("project.godot must use mobile renderer to match README and PERFORMANCE.md")

    for folder in ("scripts", "tests"):
        for gd in (ROOT / folder).rglob("*.gd"):
            txt = gd.read_text(encoding="utf-8")
            m = FORBIDDEN_CALLS.search(txt)
            if m:
                errors.append(f"Forbidden real OS/network call '{m.group(1)}' in {gd.relative_to(ROOT)}")

    for jf in (ROOT / "data").rglob("*.json"):
        try:
            data = json.loads(jf.read_text(encoding="utf-8"))
            if not data:
                errors.append(f"Empty JSON file: {jf.relative_to(ROOT)}")
        except json.JSONDecodeError as exc:
            errors.append(f"Invalid JSON in {jf.relative_to(ROOT)}: {exc}")

    if errors:
        for e in errors:
            print(f"FAIL: {e}", file=sys.stderr)
        return 1

    print("PASS: project.godot renderer=mobile, zero OS.execute/real-network calls, all data JSON valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
