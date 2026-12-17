import com.qq.tars.android.TarsClient;
import com.qq.tars.common.support.Holder;
import prx.TestApp.HelloPrx;
import prx.Demo.UserInfo;
import prx.Demo.UserServicePrx;

public class AndroidClient {
    public static void main(String[] args) throws Exception {
        String host = args.length == 0 ? "127.0.0.1" : args[0];
        try (TarsClient a = new TarsClient(host, 10000, "TestApp.HelloServer.HelloObj", 5000);
             TarsClient b = new TarsClient(host, 10001, "TestApp.HelloServer.UserObj", 5000)) {
            String msg = new HelloPrx(a).async_hello(1, "Tars").get(5, java.util.concurrent.TimeUnit.SECONDS);
            Holder<UserInfo> out = new Holder<>();
            if (!"Hello, Tars".equals(msg) || new UserServicePrx(b).getUser(42, out) != 0 ||
                out.value.id != 42 || !"Tars".equals(out.value.name)) throw new AssertionError();
            System.out.println(msg + " " + out.value.id);
        }
    }
}
