# 02_Kernel内核

本目录存放 Kernel 编译产物、编译脚本、最新日志和操作说明。

## 目录结构

```text
02_Kernel内核/
├── built_from_sdk/       从当前 SDK 编译得到的 Kernel 产物
├── logs/                 最新 Kernel 编译日志
├── official_prebuilt/    官方预编译镜像或源码参考
├── scripts/              Kernel 编译脚本
└── README.md
```

## 编译产物

可烧写 Kernel 镜像：

```text
built_from_sdk/boot.img
```

等价副本：

```text
built_from_sdk/boot_from_output_firmware.img
```

辅助文件：

```text
built_from_sdk/Image
built_from_sdk/tl1126-evm.dtb
built_from_sdk/SHA256SUMS.txt
```

## 编译配置

```text
SDK defconfig：    tl1126_evm_defconfig
Kernel config：    rockchip_linux_defconfig
设备树：           tl1126-evm.dtb
编译目标：         ./build.sh kernel
```

## 编译 Kernel

在 RV1126B 根目录执行：

```bash
cd /home/alientek/linux/RV1126B
./_organized/02_Kernel内核/scripts/compile_kernel_live.sh --jobs 4
```

脚本内部执行流程：

```bash
cd /home/alientek/linux/RV1126B/rv1126b_linux6.1_release
./build.sh lunch:tl1126_evm_defconfig
./build.sh kernel:dry-run
./build.sh kernel
```

## 日志

```text
/home/alientek/linux/RV1126B/build-logs/kernel.log
/home/alientek/linux/RV1126B/_organized/02_Kernel内核/logs/kernel_latest.log
```

实时查看日志：

```bash
tail -f /home/alientek/linux/RV1126B/build-logs/kernel_latest.log
```

## SDK 输出路径

Kernel 单独编译后的有效输出路径：

```text
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release/kernel-6.1/boot.img
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release/output/firmware/boot.img
```

## 烧写说明

参考 `3-1-Linux系统开发手册.pdf` 的 Kernel 替换章节。

手册中说明的分区：

```text
eMMC Kernel 分区：       /dev/mmcblk0p3
系统启动卡 Kernel 分区： /dev/mmcblk1p3
```

写入前必须确认目标设备节点。裸设备写入具有破坏性，分区选择错误会破坏系统。
