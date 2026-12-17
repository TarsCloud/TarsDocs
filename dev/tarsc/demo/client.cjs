const assert = require('node:assert/strict');
const { client } = require('@tars/rpc');
const { TestApp } = require('./gen/node/HelloProxy');
const { Demo } = require('./gen/node/UserServiceProxy');

async function run() {
    const hello = client.stringToProxy(TestApp.HelloProxy,
        'TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000');
    const users = client.stringToProxy(Demo.UserServiceProxy,
        'TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001');
    const msg = (await hello.hello(1, 'Tars')).response.return;
    const { response } = await users.getUser(42);
    if (response.return !== 0) throw new Error('getUser returned ' + response.return);
    const user = response.arguments.user;
    assert.deepEqual([msg, user.id, user.name], ['Hello, Tars', '42', 'Tars']);
    console.log(msg, user.id);
}

run().then(() => process.exit(0), error => { console.error(error); process.exit(1); });
