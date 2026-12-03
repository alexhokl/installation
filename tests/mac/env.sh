# sourced by helpers.bash and by vm.sh in the guest: the PATH and variables
# the dotfiles give a set-up Mac, which a non-interactive shell lacks

export N_PREFIX=$HOME/n
export PYENV_ROOT=$HOME/.pyenv
export PATH=$HOME/.local/bin:$HOME/git/bin:$HOME/.npm-global/bin:$N_PREFIX/bin:$PYENV_ROOT/shims:$HOME/.rbenv/shims:$HOME/.cargo/bin:$HOME/go/bin:$HOME/.dotnet/tools:$HOME/.krew/bin:$HOME/.atuin/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
