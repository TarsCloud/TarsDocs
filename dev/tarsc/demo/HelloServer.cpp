#include "servant/Application.h"
#include "Hello.h"
#include "UserService.h"

class HelloImp : public TestApp::Hello {
public:
    void initialize() override {}
    void destroy() override {}
    std::string hello(tars::Int32, const std::string& name, tars::TarsCurrentPtr) override {
        return "Hello, " + name;
    }
};

class UserImp : public Demo::UserService {
public:
    void initialize() override {}
    void destroy() override {}

    tars::Int32 getUser(tars::Int64 id, Demo::UserInfo& user, tars::TarsCurrentPtr) override {
        user.id = id;
        user.name = "Tars";
        user.tags = {"developer"};
        user.attrs = {{"lang", "cpp"}};
        return 0;
    }

    tars::Int32 getUsers(const std::vector<tars::Int64>& ids, std::vector<Demo::UserInfo>& users,
                         tars::TarsCurrentPtr current) override {
        for (auto id : ids) {
            Demo::UserInfo user;
            auto code = getUser(id, user, current);
            if (code != 0) return code;
            users.push_back(user);
        }
        return 0;
    }

    tars::Int32 updateUser(const Demo::UserInfo& user, tars::TarsCurrentPtr) override {
        return user.name.empty() ? -1 : 0;
    }
};

class Server : public tars::Application {
public:
    void initialize() override {
        addServant<UserImp>("TestApp.HelloServer.UserObj");
        addServant<HelloImp>("TestApp.HelloServer.HelloObj");
    }
    void destroyApp() override {}
};

int main(int argc, char **argv) {
    Server app;
    app.main(argc, argv);
    app.waitForShutdown();
}
