# 在 iOS 应用中展示本地用户

在 Xcode 创建 SwiftUI App，保留模板生成的 App 入口。按[生成模式](generator.md)生成 Swift models_only 代码，只把 TestAppTypes.swift 加入应用 Target。将 ContentView.swift 内容替换为以下代码。

```swift
import SwiftUI
import Foundation

struct ContentView: View {
    @State private var text = "等待解码"

    var body: some View {
        VStack {
            Text(text)
            Button("读取用户") {
                do {
                    let bytes = Data(#"{"no":1,"name":"Tars"}"#.utf8)
                    let user = try JSONDecoder().decode(User.self, from: bytes)
                    text = "\(user.no) \(user.name)"
                } catch {
                    text = "用户数据格式错误"
                }
            }
        }
    }
}
```

选择 iOS 模拟器运行，点击按钮应显示 `1 Tars`。删掉输入中的 name 键后重新运行，应看到错误提示。示例在本地解码，不要求网络权限或服务端。

已有 Objective-C 模型的混编项目可在应用的桥接头中导入 `#import "TestAppHello.h"`，确认对应 .m 加入同一 Target。在 Swift 中创建 `let item = TestAppUser()`，分别赋值 `item.no = 1`、`item.name = "Tars"`。这是另一种本地对象，若需要 Codable，显式复制为 `User(no: item.no, name: item.name)`。不要再引入同名旧版 TestAppUser。
