# tars2node

`tars2node` 可以将 Tars IDL 定义文件转换为 JavaScript 语言所使用的版本，结合 [@tars/stream ](tars-stream.md)模块执行编解码操作。

如您有 Tars RPC 需求可结合 [@tars/rpc ](tars-rpc.md)模块进行调用。

## 用法

直接使用 build 目录中的 `tars2node` 预编译程序即可（Linux 平台）。

```text
tars2node [OPTIONS] tarsfile
```

## 选项

| 选项 | 作用 |
| :--- | :--- |
| --stream-path=\[DIRECTORY\] | 指定编解码模块名称，默认为 @tars/stream。 |
| --rpc-path=\[DIRECTORY\] | 指定 RPC 模块名称，默认为 @tars/rpc。 |
| --allow-reserved-namespace | 是否允许 `tars` 作为命名空间（因为此命名空间主要用于框架服务的 tars 文件定义）。 |
| --dir=\[DIRECTORY\] | 生成文件的输出目录。 |
| --relative | 限定所有的 `.tars` 文件都在当前目录寻找。 |
| --tarsBase=\[DIRECTORY\] | 指定 `.tars` 文件的搜索目录。 |
| --r | 转换嵌套的 `.tars` 文件。 |
| --r-minimal | 精简依赖文件，移除非必须成员。 |
| --r-reserved | 精简依赖文件时需保留的成员。 |
| --client | 生成客户端的调用类代码。 |
| --server | 生成服务端的框架代码。 |
| --ts | 打开此选项将后将只生成 TypeScript \(.ts\) 代码。 |
| --dts | 生成时附加 TypeScript 描述文件（.d.ts）。 |
| --long-type=\[number | string |
| --string-binary-encoding | 遇到字符编码问题或需对原始数据进行存取时，打开此选项使用 &lt;buffer&gt; 存储 &lt;string&gt;。 |
| --enum-reverse-mappings | 输出代码 &lt;enum&gt; 支持枚举值到枚举名的反向映射 。 |
| --optimize=\[0\|s\] | 优化输出代码大小，默认为 0（也就是不优化）。 |

## 例子

```text
tars2node Protocol.tars
```

上述命令将转换 `Protocol.tars` 文件中定义的 `常量`、`枚举`、`结构体` 等数据类型生成 `ProtocolTars.js` 供编解码使用。 使用方法请参考 [@tars/stream](tars-stream.md) 模块说明文档。

```text
tars2node Protocol.tars --client
```

上述命令将转换文件中定义的 `常量`、`枚举值`、`结构体` 等数据类型，并将 `interface` 描述段转换为 Tars RPC 客户端接口文件，最终生成 `ProtocolProxy.js` 供调用方使用。 使用方法请参考[ @tars/rpc](tars-rpc.md) 模块说明文档。

```text
tars2node Protocol.tars --server
```

上述命令将转换文件中定义的 `常量`、`枚举值`、`结构体` 等数据类型，并将 `interface` 描述段转换为 Tars RPC 服务端接口文件，最终生成 `Protocol.js` 以及 `ProtocolImp.js` 供服务提供方使用。 开发者无需改动 `Protocol.js`，只需要继续完善 `ProtocolImp.js` 实现文件中具体的函数，即可作为 Tars RPC 服务端提供服务。 使用方法请参考[ @tars/rpc](tars-rpc.md) 模块说明文档。

## 从源码编译

1. 安装对应平台的 build-essential
2. 安装 [CMake](https://cmake.org/)

linux & mac:
```
cd build
cmake ..
make -j4
```

windows:
```
cd build
cmake ..
cmake --build . --config Release
```

## Node.js 和 TypeScript 统一编译器预览

在包含 Hello.tars 的目录执行。将路径替换为校验过的 P5 宿主机工具。运行生成代码需要 `@tars/stream` 和 `@tars/rpc`，TypeScript 还需 TypeScript 编译器和 Node 类型定义。

```sh
export TARSC_EXECUTABLE=/absolute/path/to/tarsc
"$TARSC_EXECUTABLE" --compat=tars2node --client --dts Hello.tars
"$TARSC_EXECUTABLE" --compat=tars2node --server --ts --dir=src Hello.tars
```

- 无模式参数时生成 HelloTars.js，供其他文件引用。先为每个被引用的 IDL 在同一输出目录生成对应的 Tars 文件，使用相同语言。
- `--client` 生成 HelloProxy.js，`--dts` 另写声明文件。若模块为 Demo，接口为 Hello，通过 `require("./HelloProxy").Demo.HelloProxy` 取得代理类。调用结果位于 `response.return` 和 `response.arguments`。
- `--server --ts` 生成 Hello.ts 和首次创建的 HelloImp.ts。实现文件重复生成时保留。去掉 `--ts` 得到 JavaScript。服务端和客户端分别生成，`--ts` 和 `--dts` 分开使用。TUP 版本在首次调用前设置，切换协议时使用独立连接。
- 原生入口可用 `--node_out=gen --node_opt=runtime=tars,client=true` 或 `--typescript_out=gen --typescript_opt=runtime=tars,server=true`。省略 runtime 仍使用原 @aspect 布局。旧版 --r、--long-type 等选项需继续使用旧工具。
- 新脚手架把 IDL 放到 JS 的 protocol 或 TS 的 src/protocol 目录，执行 `npm run generate`。也可用 TARSC_BIN 指定绝对路径。取消两个变量后，从 PATH 或共享缓存查找与 CLI 包中 tarsc.lock 匹配的程序。
- 兼容模式沿用旧 tars2node 的布尔字段默认值。未显式赋值的结构体 bool 字段初始化为 true，需要 false 时请在 IDL 中显式声明。
