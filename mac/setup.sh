#!/bin/bash

# Run from a checkout (bash ~/git/installation/mac/setup.sh), the functions of
# that checkout are used; run via curl | bash, the repository is cloned to
# ~/git/installation first. BASH_SOURCE is empty when the script is piped.
_SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-/nonexistent}")" 2> /dev/null && pwd)
REPO_ROOT=""
if [ -n "$_SCRIPT_DIR" ] && [ -f "$_SCRIPT_DIR/brew_list" ]; then
  REPO_ROOT=$(dirname "$_SCRIPT_DIR")
fi

# virtual machines (the tests in tests/mac) have no Apple ID, display or
# credentials for private repositories
if [ -z "$IS_VM" ]; then
  IS_VM=false
  if [ "$(sysctl -n kern.hv_vmm_present 2> /dev/null)" == "1" ]; then
    IS_VM=true
  fi
fi

# brew is not on PATH until the shell profile is set up by dotfiles
eval "$(/opt/homebrew/bin/brew shellenv)"

# mac/functions and the install functions read $HOME/git/installation
mkdir -p $HOME/git
if [ ! -d $HOME/git/installation ]; then
  git clone https://github.com/alexhokl/installation $HOME/git/installation
fi
if [ -n "$REPO_ROOT" ]; then
  source "$REPO_ROOT/mac/functions"
else
  source $HOME/git/installation/mac/functions
fi

install_brew_packages
install_cargo
install_python
install_node

if [ "$IS_VM" != "true" ]; then
  pushd $PWD
  cd $HOME/git
  xargs -n 1 git clone < $HOME/git/installation/repo_list
  popd
  install_flutter

  git clone https://github.com/alexhokl/.vim $HOME/.vim
  mkdir -p $HOME/.config
  ln -sf $HOME/.vim $HOME/.config/nvim
fi

install_go_packages
install_cargo_packages
install_vscode_extensions
install_dotnet_tools
update_npm_packages
install_ruby
install_gems

if [ "$IS_VM" != "true" ]; then
  set_display_more_space
fi
setup_preferences
setup_keyboard
setup_three_finger_drag
setup_tap_to_click
setup_caps_lock_to_control
setup_password_on_sleep
setup_menu_bar_show_items
setup_menu_bar_hide_items

# dotfiles is cloned by repo_list; App Store apps need a signed-in Apple ID
# and Xcode comes from the App Store; none of them are in a VM
if [ "$IS_VM" != "true" ]; then
  pushd $PWD
  cd $HOME/git/dotfiles
  make dotfiles
  popd

  mas install 497799835   # Xcode
  mas install 803453959   # Slack for Desktop
  mas install 1295203466  # Windows App
  mas install 1475387142  # Tailscale
  mas install 1464122853  # NextDNS
  mas install 1276493162  # reMarkable desktop

  sudo xcodebuild -license accept
fi

# /usr/local/bin does not exist on a fresh Apple Silicon Mac
sudo mkdir -p /usr/local/bin
sudo ln -sf /opt/homebrew/bin/pinentry-mac /usr/local/bin/pinentry

bash <(curl --proto '=https' --tlsv1.2 -sSf https://setup.atuin.sh)

# after atuin, as install_all registers the atuin MCP server
install_all
