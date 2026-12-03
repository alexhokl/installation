#!/usr/bin/env bats
#
# Checks that need no installation: syntax, shellcheck errors, list-file
# format and that every step of install_all has a test.

load helpers

# mac/setup_initial.sh is a zsh script, which shellcheck does not support
SCRIPTS=(
  mac/functions
  mac/setup.sh
  tests/mac/vm.sh
  functions_common
  uv_tools_install.sh
  atuin_mcp_install.sh
)

# list files piped to xargs: one entry per line, no blank lines, comments or
# trailing whitespace
LIST_FILES=(
  cargo_git_packages
  cargo_packages
  dotnet_tools
  gcloud_components
  gem-list
  gh_extensions
  go_packages
  krew_list
  mac/brew_list
  mac/brew_trusted_taps
  mac/cask_list
  npm-list.txt
  npx_skills
  opam_packages
  pipx_packages
  repo_list
  requirements.txt
  vscode-extensions.txt
)

@test "scripts parse" {
  for _SCRIPT in "${SCRIPTS[@]}"; do
    bash -n "$REPO_DIR/$_SCRIPT" || fail "$_SCRIPT has a syntax error"
  done
}

@test "setup_initial.sh parses" {
  command -v zsh > /dev/null || skip "zsh is not installed"
  zsh -n "$REPO_DIR/mac/setup_initial.sh"
}

@test "shellcheck finds no errors" {
  cd "$REPO_DIR"
  run shellcheck --shell=bash --severity=error "${SCRIPTS[@]}"
  [ "$status" -eq 0 ] || fail "$output"
}

@test "list files are well-formed" {
  for _FILE in "${LIST_FILES[@]}"; do
    _PATH=$REPO_DIR/$_FILE
    ! grep -n '^$' "$_PATH" || fail "$_FILE has blank lines"
    ! grep -n '[[:space:]]$' "$_PATH" || fail "$_FILE has trailing whitespace"
    ! grep -n '^#' "$_PATH" || fail "$_FILE has comments"
    [ -z "$(tail -c 1 "$_PATH")" ] || fail "$_FILE does not end with a newline"
  done
}

@test "versions_on_github.json is valid" {
  jq -e 'to_entries | all(.key | test("^[^/]+/[^/]+$"))' "$REPO_DIR/versions_on_github.json"
}

@test "known_failures is well-formed" {
  run awk 'NF > 0 && $1 !~ /^#/ && (NF < 3 || $1 != "macos")' "$KNOWN_FAILURES"
  [ -z "$output" ] || fail "malformed lines: $output"
}

# prints the steps of a function in mac/functions, one per line
steps_of() {
  bash -c 'source "$HOME/git/installation/mac/functions" && declare -f "$1"' _ "$1" \
    | sed -n '3,$p' | sed '$d' | awk '{ sub(/;$/, "", $1); print $1 }'
}

@test "install_all and update_all call only defined functions and scripts" {
  for _FUNCTION in install_all update_all; do
    for _STEP in $(steps_of "$_FUNCTION"); do
      case "$_STEP" in
        install_*|update_*)
          bash -c 'source "$HOME/git/installation/mac/functions" && [ "$(type -t "$1")" = function ]' _ "$_STEP" \
            || fail "$_FUNCTION calls $_STEP, which is not defined"
          ;;
        \$HOME/*)
          _PATH=$HOME/${_STEP#\$HOME/}
          [ -x "$_PATH" ] || fail "$_FUNCTION runs $_STEP, which is not an executable file"
          ;;
      esac
    done
  done
}

@test "every step of install_all has a test" {
  for _STEP in $(steps_of install_all); do
    _NAME=${_STEP##*/}
    grep -qF "@test \"$_NAME\"" "$BATS_TEST_DIRNAME/functions.bats" \
      || fail "functions.bats has no test for $_NAME"
  done
}
