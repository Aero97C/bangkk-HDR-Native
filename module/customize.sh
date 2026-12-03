# KernelSU sources this file after extracting the module into MODPATH.
[ "${KSU:-}" = true ] || abort "Install with KernelSU Manager."
. "$MODPATH/common.sh" || abort "Missing module compatibility checks."
supported_device || abort "Requires Moto G84 bangkk, TM NT37703, crDroid 17.0 and vendor V1TCS35H.88-16-8."
legacy_disabled || abort "Disable the legacy g84_hdr_unlock module and reboot first."
[ -x "$R" ] && grep -qw overlay /proc/filesystems || abort "Requires KernelSU resetprop and kernel OverlayFS support."
for marker in pending blocked; do
  [ ! -e "/data/adb/g84-hdr-v2/state/$marker" ] || abort "Previous HDR transaction is $marker. See the recovery guide."
done
hash_ok "$MODPATH/payload/display_port_129.xml" "$XML" || abort "Display XML failed SHA-256 verification."

ui_print "- Preparing the display library from this device"
stage_library "$VENDOR_LIB" "$MODPATH/payload/libsdmcore.so" || abort "Cannot stage a verified display library. Check the firmware and active vendor overlays."
set_perm "$MODPATH/activate.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/payload/libsdmcore.so" 0 0 0644
ui_print "- Library verified. Activation waits for the next boot and first unlock."
