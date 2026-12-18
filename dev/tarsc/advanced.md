# 高级功能与辅助工具

| 目标 | 工具与结果 |
| --- | --- |
| 固定一组输入和选项 | [响应文件](#用响应文件管理输入)把长命令保存为 `.args` |
| 给其他项目交付协议 | [接口描述](#保存接口描述再从描述生成代码)保留类型信息，消费者可按需生成 |
| 直接交付生成代码 | [源码归档](#交付源码归档)打包本次生成的文件 |
| 准备测试请求 | [case](tools.md#从-hello-接口生成调用样例)生成参数样例，发送前补齐业务值 |
| 下游只接受一个 IDL | [merge](tools.md#把多个文件交付给只接受单一输入的工具)合并源文件，维护时仍修改原文件 |

以下命令在 dev/tarsc 下执行。若在自己的工程试用，请保留相同的源文件相对路径。各节的输入文件互相独立。

## 用响应文件管理输入

将下面内容保存成 [orders.args](orders.args)。含空格的参数整体加引号，路径相对于运行命令的工作目录。可以在一行放多个参数或用 @ 引用另一个响应文件，不能形成循环。不要写 Shell 变量、通配符或注释，解析器不会替你执行 Shell 展开。

```text
-I idl/orders
"--cpp_out=gen/order headers"
idl/orders/Base.tars idl/orders/ErrorCode.tars
idl/orders/Buyer.tars idl/orders/Order.tars
idl/orders/OrderService.tars
```

```sh
tarsc @orders.args
```

应得到五个头文件，包括 `gen/order headers/OrderService.h`。响应文件只管理编译参数，编译 C++ 时仍要把该目录加入头文件搜索路径。

当前源码版会把每层响应文件都写入 --dependency_out。不要让代码、归档、描述、依赖或清单的输出路径与输入重合，包括通过符号链接指向同一个文件。可参考[分团队维护清单与 Make 构建](commerce.md)。

## 将逻辑引用名映射到本地目录

[Virtual.tars](Virtual.tars) 使用 `#include "shared/Base.tars"`，实际文件位于 [idl/common](idl/common/Base.tars)。给引用路径建立 shared 前缀映射，命令行的输入仍使用存在的磁盘路径。

```sh
tarsc --tars_path=shared=idl/common --cpp_out=gen/virtual idl/common/Base.tars Virtual.tars
```

检查 Virtual.h 里的 Base.h 引用。多个搜索目录可重复使用 -I。不要用多个不同版本的同名 IDL 依赖搜索顺序来选择版本。

## 保存接口描述，再从描述生成代码

多目录工程用 -I 指定共同根目录，发布完整依赖时加 --include_imports。参见[两个 Types.tars 的交付示例](multi-file.md)。同一份描述中不能有重复的文件名。加载多份描述时，同名定义必须一致。

```sh
tarsc -I idl/orders --descriptor_set_out=orders.json --include_imports --include_source_info idl/orders/OrderService.tars
tarsc --descriptor_set_in=orders.json --cpp_out=gen/from-schema
```

orders.json 是 tarsc 的 JSON 描述文件，顶层包含 format_version 和 file。file 中可查看文件名、命名空间和结构体。--include_imports 带上被引用文件，--include_source_info 保留可用的位置信息和注释。第二步从描述生成五个头文件。只有需要这些元数据的工具才应取得含源码信息的文件。

**检查可移植性。** 假设 api/Orders.tars 引用 ../shared/Common.tars，发布时用 -I 指向 api 与 shared 的共同父目录。检查 JSON 中的文件名和依赖为 api/Orders.tars 与 shared/Common.tars。当前源码版对映射外的相对引用回退到文件名，同名时补足区分路径。不要依赖自动推断的名字作为长期交付接口。--include_source_info 可能包含原始注释，发布前检查其内容。

使用 --include_source_info 导出同名文件时，当前源码版会让各层 source.span.file 与本文件的 file[].name 一致。插件定位字段或方法时使用完整逻辑名，避免把 account/Types.tars 与 order/Types.tars 混为一份。

**固定发布来源。** 当前源码版对带 source-id 的单文件生成物，按描述文件相对输出目录的位置与逻辑文件名识别来源。同一位置更新 JSON 或切换工作目录后仍可重建。另一份 JSON 中的同名文件写入原目录会触发 conflicting outputs。多个发布者共享同一定义时按第一个提供者确定来源，保持输入顺序稳定。切换版本路径、从源码生成改为描述生成或升级旧标记时，请换用空目录。共享运行时和整个 ZIP 不提供逐文件来源检查。

## 两个团队分别发布，应用按需生成

末尾列出的逻辑名仅限制输出。编译器先检查全部输入描述中的依赖，包括未选中的接口文件。遇到 missing dependency 时检查每份 JSON 中的 file[].dependencies，按完整逻辑名补齐上游描述。希望模型消费者无需下载接口依赖时，按[模型与接口分开发布](multi-team.md)拆包。

本节使用当前源码版。在本页目录运行，假设服务团队维护 [Service.tars](idl/modules/Service.tars)，客户端团队维护 [Client.tars](idl/modules/Client.tars)，两者共用 [App.tars](idl/modules/App.tars)。两边都把 idl/modules 当作协议根目录。第一条命令只发布接口和依赖，第二条还保留源码位置和注释。第三条命令只需两份 JSON，可在没有原始 IDL 的构建机执行。

```sh
tarsc -I idl/modules --include_imports --descriptor_set_out=service.json --dependency_out=service.d idl/modules/Service.tars
tarsc -I idl/modules --include_imports --include_source_info --descriptor_set_out=client.json idl/modules/Client.tars
tarsc --descriptor_set_in=service.json --descriptor_set_in=client.json --python_out=gen/sdk --dependency_out=sdk.d App.tars Service.tars Client.tars
tarsc --descriptor_set_in=service.json --descriptor_set_in=client.json --python_out=gen/model App.tars
```

安装 [Python SDK](python.md) 后，在使用该解释器的终端运行。会看到 `73 20`，分别来自嵌套的 Job 和 Snapshot 的枚举默认值。

```sh
PYTHONPATH=gen/sdk python3 -c 'from Client.Client import Snapshot; x = Snapshot(); x.current.id = 73; print(x.current.id, x.state)'
```

- **选择输入**　省略最后的文件列表会生成描述集中的全部文件。列出名字时只生成选中的文件，依赖用于解析类型。最后一条命令只交付 App 模型。单独生成 Client 时，需要另外提供 App 和 Service 的生成物。输出目录分开，避免旧文件掩盖漏传的输入。
- **指定路径**　按 JSON 的 `file[].name` 填写。带目录时必须匹配完整逻辑路径。仅有一个候选文件时可省略目录。多个 Types.tars 必须写出 account/Types.tars 等完整名称，见[同名文件示例](multi-file.md)。描述文件内部的依赖也必须能在本次输入中找到。
- **共享定义**　同一份 JSON 内不允许重复名称。不同 JSON 里的同名文件必须有一致的协议定义和依赖。只差源码位置或注释时保留第一份，若需要注释就把含注释的文件放在前面。字段编号、默认值或方法签名不一致时应回到各自的发布版本核对，统一公共 IDL 后重新导出。
- **构建依赖**　service.d 的目标是 service.json，输入包含 Service.tars 和 App.tars。sdk.d 的目标是生成的 Python 文件，输入是两份实际 JSON。构建系统还需提供相应的生成命令。若同时导出代码和描述文件，两类产物都会列为目标。输出、清单和依赖文件都要避开输入路径。
- **跨平台**　推荐重复填写 --descriptor_set_in。也可以在一个选项中列出多份描述，Unix 用冒号，Windows 用分号，Shell 中要把完整参数引起来。


## 交付源码归档

```sh
tarsc --java_out=gen/hello.jar --manifest_out=gen/archive.json Hello.tars
jar tf gen/hello.jar
```

用 JDK 的 jar 命令查看 testapp/User.java 等源码。要得到可运行时引用的 class 文件，解压后仍需编译并加入对应 SDK。输出后缀也可使用 .zip。archive.json 的 files 数组只列出归档本身。输出到目录时会列出本次写入的代码文件，不包含历史残留、清单自身或依赖文件。记录传递引用请用 [--dependency_out](examples.md)。

## 让构建遇到警告时失败

```sh
tarsc --fatal_warnings --no-color --cpp_out=gen/strict Hello.tars
```

例如把上述输入换成内容相同但扩展名为 .txt 的文件，会产生 `does not have .tars extension` 警告。启用 --fatal_warnings 后命令失败。它不会把所有未识别的语言选项都变成错误，仍需检查实际产物。

## 接入外部生成器

[示例插件](demo/list-inputs.py)用 Python 3 读取标准输入的 JSON 请求，提取 file_to_generate，再将包含 file 数组的 JSON 响应写回标准输出。每个文件含 name 和 content。调试日志写到标准错误。以下示例适用于 Linux 和 macOS。

```sh
chmod +x demo/list-inputs.py
tarsc --plugin=inputs=./demo/list-inputs.py --inputs_out=gen/plugin Hello.tars UserService.tars
cat gen/plugin/inputs.txt
```

输出应为 Hello.tars 和 UserService.tars，各占一行。内置目标由内置生成器处理。扩展目标可用 --plugin 指定程序，未指定时从 PATH 查找同名的 tarsc-gen-inputs。插件接收接口内容并以当前用户权限运行，只使用可信程序。这个 JSON 协议和 Google protoc 的二进制插件协议不同。
