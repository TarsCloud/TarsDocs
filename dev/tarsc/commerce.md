# 多团队协作与 SDK 发布

先决定由谁控制版本。以下两种方式使用同一份文件归属表。

| 发布方式 | 交付物 | 回退单位 |
| --- | --- | --- |
| 各团队同步上线 | 本页生成一份 `commerce.json`，应用按需生成 | 上一份完整描述和配套 SDK |
| 账户、订单等团队分别上线 | [分团队发布](multi-team.md)四份描述，由应用锁定版本组合 | [恢复验证过的版本组合](multi-team.md#升级账户模型与回滚) |

发布前统一[命名规则](naming.md)，检查公共字段的[默认值与兼容性](evolution.md)。这里用支付和订单团队演示文件归属。只想试一次多语言调用时，直接运行[订单实战](orders.md)。

适用于当前源码构建的 tarsc。要接入已有仓库，复制 [all.args](idl/commerce/all.args) 所在的整个 `idl/commerce` 目录。从包含 idl 的目录运行命令。示例以一个发布版本为单位，四个团队维护九份 IDL，应用可以只接收一个 JSON。

## 谁维护什么

| 团队与输入清单 | 文件 | 允许依赖 |
| --- | --- | --- |
| [公共](idl/commerce/common/inputs.args) | [请求上下文](idl/commerce/common/RequestMeta.tars)、[金额](idl/commerce/common/Money.tars)、[结果码](idl/commerce/common/ResultCode.tars) | 不依赖业务模块 |
| [账户](idl/commerce/account/inputs.args) | [Buyer](idl/commerce/account/AccountTypes.tars)、[查询买家](idl/commerce/account/AccountService.tars) | 公共 |
| [订单](idl/commerce/order/inputs.args) | [Purchase](idl/commerce/order/OrderTypes.tars)、[提交订单](idl/commerce/order/OrderService.tars) | 公共、账户模型 |
| [支付](idl/commerce/payment/inputs.args) | [Receipt](idl/commerce/payment/PaymentTypes.tars)、[结算](idl/commerce/payment/PaymentService.tars) | 公共、订单模型，间接引用账户模型 |

目录归团队所有，模块决定类型的全名。公共目录包含 Shared、Finance、Status 三个模块。PaymentTypes 和 PaymentService 则都属于 Payments。支付接口直接使用 Orders::Purchase，所以即便 Receipt 已间接引用它，接口仍显式包含订单模型。订单不要反向包含支付接口。两边都需要的类型应移到公共层，例如 Finance::Money。

## 统一构建并发布

发布人使用 [all.args](idl/commerce/all.args)。每个团队新增文件时同步修改自己的 inputs.args。路径均相对于执行命令的目录，嵌套清单也一样。

```text
-I idl/commerce
@idl/commerce/common/inputs.args
@idl/commerce/account/inputs.args
@idl/commerce/order/inputs.args
@idl/commerce/payment/inputs.args
```

```sh
tarsc @idl/commerce/all.args --include_imports --descriptor_set_out=commerce.json --dependency_out=commerce.d
```

commerce.json 中有九个文件，逻辑路径如 payment/PaymentService.tars。只传支付接口并加 --include_imports 会遗漏账户和订单的服务定义，因为支付只依赖它们的模型。commerce.d 留在构建机，包含五份清单与九份 IDL 的路径。发布时将 JSON、编译器版本和对应的 SDK 版本一起记录。团队分别交付时见[四团队独立发版与回滚](multi-team.md)。

使用 GNU Make 时将下列内容保存为 Makefile，命令行以 Tab 开头。执行 `make commerce.json`。修改任意团队清单或已列出的 IDL 都会重新导出。删除或重命名旧输入时，同步更新清单并移走旧 commerce.d，避免 Make 仍查找旧路径。

```makefile
commerce.json: idl/commerce/all.args
	tarsc @idl/commerce/all.args --include_imports --descriptor_set_out=commerce.json --dependency_out=commerce.d
-include commerce.d
ifeq ($(wildcard commerce.d),)
.PHONY: commerce.json
endif
```

## 应用在没有 IDL 的机器上生成

将 commerce.json 复制到应用根目录。C++ 和 Go 生成全套 SDK，Python 同时生成工作目录与可交付的 ZIP。最后一条命令只生成订单数据模型及其两项依赖，适合离线报表。

```sh
tarsc --descriptor_set_in=commerce.json --cpp_out=sdk/cpp --go_out=sdk/go --go_opt=module=example.com/hello/sdk/go
tarsc --descriptor_set_in=commerce.json --python_out=sdk/py --manifest_out=python.json --dependency_out=python.d
tarsc --descriptor_set_in=commerce.json --python_out=release.zip
tarsc --descriptor_set_in=commerce.json --python_out=report common/Money.tars account/AccountTypes.tars order/OrderTypes.tars
```

- **Go** 假定已有模块 example.com/hello 并按 [Go 指南](go.md)接入 TarsGo。换模块时同时改 --go_opt 中的导入前缀，保留 sdk/go。检查六个包能否在业务构建中使用。
- **C++** 按 [C++ 指南](cpp.md)配置 TarsCpp，将 sdk/cpp 加入头文件搜索路径，在同一个翻译单元包含 AccountService.h、OrderService.h 和 PaymentService.h。三个头文件应能一起编译。
- **Python** 安装 [Python SDK](python.md)。首次写入空目录时 python.json 列出九份模块代码与六个 __init__.py。再次生成会保留已有的包初始化文件，清单与 python.d 的目标只包含本次写入的九份代码。缺少的初始化文件会补齐。不要把增量清单直接当发布清单。直接生成的 ZIP 包含完整的生成包，不包含手写初始化逻辑和运行时。需要自定义初始化时，在干净目录生成后加入手写文件，再打包整个目录。

```sh
go build -mod=mod ./sdk/go/...
go test -mod=mod ./sdk/go/...
```

只带 release.zip 和下面的 read_receipt.py 到一个空目录。这里用 Python 运行时做本地编解码，无需启动服务。

```python
from Payments.PaymentTypes import Receipt
from Payments.PaymentService import PaymentServiceProxy

receipt = Receipt()
receipt.purchase.orderId = 73
receipt.purchase.buyer.buyerId = 42
receipt.purchase.total.cents = 9900
receipt.purchase.total.currency = "CNY"
receipt.paid = receipt.purchase.total
decoded = Receipt()
decoded.fromBuffer(receipt.toBuffer())
print(decoded.purchase.orderId, decoded.purchase.buyer.buyerId,
      decoded.paid.cents, decoded.paid.currency)
```

```sh
PYTHONPATH=release.zip python3 read_receipt.py
```

预期输出 `73 42 9900 CNY`。如果报缺少 Orders，检查归档中是否有 Orders/OrderTypes.py 和 Orders/__init__.py。如果只交付 report，应用只能导入订单模型及依赖。可直接运行[独立报表应用](multi-team.md#验收报表应用)。要验证真实网络调用，可继续运行[订单服务与多语言客户端](orders.md)。

## 变更怎样发布

新增买家字段时先按[接口演进](evolution.md)分配新 tag，验证旧客户端仍能读取订单。账户、订单、支付模型都要重新编译。修改 AccountService 的方法不会改变 PaymentTypes 的依赖，但完整发布仍需重新导出 JSON。各版本使用独立的空目录，验收后切换消费者引用，回滚时同时恢复旧描述和 SDK。避免将同名旧文件留在导入路径中。

## 给其他语言的应用交付同一版本

仍然只需要 commerce.json。从以下命令中选择需要的目标。Java、Kotlin 和 Android 各用独立工程或源码集，避免把同名的 JVM 类一起编译。

```sh
tarsc --descriptor_set_in=commerce.json --java_out=sdk/java --kotlin_out=sdk/kotlin --android_out=client:sdk/android
tarsc --descriptor_set_in=commerce.json --php_out=sdk/php --rust_out=sdk/rust --csharp_out=sdk/cs
tarsc --descriptor_set_in=commerce.json --c_out=enum_prefix:sdk/c --swift_out=models_only,namespaced:sdk/swift --objc_out=models_only:sdk/objc
```

Node.js 和 TypeScript 客户端需要下列两条命令。先为六份模型和枚举生成 Tars 文件，再为三个接口生成 Proxy 文件。两步保持相同的运行时、长整数选项和各自的输出目录。金额和编号按字符串传递，避免超出 JavaScript 安全整数范围。

```sh
tarsc --descriptor_set_in=commerce.json --node_out=runtime=tars,long_type=string:sdk/node --typescript_out=runtime=tars,long_type=string:sdk/ts common/RequestMeta.tars common/Money.tars common/ResultCode.tars account/AccountTypes.tars order/OrderTypes.tars payment/PaymentTypes.tars
tarsc --descriptor_set_in=commerce.json --node_out=runtime=tars,long_type=string,client=true:sdk/node --typescript_out=runtime=tars,long_type=string,client=true:sdk/ts account/AccountService.tars order/OrderService.tars payment/PaymentService.tars
```

| 应用 | 接入时检查什么 |
| --- | --- |
| [Java](java.md) / [Kotlin](kotlin.md) | 各编译一整棵源码树，确认 payments.Receipt 可引用 orders.Purchase 与 finance.Money |
| [Android](others.md) | 按 client 模式接入 SDK，检查 prx.Payments.PaymentServicePrx 和 Receipt |
| [Node.js](nodejs.md) / [TypeScript](typescript.md) | 载入 PaymentServiceProxy，确认 Payments.Receipt 可以实例化。若缺少 OrderTypesTars，检查第一步的输入 |
| [PHP](php.md) | 加载全部模型后创建 Payments 下的 Receipt，检查 purchase 和 paid 的类型 |
| [Rust](rust.md) | 用 path 属性将九个文件挂在同一级，PaymentTypes.rs 对应 payment_types，OrderTypes.rs 对应 order_types，运行 cargo check |
| [C#](others.md) | 将六个命名空间的源码加入同一项目，每个命名空间只保留一份 TarsCodec.cs |
| [C](others.md) | 九份 .c 统一加入构建，提供 Tars_c.h 的搜索目录并链接 TUP C |
| [Swift](others.md) / [Objective-C](others.md) | 只交付模型。Swift 将全部 .swift 加入目标，Objective-C 编译所有 .m 并启用 ARC |
