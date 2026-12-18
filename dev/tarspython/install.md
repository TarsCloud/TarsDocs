# 安装 TarsPython

> 使用下文的锁定工具前，先按[版本选择](../tarsc/versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。

## 使用已有 wheel

准备由 TarsPython 项目构建的 wheel。例如 `cp311` 对应 CPython 3.11，`manylinux2014_x86_64` 对应兼容该标签的 Linux x86_64 环境。在 TarsPython 根目录执行，替换文件路径。

```sh
python3 -m venv .venv
. .venv/bin/activate
python -c 'import sys, platform; print(sys.version, platform.system(), platform.machine())'
python -m pip install /path/to/tars-1.0.0-cp311-none-manylinux2014_x86_64.whl
python -c 'from tars.kernel import TC_Common; print(TC_Common.now2msstr())'
command -v tars2py
command -v create_tars_svr.py
```

显示当前时间说明原生模块可以加载。记下 `pwd` 的输出，第二个终端需要从同一目录激活虚拟环境。已有可用 wheel 即可进入 [Hello World](../../hello-world/tarspython.md)。

## 从源码构建

准备 Git、CMake 3.21 或更高版本、C++ 工具链和与解释器匹配的 Python 开发头文件。以下步骤在干净的 TarsPython 检出目录内进行，先激活上面的虚拟环境。构建过程可能下载 pybind11 等依赖。

初始化子模块后，运行 TarsCpp 附带的安装脚本。参见[编译器说明](tarsc.md)。

```sh
git submodule update --init --recursive
sh tarscpp/scripts/install-tarsc.sh
python -m pip install setuptools wheel
prefix="$PWD/build/tarscpp-install"
cmake -S tarscpp -B build/tarscpp-build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$prefix" -DTARS_STD_SHARED_PTR=ON \
  -DONLY_LIB=ON -DTARS_MYSQL=OFF -DTARS_SSL=OFF
cmake --build build/tarscpp-build -j 4
cmake --install build/tarscpp-build
cmake -S . -B build/tarspython-build -DCMAKE_BUILD_TYPE=Release \
  -DTARS_INSTALL_PATH:PATH="$prefix" -DTARS_STD_SHARED_PTR=ON \
  -DPython3_EXECUTABLE="$(command -v python)" -DTARS_MYSQL=OFF
cmake --build build/tarspython-build -j 4
ls build/tarspython-build/release/content/*.whl
```

此例用于本机直连，关闭了 MySQL 和 SSL。需要 TLS 时请准备对应依赖并启用 SSL。需要 MySQL 时参考仓库的 `build.sh` 准备依赖。检查 CMake 输出中的解释器路径，再安装生成的 wheel 并重复导入测试。

## 批量构建 Linux wheel

`compiler/Dockerfile` 描述了为多个 Python 版本构建 wheel 的流程。构建前确认容器内能访问 Linux 版 tarsc。宿主机的环境变量不会自动传入镜像构建步骤。若 Dockerfile 尚未复制 SDK 或工具，可将与镜像架构匹配的可执行文件放入构建上下文，在首次执行 CMake 之前加入以下两行。

```dockerfile
COPY tarsc /usr/local/bin/tarsc
ENV TARSC_EXECUTABLE=/usr/local/bin/tarsc
```

检查基础镜像来源、工具执行权限和目标 Python 版本，确认 CMake 指向镜像中的 TarsCpp 安装路径。构建完成后，从镜像的 `/root/whl.tgz` 中提取对应的 Linux wheel。

## 运行回归测试

安装新构建的 wheel 后，在 TarsPython 根目录运行以下命令。

```sh
python -m unittest discover -s unit-test -p 'test_*.py' -v
```

测试覆盖示例的浮点数、嵌套结构和数组编解码，以及打包参数、归档内容和失败处理。打包单元测试模拟 PyInstaller。验证真实可执行文件请按[发布前验证](deploy.md)操作。
