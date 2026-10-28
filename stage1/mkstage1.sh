#!/bin/sh
#
# Assembles the stage-1 initramfs (kubex docs/specs.md §2.4), called from
# post-createfs.sh:
#
#   mkstage1.sh BUSYBOX INIT_TEMPLATE GEN_INIT_CPIO WORK_DIR OUTPUT_DIR
#
# Writes OUTPUT_DIR/stage1.cpio.zst (prod: a failure reboots after 10 s) and
# OUTPUT_DIR/stage1-dev.cpio.zst (dev: a failure drops to a shell). The
# archive is built with the kernel's gen_init_cpio, so /dev/console needs no
# root, and with a fixed timestamp, so it is reproducible.
#
# /kubex is shipped empty: the kernel does not create parent directories when
# it unpacks an initrd, so iPXE's `initrd … /kubex/token` needs it to exist.

set -e

BUSYBOX=$1
INIT_TEMPLATE=$2
GEN_INIT_CPIO=$3
WORK_DIR=$4
OUTPUT_DIR=$5

mkdir -p "$WORK_DIR" "$OUTPUT_DIR"

build() {
    mode=$1
    output=$2

    sed -e "s/@MODE@/$mode/" -e "s/@FAIL_DELAY@/10/" "$INIT_TEMPLATE" >"$WORK_DIR/init-$mode"

    cat >"$WORK_DIR/list-$mode" <<LIST
dir /bin 0755 0 0
file /bin/busybox $BUSYBOX 0755 0 0
dir /dev 0755 0 0
nod /dev/console 0600 0 0 c 5 1
file /init $WORK_DIR/init-$mode 0755 0 0
dir /kubex 0700 0 0
dir /newroot 0755 0 0
dir /proc 0555 0 0
dir /sys 0555 0 0
LIST

    "$GEN_INIT_CPIO" -t 0 "$WORK_DIR/list-$mode" >"$WORK_DIR/stage1-$mode.cpio"
    zstd -q -19 -f "$WORK_DIR/stage1-$mode.cpio" -o "$OUTPUT_DIR/$output"
}

build prod stage1.cpio.zst
build dev stage1-dev.cpio.zst
