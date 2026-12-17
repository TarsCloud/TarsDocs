import com.qq.tars.client.CommunicatorConfig
import com.qq.tars.client.CommunicatorFactory
import com.qq.tars.common.support.Holder
import testapp.HelloPrx
import testapp.helloAsync
import demo.UserInfo
import demo.UserServicePrx

suspend fun main() {
    val comm = CommunicatorFactory.getInstance().getCommunicator(CommunicatorConfig())
    try {
        val hello = comm.stringToProxy(HelloPrx.PROXY,
            "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000")
        val users = comm.stringToProxy(UserServicePrx.PROXY,
            "TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001")
        val msg = try {
            hello.helloAsync(1, "Tars")
        } catch (ex: java.util.concurrent.CancellationException) {
            throw ex
        } catch (ex: Exception) {
            System.err.println("Hello RPC failed: ${ex.message}")
            throw ex
        }
        val out = Holder<UserInfo>()
        check(msg == "Hello, Tars" && users.getUser(42L, out) == 0)
        check(out.value.id == 42L && out.value.name == "Tars")
        println("$msg ${out.value.id}")
    } finally {
        comm.shutdown()
    }
}
