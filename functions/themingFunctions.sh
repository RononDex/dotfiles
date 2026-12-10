#!/bin/sh

SetupQTTheming() (
	config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct"
	mkdir -p -- "$config_dir" || return 1
	printf '%s\n' '[Appearance]' 'style=kvantum' > "$config_dir/qt6ct.conf" || return 1

	InstallAurPackage "kvantum-theme-catppuccin-git"
)

SetupLimineTheming() {
	[ -f /usr/lib/limine/limine-common-functions ] || return 0

	sudo bash -s -- "$1" <<'BASH'
set -e
source /usr/lib/limine/limine-common-functions
load_config >/dev/null 2>&1 || exit 0
[[ -f "${ESP_PATH%/}/limine.conf" ]] || exit 0
initialize_header
mutex_lock limine-theme

config=$LIMINE_CONFIG_PATH
theme=$1
tmp=$(mktemp "${config}.theme.XXXXXX")
backup=
trap 'rm -f -- "$tmp" ${backup:+"$backup"}' EXIT

awk '
	function key(line) {
		if (!match(line, /^[[:space:]]*[[:alnum:]_]+[[:space:]]*:/)) return ""
		line = tolower(substr(line, 1, RLENGTH))
		gsub(/[[:space:]:]/, "", line)
		sub(/_colour/, "_color", line)
		return line
	}
	BEGIN {
		start = "# BEGIN managed Limine theme"
		end = "# END managed Limine theme"
		print start
	}
	FILENAME == ARGV[1] {
		if ($0 == start || $0 == end) exit 1
		if ($0 !~ /^[[:space:]]*(#.*)?$/) {
			option = key($0)
			if (option !~ /^(term_[a-z_]+|interface_(branding|help|resolution|rotation)[a-z_]*|wallpaper(_style)?|backdrop)$/) {
				print "Invalid Limine theme setting: " $0 > "/dev/stderr"
				exit 1
			}
			themed[option] = 1
		}
		print
		next
	}
	FNR == 1 { print end }
	/^[[:space:]]*\// { entry = 1 }
	!entry && $0 == start { managed = 1; next }
	!entry && $0 == end { managed = 0; next }
	!managed && (entry || !(key($0) in themed)) { print }
	END { if (!entry || managed) exit 1 }
' "$theme" "$config" > "$tmp"

if cmp -s -- "$config" "$tmp"; then
	exit 0
fi

printf 'Applying Limine theme to %s\n' "$config"
chmod --reference="$config" "$tmp"
if [[ "$ENABLE_ENROLL_LIMINE_CONFIG" == yes ]]; then
	backup=$(mktemp "${config}.theme-backup.XXXXXX")
	cp -p -- "$config" "$backup"
fi
sync -f "$tmp"
mv -fT -- "$tmp" "$config"
if [[ -n "$backup" ]] && ! enroll_config; then
	if ! mv -fT -- "$backup" "$config"; then
		printf 'Could not restore Limine config; backup is at %s\n' "$backup" >&2
		backup=
		exit 1
	fi
	enroll_config || printf '%s\n' "Could not re-enroll the restored Limine config" >&2
	exit 1
fi
sync -f "$config"
BASH
}
