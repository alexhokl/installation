# syntax=docker/dockerfile:1
#
# Test images for debian/setup.sh; built by Taskfile.yaml for linux/amd64 with
# BASE_IMAGE debian:trixie or ubuntu:26.04. Stages:
#   static     shellcheck and bats over a copy of the repository
#   base       apt repositories and basic_packages.sh installed, plus the repository
#   runtimes   base plus python, node, go, cargo and ruby, as setup.sh installs
#              them before install_all
# The repository is copied last, so editing it does not rebuild the package
# and runtime layers; runtime layers are rebuilt only when their function changes.

ARG BASE_IMAGE=debian:trixie

# what a fresh install has (sudo, curl, gnupg) plus the test runner, and a
# non-root user so that a missing sudo in a script fails
FROM ${BASE_IMAGE} AS bootstrap
ENV DEBIAN_FRONTEND=noninteractive
# the Debian installer enables non-free-firmware, which the image lacks
RUN if [ -f /etc/apt/sources.list.d/debian.sources ]; then \
    sed -i 's/^Components: main$/Components: main non-free-firmware/' /etc/apt/sources.list.d/debian.sources; \
  fi \
  && apt-get update \
  && apt-get install -y --no-install-recommends sudo curl ca-certificates gnupg bats \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --create-home --shell /bin/bash tester \
  && echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester \
  && echo 'Defaults env_keep += "DEBIAN_FRONTEND"' >> /etc/sudoers.d/tester
# where setup.sh and the dotfiles put user-installed tools (not
# /opt/mssql-tools18/bin, whose ODBC sqlcmd would shadow go-sqlcmd)
ENV PATH=/home/tester/.local/bin:/home/tester/git/bin:/home/tester/.npm-global/bin:/home/tester/n/bin:/home/tester/.pyenv/shims:/home/tester/.pyenv/bin:/home/tester/.rbenv/shims:/home/tester/.rbenv/bin:/home/tester/.cargo/bin:/usr/local/go/bin:/home/tester/go/bin:/home/tester/.dotnet/tools:/home/tester/.krew/bin:/home/tester/.atuin/bin:/home/tester/.fzf/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENV PYENV_ROOT=/home/tester/.pyenv N_PREFIX=/home/tester/n
USER tester
WORKDIR /home/tester

FROM bootstrap AS static
RUN sudo apt-get update \
  && sudo apt-get install -y --no-install-recommends shellcheck jq zsh \
  && sudo rm -rf /var/lib/apt/lists/*
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation

# basic_packages.sh needs the vendor repositories; like setup.sh, a failing
# step does not stop the next one, and packages.bats reports what is missing
FROM bootstrap AS os
COPY --chown=tester:tester debian/apt_repositories.sh debian/basic_packages.sh /tmp/setup/
RUN bash /tmp/setup/apt_repositories.sh; \
  sudo apt-get -y upgrade; \
  bash /tmp/setup/basic_packages.sh; \
  true

# each runtime install function on its own, so its layer is rebuilt only when
# that function changes
FROM bootstrap AS functions-source
COPY debian/functions versions_on_github.json /tmp/src/
RUN mkdir /tmp/out \
  && bash -c 'source <(sed "/^source /d" /tmp/src/functions) \
    && for _FN in install_python install_node install_go install_cargo install_ruby; do declare -f $_FN > /tmp/out/$_FN.sh; done' \
  && { echo '{'; grep '"ruby/ruby"' /tmp/src/versions_on_github.json | sed 's/,$//'; echo '}'; } > /tmp/out/versions_on_github.json

FROM os AS toolchains
COPY --from=functions-source /tmp/out/install_python.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_python.sh && install_python'
COPY --from=functions-source /tmp/out/install_node.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_node.sh && install_node'
COPY --from=functions-source /tmp/out/install_go.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_go.sh && install_go'
COPY --from=functions-source /tmp/out/install_cargo.sh /tmp/fn/
RUN bash -c 'source /tmp/fn/install_cargo.sh && install_cargo < /dev/null'
COPY --from=functions-source /tmp/out/install_ruby.sh /tmp/fn/
COPY --from=functions-source --chown=tester:tester /tmp/out/versions_on_github.json /home/tester/git/installation/
RUN bash -c 'source /tmp/fn/install_ruby.sh && install_ruby'

FROM os AS base
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation

FROM toolchains AS runtimes
COPY --chown=tester:tester . /home/tester/git/installation
WORKDIR /home/tester/git/installation
