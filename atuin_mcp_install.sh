#!/bin/bash

# setup.atuin.sh installs to ~/.atuin/bin, which is not on PATH until the
# shell profile is reloaded
_ATUIN=$(command -v atuin || true)
if [[ -z "$_ATUIN" && -x "$HOME/.atuin/bin/atuin" ]]; then
  _ATUIN=$HOME/.atuin/bin/atuin
fi
if [[ -z "$_ATUIN" ]]; then
  echo "atuin is not installed; skipping atuin MCP installation."
  exit 0
fi

# --shell-history: setup --mcp needs a history source for the MCP tools to
# search, which a fresh machine does not have yet
"$_ATUIN" setup --only --mcp --shell-history --agents claude-code
"$_ATUIN" setup --only --mcp --shell-history --agents opencode
