# key 和 routekey 怎样用

如果目标是按编号比较结构体，用 key。需要把一个方法参数交给支持它的 RPC 运行时处理时，使用 routekey。两者可以独立使用。

## 按字段排序

[Lookup.tars](Lookup.tars) 在 Order 定义后声明 `key[Order, id];`。生成 C++ 后可以直接检查比较函数。

```sh
tarsc --cpp_out=gen/cpp Lookup.tars
grep -n 'operator<' gen/cpp/Lookup.h
```

`operator<` 比较 id。声明多个字段时，例如 `key[Order, id, amountCents];`，生成器依次比较，遇到第一个不同的字段就结束。必须使用结构体内存在且不重复的字段。相同 id 的对象在按该键排序的集合里可能被视为等价，即使其他字段不同。key 不会创建数据库索引，也不改变 RPC 目标地址。

## 传递路由键

在 `int find(routekey long id, out Order order);` 中，调用者仍传普通整数。每个方法只声明一个 routekey。优先使用字符串或整数，保证不同调用方对同一个业务标识有一致的表示。

```sh
tarsc --java_out=gen/java --kotlin_out=gen/kt Lookup.tars
grep -n 'STATUS_GRID_KEY' gen/cpp/Lookup.h
grep -n 'TarsRouteKey' gen/java/store/LookupPrx.java
grep -n 'notifyRouteKey' gen/kt/store/LookupServantDispatcher.kt
```

先运行上一节生成 C++ 头文件。以下结果按 1.1.0-dev.2 核对。

| 检查位置 | 可以看到什么 |
| --- | --- |
| C++ 代理 | 同步、普通回调、Promise、协程回调路径都将 id 转成字符串写入请求状态 STATUS_GRID_KEY。字符串参数直接使用原值 |
| Java 代理接口 | 输入参数带 TarsRouteKey 注解，供运行时识别 |
| Kotlin 服务分发器 | 解码方法参数后调用 notifyRouteKey |

**版本边界**　1.0.0 可以解析本例，但 C++ 代理没有上述状态写入。已经依赖服务端染色的工程，需要确认实际使用的生成器产物，详见[锁文件](versions.md)。替换编译器后清理旧生成文件并重新编译客户端。

在 C++ 中可以用请求中的这个值匹配服务端染色配置。单独声明 routekey 不保证同一个编号总被分配到同一台机器，也不自动启用染色。排查时先核对生成代码，再核对运行时配置。使用直连地址的[订单示例](orders.md)只演示方法调用，不依赖注册中心或分片策略。

## 多个键出现时怎样处理

| 声明 | 默认编译行为 | 建议 |
| --- | --- | --- |
| `key[Order, missing];` | 报错 `undefined field` | 修改为结构体中实际存在的字段 |
| `key[Order, id, id];` | 警告 `duplicate field`，继续生成 | 去掉重复项。复合排序可以使用不同的字段 |
| `int find(routekey long a, routekey long b);` | 警告 `multiple routekey`，继续生成 | 只标记一个参数。需要组合键时由调用方按统一规则构造一个字符串 |

在 1.1.0-dev.2 中，最后一种写法会让 C++ 代理依次把 a 和 b 写到同一个 STATUS_GRID_KEY，最终留下 b。不要依赖覆盖顺序。团队构建可用下面的严格模式将这两种警告都当作失败。

```sh
tarsc --fatal_warnings --cpp_out=gen/strict Lookup.tars
```
