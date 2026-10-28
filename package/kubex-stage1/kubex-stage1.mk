################################################################################
#
# kubex-stage1
#
# A static busybox for the stage-1 initramfs, built from Buildroot's busybox
# source with a minimal configuration (busybox.fragment on top of
# allnoconfig), plus the kernel's gen_init_cpio for the host. Buildroot's
# busybox patches all touch applets this configuration leaves out.
#
# post-createfs.sh assembles the archive (stage1/mkstage1.sh), so a change to
# stage1/init never needs this package rebuilt.
#
################################################################################

KUBEX_STAGE1_VERSION = $(BUSYBOX_VERSION)
KUBEX_STAGE1_SOURCE = $(BUSYBOX_SOURCE)
KUBEX_STAGE1_SITE = $(BUSYBOX_SITE)
KUBEX_STAGE1_DL_SUBDIR = busybox
KUBEX_STAGE1_LICENSE = GPL-2.0, bzip2-1.0.4
KUBEX_STAGE1_LICENSE_FILES = LICENSE archival/libarchive/bz/LICENSE
KUBEX_STAGE1_DEPENDENCIES = linux host-zstd
KUBEX_STAGE1_INSTALL_TARGET = NO
KUBEX_STAGE1_INSTALL_IMAGES = YES

KUBEX_STAGE1_MAKE_OPTS = \
	AR="$(TARGET_AR)" \
	NM="$(TARGET_NM)" \
	RANLIB="$(TARGET_RANLIB)" \
	CC="$(TARGET_CC)" \
	ARCH=$(NORMALIZED_ARCH) \
	CROSS_COMPILE="$(TARGET_CROSS)"

KUBEX_STAGE1_FRAGMENT = $(KUBEX_STAGE1_PKGDIR)/busybox.fragment

define KUBEX_STAGE1_CONFIGURE_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) $(KUBEX_STAGE1_MAKE_OPTS) allnoconfig
	for opt in $$(grep -oE '^CONFIG_[A-Z0-9_]+' $(KUBEX_STAGE1_FRAGMENT)); do \
		$(SED) "s/^# $$opt is not set$$/$$opt=y/" $(@D)/.config || exit 1; \
	done
	yes '' | $(TARGET_MAKE_ENV) $(MAKE) -C $(@D) $(KUBEX_STAGE1_MAKE_OPTS) oldconfig
	for opt in $$(grep -oE '^CONFIG_[A-Z0-9_]+' $(KUBEX_STAGE1_FRAGMENT)); do \
		grep -q "^$$opt=y$$" $(@D)/.config || \
			{ echo "kubex-stage1: $$opt did not stick"; exit 1; }; \
	done
endef

define KUBEX_STAGE1_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) $(KUBEX_STAGE1_MAKE_OPTS) busybox
	$(HOSTCC) $(HOST_CFLAGS) $(HOST_LDFLAGS) -o $(@D)/gen_init_cpio \
		$(LINUX_DIR)/usr/gen_init_cpio.c
endef

define KUBEX_STAGE1_INSTALL_IMAGES_CMDS
	$(INSTALL) -D -m 0755 $(@D)/busybox $(BINARIES_DIR)/stage1/busybox
	$(INSTALL) -D -m 0755 $(@D)/gen_init_cpio $(HOST_DIR)/bin/gen_init_cpio
endef

$(eval $(generic-package))
