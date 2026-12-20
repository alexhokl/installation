#!/usr/bin/env bats
#
# One test per step of install_all in archlinux/functions, in the same order,
# on the runtimes image (python, node and rust already installed, as
# user_setup.sh does before install_all). Test names are the function or
# script names, so `task test:functions -- install_sc_im` runs one test.
# Tests tagged slow are left out unless SLOW=true.

load helpers

# install_python, install_node and configure_rust ran when the image was
# built (their installers refuse to run twice), so only their results are
# checked
@test "install_python" {
  # Arch ships OpenSSL 4, against which CPython before 3.14 cannot build
  # its ssl module, so the pyenv python is 3.14 rather than debian's 3.11
  run pyenv version-name
  assert_success
  assert_output_contains "3.14"
  # a failed build leaves the shim on the system python, which is 3.14 too
  run "$HOME/.pyenv/versions/$(pyenv version-name)/bin/python" -c 'import ssl'
  assert_success
  run python --version
  assert_success
  assert_output_contains "Python 3.14."
}

@test "install_node" {
  assert_installed "$HOME/n/bin/node"
  assert_installed npm
  run npm config get prefix
  assert_output_contains "$HOME/.npm-global"
}

# a step of update_all: n-update and the latest LTS; a second run finds the
# installed node up to date
@test "update_node" {
  check_up_to_date update_node "$HOME/n/bin/node"
}

@test "install_sc_im" {
  check_installed install_sc_im sc-im
}

@test "install_another_redis_desktop_manager" {
  check_installed install_another_redis_desktop_manager /usr/bin/another-redis-desktop-manager
}

@test "install_gcpdiag" {
  check_installed install_gcpdiag gcpdiag
}

@test "configure_rust" {
  run_install configure_rust
  assert_success
  assert_installed rustup
  run rustup toolchain list
  assert_output_contains stable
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

@test "install_reddit_tui" {
  check_installed install_reddit_tui reddittui
}

@test "install_claude_code" {
  check_installed install_claude_code claude
}

@test "install_npx_skills" {
  check_up_to_date install_npx_skills npx "All skills are up-to-date."
  while read -r _ENTRY; do
    assert_installed "$HOME/.claude/skills/${_ENTRY##*@}"
  done < "$REPO_DIR/npx_skills"
}

@test "atuin_mcp_install.sh" {
  skip_if_known_failure atuin_mcp_install.sh
  # atuin comes from basic_packages
  run_install atuin_mcp_install.sh
  assert_success
  if [[ "$output" == *"skipping atuin MCP installation"* ]]; then
    fail "atuin was not found"
  fi
}

@test "install_mermaid_ascii" {
  check_installed install_mermaid_ascii mermaid-ascii
}

@test "install_agento11y" {
  check_pinned install_agento11y agento11y grafana/agento11y "agento11y --version"
}

@test "install_alejandra" {
  check_pinned install_alejandra alejandra kamadorueda/alejandra "alejandra --version"
}

@test "install_runme" {
  check_pinned install_runme runme runmedev/runme "runme --version"
}

@test "uv_tools_install.sh" {
  check_up_to_date uv_tools_install.sh uv "All uv tools are up-to-date."
  for _TOOL in bagels posting llm litert-lm; do
    assert_installed "$_TOOL"
  done
}

# not steps of install_all, but shared toolchain lists
@test "install_dotnet_tools" {
  check_up_to_date install_dotnet_tools dotnet "All .NET tools are up-to-date."
  # pinned entries (<id>@<version>) install that version, and pwsh starts
  run "$HOME/.dotnet/tools/pwsh" -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
  assert_success
  [ "$output" == "$(grep '^powershell@' "$REPO_DIR/dotnet_tools" | cut -d @ -f 2)" ] \
    || fail "pwsh version is [$output]"
}

@test "install_opam_packages" {
  check_installed install_opam_packages opam
  while read -r _PACKAGE; do
    opam list --installed --short | grep -qxF "$_PACKAGE" || fail "$_PACKAGE is not installed"
  done < "$REPO_DIR/opam_packages"
}

# bats test_tags=slow
@test "install_go_packages" {
  check_up_to_date install_go_packages go "All Go packages are up-to-date."
}

# bats test_tags=slow
@test "install_cargo_packages" {
  check_up_to_date install_cargo_packages cargo "All cargo packages are up-to-date."
}

# bats test_tags=slow
@test "install_vscode_extensions" {
  skip_if_known_failure install_vscode_extensions
  # code comes from ui_packages, which the runtimes image leaves out
  sudo pacman -S --noconfirm --needed code
  run_install install_vscode_extensions
  assert_success
  _INSTALLED=$(code --list-extensions | tr '[:upper:]' '[:lower:]')
  while read -r _EXTENSION; do
    echo "$_INSTALLED" | grep -qxF "$(echo "$_EXTENSION" | tr '[:upper:]' '[:lower:]')" \
      || fail "$_EXTENSION is not installed"
  done < "$REPO_DIR/vscode-extensions.txt"
  assert_installed "$HOME/.config/Code/User/settings.json"
}
