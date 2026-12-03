#!/usr/bin/env bats
#
# mac/setup.sh end to end in a clone of the fresh VM, as in a VM (IS_VM=true
# skips mas, the display, private repositories, dotfiles and Xcode).
# setup.sh does not stop on errors, so what it leaves behind is checked.

load helpers

@test "setup.sh" {
  IS_VM=true run bash "$REPO_DIR/mac/setup.sh" < /dev/null
  for _COMMAND in python node go cargo ruby gh fzf uv claude; do
    assert_installed "$_COMMAND"
  done
  assert_installed /usr/local/bin/pinentry
  assert_installed /Applications/Flameshot.app
  [ "$(defaults read com.apple.dock autohide)" = 1 ] || fail "the dock does not autohide"
}
