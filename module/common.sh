# Shared by the KernelSU installer and the late-start service.
PANEL=/sys/devices/platform/soc/5e00000.qcom,mdss_mdp/drm/card0/card0-DSI-1/panelName
VENDOR_FP='motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys'
VENDOR_LIB=/vendor/lib64/libsdmcore.so
LEGACY=/data/adb/modules/g84_hdr_unlock
R=/data/adb/ksu/bin/resetprop
STOCK=e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362
PATCH=5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f
XML=caf68bec61887e04761c54878276d124ad9a5b6960e383c521452b8900ac3bfd

hash_ok() { [ "$(sha256sum "$1" 2>/dev/null | cut -d' ' -f1)" = "$2" ]; }

supported_device() {
  [ "$(getprop ro.product.device)" = bangkk ] &&
  [ "$(getprop ro.build.version.sdk)" = 37 ] &&
  [ "$(getprop ro.crdroid.version)" = 17.0 ] &&
  [ "$(getprop ro.vendor.build.fingerprint)" = "$VENDOR_FP" ] &&
  [ "$(cat "$PANEL" 2>/dev/null)" = tm_nt37703_U8_1080x2400_655_dsc_vdo ]
}

legacy_disabled() { [ ! -d "$LEGACY" ] || [ -f "$LEGACY/disable" ]; }

# Work on a private copy. Publish a complete, verified inode under a new
# name only after every check succeeds, including on a second installation.
stage_library() (
  src=$1
  dst=$2
  [ ! -e "$dst" ] && [ ! -L "$dst" ] || return 1
  tmp=$(mktemp "${dst}.XXXXXX") || return 1
  trap 'rm -f "$tmp"' EXIT
  cp "$src" "$tmp" || return 1
  if hash_ok "$tmp" "$STOCK"; then
    offset=$((0x42c60))
    old=$(od -An -tx1 -j "$offset" -N 4 "$tmp" | tr -d '[:space:]')
    [ "$old" = e8534539 ] || return 1
    # AArch64 little endian: 28 00 80 52.
    printf '\050\000\200\122' | dd of="$tmp" bs=1 seek="$offset" conv=notrunc 2>/dev/null || return 1
  fi
  # An existing v2.2 overlay may already expose the exact target bytes.
  hash_ok "$tmp" "$PATCH" || return 1
  ln "$tmp" "$dst" || return 1
)
