# RV1126B Ubuntu 24.04 根文件系统构建工具

本目录提供 RV1126B 开发板的 Ubuntu 24.04 (Noble Numbat) 根文件系统构建脚本。

参照文档：正点原子 STM32MP257 开发板移植 Ubuntu 24.04 根文件系统（带桌面版）

---

## 目录结构

```
07_Ubuntu根文件系统/
├── README.md                    ← 本文件
├── 使用手册.md                   ← 详细操作手册
├── scripts/
│   ├── download_rootfs.sh       ← 下载脚本（只运行一次）
│   └── build_rootfs.sh          ← 编译脚本（可重复运行）
├── download/                    ← 下载的 ubuntu-base 压缩包缓存
├── work/rootfs/                 ← 解压并配置中的根文件系统
├── output/                      ← 最终产物
│   ├── rv1126b_ubuntu24_rootfs.ext4    ext4 镜像
│   ├── rv1126b_ubuntu24_rootfs.tar.gz  压缩包
│   └── SHA256SUMS.txt                  校验和
└── logs/                        ← 运行日志
```

## 快速开始

```bash
cd 07_Ubuntu根文件系统

# 第一步：下载 Ubuntu 基础系统（只需一次）
bash scripts/download_rootfs.sh

# 第二步：编译根文件系统（可反复运行）
bash scripts/build_rootfs.sh
```

## 编译选项

| 选项 | 说明 | 默认值 |
|------|------|--------|
| `--desktop minimal` | 轻量桌面 (ubuntu-desktop-minimal + lightdm) | 默认 |
| `--desktop full` | 完整 GNOME 桌面 (ubuntu-gnome-desktop) | |
| `--desktop none` | 无桌面，纯服务器版 | |
| `--hostname NAME` | 主机名 | RV1126B |
| `--password PASS` | root 密码 | root |

镜像大小自动计算，无需手动指定。

示例：

```bash
# 服务器版（无桌面）
bash scripts/build_rootfs.sh --desktop none

# 完整 GNOME 桌面，自定义主机名
bash scripts/build_rootfs.sh --desktop full --hostname MyRV1126B
```

## 构建流程（对照 PDF 12 步）

1. 配置 apt 软件源 → 阿里云镜像 (Ubuntu 24.04 DEB822 .sources 格式)
2. 拷贝主机 SSL 证书到 rootfs
3. 挂载 proc/sys/dev + chroot 进入 rootfs
4. 配置 DNS (8.8.8.8 / 114.114.114.114)
5. apt update + 安装基础软件包
6. 配置串口登录 (serial-getty@.service)
7. 设置 root 密码 + 主机名 + hosts
8. 配置网络 (netplan, DHCP)
9. 安装桌面环境
10. 卸载 chroot 挂载
11. 注入 SDK 内核模块
12. 打包 ext4 镜像 + tar.gz 压缩包

## 产物

| 文件 | 说明 |
|------|------|
| `rv1126b_ubuntu24_rootfs.ext4` | 可直接烧写的 ext4 根文件系统镜像 |
| `rv1126b_ubuntu24_rootfs.tar.gz` | 根文件系统压缩包 |
| `SHA256SUMS.txt` | 以上文件的 SHA256 校验和 |

## 已配置的系统特性

- **串口登录**：root 自动登录，波特率 115200/38400/9600
- **网络**：DHCP 自动获取 IP (eth0)
- **SSH**：已安装并启用 openssh-server
- **首次启动自动扩容**：systemd 服务在首次启动时将 ext4 分区扩展到 SD 卡/eMMC 全部容量，完成后自动删除自身（自毁）
- **软件源**：阿里云 Ubuntu Ports 镜像 (arm64)
- **镜像大小**：自动计算（实际占用 + 256MB 余量，向上取 2 的整数次幂）

## 依赖

- Ubuntu 22.04/24.04 宿主机
- qemu-user-static（脚本会自动安装）
- wget, tar, sudo
- RV1126B SDK（用于内核模块注入，可选）

## 注意事项

- 下载脚本只需运行一次，除非删除 `work/rootfs/` 目录
- 编译脚本可反复运行，每次重新配置和打包
- 首次编译时间较长（约 20-40 分钟），主要耗时在 apt 下载安装桌面包
- 第二次及之后的编译会快很多（约 5-10 分钟），因为只需内核构建和打包
