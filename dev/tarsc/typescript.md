# TypeScript 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 Node.js、TypeScript、`@types/node`、`@tars/rpc` 和 `@tars/stream`。

## 在已有项目中生成代码

只使用客户端时，执行第一条命令即可。

```sh
tarsc --typescript_out=runtime=tars,client=true:gen/ts-client Hello.tars
tarsc --typescript_out=runtime=tars,server=true:gen/ts-server Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/ts-client/HelloProxy.ts
gen/ts-server/Hello.ts
gen/ts-server/HelloImp.ts
```

客户端使用 HelloProxy.ts。服务端由 Hello.ts 分发请求，HelloImp.ts 提供实现模板。将这些源码纳入 tsconfig.json 的 include 范围。省略 `runtime=tars` 会使用另一套 `@aspect` 依赖和目录结构。

## 使用代理

在项目根目录创建 `request.ts`。由应用调用 request 并处理 Promise 异常。将对象名和地址交给 `@tars/rpc` 的 client.stringToProxy，传入生成的 TestApp.HelloProxy，绑定方式见 [Node.js 调用示例](nodejs.md)。

```ts
import { TestApp } from "./gen/ts-client/HelloProxy";

export async function request(proxy: TestApp.HelloProxy): Promise<string> {
    const user = new TestApp.User();
    user.no = 1;
    user.name = "Tars";
    const { response } = await proxy.hello(user.no, user.name);
    return response.return;
}
```

`user.toObject()` 可查看字段，`user.toBinBuffer()` 返回 Stream.BinBuffer。大整数结构体字段按需在生成选项中加入 `long_type=string`。

## 实现服务并检查类型

将下面的代码放在根目录 `service.ts` 中，服务启动时注册导出的类。`current.sendResponse` 的参数类型由 hello 的返回类型决定。

```ts
import { TestApp } from "./gen/ts-server/Hello";
TestApp.HelloImp.prototype.hello = function (current, no, name) {
    current.sendResponse("Hello, " + name);
};
export const HelloService = TestApp.HelloImp;
```

运行 `npx tsc --noEmit` 检查项目。若运行时仍报 `hello not implemented`，检查启动文件是否加载了业务实现，避免加载原始占位模板。已有 tars2node 项目可执行 `tarsc --compat=tars2node --ts --client --dir=gen/ts-client Hello.tars`。

需要在代理中引用其他文件的结构体时，先生成公共类型，参见[跨模块订单客户端](orders.md)。

## 从空目录编译客户端

准备 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，并把 [client.ts](demo/client.ts) 和 [tsconfig.json](demo/tsconfig.json) 保存到同一目录。以下命令使用 Node.js 的 CommonJS 模块模式，与上面的 request.ts 片段独立。最后一步需要[双接口服务](demo/README.md)已启动。

```sh
npm init -y
npm install @tars/rpc@2.0.17 @tars/stream@2.1.2
npm install --save-dev typescript@5.9.3 @types/node@20
tarsc --typescript_out=runtime=tars,client=true,long_type=string:gen/ts Hello.tars UserService.tars
npx tsc -p tsconfig.json
node dist/client.js
```

客户端将代理绑定到两个直连对象。`response.arguments.user.id` 在这组选项下为字符串，getUser 的输入仍为 number。类型检查失败时先确认代码导入的是本次生成的 gen/ts 文件。

RPC 超时或断线会让 Promise 拒绝，应在 await 外层捕获并保留原始异常。收到响应后还要单独判断 response.return，再访问 response.arguments。见[完整客户端](demo/client.ts)和[订单查询](demo/orders/client.ts)。设置代理等待上限可参考[Node.js 示例](nodejs.md)。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.ts) | `bash demo/run.sh server` | `bash demo/run.sh typescript` | Hello, Tars 42 |
| 验证[服务端](demo/hello_server.ts) | `bash demo/run.sh typescript-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 实现 UserService

[完整服务端](demo/hello_server.ts)在 10000 提供 HelloObj，在 10001 提供 UserObj。用生成的 getUserCurrent 和 getUsersCurrent 约束 sendResponse 的参数。批量查询使用 @tars/stream 的 List，按请求顺序 push 到输出容器，最后调用 `current.sendResponse(0, users)`。示例只传安全整数范围内的编号。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## 用户编号超过安全整数范围怎么办

当前源码在 string 模式下将导出的 long 常量声明为 string。升级后重新生成类型声明并检查使用这些常量的调用方。参见[默认值示例](defaults.md)。

在业务入口保留原始十进制字符串。当前源码的二进制写入会拒绝越界、带小数点或指数的直接 long 字段，旧锁定版需要自行校验。范围和适用条件见[字段校验](types.md)。

`getUser(long id)` 和 `getUsers(vector<long> ids)` 的入参在 JS 运行时用 number 表示。发送端从字符串解析业务编号前先检查范围。比如把 9007199254740993 转成 number 会得到 9007199254740992，事后再转回字符串无法恢复原值。

[完整示例](demo/README.md)的客户端和服务端都使用 `long_type=string`，因此 UserInfo.id 是十进制字符串。这个选项只覆盖结构体的直接 long 字段。服务端还会用 Number.isSafeInteger 检查独立参数和列表中的每一项，遇到超出范围的值整次返回 -2，调用方应忽略 out。-2 是此示例约定的业务码。

需要支持完整 int64 时，请直接运行[无损编号示例](demo/README.md)。新方法把请求和响应的编号都放在 [Key 结构体](Exact.tars) 中，保持原有方法签名不变。

## 接入共享 IDL

将模型和接口一起纳入类型检查，避免混入旧声明文件。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
