#!/bin/sh

set -e

FWUP_CONFIG=$NERVES_DEFCONFIG_DIR/fwup.conf

# Run the common post-image processing for nerves
$BR2_EXTERNAL_NERVES_PATH/board/nerves-common/post-createfs.sh $TARGET_DIR $FWUP_CONFIG

# kubex: the stage-1 initramfs, images/stage1.cpio.zst and stage1-dev.cpio.zst
# (kubex docs/specs.md §2.4). package/kubex-stage1 built the static busybox and
# gen_init_cpio; the archive is assembled on every build, so a change to
# stage1/init needs no package rebuild.
$NERVES_DEFCONFIG_DIR/stage1/mkstage1.sh \
    $BINARIES_DIR/stage1/busybox \
    $NERVES_DEFCONFIG_DIR/stage1/init \
    $HOST_DIR/bin/gen_init_cpio \
    $BUILD_DIR/kubex-stage1-image \
    $BINARIES_DIR
