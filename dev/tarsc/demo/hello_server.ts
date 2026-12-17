const { server } = require('@tars/rpc');
import { TestApp } from './gen/ts/Hello';
import { Demo } from './gen/ts/UserService';
import type { List } from '@tars/stream';

class Service extends TestApp.HelloImp {
    hello(current: TestApp.HelloImp.helloCurrent, no: number, name: string) {
        current.sendResponse('Hello, ' + name);
    }
}

function makeUser(id: number) {
    const user = new Demo.UserInfo();
    user.id = String(id);
    user.name = 'Tars';
    user.tags.push('developer');
    user.attrs.set('lang', 'typescript');
    return user;
}

class Users extends Demo.UserServiceImp {
    getUser(current: Demo.UserServiceImp.getUserCurrent, id: number) {
        if (!Number.isSafeInteger(id)) return current.sendResponse(-2, new Demo.UserInfo());
        current.sendResponse(0, makeUser(id));
    }

    getUsers(current: Demo.UserServiceImp.getUsersCurrent, ids: List<number>, users: List<Demo.UserInfo>) {
        let valid = true;
        ids.forEach(id => { if (!Number.isSafeInteger(id)) valid = false; });
        if (!valid) return current.sendResponse(-2, users);
        ids.forEach(id => { users.push(makeUser(id)); });
        current.sendResponse(0, users);
    }

    updateUser(current: Demo.UserServiceImp.updateUserCurrent, user: Demo.UserInfo) {
        current.sendResponse(user.name ? 0 : -1);
    }
}

for (const [name, port, handleImp] of [
    ['HelloObj', 10000, Service],
    ['UserObj', 10001, Users]
] as const) {
    const servant = 'TestApp.HelloServer.' + name;
    const option = new server.BindAdapterOption();
    Object.assign(option, {
        endpoint: 'tcp -h 127.0.0.1 -p ' + port + ' -t 5000',
        name: servant + 'Adapter', servant, handleImp
    });
    server.createServer().start(option);
}
