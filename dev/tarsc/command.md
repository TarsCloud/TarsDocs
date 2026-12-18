# tarsc 命令行参考

在 [Hello.tars](Hello.tars) 所在目录运行。以下两种写法生成相同的 C++ 头文件，任选一种。

```sh
tarsc -o cpp:gen/cpp Hello.tars
tarsc --cpp_out=gen/cpp Hello.tars
```

基本格式为 `tarsc [选项] <文件.tars>...`。普通代码生成要指定输出目标。相对路径以执行命令的工作目录为基准。多个目标可共用一次输入解析。

| 要查什么 | 入口 |
| --- | --- |
| 输入路径、输出目录、清单与依赖 | [通用参数表](#通用参数表) |
| 每种语言的完整命令 | [语言速查](README.md) · [专属参数](options.md) |
| 批量生成、交付描述文件或接入插件 | [高级功能](advanced.md) |
| 生成调用样例或合并文件 | [辅助工具](tools.md) |
| 目标是否支持客户端或服务端 | [能力与验证范围](capabilities.md) |

当前源码版在解析后按首次出现的顺序去重。比如 Bash 中同时传入 `idl/modules/store/*.tars` 和 `idl/modules/store/Page.tars`，同一份 Page 只生成一次，响应文件与显式输入重复时也一样。通配符由 Shell 展开，响应文件中请逐个列出路径。不同目录的同名文件仍是不同输入，目标路径冲突时请检查[多模块命名和输出目录](multi-file.md)。

## 输出语言、目录和参数

一次调用中，代码文件、压缩包、描述、依赖文件和清单都要有独立的路径。若 C++ 生成 partial/Data.h，清单应写在 partial/manifest.json，不能放到 partial/Data.h/manifest.json。当前源码版会在写出前检查文件与目录的冲突，包括忽略大小写后的路径和归档内部条目。看到 output path conflict 时先核对报错中的两个位置。Windows 上若输入与输出分属不同盘符，旧版本在计算来源标记时可能失败。可先在同一盘符生成，再复制到交付目录。使用含跨盘修复的构建（提交 005a573）时仍应保持同一文件的输出来源一致。预检查不能保证磁盘写满、权限变化或并发生成时整体回滚，发布时仍应先生成到临时目录。

```sh
tarsc -o cpp:gen/cpp -o go:gen/go Hello.tars
tarsc --java_out=mode=client:gen/java-client Hello.tars
tarsc --java_out=gen/java-client --java_opt=mode=client Hello.tars
tarsc --java_out=gen/source.jar Hello.tars
```

中间两条等价。`mode=client` 只作用于 Java。最后一条把生成的源文件打包，使用前仍需编译。请按[各语言指南](../tarsc.md)选择参数，尤其注意运行时和目录布局。

按语言查找 [C++ 的 os、Go 的 module、Kotlin 的 mode 和其他专属选项](options.md)。多级引用和依赖文件可参考[三文件工程](multi-file.md)。

## 通用参数表

表中 LANG 需替换为目标名，例如 cpp 或 java。可选文件输出默认关闭。开关仅在传入时生效。

| 参数 | 用途 |
| --- | --- |
| `-o LANG[:选项]:目录`、`--out=LANG[:选项]:目录` | 可重复指定语言和输出目录 |
| `--LANG_out=[选项:]路径` | 输出到目录、.zip 或 .jar |
| `--LANG_opt=键=值,键=值` | 追加语言选项，可多次使用 |
| `-I 路径`、`--tars_path=路径` | 增加引用搜索目录，可重复。也支持 virtual=disk 映射 |
| `--compat=工具名` | 必须放在首参数，进入[兼容模式](migration.md) |
| `--manifest_out=文件`、`--manifest=文件` | 生成本次代码文件的 JSON 清单 |
| `--dependency_out=文件` | 写入 Makefile 格式依赖。代码和描述文件都可作为目标。源码模式记录输入和传递依赖，描述文件模式记录实际读入的 JSON。当前源码版还记录所有层级的响应文件 |
| `--descriptor_set_out=文件` | 导出 JSON 接口描述 |
| `--descriptor_set_in=文件` | 根据描述文件生成代码，可重复指定。可在末尾列出要生成的逻辑文件名 |
| `--include_imports` | 在导出描述时包含传递引用 |
| `--include_source_info` | 在描述中保留位置和注释 |
| `--plugin=[名称=]路径` | 指定可信插件，默认按 tarsc-gen-名称 查找 PATH |
| `--fatal_warnings` | 遇到警告时返回失败，适合 CI |
| `--print_free_tags` | 列出结构体中可用的字段编号 |
| `--unsafe_allow_out_dir_escape` | 允许生成文件越出输出目录，默认阻止此行为，建议保持默认 |
| `--java-package-prefix=前缀` | 为 Java 包增加前缀 |
| `--java-package=包名` | 覆盖 Java 包名 |
| `--java-mode=模式` | all（默认）、client 或 servant |
| `--java-servant` | 等同于 --java-mode=servant |
| `@文件` | 从响应文件读取参数 |
| `-v`、`--verbose` | 显示详细处理信息 |
| `--no-color` | 关闭终端颜色 |
| `--list-langs` | 显示本机内置语言及别名 |
| `--version` | 显示版本和构建信息 |
| `-h`、`--help` | 查看当前程序的用法 |

## 检查结构体和导出接口

```sh
tarsc --print_free_tags Hello.tars
tarsc --descriptor_set_out=schema.json --include_imports --include_source_info Hello.tars
tarsc --descriptor_set_in=schema.json --cpp_out=gen/schema
```

User 已占用 0 和 1，第一条显示 `free: 2-max`。max 至多取 255，旧版可能列出不可编码的范围，见[编号上限](idl.md)。新增字段还需核对历史版本，避免复用已删除字段的编号。后两条先保存接口，再生成 `gen/schema/Hello.h`。

## 长命令和子命令

把下面两行保存为 `args.txt`，执行 `tarsc @args.txt`，结果为 `gen/cpp/Hello.h`。

```text
--cpp_out=gen/cpp
Hello.tars
```

合并 IDL 可用 `tarsc merge --out=merged.tars Hello.tars`。安装和版本管理另有 install、uninstall、resolve、bundle、share、list、use、rollback、check-update、upgrade 和 update-lock 子命令。按本机 `tarsc --help` 确认支持范围，例如 `tarsc resolve --help`。多项目共用编译器时见[版本切换和回退](versions.md)。日常接入见[安装](install.md)和[构建示例](examples.md)。
