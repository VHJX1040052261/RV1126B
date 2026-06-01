#!/usr/bin/env bash
#=============================================================================
# RV1126B Ubuntu 根文件系统 — 下载脚本
# 参照: 正点原子STM32MP257移植ubuntu24.04根文件系统（带桌面版）
#
# 步骤:
#   1. 下载 ubuntu-base tarball
#   2. 解压到 work/rootfs
#   3. 安装 qemu-user-static
#
# 只跑一次。完成后用 build_rootfs.sh 配置和打包。
#=============================================================================
set -Eeuo pipefail

BASE="${BASE:-$HOME/linux/RV1126B}"
ROOTFS_AREA="$BASE/_organized/07_Ubuntu根文件系统"
DOWNLOAD_DIR="$ROOTFS_AREA/download"
WORK_DIR="$ROOTFS_AREA/work"
LOG_DIR="$ROOTFS_AREA/logs"
TS="$(date +%F_%H-%M-%S)"
LOG="$LOG_DIR/download_${TS}.log"

ROOTFS_DIR="$WORK_DIR/rootfs"

R='\033[0;31m'; G='\033[0;32m'; Y='\033[1;33m'; B='\033[0;34m'; N='\033[0m'
log(){ echo -e "$*" | tee -a "$LOG"; }
info(){ log "${B}[INFO]${N} $*"; }
ok(){  log "${G}[ OK ]${N} $*"; }
warn(){ log "${Y}[WARN]${N} $*"; }
die(){ log "${R}[FAIL]${N} $*"; exit 1; }

mkdir -p "$DOWNLOAD_DIR" "$WORK_DIR" "$LOG_DIR"

info "=== RV1126B Ubuntu 根文件系统下载 ==="
info "日志: $LOG"

# ---- 跳过已下载 ----
if [ -d "$ROOTFS_DIR/bin" ] && [ -f "$ROOTFS_DIR/usr/bin/qemu-aarch64-static" ]; then
  ok "根文件系统已就绪: $ROOTFS_DIR"
  ok "如需重新下载请先删除此目录。"
  exit 0
fi

# ---- 检查工具 ----
command -v wget >/dev/null 2>&1 || die "缺少命令: wget (sudo apt install wget)"
command -v tar   >/dev/null 2>&1 || die "缺少命令: tar"

# ---- 自动选最新版本（只在需要下载时才联网）----
UBUNTU_MIRROR="${UBUNTU_MIRROR:-https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release}"
UBUNTU_TARBALL="${UBUNTU_TARBALL:-}"
if [ -z "$UBUNTU_TARBALL" ]; then
  info "检测最新 ubuntu-base 版本..."
  UBUNTU_TARBALL=$(wget -qO- "$UBUNTU_MIRROR/" 2>/dev/null | grep -oP 'ubuntu-base-24\.04\.[0-9]+-base-arm64\.tar\.gz' | sort -V | tail -1)
  [ -n "$UBUNTU_TARBALL" ] || die "无法检测最新版本，请检查网络: $UBUNTU_MIRROR"
fi

info "镜像: $UBUNTU_MIRROR/$UBUNTU_TARBALL"
info "存放: $DOWNLOAD_DIR"
info "解压: $ROOTFS_DIR"

# ---- 步骤1: 下载 ----
if [ -f "$DOWNLOAD_DIR/$UBUNTU_TARBALL" ]; then
  ok "安装包已存在: $DOWNLOAD_DIR/$UBUNTU_TARBALL"
else
  info "步骤1/3: 下载 $UBUNTU_TARBALL ..."
  wget -c -P "$DOWNLOAD_DIR" "$UBUNTU_MIRROR/$UBUNTU_TARBALL"
  ok "下载完成"
fi

# ---- 步骤2: 解压 ----
info "步骤2/3: 解压到 $ROOTFS_DIR ..."
sudo rm -rf "$ROOTFS_DIR"
sudo mkdir -p "$ROOTFS_DIR"
sudo tar -xpf "$DOWNLOAD_DIR/$UBUNTU_TARBALL" -C "$ROOTFS_DIR"
ok "解压完成 ($(sudo du -sh "$ROOTFS_DIR" | cut -f1))"

# ---- 步骤3: 安装 qemu ----
info "步骤3/3: 安装 qemu-user-static 并复制到 rootfs ..."
sudo apt-get install -y qemu-user-static 2>/dev/null || true
sudo cp /usr/bin/qemu-aarch64-static "$ROOTFS_DIR/usr/bin/"
ok "qemu-aarch64-static 已就位"

ok "=== 下载完成 ==="
ok "根文件系统: $ROOTFS_DIR"
echo ""
echo "下一步: bash scripts/build_rootfs.sh"
