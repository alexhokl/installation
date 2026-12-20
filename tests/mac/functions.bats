#!/usr/bin/env bats
#
# One test per step of install_all in mac/functions, in the same order, in a
# clone of the runtimes VM (Homebrew packages, python, node, rust and ruby
# already installed, as setup.sh does before install_all). Test names are the
# function or script names (the command for `rustup install stable`), so
# `DISTRO=macos task test:functions -- install_gcpdiag` runs one test. Tests
# tagged slow are left out unless SLOW=true.

load helpers

# install_another_redis_desktop_manager only opens the DMG
@test "install_another_redis_desktop_manager" {
  check_installed install_another_redis_desktop_manager
}

@test "install_gcpdiag" {
  check_installed install_gcpdiag gcpdiag
}

@test "rustup" {
  run rustup install stable
  assert_success
  assert_installed cargo
}

# a step of update_all: the latest LTS from n (Homebrew); a second run finds
# the installed node up to date
@test "update_node" {
  check_up_to_date update_node "$HOME/n/bin/node"
}

# bats test_tags=slow
@test "install_liteparse_models" {
  # the images have no cargo_packages; lit is built from crates.io
  run cargo install liteparse
  assert_success
  check_up_to_date install_liteparse_models lit
  run lit models list
  assert_output_contains "ocria-nano@"
  [[ "$output" != *incomplete* ]] || fail "ocria-nano is incomplete: $output"
}

@test "install_slack_cli" {
  # the installer's argument is the name of the command
  check_installed install_slack_cli slack-cli
}

# bats test_tags=slow
@test "uv_tools_install.sh" {
  check_up_to_date uv_tools_install.sh uv "All uv tools are up-to-date."
  for _TOOL in bagels posting llm litert-lm mlx_lm.generate mlx_vlm.generate mlx_audio.stt.generate; do
    assert_installed "$_TOOL"
  done
}

@test "install_pipx_packages" {
  check_up_to_date install_pipx_packages pipx "All pipx packages are up-to-date."
  while read -r _PACKAGE; do
    pipx list --short | grep -qi "^$_PACKAGE " || fail "$_PACKAGE is not installed by pipx"
  done < "$REPO_DIR/pipx_packages"
}

@test "install_reddit_tui" {
  check_installed install_reddit_tui reddittui
}

@test "install_claude_code" {
  check_installed install_claude_code claude
}

# ingress-nginx has no darwin/arm64 build, so the xargs pipeline fails; every
# other plugin is checked
@test "install_krew_packages" {
  skip_if_known_failure install_krew_packages
  run_install install_krew_packages
  while read -r _PLUGIN; do
    [ "$_PLUGIN" == ingress-nginx ] && continue
    kubectl krew list | grep -qx "$_PLUGIN" || fail "krew plugin $_PLUGIN is not installed"
  done < "$REPO_DIR/krew_list"
}

@test "install_npx_skills" {
  check_up_to_date install_npx_skills npx "All skills are up-to-date."
  while read -r _ENTRY; do
    assert_installed "$HOME/.claude/skills/${_ENTRY##*@}"
  done < "$REPO_DIR/npx_skills"
}

@test "atuin_mcp_install.sh" {
  skip_if_known_failure atuin_mcp_install.sh
  # setup.sh installs atuin before install_all
  if ! command -v atuin > /dev/null; then
    run bash -c 'bash <(curl --proto "=https" --tlsv1.2 -sSf https://setup.atuin.sh)' < /dev/null
    assert_success
  fi
  run_install atuin_mcp_install.sh
  assert_success
  if [[ "$output" == *"skipping atuin MCP installation"* ]]; then
    fail "atuin was not found"
  fi
}

@test "install_mermaid_ascii" {
  check_installed install_mermaid_ascii mermaid-ascii
}

@test "install_kiwix_tools" {
  check_pinned install_kiwix_tools kiwix-serve kiwix/kiwix-tools "kiwix-serve --version"
}

# prints the version of an app in /Applications
app_version() {
  echo "defaults read /Applications/$1/Contents/Info.plist CFBundleShortVersionString"
}

# bats test_tags=slow
@test "install_flameshot" {
  check_pinned install_flameshot /Applications/Flameshot.app flameshot-org/flameshot "$(app_version Flameshot.app)"
}

# bats test_tags=slow
@test "install_qutebrowser" {
  check_pinned install_qutebrowser /Applications/qutebrowser.app qutebrowser/qutebrowser "$(app_version qutebrowser.app)"
}

# bats test_tags=slow
@test "install_darktable" {
  check_pinned install_darktable /Applications/darktable.app darktable-org/darktable "$(app_version darktable.app)"
}
