# shared by the bats files in tests/mac; load with `load helpers`

REPO_DIR=$HOME/git/installation
DISTRO=macos
# the PATH of a set-up Mac, which a non-interactive shell in the VM lacks
source "$BATS_TEST_DIRNAME/env.sh"
KNOWN_FAILURES=$BATS_TEST_DIRNAME/known_failures

# prints the reason known_failures gives for a name on this distro
known_failure_reason() {
  awk -v d="$DISTRO" -v n="$1" '
    $1 == d && $2 == n { $1 = ""; $2 = ""; sub(/^ +/, ""); print; exit }
  ' "$KNOWN_FAILURES"
}

is_known_failure() {
  [ -n "$(known_failure_reason "$1")" ]
}

# skips the current test when known_failures lists the name for this distro
skip_if_known_failure() {
  local _REASON
  _REASON=$(known_failure_reason "$1")
  if [ -n "$_REASON" ]; then
    skip "known failure on $DISTRO: $_REASON"
  fi
}

fail() {
  echo "$@" >&2
  return 1
}

# runs an install function from mac/functions (or a script, given by its
# path relative to the repository) in a fresh shell, without a terminal
run_install() {
  if [[ "$1" == *.sh ]]; then
    run bash "$REPO_DIR/$1" < /dev/null
  else
    run bash -c 'source "$HOME/git/installation/mac/functions" && "$@"' _ "$@" < /dev/null
  fi
}

assert_success() {
  if [ "$status" -ne 0 ]; then
    fail "exit status $status"
  fi
}

assert_output_contains() {
  if [[ "$output" != *"$1"* ]]; then
    fail "output does not contain [$1]"
  fi
}

# a command on PATH, or an absolute path, exists
assert_installed() {
  if [[ "$1" == /* ]]; then
    [ -e "$1" ] || fail "$1 does not exist"
  else
    command -v "$1" > /dev/null || fail "$1 is not on PATH"
  fi
}

pinned_version() {
  jq -r ".\"$1\"" "$REPO_DIR/versions_on_github.json"
}

# check_installed <function> <command or path>...
# the function succeeds and leaves each command or path behind
check_installed() {
  local _FN=$1
  shift
  skip_if_known_failure "$_FN"
  run_install "$_FN"
  assert_success
  for _ITEM in "$@"; do
    assert_installed "$_ITEM"
  done
}

# check_up_to_date <function> <command or path> [message]
# as check_installed, and a second run finds nothing to do
check_up_to_date() {
  local _FN=$1 _MESSAGE=${3:-is up-to-date}
  check_installed "$_FN" "$2"
  run_install "$_FN"
  assert_success
  assert_output_contains "$_MESSAGE"
}

# check_pinned <function> <command or path> <owner/repo> <version command>
# as check_up_to_date, and the version command prints the version pinned in
# versions_on_github.json (up to its first "-", for tags like 1.4.0-0-ppa2)
check_pinned() {
  local _FN=$1 _BIN=$2 _PIN
  _PIN=$(pinned_version "$3")
  _PIN=${_PIN%%-*}
  check_installed "$_FN" "$_BIN"
  run bash -c "$4"
  if [[ "$output" != *"$_PIN"* ]]; then
    fail "[$4] prints [$output], not the pinned version $_PIN"
  fi
  run_install "$_FN"
  assert_success
  assert_output_contains "is up-to-date"
}
