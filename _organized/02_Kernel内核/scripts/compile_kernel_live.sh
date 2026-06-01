#!/usr/bin/env bash
# RV1126B incremental kernel build with live progress.
# Default behavior preserves historical build outputs and intermediate files.
# It only rebuilds files changed since the previous build.
set -Eeuo pipefail

BASE="/home/alientek/linux/RV1126B"
SDK="$BASE/rv1126b_linux6.1_release"
DEFCONFIG="${DEFCONFIG:-tl1126_evm_defconfig}"
JOBS="${JOBS:-$(nproc)}"
LOG_DIR="$BASE/build-logs"
TS="$(date +%F_%H-%M-%S)"
LOG="$LOG_DIR/kernel_${TS}.log"
LATEST="$LOG_DIR/kernel_latest.log"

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
Usage: $0 [--check-only] [--defconfig NAME] [--jobs N]

Default behavior:
  Incremental build only. The script does not run cleanall, clean-kernel, mrproper,
  distclean, or rm -rf against SDK build outputs. Historical object files and
  generated artifacts are preserved so only changed files are rebuilt.

Default:
  DEFCONFIG=$DEFCONFIG
  JOBS=$JOBS

Examples:
  $0
  $0 --check-only
  $0 --defconfig tl1126_evm_defconfig --jobs 6
  DEFCONFIG=tl1126_evm_defconfig JOBS=6 $0

Outputs:
  live log: $LATEST
  final boot image candidates:
    $SDK/output/firmware/boot.img
    $SDK/kernel-6.1/boot.img
    $SDK/kernel/boot.img
    $SDK/rockdev/boot.img
EOF
}

CHECK_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only) CHECK_ONLY=1; shift ;;
    --defconfig) DEFCONFIG="$2"; shift 2 ;;
    --jobs) JOBS="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown arg: $1"; usage; exit 2 ;;
  esac
done

mkdir -p "$LOG_DIR"
: > "$LOG"
ln -sfn "$LOG" "$LATEST"

# Send all output to both screen and log.
exec > >(stdbuf -oL tee -a "$LOG") 2> >(stdbuf -oL tee -a "$LOG" >&2)

trap 'final_failure "Kernel 编译失败。失败行: $LINENO。日志: $LOG"; exit 1' ERR

info "RV1126B kernel build start: $(date '+%F %T')"
info "Base: $BASE"
info "SDK: $SDK"
info "Defconfig: $DEFCONFIG"
info "Jobs: $JOBS"
info "Log: $LOG"

if [ ! -d "$SDK" ]; then
  fail "SDK directory missing: $SDK"
  fail "Expected it to be prepared before build."
  exit 1
fi
cd "$SDK"

info "Checking required files..."
[ -x ./build.sh ] || { fail "build.sh missing or not executable"; exit 1; }
[ -d kernel ] || [ -d kernel-6.1 ] || { fail "kernel directory missing"; exit 1; }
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
if ! command -v python2 >/dev/null 2>&1; then
  warn "python2 command missing. Continuing; kernel-only build often does not need it. If build fails, install python2 or adapt vendor scripts."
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

info "Step 2/3: dry-run kernel target, to validate config path"
./build.sh kernel:dry-run || warn "kernel:dry-run returned non-zero; continuing to real build because some vendor scripts do not support dry-run cleanly."

info "Step 3/3: incremental kernel build with live output: ./build.sh kernel"
info "Historical build outputs are preserved; only changed files should be rebuilt by make/vendor scripts."
info "You should now see CC/LD/DTC/Image progress directly in this terminal."
START=$(date +%s)
# Vendor build.sh controls parallelism internally; export common vars anyway.
export RK_JOBS="$JOBS"
export MAKEFLAGS="-j$JOBS"
./build.sh kernel
END=$(date +%s)

info "Build command finished in $((END-START)) seconds. Searching outputs..."
BOOT_CANDIDATES=(
  "$SDK/output/firmware/boot.img"
  "$SDK/kernel-6.1/boot.img"
  "$SDK/kernel/boot.img"
  "$SDK/rockdev/boot.img"
)
BOOT_FOUND=""
for candidate in "${BOOT_CANDIDATES[@]}"; do
  if [ -e "$candidate" ] || [ -L "$candidate" ]; then
    resolved="$(realpath "$candidate" 2>/dev/null || true)"
    if [ -n "$resolved" ] && [ -s "$resolved" ]; then
      BOOT_FOUND="$candidate"
      break
    fi
  fi
done

if [ -n "$BOOT_FOUND" ]; then
  ok "Kernel build succeeded. Valid boot image: $BOOT_FOUND"
  ls -lh "$BOOT_FOUND"
  realpath "$BOOT_FOUND" || true
  file "$(realpath "$BOOT_FOUND")" || true
  sha256sum "$(realpath "$BOOT_FOUND")" || true
else
  warn "No valid boot.img found in expected locations. Showing likely kernel outputs:"
  find "$SDK" -maxdepth 5 \( -name 'boot.img' -o -name 'Image' -o -name '*.dtb' \) -printf '%TY-%Tm-%Td %TH:%TM %s %p\n' 2>/dev/null | sort | tail -80 || true
  fail "Kernel build ended but no valid boot.img was found. Check log: $LOG"
  exit 1
fi

ok "Done. Log saved: $LOG"
ok "Latest log symlink: $LATEST"
final_success "Kernel 编译成功。产物: $BOOT_FOUND；日志: $LOG"
