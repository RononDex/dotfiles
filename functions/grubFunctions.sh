#!/bin/bash

SetupGrub() (
	set -o pipefail
	shopt -s nullglob

	local theme="graphite-default-${1:-1080p}"
	local resolution="${2:-1920x1080}"
	local disable_os_prober=true
	local packages=(grub efibootmgr mkinitcpio)
	if [[ ${3:-} == os-prober ]]; then
		packages+=(os-prober fuse3)
		disable_os_prober=false
	fi

	local efivars=/sys/firmware/efi/efivars
	if [[ ! -d $efivars || $(cat /sys/firmware/efi/fw_platform_size) != 64 ]]; then
		echo "GRUB installation requires 64-bit UEFI with firmware variables available." >&2
		return 1
	fi
	local secure_boot="$efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"
	if [[ -f $secure_boot ]]; then
		local secure_boot_state
		secure_boot_state=$(sudo od -An -tu1 -j4 -N1 "$secure_boot") || return 1
		if [[ ${secure_boot_state//[[:space:]]/} != 0 ]]; then
			echo "Secure Boot is active; the unsigned GRUB installer cannot replace the current loader." >&2
			return 1
		fi
	fi

	local esp
	esp=$(sudo bootctl --print-esp-path) || return 1
	if [[ -z $esp ]] || ! mountpoint -q -- "$esp"; then
		echo "Mount the EFI system partition before installing GRUB." >&2
		return 1
	fi
	if findmnt --fstab --mountpoint /boot >/dev/null && ! mountpoint -q /boot; then
		echo "Mount /boot before installing GRUB." >&2
		return 1
	fi

	sudo pacman -S --needed --noconfirm "${packages[@]}" || return 1
	local boot_abstraction
	boot_abstraction=$(sudo grub-probe --target=abstraction /boot) || return 1
	if [[ $boot_abstraction == *cryptodisk* ]]; then
		echo "GRUB needs an unencrypted /boot for this setup; Linux unlocks the encrypted root in the initramfs." >&2
		return 1
	fi

	InstallAurPackage "graphite-grub-theme-${theme#graphite-}" || return 1
	local theme_dir="/boot/grub/themes/$theme"
	sudo install -d -- "$theme_dir" || return 1
	sudo cp -rT -- "/usr/share/grub/themes/$theme" "$theme_dir" || return 1
	sudo test -s "$theme_dir/theme.txt" || return 1

	local kernels=(/usr/lib/modules/*/vmlinuz)
	if (( ${#kernels[@]} == 0 )); then
		echo "No installed Linux kernels found for GRUB." >&2
		return 1
	fi

	# Limine can skip the standard presets and kernel copies. Recreate them with Arch's stock hook.
	printf '%s\n' "${kernels[@]}" |
		sudo env PATH=/usr/bin /usr/share/libalpm/scripts/mkinitcpio install || return 1
	local kernel pkgbase
	for kernel in "${kernels[@]}"; do
		[[ -f ${kernel%/*}/pkgbase ]] || continue
		read -r pkgbase < "${kernel%/*}/pkgbase" || return 1
		if [[ ! -s /boot/vmlinuz-$pkgbase || ! -s /boot/initramfs-$pkgbase.img ]]; then
			echo "Missing standard /boot kernel or initramfs for $pkgbase; check its mkinitcpio preset." >&2
			return 1
		fi
	done

	local defaults grub_config
	defaults=$(mktemp) || return 1
	trap 'rm -f -- "$defaults"' EXIT
	grub_config=$(sudo mktemp /boot/grub/.grub.cfg.XXXXXX) || return 1
	trap 'rm -f -- "$defaults"; sudo rm -f -- "$grub_config" "$grub_config.new"' EXIT

	{
		cat "${BASH_SOURCE[0]%/*}/../defaults/.files/grub" || return 1
		printf '\nGRUB_THEME="%s/theme.txt"\n' "$theme_dir"
		printf 'GRUB_GFXMODE="%s,auto"\n' "$resolution"
		printf 'GRUB_DISABLE_OS_PROBER=%s\n' "$disable_os_prober"
	} > "$defaults" || return 1
	if ! sudo cmp -s -- "$defaults" /etc/default/grub; then
		sudo install -m 644 --backup=numbered -- "$defaults" /etc/default/grub || return 1
	fi

	sudo grub-mkconfig -o "$grub_config" || return 1
	sudo grub-script-check "$grub_config" || return 1
	if ! sudo grep -Eq '^[[:space:]]*linux(efi)?[[:space:]]' "$grub_config" ||
		! sudo grep -Eq '^[[:space:]]*initrd(efi)?[[:space:]]' "$grub_config" ||
		! sudo grep -Eq '^[[:space:]]*set theme=.*graphite-' "$grub_config"; then
		echo "GRUB configuration is missing the Linux boot entry, initramfs, or Graphite theme." >&2
		return 1
	fi
	sudo mv -fT -- "$grub_config" /boot/grub/grub.cfg || return 1
	sudo grub-install --target=x86_64-efi --efi-directory="$esp" --bootloader-id=GRUB || return 1

	# Remove the pacman hook override so kernel upgrades use Arch's standard /boot paths.
	if pacman -Qq limine-mkinitcpio-hook >/dev/null 2>&1; then
		sudo pacman -R --noconfirm limine-mkinitcpio-hook || return 1
	fi
)
