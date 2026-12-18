# Go 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要引入 `github.com/TarsCloud/TarsGo/tars` 的 Go 模块。没有项目可从[独立 Go 工程](getting-started.md)开始。

## 在已有项目中生成代码

在 go.mod 所在目录执行。

```sh
tarsc --go_out=gen/go Hello.tars
go build ./gen/go/...
go test ./gen/go/...
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/go/testapp/Hello.go
```

Hello.go 同时包含 User 的读写方法、Hello 代理和服务分发代码。以下假设 go.mod 中的模块名为 `example.com/hello`，请按实际模块名替换导入前缀。

## 先在本地验证数据

保存为 `check.go`，运行 `go run check.go`，预期打印 `1 Tars`。此步骤不需要服务端。

```go
package main

import (
    "fmt"
    "example.com/hello/gen/go/testapp"
    "github.com/TarsCloud/TarsGo/tars/protocol/codec"
)

func main() {
    user := testapp.User{No: 1, Name: "Tars"}
    buf := codec.NewBuffer()
    if err := user.WriteTo(buf); err != nil { panic(err) }
    var decoded testapp.User
    if err := decoded.ReadFrom(codec.NewReader(buf.ToBytes())); err != nil { panic(err) }
    fmt.Println(decoded.No, decoded.Name)
}
```

## 注册服务

把下面的类型放在服务端包内，导入上面的 testapp 包和 `github.com/TarsCloud/TarsGo/tars`。在 main 中调用 `serve()`，使用与对象名匹配的服务配置启动。

```go
type helloImp struct{}

func (helloImp) Hello(no int32, name string) (string, error) {
    return "Hello, " + name, nil
}

func serve() {
    if cfg := tars.GetServerConfig(); cfg == nil || cfg.App == "" { panic("pass --config=server.conf") }
    testapp.NewHello().AddServant(helloImp{}, "TestApp.HelloServer.HelloObj")
    tars.Run()
}
```

## 客户端调用

在客户端 main 中使用相同导入并引入 fmt。服务启动后应打印 `Hello, Tars`。

```go
obj := "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000"
proxy := testapp.NewHelloClient(obj, tars.NewCommunicator())
reply, err := proxy.Hello(1, "Tars")
if err != nil { panic(err) }
fmt.Println(reply)
```

启动配置见 [TarsGo 示例](../../hello-world/tarsgo.md)。

## 直接运行完整示例

在 `docs/dev/tarsc` 目录打开两个终端。先用 `bash demo/run.sh server` 启动[服务端](demo/server.go)，再执行 `bash demo/run.sh go` 运行[客户端](demo/client.go)，应看到 `Hello, Tars 42`。脚本分别构建两个入口，使用[本机配置](demo/server.conf)，并生成 Hello 和 [UserService](types.md) 两套接口。用 Ctrl+C 停止服务。详见[运行环境](demo/README.md)。

## 检查文件名和包名

原生生成器将模块名转为小写包名。不要将 Account 与 account 分给两个团队。当前源码版会检查同一次生成的输入和传递依赖。分开调用时也要在集成构建中统一检查。JobTypes.tars 可用于业务包，job_test.tars 会映射为仅测试时参与的文件。旧版生成后可能通过 go test 却无法在业务中构建，务必先运行 go build。详见[跨语言命名规范](multi-file.md)。

## 跨模块引用与自动生成

例如 Buyer.tars 在 Model 模块中定义 Buyer，Query.tars 包含前者，在 Search 模块的 Query 接口声明 `int find(Model::Buyer buyer);`。生成到同一个 Go module 下时，业务包 model 和 TarsGo 的 model 会同时出现在代理文件中。当前原生生成器会给业务包加文件内别名 idlPkg_model，类型引用变为 `idlPkg_model.Buyer`。包目录仍是 model，业务代码可自行指定导入别名，无需改 go.mod 或 IDL。

对 bytes、context、json、fmt、tars、model、codec、basef、requestf、tup、current、endpoint 和 tools 同样处理。若升级后仍报重复导入，检查是否混入旧代理文件，重新生成模型与代理并在 go.mod 所在目录运行 `go build ./...`。两个业务模块仅有大小写区别时仍应改名，别名不能区分相同的包路径。

若 `go.mod` 中的模块为 `example.com/hello`，生成目录为 `gen/go`，请将两者拼接为原生模式的导入前缀。使用本手册 [idl](multi-file.md) 中的三个文件：

```sh
tarsc -I idl/common --go_out=gen/go --go_opt=module=example.com/hello/gen/go idl/common/Base.tars idl/common/User.tars idl/service/Query.tars
go build -mod=mod ./gen/go/...
go test -mod=mod ./gen/go/...
```

首次编译时 `-mod=mod` 允许 Go 补齐 go.mod 和 go.sum。仅设置 replace 时也可这样运行。检查依赖变化后提交两个文件。在依赖已完整的工程或只读 CI 中，使用 `go test -mod=readonly ./gen/go/...`。

可把下面一行放在与 Hello.tars 同目录的 Go 源文件内，然后在该目录执行 `go generate .`。生成前保证 tarsc 已加入 PATH。

```go
//go:generate tarsc --go_out=gen/go --go_opt=module=example.com/hello/gen/go Hello.tars
```

[完整客户端](demo/client.go)用 `ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)` 为 hello 设置 5 秒截止时间，随后 `defer cancel()` 释放资源。出错先处理 err，不使用返回对象。需要传递请求上下文时调用 `proxy.HelloWithContext(ctx, 1, "Tars")`，其中 ctx 为调用方持有的 context.Context。服务端对应实现带 Context 的方法，并改用 AddServantWithContext。示例服务读取配置后才注册对象，若报 `servant obj name not found`，先核对启动参数和适配器中的 servant 名。

## 保持已有包路径

```sh
tarsc --compat=tars2go -outdir=legacy -module=example.com/hello Hello.tars
```

此命令生成 `legacy/TestApp/Hello.go` 和 `Hello.tars.go`。注意包目录大小写和原生模式不同。兼容模式用 `-include` 查找 IDL，`-I` 指定 Go 导入路径。已有 go:generate 项目见 [tars2go 接入](../tarsgo/tarsc.md)。

### 如何区分取消和超时

在收到错误的分支检查 `ctx.Err()`。等于 `context.Canceled` 表示调用方已取消，等于 `context.DeadlineExceeded` 表示截止时间已到，其他情况保留原 RPC 错误。当前 TarsGo 在等待响应时可能把二者都报告为 request timeout。不要只匹配错误字符串。取消等待不会回滚服务端已经执行的写操作。

## IDL 没有循环，为什么 Go 包会循环

[Model.tars](idl/modules/cycle/Model.tars) 在 App 中定义 Job，[Account.tars](idl/modules/cycle/Account.tars) 的 Accounts::User 保存一个 App::Job，而 [Service.tars](idl/modules/cycle/Service.tars) 又在 App 中声明带 Accounts::User 输出参数的接口。文件只沿 Service → Account → Model 引用，但 Go 按模块建包，得到 app → accounts → app。当前源码的原生生成会报告 `Go package import cycle` 并列出路径。调整 module 导入前缀不能改变这组依赖。

**只消费基础模型时**，可以从一份完整的描述文件中只选择 Model.tars。以下命令在上文的独立 Go 工程内执行，保留 idl/modules/cycle 原始目录。生成器检查本次选择的文件及其传递依赖，未选中的下游接口不会阻止独立模型生成。整个描述集仍需通过 IDL 语义检查。

```sh
tarsc -I idl/modules/cycle --include_imports --descriptor_set_out=cycle.json idl/modules/cycle/Service.tars
tarsc --descriptor_set_in=cycle.json --go_out=gen/model Model.tars
go build -mod=mod ./gen/model/...
go test -mod=mod ./gen/model/...
```

检查 gen/model/app/Model.go。选择 Service.tars 会带入循环所涉及的全部依赖，仍需采用以下方案之一。

**新项目建议抽出公共类型。** 把 Model.tars 的 `module App` 改成 `module Common`，将 Account.tars 中的字段类型改成 `Common::Job`。Service.tars 无需修改。包依赖变成 app → accounts → common。按上面的原生方式同时生成三份 IDL，并对整个生成目录执行 go test。已有项目迁移时同步修改使用完整类型名的调用方。

**必须保留旧 IDL 时**，在使用原始文件的独立 Go 工程中按以下方式运行。假设 go.mod 模块名为 example.com/hello，已引入 TarsGo，并且保留了 idl/modules/cycle 的目录结构。

```sh
tarsc --compat=tars2go -outdir=legacy -module=example.com/hello -module-cycle idl/modules/cycle/Service.tars
go build -mod=mod ./legacy/...
go test -mod=mod ./legacy/...
```

检查 legacy/Model/App、legacy/Account/Accounts 和 legacy/Service/App 三个目录。两个 App 包有各自的导入路径，调用方可用 `model "example.com/hello/legacy/Model/App"` 和 `service "example.com/hello/legacy/Service/App"` 区分。不要与原生模式的产物混编。分批生成的独立输入可能对编译器不可见，最终应编译整个工程。

## 接入共享 IDL

跨包引用先对齐 module 路径，再排查导入环。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
