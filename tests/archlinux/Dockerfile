# syntax=docker/dockerfile:1
#
# Test images for archlinux/user_setup.sh; built by Taskfile.yaml for
# linux/amd64 with BASE_IMAGE archlinux:base-devel. Stages:
#   static     shellcheck and bats over a copy of the repository
#   base       archlinux/basic_packages installed, plus the repository
#   runtimes   base plus python, node and rust, as user_setup.sh installs
#              them before install_all
# The repository is copied last, so editing it does not rebuild the package
# and runtime layers; runtime layers are rebuilt only when their function changes.

ARG BASE_IMAGE=archlinux:base-devel

# what a fresh install has (sudo, curl, git) plus the test runner, and a
# non-root user so that a missing sudo in a script fails
FROM ${BASE_IMAGE} AS bootstrap
# pacman 7's download sandbox (seccomp filter plus a switch to a dedicated
# download user) cannot be set up inside a container; DisableSandbox in
# pacman.conf turns it off for the image only (a real machine keeps it).
# --needed skips reinstalling an unchanged archlinux-keyring, which fails
# to sign ("no secret key available to sign with")
RUN sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf \
  && pacman -Sy --needed --noconfirm archlinux-keyring \
  && pacman -Syu --noconfirm \
  && pacman -S --noconfirm sudo curl git bats \
  && pacman -Scc --noconfirm \
  && useradd --create-home --shell /bin/bash tester \
  && echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester
# where user_setup.sh and the dotfiles put user-installed tools
ENV PATH=/home/tester/.local/bin:/home/tester/git/bin:/home/tester/.npm-global/bin:/home/tester/n/bin:/home/tester/.pyenv/shims:/home/tester/.pyenv/bin:/home/tester/.cargo/bin:/home/tester/go/bin:/home/tester/.dotnet/tools:/home/tester/.krew/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENV PYENV_ROOT=/home/tester/.pyenv N_PREFIX=/home/tester/n
USER tester
WORKDIR /home/tester

FROM bootstrap AS static
RUN sudo pacman -Sy --noconfirm shellcheck jq \
  && sudo pacman -Scc --noconfirm
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation

# basic_packages as user_setup.sh installs them; a failing package does not
# stop the next one, and packages.bats reports what is missing
FROM bootstrap AS os
COPY --chown=tester:tester archlinux/basic_packages /tmp/setup/
RUN sudo pacman -Syy; \
  sudo pacman -Su --noconfirm; \
  xargs -n 1 sudo pacman -S --noconfirm --needed < /tmp/setup/basic_packages; \
  true

# each runtime install function on its own, so its layer is rebuilt only when
# that function changes
FROM bootstrap AS functions-source
COPY archlinux/functions /tmp/src/
RUN mkdir /tmp/out \
  && bash -c 'source <(sed "/^source /d" /tmp/src/functions) \
    && for _FN in install_python install_node configure_rust; do declare -f $_FN > /tmp/out/$_FN.sh; done'

FROM os AS toolchains
COPY --from=functions-source /tmp/out/install_python.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_python.sh && install_python'
COPY --from=functions-source /tmp/out/install_node.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_node.sh && install_node'
COPY --from=functions-source /tmp/out/configure_rust.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/configure_rust.sh && configure_rust'

FROM os AS base
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation

FROM toolchains AS runtimes
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation
