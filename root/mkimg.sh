#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat >&2 <<'EOF'
usage: mkimg.sh NAME ROOTFS_DIR

Build a Raspberry Pi SD-card image from an already prepared rootfs directory.

Environment overrides:
  DISK_ID      MBR disk id / PARTUUID prefix, default: 2c2fb532
  IMAGE_SIZE   final image size in bytes, default: 2147483648
  BOOT_START   boot partition start sector, default: 2048
  BOOT_SECTORS boot partition size in sectors, default: 524288
  ROOT_START   root partition start sector, default: 526336
EOF
}

die() {
    printf 'mkimg: %s\n' "$*" >&2
    exit 1
}

need() {
    command -v "$1" >/dev/null 2>&1 || die "missing required tool: $1"
}

[ "$#" -eq 2 ] || {
    usage
    exit 2
}

NAME="$1"
ROOTFS_DIR="$2"

[ -d "${ROOTFS_DIR}" ] || die "rootfs directory does not exist: ${ROOTFS_DIR}"
[ -d "${ROOTFS_DIR}/boot" ] || die "rootfs has no /boot directory: ${ROOTFS_DIR}/boot"
[ -f "${ROOTFS_DIR}/boot/cmdline.txt" ] || die "rootfs has no /boot/cmdline.txt"

need sfdisk
need truncate
need mkfs.vfat
need mcopy
need mkfs.ext4
need dd
need tar
need sed

DISK_ID="${DISK_ID:-2c2fb532}"
IMAGE_SIZE="${IMAGE_SIZE:-2147483648}" # 2 GiB
SECTOR_SIZE=512

BOOT_START="${BOOT_START:-2048}"
BOOT_SECTORS="${BOOT_SECTORS:-524288}" # 256 MiB
ROOT_START="${ROOT_START:-526336}"

BOOT_SIZE=$((BOOT_SECTORS * SECTOR_SIZE))
ROOT_SIZE=$((IMAGE_SIZE - ROOT_START * SECTOR_SIZE))

[ "${ROOT_SIZE}" -gt 0 ] || die "root partition size is not positive"

WORK_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "${WORK_DIR}"
}
trap cleanup EXIT

IMG_FILE="/${NAME}.img"
VFAT_IMG="${WORK_DIR}/${NAME}.vfat"
EXT4_IMG="${WORK_DIR}/${NAME}.ext4"
ROOT_STAGE="${WORK_DIR}/rootfs"
BOOT_STAGE="${WORK_DIR}/boot"

mkdir -p "${ROOT_STAGE}" "${BOOT_STAGE}"

printf 'staging rootfs: %s\n' "${ROOTFS_DIR}"
tar -C "${ROOTFS_DIR}" \
    --one-file-system \
    --exclude ./dev \
    --exclude ./proc \
    --exclude ./sys \
    --exclude ./run \
    --exclude ./boot \
    -cpf - . | tar -C "${ROOT_STAGE}" -xpf -

mkdir -p \
    "${ROOT_STAGE}/boot" \
    "${ROOT_STAGE}/dev" \
    "${ROOT_STAGE}/proc" \
    "${ROOT_STAGE}/sys" \
    "${ROOT_STAGE}/run"

cat >"${ROOT_STAGE}/etc/fstab" <<EOF
PARTUUID=${DISK_ID}-02 / ext4 defaults,noatime 0 1
PARTUUID=${DISK_ID}-01 /boot vfat defaults 0 2
EOF

cp -a "${ROOTFS_DIR}/boot/." "${BOOT_STAGE}/"
sed -i "s#root=[^ ]*#root=PARTUUID=${DISK_ID}-02#" "${BOOT_STAGE}/cmdline.txt"

printf 'creating image: %s\n' "${IMG_FILE}"
truncate -s "${IMAGE_SIZE}" "${IMG_FILE}"
sfdisk "${IMG_FILE}" <<EOF
label: dos
label-id: 0x${DISK_ID}
unit: sectors

${BOOT_START},${BOOT_SECTORS},c,*
${ROOT_START},,83
EOF

printf 'creating boot filesystem: %s bytes\n' "${BOOT_SIZE}"
truncate -s "${BOOT_SIZE}" "${VFAT_IMG}"
mkfs.vfat -F32 -n BOOT "${VFAT_IMG}"
mcopy -i "${VFAT_IMG}" -s "${BOOT_STAGE}"/* ::

printf 'creating root filesystem: %s bytes\n' "${ROOT_SIZE}"
truncate -s "${ROOT_SIZE}" "${EXT4_IMG}"
mkfs.ext4 -F -L rootfs -d "${ROOT_STAGE}" "${EXT4_IMG}"

printf 'writing filesystems into image\n'
dd if="${VFAT_IMG}" of="${IMG_FILE}" bs="${SECTOR_SIZE}" seek="${BOOT_START}" conv=notrunc status=none
dd if="${EXT4_IMG}" of="${IMG_FILE}" bs="${SECTOR_SIZE}" seek="${ROOT_START}" conv=notrunc status=none
sync

printf 'created %s\n' "${IMG_FILE}"
