#!/usr/bin/env bash
set -eu

script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/update-compose.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
mkdir bin 'a failed project' 'b working project' 'c not a project'
touch 'a failed project/compose.yaml' 'b working project/docker-compose.yml'

cat >bin/podman <<'EOF'
#!/usr/bin/env bash
printf '%s: %s\n' "${PWD##*/}" "$*" >>"$CALLS"
[[ ${PWD##*/} != 'a failed project' ]]
EOF
chmod +x bin/podman

status=0
CALLS="$tmp/calls" PATH="$tmp/bin:$PATH" bash "$script" || status=$?
[[ $status == 1 ]]
diff -u - calls <<'EOF'
a failed project: compose pull
b working project: compose pull
b working project: compose up -d
EOF
