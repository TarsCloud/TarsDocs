# TarsPython 常见问题

能生成文件但导入失败时，先核对[包布局和模块名](tarsc.md)。只复制一个入口会漏掉上游包，按[模型独立交付](../tarsc/multi-team.md)在空目录重新加载。若生成前报摘要不匹配，检查 wheel 的锁文件和 TARSC_EXECUTABLE。

## pip 提示 wheel 与平台不匹配

执行 `python -m pip debug --verbose`，在兼容标签中核对 CPython 版本、操作系统和架构。不要靠改文件名绕过检查。没有匹配版本时按[源码构建步骤](install.md)重新构建。

## 无法导入 tars.kernel 或 Test.Hello

先执行 `python -m pip show tars`，再运行 `python -c 'from tars.kernel import TC_Common'`。前者找不到包时检查虚拟环境，后者提示动态库或符号错误时核对构建依赖。只有 `Test.Hello` 失败时，确认当前工作目录包含 `Test/Hello.py`，并检查[生成目录](tarsc.md)是否多了一层 `Test`。

## 调用时报 TarsOutputStream 缺少 savePrecision

旧版生成文件可能仍调用已停用的精度接口。在示例副本中执行 `tars2py --dir=Test Hello.tars`，用同一环境重启两端。若仍失败，核对 wheel 与生成器版本。

## 编译时报 gen_server 未定义或 tars_invoke_async 签名不匹配

检查 CMake 日志中实际加载的 `TARS_INSTALL_PATH`。该目录应包含 `makefile/tars-tools.cmake`。优先使用项目所带 TarsCpp 子模块，在独立前缀安装，再用新的构建目录编译 Python，避免混用其他版本的头文件和库。

## 服务启动了，客户端仍然超时

确认使用了正确的入口。仓库示例运行 `HelloServer.py`，脚手架运行 `main.py`。核对业务端口 11111 和管理端口 16009 有无冲突。同步调用正常时，检查异步客户端是否提前退出，以及[延迟应答](server.md)是否遗漏失败分支。

## 打包工具提示 Namespace 没有 exclude 属性

旧版脚本声明了 `--excludes`，运行时却读取 `args.exclude`。使用更新后的源码重新构建并安装 wheel，或采用[手动打包流程](deploy.md)。执行 `command -v create_tar.py` 确认当前环境使用了预期的脚本。
