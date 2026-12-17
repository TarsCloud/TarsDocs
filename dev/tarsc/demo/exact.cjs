const { server } = require('@tars/rpc');
const { Exact } = require('./gen/exact/Exact');

class Lookup extends Exact.LookupImp {
    echoKey(current, input) {
        const result = new Exact.Key();
        result.id = input.id;
        current.sendResponse(0, result);
    }
}

const option = new server.BindAdapterOption();
Object.assign(option, {
    endpoint: 'tcp -h 127.0.0.1 -p 10000 -t 5000',
    name: 'TestApp.HelloServer.ExactObjAdapter',
    servant: 'TestApp.HelloServer.ExactObj',
    handleImp: Lookup
});
server.createServer().start(option);
