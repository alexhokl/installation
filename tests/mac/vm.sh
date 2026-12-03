#!/bin/bash
#
# Runs a bats file of tests/mac in a throwaway macOS VM (tart), the macOS
# counterpart of the Dockerfiles of tests/debian and tests/archlinux.
#
#   tests/mac/vm.sh <stage> <bats file> [bats arguments]
#   tests/mac/vm.sh base packages.bats
#   tests/mac/vm.sh runtimes functions.bats "--filter '^(install_gcpdiag)$'"
#
# Stages are local tart VMs, built once and kept as a cache:
#   fresh      the cirruslabs base image plus bats and jq
#   base       fresh plus install_brew_packages
#   runtimes   base plus install_cargo, install_python, install_node and
#              install_ruby, as setup.sh runs them before install_all
# A stage VM is named installation-test-macos-<stage>-<hash>, the hash
# covering its inputs, so it is rebuilt only when they change; older ones are
# deleted. A test run clones the stage, copies the repository into
# ~/git/installation (last, like the Dockerfiles) and deletes the clone.
#
# Needs tart (brew install openai/tools/tart) on an Apple silicon Mac.
# MACOS_IMAGE overrides the image; GITHUB_TOKEN is passed to the guest.

_REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MACOS_IMAGE=${MACOS_IMAGE:-ghcr.io/cirruslabs/macos-tahoe-base:latest}
_PREFIX=installation-test-macos
# the cirruslabs images log in as admin/admin with passwordless sudo
_GUEST_USER=admin
_GUEST_PASSWORD=admin
_SHARED_DIR="/Volumes/My Shared Files/installation"

if [ $# -lt 2 ]; then
  echo "usage: $0 <fresh|base|runtimes> <bats file> [bats arguments]" >&2
  exit 2
fi
_STAGE=$1
_BATS_FILE=$2
_BATS_ARGS=${3:-}

# VMs started by this script, stopped and deleted (unless kept) on exit
_STARTED=()
_TO_DELETE=()

cleanup() {
  for _VM in "${_STARTED[@]}"; do
    tart stop "$_VM" > /dev/null 2>&1
  done
  for _VM in "${_TO_DELETE[@]}"; do
    tart delete "$_VM" > /dev/null 2>&1
  done
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# tart exec needs the guest agent of recent images; ssh is the fallback
if tart exec --help > /dev/null 2>&1; then
  _USE_SSH=false
else
  _USE_SSH=true
  command -v sshpass > /dev/null || { echo "tart exec is unavailable and sshpass is not installed" >&2; exit 1; }
fi

# runs a bash command in a VM, with the PATH of tests/mac/env.sh when the
# repository is there; tart exec gives the guest a terminal, so stdin is
# /dev/null in the guest, for a prompt to fail instead of waiting forever
guest() {
  local _VM=$1 _COMMAND
  _COMMAND="[ -f ~/git/installation/tests/mac/env.sh ] && source ~/git/installation/tests/mac/env.sh; { $2; } < /dev/null"
  if [ "$_USE_SSH" == "true" ]; then
    sshpass -p "$_GUEST_PASSWORD" ssh -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
      "$_GUEST_USER@$(tart ip "$_VM")" "bash -c $(printf '%q' "$_COMMAND")" < /dev/null
  else
    tart exec "$_VM" /bin/bash -c "$_COMMAND" < /dev/null
  fi
}

# starts a VM with the repository shared, and waits until it answers
start_vm() {
  local _VM=$1
  tart run --no-graphics --dir="installation:$_REPO_DIR:ro" "$_VM" > /dev/null 2>&1 &
  _STARTED+=("$_VM")
  tart ip --wait 300 "$_VM" > /dev/null || { echo "$_VM did not boot" >&2; return 1; }
  for _ in $(seq 60); do
    guest "$_VM" "[ -d '$_SHARED_DIR' ]" 2> /dev/null && return 0
    sleep 5
  done
  echo "$_VM does not answer or has no shared directory" >&2
  return 1
}

# shuts a VM down from the guest, so that what a stage installed is on disk
# (tart stop alone loses writes not yet flushed)
stop_vm() {
  guest "$1" "sync; sudo shutdown -h now" > /dev/null 2>&1
  for _ in $(seq 60); do
    tart list --format json | jq -e --arg n "$1" '.[] | select(.Name == $n and .State == "stopped")' > /dev/null && return 0
    sleep 2
  done
  tart stop "$1" > /dev/null
}

# copies the repository into ~/git/installation of a running VM
copy_repo() {
  guest "$1" "mkdir -p ~/git/installation && rsync -a --delete --exclude .git '$_SHARED_DIR/' ~/git/installation/"
}

# prints the body of functions in mac/functions, without sourcing
# functions_common
function_bodies() {
  bash -c 'source <(sed "/^source /d" "$1/mac/functions") && shift && declare -f "$@"' _ "$_REPO_DIR" "$@"
}

stage_hash() {
  case "$1" in
    fresh)
      { echo "$MACOS_IMAGE"; declare -f stage_fresh; } | shasum | cut -c 1-12
      ;;
    base)
      { stage_hash fresh
        cat "$_REPO_DIR/mac/brew_list" "$_REPO_DIR/mac/cask_list" "$_REPO_DIR/mac/brew_trusted_taps"
        function_bodies install_brew_packages; } | shasum | cut -c 1-12
      ;;
    runtimes)
      { stage_hash base
        cat "$_REPO_DIR/requirements.txt"
        jq -r '."ruby/ruby"' "$_REPO_DIR/versions_on_github.json"
        function_bodies install_cargo install_python install_node install_ruby; } | shasum | cut -c 1-12
      ;;
  esac
}

stage_fresh() {
  # room for the casks (the image's disk is 50 GB); a disk only grows
  tart set "$1" --disk-size 150 --cpu 4 --memory 8192
  start_vm "$1" || return 1
  guest "$1" "brew update && brew install bats-core jq"
}

stage_base() {
  start_vm "$1" || return 1
  copy_repo "$1"
  guest "$1" "source ~/git/installation/mac/functions && install_brew_packages"
}

stage_runtimes() {
  start_vm "$1" || return 1
  copy_repo "$1"
  guest "$1" "source ~/git/installation/mac/functions && install_cargo && install_python && install_node && install_ruby"
}

# builds a stage VM (and the stages before it) when it does not exist, and
# sets _BUILT to its name; not run in $(...), so that the cleanup trap sees
# the VMs it starts
build_stage() {
  local _NAME _PARENT _BUILDING
  _NAME=$_PREFIX-$1-$(stage_hash "$1")
  if tart get "$_NAME" > /dev/null 2>&1; then
    _BUILT=$_NAME
    return
  fi
  case "$1" in
    fresh) _PARENT=$MACOS_IMAGE ;;
    base) build_stage fresh || return 1; _PARENT=$_BUILT ;;
    runtimes) build_stage base || return 1; _PARENT=$_BUILT ;;
  esac

  echo "building $_NAME from $_PARENT"
  _BUILDING=$_NAME-building
  tart delete "$_BUILDING" > /dev/null 2>&1
  tart clone "$_PARENT" "$_BUILDING" || return 1
  _TO_DELETE+=("$_BUILDING")
  # like the Dockerfiles, a failing step does not stop the build; the tests
  # report what is missing
  "stage_$1" "$_BUILDING" || echo "$_NAME: a step failed"
  stop_vm "$_BUILDING"

  # replace the older builds of this stage
  tart list --format json | jq -r --arg p "$_PREFIX-$1-" \
    '.[] | select(.Source == "local") | .Name | select(startswith($p) and (endswith("-building") | not))' \
    | while read -r _OLD; do tart delete "$_OLD"; done
  tart rename "$_BUILDING" "$_NAME" || return 1
  _BUILT=$_NAME
}

case "$_STAGE" in
  fresh|base|runtimes) ;;
  *) echo "unknown stage [$_STAGE]" >&2; exit 2 ;;
esac
command -v tart > /dev/null || { echo "tart is not installed (brew install openai/tools/tart)" >&2; exit 1; }
[ "$(uname -m)" == "arm64" ] || { echo "tart needs an Apple silicon Mac" >&2; exit 1; }

build_stage "$_STAGE" || exit 1
_RUN_VM=$_PREFIX-run-$$
tart clone "$_BUILT" "$_RUN_VM" || exit 1
_TO_DELETE+=("$_RUN_VM")
start_vm "$_RUN_VM" || exit 1
copy_repo "$_RUN_VM"
guest "$_RUN_VM" "cd ~/git/installation && GITHUB_TOKEN=$(printf '%q' "${GITHUB_TOKEN:-}") bats --timing --print-output-on-failure $_BATS_ARGS tests/mac/$_BATS_FILE"
