# Swift 使用指南

工程接入、示例与排错见[开发指南](../tarsios/README.md)。

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 Swift 和 Foundation。下面先生成 Codable 模型，读写 JSON 无需 TarsKit。

## 在已有项目中生成代码

```sh
tarsc --swift_out=models_only:gen/swift Hello.tars
```

使用 Foundation 的 TestApp/TestAppTypes.swift 做 Codable 往返。多模块同名模型可使用 models_only,namespaced。需要字段流时改用 codec_only，生成 TestApp/HelloTypes.swift 并链接 TarsKit。两种选项互斥，同一目标不要同时编译两份 User。

## 直接运行完整示例

在 Tars 工作区的 `docs/dev/tarsc` 目录按[运行环境](demo/README.md)准备依赖。执行 `bash demo/run.sh swift`，预期输出 `1 Tars`。[main.swift](demo/main.swift) 验证 Codable 往返。需要 Tars 二进制字段流时按 [Swift Package 示例](../tarsios/swift.md)接入 TarsKit。该示例未验证网络 RPC。

## 接入共享 IDL

按[多文件构建](multi-file.md)列出输入，按[命名规则](naming.md)检查冲突。多个团队分别发布时请[锁定依赖版本](multi-team.md)。

[生成选项](options.md) · [输出清单与代码示例](others.md) · [常见问题](faq.md)

进阶示例见[Swift 同名模型与二进制互通](../tarsios/modules.md)。
