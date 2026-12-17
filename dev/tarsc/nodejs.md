# Node.js 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 Node.js、`@tars/rpc` 和 `@tars/stream`。下面的命令为客户端和服务端分别生成文件。

## 在已有项目中生成代码

已有项目沿用锁定的依赖。新项目可执行 `npm install @tars/rpc@2.0.17 @tars/stream@2.1.2`。

```sh
tarsc --node_out=runtime=tars,client=true:gen/client Hello.tars
tarsc --node_out=runtime=tars,server=true:gen/server Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/client/HelloProxy.js
gen/server/Hello.js
gen/server/HelloImp.js
```

第一条生成 `gen/client/HelloProxy.js`。第二条生成 `gen/server/Hello.js` 和实现模板 `HelloImp.js`。默认 `--node_out=gen/node` 引用 `@aspect` 包，使用 `@tars` 时务必指定 `runtime=tars`。

## 先检查类型

在项目根目录保存为 `check.cjs`，执行 `node check.cjs`，预期看到包含 no 和 name 的对象。

```js
const { TestApp } = require("./gen/client/HelloProxy");
const user = new TestApp.User();
user.no = 1;
user.name = "Tars";
console.log(user.toObject());
```

`user.toBinBuffer()` 可生成二进制数据。若 IDL 结构体的 long 字段需要保留 64 位精度，在选项列表加入 `long_type=string`（仅覆盖结构体的直接 long 字段，独立参数和容器元素见[精度说明](types.md)），两端都用十进制字符串表示。

## 实现 hello

在项目根目录创建 `service.cjs`，按模板覆盖方法。将下方导出的类注册到现有服务，本机直连参见[启动入口](demo/hello_server.cjs)，平台配置参见 [Node.js 服务启动示例](../../hello-world/tars.js.md)。不要把唯一一份业务实现放在生成目录中。

```js
const { TestApp } = require("./gen/server/Hello");
TestApp.HelloImp.prototype.hello = function (current, no, name) {
    current.sendResponse("Hello, " + name);
};
module.exports = TestApp.HelloImp;
```

## 发起调用

服务启动后在项目根目录保存 `client.cjs`，运行 `node client.cjs`。

```js
const rpc = require("@tars/rpc");
const { TestApp } = require("./gen/client/HelloProxy");
const obj = "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000";
const proxy = rpc.client.stringToProxy(TestApp.HelloProxy, obj);
proxy.setTimeout(3000);
proxy.hello(1, "Tars")
    .then(({ response }) => {
        if (response.return !== "Hello, Tars") throw new Error("Unexpected reply");
        console.log(response.return);
        process.exit(0);
    })
    .catch(error => {
        console.error(error);
        process.exit(1);
    });
```

预期输出 `Hello, Tars`。这里用 process.exit 结束一次性命令行示例，常驻服务应由应用管理连接和进程生命周期。返回值在 `response.return`，out 参数在 `response.arguments`。旧脚本可用 `tarsc --compat=tars2node --client --dir=gen/client Hello.tars`。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.cjs) | `bash demo/run.sh server` | `bash demo/run.sh node` | Hello, Tars 42 |
| 验证[服务端](demo/hello_server.cjs) | `bash demo/run.sh node-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 实现 UserService

[完整服务端](demo/hello_server.cjs)在 10000 提供 HelloObj，在 10001 提供 UserObj。getUser 调用 `current.sendResponse(0, user)`，第一个值是业务码，后续值按 out 顺序传入。getUsers 填充生成器提供的 users 容器。每个请求只发送一次响应。示例用两个 BindAdapterOption 分别绑定对象。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## 用户编号超过安全整数范围怎么办

在当前源码的 string 模式下，导出的 long 常量也是十进制字符串。可直接运行[默认值示例](defaults.md)。

在业务入口保留原始十进制字符串。当前源码的二进制写入会拒绝越界、带小数点或指数的直接 long 字段，旧锁定版需要自行校验。范围和适用条件见[字段校验](types.md)。

`getUser(long id)` 和 `getUsers(vector<long> ids)` 的入参在 JS 运行时用 number 表示。发送端从字符串解析业务编号前先检查范围。比如把 9007199254740993 转成 number 会得到 9007199254740992，事后再转回字符串无法恢复原值。

[完整示例](demo/README.md)的客户端和服务端都使用 `long_type=string`，因此 UserInfo.id 是十进制字符串。这个选项只覆盖结构体的直接 long 字段。服务端还会用 Number.isSafeInteger 检查独立参数和列表中的每一项，遇到超出范围的值整次返回 -2，调用方应忽略 out。-2 是此示例约定的业务码。

需要支持完整 int64 时，请直接运行[无损编号示例](demo/README.md)。新方法把请求和响应的编号都放在 [Key 结构体](Exact.tars) 中，保持原有方法签名不变。

## 配置 npm 脚本

在与 Hello.tars 同级的 package.json 中合并以下 scripts，再执行 `npm run generate`。用项目中锁定的编译器生成，避免手工维护代理文件。

```json
{
  "scripts": {
    "generate": "tarsc --node_out=runtime=tars,client=true:gen/client Hello.tars",
    "check:types": "node check.cjs"
  }
}
```

只生成公共类型时用 `--node_out=runtime=tars:gen/types`，得到 HelloTars.js。客户端需要声明文件时用 `--node_out=runtime=tars,client=true,dts=true:gen/client`。新增方法后对比空目录中新生成的 HelloImp.js 与已有实现，补齐缺少的方法。已有的实现模板会被保留。

## 接入共享 IDL

同一组模型和代理使用相同的 long_type。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
