#!/usr/bin/env bash
# Install uv (if needed), Blender addon, and enable it.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ADDON_SRC="$ROOT/addon.py"

if ! command -v uvx >/dev/null 2>&1; then
  echo "[setup] Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

if ! command -v blender >/dev/null 2>&1; then
  echo "[setup] ERROR: blender not found on PATH."
  echo "        Install Blender, or put the blender binary on PATH, then re-run."
  exit 1
fi

# Resolve Blender scripts dir
SCRIPTS="$(blender -b --python-expr 'import bpy; print(bpy.utils.user_resource("SCRIPTS"))' 2>/dev/null | grep -E '/scripts$' | tail -1)"
if [[ -z "${SCRIPTS}" ]]; then
  echo "[setup] ERROR: could not resolve Blender SCRIPTS path"
  exit 1
fi

ADDONS="$SCRIPTS/addons"
mkdir -p "$ADDONS"
cp "$ADDON_SRC" "$ADDONS/blender_mcp_addon.py"
echo "[setup] Installed addon -> $ADDONS/blender_mcp_addon.py"

blender -b --python-expr '
import bpy
bpy.ops.preferences.addon_enable(module="blender_mcp_addon")
bpy.ops.wm.save_userpref()
print("[setup] Addon enabled and preferences saved")
' 2>/dev/null | grep '\[setup\]' || true

echo "[setup] Done."
echo "Next: run scripts/start-blender-mcp.sh  (or start Blender GUI and use BlenderMCP panel)"
echo "Then restart Cursor and confirm Tools & MCP shows blender."
