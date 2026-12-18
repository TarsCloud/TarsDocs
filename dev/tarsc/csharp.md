# C# 使用指南

工程接入、示例与排错见[开发指南](../tarscsharp/README.md)。

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 [.NET 8 SDK](../tarscsharp/quickstart.md) 或示例脚本需要的 Mono 与 Roslyn。示例在进程内分发请求。

## 在已有项目中生成代码

```sh
tarsc --csharp_out=gen/cs Hello.tars
```

将 TestApp 下 Hello.cs、TarsCodec.cs、HelloPrx.cs 和 HelloServant.cs 一起编译。IDL 字段 no、name 对应 No、Name。方法 hello 保留原名。异步代理需要单独绑定，out 参数只由同步方法返回。多个模块同名类型使用完整命名空间。

## 直接运行完整示例

在 Tars 工作区的 `docs/dev/tarsc` 目录按[运行环境](demo/README.md)准备依赖。执行 `bash demo/run.sh csharp`，预期输出 `1 Tars`。也可按 [.NET 控制台工程](../tarscsharp/quickstart.md)运行 [Check.cs](demo/Check.cs)。接入网络前先验证[字段编解码](../tarscsharp/codec.md)，再实现[传输适配](../tarscsharp/transport.md)。

## 接入共享 IDL

按[多文件构建](multi-file.md)列出输入，按[命名规则](naming.md)检查冲突。多个团队分别发布时请[锁定依赖版本](multi-team.md)。

[生成选项](options.md) · [输出清单与代码示例](others.md) · [常见问题](faq.md)

进阶示例见[.NET 独立类库、out 参数与批量调用](../tarscsharp/projects.md)。
