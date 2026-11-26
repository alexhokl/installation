#!/bin/bash

# run via curl | bash from setup.sh, so variables from setup.sh are not inherited
DISTRIBUTION=$(. /etc/os-release; echo $ID)

sudo ACCEPT_EULA=Y apt install -y \
		bluez-tools \
		blueman \
		bridge-utils \
		openvpn \
		pptp-linux \
		qemu-system-x86 \
		virt-manager \
		xl2tpd

if [ "debian" = "${DISTRIBUTION}" ]; then
  sudo apt install -y \
    bluez-firmware \
    firmware-iwlwifi \
    peek
fi

