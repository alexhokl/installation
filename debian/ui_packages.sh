#!/bin/bash

sudo ACCEPT_EULA=Y apt install -y \
		byzanz \
		calibre \
		code \
		darktable \
		deskflow \
		flameshot \
		fonts-noto-cjk \
		freerdp3-x11 \
		google-chrome-stable \
		handbrake \
		i3 \
		i3blocks \
		i3lock \
		kiwix \
		network-manager-l2tp-gnome \
		network-manager-pptp-gnome \
		pavucontrol \
		qutebrowser \
		rofi \
		rxvt-unicode \
		scrot \
		suckless-tools \
		vlc \
		xcompmgr

sudo apt install -y signal-desktop
# proton-vpn-gnome-desktop comes from the Proton VPN repository added in apt_repositories.sh
sudo apt install -y proton-vpn-gnome-desktop
# torbrowser-launcher is in contrib, which may not be enabled
sudo apt install -y torbrowser-launcher
# pgadmin4-desktop comes from the pgAdmin repository added in apt_repositories.sh
sudo apt install -y pgadmin4-desktop
