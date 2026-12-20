#!/usr/bin/env bats
#
# One test per step of install_all in debian/functions, in the same order, on
# the runtimes image (python, node, go, cargo and ruby already installed, as
# setup.sh does before install_all). Test names are the function or script
# names, so `task test:functions -- install_go` runs one test. Tests tagged
# slow are left out unless SLOW=true.

load helpers

# install_python and install_node ran when the image was built (their
# installers refuse to run twice), so only their results are checked
@test "install_python" {
  run python --version
  assert_success
  assert_output_contains "Python 3.11."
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

@test "install_go" {
  check_up_to_date install_go go
}

# bats test_tags=slow
@test "install_android_studio" {
  check_installed install_android_studio /opt/android-studio/bin/studio.sh /usr/local/bin/studio.sh
}

@test "install_icdiff" {
  check_installed install_icdiff icdiff
}

@test "install_sc_im" {
  check_installed install_sc_im sc-im
}

# bats test_tags=slow
@test "install_vscode_extensions" {
  skip_if_known_failure install_vscode_extensions
  # code comes from ui_packages.sh, which the runtimes image leaves out
  sudo apt-get install -y code
  run_install install_vscode_extensions
  assert_success
  _INSTALLED=$(code --list-extensions | tr '[:upper:]' '[:lower:]')
  while read -r _EXTENSION; do
    echo "$_INSTALLED" | grep -qxF "$(echo "$_EXTENSION" | tr '[:upper:]' '[:lower:]')" \
      || fail "$_EXTENSION is not installed"
  done < "$REPO_DIR/vscode-extensions.txt"
  assert_installed "$HOME/.config/Code/User/settings.json"
}

@test "install_dotnet_tools" {
  check_up_to_date install_dotnet_tools dotnet "All .NET tools are up-to-date."
  # pinned entries (<id>@<version>) install that version, and pwsh starts
  run "$HOME/.dotnet/tools/pwsh" -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
  assert_success
  [ "$output" == "$(grep '^powershell@' "$REPO_DIR/dotnet_tools" | cut -d @ -f 2)" ] \
    || fail "pwsh version is [$output]"
}

@test "install_ruby" {
  check_pinned install_ruby ruby ruby/ruby "ruby --version"
}

@test "install_gh" {
  check_installed install_gh gh
}

# bats test_tags=slow
@test "install_go_packages" {
  check_up_to_date install_go_packages go "All Go packages are up-to-date."
}

@test "install_fzf" {
  check_installed install_fzf fzf
}

@test "install_atuin" {
  check_up_to_date install_atuin atuin "atuin is already installed."
}

@test "install_krew" {
  check_installed install_krew kubectl-krew
}

@test "install_code_server" {
  check_installed install_code_server code-server
}

@test "install_cargo" {
  check_installed install_cargo cargo rustup
  run rustup component list --installed
  assert_output_contains rust-analyzer
  assert_output_contains rust-src
}

# bats test_tags=slow
@test "install_cargo_packages" {
  check_up_to_date install_cargo_packages cargo "All cargo packages are up-to-date."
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

@test "install_another_redis_desktop_manager" {
  check_installed install_another_redis_desktop_manager /usr/bin/another-redis-desktop-manager
}

@test "install_cloudflared" {
  check_installed install_cloudflared cloudflared
}

@test "install_gcpdiag" {
  check_installed install_gcpdiag gcpdiag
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
  # install_all runs install_atuin first
  run_install install_atuin
  assert_success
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

@test "install_biome" {
  check_pinned install_biome biome biomejs/biome "biome --version"
}

@test "install_golangci_lint" {
  check_pinned install_golangci_lint golangci-lint golangci/golangci-lint "golangci-lint --version"
}

@test "install_signal_cli" {
  check_pinned install_signal_cli signal-cli AsamK/signal-cli "signal-cli --version"
}

@test "install_kubescape" {
  check_pinned install_kubescape kubescape kubescape/kubescape "kubescape version 2>&1"
}

@test "install_sass" {
  check_pinned install_sass sass sass/dart-sass "sass --version"
}

@test "install_llama_cpp" {
  check_up_to_date install_llama_cpp llama-cli
}

@test "install_openapi_generator" {
  check_pinned install_openapi_generator openapi-generator OpenAPITools/openapi-generator "openapi-generator version"
}

@test "install_ruff" {
  check_pinned install_ruff ruff astral-sh/ruff "ruff --version"
}

@test "install_stylua" {
  check_pinned install_stylua stylua JohnnyMorganz/StyLua "stylua --version"
}

@test "install_taplo" {
  check_pinned install_taplo taplo tamasfe/taplo "taplo --version"
}

@test "install_watchman" {
  check_pinned install_watchman watchman facebook/watchman "cat /usr/local/share/watchman-release"
}

@test "install_uv" {
  check_pinned install_uv uv astral-sh/uv "uv --version"
}

@test "uv_tools_install.sh" {
  check_up_to_date uv_tools_install.sh uv "All uv tools are up-to-date."
  for _TOOL in bagels posting llm litert-lm; do
    assert_installed "$_TOOL"
  done
}

# a GUI app: only the package is checked
@test "install_ghostty" {
  check_pinned install_ghostty /usr/bin/ghostty mkasberg/ghostty-ubuntu "dpkg-query -W -f='\${Version}' ghostty"
}

@test "install_ollama" {
  check_pinned install_ollama ollama ollama/ollama "ollama --version 2>&1"
}

# a GUI app: only the files are checked
@test "install_zed" {
  check_pinned install_zed /opt/zed.app/bin/zed zed-industries/zed "zed --version"
  assert_installed /usr/share/applications/dev.zed.Zed.desktop
}

@test "install_awscli" {
  check_installed install_awscli aws
}

@test "install_opam_packages" {
  check_installed install_opam_packages opam
  while read -r _PACKAGE; do
    opam list --installed --short | grep -qxF "$_PACKAGE" || fail "$_PACKAGE is not installed"
  done < "$REPO_DIR/opam_packages"
}

@test "install_k9s" {
  check_pinned install_k9s k9s derailed/k9s "dpkg-query -W -f='\${Version}' k9s"
}

@test "install_popeye" {
  check_pinned install_popeye popeye derailed/popeye "dpkg-query -W -f='\${Version}' popeye"
}

@test "install_pdfcraft" {
  check_pinned install_pdfcraft pdfcraft storytold/pdfcraft "dpkg-query -W -f='\${Version}' pdfcraft"
}

@test "install_bruno" {
  check_pinned install_bruno bruno usebruno/bruno "dpkg-query -W -f='\${Version}' bruno"
}

@test "install_kompose" {
  check_pinned install_kompose kompose kubernetes/kompose "kompose version"
}

@test "install_cmctl" {
  check_pinned install_cmctl cmctl cert-manager/cmctl "cmctl version --client"
}

@test "install_mddog" {
  check_pinned install_mddog mdd qu8n/mddog "mdd --version"
}

@test "install_sampler" {
  check_pinned install_sampler sampler sqshq/sampler "sampler --version 2>&1"
}

@test "install_step" {
  check_pinned install_step step smallstep/cli "step version"
}

@test "install_typst" {
  check_pinned install_typst typst typst/typst "typst --version"
}

@test "install_sqlcmd" {
  check_pinned install_sqlcmd sqlcmd microsoft/go-sqlcmd "sqlcmd --version 2>&1"
}

@test "install_opencode" {
  check_up_to_date install_opencode opencode
}

@test "install_openwork" {
  check_pinned install_openwork /usr/local/bin/openwork different-ai/openwork "cat /usr/local/share/openwork-release"
}

@test "install_vhs" {
  check_pinned install_vhs vhs charmbracelet/vhs "vhs --version"
  run ttyd --version
  assert_output_contains "$(pinned_version tsl0922/ttyd)"
}

@test "install_zig" {
  check_up_to_date install_zig zig
}

# GUI apps: only the files are checked
@test "install_antigravity" {
  check_up_to_date install_antigravity /opt/Antigravity
  assert_installed /usr/share/applications/antigravity.desktop
}

@test "install_antigravity_ide" {
  check_up_to_date install_antigravity_ide antigravity-ide
  assert_installed agy-ide
  assert_installed /usr/share/applications/antigravity-ide.desktop
}

@test "install_antigravity_cli" {
  check_up_to_date install_antigravity_cli agy
  assert_installed /opt/antigravity-cli/antigravity
}
