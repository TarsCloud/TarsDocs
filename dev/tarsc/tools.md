# 生成调用样例和合并 IDL

在手册的 dev/tarsc 目录运行。这里只需要编译器和 IDL，不用启动服务。生成的样例用于查看参数形状，发送请求前请替换占位值，并按实际业务补齐鉴权、地址和上下文。

## 从 Hello 接口生成调用样例

先用 `tarsc case --help` 确认支持。已核对 1.1.0-dev、1.1.0-dev.2 和 v1.1.0 源码，1.0.0 没有该子命令。若项目仍锁定 1.0.0，可在单独的终端用支持该功能的编译器生成样例，保持项目原有构建配置。

```sh
tarsc case --dir=cases/plain Hello.tars
tarsc case --json --dir=cases/json Hello.tars
tarsc case --web --dir=cases/web Hello.tars
```

| 输出 | 查看什么 |
| --- | --- |
| `cases/plain/hello.case` | 参数类型 int 和 string、分隔符及样例值 |
| `cases/json/hello.case` | hello 的 JSON 输入，例如 `{"name":"string","no":32}` |
| `cases/json/hello.desc` | 参数序号、名字和类型等描述 |
| `cases/web/Hello.json` | 以方法名为键的输入、输出描述及示例值 |

旧命令可改用 `tarsc --compat=tars2case --json --dir=cases/legacy Hello.tars`。一个目录下注意同名方法的输出冲突。--out 只接受文件基名，目录用 --dir。引用目录用 `-I idl/common`。按所需格式单独调用，避免混用 --json 和 --web。

## 把多个文件交付给只接受单一输入的工具

```sh
tarsc merge --out=merged.tars idl/orders/OrderService.tars
tarsc --cpp_out=gen/merged merged.tars
```

合并命令从 [OrderService.tars](idl/orders/OrderService.tars) 出发，沿同目录 include 展开依赖。检查 merged.tars 中的 Common、Errors、Accounts、Shop 和 Orders，再检查生成的 gen/merged/merged.h。合并后生成文件的名称和数量会变化，工程原来包含的 OrderService.h 需要调整。

merge 支持 --out，省略时写到标准输出。当前源码版支持重复传入 -I，与普通生成保持相同的搜索顺序。旧版先用 merge --help 确认支持情况。跨目录项目见[搜索路径与合并](multi-file.md)。合并文件适合作为交付产物，修改仍应回到原始 IDL。

合并后可能仍有多个同名 module 块。请只编译合并文件，并检查首尾两个块中的类型是否都能引用。参见[合并后生成](multi-file.md)。
