# 01_资料

本目录存放 RV1126B 开发所需的 PDF 手册和官方源码/资料包。

## PDF 手册

路径：

```text
PDF手册/
```

文件列表：

```text
1-1-开发环境搭建.pdf
2-1-评估板测试手册.pdf
2-2-Linux系统固化手册.pdf
2-3-Linux系统使用手册.pdf
3-1-Linux系统开发手册.pdf
4-1-Linux应用开发手册.pdf
4-2-图形用户界面(GUI)开发手册.pdf
```

建议阅读顺序：

1. `1-1-开发环境搭建.pdf`：开发主机、VMware、Ubuntu、依赖包、SDK 安装、文件互传工具。
2. `3-1-Linux系统开发手册.pdf`：LinuxSDK 配置、Kernel 编译、U-Boot 编译、Rootfs 编译、镜像打包和镜像替换。
3. `2-2-Linux系统固化手册.pdf`：系统烧写和固化流程。
4. `4-1-Linux应用开发手册.pdf`：Linux 应用开发、交叉编译和部署。
5. `4-2-图形用户界面(GUI)开发手册.pdf`：GUI/Qt 应用开发。

## 源码包和资料包

路径：

```text
源码包/
```

建议内容：

```text
源码包/LinuxSDK/       LinuxSDK 压缩包、dl 缓存、sysroot、SDK 特性说明
源码包/Kernel/         Kernel 源码包、官方 Kernel 镜像、Kernel 特性说明
源码包/U-Boot/         U-Boot 源码包、官方 U-Boot 镜像、U-Boot 特性说明
源码包/Filesystem/     Buildroot/rootfs 源码和镜像
源码包/Toolchain/      官方交叉编译工具链压缩包
```

如源码包未单独展开，可从以下原始资料归档恢复：

```text
../06_原始压缩包/source_files_2026-05-31_17-24-26.tar.zst
```
