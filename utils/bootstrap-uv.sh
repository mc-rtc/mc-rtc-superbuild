#!/usr/bin/env bash
set -euo pipefail

if ! command -v uv >/dev/null && [ ! -x "$HOME/.local/bin/uv" ]; then
  curl -fsSL https://astral.sh/uv/0.9.18/install.sh |
    UV_UNMANAGED_INSTALL="$HOME/.local/bin" sh
fi
