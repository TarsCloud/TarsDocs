const { server } = require('@tars/rpc');
import { Exact } from './gen/exact/Exact';

class Lookup extends Exact.LookupImp {
    echoKey(current: Exact.LookupImp.echoKeyCurrent, input: Exact.Key) {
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
