#!/bin/sh

SetupQTTheming() (
	config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct"
	mkdir -p -- "$config_dir" || return 1
	printf '%s\n' '[Appearance]' 'style=kvantum' > "$config_dir/qt6ct.conf" || return 1

	InstallAurPackage "kvantum-theme-catppuccin-git"
)
