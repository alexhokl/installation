#!/usr/bin/env bats
#
# archlinux/user_setup.sh end to end on the base image, as in a container
# (IS_CONTAINER=true skips the ui packages, the AUR, private repositories,
# group changes, dotfiles and systemctl). user_setup.sh does not stop on
# errors, so what it leaves behind is checked.

load helpers

@test "user_setup.sh" {
  IS_CONTAINER=true run bash "$REPO_DIR/archlinux/user_setup.sh" < /dev/null
  for _COMMAND in python node go cargo ruby gh fzf uv zig; do
    assert_installed "$_COMMAND"
  done
  # the system python is on PATH too, so check the pyenv build itself
  run pyenv version-name
  assert_output_contains "3.14"
  run "$PYENV_ROOT/versions/$(pyenv version-name)/bin/python" -c 'import ssl'
  assert_success
  [ "$(readlink -f /usr/bin/vim)" = "$(readlink -f "$(command -v nvim)")" ] || fail "vim is not nvim"
}
