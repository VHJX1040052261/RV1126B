# RV1126B Linux SDK 工作区

基于 Rockchip RV1126B（TL1126-EVM 评估板）的 Linux 6.1 系统开发工作区。

## 目录结构

```
RV1126B/
├── _organized/                        ← 整理后的工作区
│   ├── README.md                      ← 总索引
│   ├── 00_README/                     ← 总览说明
│   ├── 01_资料/                       ← PDF 手册、源码包索引
│   │   ├── PDF手册/                   ← 开发板全套 PDF 手册（7册）
│   │   └── 源码包/                    ← 源码包说明及校验信息
│   ├── 02_Kernel内核/                 ← Linux 6.1 内核编译
│   │   ├── scripts/                   ← compile_kernel_live.sh
│   │   └── built_from_sdk/            ← boot.img, Image, dtb
│   ├── 03_U-Boot/                     ← U-Boot 编译
│   │   ├── scripts/                   ← compile_uboot_live.sh
│   │   └── built_from_sdk/            ← uboot.img, SPL loader
│   ├── 04_SDK源码与工具链/            ← Linux SDK 说明（源码需单独获取）
│   ├── 05_烧写工具/                   ← 烧写工具说明
│   ├── 06_原始压缩包/                 ← 原始归档说明（文件过大不纳入 git）
│   └── 07_Ubuntu根文件系统/           ← Ubuntu 24.04 根文件系统构建
│       ├── scripts/
│       │   ├── download_rootfs.sh     ← 下载脚本（运行一次）
│       │   └── build_rootfs.sh        ← 编译脚本（可反复运行）
│       └── README.md, 使用手册.md
├── rv1126b_linux6.1_release →         ← 指向 SDK 源码树的符号链接
└── .gitignore
```

## 硬件平台

| 项目 | 规格 |
|------|------|
| SoC | Rockchip RV1126B |
| CPU | Quad-core ARM Cortex-A7 |
| 内核 | Linux 6.1.141 |
| 架构 | ARM (armhf/arm64) |
| 评估板 | TL1126-EVM（创龙科技） |

## 编译产物

### Kernel

| 文件 | 路径 | 说明 |
|------|------|------|
| boot.img | `_organized/02_Kernel内核/built_from_sdk/` | 可烧写内核镜像（含 dtb + resource） |
| Image | 同上 | 原始内核镜像 |
| tl1126-evm.dtb | 同上 | 设备树 |

编译命令：`bash _organized/02_Kernel内核/scripts/compile_kernel_live.sh`

### U-Boot

| 文件 | 路径 | 说明 |
|------|------|------|
| uboot.img | `_organized/03_U-Boot/built_from_sdk/` | U-Boot 镜像 |
| rv1126b_spl_loader_v1.09.105.bin | 同上 | SPL Loader（一级引导） |

编译命令：`bash _organized/03_U-Boot/scripts/compile_uboot_live.sh`

### Ubuntu 24.04 根文件系统

| 文件 | 路径 | 说明 |
|------|------|------|
| rv1126b_ubuntu24_rootfs.ext4 | `_organized/07_Ubuntu根文件系统/output/` | ext4 镜像（自动 pow2 取整） |
| rv1126b_ubuntu24_rootfs.tar.gz | 同上 | 压缩包 |

构建命令：
```bash
cd _organized/07_Ubuntu根文件系统
bash scripts/download_rootfs.sh   # 步骤1：下载（一次）
bash scripts/build_rootfs.sh      # 步骤2：编译（可反复）
```

详细说明见 `_organized/07_Ubuntu根文件系统/使用手册.md`

## 烧写分区布局

| 偏移 | 大小 | 分区 | 内容 |
|------|------|------|------|
| 0 | 4MB | loader1 | SPL Loader |
| 4MB | 4MB | loader2 | U-Boot |
| 8MB | 32MB | boot | Kernel (boot.img) |
| 40MB | 剩余 | rootfs | Ubuntu 24.04 |

## SDK 源码获取

由于 SDK 源码树体积过大（18GB+），不纳入 git 管理。

获取方式：
1. 从创龙科技官方获取 `LinuxSDK-v1.0.tar.gz`
2. 解压到 `_organized/04_SDK源码与工具链/`
3. 创建符号链接：`ln -s _organized/04_SDK源码与工具链/rv1126b_linux6.1_release .`

## 构建环境

- 宿主机：Ubuntu 22.04/24.04 x86_64
- 交叉编译工具链：gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu
- qemu-user-static（用于 Ubuntu rootfs chroot 构建）

## 文档索引

| 文档 | 路径 |
|------|------|
| 开发环境搭建 | `_organized/01_资料/PDF手册/1-1-开发环境搭建.pdf` |
| 评估板测试 | `_organized/01_资料/PDF手册/2-1-评估板测试手册.pdf` |
| 系统固化 | `_organized/01_资料/PDF手册/2-2-Linux系统固化手册.pdf` |
| 系统使用 | `_organized/01_资料/PDF手册/2-3-Linux系统使用手册.pdf` |
| 系统开发 | `_organized/01_资料/PDF手册/3-1-Linux系统开发手册.pdf` |
| 应用开发 | `_organized/01_资料/PDF手册/4-1-Linux应用开发手册.pdf` |
| GUI 开发 | `_organized/01_资料/PDF手册/4-2-图形用户界面(GUI)开发手册.pdf` |

## 注意事项

- Kernel 和 U-Boot 编译脚本默认为**增量编译**，不清理历史产物
- Ubuntu rootfs 构建参照正点原子 STM32MP257 教程，适配 RV1126B
- 根文件系统首次启动时自动执行 `auto-resize.service` 将分区扩展到满盘，完成后自毁
