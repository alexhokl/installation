#!/bin/bash

# run via curl | bash from setup.sh, so variables from setup.sh are not inherited
DISTRIBUTION=$(. /etc/os-release; echo $ID)

sudo apt install -y kdiff3
sudo apt install -y libodbcinst2

sudo ACCEPT_EULA=Y DEBIAN_FRONTEND=noninteractive apt install -y \
	age \
	android-sdk-platform-tools \
	asciinema \
	autoconf \
	automake \
	bash-completion \
	bat \
	bison \
	build-essential \
	caddy \
	calcurse \
	cmake \
	containerd.io \
	default-jre-headless \
	dkms \
	dnsutils \
	docker-ce \
	docker-ce-cli \
	dotnet-sdk-10.0 \
	duf \
	exfat-fuse \
	exfatprogs \
	ffmpeg \
	ftp \
	g++ \
	gcc \
	gettext \
	git \
	glow \
	gnupg-agent \
	gnupg2 \
	google-cloud-cli \
	graphviz \
	gum \
	helm \
	hexyl \
	hopenpgp-tools \
	imagemagick \
	indent \
	jq \
	kcat \
	kubectl \
	kubectx \
	lcov \
	lib32stdc++6 \
	libapparmor-dev \
	libasound2-dev \
	libc6-dev \
	libcurl4-openssl-dev \
	libdbus-1-dev \
	libdbusmenu-gtk3-4 \
	liberror-perl \
	libexpat1-dev \
	libffi-dev \
	libgdbm-dev \
	libimage-exiftool-perl \
	libltdl-dev \
	libncurses-dev \
	libnss3-dev \
	libpq-dev \
	libreadline-dev \
	libreswan \
	libseccomp-dev \
	libsqlite3-dev \
	libssl-dev \
	libtool \
	libtool-bin \
	libuv1-dev \
	libvirt-clients \
	libvirt-daemon-system \
	libxml2-dev \
	libyaml-dev \
	libzip-dev \
	locales \
	luarocks \
	lynx \
	make \
	msodbcsql18 \
	mssql-tools18 \
	myrepos \
	neomutt \
	neovim \
	net-tools \
	network-manager \
	network-manager-l2tp \
	nnn \
	ocaml \
	opam \
	openssh-server \
	ovmf \
	pigz \
	pkg-config \
	postgresql-client \
	postgresql-client-common \
	powershell \
	printer-driver-cups-pdf \
	protobuf-compiler \
	rclone \
	redis-server \
	redis-tools \
	sane \
	sane-utils \
	scdaemon \
	silversearcher-ag \
	snapd \
	socat \
	ssh \
	sshfs \
	strace \
	tailscale \
	terraform \
	tmux \
	tree \
	trurl \
	tshark \
	ufw \
	unixodbc-dev \
	unzip \
	vim \
	webp \
	wget \
	xclip \
	xdotool \
	yarn \
	yubikey-manager \
	zip \
	zlib1g-dev

if [ "debian" = "${DISTRIBUTION}" ]; then
  sudo apt install -y \
    ripgrep
fi

