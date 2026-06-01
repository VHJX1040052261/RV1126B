# 05_烧写工具

本目录说明 Windows/Rockchip 烧写和调试工具的用途。

## 推荐工具

Windows 下使用 Rockchip RKDevTool 进行 eMMC 镜像烧写和分区镜像替换。

恢复原始资料后，工具目录通常为：

```text
Tools/Windows/RKDevTool_v3.37_for_window
```

重要文件：

```text
RKDevTool.exe
config.cfg
config.ini
bin/AFPTool.exe
bin/RKImageMaker.exe
bin/adb.exe
开发工具使用文档_v1.0.pdf
```

## 驱动

使用 RKDevTool 前需要安装 Rockchip USB 驱动。官方资料中包含 `DriverAssitant_v5.13`。

## Loader 模式

常见流程：

1. 将评估板 USB OTG/DRD 接口连接到 Windows PC。
2. 按住手册指定的 Loader 按键，通常为 USER1/KEY3。
3. 按住按键时给评估板上电或复位。
4. RKDevTool 提示发现 LOADER 设备后松开按键。

## 镜像使用

Kernel 镜像：

```text
../02_Kernel内核/built_from_sdk/boot.img
```

U-Boot 镜像：

```text
../03_U-Boot/built_from_sdk/uboot.img
```

完整系统镜像通常命名为：

```text
update.img
```

烧写前必须确认镜像类型和目标分区匹配。
