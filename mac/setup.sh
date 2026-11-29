#!/bin/bash

# brew is not on PATH until the shell profile is set up by dotfiles
eval "$(/opt/homebrew/bin/brew shellenv)"

# taps outside Homebrew must be trusted before their formulae and casks load
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/mac/brew_trusted_taps | xargs brew trust --tap
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/mac/brew_list | xargs -n 1 brew install
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/mac/cask_list | xargs -n 1 brew install --cask
brew link --force libpq
brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release
brew update
HOMEBREW_NO_ENV_FILTERING=1 ACCEPT_EULA=y brew install msodbcsql18
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | /bin/bash
# cargo is not on PATH until the shell profile is reloaded
source $HOME/.cargo/env

pyenv install 3.11
pyenv global 3.11
# pyenv shims are not on PATH in a non-interactive shell
eval "$(pyenv init -)"
curl -sSLO https://raw.githubusercontent.com/alexhokl/installation/master/requirements.txt
python -m pip install --upgrade --user pip
python -m pip install --upgrade --user -r ./requirements.txt

## latest LTS version of node
# installs into $HOME/n (no sudo needed)
export N_PREFIX=$HOME/n
export PATH=$N_PREFIX/bin:$PATH
n lts
mkdir -p $HOME/.npm-global
npm config set prefix $HOME/.npm-global

mkdir -p $HOME/git
for r in $(curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/repo_list); do
	n=$(basename $r)
	git clone $r $HOME/git/$n
done

git clone https://github.com/alexhokl/.vim $HOME/.vim
mkdir -p $HOME/.config
ln -sf $HOME/.vim $HOME/.config/nvim

curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/go_packages \
	| xargs -n 1 go install
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/cargo_packages \
	| xargs -n 1 cargo install

curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/vscode-extensions.txt \
	| xargs -n 1 code --force --install-extension

curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/dotnet_tools \
	| xargs -n 1 dotnet tool install -g

curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/npm-list.txt \
	| xargs -n 1 npm i -g

RUBY_VERSION=$(jq -r '."ruby/ruby"' $HOME/git/installation/versions_on_github.json)
rbenv install $RUBY_VERSION
rbenv global $RUBY_VERSION
# rbenv shims are not on PATH in a non-interactive shell
eval "$(rbenv init - bash)"
rbenv rehash
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/gem-list \
  | xargs -n 1 gem install

source $HOME/git/installation/mac/functions
set_display_more_space
setup_preferences
setup_keyboard
setup_three_finger_drag
setup_tap_to_click
setup_caps_lock_to_control
setup_password_on_sleep
setup_menu_bar_show_items
setup_menu_bar_hide_items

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

# /usr/local/bin does not exist on a fresh Apple Silicon Mac
sudo mkdir -p /usr/local/bin
sudo ln -sf /opt/homebrew/bin/pinentry-mac /usr/local/bin/pinentry

bash <(curl --proto '=https' --tlsv1.2 -sSf https://setup.atuin.sh)

# after atuin, as install_all registers the atuin MCP server
install_all
