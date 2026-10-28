################################################################################
#
# kubex-zfs
#
# Buildroot 2026.05's package/zfs, renamed, with one change: no dependency on
# udev. Nerves manages /dev with devtmpfs alone (no BR2_PACKAGE_HAS_UDEV), and
# OpenZFS treats libudev as optional (config/user-libudev.m4). kubex resolves
# disk names from sysfs itself (docs/specs.md §2.10.3, §2.10.5).
#
# Keep in sync with Buildroot's package/zfs when nerves_system_br moves.
#
################################################################################

KUBEX_ZFS_VERSION = 2.4.1
KUBEX_ZFS_SOURCE = zfs-$(KUBEX_ZFS_VERSION).tar.gz
KUBEX_ZFS_SITE = https://github.com/openzfs/zfs/releases/download/zfs-$(KUBEX_ZFS_VERSION)
KUBEX_ZFS_SELINUX_MODULES = zfs
KUBEX_ZFS_LICENSE = CDDL
KUBEX_ZFS_LICENSE_FILES = LICENSE COPYRIGHT
KUBEX_ZFS_CPE_ID_VENDOR = openzfs
KUBEX_ZFS_CPE_ID_PRODUCT = openzfs

KUBEX_ZFS_DEPENDENCIES = libaio openssl util-linux zlib libcurl linux

# sysvinit installs only a commented-out modules-load.d/ config file
KUBEX_ZFS_CONF_OPTS = \
	--with-linux=$(LINUX_DIR) \
	--with-linux-obj=$(LINUX_DIR) \
	--disable-rpath \
	--disable-sysvinit

ifeq ($(BR2_PACKAGE_LIBTIRPC),y)
KUBEX_ZFS_DEPENDENCIES += libtirpc
KUBEX_ZFS_CONF_OPTS += --with-tirpc
else
KUBEX_ZFS_CONF_OPTS += --without-tirpc
endif

ifeq ($(BR2_INIT_SYSTEMD),y)
# Installs the optional systemd generators, units, and presets files.
KUBEX_ZFS_CONF_OPTS += --enable-systemd
else
KUBEX_ZFS_CONF_OPTS += --disable-systemd
endif

ifeq ($(BR2_PACKAGE_PYTHON3),y)
KUBEX_ZFS_DEPENDENCIES += python3 python-setuptools host-python-cffi host-python-packaging
KUBEX_ZFS_CONF_ENV += \
	PYTHON=$(HOST_DIR)/bin/python3 \
	PYTHON_CPPFLAGS="`$(STAGING_DIR)/usr/bin/python3-config --includes`" \
	PYTHON_LIBS="`$(STAGING_DIR)/usr/bin/python3-config --ldflags`" \
	PYTHON_EXTRA_LIBS="`$(STAGING_DIR)/usr/bin/python3-config --libs --embed`" \
	PYTHON_SITE_PKG="/usr/lib/python$(PYTHON3_VERSION_MAJOR)/site-packages"
KUBEX_ZFS_CONF_OPTS += --enable-pyzfs
else
KUBEX_ZFS_CONF_OPTS += --disable-pyzfs --without-python
endif

ifeq ($(BR2_PACKAGE_LINUX_PAM),y)
KUBEX_ZFS_DEPENDENCIES += linux-pam
KUBEX_ZFS_CONF_OPTS += --enable-pam
else
KUBEX_ZFS_CONF_OPTS += --disable-pam
endif

# Sets the environment for the `make` that will be run ZFS autotools checks.
KUBEX_ZFS_CONF_ENV += \
	ARCH=$(KERNEL_ARCH) \
	CROSS_COMPILE="$(TARGET_CROSS)"
KUBEX_ZFS_MAKE_ENV += \
	ARCH=$(KERNEL_ARCH) \
	CROSS_COMPILE="$(TARGET_CROSS)"

# ZFS userland tools are unfunctional without the Linux kernel modules.
KUBEX_ZFS_MODULE_SUBDIRS = \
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
define KUBEX_ZFS_LINUX_CONFIG_FIXUPS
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
