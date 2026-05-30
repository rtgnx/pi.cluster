#!/bin/sh

[ -n "${IS_CONTAINER:-}" ] && return 0
[ ! -e /proc/modules ] && return 0

stamp_dir=/run/runit
stamp_file="${stamp_dir}/02-kmods.ran"

mkdir -p "${stamp_dir}"
printf '%s\n' "$(date -u +%FT%TZ) start" >> "${stamp_file}"

msg "Loading kernel modules..."
modules-load -v | tee -a "${stamp_file}" | tr '\n' ' ' | sed 's:insmod [^ ]*/::g; s:\.ko\(\.gz\)\? ::g'
echo

printf '%s\n' "$(date -u +%FT%TZ) done" >> "${stamp_file}"
return 0
