#!/bin/sh

set -e

# Create the Grub environment blocks
grub-editenv $BINARIES_DIR/grubenv_a create
grub-editenv $BINARIES_DIR/grubenv_a set boot=0
grub-editenv $BINARIES_DIR/grubenv_a set validated=0
grub-editenv $BINARIES_DIR/grubenv_a set booted_once=0

grub-editenv $BINARIES_DIR/grubenv_b create
grub-editenv $BINARIES_DIR/grubenv_b set boot=1
grub-editenv $BINARIES_DIR/grubenv_b set validated=0
grub-editenv $BINARIES_DIR/grubenv_b set booted_once=0

cp $BINARIES_DIR/grubenv_a $BINARIES_DIR/grubenv_a_valid
grub-editenv $BINARIES_DIR/grubenv_a_valid set booted_once=1
grub-editenv $BINARIES_DIR/grubenv_a_valid set validated=1

cp $BINARIES_DIR/grubenv_b $BINARIES_DIR/grubenv_b_valid
grub-editenv $BINARIES_DIR/grubenv_b_valid set booted_once=1
grub-editenv $BINARIES_DIR/grubenv_b_valid set validated=1

# Copy MBR boot code boot.img
cp $TARGET_DIR/lib/grub/i386-pc/boot.img $BINARIES_DIR

# Copy everything that's needed to build firmware images over to the
# output directory so that it can be bundled with the system image.
cp $NERVES_DEFCONFIG_DIR/grub.cfg $BINARIES_DIR

# Remove the Buildroot-generated grub.cfg so avoid confusion.
# We put our grub in the FAT filesystem at the beginning of the
# disk so that it exists across firmware updates.
rm -fr $TARGET_DIR/boot/grub/*

# Create the fwup ops script to handling MicroSD/eMMC operations at runtime
# NOTE: revert.fw is the previous, more limited version of this. ops.fw is
#       backwards compatible.
mkdir -p $TARGET_DIR/usr/share/fwup
NERVES_SYSTEM=$BASE_DIR $HOST_DIR/usr/bin/fwup -c -f $NERVES_DEFCONFIG_DIR/fwup-ops.conf -o $TARGET_DIR/usr/share/fwup/ops.fw
ln -sf ops.fw $TARGET_DIR/usr/share/fwup/revert.fw

# Copy the fwup includes to the images dir
cp -rf $NERVES_DEFCONFIG_DIR/fwup_include $BINARIES_DIR

# kubex: keep only what a node uses from OpenZFS (package/kubex-zfs). `make
# install` also ships its test suite (~34 MB), kernel headers, and the
# dracut/initramfs-tools/udev/sudoers integration and zed scripts of a
# distribution, none of which runs here: no init system, no udev, no package
# manager. Done here rather than in a package hook so that it also applies to
# incremental builds.
rm -rf \
    $TARGET_DIR/usr/share/zfs \
    $TARGET_DIR/usr/src/zfs-* \
    $TARGET_DIR/usr/lib/dracut \
    $TARGET_DIR/usr/share/initramfs-tools \
    $TARGET_DIR/lib/udev \
    $TARGET_DIR/etc/sudoers.d/zfs \
    $TARGET_DIR/etc/default/zfs \
    $TARGET_DIR/etc/zfs/zed.d \
    $TARGET_DIR/etc/zfs/zpool.d \
    $TARGET_DIR/etc/zfs/vdev_id.conf.*.example \
    $TARGET_DIR/usr/libexec/zfs \
    $TARGET_DIR/usr/sbin/zed \
    $TARGET_DIR/usr/sbin/ztest \
    $TARGET_DIR/usr/sbin/zinject \
    $TARGET_DIR/usr/sbin/zhack \
    $TARGET_DIR/usr/bin/raidz_test \
    $TARGET_DIR/usr/bin/zvol_wait
