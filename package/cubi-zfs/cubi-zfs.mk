################################################################################
#
# cubi-zfs
#
# Buildroot 2026.05's package/zfs, renamed, with one change: no dependency on
# udev. Nerves manages /dev with devtmpfs alone (no BR2_PACKAGE_HAS_UDEV), and
# OpenZFS treats libudev as optional (config/user-libudev.m4). cubi resolves
# disk names from sysfs itself (docs/specs.md §2.10.3, §2.10.5).
#
# Keep in sync with Buildroot's package/zfs when nerves_system_br moves.
#
################################################################################

CUBI_ZFS_VERSION = 2.4.1
CUBI_ZFS_SOURCE = zfs-$(CUBI_ZFS_VERSION).tar.gz
CUBI_ZFS_SITE = https://github.com/openzfs/zfs/releases/download/zfs-$(CUBI_ZFS_VERSION)
CUBI_ZFS_SELINUX_MODULES = zfs
CUBI_ZFS_LICENSE = CDDL
CUBI_ZFS_LICENSE_FILES = LICENSE COPYRIGHT
CUBI_ZFS_CPE_ID_VENDOR = openzfs
CUBI_ZFS_CPE_ID_PRODUCT = openzfs

CUBI_ZFS_DEPENDENCIES = libaio openssl util-linux zlib libcurl linux

# sysvinit installs only a commented-out modules-load.d/ config file
CUBI_ZFS_CONF_OPTS = \
	--with-linux=$(LINUX_DIR) \
	--with-linux-obj=$(LINUX_DIR) \
	--disable-rpath \
	--disable-sysvinit

ifeq ($(BR2_PACKAGE_LIBTIRPC),y)
CUBI_ZFS_DEPENDENCIES += libtirpc
CUBI_ZFS_CONF_OPTS += --with-tirpc
else
CUBI_ZFS_CONF_OPTS += --without-tirpc
endif

ifeq ($(BR2_INIT_SYSTEMD),y)
# Installs the optional systemd generators, units, and presets files.
CUBI_ZFS_CONF_OPTS += --enable-systemd
else
CUBI_ZFS_CONF_OPTS += --disable-systemd
endif

ifeq ($(BR2_PACKAGE_PYTHON3),y)
CUBI_ZFS_DEPENDENCIES += python3 python-setuptools host-python-cffi host-python-packaging
CUBI_ZFS_CONF_ENV += \
	PYTHON=$(HOST_DIR)/bin/python3 \
	PYTHON_CPPFLAGS="`$(STAGING_DIR)/usr/bin/python3-config --includes`" \
	PYTHON_LIBS="`$(STAGING_DIR)/usr/bin/python3-config --ldflags`" \
	PYTHON_EXTRA_LIBS="`$(STAGING_DIR)/usr/bin/python3-config --libs --embed`" \
	PYTHON_SITE_PKG="/usr/lib/python$(PYTHON3_VERSION_MAJOR)/site-packages"
CUBI_ZFS_CONF_OPTS += --enable-pyzfs
else
CUBI_ZFS_CONF_OPTS += --disable-pyzfs --without-python
endif

ifeq ($(BR2_PACKAGE_LINUX_PAM),y)
CUBI_ZFS_DEPENDENCIES += linux-pam
CUBI_ZFS_CONF_OPTS += --enable-pam
else
CUBI_ZFS_CONF_OPTS += --disable-pam
endif

# Sets the environment for the `make` that will be run ZFS autotools checks.
CUBI_ZFS_CONF_ENV += \
	ARCH=$(KERNEL_ARCH) \
	CROSS_COMPILE="$(TARGET_CROSS)"
CUBI_ZFS_MAKE_ENV += \
	ARCH=$(KERNEL_ARCH) \
	CROSS_COMPILE="$(TARGET_CROSS)"

# ZFS userland tools are unfunctional without the Linux kernel modules.
CUBI_ZFS_MODULE_SUBDIRS = \
	module/avl \
	module/icp \
	module/lua \
	module/nvpair \
	module/spl \
	module/unicode \
	module/zcommon \
	module/zstd \
	module/zfs

# These requirements will be validated by zfs/config/kernel-config-defined.m4
define CUBI_ZFS_LINUX_CONFIG_FIXUPS
	$(call KCONFIG_DISABLE_OPT,CONFIG_DEBUG_LOCK_ALLOC)
	$(call KCONFIG_DISABLE_OPT,CONFIG_TRIM_UNUSED_KSYMS)
	$(call KCONFIG_ENABLE_OPT,CONFIG_CRYPTO_DEFLATE)
	$(call KCONFIG_ENABLE_OPT,CONFIG_ZLIB_DEFLATE)
	$(call KCONFIG_ENABLE_OPT,CONFIG_ZLIB_INFLATE)
endef

# Even though zfs builds a kernel module, it gets built directly by
# the autotools logic, so we don't use the kernel-module
# infrastructure.
$(eval $(autotools-package))
