# AGENTS.md — Coding Agent Guide

This repository documents machine installation and configuration for macOS,
Arch Linux, and Debian/Ubuntu systems. It is primarily composed of Bash shell
scripts and plain-text package lists. There is no compiled code and no build
system beyond the single `Makefile` target. The Debian/Ubuntu and Arch Linux
setups have Docker-based tests (`tests/debian`, `tests/archlinux`) and the
macOS setup has tests in a tart VM (`tests/mac`), all run from
`Taskfile.yaml`.

---

## Repository Structure

```
installation/
├── README.md                 # Human notes; each platform directory has its own
├── Makefile                  # Single target: print-latest-versions
├── Taskfile.yaml             # Tests of the Debian/Ubuntu, Arch Linux and macOS setups
├── tests/                    # bats tests
│   ├── debian/               # Dockerfile, bats tests and known_failures
│   ├── archlinux/            # Dockerfile, bats tests and known_failures
│   └── mac/                  # vm.sh (tart VM driver), env.sh, bats tests and known_failures
├── functions_common          # Shared Bash functions sourced by all platforms
├── versions_on_github.json   # Pinned tool versions (owner/repo: version format)
├── print_latest_versions.sh  # Queries GitHub API to refresh versions_on_github.json
├── requirements.txt          # Python packages (pip)
├── go_packages               # Go tools (one import path per line)
├── cargo_packages            # Rust crates (one crate name per line)
├── cargo_git_packages        # Rust crates installed via --git (one URL per line)
├── npm-list.txt              # npm global packages (one package per line)
├── pipx_packages             # pipx tools (one package per line; macOS only)
├── dotnet_tools              # .NET global tools (one tool ID per line)
├── gem-list                  # Ruby gems (one gem per line)
├── opam_packages             # OCaml opam packages (one package per line)
├── krew_list                 # kubectl krew plugins (one plugin per line)
├── gh_extensions             # GitHub CLI extensions (one repo per line)
├── vscode-extensions.txt     # VS Code extensions (one extension ID per line)
├── vscode_settings.json      # VS Code user settings
├── azuredatastudio.extensions # Azure Data Studio extensions
├── repo_list                 # Git repositories to clone into ~/git/
├── apm-list.txt              # Atom package list (legacy)
├── npx_skills                # Agent skills installed via `npx skills add`
├── gcloud_components         # gcloud SDK components
├── luarock_modules           # LuaRocks modules (not read by any script)
├── uv_tools_install.sh       # uv tool installations (called from each platform's functions)
├── atuin_mcp_install.sh      # Registers the atuin MCP server with claude and opencode
├── mac/                      # macOS-specific scripts and package lists
│   ├── setup_initial.sh      # First-run: Xcode CLI tools + Homebrew
│   ├── setup.sh              # Full macOS setup
│   ├── functions             # macOS-specific Bash functions
│   ├── brew_list             # Homebrew formulae
│   ├── brew_trusted_taps     # Third-party taps to `brew trust` (one per line)
│   └── cask_list             # Homebrew casks
├── archlinux/                # Arch Linux setup scripts and package lists
│   ├── setup.sh              # Disk partitioning + base install (run as root)
│   ├── root_setup.sh         # Post-chroot root configuration
│   ├── user_setup.sh         # User-level setup
│   ├── user_setup_crostini.sh# Crostini (ChromeOS) variant
│   ├── functions             # Arch-specific Bash functions
│   ├── basic_packages        # pacman packages
│   ├── aur_packages          # AUR packages (yay)
│   ├── ui_packages           # GUI/desktop packages
│   ├── missing_packages      # Debian packages without an Arch equivalent (not read by any script)
│   └── create_vm.sh          # VM creation helper
├── debian/                   # Debian/Ubuntu setup scripts
│   ├── setup.sh              # Full Debian/Ubuntu setup
│   ├── apt_repositories.sh   # Vendor apt repositories (run by setup.sh)
│   ├── functions             # Debian-specific Bash functions
│   ├── basic_packages.sh     # Core apt packages
│   ├── desktop_packages.sh   # Desktop environment packages
│   ├── ui_packages.sh        # UI application packages
│   ├── backup.sh             # Backup script
│   ├── preseed.cfg           # Debian automated installer config
│   ├── preseed.no-root.cfg   # Variant without root account
│   ├── 90-touchpad.conf      # X11 touchpad config (copied manually)
│   └── greeter.dconf-defaults.conf # GDM greeter config (copied manually)
├── raspbian/                 # Raspberry Pi OS setup
│   ├── setup.sh              # Full Raspberry Pi OS setup
│   └── packages.sh           # apt packages
└── windows/                  # Windows setup
    └── boxstarter.ps1        # Boxstarter script
```

---

## Commands

### Update pinned tool versions

```bash
make print-latest-versions
# or directly:
./print_latest_versions.sh
```

This queries the GitHub API for the latest release of every tool pinned in
`versions_on_github.json` and rewrites that file in-place. Requires `xh` and `jq`.

### macOS setup

```bash
# First run only (Xcode CLI tools + Homebrew):
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/mac/setup_initial.sh | /bin/bash

# Full setup:
curl -sSL https://raw.githubusercontent.com/alexhokl/installation/master/mac/setup.sh | /bin/bash

# Or locally:
bash mac/setup_initial.sh
bash mac/setup.sh
```

### Arch Linux setup

```bash
# Edit setup.sh to match device names, then:
bash archlinux/setup.sh        # partitioning + base install (live USB)
bash archlinux/user_setup.sh   # user packages after first reboot
```

### Debian/Ubuntu setup

```bash
sudo apt update && sudo apt install -y apt-transport-https --no-install-recommends
bash debian/setup.sh
```

### Install / update individual tool categories (after sourcing functions)

```bash
source ~/git/installation/functions_common
source ~/git/installation/mac/functions   # or archlinux/functions, debian/functions

update_all                     # update everything for the platform
install_go_packages            # go install all packages in go_packages
install_cargo_packages         # cargo install all packages in cargo_packages
install_vscode_extensions      # install all VS Code extensions
install_dotnet_tools           # install all .NET global tools
install_gh_extensions          # install all GitHub CLI extensions
install_pipx_packages          # install all pipx tools (macOS only)
update_python_packages         # pip upgrade all packages in requirements.txt
```

### Tests (Debian/Ubuntu, Arch Linux and macOS)

The Debian/Ubuntu and Arch Linux setups are tested in Docker on
`debian:trixie`, `ubuntu:26.04` and `archlinux:base-devel` (`linux/amd64`)
with bats, and the macOS setup in a tart VM (`DISTRO=macos`); Raspberry Pi
OS and Windows are validated by running the scripts on a real machine.

```bash
task test                               # static + packages + functions (no slow tests)
task test:static                        # bash -n, shellcheck errors, list files, test coverage
task test:packages                      # package scripts, the AUR (SLOW=true includes the AUR installs)
task test:functions                     # each step of install_all
task test:functions -- install_go       # one or more steps by name
task test:functions SLOW=true           # include tests tagged slow
task test:full                          # the setup scripts end to end (hours)
DISTRO=arch task test:static            # one distribution only (debian, ubuntu, arch or macos)
DISTRO=macos task test:functions        # macOS in a tart VM (not part of the default run)
```

- `tests/debian/Dockerfile` builds a `base` image (`apt_repositories.sh` and
  `basic_packages.sh` run) and a `runtimes` image (plus `install_python`,
  `install_node`, `install_go`, `install_cargo`, `install_ruby`), running as
  the non-root user `tester` with passwordless `sudo`. The repository is
  copied last, so only changed steps are rebuilt.
- `tests/archlinux/Dockerfile` has the same layout: `os` runs
  `archlinux/basic_packages` (several GB, `ollama-cuda` brings CUDA),
  `toolchains` adds `install_python`, `install_node` and `configure_rust`
  (extracted from `archlinux/functions` with `declare -f`), and `runtimes`
  copies the repository. `bootstrap` sets `DisableSandbox` in `pacman.conf`
  (pacman 7's download sandbox cannot be set up inside a container); the
  setup scripts keep it on a real machine.
- `tests/mac/vm.sh <stage> <bats file> [bats args]` is the macOS
  counterpart of the Dockerfiles: stages `fresh` (the cirruslabs
  `macos-tahoe-base` image, user `admin` with passwordless `sudo`, plus
  bats and jq), `base` (`install_brew_packages`) and `runtimes`
  (`install_cargo`, `install_python`, `install_node`, `install_ruby`) are
  local tart VMs named after a hash of their inputs, so a stage is rebuilt
  only when they change. Each run clones the stage, copies the repository
  (shared read-only) to `~/git/installation`, runs bats with the PATH of
  `tests/mac/env.sh` and deletes the clone. `test:packages` uses `base`,
  `test:functions` `runtimes` and `test:full` `fresh`; `tests/mac/static.bats`
  needs no Mac and runs in the Debian static image.
- `mac/setup.sh` is checkout-aware like `debian/setup.sh` (it clones the
  repository to `~/git/installation` when piped through `curl`), and
  `IS_VM=true` (set automatically when `kern.hv_vmm_present` is 1) skips
  `mas`, `set_display_more_space`, cloning `repo_list`, `.vim`, dotfiles and
  the Xcode licence.
- `debian/setup.sh` uses the files of the checkout it runs from (keep it at
  `~/git/installation`, which `debian/functions` reads) and downloads them
  from `master` only when piped through `curl`. `IS_CONTAINER=true` (set
  automatically when `/.dockerenv` exists) skips snaps, group changes,
  desktop packages, cloning `repo_list` and dotfiles.
  `archlinux/user_setup.sh` is checkout-aware the same way, and its
  `IS_CONTAINER` also skips the ui packages, the AUR (yay), VS Code
  extensions, the i3 configs and systemctl.
- `tests/debian/functions.bats`, `tests/archlinux/functions.bats` and
  `tests/mac/functions.bats` have one
  test per step of `install_all`, named after the function or script;
  `static.bats` fails when a step has no test. Pinned tools are checked with
  `check_pinned` (binary, pinned version, second run prints "is up-to-date"),
  others with `check_up_to_date` or `check_installed` (`helpers.bash` in the
  same directory). Tag a test that takes long with
  `# bats test_tags=slow`; `packages.bats` builds `yay` from the AUR with
  `makepkg` and checks the AUR list resolves with `yay -Si`.
- A step or package that cannot work on one distribution goes in that
  platform's `known_failures` (`<distro> <name> <reason>`; on Debian an apt
  source is `apt:<host>`), and the same reason in the "Platform differences"
  section of `README.md`.
- `test:functions DISTRO=ubuntu` needs a native linux/amd64 host (Docker
  Desktop's x86_64 emulation on Apple Silicon cannot extract tarballs under
  Ubuntu 26.04's glibc); the static and package tests cover Ubuntu anywhere.

---

## Code Style Guidelines

### Shell scripts

- **Shebang**: Use `#!/bin/bash` (not `/bin/sh` or `/usr/bin/env bash`).
  `mac/setup_initial.sh` is the only exception — it uses `#!/bin/zsh` because
  it runs before Bash is installed via Homebrew.
- **Indentation**: 2-space indentation inside function bodies. Use actual spaces
  (not tabs) in functions files. Top-level script statements are not indented.
- **Quoting**: Quote variable expansions whenever the value might contain spaces
  or be empty, e.g. `"$_DIR"`, `"${_REPO_DIRECTORY}"`. Bare expansions are
  acceptable for simple loop variables or well-known paths.
- **Variable naming**:
  - Local/temporary variables use `UPPER_SNAKE_CASE` for directory paths and
    version strings (e.g. `INSTALL_DIR`, `LOCAL_BIN`, `CURRENT_VERSION`).
  - Function-local variables that are more "implementation detail" use a leading
    underscore with either case: `_REPO_DIR`, `_status_code`, `_OS`, `_ARCH`.
  - Avoid `local` except in the Debian `functions` file where it is used
    sparingly.
- **Functions**: Named with `lower_snake_case`. Each install/update function is
  self-contained: it creates its own `INSTALL_DIR=$(mktemp -d)`, downloads
  artefacts there, installs them, and returns. No global side-effects beyond
  placing a binary in `LOCAL_BIN`.
- **Version guards**: Before downloading and installing a tool, check the
  currently installed version and skip if already up to date:
  ```bash
  if [[ -n "$(which tool)" ]]; then
    CURRENT_VERSION=$(tool --version | awk '{ ... }')
  fi
  if [ "$CURRENT_VERSION" == "$VERSION_OWNER_REPO" ]; then
    echo "tool ($CURRENT_VERSION) is up-to-date."
    return
  fi
  ```
- **Directory navigation**: Use `pushd $PWD` / `popd` pairs around blocks that
  change directory (`cd`). Never rely on the working directory being a specific
  location after a function returns.
- **curl flags**: Use `-sSL` for downloads (silent, show errors, follow
  redirects). Use `-fsSL` when a non-zero exit on HTTP error is desired.
- **sudo**: Prefix only the commands that actually require root. Do not run
  entire functions as root.
- **Comments**: Use `#` comments to label logical sections (e.g. `# chrome`,
  `# gcloud`, `# docker`). Comment out code that is temporarily disabled rather
  than deleting it, with a note explaining why.
- **Error handling**: Scripts do not use `set -e` globally. Individual
  operations that must not silently fail use explicit checks or `&&` chaining.
  Disable-and-continue patterns are preferred over aborting the whole setup.

### Package list files

- One entry per line, no trailing whitespace, no blank lines between entries.
- No comments inside list files (they are piped directly to `xargs`).
- `go_packages`: full module import paths including version suffix
  (`@latest`, `@master`, `@vX.Y.Z`).
- `versions_on_github.json`: `"owner/repo": "x.y.z"` format. Use the exact
  owner and repo names as they appear on GitHub.

### Makefile

- Targets are lowercase with hyphens: `print-latest-versions`.
- Tab-indented recipe lines (standard make syntax).

---

## Node.js

Node.js versions are managed by `n`, installed into `N_PREFIX=$HOME/n` (no
sudo); `$HOME/n/bin` is put on `PATH` by `.path` in the dotfiles repository.
Install or upgrade versions with `n` (`n lts`, `n install 22`). On macOS `n`
comes from Homebrew (`mac/brew_list`); `npm-list.txt` holds only global npm
packages, which go to `$HOME/.npm-global`. A Node.js found in `/usr/local` is
a leftover from running `n` without `N_PREFIX` and is not kept up to date.

---

## Conventions When Adding New Tools

Every new tool or application targets all three platforms (macOS, Arch Linux,
Debian), best effort. Before editing, look up how each platform can install
it, taking the first source that works:

- **Shared list** (`go_packages`, `cargo_packages`, `npm-list.txt`,
  `uv_tools_install.sh`, …) — one entry covers all three platforms.
- **macOS**: Homebrew core formula or cask; a third-party tap only when core
  lacks it, and the tap then goes in `mac/brew_trusted_taps`.
- **Arch**: official repository (`basic_packages`, or `ui_packages` for GUI
  apps), then the AUR (`aur_packages`, preferring a maintained `-bin`
  package).
- **Debian**: Debian stable via `apt` (`basic_packages.sh`, or
  `ui_packages.sh` for GUI apps), then a vendor apt repository added in
  `debian/apt_repositories.sh`, then a pinned GitHub release installed by a function in
  `debian/functions`.

Done when each platform either installs the tool or has a recorded reason it
cannot (no Linux build, Apple-silicon only, and so on), kept in the
"Platform differences" section of `README.md`, which also lists anything that
stays on fewer than three platforms.

1. **Pin the version** in `versions_on_github.json` using the
   `"owner/repo": "x.y.z"` format. Run `./print_latest_versions.sh` to
   populate the initial value.
2. **Add an install function** in the appropriate `functions` file
   (`functions_common` for cross-platform, `mac/functions`,
   `archlinux/functions`, or `debian/functions` for platform-specific).
3. **Call the function** from `install_all` and/or `update_all` in the same
   file.
4. **Add to the relevant list file** if the tool is managed via a package
   manager (`go_packages`, `cargo_packages`, `npm-list.txt`, etc.) rather than
   a custom download.
5. **Add a test** for each new step of `install_all` in
   `tests/debian/functions.bats`, `tests/archlinux/functions.bats` or
   `tests/mac/functions.bats` (see "Tests (Debian/Ubuntu)") and run it
   with `task test:functions -- <function>`.
