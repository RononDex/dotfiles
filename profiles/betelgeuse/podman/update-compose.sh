#!/usr/bin/env bash
set -eu
shopt -s nullglob

# The service sets the working directory to the parent of the Compose projects.
status=0
for project in ./*/; do
	if ! (
		cd -- "$project" || exit 1
		if [[ ! -f compose.yaml && ! -f compose.yml &&
			! -f docker-compose.yaml && ! -f docker-compose.yml ]]; then
			exit 0
		fi
		printf 'Updating %s\n' "$project"
		podman compose pull &&
			podman compose build --pull=always &&
			podman compose --parallel 1 up -d --force-recreate
	); then
		printf 'Update failed for %s\n' "$project" >&2
		status=1
	fi
done
exit "$status"
