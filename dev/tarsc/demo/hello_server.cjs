const { server } = require('@tars/rpc');
const { TestApp } = require('./gen/server/Hello');
const { Demo } = require('./gen/server/UserService');

class Service extends TestApp.HelloImp {
    hello(current, no, name) {
        current.sendResponse('Hello, ' + name);
    }
}

function makeUser(id) {
    const user = new Demo.UserInfo();
    user.id = String(id);
    user.name = 'Tars';
    user.tags.push('developer');
    user.attrs.set('lang', 'node');
    return user;
}

class Users extends Demo.UserServiceImp {
    getUser(current, id) {
        if (!Number.isSafeInteger(id)) return current.sendResponse(-2, new Demo.UserInfo());
        current.sendResponse(0, makeUser(id));
    }

    getUsers(current, ids, users) {
        let valid = true;
        ids.forEach(id => { if (!Number.isSafeInteger(id)) valid = false; });
        if (!valid) return current.sendResponse(-2, users);
        ids.forEach(id => { users.push(makeUser(id)); });
        current.sendResponse(0, users);
    }

    updateUser(current, user) {
        current.sendResponse(user.name ? 0 : -1);
    }
}

for (const [name, port, handleImp] of [
    ['HelloObj', 10000, Service],
    ['UserObj', 10001, Users]
]) {
    const servant = 'TestApp.HelloServer.' + name;
    const option = new server.BindAdapterOption();
    Object.assign(option, {
        endpoint: 'tcp -h 127.0.0.1 -p ' + port + ' -t 5000',
        name: servant + 'Adapter', servant, handleImp
    });
    server.createServer().start(option);
}
