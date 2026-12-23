This documents the installations of my machines.

## Testing

The Debian/Ubuntu and Arch Linux setups are tested in Docker
(`debian:trixie`, `ubuntu:26.04` and `archlinux:base-devel`, `linux/amd64`)
with [bats](https://github.com/bats-core/bats-core), run with
[Task](https://taskfile.dev) from `Taskfile.yaml`:

- `task test` runs the static checks, the package scripts and each step of
  `install_all` (without slow ones) on all three distributions
- `task test:functions -- install_go` runs the tests of some steps
- `task test:functions SLOW=true` includes the slow steps (Android Studio,
  VS Code extensions, Go and cargo packages)
- `task test:packages SLOW=true` includes installing the AUR packages
- `task test:full` runs `debian/setup.sh` and `archlinux/user_setup.sh` end
  to end
- `DISTRO=debian`, `DISTRO=ubuntu` or `DISTRO=arch` limits a target to one
  distribution
- `DISTRO=macos` runs the macOS tests (`tests/mac`): `test:static` in the
  Debian static image (also part of the default run), `test:packages`,
  `test:functions` and `test:full` in a throwaway macOS VM made with
  [tart](https://tart.run) (Apple silicon only; `brew trust --formula` on
  `openai/tools/softnet` and `openai/tools/tart`, then
  `brew install openai/tools/tart`), which the default run leaves out

Steps that cannot work on one distribution are listed with their reason in
`tests/debian/known_failures`, `tests/archlinux/known_failures` or
`tests/mac/known_failures`, and below
under "Platform differences". `test:functions DISTRO=ubuntu` needs a native
linux/amd64 host: on Apple Silicon, Docker Desktop's x86_64 emulation does not
implement a syscall that Ubuntu 26.04's glibc uses (`tar` fails with "Function
not implemented" when pyenv extracts Python; Debian's older glibc works). The
static and package tests cover Ubuntu on any host. The Arch images download
several GB for `ollama-cuda` (kept as-is, it brings the CUDA backend for
ollama), so their first build is slow.

`tests/mac/vm.sh` keeps each stage (`fresh`: the cirruslabs
`macos-tahoe-base` image plus bats; `base`: Homebrew formulae and casks;
`runtimes`: rust, python, node and ruby) as a local tart VM, rebuilt only when
its inputs change, and runs every test in a clone of it that is deleted
afterwards. The image is about 30 GB and the stages need up to 150 GB more of
disk; the first `base` build takes hours. `mac/setup.sh` sets `IS_VM=true` by
itself in a VM, which skips `mas`, the display, cloning `repo_list`, the
dotfiles and the Xcode licence.

## Platform differences

### Sources

Comparison of what each platform's setup installs. Sources: `mac/brew_list`, `mac/cask_list`, `mac/setup.sh` (incl. `mas`), `mac/functions`; `archlinux/basic_packages`, `aur_packages`, `ui_packages`, `user_setup.sh`, `archlinux/functions`; `debian/apt_repositories.sh`, `basic_packages.sh`, `desktop_packages.sh`, `ui_packages.sh`, `debian/setup.sh`, `debian/functions`. Shared lists and scripts (`go_packages`, `cargo_packages`, `requirements.txt`, `npm-list.txt`, `dotnet_tools`, VS Code extensions, `gem-list`, `gh_extensions`, `uv_tools_install.sh`) are used on all three, so a tool counts as present if any of them provides it (e.g. `git-delta`, `gitleaks`, `task`, `hey`, `wishlist`, `yt-dlp`, `icdiff`, `yq`, `d2`, `qq`, `rbac-lookup`, `ytt`, `yj`, `zns`, `spotify_player`, `cloudflare-speed-cli`, `powershell` are everywhere). krew and the `krew_list` plugins are everywhere too (Homebrew, pacman, or `install_krew` on Debian). Functions defined but never called (`install_asdf`, `install_yq`, `install_d2`, `install_glow`, `install_redis_cli`) do not count. Build libraries (`lib*-dev`), firmware, GNU replacements on macOS and init/system plumbing are left out.

### macOS only

- Apps (cask/mas): balenaetcher, bitwarden, Claude desktop, emclient (no Linux version), google-drive (no Linux client; Linux uses `rclone`), mactex, microsoft-office, microsoft-teams, opencode-desktop, oracle-jdk, sloth, spotify, Xcode, NextDNS, reMarkable, Windows App (Linux has freerdp instead), openvpn-connect (Linux has openvpn instead)
- uv tools: mlx-lm, mlx-vlm, mlx-audio (MLX targets Apple silicon)
- Nerd fonts
- macOS-specific: aerospace (≈ i3), displayplacer, mas, pinentry-mac, system `defaults` preferences, trusted Homebrew taps (`mac/brew_trusted_taps`)

### Arch Linux + Debian, not macOS

rclone (Google Drive clone), sshfs (mounting SFTP, Linux only), krew plugin `ingress-nginx` (no macOS arm64 build), indent (MacOS has it own version), Proton VPN (MacOS has it own version), qemu/virt-manager/ovmf, snapd, sane/scanning, cups-pdf, plus Linux desktop: i3, i3blocks, i3lock, rofi, scrot, xclip, xdotool, ufw, NetworkManager + l2tp (Debian adds libreswan, xl2tpd; Arch gets xl2tpd and an IPsec daemon through `networkmanager-l2tp`), blueman, light (i3 brightness keys), pavucontrol, rxvt-unicode (`$TERMINAL`), xcompmgr (`.Xprofile`), pcscd + ccid (smartcard; built into macOS), zram swap (`configure_zram` with zram-generator; macOS compresses memory by itself)

### macOS + Arch, not Debian

None.

### macOS + Debian, not Arch

None.

### Arch only

lightdm (Debian's preseed `desktop` task brings GDM), ollama-cuda (CUDA backend for ollama; on Debian ollama's `install.sh` adds the CUDA libraries when it finds an NVIDIA GPU)

### Debian only

pptp (PPTP VPN; Arch would need `networkmanager-pptp`, left out as PPTP's encryption is broken), byzanz (no longer in the AUR), suckless-tools (dmenu; i3 uses rofi), bridge-utils (`brctl` is superseded by `ip link`), helm via snap (also apt; Arch gets helm from pacman)

### Notes

- Debian only installs ripgrep when the distro is `debian`, not Ubuntu.
- `torbrowser-launcher` (`debian/ui_packages.sh`) is in Debian's `contrib` component, which the preseed does not enable, so it is not installed on Debian; Ubuntu has it in `universe`.
- SQL Server tools: macOS gets msodbcsql18 + go-sqlcmd; Arch gets msodbcsql + mssql-tools + go-sqlcmd; Debian gets msodbcsql18 + mssql-tools18 + go-sqlcmd. The ODBC-based `sqlcmd` and `bcp` from mssql-tools live in `/opt/mssql-tools18/bin`, which is not on `PATH`.
- Debian installs many tools from pinned GitHub releases in `debian/functions` (versions in `versions_on_github.json`); llama.cpp, opencode, zig, aws-cli and Google Antigravity follow their newest release instead of a pin.
- Debian's `bat` command is `batcat`; `debian/setup.sh` links it as `bat`.
- Slack desktop comes from the Mac App Store (`mas`) on macOS, the AUR on Arch and snap on Debian.
- Google Antigravity (the IDE, Antigravity 2.0 and the CLI `agy`) comes from casks on macOS and the AUR on Arch. On Debian, `debian/functions` downloads Google's `.deb` (2.0) and tarballs (IDE, CLI), looking up the newest release in Google's auto-updater manifests, because Google's apt repository has had no updates since IDE 1.23.2.
- PowerShell is the .NET global tool `powershell` on all three platforms, pinned in `dotnet_tools` (`<id>@<version>`) to 7.6.10: 7.7.0 crashes on start on macOS (it loads the Windows ETW library `api-ms-win-eventing-provider-l1-1-0.dll` in `PSEtwLog`) and needs .NET 11, while Debian and Arch ship .NET 10.
- flameshot, qutebrowser and darktable come from pinned GitHub release DMGs on macOS (`install_flameshot`, `install_qutebrowser`, `install_darktable` in `mac/functions`), as Homebrew disabled their casks for failing the Gatekeeper check; the functions clear the quarantine flag so the apps open.
- On macOS, `adb` comes from the Homebrew cask `android-platform-tools` (`mac/brew_list`), not from the Android SDK, so only one `adb` is installed (`flutter doctor` warns about multiple ones). Flutter looks for `adb` only inside the SDK, so after installing Android Studio, remove the SDK's copy and link Homebrew's in its place: `~/Library/Android/sdk/cmdline-tools/latest/bin/sdkmanager --uninstall platform-tools`, then `mkdir -p ~/Library/Android/sdk/platform-tools && ln -s /opt/homebrew/bin/adb ~/Library/Android/sdk/platform-tools/adb`. The Android Gradle Plugin does not count that folder as an installed platform-tools package and downloads one into `~/Library/Android/sdk/platform-tools-2` on every build, so also add `android.builder.sdkDownload=false` to `~/.gradle/gradle.properties`. With downloads off, a build that needs a missing SDK platform or build-tools version fails instead of installing it; install it with `sdkmanager`.
- kiwix-tools (`kiwix-serve`, `kiwix-manage`, `kiwix-search`) comes from pacman on Arch and apt on Debian. Homebrew has no formula, so on macOS `install_kiwix_tools` in `mac/functions` installs the pinned arm64 build from download.kiwix.org to `/usr/local/bin`.
- agento11y (Grafana coding agent observability) comes from the Homebrew tap `grafana/grafana` on macOS (`mac/brew_list`, built from source with Go). Neither pacman, the AUR nor apt has a package, so on Arch and Debian `install_agento11y` installs the pinned linux/amd64 GitHub release to `/usr/local/bin`. Its release tags are prefixed (`plugins/agento11y/v0.58.0`), which `print_latest_versions.sh` strips.
- Neovim formatters (`~/.vim/lua/config/format.lua`) use Homebrew paths on macOS and `$PATH` on Linux.
- On macOS, OpenSSH comes from Homebrew (`openssh` in `mac/brew_list`, 10.6+), ahead of Apple's `/usr/bin/ssh` on `PATH`. Apple's build lags behind upstream and its `/etc/ssh/crypto/apple.conf` puts the P-256 key exchange (`ecdh-sha2-nistp256`) first; the `KexAlgorithms` line in the dotfiles' `ssh/config` puts `mlkem768x25519-sha256` first instead (see the [NSA advisory write-up](https://words.filippo.io/nsa-advisory/)).
