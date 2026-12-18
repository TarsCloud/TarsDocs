# Go 使用统一编译器

> 使用下文的锁定工具前，先按[版本选择](../tarsc/versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。

新项目先按[Go 独立工程](../tarsc/go.md)设置 go.mod 与输出目录，确保 module 选项等于生成目录对应的完整导入路径。已有项目保留 tars2go 参数。使用 @latest 安装得到的是已发布工具，未必与源码检出一致。下面从当前检出安装，可复现仓库锁定的生成器。

同一模块的多个文件一起生成。遇到 import cycle 时检查不同文件是否让两个包相互依赖，把共享模型下沉到第三个模块。Model 与 TarsGo 的 model 重名时，v1.1.0 原生生成器会为导入的业务包添加别名。参见[跨语言命名](../tarsc/naming.md)与[多模块工程](../tarsc/multi-file.md)。

从 TarsGo 根目录使用 Go 1.16+ 构建。启动器只嵌入锁文件和安装脚本。已有项目可沿用 `//go:generate tars2go ...`，先安装本版本的启动器。只需要生成代码时，也可以指定宿主机 tarsc 的绝对路径，调用其 --compat=tars2go 模式，无需安装 Go。下例最后两行会改写示例的生成目录，请在项目副本执行。

```sh
unset TARSC_EXECUTABLE TARSC_BIN
sh tars/tools/tars2go/scripts/install-tarsc.sh
(cd tars/tools/tars2go && go install .)
export PATH="${GOBIN:-$(go env GOPATH)/bin}:$PATH"
(cd examples/Tars2Go && tars2go -include=base -outdir=tars-protocol -module demo demo.tars)
(cd examples/EchoTestServer && make TARSBUILD)
```

- 兼容入口用 `-include=base` 查找 IDL，用可重复的 `-I example.org/api/base` 指定 Go 导入路径。原生 `tarsc --go_out` 的 `-I` 用来查找 IDL。
- `-module demo -outdir=tars-protocol` 生成以 `demo/tars-protocol` 开头的导入路径。可继续使用 `-module-cycle`、`-without-trace` 和 `-add-servant=false`。
- 更新项目内复制的 hack 脚本。Makefile 可直接使用上述环境变量，CMake 也可传 `-DTARSC_EXECUTABLE=/absolute/path/to/tarsc`。配置后两者直接调用编译器。
- 可改用 `TARSC_BIN`。只设置一个变量，避免指向启动器自身。取消两个变量后使用 PATH 或共享缓存。直接导入已删除生成器子包的项目需固定旧版工具模块。
