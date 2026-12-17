from TestApp.Hello import HelloProxy, User
from Demo.UserService import UserServiceProxy

src = User()
src.no, src.name = 1, "Tars"
dst = User()
dst.fromBuffer(src.toBuffer())
if (dst.no, dst.name) != (1, "Tars"):
    raise RuntimeError("Unexpected Tars data")

hello = HelloProxy("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000")
users = UserServiceProxy("TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001")
msg = hello.hello(dst.no, dst.name)
code, user = users.getUser(42)
if code != 0:
    raise RuntimeError(f"getUser returned {code}")
if (msg, user.id, user.name) != ("Hello, Tars", 42, "Tars"):
    raise RuntimeError("Unexpected Tars data")
print(msg, user.id)
