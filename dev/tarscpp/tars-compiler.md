# 编译和安装 TarsCpp

准备 C++ 编译器、Git 和 CMake 3.16 及以上版本。默认启用 MySQL，建议使用 CMake 3.19+ 和现代 C++ 编译器。以下示例关闭 MySQL，使用系统默认生成器。需要 MySQL 时去掉 `-DTARS_MYSQL=OFF` 并安装依赖。

## Linux 和 macOS

```bash
git clone --recursive https://github.com/TarsCloud/TarsCpp.git
cd TarsCpp
sh scripts/install-tarsc.sh
cmake -P cmake/CheckTarsc.cmake
cmake -S . -B build -DTARS_MYSQL=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel 4
cmake --install build
```

## Windows

安装 Visual Studio 的“使用 C++ 的桌面开发”工作负载，打开 Developer PowerShell。

```powershell
git clone --recursive https://github.com/TarsCloud/TarsCpp.git
cd TarsCpp
.\scripts\install-tarsc.ps1
cmake -P cmake/CheckTarsc.cmake
cmake -S . -B build -DTARS_MYSQL=OFF
cmake --build build --config Release --parallel 4
cmake --install build --config Release
```

## 配置和检查

首次配置时可按需添加 `-DTARS_SSL=ON`、`-DTARS_HTTP2=ON` 或 `-DTARS_PROTOBUF=ON`。业务项目的选项应与 SDK 一致。安装时需要对目标目录有写权限。

CMake 配置阶段会检查宿主机编译器。缺少程序或校验失败时，请先按 [tarsc 安装与验证](tarsc.md)检查锁文件、离线包和缓存。安装完成后，按 [Hello World](../../hello-world/tarscpp.md) 创建服务。
