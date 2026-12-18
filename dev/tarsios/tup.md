# 在 Objective-C 旧工程中识别 TUP 数据

先确认工程使用的运行库。下例针对 `tup/tup-oc/tup/tup/Serializable` 下含 TarsObjectV2.h 的版本，要求目标已链接对应实现和 NSString 分类。生成 Foundation 模型不会自动引入这些代码。

| 手中的数据 | 入口 |
| --- | --- |
| 业务结构体字段 | 按匹配的旧序列化类型读写 |
| 命名参数区 | UniAttribute 的 attributeData 和 fromAttributeData |
| 完整请求包 | UniPacket 的请求头和 attributes，沿用工程原有封包逻辑 |

在已链接旧库的 ARC 测试目标中导入 `UniAttribute.h`，在测试方法内检查一个字符串参数。

```objc
UniAttribute *attrs = [UniAttribute new];
[@"Tars" setInAttributes:attrs withName:@"name"];
NSData *payload = [attrs attributeData];
UniAttribute *copy = [UniAttribute fromAttributeData:payload];
NSString *name = [NSString stringWithName:@"name" inAttributes:copy];
NSCAssert([name isEqualToString:@"Tars"], @"name mismatch");
```

只把参数区传给 fromAttributeData。业务联调还应使用脱敏历史报文核对包版本、方法名、参数名和类型。`UniPacket.h` 标为 deprecated 的旧存取方法可逐步迁移到 attributes。上例不发送请求，也不验证完整 TUP 包。

旧库部分实现使用手动引用计数。按[迁移步骤](migration.md)分别确认库和生成文件的 ARC 设置。Swift TarsKit 的字段流不能直接解开这个参数区。

## 在 macOS 单独运行参数区测试

使用上文的 TarsObjectV2 版源码，按[环境准备](install.md)设置 TARS_ROOT。在空目录保存 check.m，将上面的五行代码放到注释处。

```objc
#import "UniAttribute.h"
int main(void) {
    @autoreleasepool {
        // 在此插入字符串参数测试
    }
    return 0;
}
```

```sh
headers="$TARS_ROOT/tup/tup-oc/tup/tup/Serializable"
clang -fobjc-arc -I"$headers" -c check.m -o check.o
clang -framework Foundation -fno-objc-arc -I"$headers" check.o "$headers"/*.m -o check
./check && echo PASS
```

预期输出 `PASS`。测试入口单独启用 ARC，库中的 .m 文件按手动引用计数编译。这里只用参数区，不需要编译实现完整请求包的 .mm 文件。
