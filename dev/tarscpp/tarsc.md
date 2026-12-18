# TarsCpp 使用统一编译器

> 使用下文的锁定工具前，先按[版本选择](../tarsc/versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。

只生成头文件时，先跑[独立 C++ 示例](../tarsc/cpp.md)。接入框架构建时，按下文安装项目锁定的宿主机工具，再运行 CMake。运行时染色依赖代理写入 STATUS_GRID_KEY，升级后按[路由键](../tarsc/routing.md)重新生成并编译客户端。

拆分接口和模型时，给所有入口提供同一组 include 根目录，分别列出需要生成的文件。检查[传递依赖](../tarsc/multi-file.md)的头文件主名，避免两个团队都发布 Types.h。若某个上游 IDL 已改名，更新构建清单和引用后在空目录重新生成。

在 TarsCpp 根目录执行。Windows PowerShell 用户先运行 `.\scripts\install-tarsc.ps1`。

```bash
set -e
unset TARSC_EXECUTABLE TARSC_BIN
sh scripts/install-tarsc.sh
export TARSC_EXECUTABLE="$(sh scripts/install-tarsc.sh --resolve)"
cmake -P cmake/CheckTarsc.cmake
cmake -S . -B build-tarsc \
  -DONLY_LIB=OFF -DTARS_SSL=OFF -DTARS_MYSQL=OFF -DTARS_GZIP=OFF
cmake --build build-tarsc --target QuickStartDemoClient ProxyServerClient FRAMEWORK-PROTOCOL --parallel 3
```

## 兼容与回退

- 保留 `tars2cpp` 目标。默认使用 tarsc.lock 锁定的本机程序。`TARSC_BIN` 是兼容变量，与 `TARSC_EXECUTABLE` 指向不同程序时配置失败。显式指定无效路径也会失败。
- `tars2cpp --with-tars --header=servant --include=idl --dir=gen QueryF.tars` 等价于在同一目录执行 `"$TARSC_EXECUTABLE" --compat=tars2cpp --with-tars --header=servant --include=idl --dir=gen QueryF.tars`。其中 `--header` 为引用的头文件加上 `servant/` 前缀，`--include` 指定 IDL 搜索目录。
- CMake 使用 `--dependency_out` 跟踪传递引用。修改 EndpointF.tars 后，QueryF.h 会重新生成。旧版 Makefiles 生成器改为跟踪声明目录下的 IDL。
- 本机安装时保留 `tools/tars2cpp`。移动 SDK 后，从新路径引入 `makefile/tars-tools.cmake` 并重新配置项目。交叉编译时显式提供能在宿主机上运行的程序，目标 SDK 不安装该宿主程序。
- 取消环境变量后使用 PATH 或共享缓存。回退时请恢复旧发行版并使用新的构建目录。历史项目如需自行指定旧工具，请先确认项目的 CMake 脚本支持该参数。[原生兼容工具](https://github.com/TarsCloud/TarsCpp/blob/master/tools/README.zh.md)从 protoc 随包源码构建。

已测试普通回调、Promise、协程回调和 C++ 示例。需要依赖完整跟踪、特殊参数或二进制兼容性的项目应先验证自己的调用场景。

在 macOS 和 Linux 上进行临时 SDK 安装测试时，请对安装子目录使用 `DESTDIR` 暂存。旧版 TarsProtocol 还会写入 `~/tarsproto/protocol` 或 `/home/tarsproto/protocol`，仅设置安装前缀无法隔离该操作。

使用当前 SDK 的原生构建还会安装 tools/tars2node。使用 `tars2node --client Hello.tars` 生成 HelloProxy.js。交叉编译不会安装宿主工具。
