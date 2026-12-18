# 不启动服务，检查 User 的二进制字段

在 [Hello.tars](../tarsc/Hello.tars) 所在目录放入[离线包](install.md)中的 tars-codec JAR。下面只依赖编解码器，可在 JVM 上排除网络、权限和代理配置问题。

保存为 CodecCheck.java。

```java
import com.tars.tup.tars.TarsInputStream;
import com.tars.tup.tars.TarsOutputStream;
import prx.TestApp.User;

public class CodecCheck {
    public static void main(String[] args) {
        TarsOutputStream out = new TarsOutputStream();
        new User(1, "Tars").writeTo(out);
        byte[] data = out.toByteArray();
        User copy = new User();
        copy.readFrom(new TarsInputStream(data));
        if (copy.no != 1 || !"Tars".equals(copy.name)) throw new AssertionError();
        for (byte b : data) System.out.printf("%02x", b & 255);
        System.out.println();
    }
}
```

在 macOS 或 Linux 执行。

```sh
tarsc --android_out=gen Hello.tars
jar=tars-codec-2.0.0.jar
javac -cp "$jar" -d classes gen/prx/TestApp/User.java CodecCheck.java
java -cp "classes:$jar" CodecCheck
```

预期输出 `0001160454617273`。这是直接调用 User.writeTo 得到的字段流，不含结构体外层标签、TUP 包头或 TCP 长度。与 [Swift](../tarsios/codec.md)、[C#](../tarscsharp/compatibility.md) 比较时使用同一个层次。再把姓名换成中文，检查解码结果和双方的字符串编码。
