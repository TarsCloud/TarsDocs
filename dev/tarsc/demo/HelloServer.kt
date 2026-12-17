import com.qq.tars.server.core.TarsNativeServer
import com.qq.tars.common.support.Holder
import demo.UserInfo
import java.util.concurrent.CountDownLatch

class HelloImpl : testapp.HelloServant {
    override fun hello(no: Int, name: String) = "Hello, $name"
}

class Users : demo.UserServiceServant {
    private fun makeUser(id: Long) = UserInfo(id = id, name = "Tars",
        tags = mutableListOf("developer"), attrs = mutableMapOf("lang" to "kotlin"))

    override fun getUser(id: Long, user: Holder<UserInfo>): Int {
        user.value = makeUser(id)
        return 0
    }

    override fun getUsers(ids: MutableList<Long>, users: Holder<MutableList<UserInfo>>): Int {
        users.value = ids.map(::makeUser).toMutableList()
        return 0
    }

    override fun updateUser(user: UserInfo) = if (user.name.isEmpty()) -1 else 0
}

fun main() {
    TarsNativeServer.builder()
        .app("TestApp").server("HelloServer").bind("127.0.0.1", 10000)
        .servant("TestApp.HelloServer.HelloObj", HelloImpl()).build().start().use {
            println("HelloObj ${it.boundPort}")
            TarsNativeServer.builder()
            .app("TestApp").server("HelloServer").bind("127.0.0.1", 10001)
            .servant("TestApp.HelloServer.UserObj", Users()).build().start().use {
                println("UserObj ${it.boundPort}")
                CountDownLatch(1).await()
            }
        }
}
