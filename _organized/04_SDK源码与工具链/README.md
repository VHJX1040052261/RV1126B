# 04_SDK源码与工具链

本目录存放当前可直接编译使用的 LinuxSDK 源码树和工具链说明。

## SDK 源码树

```text
rv1126b_linux6.1_release/
```

兼容路径：

```text
/home/alientek/linux/RV1126B/rv1126b_linux6.1_release
```

## 工具链

Kernel 和 U-Boot 编译使用 SDK 内部预置工具链：

```text
rv1126b_linux6.1_release/prebuilts/gcc/linux-x86/aarch64/gcc-arm-10.3-2021.07-x86_64-aarch64-none-linux-gnu
```

编译器前缀：

```text
aarch64-none-linux-gnu-
```

## 常用命令

```bash
cd /home/alientek/linux/RV1126B/rv1126b_linux6.1_release
./build.sh help
./build.sh lunch:tl1126_evm_defconfig
./build.sh kernel:dry-run
./build.sh kernel
./build.sh uboot:dry-run
./build.sh uboot
```

除非构建系统明确要求，否则不要重命名或移动 SDK 内部文件。
