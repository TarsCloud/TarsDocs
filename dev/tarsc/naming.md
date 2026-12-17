# 跨语言命名规范

准备创建新 IDL 或把多个仓库合成一个 SDK 时，先确认文件名、模块名和公开类型名在**转换到目标语言后**仍然唯一。下面用 [PaymentTypes.tars](idl/commerce/payment/PaymentTypes.tars) 中的 Payments::Receipt 为例。规则针对当前源码版的原生生成方式，兼容模式请另外构建验证。

## 新项目的默认约定

| 对象 | 推荐示例 | 原因 |
| --- | --- | --- |
| 目录 | payment、account | 用共同根目录下的相对路径写 include，不依赖大小写区分文件 |
| 文件 | PaymentTypes.tars、PaymentService.tars | 用业务前缀和英文大驼峰，首字符为字母。不要在不同目录重复使用 Types.tars |
| 模块 | Payments | 首字母大写，避免 Main、Type、Class 等转换后有特殊含义的名字 |
| 结构体和接口 | Receipt、PaymentService | 给生成的代理、回调、分发器留出名字。不要再声明 PaymentServicePrx |
| 字段和方法 | buyerId、getBuyer | 使用小驼峰，不把 buyer_id 和 buyerId 或 getURL 和 getUrl 当作两个独立名称 |
| 枚举及常量 | PaymentState、PAYMENT_PENDING | 枚举值加业务前缀，避免同一命名空间的短名重叠 |

业务缩写统一一种拼写，例如全仓库使用 HttpClient。不要同时创建 HTTPClient 和 HttpClient。文件名还要避开连字符、空格和额外的点。带空格的输出目录可以整体加引号。

原生 Go 还会拒绝以点或下划线开头以及带测试、平台后缀的文件，如 `_common.tars`、`job_test.tars`、`job_linux.tars`、`job_arm64.tars`。Python 保留 `__init__.py`。重命名时同步修改 include、输入清单、按逻辑名选择的描述条目和业务导入。在新目录生成并编译，防止旧文件掩盖缺失依赖。

## 按语言检查生成结果

| 语言 | 例子与验收方法 |
| --- | --- |
| [C++](cpp.md) | PaymentTypes.h 中引用 Payments::Receipt。把各团队头文件按两种顺序放入同一个编译单元，确认类型可见 |
| [C](others.md) | Payments_Receipt 由模块和类型组成。使用 enum_prefix，统一链接 TUP C |
| [Go](go.md) | 包名 payments，业务导入路径以模块前缀加 /payments 结尾。Main 变为不可导入的 main，Type 变为关键字 type。执行 go build 后再执行 go test |
| [Java](java.md) | 默认 payments.Receipt。保留模块边界，检查包名小写后是否撞名，给 Prx 和 Servant 等类留出名称 |
| [Kotlin](kotlin.md) | 默认 payments.Receipt。与 Java 使用独立源码集，注意模块常量生成的 Consts 名称 |
| [Android](others.md) | 默认前缀下为 prx.Payments.Receipt。模块大小写与 Java 默认包布局不同 |
| [Python](python.md) | 从 Payments.PaymentTypes 导入 Receipt。避免 class.tars、__init__.tars 和与运行时同名的包，例如 tars |
| [Rust](rust.md) | PaymentTypes.rs 挂载为 payment_types，内部模块为 payments，模型为 Receipt。见下节 |
| [Node.js](nodejs.md) | 模型文件 PaymentTypesTars.js，接口文件 PaymentServiceProxy.js。通过 Payments 访问模型 |
| [TypeScript](typescript.md) | 对应文件后缀为 .ts。两步生成均使用相同的 long_type，编译后实际加载代理 |
| [C#](others.md) | Payments.Receipt 归入 Payments 命名空间，检查属性名转换后是否重叠，并保留一份 TarsCodec.cs |
| [Swift](others.md) | models_only,namespaced 下使用 Payments_Receipt，将所有依赖模型一起编译。codec_only 同名类型需[不同 Target](../tarsios/modules.md) |
| [Objective-C](others.md) | 模型名 PaymentsReceipt。模块和类型直接拼接，避免 Pay + State 与 PayS + tate 这类边界歧义 |

### Rust 文件怎样挂载

读取当前原生生成文件头部的 `// tarsc rust module:`，将后面的标识符原样用于 mod，包括可能出现的 r# 前缀。外层模块来自文件名，内层模块来自 IDL 的 module。依赖文件必须挂在同一级。以下片段假设文件位于 src/generated。

```rust
#[path = "generated/HTTP2Client.rs"]
pub mod http2_client;
#[path = "generated/XMLParser.rs"]
pub mod xml_parser;
```

HTTPClient 转为 http_client，HTTP2Client 转为 http2_client，XMLParser 转为 xml_parser。不要只在小写字母与大写字母之间加下划线。当前生成器会检查同一批输入的文件模块名，以及同一作用域内的字段、方法和参数转换冲突。

## 编译器会检查哪些问题

- 同一次生成的目标路径按忽略大小写的规则检查，包括 ZIP、JAR 内的文件、外部清单和描述文件。即使部署机使用大小写敏感的文件系统，也不要依赖文件名大小写区分产物。跨命令交付仍建议使用独立空目录。
- C 和 C++ 的保护宏使用语言标识，以及由文件主名和模块名序列计算的摘要。从 ef70e09 起，C++ 在仅有 tars 模块且主名为 AdminF、AuthF、BaseF、ConfigF、EndpointF、LogF、NodeF、NotifyF、PropertyF、QueryF、RequestF、StatF 之一时沿用 SDK 的旧宏（如 __BASEF_H_），业务模块同名文件仍用摘要。不要在业务代码中引用生成的保护宏。不同目录的同名头文件仍需改名或隔离。
- Go 原生生成器检查包名和特殊文件后缀。Python 检查导入路径中的关键字。检查范围不包含所有语言、所有运行时符号和业务已有类型，仍要实际编译和加载。
- 以 [多文件工程](multi-file.md) 和[团队交付](multi-team.md)为例，发布前检查独立构建、合并构建和下游应用三个环节。仅看生成文件数量无法判断类型有没有被遮蔽。

## 字段名还要避开生成成员

例如把消息正文命名为 payload，把写入目标命名为 destination。若使用 writeTo，Go 导出后会变成 WriteTo，Python 则会直接覆盖同名方法。下面列出当前源码版检查的结构体成员，大小写按目标语言实际生成结果比较。

| 目标 | 需要避开的名字 |
| --- | --- |
| Go 原生 | ReadFrom、WriteTo、ReadBlock、WriteBlock、ResetDefault。还要避免 id 与 Id 这类导出后重名的组合 |
| C++ | className、MD5、writeTo、readFrom、display、displaySimple、resetDefautlt（生成代码中的拼写）。开启 JSON 时另有 writeToJson、writeToJsonString、readFromJson、readFromJsonString |
| Python | writeTo、readFrom、toBuffer、fromBuffer、writeToJson、readFromJson、toJsonString、fromJsonString、writeToJsonString、readFromJsonString、`_fields`、`__tars_class__`、`__init__`、`__dict__` |
| Node.js、TypeScript 的 runtime=tars | `_classname`、`_writeTo`、`_equal`、`_genKey`、toObject、readFromObject、toBinBuffer、constructor、`__proto__` |

错误中的模块、结构体和字段名用于定位定义方。由定义方改名并同步更新各端访问代码。Java、Kotlin 还要检查访问器的签名，不能直接套用 Go 的导出规则。跨团队公共模型按所有消费语言的约束命名，先生成和编译各端 SDK，再做实际读写。

## 已发布名称怎样迁移

只改文件名时，修改 include、输入清单、描述文件逻辑名和业务导入。只改文件名无法消除同包类名冲突。改模块、接口或方法名时检查完整类型名、对象注册、调用端与路由配置。改字段名时保留 tag 和类型，检查 JSON 字段名以及各语言公开 API。先在新目录构建并验证[新旧版本互读](evolution.md)，再替换应用引用，保留旧发布包用于回滚。
