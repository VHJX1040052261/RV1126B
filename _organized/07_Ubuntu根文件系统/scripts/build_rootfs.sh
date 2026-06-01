#!/usr/bin/env bash
#=============================================================================
# RV1126B Ubuntu 根文件系统 — 编译脚本
# 参照: 正点原子STM32MP257移植ubuntu24.04根文件系统（带桌面版）
#
# 前置条件: 先运行 download_rootfs.sh
#
# 步骤（对照PDF）:
#   1. 换软件源 (Ubuntu 24.04 用 DEB822 .sources 格式)
#   2. 拷贝 SSL 证书 + 改权限
#   3. 挂载 proc/sys/dev + chroot
#   4. 配置 DNS
#   5. apt update + 安装基础软件
#   6. 配置串口登录
#   7. 设置 root 密码 + 主机名
#   8. 网络配置 (netplan)
#   9. 安装桌面环境
#   10. 卸载 chroot
#   11. 注入 SDK 内核模块
#   12. 打包 ext4 镜像 + 压缩包
#=============================================================================
set -Eeuo pipefail

# ---- 路径配置 ----
BASE="${BASE:-$HOME/linux/RV1126B}"
SDK="${SDK:-$BASE/rv1126b_linux6.1_release}"
ROOTFS_AREA="$BASE/_organized/07_Ubuntu根文件系统"
WORK_DIR="$ROOTFS_AREA/work"
OUTPUT_DIR="$ROOTFS_AREA/output"
LOG_DIR="$ROOTFS_AREA/logs"
TS="$(date +%F_%H-%M-%S)"
LOG="$LOG_DIR/build_${TS}.log"

ROOTFS_DIR="$WORK_DIR/rootfs"
ROOTFS_IMG="$OUTPUT_DIR/rv1126b_ubuntu24_rootfs.ext4"
ROOTFS_TGZ="$OUTPUT_DIR/rv1126b_ubuntu24_rootfs.tar.gz"

# ---- 可配置参数 ----
HOSTNAME="${HOSTNAME:-RV1126B}"
ROOT_PASSWORD="${ROOT_PASSWORD:-root}"
DESKTOP="${DESKTOP:-minimal}"

# ---- 颜色 ----
R='\033[0;31m'; G='\033[0;32m'; Y='\033[1;33m'; B='\033[0;34m'; N='\033[0m'
log(){ echo -e "$*" | tee -a "$LOG"; }
info(){ log "${B}[INFO]${N} $*"; }
ok(){  log "${G}[ OK ]${N} $*"; }
warn(){ log "${Y}[WARN]${N} $*"; }
die(){ log "${R}[FAIL]${N} $*"; exit 1; }

usage(){
  cat <<EOF
用法: build_rootfs.sh [选项]

  --desktop minimal|full|none   桌面环境 (默认: minimal)
  --hostname NAME               主机名 (默认: RV1126B)
  --password PASS               root 密码 (默认: root)
  -h, --help                   显示帮助

镜像大小自动计算：实际占用 + 256MB 余量，向上取 2 的整数次幂。
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --desktop)   DESKTOP="$2"; shift 2 ;;
    --hostname)  HOSTNAME="$2"; shift 2 ;;
    --password)  ROOT_PASSWORD=*** shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *) die "未知参数: $1" ;;
  esac
done

mkdir -p "$OUTPUT_DIR" "$LOG_DIR"

# ---- 前置检查 ----
info "=== RV1126B Ubuntu 24.04 根文件系统编译 ==="
info "根文件系统: $ROOTFS_DIR"
info "输出目录:   $OUTPUT_DIR"
info "桌面环境:   $DESKTOP"
info "主机名:     $HOSTNAME"
info "日志:       $LOG"

[ -d "$ROOTFS_DIR/bin" ] || die "根文件系统不存在: $ROOTFS_DIR。请先运行 download_rootfs.sh"
[ -f "$ROOTFS_DIR/usr/bin/qemu-aarch64-static" ] || die "qemu 未安装。请先运行 download_rootfs.sh"

# ---- 步骤1: 换软件源 (Ubuntu 24.04 DEB822 格式) ----
info "步骤1/12: 配置 apt 软件源 (阿里云镜像) ..."
sudo mkdir -p "$ROOTFS_DIR/etc/apt/sources.list.d"
sudo tee "$ROOTFS_DIR/etc/apt/sources.list.d/ubuntu.sources" >/dev/null <<'SOURCES'
Types: deb
URIs: http://mirrors.aliyun.com/ubuntu-ports/
Suites: noble noble-updates noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
SOURCES
# 删除旧格式 sources.list（避免冲突）
sudo rm -f "$ROOTFS_DIR/etc/apt/sources.list"
ok "软件源已配置"

# ---- 步骤2: 拷贝 SSL 证书 + 改权限 (PDF关键步骤) ----
info "步骤2/12: 拷贝 SSL 证书 ..."
sudo cp -r /etc/ssl/ "$ROOTFS_DIR/etc/"
sudo chmod 777 "$ROOTFS_DIR/"
ok "SSL 证书已拷贝"

# ---- 步骤3: 挂载 + chroot 准备 ----
info "步骤3/12: 挂载 proc/sys/dev ..."
sudo mount -t proc  proc  "$ROOTFS_DIR/proc"  || true
sudo mount -t sysfs sys   "$ROOTFS_DIR/sys"   || true
sudo mount -o bind /dev   "$ROOTFS_DIR/dev"   || true
sudo mount -o bind /dev/pts "$ROOTFS_DIR/dev/pts" || true
ok "已挂载"

# chroot 内执行的命令
run_in_rootfs(){
  sudo chroot "$ROOTFS_DIR" /bin/bash -c "$*"
}

# ---- 步骤4: DNS ----
info "步骤4/12: 配置 DNS ..."
run_in_rootfs "echo 'nameserver 8.8.8.8' > /etc/resolv.conf"
run_in_rootfs "echo 'nameserver 114.114.114.114' >> /etc/resolv.conf"
ok "DNS 已配置"

# ---- 步骤5: apt update + 基础软件 ----
info "步骤5/12: apt update + 安装基础软件 ..."
run_in_rootfs "apt update"
BASE_PKGS="sudo language-pack-en-base ssh net-tools ethtool iputils-ping htop vim bash-completion systemd can-utils i2c-tools usbutils pciutils"
run_in_rootfs "DEBIAN_FRONTEND=noninteractive apt install -y $BASE_PKGS"
ok "基础软件已安装"

# ---- 步骤6: 串口登录 (PDF关键步骤) ----
info "步骤6/12: 配置串口登录 ..."
SERIAL_SVC="$ROOTFS_DIR/lib/systemd/system/serial-getty@.service"
if [ -f "$SERIAL_SVC" ]; then
  sudo sed -i 's/^BindsTo=.*/BindsTo=dev-%i/' "$SERIAL_SVC"
  sudo sed -i 's|^ExecStart=.*|ExecStart=-/sbin/agetty -a root --keep-baud 115200,38400,9600 %I $TERM|' "$SERIAL_SVC"
  ok "串口登录已配置"
else
  warn "serial-getty@.service 不存在，跳过串口配置"
fi

# ---- 步骤7: root 密码 + 主机名 ----
info "步骤7/12: 设置 root 密码和主机名 ..."
run_in_rootfs "echo 'root:$ROOT_PASSWORD' | chpasswd"
run_in_rootfs "echo '$HOSTNAME' > /etc/hostname"
run_in_rootfs "echo '127.0.0.1 localhost' > /etc/hosts"
run_in_rootfs "echo '127.0.1.1 $HOSTNAME' >> /etc/hosts"
ok "root 密码和主机名已设置"

# ---- 步骤8: 网络配置 (netplan) ----
info "步骤8/12: 配置网络 (netplan) ..."
sudo mkdir -p "$ROOTFS_DIR/etc/netplan"
sudo tee "$ROOTFS_DIR/etc/netplan/01-rv1126b.yaml" >/dev/null <<NETPLAN
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
NETPLAN
ok "网络已配置 (DHCP)"

# ---- 步骤9: 桌面环境 ----
info "步骤9/12: 安装桌面环境 ..."
case "$DESKTOP" in
  full)
    info "安装 GNOME 完整桌面 (约3GB，需较长时间)..."
    run_in_rootfs "DEBIAN_FRONTEND=noninteractive apt install -y ubuntu-gnome-desktop"
    ;;
  minimal)
    info "安装轻量桌面 ubuntu-desktop-minimal + lightdm ..."
    run_in_rootfs "DEBIAN_FRONTEND=noninteractive apt install -y ubuntu-desktop-minimal lightdm xserver-xorg-video-fbdev xserver-xorg-input-libinput"
    ;;
  none)
    info "跳过桌面安装 (纯服务器版)"
    ;;
esac
run_in_rootfs "apt clean"
ok "桌面环境安装完成"

# ---- 卸载 chroot ----
info "步骤10/12: 卸载 chroot 挂载 ..."
sudo umount -l "$ROOTFS_DIR/dev/pts" 2>/dev/null || true
sudo umount -l "$ROOTFS_DIR/dev"     2>/dev/null || true
sudo umount -l "$ROOTFS_DIR/sys"     2>/dev/null || true
sudo umount -l "$ROOTFS_DIR/proc"    2>/dev/null || true
ok "已卸载"

# ---- 步骤11: SDK 内核模块 + 自动扩容服务 ----
info "步骤11/12: 注入 SDK 内核模块 + 配置自动扩容 ..."
if [ -d "$SDK" ] && [ -x "$SDK/build.sh" ]; then
  KDIR="$(readlink -f "$SDK/kernel" 2>/dev/null || echo "$SDK/kernel-6.1")"
  KVER="$(make -s -C "$KDIR" kernelrelease 2>/dev/null || echo "6.1.141")"
  info "内核: $KDIR ($KVER)"
  cd "$SDK"
  ./build.sh "lunch:tl1126_evm_defconfig" 2>&1 | tail -1
  ./build.sh kernel 2>&1 | tail -5
  sudo make -C "$KDIR" INSTALL_MOD_PATH="$ROOTFS_DIR" modules_install 2>&1 | tail -3
  MOD_COUNT=$(find "$ROOTFS_DIR/lib/modules/$KVER" -name '*.ko*' 2>/dev/null | wc -l)
  ok "内核模块已注入 ($MOD_COUNT 个, $KVER)"
else
  warn "SDK 不可用，跳过内核模块注入"
  KVER="unknown"
  MOD_COUNT=0
fi

# 自动扩容服务 — 首次启动扩容到满盘，然后自毁
info "配置首次启动自动扩容服务 (跑一次即自毁)..."
sudo mkdir -p "$ROOTFS_DIR/usr/local/sbin" "$ROOTFS_DIR/etc/systemd/system" "$ROOTFS_DIR/etc/systemd/system/multi-user.target.wants" "$ROOTFS_DIR/var/lib"
sudo tee "$ROOTFS_DIR/usr/local/sbin/auto-resize.sh" >/dev/null <<'RESIZE'
#!/bin/bash
set -euo pipefail
MARK=/var/lib/resize-done
LOG=/var/log/auto-resize.log
exec >> "$LOG" 2>&1
[ -e "$MARK" ] && { echo ">>> 已扩容过，跳过"; exit 0; }
echo ">>> 自动扩容开始: $(date '+%F %T')"
ROOT_SRC="$(findmnt -n -o SOURCE / || true)"
[ -n "$ROOT_SRC" ] && [ -b "$ROOT_SRC" ] || { echo ">>> 无法检测根设备: $ROOT_SRC"; exit 1; }
PKNAME="$(lsblk -no PKNAME "$ROOT_SRC" 2>/dev/null | head -n1 || true)"
PART_NUM="$(lsblk -no PARTN "$ROOT_SRC" 2>/dev/null | head -n1 || true)"
if [ -z "$PKNAME" ] || [ -z "$PART_NUM" ]; then
  case "$ROOT_SRC" in
    /dev/mmcblk*p*) DISK="/dev/$(basename "$ROOT_SRC" | sed -E 's/p[0-9]+$//')"; PART_NUM="$(basename "$ROOT_SRC" | sed -E 's/^.*p([0-9]+)$/\1/')" ;;
    /dev/sd*[0-9])   DISK="/dev/$(basename "$ROOT_SRC" | sed -E 's/[0-9]+$//')"; PART_NUM="$(basename "$ROOT_SRC" | sed -E 's/^.*[^0-9]([0-9]+)$/\1/')" ;;
    *) echo ">>> 不支持的设备名: $ROOT_SRC"; exit 1 ;;
  esac
else
  DISK="/dev/$PKNAME"
fi
echo ">>> 根设备: $ROOT_SRC, 磁盘: $DISK, 分区: $PART_NUM"
sgdisk -e "$DISK" 2>/dev/null || true
parted -s "$DISK" resizepart "$PART_NUM" 100%
partprobe "$DISK" 2>/dev/null || true
sleep 2
resize2fs "$ROOT_SRC"
touch "$MARK"
systemctl disable auto-resize.service 2>/dev/null || true
rm -f /etc/systemd/system/multi-user.target.wants/auto-resize.service
rm -f /etc/systemd/system/auto-resize.service
rm -f /usr/local/sbin/auto-resize.sh
echo ">>> 自动扩容完成，服务已自毁: $(date '+%F %T')"
RESIZE
sudo chmod 0755 "$ROOTFS_DIR/usr/local/sbin/auto-resize.sh"

sudo tee "$ROOTFS_DIR/etc/systemd/system/auto-resize.service" >/dev/null <<'SVC'
[Unit]
Description=首次启动自动扩容根分区（跑完即自毁）
After=local-fs.target
Before=multi-user.target
ConditionPathExists=!/var/lib/resize-done
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/auto-resize.sh
RemainAfterExit=no
[Install]
WantedBy=multi-user.target
SVC
sudo ln -sfn /etc/systemd/system/auto-resize.service "$ROOTFS_DIR/etc/systemd/system/multi-user.target.wants/auto-resize.service"
ok "自动扩容服务已配置 (首次启动运行后自毁)"

# ---- 步骤12: 打包 ----
info "步骤12/12: 打包 ext4 镜像 + 压缩包 ..."

# 写入 README
sudo tee "$ROOTFS_DIR/root/README.txt" >/dev/null <<TXT
RV1126B Ubuntu 24.04 根文件系统
主机名: $HOSTNAME
桌面: $DESKTOP
内核: $KVER
模块: $MOD_COUNT
TXT

# ext4 镜像 — 自动计算大小：实际占用 + 256MB 余量，向上取 2 的幂
info "计算镜像大小 (实际占用 + 256MB → pow2 取整) ..."
USED_KB=$(sudo du -sk "$ROOTFS_DIR" | awk '{print $1}')
MIN_KB=$((USED_KB + 256 * 1024))
SIZE_KB=1
while [ "$SIZE_KB" -lt "$MIN_KB" ]; do SIZE_KB=$((SIZE_KB * 2)); done
SIZE_MB=$((SIZE_KB / 1024))
info "实际: ${USED_KB} KiB → 最小: ${MIN_KB} KiB → 镜像: ${SIZE_MB} MiB (2^$(echo "l($SIZE_KB)/l(2)" | bc -l | cut -d. -f1) KiB)"
sudo rm -f "$ROOTFS_IMG"
sudo dd if=/dev/zero of="$ROOTFS_IMG" bs=1K count="$SIZE_KB" status=progress 2>/dev/null
sudo mkfs.ext4 -F "$ROOTFS_IMG" 2>/dev/null

TMP_MNT="$(mktemp -d)"
sudo mount "$ROOTFS_IMG" "$TMP_MNT"
info "拷贝文件到镜像 ..."
sudo cp -arv "$ROOTFS_DIR"/* "$TMP_MNT/" 2>/dev/null
sudo umount "$TMP_MNT"
rmdir "$TMP_MNT"
ok "ext4 镜像: $ROOTFS_IMG"

# 压缩包
info "创建压缩包 ..."
sudo tar --numeric-owner -C "$ROOTFS_DIR" -czf "$ROOTFS_TGZ" .
sudo chown "$(id -u):$(id -g)" "$ROOTFS_TGZ" "$ROOTFS_IMG" 2>/dev/null || true
ok "压缩包: $ROOTFS_TGZ"

# SHA256
info "生成校验和 ..."
(cd "$OUTPUT_DIR" && sha256sum "$(basename "$ROOTFS_IMG")" "$(basename "$ROOTFS_TGZ")" > SHA256SUMS.txt)

# 汇总
IMG_SIZE=$(ls -lh "$ROOTFS_IMG" | awk '{print $5}')
TGZ_SIZE=$(ls -lh "$ROOTFS_TGZ" | awk '{print $5}')
echo ""
echo "============================================================"
echo "  编译完成"
echo "============================================================"
echo "  镜像:     $ROOTFS_IMG ($IMG_SIZE)"
echo "  压缩包:   $ROOTFS_TGZ ($TGZ_SIZE)"
echo "  校验和:   $OUTPUT_DIR/SHA256SUMS.txt"
echo "  日志:     $LOG"
echo "============================================================"
