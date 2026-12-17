import com.qq.tars.server.core.TarsNativeServer;
import com.qq.tars.common.support.Holder;
import demo.UserInfo;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;

public class HelloServer {
    public static class Impl implements testapp.HelloServant {
        public String hello(int no, String name) { return "Hello, " + name; }
    }

    public static class Users implements demo.UserServiceServant {
        private UserInfo makeUser(long id) {
            UserInfo user = new UserInfo();
            user.id = id;
            user.name = "Tars";
            user.tags = List.of("developer");
            user.attrs = Map.of("lang", "java");
            return user;
        }

        public int getUser(long id, Holder<UserInfo> out) {
            out.value = makeUser(id);
            return 0;
        }

        public int getUsers(List<Long> ids, Holder<List<UserInfo>> out) {
            out.value = ids.stream().map(this::makeUser).toList();
            return 0;
        }

        public int updateUser(UserInfo user) { return user.name.isEmpty() ? -1 : 0; }
    }

    public static void main(String[] args) throws Exception {
        try (TarsNativeServer server = TarsNativeServer.builder()
                .app("TestApp").server("HelloServer").bind("127.0.0.1", 10000)
                .servant("TestApp.HelloServer.HelloObj", new Impl()).build().start();
             TarsNativeServer users = TarsNativeServer.builder()
                .app("TestApp").server("HelloServer").bind("127.0.0.1", 10001)
                .servant("TestApp.HelloServer.UserObj", new Users()).build().start()) {
            System.out.println("HelloObj " + server.getBoundPort());
            new CountDownLatch(1).await();
        }
    }
}
