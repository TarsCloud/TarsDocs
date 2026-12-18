# 在本地运行第一个模型

在包含本手册的工作区进入 `docs/dev/tarsc`，确认 `tarsc` 已在 PATH。按项目语言选择一条命令，无需启动服务。

```sh
bash demo/run.sh swift
bash demo/run.sh objc
```

两条命令均应输出 `1 Tars`，但检查内容不同。

| 示例 | 实际执行 | 出错时先查 |
| --- | --- | --- |
| [main.swift](../tarsc/demo/main.swift) | User 转成 JSON 后解回并校验 | [Codable 字段](codable.md) |
| [main.m](../tarsc/demo/main.m) | 初始化 TestAppUser 并读写属性 | [ARC 和编译目标](objc.md) |

只有单独的 IDL 时，将 [Hello.tars](../tarsc/Hello.tars) 和 main.swift 保存到空目录后执行以下命令。Objective-C 对应命令见[模型接入](objc.md)。

```sh
tarsc --swift_out=models_only:gen Hello.tars
swiftc gen/TestApp/TestAppTypes.swift main.swift -o probe
./probe
```

要验证 Tars 字段字节，改用[独立 Swift Package 示例](swift.md)。要显示到模拟器，按[应用示例](examples.md)操作。macOS 上的输出只证明本地模型可用。
