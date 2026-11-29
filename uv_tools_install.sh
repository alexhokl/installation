#!/bin/bash

# uv tools: <package spec> [uv tool install options]
_TOOLS=(
  "bagels --python 3.13"
  "posting --python 3.12"
  "llm"
  "litert-lm"
)
# MLX targets Apple silicon; on Linux mlx-lm and mlx-vlm install without a
# backend unless a [cpu] or [cuda] extra is chosen, so they are macOS only
if [ "$(uname -s)" == "Darwin" ]; then
  _TOOLS+=("mlx-lm" "mlx-vlm")
fi
# "mlx-audio --prerelease=allow"

INSTALL_DIR=$(mktemp -d)
mkdir "$INSTALL_DIR/pypi"

# installed tools: <normalised name> <version>
uv tool list 2> /dev/null | awk '
  /^[^-]/ {
    n = tolower($1); gsub(/[-_.]+/, "-", n)
    v = $2; sub(/^v/, "", v)
    print n, v
  }
' > "$INSTALL_DIR/installed"

# fetch the PyPI entries of all tools in parallel
for _ENTRY in "${_TOOLS[@]}"; do
  _SPEC=${_ENTRY%% *}
  echo "${_SPEC%%[*}"
done | xargs -P 8 -I {} curl -fsSL "https://pypi.org/pypi/{}/json" -o "$INSTALL_DIR/pypi/{}"

# install when missing, upgrade when outdated or the lookup failed
_CHANGED=""
for _ENTRY in "${_TOOLS[@]}"; do
  _SPEC=${_ENTRY%% *}
  _NAME=${_SPEC%%[*}
  _KEY=$(echo "$_NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[-_.]+/-/g')
  _CURRENT_VERSION=$(awk -v n="$_KEY" '$1 == n { print $2; exit }' "$INSTALL_DIR/installed")
  _LATEST_VERSION=""
  if [ -s "$INSTALL_DIR/pypi/$_NAME" ]; then
    _LATEST_VERSION=$(jq -r '.info.version // empty' "$INSTALL_DIR/pypi/$_NAME")
  fi
  if [ -z "$_CURRENT_VERSION" ]; then
    _CHANGED=1
    # word splitting of the entry passes its install options
    uv tool install $_ENTRY
  elif [ "$_CURRENT_VERSION" == "$_LATEST_VERSION" ]; then
    echo "$_NAME ($_CURRENT_VERSION) is up-to-date."
  else
    _CHANGED=1
    uv tool upgrade "$_NAME"
  fi
done

if [ -z "$_CHANGED" ]; then
  echo "All uv tools are up-to-date."
fi
rm -rf "$INSTALL_DIR"
