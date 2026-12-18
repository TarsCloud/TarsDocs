# iOS 排错

| 现象 | 如何定位和处理 |
| --- | --- |
| `No such module TarsKit` | 确认本地包有 Package.swift，给编译生成文件的 Target 链接 TarsKit。只读 JSON 时改用 [models_only](generator.md) |
| `invalid redeclaration of User` | 查看 Compile Sources，移除重复模式或[拆分 Target](modules.md) |
| JSON 缺少键或类型错误 | 输出 DecodingError 的 codingPath，核对[属性类型](types.md)和枚举值 |
| 字节相同但解码失败 | 确认传入的是原始 Data，排除十六进制文本、外层标签和 TUP 包头 |
| `TarsObjectV2.h` 找不到 | 对照[版本表](../tarsc/versions.md)，确认使用兼容输出和相应头文件路径 |
| `unrecognized selector` 指向旧分类方法 | 核对旧库是否包含分类实现及目标链接设置，先跑[参数区测试](tup.md) |
| Objective-C 模型可编译但无法链接 | 检查 .m 的 Target Membership、ARC 和重复符号，见[模型接入](objc.md) |
| 默认代理缺少调用运行时 | 回到[接入选型](README.md)，明确现有网络层要处理的数据格式 |

提交问题时附上生成命令、最小 IDL、目标架构、运行库版本和脱敏样本，注明是在命令行、模拟器还是真机复现。
