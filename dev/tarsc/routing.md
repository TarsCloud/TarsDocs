# 接口与参数

从 [Hello.tars](Hello.tars) 的 `string hello(int no, string name)` 开始，调用方传入编号和姓名，服务端直接返回字符串。查询订单还要区分“查无此单”和“调用失败”，可以把结果放在 `out` 参数中。

## 输入、输出和返回值

[Lookup.tars](Lookup.tars) 定义了 `int find(routekey long id, out Order order)`。

| 位置 | 作用 | 调用方怎么处理 |
| --- | --- | --- |
| 返回值 | 业务状态 | 先确认 RPC 成功，再判断返回码。此例中 0 表示成功，−2 表示查无此单 |
| `id` | 输入参数 | 传入订单编号。`routekey` 标记该参数可用于路由 |
| `order` | 输出参数 | 服务端回填订单，业务成功后读取。不同语言的接收方式见 [out 参数对照表](types.md#用哪个字段接收结果) |

## 参数编号与上限

方法写作 `返回类型 方法名(参数列表);`，无业务返回值用 void。普通参数从客户端传给服务端，out 表示服务端回填结果。二进制 RPC 以参数位置分配字段编号，插入、删除或交换参数可能破坏兼容性。编号 0 留给返回值，输入和 out 一起按声明顺序从 1 编号，最多 255 个。例如 find 的 id 占 1，order 占 2。即使返回 void，首个参数仍用 1。

`1.1.0-dev.2` 可能接受 256 个参数，生成的 Go 代码会在 WriteInt32 或 ReadInt32 处因编号不能表示为 byte 而编译失败。含参数上限检查的新版源码在生成前报告 `maximum is 255 including out parameters`。实际设计优先使用请求和响应结构体，将新增内容作为可选字段追加。已上线的长参数方法应保留原签名，另加一个接收结构体的新方法。

### Java、Kotlin 和 Android 的方法参数限制

255 是二进制协议的参数编号上限。还要保证每个生成方法的 JVM 参数槽位不超过 255。实例方法的接收者占一槽，long 和 double 各占两槽，引用类型各占一槽。同步 out 用 Holder，回调会把 out 值展开。还要计算上下文、回调参数，以及 Kotlin 挂起函数的 continuation 和默认参数等。

以 `int many(long p0, long p1, ...);` 为例，以下各行假定所有参数都是输入 long。省略号只用于说明。

| 生成方式 | 此签名最多可声明的 long 参数 |
| --- | --- |
| Java 默认代理 | 126 |
| Java 仅生成 servant | 127 |
| Kotlin 默认代理，开启协程 | 123 |
| Android 启用 client | 126 |

例如 128 个 long 输入仅显式参数已占 256 槽。含 JVM 检查的源码会在生成时报告 `JVM parameter slots`，旧版本可能到 javac 才提示参数过多。混合参数、out 和返回值会改变计算结果。优先把相关字段合并到请求或响应结构体，并在目标 SDK 上实际编译所有生成文件。

## key 与 routekey

`key` 选择结构体的比较字段，`routekey` 标记 RPC 的路由参数。它们可以独立使用。

### 按字段排序

[Lookup.tars](Lookup.tars) 在 Order 定义后声明 `key[Order, id];`。生成 C++ 后可以直接检查比较函数。

```sh
tarsc --cpp_out=gen/cpp Lookup.tars
grep -n 'operator<' gen/cpp/Lookup.h
```

`operator<` 比较 id。声明多个字段时，例如 `key[Order, id, amountCents];`，生成器依次比较，遇到第一个不同的字段就结束。必须使用结构体内存在且不重复的字段。相同 id 的对象在按该键排序的集合里可能被视为等价，即使其他字段不同。key 不会创建数据库索引，也不改变 RPC 目标地址。

### 传递路由键

在 `int find(routekey long id, out Order order);` 中，调用者仍传普通整数。每个方法只声明一个 routekey。优先使用字符串或整数，保证不同调用方对同一个业务标识有一致的表示。

```sh
tarsc --java_out=gen/java --kotlin_out=gen/kt Lookup.tars
grep -n 'STATUS_GRID_KEY' gen/cpp/Lookup.h
grep -n 'TarsRouteKey' gen/java/store/LookupPrx.java
grep -n 'notifyRouteKey' gen/kt/store/LookupServantDispatcher.kt
```

先运行上一节生成 C++ 头文件。以下结果适用于 1.1.0-dev.2 和 v1.1.0 源码。

| 检查位置 | 可以看到什么 |
| --- | --- |
| C++ 代理 | 同步、普通回调、Promise、协程回调路径都将 id 转成字符串写入请求状态 STATUS_GRID_KEY。字符串参数直接使用原值 |
| Java 代理接口 | 输入参数带 TarsRouteKey 注解，供运行时识别 |
| Kotlin 服务分发器 | 解码方法参数后调用 notifyRouteKey |

**版本边界**　1.0.0 可以解析本例，但 C++ 代理没有上述状态写入。已经依赖服务端染色的工程，需要确认实际使用的生成器产物，详见[锁文件](versions.md)。替换编译器后清理旧生成文件并重新编译客户端。

在 C++ 中可以用请求中的这个值匹配服务端染色配置。单独声明 routekey 不保证同一个编号总被分配到同一台机器，也不自动启用染色。排查时先核对生成代码，再核对运行时配置。使用直连地址的[订单示例](orders.md)只演示方法调用，不依赖注册中心或分片策略。

### 多个键出现时怎样处理

| 声明 | 默认编译行为 | 建议 |
| --- | --- | --- |
| `key[Order, missing];` | 报错 `undefined field` | 修改为结构体中实际存在的字段 |
| `key[Order, id, id];` | 警告 `duplicate field`，继续生成 | 去掉重复项。复合排序可以使用不同的字段 |
| `int find(routekey long a, routekey long b);` | 警告 `multiple routekey`，继续生成 | 只标记一个参数。需要组合键时由调用方按统一规则构造一个字符串 |

在 1.1.0-dev.2 中，最后一种写法会让 C++ 代理依次把 a 和 b 写到同一个 STATUS_GRID_KEY，最终留下 b。不要依赖覆盖顺序。团队构建可用下面的严格模式将这两种警告都当作失败。

```sh
tarsc --fatal_warnings --cpp_out=gen/strict Lookup.tars
```
