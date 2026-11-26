#!/bin/bash

sudo apt update
sudo apt install -y lsb-release

SOURCE_LIST_DIR=/etc/apt/sources.list.d
DISTRIBUTION=$(. /etc/os-release; echo $ID)
DISTRIBUTION_RELEASE=$(lsb_release -cs)

# gcloud
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee $SOURCE_LIST_DIR/google-cloud-sdk.list
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor | sudo tee /usr/share/keyrings/cloud.google.gpg > /dev/null

# docker
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker.gpg] https://download.docker.com/linux/${DISTRIBUTION} ${DISTRIBUTION_RELEASE} stable" | sudo tee $SOURCE_LIST_DIR/docker.list
curl -fsSL https://download.docker.com/linux/${DISTRIBUTION}/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/docker.gpg > /dev/null

# kubectl
# apt.kubernetes.io has been shut down; pkgs.k8s.io is versioned per minor release
KUBERNETES_MINOR_VERSION=v1.37
curl -fsSL https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR_VERSION}/deb/Release.key | gpg --dearmor | sudo tee /usr/share/keyrings/kubernetes-apt-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR_VERSION}/deb/ /" | sudo tee $SOURCE_LIST_DIR/kubernetes.list

# tailscale
curl -fsSL https://pkgs.tailscale.com/stable/${DISTRIBUTION}/${DISTRIBUTION_RELEASE}.noarmor.gpg | sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg > /dev/null
curl -fsSL https://pkgs.tailscale.com/stable/${DISTRIBUTION}/${DISTRIBUTION_RELEASE}.tailscale-keyring.list | sudo tee $SOURCE_LIST_DIR/tailscale.list

# creates the wireshark group so the user can be added to it below
echo "wireshark-common wireshark-common/install-setuid boolean true" | sudo debconf-set-selections

sudo apt update
sudo apt -y upgrade

curl -sS https://raw.githubusercontent.com/alexhokl/installation/master/raspbian/packages.sh | bash

sudo usermod -aG docker $USER
sudo usermod -a -G wireshark $USER

sudo apt install --fix-broken -y
sudo apt autoremove -y
