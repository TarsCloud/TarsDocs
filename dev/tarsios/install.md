# 准备 Xcode 和运行库

在 macOS 安装[编译器](../tarsc/install.md)和 Xcode Command Line Tools。命令行模型示例只用 Foundation。构建 iOS 应用还需要安装带 iOS SDK 的 Xcode，并选择可用模拟器或已签名设备。

```sh
command -v tarsc
xcrun swiftc --version
xcrun clang --version
xcrun --sdk iphonesimulator --show-sdk-path
```

最后一行找不到 SDK 时，仍可先运行 [macOS 模型示例](quickstart.md)。需要二进制能力时再按[版本表](../tarsc/versions.md)取得 TarsTup。以下命令在包含 tup 的工作区根目录执行。

```sh
export TARS_ROOT="$PWD"
test -f tup/tup-swift/Package.swift && swift test --package-path tup/tup-swift
test -f tup/tup-oc/tup/tup/Serializable/TarsObjectV2.h && echo "V2 header found"
```

- Swift 二进制模式要求 Swift 5.7 或以上。在 Xcode 中添加本地包 `tup/tup-swift`，把 TarsKit 产品链接到编译生成代码的 Target。
- Objective-C 的 models_only 只需 Foundation 和 ARC。上面的头文件检查只针对旧版 TUP 兼容对象，头文件存在也需要链接相应实现。
- TarsTup 0ee48ea 没有上述 Swift 包，且使用 JceObjectV2.h。找不到配套源码时可以先做模型验证，不要通过重命名头文件绕过依赖差异。
