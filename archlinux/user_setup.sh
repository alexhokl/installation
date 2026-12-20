#!/bin/bash

# Run from a checkout (bash ~/git/installation/archlinux/user_setup.sh), the
# scripts and lists of that checkout are used; run after being downloaded to
# ~/setup.sh, they are downloaded from master. BASH_SOURCE is empty when the
# script is piped.
_SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-/nonexistent}")" 2> /dev/null && pwd)
REPO_ROOT=""
if [ -n "$_SCRIPT_DIR" ] && [ -f "$_SCRIPT_DIR/basic_packages" ]; then
  REPO_ROOT=$(dirname "$_SCRIPT_DIR")
fi
REPO_URL=https://raw.githubusercontent.com/alexhokl/installation/master

# prints a file of this repository, e.g. repo_file archlinux/basic_packages
repo_file() {
  if [ -n "$REPO_ROOT" ]; then
    cat "$REPO_ROOT/$1"
  else
    curl -fsSL "$REPO_URL/$1"
  fi
}

# containers (the tests in tests/archlinux) have no systemd, desktop or
# credentials for private repositories
if [ -z "$IS_CONTAINER" ]; then
  IS_CONTAINER=false
  if [ -f /.dockerenv ]; then
    IS_CONTAINER=true
  fi
fi

sudo pacman -Syy

repo_file archlinux/basic_packages | xargs -n 1 sudo pacman -S --noconfirm --needed
if [ "$IS_CONTAINER" != "true" ]; then
  repo_file archlinux/ui_packages | xargs -n 1 sudo pacman -S --noconfirm --needed
  mkdir -p $HOME/.config/i3
  curl -o $HOME/.config/i3/config -sSL https://raw.githubusercontent.com/alexhokl/dotfiles/master/.i3/config
  curl -o $HOME/.i3blocks.conf -sSL https://raw.githubusercontent.com/alexhokl/dotfiles/master/.i3blocks.conf
fi

mkdir -p $HOME/git
# archlinux/functions and the install functions read $HOME/git/installation
if [ ! -d $HOME/git/installation ]; then
  git clone https://github.com/alexhokl/installation $HOME/git/installation
fi
if [ -n "$REPO_ROOT" ]; then
  source "$REPO_ROOT/archlinux/functions"
else
  source $HOME/git/installation/archlinux/functions
fi

install_python
install_node

if [ "$IS_CONTAINER" != "true" ]; then
  pushd $PWD
  git clone https://aur.archlinux.org/yay.git $HOME/git/yay
  cd $HOME/git/yay
  makepkg -si --noconfirm
  popd
  repo_file archlinux/aur_packages | xargs -n 1 yay -S --noconfirm --answerclean A --answerdiff N

  for r in $(repo_file repo_list); do
    n=$(basename $r)
    git clone $r $HOME/git/$n
  done
  install_flutter
  git clone https://github.com/vivien/i3blocks-contrib $HOME/.config/i3blocks

  echo -n "docker wireshark libvirt" | xargs -d ' ' -I %% -n 1 sudo usermod -aG %% $USER
fi

repo_file go_packages | xargs -n 1 go install
configure_rust
repo_file cargo_packages | xargs -n 1 cargo install

python -m pip install --upgrade --user -r $HOME/git/installation/requirements.txt

if [ "$IS_CONTAINER" != "true" ]; then
  repo_file vscode-extensions.txt | xargs -n 1 /usr/bin/code --force --install-extension
fi
mkdir -p $HOME/.config/Code/User
repo_file vscode_settings.json > $HOME/.config/Code/User/settings.json
repo_file dotnet_tools | xargs -n 1 dotnet tool install -g
repo_file krew_list | xargs -n 1 kubectl krew install
repo_file npm-list.txt | xargs -n 1 npm i -g --allow-scripts="$NPM_ALLOW_SCRIPTS"

if pacman -Q vim > /dev/null 2>&1; then
  sudo pacman -R --noconfirm vim
fi
sudo ln -sf /usr/bin/nvim /usr/bin/vim

install_all

if [ "$IS_CONTAINER" != "true" ]; then
  pushd $PWD
  cd $HOME/git/dotfiles
  make bin
  make dotfiles
  popd
  mkdir -p $HOME/.ssh
  curl -o $HOME/.ssh/config -sSL https://raw.githubusercontent.com/alexhokl/dotfiles/master/ssh/config

  echo "StreamLocalBindUnlink yes" | sudo tee -a /etc/ssh/sshd_config

  sudo systemctl enable lightdm
  sudo systemctl enable sshd
  sudo systemctl enable bluetooth
  sudo systemctl enable containerd
  sudo systemctl enable docker
  sudo systemctl enable cups
  sudo systemctl enable NetworkManager
  sudo systemctl enable pcscd
  sudo systemctl enable tailscaled
  # weekly trim of the pacman cache (paccache, pacman-contrib), keeping 3 versions
  sudo systemctl enable --now paccache.timer
  configure_reflector
  configure_zram
  systemctl --user enable pipewire
  systemctl --user enable pipewire-pulse
  # rex (from the AUR): personal server, started at boot via rex.socket and
  # lingering
  rex server install
fi
