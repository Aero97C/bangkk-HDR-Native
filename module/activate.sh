#!/system/bin/sh
# Moto G84 HDR Late Activator v2.2
# Safe principle: boot stock, activate only after boot+unlock, never unmount live /vendor after display stack reload.
umask 077
MOD=/data/adb/modules/g84_hdr_late
BASE=/data/adb/g84-hdr-v2
RAM=$BASE/ram
STATE=$BASE/state
R=/data/adb/ksu/bin/resetprop
STOCK=e7228ea6b5c4eccd56e7fe2102367626a6d81f89c66206a2b7a60bf372865362
PATCH=5ea2295e411454a4cb377e19fb56a88cf74138d71c5711b6f6a8f960ce5fd11f
XML=caf68bec61887e04761c54878276d124ad9a5b6960e383c521452b8900ac3bfd
PANEL=/sys/devices/platform/soc/5e00000.qcom,mdss_mdp/drm/card0/card0-DSI-1/panelName
COMPOSER=vendor.qti.hardware.display.composer

mkdir -p "$BASE" "$STATE" || exit 1
chmod 0700 "$BASE" "$STATE" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id) || exit 1

log() { echo "$(date '+%F %T') $*"; }
hash_ok() { [ "$(sha256sum "$1" 2>/dev/null | cut -d' ' -f1)" = "$2" ]; }
mark() { printf '%s
' "$BOOT" > "$STATE/$1.tmp" && mv -f "$STATE/$1.tmp" "$STATE/$1" && sync; }
vendor_count() { awk '$5=="/vendor"{n++} END{print n+0}' /proc/self/mountinfo; }
owned() {
  [ "$(vendor_count)" = 2 ] &&
  awk -v r="$RAM/upper" '$5=="/vendor" && / - overlay / && index($0,"upperdir="r","){ok=1} END{exit !ok}' /proc/self/mountinfo
}
services() {
  [ "$(getprop init.svc.$COMPOSER)" = running ] &&
  [ "$(getprop init.svc.surfaceflinger)" = running ] &&
  [ "$(getprop init.svc.zygote)" = running ] &&
  pidof system_server >/dev/null &&
  pidof surfaceflinger >/dev/null &&
  pidof vendor.qti.hardware.display.composer-service >/dev/null
}
stock_disk() {
  "$R" -p persist.sys.sf.native_mode 1 >/dev/null 2>&1 &&
  [ "$("$R" -P persist.sys.sf.native_mode 2>/dev/null)" = 1 ]
}
preflight() {
  [ "$(getprop sys.boot_completed)" = 1 ] &&
  [ "$(getprop sys.user.0.ce_available)" = true ] &&
  [ "$(cat "$PANEL" 2>/dev/null)" = tm_nt37703_U8_1080x2400_655_dsc_vdo ] &&
  [ "$(getprop ro.vendor.build.fingerprint)" = 'motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys' ] &&
  [ "$(vendor_count)" = 1 ] &&
  hash_ok /vendor/lib64/libsdmcore.so "$STOCK" &&
  hash_ok "$MOD/payload/libsdmcore.so" "$PATCH" &&
  hash_ok "$MOD/payload/display_port_129.xml" "$XML" &&
  grep -q overlay /proc/filesystems &&
  [ -x "$R" ] &&
  services
}
health() (
  services || return 1
  hash_ok /vendor/lib64/libsdmcore.so "$PATCH" || return 1
  hash_ok /vendor/etc/displayconfig/display_port_129.xml "$XML" || return 1
  [ "$(getprop persist.sys.sf.native_mode)" = 0 ] || return 1
  [ "$(getprop vendor.display.hwc_disable_hdr)" = 0 ] || return 1
  [ "$(getprop ro.surface_flinger.has_HDR_display)" = true ] || return 1
  cfg=$(/system/bin/timeout 6 /system/bin/am get-config </dev/null 2>/dev/null) || return 1
  printf '%s\n' "$cfg" | grep -q widecg-highdr || return 1
  # Avoid passing potentially >128 KiB diagnostic output as a single argv.
  hdir=$(mktemp -d "$STATE/health.XXXXXX") || return 1
  trap 'rm -rf "$hdir"' EXIT
  /system/bin/timeout 6 /system/bin/dumpsys SurfaceFlinger </dev/null > "$hdir/sf" 2>/dev/null || return 1
  grep -q 'HWC Support:.*hdr10=true.*hlg=true' "$hdir/sf" || return 1
  /system/bin/timeout 8 /system/bin/dumpsys display </dev/null > "$hdir/display" 2>/dev/null || return 1
  grep -q 'mLoadedFrom=/vendor/etc/displayconfig/display_port_129.xml' "$hdir/display" || return 1
  grep -q 'mHdrBrightnessData=HdrBrightnessData' "$hdir/display" || return 1
  grep -Eq 'hdrSdrRatio [0-9]' "$hdir/display" || return 1
)
prepare_overlay() {
  rm -rf "$RAM"
  mkdir -p "$RAM" || return 1
  mount -t tmpfs -o size=16m,mode=0755 tmpfs "$RAM" || return 1
  mkdir -p "$RAM/upper/lib64" "$RAM/upper/etc/displayconfig" "$RAM/work" "$RAM/view" || return 1
  chmod 0755 "$RAM/upper" "$RAM/upper/lib64" "$RAM/upper/etc" "$RAM/upper/etc/displayconfig" "$RAM/view" || return 1
  chown 0:2000 "$RAM/upper" "$RAM/upper/lib64" "$RAM/upper/etc" "$RAM/upper/etc/displayconfig" || return 1
  cp "$MOD/payload/libsdmcore.so" "$RAM/upper/lib64/libsdmcore.so" || return 1
  cp "$MOD/payload/display_port_129.xml" "$RAM/upper/etc/displayconfig/display_port_129.xml" || return 1
  chmod 0644 "$RAM/upper/lib64/libsdmcore.so" "$RAM/upper/etc/displayconfig/display_port_129.xml" || return 1
  chown 0:2000 "$RAM/upper/lib64/libsdmcore.so" "$RAM/upper/etc/displayconfig/display_port_129.xml" || return 1
  chcon u:object_r:vendor_file:s0 "$RAM/upper" "$RAM/upper/lib64" "$RAM/upper/lib64/libsdmcore.so" || return 1
  chcon u:object_r:vendor_configs_file:s0 "$RAM/upper/etc" "$RAM/upper/etc/displayconfig" "$RAM/upper/etc/displayconfig/display_port_129.xml" || return 1
}
check_view() {
  V=$1
  for d in "$V" "$V/lib64" "$V/etc" "$V/etc/displayconfig"; do
    [ "$(stat -c '%a %u:%g' "$d")" = '755 0:2000' ] || return 1
  done
  [ "$(stat -c '%a %u:%g' "$V/lib64/libsdmcore.so")" = '644 0:2000' ] || return 1
  [ "$(stat -c '%a %u:%g' "$V/etc/displayconfig/display_port_129.xml")" = '644 0:2000' ] || return 1
  hash_ok "$V/lib64/libsdmcore.so" "$PATCH" &&
  hash_ok "$V/etc/displayconfig/display_port_129.xml" "$XML" &&
  [ -x "$V/bin/hw/vendor.qti.hardware.display.composer-service" ] &&
  [ -d "$V/lib64/egl" ]
}
wait_service() {
  name=$1
  n=0
  while [ "$n" -lt 30 ]; do
    [ "$(getprop init.svc.$name)" = running ] && return 0
    sleep 1
    n=$((n+1))
  done
  return 1
}
reload_stack() {
  /system/bin/timeout 5 setprop ctl.restart "$COMPOSER" || return 1
  sleep 3
  wait_service "$COMPOSER" || return 1
  /system/bin/timeout 5 setprop ctl.restart surfaceflinger || return 1
  sleep 3
  wait_service surfaceflinger || return 1
  /system/bin/timeout 5 setprop ctl.restart zygote || return 1
  sleep 8
  wait_service zygote || return 1
}
wait_health() {
  # After zygote/system_server restart this ROM can take >30s before Binder/display services settle.
  n=0
  while [ "$n" -lt 24 ]; do
    if health; then return 0; fi
    sleep 5
    n=$((n+1))
  done
  return 1
}
observe_stable() {
  # Require 45 consecutive seconds with healthy services. If a process respawns, restart the stability window.
  stable=0
  last=""
  total=0
  while [ "$total" -lt 120 ]; do
    if health; then
      now="$(pidof system_server) $(pidof surfaceflinger) $(pidof vendor.qti.hardware.display.composer-service)"
      if [ -n "$last" ] && [ "$now" = "$last" ]; then
        stable=$((stable+5))
      else
        stable=0
        last="$now"
      fi
      [ "$stable" -ge 45 ] && return 0
    else
      stable=0
      last=""
    fi
    sleep 5
    total=$((total+5))
  done
  return 1
}
safe_block_next_boot() {
  log "DEFERRED FAILSAFE: current live overlay left untouched; next boot forced stock"
  touch "$MOD/disable"
  mark blocked
  stock_disk || true
  rm -f "$STATE/pending" "$STATE/active"
  sync
}
cleanup_before_reload() {
  # Safe only before any display service has been restarted against this overlay.
  if owned; then /system/bin/timeout 8 umount /vendor || return 1; fi
  if awk -v p="$RAM/view" '$5==p{ok=1} END{exit !ok}' /proc/self/mountinfo; then
    /system/bin/timeout 5 umount "$RAM/view" || return 1
  fi
  if awk -v p="$RAM" '$5==p{ok=1} END{exit !ok}' /proc/self/mountinfo; then
    /system/bin/timeout 5 umount "$RAM" || return 1
  fi
  rm -rf "$RAM"
}
activate_worker() {
  set -e
  [ -f "$STATE/pending" ] && [ "$(cat "$STATE/pending")" = "$BOOT" ]
  preflight
  log "STEP prepare"
  prepare_overlay
  mount -t overlay overlay -o lowerdir=/vendor,upperdir="$RAM/upper",workdir="$RAM/work" "$RAM/view"
  check_view "$RAM/view"
  umount "$RAM/view"
  log "STEP staged metadata validated"
  mount -t overlay overlay -o lowerdir=/vendor,upperdir="$RAM/upper",workdir="$RAM/work" /vendor
  owned
  check_view /vendor
  log "STEP vendor overlay verified"
  stock_disk
  "$R" -n persist.sys.sf.native_mode 0
  "$R" -n vendor.display.hwc_disable_hdr 0
  "$R" -n ro.surface_flinger.has_HDR_display true
  mark reloaded
  log "STEP reload display stack"
  reload_stack
  log "STEP wait health up to 120s"
  wait_health
  log "STEP health reached"
  observe_stable
  log "STEP stable 45s"
}
case "${1:-}" in
  --check) health && log "HEALTH PASS"; exit $?;;
  --preflight) preflight && log "PREFLIGHT PASS"; exit $?;;
  --worker) activate_worker; exit $?;;
esac

exec >> "$BASE/activation.log" 2>&1
LOCKDIR="$STATE/lock.$BOOT"
mkdir "$LOCKDIR" 2>/dev/null || exit 0
trap 'rmdir "$LOCKDIR" 2>/dev/null || true' EXIT

[ ! -e "$MOD/disable" ] || exit 0

# Previous failed transactions never auto-retry.
if [ -e "$STATE/blocked" ] || [ -e "$STATE/pending" ]; then
  log "Previous blocked/pending transaction: refusing automatic activation"
  touch "$MOD/disable"
  stock_disk || true
  exit 1
fi

while [ "$(getprop sys.boot_completed)" != 1 ] || [ "$(getprop sys.user.0.ce_available)" != true ]; do
  [ ! -e "$MOD/disable" ] || exit 0
  sleep 5
done
sleep 5

[ ! -e "$MOD/disable" ] || exit 0
if [ "$(cat "$STATE/active" 2>/dev/null)" = "$BOOT" ]; then
  log "Already active this boot"
  exit 0
fi

if ! preflight; then
  log "PREFLIGHT FAILED: no mutation"
  mark blocked
  touch "$MOD/disable"
  stock_disk || true
  exit 1
fi

mark pending || exit 1
rm -f "$STATE/reloaded"
log "BEGIN HDR v2.2 transaction"

if ! /system/bin/timeout -k 5 300 /system/bin/sh "$MOD/activate.sh" --worker; then
  if [ -e "$STATE/reloaded" ]; then
    safe_block_next_boot
  else
    log "FAIL BEFORE DISPLAY RELOAD: live rollback allowed"
    cleanup_before_reload || true
    stock_disk || true
    "$R" -n persist.sys.sf.native_mode 1 || true
    "$R" -n vendor.display.hwc_disable_hdr 1 || true
    "$R" -n ro.surface_flinger.has_HDR_display false || true
    mark blocked
    touch "$MOD/disable"
    rm -f "$STATE/pending"
    sync
  fi
  exit 1
fi

# Final health, then force persistent next-boot value to stock while keeping this boot HDR.
if ! health; then
  safe_block_next_boot
  exit 1
fi
stock_disk || { safe_block_next_boot; exit 1; }
"$R" -n persist.sys.sf.native_mode 0 || { safe_block_next_boot; exit 1; }
sleep 3
[ "$("$R" -P persist.sys.sf.native_mode 2>/dev/null)" = 1 ] || { safe_block_next_boot; exit 1; }
health || { safe_block_next_boot; exit 1; }

mark active || { safe_block_next_boot; exit 1; }
rm -f "$STATE/pending" "$STATE/reloaded" "$STATE/blocked"
sync
log "COMMIT HDR v2.2: stable, healthy, next boot stock-safe"

