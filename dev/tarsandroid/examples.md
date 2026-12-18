# 一次查询多个用户并显示结果

先用[应用示例](app.md)跑通 Hello，再启动[Go 服务](integration.md)。以下代码保存到 `app/src/main/java/demo/Users.java`，复用示例的后台线程、TextView 和异常提示。

```java
package demo;

import com.qq.tars.android.TarsClient;
import com.qq.tars.common.support.Holder;
import prx.Demo.UserInfo;
import prx.Demo.UserServicePrx;

public final class Users {
    public static String load(String host) throws Exception {
        try (TarsClient client = new TarsClient(host, 10001,
                "TestApp.HelloServer.UserObj", 5000)) {
            Holder<UserInfo[]> result = new Holder<>();
            int code = new UserServicePrx(client).getUsers(new long[]{43, 42, 43}, result);
            if (code != 0) throw new IllegalStateException("getUsers: " + code);
            StringBuilder rows = new StringBuilder();
            for (UserInfo user : result.value) {
                rows.append(user.id).append(" ").append(user.name).append('\n');
            }
            return rows.toString();
        }
    }
}
```

把 Probe.java 的 `HelloCall.run("10.0.2.2")` 换为 `Users.load("10.0.2.2")`，重新构建并安装。Go 示例按输入顺序返回，保留重复 ID。

```text
43 Tars
42 Tars
43 Tars
```

停掉测试服务重试，页面应显示 `RPC failed`。这个例子只查询一次。多次刷新可按[连接管理](connection.md)复用客户端。
