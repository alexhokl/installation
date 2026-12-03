#!/usr/bin/env bats
#
# The Homebrew lists, in a clone of the base VM (install_brew_packages
# already ran when it was built). A formula, cask or tap listed in
# known_failures is not reported.

load helpers

# fails, listing them, when entries of a list are not installed. brew info
# resolves aliases (golang is go) and renamed casks (ollama is ollama-app),
# and brew_list holds casks too (fonts, bitwarden), so the names it reports
# are checked, not the entries of the list. A second argument (--cask) is
# passed to brew info, for names that are both a formula and a cask (ollama).
assert_listed_installed() {
  local _JSON _MISSING=()
  _JSON=$(xargs brew info --json=v2 $2 < "$REPO_DIR/$1") || fail "$1: brew info failed"
  while read -r _NAME; do
    [ -z "$_NAME" ] && continue
    is_known_failure "$_NAME" && continue
    _MISSING+=("$_NAME")
  done < <(echo "$_JSON" | jq -r '
    (.formulae[] | select(.installed == []) | .name),
    (.casks[] | select(.installed == null) | .token)')
  [ ${#_MISSING[@]} -eq 0 ] || fail "$1: not installed: ${_MISSING[*]}"
}

# a trusted tap is tapped only when something is installed from it, so trust
# is checked, not brew tap
@test "brew_trusted_taps" {
  local _TRUSTED _MISSING=()
  _TRUSTED=$(brew trust --json=v1 | jq -r '.taps[]')
  while read -r _TAP; do
    is_known_failure "$_TAP" && continue
    echo "$_TRUSTED" | grep -qxF "$_TAP" || _MISSING+=("$_TAP")
  done < "$REPO_DIR/mac/brew_trusted_taps"
  [ ${#_MISSING[@]} -eq 0 ] || fail "not trusted: ${_MISSING[*]}"
}

@test "brew_list" {
  assert_listed_installed mac/brew_list
}

@test "cask_list" {
  assert_listed_installed mac/cask_list --cask
}

@test "msodbcsql18" {
  brew list --formula -1 | grep -qx msodbcsql18 || fail "msodbcsql18 is not installed"
}
