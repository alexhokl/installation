#!/usr/bin/env bats
#
# debian/setup.sh end to end on the base image, as in a container
# (IS_CONTAINER=true skips snap, group changes, desktop packages, private
# repositories and dotfiles). setup.sh does not stop on errors, so what it
# leaves behind is checked.

load helpers

@test "setup.sh" {
  IS_CONTAINER=true run bash "$REPO_DIR/debian/setup.sh" < /dev/null
  for _COMMAND in python node go cargo ruby gh fzf uv zig; do
    assert_installed "$_COMMAND"
  done
  assert_installed /usr/local/bin/bat
  [ "$(readlink -f /usr/bin/vi)" = "$(readlink -f "$(command -v nvim)")" ] || fail "vi is not nvim"
  locale -a | grep -qi '^en_GB.utf8$' || fail "en_GB.UTF-8 is not generated"
}
