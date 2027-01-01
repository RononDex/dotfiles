#!/bin/bash
# Void Linux Install
scriptDir="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

cp $scriptDir/overrides/packages.list ~/packages/xbps-mini-builder/packages.list
sudo mkdir -p /etc/X11/xorg.conf.d/
sudo cp $scriptDir/overrides/xorg/20-keybord.conf /etc/X11/xorg.conf.d/20-keyboard.conf
sudo cp $scriptDir/overrides/xorg/30-mouse.conf /etc/X11/xorg.conf.d/30-mouse.conf
mkdir -p ~/.ssh
sudo mkdir /etc/dma
sudo cp $scriptDir/overrides/dma/dma.conf /etc/dma/dma.conf
cp $scriptDir/overrides/ssh/authorized_keys ~/.ssh/authorized_keys
sudo cp $scriptDir/overrides/ssh/sshd_config /etc/ssh/sshd_config
cp $scriptDir/overrides/mimeapps.list ~/.local/share/applications/mimeapps.list
sudo cp $scriptDir/overrides/mimeapps.list /usr/share/applications/defaults.list
sudo rm /usr/share/applications/mimeinfo.cache
rm ~/.local/share/applications/mimeinfo.cache
cp $scriptDir/overrides/dcronConfig ~/.config/customCronConfig
sudo cp $scriptDir/overrides/networking/interfaces /etc/network/interfaces
sudo mkdir -p /etc/mdadm
sudo cp $scriptDir/overrides/mdadm/mdadm.conf /etc/mdadm/mdadm.conf
sudo cp $scriptDir/overrides/docker/daemon.json /etc/docker/daemon.json
sudo cp ~/.files/restic/server-exclude-list /root/server-exclude-list
if [ ! -f /etc/wireguard/ATLANTIS-Net.conf]; then
	sudo cp $scriptDir/overrides/wireguard/ATLANTIS-Net.conf /etc/wireguard/ATLANTIS-Net.conf
fi
sudo cp $scriptDir/overrides/scripts/* /root/scripts/
sudo chmod 700 /etc/wireguard/ATLANTIS-Net.conf
sudo chmod -R +x /root/scripts/*
sudo mkdir -p /etc/samba
sudo cp $scriptDir/overrides/samba/smb.conf /etc/samba/smb.conf
sudo mkdir -p /data
sudo cp ~/.scripts/utilities/updateAndReboot /root/updateAndReboot
sudo cp ~/.scripts/backup/backupResticServer /root/backupResticServer

sudo cp $scriptDir/overrides/sysctl.conf /etc/sysctl.conf
sudo sysctl -p

echo "Installing stuff..."
sudo xbps-install -y linux-firmware-amd network-manager-applet firefox arc-theme arc-icon-theme nautilus
sudo xbps-install -y dunst libnotify notification-daemon dmenu pavucontrol nextcloud-client cabextract xf86-input-evdev
sudo xbps-install -y qemu virt-manager
sudo xbps-install -y python3-vdf protontricks vscode ckb-next vscode gnuplot
sudo xbps-install -y xf86-video-amdgpu vulkan-loader mesa cryptsetup tpm2-tss cronie mesa-vaapi mesa-vdpau mesa-vulkan-radeon mesa-dri
sudo xbps-install -y breeze breeze-cursors samba
sudo xbps-install -y mdadm wireguard tigervnc docker dma s-nail
sudo xbps-install -y smartmontools s-nail &&
	sudo install -Dm 644 "$scriptDir/overrides/smartd/smartd.conf" /etc/smartd/smartd.conf &&
	sudo install -Dm 755 "$scriptDir/overrides/smartd/smart-report" /usr/local/sbin/smart-report ||
	{
		echo "Failed to install SMART monitoring" >&2
		exit 1
	}

InstallYubiKeyStuff
SetupDotnet
SetupWireguardServer
SetupMariaMySqlDb
InstallDucDynDnsUpdateClient

if [ ! -f /etc/sv/dyndns-updater/env/NOIP_PASSWORD ]; then
	echo "Setting up dyndns user"
	id -u dyndns >/dev/null 2>&1 || sudo useradd -r dyndns

	sudo install -d -m 700 -o root -g root /etc/sv/dyndns-updater/env

	echo "DynDns Domain: "
	read -r dyndns_domain

	echo "DynDns User: "
	read -r dyndns_user

	echo "Password for $1 DynDns: "
	stty_orig=$(stty -g) # save original terminal setting.
	stty -echo           # turn-off echoing.
	read -r dyndns_passwd
	stty "$stty_orig"    # restore terminal setting.

	printf '%s' "$dyndns_domain" | sudo install -m 600 -o root -g root /dev/stdin /etc/sv/dyndns-updater/env/NOIP_HOSTNAMES
	printf '%s' "$dyndns_user" | sudo install -m 600 -o root -g root /dev/stdin /etc/sv/dyndns-updater/env/NOIP_USERNAME
	printf '%s' "$dyndns_passwd" | sudo install -m 600 -o root -g root /dev/stdin /etc/sv/dyndns-updater/env/NOIP_PASSWORD

	sudo install -m 755 -o root -g root /dev/stdin /etc/sv/dyndns-updater/run <<'EOF'
#!/bin/sh
exec chpst -e /etc/sv/dyndns-updater/env -u dyndns /usr/local/bin/noip-duc
EOF

fi

echo "Setting default apps overrides"
xdg-mime default nomacs.desktop image/jpeg
xdg-mime default nomacs.desktop image/png
xdg-mime default nomacs.desktop image/tiff
xdg-mime default nomacs.desktop image/jpg

echo "Enabling services ..."
EnableService sshd
EnableService mdadm
[ -L /var/service/smartd ] || EnableService smartd || exit 1
sudo sv restart smartd || exit 1
EnableService libvirtd
EnableService virtlockd
EnableService virtlogd
EnableService smbd
EnableService wireguard
EnableService docker
EnableService cronie
EnableService dyndns-updater

crontab ~/.config/customCronConfig
sudo crontab $scriptDir/overrides/defaultRootCronCfg

sudo groupadd ssh_access
sudo groupadd basicfilesharing

currentUser=$(whoami)
sudo usermod -a -G lp ${currentUser}
sudo usermod -a -G input ${currentUser}
sudo usermod -a -G video ${currentUser}
sudo usermod -a -G uucp ${currentUser}
sudo usermod -a -G users ${currentUser}
sudo usermod -a -G audio ${currentUser}
sudo usermod -a -G radio ${currentUser}
sudo usermod -a -G ssh_access ${currentUser}
sudo usermod -a -G basicfilesharing ${currentUser}
sudo usermod -a -G libvirt ${currentUser}
sudo usermod -a -G wheel ${currentUser}

chmod +x ~/.scripts/bashprofile

echo "Setting up vnc server ..."
sudo mkdir -p /etc/vnc/
sudo cp $scriptDir/overrides/vnc/config /etc/vnc/config
sudo mkdir -p /home/cobra/.vnc/
sudo cp $scriptDir/overrides/vnc/configCobra /home/cobra/.vnc/config
sudo cp $scriptDir/overrides/vnc/xstartupcobra /home/cobra/.vnc/xstartup
sudo chmod +x /home/cobra/.vnc/xstartup
sudo chown cobra:cobra /home/cobra/.vnc -R
