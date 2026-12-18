# Windows 上生成并编译 C++ 模型

安装 Visual Studio 的“使用 C++ 的桌面开发”工作负载，启动 Developer PowerShell。准备 TarsCpp 源码，设置 TARSCPP_DIR 为其绝对目录。将 [App.tars](../tarsc/idl/modules/App.tars) 放入空目录并进入该目录。使用 `$env:TARSCPP_DIR = (Resolve-Path "C:\src\TarsCpp").Path` 设置路径，替换为实际位置。先按 [tarsc 构建指南](tarsc.md) 安装宿主机编译器。

保存为 probe.cpp。

```cpp
#include "App.h"
void check() {
    App::Job job;
    job.id = 42;
    job.state = App::OPEN;
}
```

```powershell
$ErrorActionPreference = "Stop"
$resolve = Join-Path $env:TARSCPP_DIR "scripts/install-tarsc.ps1"
$compiler = & $resolve -Resolve
if (!$compiler) { throw "Cannot resolve tarsc" }
& $compiler --cpp_out=gen App.tars
if ($LASTEXITCODE) { throw "generation failed" }
cl.exe /nologo /std:c++17 /EHsc /utf-8 /c /Igen "/I$env:TARSCPP_DIR\servant" "/I$env:TARSCPP_DIR\util\include" probe.cpp
if ($LASTEXITCODE) { throw "compile failed" }
```

应得到 gen\App.h 和 probe.obj。/c 只验证模型与 SDK 头文件，构建可执行客户端还需要匹配架构、Debug 或 Release 配置及相应运行库。使用 CMake 多配置生成器时用 `cmake --build build --config Release` 选择配置。完整调用过程见 [C++ 客户端](../tarsc/cpp.md)。

## 路径和共享 IDL

用相对输出目录可避免驱动器号干扰排错。tarsc 支持跨卷生成，此时来源标记使用绝对路径摘要。工作区换盘后用空目录重新生成。不要只靠大小写区分两个头文件。公共模型发布前检查[保护宏](../tarsc/naming.md)和[多文件输出](../tarsc/multi-file.md)。
