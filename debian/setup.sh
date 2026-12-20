#!/bin/bash

# Run from a checkout (bash ~/git/installation/debian/setup.sh), the scripts
# and lists of that checkout are used; run via curl | bash, they are
# downloaded from master. BASH_SOURCE is empty when the script is piped.
_SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-/nonexistent}")" 2> /dev/null && pwd)
REPO_ROOT=""
if [ -n "$_SCRIPT_DIR" ] && [ -f "$_SCRIPT_DIR/basic_packages.sh" ]; then
  REPO_ROOT=$(dirname "$_SCRIPT_DIR")
fi
REPO_URL=https://raw.githubusercontent.com/alexhokl/installation/master

# prints a file of this repository, e.g. repo_file repo_list
repo_file() {
  if [ -n "$REPO_ROOT" ]; then
    cat "$REPO_ROOT/$1"
  else
    curl -sS "$REPO_URL/$1"
  fi
}

# runs a script of this repository, e.g. run_repo_script debian/basic_packages.sh
run_repo_script() {
  repo_file "$1" | bash
}

# crostini has no desktop; uname -i returns "unknown" on Debian even on bare metal
IS_CROSTINI=false
if [ -f /dev/.cros_milestone ]; then
  IS_CROSTINI=true
fi
# containers (the tests in tests/debian) have no systemd, desktop or
# credentials for private repositories
if [ -z "$IS_CONTAINER" ]; then
  IS_CONTAINER=false
  if [ -f /.dockerenv ]; then
    IS_CONTAINER=true
  fi
fi

run_repo_script debian/apt_repositories.sh

sudo apt update
sudo apt -y upgrade

# packages first: pyenv needs git and the build dependencies to compile python
run_repo_script debian/basic_packages.sh
if [ "$IS_CROSTINI" != "true" ] && [ "$IS_CONTAINER" != "true" ]; then
  run_repo_script debian/ui_packages.sh
  run_repo_script debian/desktop_packages.sh
fi

mkdir -p $HOME/git
pushd $PWD
cd $HOME/git
if [ "$IS_CONTAINER" != "true" ]; then
  repo_file repo_list | xargs -n 1 git clone
fi
# debian/functions and the install functions read $HOME/git/installation
if [ ! -d $HOME/git/installation ]; then
  git clone https://github.com/alexhokl/installation $HOME/git/installation
fi
if [ "$IS_CROSTINI" != "true" ] && [ "$IS_CONTAINER" != "true" ]; then
  git clone https://github.com/vivien/i3blocks-contrib $HOME/.config/i3blocks
fi
popd

if [ -n "$REPO_ROOT" ]; then
  source "$REPO_ROOT/debian/functions"
else
  source $HOME/git/installation/debian/functions
fi

install_python
install_node

if [ "$IS_CONTAINER" != "true" ]; then
  install_flutter
fi

if [ "$IS_CROSTINI" != "true" ] && [ "$IS_CONTAINER" != "true" ]; then
	sudo snap install helm --classic
	sudo snap install slack
fi

if [ "$IS_CONTAINER" != "true" ]; then
  sudo usermod -aG docker $USER
  sudo usermod -a -G wireshark $USER
  sudo adduser $USER libvirt
fi

install_all

sudo update-alternatives --install /usr/bin/vi vi "$(which nvim)" 60
sudo update-alternatives --install /usr/bin/vim vim "$(which nvim)" 60
sudo update-alternatives --install /usr/bin/editor editor "$(which nvim)" 60

# Debian installs bat as batcat to avoid a name clash
sudo ln -sf /usr/bin/batcat /usr/local/bin/bat

sudo apt --fix-broken install -y

# dotfiles is cloned by repo_list, which is skipped in containers
if [ "$IS_CONTAINER" != "true" ]; then
  cd $HOME/git/dotfiles
  make bin
  make dotfiles
  mkdir -p $HOME/.ssh
  cp ./ssh/config $HOME/.ssh/
  cd $HOME
fi

# compressed swap in RAM; containers and Crostini cannot create zram devices
if [ "$IS_CROSTINI" != "true" ] && [ "$IS_CONTAINER" != "true" ]; then
  configure_zram
fi

# rex: personal server, started at boot via rex.socket and lingering; needs
# a systemd user manager, which containers do not have
if [ "$IS_CONTAINER" != "true" ]; then
  rex server install
fi

sudo sed -i -e 's/#\ en_GB\.UTF\-8/en_GB\.UTF\-8/g' /etc/locale.gen
sudo locale-gen
