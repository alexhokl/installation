#!/usr/bin/env bats
#
# The package scripts, on the base image (apt_repositories.sh and
# basic_packages.sh already ran when it was built). A package listed in
# known_failures for this distro is not reported; an apt source is listed as
# apt:<host>.

load helpers

# prints the packages a script installs with apt on this distro, by running
# it with sudo and apt replaced by stubs
packages_of() {
  local _STUB
  _STUB=$(mktemp -d)
  cat > "$_STUB/sudo" <<'STUB'
#!/bin/bash
while [[ "$1" == *=* ]]; do export "$1"; shift; done
exec "$@"
STUB
  cat > "$_STUB/apt" <<'STUB'
#!/bin/bash
[ "$1" == "install" ] || exit 0
shift
for _ARG in "$@"; do
  [[ "$_ARG" == -* ]] || echo "$_ARG"
done
STUB
  chmod +x "$_STUB/sudo" "$_STUB/apt"
  PATH=$_STUB:$PATH bash "$REPO_DIR/$1"
  rm -rf "$_STUB"
}

# fails, listing them, when packages of a script are not installed
assert_packages_installed() {
  local _MISSING=()
  for _PACKAGE in $(packages_of "$1"); do
    is_known_failure "$_PACKAGE" && continue
    dpkg-query -W -f='${Status}' "$_PACKAGE" 2> /dev/null | grep -q "install ok installed" \
      || _MISSING+=("$_PACKAGE")
  done
  [ ${#_MISSING[@]} -eq 0 ] || fail "$1: not installed: ${_MISSING[*]}"
}

@test "apt repositories resolve" {
  run sudo apt-get update
  _ERRORS=$(echo "$output" | grep -E '^(Err|E):' | while read -r _LINE; do
    _HOST=$(echo "$_LINE" | grep -oE 'https?://[^/ ]+' | head -n 1 | sed -E 's#https?://##')
    is_known_failure "apt:$_HOST" || echo "$_LINE"
  done)
  [ -z "$_ERRORS" ] || fail "$_ERRORS"
}

@test "basic_packages.sh" {
  assert_packages_installed debian/basic_packages.sh
}

@test "ui_packages.sh" {
  run bash "$REPO_DIR/debian/ui_packages.sh" < /dev/null
  assert_packages_installed debian/ui_packages.sh
}

@test "desktop_packages.sh" {
  run bash "$REPO_DIR/debian/desktop_packages.sh" < /dev/null
  assert_packages_installed debian/desktop_packages.sh
}
