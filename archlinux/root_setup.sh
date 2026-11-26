#!/bin/bash

# sudoers ships with either (ALL) or (ALL:ALL) depending on the sudo version
sed -i -E 's/^# (%wheel ALL=\(ALL(:ALL)?\) ALL)/\1/' /etc/sudoers
sed -i -e 's/^#en_GB\.UTF-8/en_GB.UTF-8/' /etc/locale.gen
ln -sf /usr/share/zoneinfo/Asia/Hong_Kong /etc/localtime
locale-gen
echo LANG=en_GB.UTF-8 > /etc/locale.conf
echo alex-arch > /etc/hostname

# mkinitcpio defaults to systemd hooks, so use sd-encrypt (encrypt only works
# with the busybox udev hook); resume is handled by systemd
sed -i -e 's/block filesystems/block sd-encrypt lvm2 filesystems/g' /etc/mkinitcpio.conf
mkinitcpio -p linux
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=ArchLinux

