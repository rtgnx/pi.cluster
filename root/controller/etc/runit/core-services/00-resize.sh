#!/bin/sh

stamp=/run/rootfs-resize.done
root_source="$(findmnt -n -o SOURCE / 2>/dev/null || true)"
[ "${root_source}" = "/dev/mmcblk0p2" ] || return 0
[ -b /dev/mmcblk0 ] || return 0
[ -b /dev/mmcblk0p2 ] || return 0
[ ! -e "${stamp}" ] || return 0

disk_sectors="$(blockdev --getsz /dev/mmcblk0)"
part_start="$(cat /sys/class/block/mmcblk0p2/start)"
part_sectors="$(blockdev --getsz /dev/mmcblk0p2)"
part_end="$((part_start + part_sectors))"

[ "${part_end}" -lt "${disk_sectors}" ] || return 0

if parted /dev/mmcblk0 --script 'resizepart 2 100%' && resize2fs /dev/mmcblk0p2; then
    : > "${stamp}"
fi

return 0
