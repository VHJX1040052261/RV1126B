# 03_U-Boot

本目录存放 U-Boot 编译产物、编译脚本、最新日志和操作说明。

## 目录结构

```text
03_U-Boot/
├── built_from_sdk/       从当前 SDK 编译得到的 U-Boot 产物
├── logs/                 最新 U-Boot 编译日志
├── official_prebuilt/    官方预编译镜像或源码参考
├── scripts/              U-Boot 编译脚本
└── README.md
```

## 编译产物

可烧写 U-Boot 镜像：

```text
built_from_sdk/uboot.img
```

SPL Loader 镜像：

```text
built_from_sdk/rv1126b_spl_loader_v1.09.105.bin
```

校验文件：

```text
built_from_sdk/SHA256SUMS.txt
```

## 编译配置

```text
SDK defconfig：    tl1126_evm_defconfig
U-Boot config：    rv1126b
编译目标：         ./build.sh uboot
```

## 编译 U-Boot

在 RV1126B 根目录执行：

```bash
cd /home/alientek/linux/RV1126B
./_organized/03_U-Boot/scripts/compile_uboot_live.sh
```

脚本内部执行流程：

```bash
cd /home/alientek/linux/RV1126B/rv1126b_linux6.1_release
./build.sh lunch:tl1126_evm_defconfig
./build.sh uboot:dry-run
./build.sh uboot
```

## 日志

```text
/home/alientek/linux/RV1126B/build-logs/uboot.log
/home/alientek/linux/RV1126B/_organized/03_U-Boot/logs/uboot_latest.log
```

实时查看日志：

```bash
tail -f /home/alientek/linux/RV1126B/build-logs/uboot_latest.log
```

## SDK 输出路径

```text
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release/u-boot/uboot.img
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release/u-boot/rv1126b_spl_loader_v1.09.105.bin
```

## 烧写说明

参考 `3-1-Linux系统开发手册.pdf` 的 U-Boot 替换章节。

手册中说明的分区：

```text
eMMC U-Boot 分区：       /dev/mmcblk0p1
系统启动卡 U-Boot 分区： /dev/mmcblk1p1
```

写入前必须确认目标设备节点。U-Boot 属于启动链关键分区，分区选择错误可能导致板卡无法启动。
