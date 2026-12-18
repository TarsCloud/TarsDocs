# 构建示例附录

先按[工程构建指南](build.md)选择构建工具。下文从两个文件开始，逐步加入批量生成、Make 依赖与 CI 校验。

需要多个搜索目录、跨模块传参或 Go 的 import 路径时，参见[多文件示例](multi-file.md)。以下片段请在单独的工作目录运行。

## 引用公共类型

在 [Hello.tars](Hello.tars) 旁新建 `idl/Common.tars`，内容如下。

```cpp
module Shared {
    struct Info {
        0 require string label;
    };
};
```

在根目录创建 `Item.tars`。

```cpp
#include "Common.tars"
module Demo {
    struct Item {
        0 require Shared::Info info;
    };
};
```

```sh
tarsc -I idl --cpp_out=gen/shared idl/Common.tars Item.tars
```

结果为 `Common.h` 和 `Item.h`。如果只传 Item.tars，编译器可以找到 Common.tars，但本次仅生成 Item.h。需要生成公共头文件时要显式列出公共 IDL。第二个搜索目录可追加 `-I vendor/idl`，多个项目引用同一份公共 IDL 时请固定其版本。

## 批量生成并指定目录

```sh
tarsc -I idl -o cpp:gen/all/cpp -o java:gen/all/java Hello.tars idl/Common.tars Item.tars
```

文件较多时用[响应文件](command.md)维护输入清单。生成文件与业务代码分开存放。不同模块有同名文件时先检查输出路径是否冲突。

## 只要类型、客户端或服务端

- **只要类型**　C++ 可直接执行 `tarsc --cpp_out=os=true:gen/structs Hello.tars`，也可把公共数据定义单独放在 Common.tars，执行 `tarsc --cpp_out=gen/types idl/Common.tars`。Swift 和 Objective-C 也可用 `models_only`。
- **只要客户端**　`tarsc --java-mode=client --java_out=gen/java-client Hello.tars`。
- **只要服务端**　`tarsc --java-mode=servant --java_out=gen/java-server Hello.tars`。
- **按语言选择**　[Node.js](nodejs.md) 和 [TypeScript](typescript.md) 使用 client=true 或 server=true。C++ 的代理和服务基类共用头文件。

## 用 Make 跟踪引用变化

以下 Makefile 需要 GNU Make。命令行开头保留制表符。运行 `make`，修改 Common.tars 后再运行一次，两个头文件都会重新生成。

```makefile
TARSC ?= tarsc
.PHONY: all
all: build/Common.h build/Item.h

build/Common.h: idl/Common.tars
	$(TARSC) --cpp_out=build $<

build/Item.h: Item.tars
	$(TARSC) -I idl --cpp_out=build --dependency_out=build/Item.d $<

# 若只恢复了头文件而没有恢复依赖清单，强制重建一次。
ifeq ($(wildcard build/Item.d),)
.PHONY: missing-deps
build/Item.h: missing-deps
missing-deps:
endif
-include build/Item.d
```

Item.d 记录 Item.h 对两个 IDL 的依赖。丢失 Item.d 后再次执行 make 会恢复它。依赖中可能包含绝对路径，移动工作区后重新生成。当前版本未转义 Make 依赖中的竖线，目录含 `|` 时请换到不含该字符的路径。编译业务目标时也要依赖生成的头文件。其他构建工具参见 [CMake](cpp.md)、[Gradle](../tarsc-jvm-rust.md) 和 [Cargo](../tarsrust/tarsc.md)。

## 在 CI 中生成并核对文件

在新的工作目录运行。准备可信的 tarsc.lock、同批次平台 ZIP（放在 assets 中）和可执行的 tarsc。下面用离线模式固定编译器，并检查关键产物。

```sh
set -eu
compiler=$(TARSC_OFFLINE=1 tarsc resolve --lock tarsc.lock --assets assets)
"$compiler" --version
"$compiler" --fatal_warnings --no-color -o cpp:gen/cpp -o java:gen/java --manifest_out=gen/files.json Hello.tars
test -s gen/cpp/Hello.h
test -s gen/java/testapp/HelloPrx.java
cat gen/files.json
```

读取 JSON 的 `files` 数组获取本次生成路径。归档只列出归档文件本身，清单不包含自身、依赖文件或描述文件。编译器不会清理历史输出。最后执行项目自身的编译和调用测试，保留版本输出与清单供排查。
