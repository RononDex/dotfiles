#!/usr/bin/env bash
set -eu
shopt -s nullglob

outdated_services() {
	local services=$1 ids details service image current_id target_id oneoff
	local -a outdated=()
	local -a containers=()

	ids=$(podman compose ps --quiet) || return 1
	[[ -n $ids ]] || return 0
	mapfile -t containers <<<"$ids"
	details=$(podman container inspect --format \
		'{{index .Config.Labels "io.podman.compose.service"}}|{{.ImageName}}|{{.Image}}|{{index .Config.Labels "com.docker.compose.oneoff"}}' \
		"${containers[@]}") || return 1

	while IFS='|' read -r service image current_id oneoff; do
		[[ -n $service && ${oneoff,,} != true ]] || continue
		[[ $'\n'"$services"$'\n' == *$'\n'"$service"$'\n'* ]] || continue

		if ! target_id=$(podman image inspect --format '{{.Id}}' "$image") ||
			[[ -z $target_id || -z $current_id ]]; then
			printf 'Cannot compare image IDs for %s (%s)\n' "$service" "$image" >&2
			return 1
		fi

		if [[ ${current_id#sha256:} != "${target_id#sha256:}" ]]; then
			outdated+=("$service")
		fi
	done <<<"$details"

	if ((${#outdated[@]})); then
		printf '%s\n' "${outdated[@]}" | sort -u
	fi
}

update_project() {
	local services outdated remaining
	local -a recreate=()

	podman compose pull || return 1
	podman compose build --pull=always || return 1
	services=$(podman compose config --services) || return 1
	outdated=$(outdated_services "$services") || return 1

	# podman-compose 1.6.0 does not recreate a container for an image change alone.
	if [[ -n $outdated ]]; then
		mapfile -t recreate <<<"$outdated"
		printf 'Recreating services with outdated images: %s\n' "${recreate[*]}"
		podman compose --parallel 1 up -d --force-recreate "${recreate[@]}" || return 1
	fi
	podman compose --parallel 1 up -d || return 1

	remaining=$(outdated_services "$services") || return 1
	if [[ -n $remaining ]]; then
		printf 'Services still using outdated images:\n%s\n' "$remaining" >&2
		return 1
	fi
}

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
		update_project
	); then
		printf 'Update failed for %s\n' "$project" >&2
		status=1
	fi
done
exit "$status"
