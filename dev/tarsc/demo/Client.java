import com.qq.tars.client.*;
import com.qq.tars.common.support.Holder;
import testapp.HelloPrx;
import demo.UserInfo;
import demo.UserServicePrx;

public class Client {
    public static void main(String[] args) throws Exception {
        Communicator comm = CommunicatorFactory.getInstance().getCommunicator(new CommunicatorConfig());
        try {
            HelloPrx hello = comm.stringToProxy(HelloPrx.PROXY,
                "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000");
            UserServicePrx users = comm.stringToProxy(UserServicePrx.PROXY,
                "TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001");
            String msg = hello.promise_hello(1, "Tars").get(5, java.util.concurrent.TimeUnit.SECONDS);
            Holder<UserInfo> out = new Holder<>();
            if (!"Hello, Tars".equals(msg) || users.getUser(42, out) != 0 ||
                out.value.id != 42 || !"Tars".equals(out.value.name)) throw new AssertionError();
            System.out.println(msg + " " + out.value.id);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw ex;
        } catch (java.util.concurrent.ExecutionException ex) {
            System.err.println("Hello RPC failed: " + ex.getCause());
            throw ex;
        } catch (java.util.concurrent.TimeoutException ex) {
            System.err.println("Hello timed out after 5 seconds");
            throw ex;
        } finally {
            comm.shutdown();
        }
    }
}
