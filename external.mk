# kubex-specific Buildroot packages (see Config.in).
include $(sort $(wildcard $(NERVES_DEFCONFIG_DIR)/package/*/*.mk))
