#!/usr/bin/env bash
# RV1126B incremental U-Boot build with live progress.
# Default behavior preserves historical build outputs and intermediate files.
# It only rebuilds files changed since the previous build.
set -Eeuo pipefail

BASE="/home/alientek/linux/RV1126B"
SDK="$BASE/rv1126b_linux6.1_release"
DEFCONFIG="${DEFCONFIG:-tl1126_evm_defconfig}"
LOG_DIR="$BASE/build-logs"
TS="$(date +%F_%H-%M-%S)"
LOG="$LOG_DIR/uboot_${TS}.log"
LATEST="$LOG_DIR/uboot_latest.log"

RED="\033[0;31m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; BLUE="\033[0;34m"; NC="\033[0m"
info(){ echo -e "${BLUE}[INFO]${NC} $*"; }
ok(){ echo -e "${GREEN}[ OK ]${NC} $*"; }
warn(){ echo -e "${YELLOW}[WARN]${NC} $*"; }
fail(){ echo -e "${RED}[FAIL]${NC} $*"; }
final_success(){
  echo
  echo -e "${GREEN}============================================================${NC}"
  echo -e "${GREEN}[编译成功]${NC} $*"
  echo -e "${GREEN}============================================================${NC}"
}
final_failure(){
  echo
  echo -e "${RED}============================================================${NC}"
  echo -e "${RED}[编译失败]${NC} $*"
  echo -e "${RED}============================================================${NC}"
}

usage(){
  cat <<EOF
Usage: $0 [--check-only] [--defconfig NAME]

Default behavior:
  Incremental build only. The script does not run cleanall, clean-uboot, mrproper,
  distclean, or rm -rf against SDK build outputs. Historical object files and
  generated artifacts are preserved so only changed files are rebuilt.

Default:
  DEFCONFIG=$DEFCONFIG

Examples:
  $0
  $0 --check-only
  $0 --defconfig tl1126_evm_defconfig

Outputs:
  live log: $LATEST
  expected artifacts:
    $SDK/u-boot/uboot.img
    $SDK/u-boot/rv1126b_spl_loader_*.bin
EOF
}

CHECK_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only) CHECK_ONLY=1; shift ;;
    --defconfig) DEFCONFIG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown arg: $1"; usage; exit 2 ;;
  esac
done

mkdir -p "$LOG_DIR"
: > "$LOG"
ln -sfn "$LOG" "$LATEST"
exec > >(stdbuf -oL tee -a "$LOG") 2> >(stdbuf -oL tee -a "$LOG" >&2)
trap 'final_failure "U-Boot 编译失败。失败行: $LINENO。日志: $LOG"; exit 1' ERR

info "RV1126B U-Boot build start: $(date '+%F %T')"
info "Base: $BASE"
info "SDK: $SDK"
info "Defconfig: $DEFCONFIG"
info "Log: $LOG"

if [ ! -d "$SDK" ]; then
  fail "SDK directory missing: $SDK"
  exit 1
fi
cd "$SDK"

info "Checking required files..."
[ -x ./build.sh ] || { fail "build.sh missing or not executable"; exit 1; }
[ -d u-boot ] || { fail "u-boot directory missing"; exit 1; }
[ -x u-boot/make.sh ] || { fail "u-boot/make.sh missing or not executable"; exit 1; }
[ -f "device/rockchip/.chips/rv1126b/${DEFCONFIG}" ] || warn "Defconfig file not found at expected path, build.sh may still know it: $DEFCONFIG"

info "Checking important commands..."
for c in bash make gcc g++ git python3 perl bc bison flex tar gzip awk sed grep; do
  if command -v "$c" >/dev/null 2>&1; then printf "  %-10s %s\n" "$c" "$(command -v "$c")"; else echo "  $c MISSING"; fi
done
if ! command -v python >/dev/null 2>&1; then
  warn "python command missing. Creating local SDK shim .hermes-bin/python -> python3 for this build only."
  mkdir -p "$BASE/.hermes-bin"
  ln -sfn "$(command -v python3)" "$BASE/.hermes-bin/python"
  export PATH="$BASE/.hermes-bin:$PATH"
fi

info "Disk/memory snapshot:"
df -h "$BASE" || true
free -h || true

if [ "$CHECK_ONLY" = 1 ]; then
  ok "Check-only complete. No build executed."
  exit 0
fi

info "Step 1/3: apply SDK defconfig: ./build.sh lunch:$DEFCONFIG"
./build.sh "lunch:$DEFCONFIG"

info "Step 2/3: dry-run U-Boot target, to validate command path"
./build.sh uboot:dry-run

info "Step 3/3: incremental U-Boot build with live output: ./build.sh uboot"
info "Historical build outputs are preserved; only changed files should be rebuilt by make/vendor scripts."
START=$(date +%s)
./build.sh uboot
END=$(date +%s)

info "Build command finished in $((END-START)) seconds. Verifying U-Boot outputs..."
UBOOT_IMG="$SDK/u-boot/uboot.img"
SPL_LOADER="$(find "$SDK/u-boot" -maxdepth 1 -type f -name 'rv1126b_spl_loader*.bin' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2- || true)"

if [ -s "$UBOOT_IMG" ]; then
  ok "U-Boot image generated: $UBOOT_IMG"
  ls -lh "$UBOOT_IMG"
  file "$UBOOT_IMG" || true
  sha256sum "$UBOOT_IMG" || true
else
  fail "Expected U-Boot image missing or empty: $UBOOT_IMG"
  find "$SDK/u-boot" -maxdepth 2 \( -name 'uboot.img' -o -name 'rv1126b_spl_loader*.bin' -o -name '*loader*.bin' \) -printf '%TY-%Tm-%Td %TH:%TM %s %p\n' 2>/dev/null | sort | tail -80 || true
  exit 1
fi

if [ -n "$SPL_LOADER" ] && [ -s "$SPL_LOADER" ]; then
  ok "SPL loader generated: $SPL_LOADER"
  ls -lh "$SPL_LOADER"
  file "$SPL_LOADER" || true
  sha256sum "$SPL_LOADER" || true
else
  fail "Expected rv1126b_spl_loader*.bin missing or empty in $SDK/u-boot"
  find "$SDK/u-boot" -maxdepth 1 -type f -name '*loader*.bin' -printf '%TY-%Tm-%Td %TH:%TM %s %p\n' 2>/dev/null | sort | tail -80 || true
  exit 1
fi

ok "U-Boot build succeeded. Log saved: $LOG"
ok "Latest log symlink: $LATEST"
final_success "U-Boot 编译成功。产物: $UBOOT_IMG；SPL: $SPL_LOADER；日志: $LOG"
