from tars.kernel import Application
from TestApp.Hello import Hello
from Demo.UserService import UserInfo, UserService


class HelloImp(Hello):
    def initialize(self):
        pass

    def destroy(self):
        pass

    def hello(self, no, name, current):
        return "Hello, " + name


class Users(UserService):
    def initialize(self):
        pass

    def destroy(self):
        pass

    def getUser(self, id, user, current):
        user.id, user.name = id, "Tars"
        user.tags.append("developer")
        user.attrs["lang"] = "python"
        return 0

    def getUsers(self, ids, users, current):
        for id in ids:
            user = UserInfo()
            code = self.getUser(id, user, current)
            if code != 0:
                return code
            users.append(user)
        return 0

    def updateUser(self, user, current):
        return 0 if user.name else -1


class Server(Application):
    def initialize(self):
        self.users = Users()
        self.addServant(self.users, "TestApp.HelloServer.UserObj")
        self.impl = HelloImp()
        self.addServant(self.impl, "TestApp.HelloServer.HelloObj")

    def destroyApp(self):
        pass


if __name__ == "__main__":
    server = Server()
    server.main(["hello_server.py", "--config=hello.conf"])
    server.waitForShutdown()
