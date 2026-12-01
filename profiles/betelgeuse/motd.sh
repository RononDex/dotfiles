#! /bin/bash

cat /etc/profile.d/motd-banner.txt

echo ""

# Display disk usages
if [[ $- == *i* && -t 1 ]]; then
	printf '\nDisk usage:\n'
	printf '------------------------------------\n'

	df -h --output=pcent,used,size,avail,fstype,target \
		-x tmpfs -x devtmpfs -x overlay -x efivarfs |
		while read -r usage used size avail fstype mount; do
			[[ $usage =~ ^[0-9]+%$ ]] || continue

			filled=$((${usage%\%} * 20 / 100))
			if ((filled > 20)); then
				filled=20
			fi

			printf '%-18s %-6s [%.*s%.*s] %4s  %s / %s (%s free)\n' \
				"$mount" "$fstype" \
				"$filled" '####################' \
				"$((20 - filled))" '....................' \
				"$usage" "$used" "$size" "$avail"
		done
fi
