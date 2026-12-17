# 四个团队独立发版，应用锁定版本

沿用[订单与支付工程](commerce.md)。如果所有团队同步发布，直接用 commerce.json。需要单独升级账户服务时，可以按下面的方式让团队分别交付，应用保留一份版本组合。命令适用于当前源码版，在包含 idl 的目录运行。

## 约定由谁交付哪些文件

| 发布者 | 交付内容 | 构建时可读取的其他团队 IDL |
| --- | --- | --- |
| common | RequestMeta、ResultCode、Money | 无 |
| account | AccountTypes、AccountService | common |
| order | OrderTypes、OrderService | common、AccountTypes |
| payment | PaymentTypes、PaymentService | common、OrderTypes 及其传递依赖 AccountTypes |

清单逐项列出本团队拥有的所有文件，同一文件只能属于一份清单。新增模型时，即使已有接口 include 它，也要把它写入清单。只看统一发布的 JSON 无法发现漏登记的依赖。跨团队引用模型，不引用对方的服务实现或服务定义。需要双向调用的业务可以共用公共类型，让调用关系留在应用层。

## 分别生成四份描述

为方便试用，这里用同一份源码树模拟四个构建环境。实际分仓时按上表拉取对应版本的依赖 IDL，保持共同根目录和相对路径不变。每个命令可单独执行。首次使用时先创建发布目录。

```sh
mkdir -p releases
tarsc -I idl/commerce --descriptor_set_out=releases/common-v1.json @idl/commerce/common/inputs.args
tarsc -I idl/commerce --descriptor_set_out=releases/account-v2.json @idl/commerce/account/inputs.args
tarsc -I idl/commerce --descriptor_set_out=releases/order-v3.json @idl/commerce/order/inputs.args
tarsc -I idl/commerce --descriptor_set_out=releases/payment-v1.json @idl/commerce/payment/inputs.args
```

这里有意省略 --include_imports。四份描述分别包含 3、2、2、2 个文件，外部依赖保留逻辑名，由应用提供对应描述。要独立交付一个自包含的服务包，可以加 --include_imports，此时合并多份包要确认公共定义一致。版本号是示例中的交付约定，tarsc 不解析版本范围。

## 消费者只拿 JSON

在空目录放置 releases 目录，把下列内容保存为 sdk.args，一起纳入应用版本管理。实际发布时同时记录文件摘要、编译器和运行时版本，不要用新内容覆盖已发布的版本。

```text
--descriptor_set_in=releases/common-v1.json
--descriptor_set_in=releases/account-v2.json
--descriptor_set_in=releases/order-v3.json
--descriptor_set_in=releases/payment-v1.json
```

第一条为支付应用生成全部依赖模型和支付接口，第二条为报表应用生成最小模型集。显式选择文件时，编译器会解析依赖，但不会自动写出其他模型。

```sh
tarsc @sdk.args --python_out=pay common/RequestMeta.tars common/ResultCode.tars common/Money.tars account/AccountTypes.tars order/OrderTypes.tars payment/PaymentTypes.tars payment/PaymentService.tars
tarsc @sdk.args --python_out=report common/Money.tars account/AccountTypes.tars order/OrderTypes.tars
```

## 验收报表应用

按 [Python 指南](python.md)安装运行时。只复制 report 到新目录，保存以下文件为 read_order.py。这里也可以使用[统一交付示例](commerce.md)生成的同名目录。

```python
from Orders.OrderTypes import Purchase

order = Purchase()
order.orderId = 9007199254740993
order.buyer.buyerId = 42
order.total.cents = 9900
order.total.currency = "CNY"
copy = Purchase()
copy.fromBuffer(order.toBuffer())
print(copy.orderId, copy.buyer.buyerId, copy.total.cents, copy.total.currency)
```

```sh
PYTHONPATH=report python3 read_order.py
```

应输出 `9007199254740993 42 9900 CNY`。若加载时提示缺少 Finance，检查交付目录是否含 Finance/Money.py。缺少 Accounts 时检查 AccountTypes.py。不要临时把完整 SDK 加到搜索路径，这会掩盖漏交付的文件。

## 升级账户模型与回滚

1. 账户团队给 Buyer 增加 `1 optional string nickname;`，保留原有 tag 0。用原来的发布命令另存为 account-v3.json，保留 v2。
2. 在 sdk.args 中只替换账户版本，重新生成到新的空目录。不要同时加载 v2 和 v3，否则同名定义不一致会触发 duplicate descriptor name。缺少整份账户描述则会报 missing dependency。
3. 用新版生产的数据运行旧报表，再用旧数据运行新版报表。检查订单号、买家编号和金额，确认新字段缺失时的默认值。协议变更还需按[兼容性指南](evolution.md)检查字段编号和类型。能够成功合并描述不能证明历史版本兼容。
4. 如果出现问题，恢复旧版 sdk.args 并切回原先构建的 SDK 目录。不要混用两版生成物。独立部署的各服务仍需分别验证 RPC，参见[订单服务联调](orders.md)。

## 只向报表团队交付模型

先区分两个范围。编译器先加载所有输入 JSON 并检查其中每个文件的依赖，之后才按命令末尾的逻辑名选择生成文件。只拿 account-v2.json，即使只选 account/AccountTypes.tars，包里的 AccountService 仍需要 common/RequestMeta.tars 等定义。临时解决办法是同时提供 common-v1.json。长期只消费模型的团队可改用下面的分包方式。

发布方在原源码根目录执行。common 只有公共类型，其他团队分别发布模型和接口。保持逻辑路径稳定，记录服务版本所依赖的模型版本。

```sh
mkdir -p layers
tarsc -I idl/commerce --descriptor_set_out=layers/common-models-v1.json @idl/commerce/common/inputs.args
tarsc -I idl/commerce --descriptor_set_out=layers/account-models-v2.json idl/commerce/account/AccountTypes.tars
tarsc -I idl/commerce --descriptor_set_out=layers/account-api-v2.json idl/commerce/account/AccountService.tars
tarsc -I idl/commerce --descriptor_set_out=layers/order-models-v3.json idl/commerce/order/OrderTypes.tars
tarsc -I idl/commerce --descriptor_set_out=layers/order-api-v3.json idl/commerce/order/OrderService.tars
tarsc -I idl/commerce --descriptor_set_out=layers/payment-models-v1.json idl/commerce/payment/PaymentTypes.tars
tarsc -I idl/commerce --descriptor_set_out=layers/payment-api-v1.json idl/commerce/payment/PaymentService.tars
```

消费者在新目录中只放 layers 下的账户、订单和公共模型三份 JSON。第一条只需要账户模型，第二条生成报表应用需要的三个文件及包初始化文件。复制上面的 read_order.py，沿用相同的运行命令和预期输出。

```sh
tarsc --descriptor_set_in=layers/account-models-v2.json --python_out=buyer
tarsc --descriptor_set_in=layers/common-models-v1.json --descriptor_set_in=layers/account-models-v2.json --descriptor_set_in=layers/order-models-v3.json --python_out=report common/Money.tars account/AccountTypes.tars order/OrderTypes.tars
```

支付应用另外拿 payment-models-v1.json 和 payment-api-v1.json，将这五份描述逐行写入新的 sdk.args，每行沿用上面的 --descriptor_set_in 格式。执行支付应用的生成命令。无需账户或订单的接口包。

## 用真实订单验收版本组合

按前面的整团队方案，在 v2、v3 和 rollback 三个目录分别生成 report。前两个使用对应账户版本，第三个恢复 v2，其余团队的版本保持不变。在三个目录的父目录保存 order_io.py。每次运行只加载一个 SDK，避免 Python 缓存同名模块。

```python
import sys
from pathlib import Path
from Orders.OrderTypes import Purchase

action, filename = sys.argv[1:]
order = Purchase()
if action == "write":
    order.orderId, order.buyer.buyerId = 9007199254740993, 42
    order.total.cents, order.total.currency = 9900, "CNY"
    if hasattr(order.buyer, "nickname"):
        order.buyer.nickname = "Lin"
    Path(filename).write_bytes(order.toBuffer())
elif action == "read":
    order.fromBuffer(Path(filename).read_bytes())
    print(order.orderId, order.buyer.buyerId, order.total.cents, order.total.currency,
          repr(getattr(order.buyer, "nickname", None)))
else:
    raise SystemExit("use write or read")
```

```sh
PYTHONPATH=v2/report python3 order_io.py write old.bin
PYTHONPATH=v3/report python3 order_io.py write new.bin
PYTHONPATH=v2/report python3 order_io.py read old.bin
PYTHONPATH=v3/report python3 order_io.py read old.bin
PYTHONPATH=v3/report python3 order_io.py read new.bin
PYTHONPATH=rollback/report python3 order_io.py read new.bin
```

四次读取的前四列均应为 `9007199254740993 42 9900 CNY`。最后一列依次为 `None`、`''`、`'Lin'`、`None`。旧模型没有 nickname，新模型读旧数据时应有这个属性且取空字符串。两份二进制应不同。

反例是只把账户模型的 tag 0 从 long 改成 string。即使订单、支付描述仍能与它一起生成，读取 old.bin 也会出现类型不匹配。此时撤回该组合，保留原字段，另分配新 tag 添加可选字段，待所有读方升级后再迁移写方。如果把 buyerId 移到 tag 1，或者另加必填的 tag 1 字段 region，旧订单都没有该字段，Python 会报 require field not exist。保留原 tag，新字段先设为 optional。
