# 多语言订单实战

[Order.tars](idl/orders/Order.tars) 定义 `Shop::OrderInfo`，包含买家、金额、状态和扩展属性。[OrderService.tars](idl/orders/OrderService.tars) 引用该结构并声明创建、查询和分页方法。它们是[单文件订单查询](idl.md)的扩展示例，模块和方法名不同，不要混用生成物。

开始前先看[多语言接口设计](design.md)，确认编号范围和金额单位。

先用 Go 创建订单，再任选 C++、Java 或 TypeScript 查询同一笔数据。示例只在内存保存订单，不连接数据库。停掉占用 10000、10002 的 Hello 示例，保持订单服务运行到最后一步。

## 准备一个空目录

按[运行环境](demo/README.md)安装 tarsc、Go 和 TarsGo，设置 TARSGO_DIR 为 TarsGo 根目录的绝对路径。以下命令使用 Bash，先进入 docs 仓库的 dev/tarsc 目录。为避免两个 main 参与同一次编译，下面分别按文件构建。

```sh
work=$(mktemp -d "${TMPDIR:-/tmp}/shop.XXXXXXXX")
mkdir -p "$work/idl"
cp -R idl/orders "$work/idl/"
cp demo/orders/* "$work/"
cd "$work"
pwd
go mod init example.com/shop
go mod edit -replace "github.com/TarsCloud/TarsGo=$TARSGO_DIR"
```

记下 pwd 打印的目录，另一终端也在这个目录执行命令。公共类型和接口放在五个文件中。

| 文件 | 用途 |
| --- | --- |
| [Base.tars](idl/orders/Base.tars) | Common::Page 的 offset 从 0 开始，limit 允许 1 到 100 |
| [ErrorCode.tars](idl/orders/ErrorCode.tars) | 成功 0、非法参数 -1、未找到 -2、重复创建 -3 |
| [Buyer.tars](idl/orders/Buyer.tars) | Accounts::Buyer 包含用户编号与姓名 |
| [Order.tars](idl/orders/Order.tars) | Shop::OrderInfo 嵌套 Buyer，金额单位为分，附带状态和属性 |
| [OrderService.tars](idl/orders/OrderService.tars) | 创建、按编号读取、批量分页读取 |

## 启动服务并写入数据

在终端一执行。生成包的导入前缀由模块名和生成目录拼接得到。修改模块名时也要同步修改两个 Go 源文件的导入路径。

```sh
tarsc -I idl/orders --go_out=gen/go --go_opt=module=example.com/shop/gen/go idl/orders/Base.tars idl/orders/ErrorCode.tars idl/orders/Buyer.tars idl/orders/Order.tars idl/orders/OrderService.tars
go build -mod=mod -o shop-server server.go
go build -mod=mod -o shop-client client.go
./shop-server --config=shop.conf
```

[服务实现](demo/orders/server.go)按 [shop.conf](demo/orders/shop.conf) 注册 Store.ShopServer.OrderObj。终端二进入上面记录的临时目录，执行以下命令。

```sh
./shop-client
```

预期业务输出如下。

```text
42 小林 1990 app
page 43
missing -2
```

[Go 客户端](demo/orders/client.go)写入 42 和 43，查询 42 的嵌套字段，再从两个编号中跳过第一个取一条。最后查询不存在的 999。这里的 -2 是 RPC 成功后由服务端返回的业务码。始终先检查调用错误，再判断业务码，成功后读取 out。重复运行时接受重复创建的 -3，已有订单保持不变。服务重启后要再次运行 Go 客户端。

## 根据业务码决定下一步

以下约定来自 [server.go](demo/orders/server.go)，在调用没有通信错误时才适用。

| 操作和输入 | 结果与处理 |
| --- | --- |
| 新建订单，订单号、购买者编号、金额任一小于等于 0 | 返回 -1，修正输入后再提交 |
| 同一编号再次创建，即使金额不同 | 返回 -3，原数据保留。读取已有记录核实内容，不能假定本次写入成功 |
| 分页 offset 小于 0，或 limit 不在 1 至 100 之间 | 返回 -1。第一页用 offset=0，下一页加上实际读取条数 |
| offset 达到或超过编号列表长度 | 成功，结果为空，停止翻页 |
| 当前页有编号不存在 | 返回 -2，整页失败。先确认缺失的编号，不消费部分结果 |

分页按传入的编号顺序切片，保留重复编号。示例中的 999 特意留空。创建超时后先按订单号查询，再决定是否重试。服务重启会清空记录，实际项目需要持久化存储和唯一性约束。

## 从其他语言查询 42

以下三个客户端都先打印 `42 小林 1990`，再查询 999，打印 `missing -2`。它们只执行读取，第二次只检查业务码，不读取 out。若服务刚启动而未创建数据，先运行上节的 Go 客户端。完成后在终端一按 Ctrl+C。

### C++

使用已安装的 TarsCpp SDK，设置 TARSCPP_INSTALL 为包含 include 和 lib 的绝对路径。以下链接参数对应未启用额外 SSL 等特性的基础 SDK。[客户端源码](demo/orders/client.cpp)用引用取得订单。

```sh
tarsc -I idl/orders --cpp_out=gen/cpp idl/orders/Base.tars idl/orders/ErrorCode.tars idl/orders/Buyer.tars idl/orders/Order.tars idl/orders/OrderService.tars
libs=(-ltarsservant -ltarsutil -lpthread -ldl)
if [[ $(uname) == Darwin ]]; then libs+=(-liconv); fi
"${CXX:-c++}" -std=c++17 -Igen/cpp -I"$TARSCPP_INSTALL/include" client.cpp -L"$TARSCPP_INSTALL/lib" "${libs[@]}" -o shop-cpp
./shop-cpp
```

### Java

使用 JDK 21 和[已构建的运行库](versions.md)。设置 TARS_ROOT 为总仓库绝对路径，或直接指定 TARSJAVA_CP。[Java 客户端](demo/orders/OrderClient.java)通过 Holder 取得返回的 OrderInfo，最后关闭通信器。

```sh
tarsc -I idl/orders --java_out=gen/java idl/orders/Base.tars idl/orders/ErrorCode.tars idl/orders/Buyer.tars idl/orders/Order.tars idl/orders/OrderService.tars
cpj=${TARSJAVA_CP:-"$TARS_ROOT/java/examples/tars-native-server/build/install/tars-native-server/lib/*"}
javac -encoding UTF-8 -proc:none -cp "$cpj" -d classes gen/java/*/*.java OrderClient.java
java -cp "classes:$cpj" OrderClient
```

### TypeScript

[TypeScript 客户端](demo/orders/client.ts)使用 CommonJS。先生成公共类型，然后生成引用这些类型的代理。对所有文件只开 client=true 会缺少 BaseTars、BuyerTars 等导入。在两次生成中保持 long_type 一致。

```sh
npm init -y
npm install @tars/rpc@2.0.17 @tars/stream@2.1.2
npm install -D typescript@5.9.3 @types/node@20
tarsc -I idl/orders --typescript_out=runtime=tars,long_type=string:gen/ts idl/orders/Base.tars idl/orders/ErrorCode.tars idl/orders/Buyer.tars idl/orders/Order.tars
tarsc -I idl/orders --typescript_out=runtime=tars,client=true,long_type=string:gen/ts idl/orders/OrderService.tars
npx --no-install tsc --strict --target ES2020 --module commonjs --skipLibCheck --types node client.ts
node client.js
```

`getOrder(42)` 仍使用 number 参数，返回结构体内的 id 和 amountCents 是字符串。若将来订单号超出安全整数范围，应把请求编号也封装成结构体，并验证两端编解码。详见[字段类型](types.md)。
