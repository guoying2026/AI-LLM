#!/usr/bin/env bash
# Start Blender with MCP socket server (port 9876).
# Prefer real GUI; falls back to xvfb-run when no display is available.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"

if ! command -v blender >/dev/null 2>&1; then
  echo "blender not on PATH"; exit 1
fi

PORT="${BLENDER_PORT:-9876}"
# Fail early if port busy
if python3 -c "import socket;s=socket.socket();s.settimeout(0.3);r=s.connect_ex(('127.0.0.1',$PORT));s.close();raise SystemExit(0 if r else 1)"; then
  :
else
  echo "Port $PORT already open — Blender MCP may already be running."
  exit 0
fi

start_cmd=(blender --python-expr 'import bpy; print("BlenderMCP ready"); s=getattr(bpy.types,"blendermcp_server",None); print("running", getattr(s,"running",None))')

if [[ -n "${DISPLAY:-}" && -z "${FORCE_XVFB:-}" ]]; then
  echo "[start] Launching Blender on DISPLAY=$DISPLAY"
  exec "${start_cmd[@]}"
fi

if command -v xvfb-run >/dev/null 2>&1; then
  echo "[start] No DISPLAY; using xvfb-run (software GL)"
  mkdir -p "${XDG_RUNTIME_DIR:-/tmp/runtime-$USER}"
  export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-$USER}"
  export XDG_SESSION_TYPE=x11
  unset WAYLAND_DISPLAY || true
  exec xvfb-run -a env -u WAYLAND_DISPLAY XDG_SESSION_TYPE=x11 \
    GALLIUM_DRIVER=llvmpipe LIBGL_ALWAYS_SOFTWARE=1 \
    "${start_cmd[@]}"
fi

echo "No DISPLAY and no xvfb-run. Open Blender GUI manually and click Connect in BlenderMCP."
exit 1
