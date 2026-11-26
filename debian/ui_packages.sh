#!/bin/bash

sudo ACCEPT_EULA=Y apt install -y \
		byzanz \
		code \
		darktable \
		feh \
		freerdp3-x11 \
		google-chrome-stable \
		i3 \
		i3blocks \
		i3lock \
		network-manager-l2tp-gnome \
		network-manager-pptp-gnome \
		pavucontrol \
		rofi \
		rxvt-unicode \
		scrot \
		suckless-tools \
		xcompmgr

sudo apt install -y signal-desktop
# proton-vpn-gnome-desktop comes from the Proton VPN repository added in setup.sh
sudo apt install -y proton-vpn-gnome-desktop
# torbrowser-launcher is in contrib, which may not be enabled
sudo apt install -y torbrowser-launcher
