#!/usr/bin/env bats
#
# The package lists, on the base image (archlinux/basic_packages already ran
# when it was built). ui_packages and the AUR packages are installed here, as
# user_setup.sh does; a package listed in known_failures is not reported.

load helpers

# a package of a list file is installed: pacman -T resolves provides, and a
# group counts when all its members are installed
package_installed() {
  if pacman -T "$1" > /dev/null 2>&1; then
    return 0
  fi
  _MEMBERS=$(pacman -Sgq "$1" 2> /dev/null)
  [ -n "$_MEMBERS" ] || return 1
  pacman -T $_MEMBERS > /dev/null 2>&1
}

# fails, listing them, when the packages of a list file are not installed
assert_packages_installed() {
  local _MISSING=()
  while read -r _PACKAGE; do
    is_known_failure "$_PACKAGE" && continue
    package_installed "$_PACKAGE" || _MISSING+=("$_PACKAGE")
  done < "$REPO_DIR/$1"
  [ ${#_MISSING[@]} -eq 0 ] || fail "$1: not installed: ${_MISSING[*]}"
}

# builds yay from the AUR, as user_setup.sh does
build_yay() {
  if [ ! -d "$HOME/git/yay/.git" ]; then
    rm -rf "$HOME/git/yay"
    git clone https://aur.archlinux.org/yay.git "$HOME/git/yay"
  fi
  pushd "$HOME/git/yay" > /dev/null
  git pull
  makepkg -si --noconfirm
  popd > /dev/null
}

@test "pacman repositories resolve" {
  run sudo pacman -Syy
  assert_success
}

@test "basic_packages" {
  assert_packages_installed archlinux/basic_packages
}

@test "ui_packages" {
  run xargs -n 1 sudo pacman -S --noconfirm --needed < "$REPO_DIR/archlinux/ui_packages"
  assert_packages_installed archlinux/ui_packages
}

@test "yay builds from the AUR" {
  build_yay
  assert_installed yay
}

@test "aur_packages resolve in the AUR" {
  command -v yay > /dev/null || build_yay
  while read -r _PACKAGE; do
    is_known_failure "$_PACKAGE" && continue
    run yay -Si "$_PACKAGE"
    assert_success
    assert_output_contains "Repository"
  done < "$REPO_DIR/archlinux/aur_packages"
}

# bats test_tags=slow
@test "aur_packages" {
  command -v yay > /dev/null || build_yay
  run xargs -n 1 yay -S --noconfirm --answerclean A --answerdiff N < "$REPO_DIR/archlinux/aur_packages"
  assert_packages_installed archlinux/aur_packages
}
