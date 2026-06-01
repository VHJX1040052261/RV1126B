# RV1126B Linux SDK 整理包说明

本目录是 RV1126B Linux SDK 的整理后工作区，用于统一管理用户手册、源码、编译产物、编译脚本、日志、烧写工具说明和原始归档文件。

## 目录结构

```text
_organized/
├── 00_README/                  总览说明
├── 01_资料/                    PDF 手册、官方源码包和资料包
├── 02_Kernel内核/              Kernel 编译产物、脚本、日志和操作说明
├── 03_U-Boot/                  U-Boot 编译产物、脚本、日志和操作说明
├── 04_SDK源码与工具链/         LinuxSDK 源码树和交叉编译工具链
├── 05_烧写工具/                烧写工具和调试工具说明
├── 06_原始压缩包/              原始资料压缩归档和校验文件
└── 07_Ubuntu桌面文件系统/      Ubuntu arm64 桌面 rootfs、Kernel 模块注入脚本、镜像和日志
```

## 主要可用产物

Kernel 可烧写镜像：

```text
02_Kernel内核/built_from_sdk/boot.img
```

U-Boot 可烧写镜像：

```text
03_U-Boot/built_from_sdk/uboot.img
```

SPL Loader 镜像：

```text
03_U-Boot/built_from_sdk/rv1126b_spl_loader_v1.09.105.bin
```

## SDK 源码位置

```text
04_SDK源码与工具链/rv1126b_linux6.1_release
```

兼容路径：

```text
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release
```

## 编译脚本位置

Kernel 编译脚本：

```text
02_Kernel内核/scripts/compile_kernel_live.sh
```

U-Boot 编译脚本：

```text
03_U-Boot/scripts/compile_uboot_live.sh
```

## 日志规则

只保留最新一次 Kernel 和 U-Boot 日志：

```text
../build-logs/kernel.log
../build-logs/uboot.log
02_Kernel内核/logs/kernel_latest.log
03_U-Boot/logs/uboot_latest.log
```

## 原始资料归档

```text
06_原始压缩包/source_files_2026-05-31_17-24-26.tar.zst
06_原始压缩包/source_files_2026-05-31_17-24-26.tar.zst.sha256
```

## Ubuntu Desktop 文件系统

Ubuntu Desktop rootfs 构建脚本：

```text
07_Ubuntu桌面文件系统/scripts/build_ubuntu_desktop_rootfs_live.sh
```

该脚本构建 Ubuntu arm64 桌面系统，并将当前 SDK Kernel 的全部可加载模块安装到 rootfs 的 `/lib/modules/6.1.141/`。默认增量构建，不清理历史 rootfs 工作树。


## 07_Ubuntu根文件系统

Ubuntu 24.04 (Noble Numbat) arm64 根文件系统构建工具。

- 参见  和 
