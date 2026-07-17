#!/usr/bin/env bash
# Verify Blender socket + blender-mcp bridge.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
HOST="${BLENDER_HOST:-localhost}"
PORT="${BLENDER_PORT:-9876}"

python3 - << PY
import json, socket, sys
host, port = "$HOST", int("$PORT")
s = socket.socket(); s.settimeout(5)
try:
    s.connect((host, port))
except Exception as e:
    print(f"[verify] FAIL: cannot connect to {host}:{port} — {e}")
    print("         Start Blender MCP first (scripts/start-blender-mcp.sh)")
    sys.exit(1)
s.sendall(json.dumps({"type": "get_scene_info", "params": {}}).encode())
chunks = []
while True:
    try:
        data = s.recv(65536)
    except socket.timeout:
        break
    if not data:
        break
    chunks.append(data)
    try:
        obj = json.loads(b"".join(chunks).decode())
        break
    except json.JSONDecodeError:
        continue
s.close()
print("[verify] Socket OK:", json.dumps(obj, ensure_ascii=False)[:300])
if obj.get("status") != "success":
    sys.exit(2)
PY

uvx --python 3.11 --from blender-mcp python - << PY
import os
os.environ["BLENDER_HOST"] = "$HOST"
os.environ["BLENDER_PORT"] = "$PORT"
from blender_mcp.server import get_blender_connection
r = get_blender_connection().send_command("get_scene_info")
print("[verify] MCP bridge OK: objects =", r.get("object_count"))
PY

echo "[verify] All checks passed."
