#!/bin/bash

# adds the vendor apt repositories that basic_packages.sh and ui_packages.sh
# install from; run via curl | bash or from a checkout by setup.sh, so
# variables from setup.sh are not inherited

sudo apt update
sudo apt install -y lsb-release

SOURCE_LIST_DIR=/etc/apt/sources.list.d
DISTRIBUTION=$(. /etc/os-release; echo $ID)
DISTRIBUTION_RELEASE=$(lsb_release -cs)
DISTRIBUTION_RELEASE_NO=$(. /etc/os-release; echo $VERSION_ID)
INSTALL_DIR=$(mktemp -d)
_ARCH=$(dpkg --print-architecture)

# chrome
curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor | sudo tee /usr/share/keyrings/chrome.google.gpg > /dev/null
echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/chrome.google.gpg] https://dl.google.com/linux/chrome/deb/ stable main" | sudo tee $SOURCE_LIST_DIR/google-chrome.list

# gcloud
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee $SOURCE_LIST_DIR/google-cloud-sdk.list
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor | sudo tee /usr/share/keyrings/cloud.google.gpg > /dev/null

# docker
echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/docker.gpg] https://download.docker.com/linux/${DISTRIBUTION} ${DISTRIBUTION_RELEASE} stable" | sudo tee $SOURCE_LIST_DIR/docker.list
curl -fsSL https://download.docker.com/linux/${DISTRIBUTION}/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/docker.gpg > /dev/null

# kubectl
# apt.kubernetes.io has been shut down; pkgs.k8s.io is versioned per minor release
KUBERNETES_MINOR_VERSION=v1.37
curl -fsSL https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR_VERSION}/deb/Release.key | gpg --dearmor | sudo tee /usr/share/keyrings/kubernetes-apt-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR_VERSION}/deb/ /" | sudo tee $SOURCE_LIST_DIR/kubernetes.list

# yubico
# echo "deb http://ppa.launchpad.net/yubico/stable/ubuntu wily main" | sudo tee $SOURCE_LIST_DIR/yubico.list
# echo "deb-src http://ppa.launchpad.net/yubico/stable/ubuntu wily main" | sudo tee -a $SOURCE_LIST_DIR/yubico.list
# sudo apt-key adv --keyserver hkp://p80.pool.sks-keyservers.net:80 --recv-keys 3653E21064B19D134466702E43D5C49532CBA1A9

# spotify
# echo "deb http://repository.spotify.com stable non-free" | sudo tee $SOURCE_LIST_DIR/spotify
# curl -sS https://download.spotify.com/debian/pubkey.gpg | sudo apt-key add -

# Microsoft azure-cli, dotnet core, vscode, mssql-tools
# azure-cli has no trixie repository (404 breaks apt update); it is installed via requirements.txt
# echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/azure-cli/ ${DISTRIBUTION_RELEASE} main" | sudo tee $SOURCE_LIST_DIR/azure-cli.list
echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/vscode stable main" | sudo tee $SOURCE_LIST_DIR/vscode.list
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | sudo tee /usr/share/keyrings/microsoft.gpg > /dev/null
# Microsoft GPG keys package
curl -sSL https://packages.microsoft.com/config/${DISTRIBUTION}/${DISTRIBUTION_RELEASE_NO}/packages-microsoft-prod.deb -o $INSTALL_DIR/packages-microsoft-prod.deb
sudo dpkg -i $INSTALL_DIR/packages-microsoft-prod.deb

# signal
echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/signal-desktop-keyring.gpg] https://updates.signal.org/desktop/apt xenial main" | sudo tee $SOURCE_LIST_DIR/signal.list
curl -sS https://updates.signal.org/desktop/apt/keys.asc | gpg --dearmor | sudo tee /usr/share/keyrings/signal-desktop-keyring.gpg > /dev/null

# tailscale
curl -fsSL https://pkgs.tailscale.com/stable/${DISTRIBUTION}/${DISTRIBUTION_RELEASE}.noarmor.gpg | sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg > /dev/null
curl -fsSL https://pkgs.tailscale.com/stable/${DISTRIBUTION}/${DISTRIBUTION_RELEASE}.tailscale-keyring.list | sudo tee $SOURCE_LIST_DIR/tailscale.list

# protonvpn
curl -fsSL https://repo.protonvpn.com/debian/dists/stable/main/binary-all/protonvpn-stable-release_1.0.10_all.deb -o $INSTALL_DIR/protonvpn-repo.deb
sudo dpkg -i $INSTALL_DIR/protonvpn-repo.deb

# pgadmin
curl -fsSL https://www.pgadmin.org/static/packages_pgadmin_org.pub | gpg --dearmor | sudo tee /usr/share/keyrings/packages-pgadmin-org.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/packages-pgadmin-org.gpg] https://ftp.postgresql.org/pub/pgadmin/pgadmin4/apt/${DISTRIBUTION_RELEASE} pgadmin4 main" | sudo tee $SOURCE_LIST_DIR/pgadmin4.list

# hashicorp (terraform)
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
echo "deb [arch=$_ARCH signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com ${DISTRIBUTION_RELEASE} main" | sudo tee $SOURCE_LIST_DIR/hashicorp.list

# helm
# baltocdn.com no longer serves the helm repository
curl -fsSL https://packages.buildkite.com/helm-linux/helm-debian/gpgkey | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/helm.gpg] https://packages.buildkite.com/helm-linux/helm-debian/any/ any main" | sudo tee $SOURCE_LIST_DIR/helm-stable-debian.list

# rex (Superlogical terminal multiplexer)
# Debian and Ubuntu have an unrelated rex ((R)?ex, Perl) with a higher
# version; the pin makes apt take rex from Superlogical only
curl -fsSL https://pkgs.superlogical.com/rex/keys/rex-archive-keyring.gpg | sudo install -m 0644 /dev/stdin /usr/share/keyrings/rex-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/rex-archive-keyring.gpg] https://pkgs.superlogical.com/rex/apt stable main" | sudo tee $SOURCE_LIST_DIR/rex.list
printf '%s\n' 'Package: rex' 'Pin: origin pkgs.superlogical.com' 'Pin-Priority: 1001' '' 'Package: rex' 'Pin: release *' 'Pin-Priority: -1' | sudo install -m 0644 /dev/stdin /etc/apt/preferences.d/rex

echo "wireshark-common wireshark-common/install-setuid boolean true" | sudo debconf-set-selections

# universe is an Ubuntu-only component; add-apt-repository comes from
# software-properties-common, which minimal installs lack
if [ "$DISTRIBUTION" = "ubuntu" ]; then
  sudo apt install -y software-properties-common
  sudo add-apt-repository -y universe
fi

sudo apt update
