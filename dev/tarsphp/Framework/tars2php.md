# tars2php说明文档

> 使用下文的锁定工具前，先按[版本选择](../../tarsc/versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。
    
## 简介 
tars2php主要功能是通过tars协议文件，自动生成client端和server端php代码，方便大家使用。（server端主要为框架代码，实际业务逻辑需要自己补充实现）    
## 使用说明 
如果用户只有使用打包解包需求的,那么使用流程如下: 
1. 准备一份tars协议文件，例如example.tars
2. 编写一个tars.proto.php文件，这是用来生成代码的配置文件。
    ```php
    //本范例的servant name为PHPTest.PHPServer.obj    
    return array(    
        'appName' => 'PHPTest', //tars服务servant name 的第一部分    
        'serverName' => 'PHPServer', //tars服务servant name 的第二部分    
        'objName' => 'obj', //tars服务servant name 的第三部分    
        'withServant' => true,//决定是服务端,还是客户端的自动生成    
        'tarsFiles' => array(    
            './example.tars' //tars文件的地址    
        ),    
        'dstPath' => './server/', //生成php文件的位置    
        'namespacePrefix' => 'Server\servant', //生成php文件的命名空间前缀 );    
    ```
3. 执行php ./tars2php.php ./tars.proto.php    
4. 工具会根据servant name自动生成三级目录结构，demo中会在./server目录下生成PHPTest/PHPServer/obj/目录，obj目录下的classers是struct对应的php对象，tars目录是tars协议文件本身。    
 如example.tars中的struct:    
    ```  
    struct SimpleStruct {    
        0 require long id=0;    
        1 require unsigned int count=0;    
        2 require short page=0;    
    };    
    ```    
    转变成classes/SimpleStruct.php  
    ```php    
    <?php    
        
    namespace Server\servant\PHPTest\PHPServer\obj\classes;    
        
    class SimpleStruct extends \TARS_Struct {    
       const ID = 0; //tars协议中的tag    
       const COUNT = 1;    
       const PAGE = 2;    
           
       public $id; //元素的实际值    
       public $count;     
       public $page;     
           
       protected static $_fields = array(    
          self::ID => array(    
             'name'=>'id', //tars协议中没个元素的name    
             'required'=>true, //tars协议中是require或者optional    
             'type'=>\TARS::INT64, //类型    
             ),    
          self::COUNT => array(    
             'name'=>'count',    
             'required'=>true,    
             'type'=>\TARS::UINT32,    
             ),    
          self::PAGE => array(    
             'name'=>'page',    
             'required'=>true,    
             'type'=>\TARS::SHORT,    
             ),    
       );    
        
       public function __construct() {    
          parent::__construct('PHPTest_PHPServer_obj_SimpleStruct', self::$_fields);    
       }    
    }    
    ```    
    
5. 以example.tars中的interface部分会自动生成单独的已interface命名的php文件。 例如`int testLofofTags(LotofTags tags, out LotofTags outtags);`接口生成的方法如下    

    - server部分 
    ```php  
    <?php  
        //注意生成文件中的注释部分会在server启动的时候转换为php代码，如非必要，请勿修改.    
        //server部分具体实现需要自己继承完成,注释说明依次如下    
        //参数为struct类型，对应$tags变量，对应的php对象在\Server\servant\PHPTest\PHPServer\obj\classes\LotofTags    
        //参数为struct类型，对应$outtags变量，对应的php对象在\Server\servant\PHPTest\PHPServer\obj\classes\LotofTags，是输出参数    
        //接口防止为int    
       /**    
        * @param struct $tags \Server\servant\PHPTest\PHPServer\obj\classes\LotofTags    
        * @param struct $outtags \Server\servant\PHPTest\PHPServer\obj\classes\LotofTags =out=    
        * @return int     
        */    
       public function testLofofTags(LotofTags $tags,LotofTags &$outtags);    
    ```      
    - client部分  
    ```php   
    <?php  
       try {    
          $requestPacket = new RequestPacket(); //构建请求包需要的参数    
          $requestPacket->_iVersion = $this->_iVersion;    
          $requestPacket->_funcName = __FUNCTION__;    
          $requestPacket->_servantName = $this->_servantName;    
              
          $encodeBufs = [];    
        
          $__buffer = TUPAPIWrapper::putStruct("tags",1,$tags,$this->_iVersion); //打包第一个参数tags    
          $encodeBufs['tags'] = $__buffer;    
              
          $requestPacket->_encodeBufs = $encodeBufs; //在请求包中设置请求bufs    
        
          $sBuffer = $this->_communicator->invoke($requestPacket,$this->_iTimeout); //发送请求包，接收返回包    
        
          $ret = TUPAPIWrapper::getStruct("outtags",2,$outtags,$sBuffer,$this->_iVersion); //从返回包中解出第一个输出参数outtags    
          return TUPAPIWrapper::getInt32("",0,$sBuffer,$this->_iVersion); //解出返回参数 返回参数 name是空，tag为0    
        
       }    
       catch (\Exception $e) {    
          throw $e;    
       }    
    ```

## PHP 统一编译器

已有 Composer 项目保留 PHP 配置入口。当前 src/tarsc.php 调用包内脚本解析编译器，再传 --compat=tars2php 和 --composer。若 --resolve 失败，先进入 vendor/phptars/tars2php 执行 `sh scripts/install-tarsc.sh`，再回到原配置执行目录。

独立验证可按 [PHP CLI 示例](../../tarsc/php.md)加载 phptars 并用 Go 对端检查请求与响应。CLI 验证不覆盖 Swoole 的进程管理、配置与部署。跨团队模型需要同步更新 tarsFiles 和引用目录，参见[多文件交付](../../tarsc/multi-file.md)。

先确认项目安装的 phptars/tars2php 包含 src/tarsc.php。以下为 tars-tcp-server 示例，从示例根目录执行，替换为校验过的 宿主机程序绝对路径。也可在 scripts 目录继续运行 `bash tars2php.sh`。

```sh
export TARSC_EXECUTABLE=/absolute/path/to/tarsc
cd tars
php ../src/vendor/phptars/tars2php/src/tars2php.php ./tars.proto.php
```

- 配置由 PHP 加载，只使用可信配置。相对路径按执行目录解析。tarsFiles 可列出多份 .tars，dstPath 下按 appName/serverName/objName 建目录，classes 存放结构体，tars 存放输入副本。namespacePrefix 只加到 PHP 命名空间。
- withServant 为 true 时生成服务接口，保留协议注解与引用输出参数。为 false 时生成使用 Communicator 和 TUPAPIWrapper 的客户端。HTTP 示例使用 tarsclient.proto.php。两端请使用独立目标目录，同名 Servant.php 会被覆盖。新工具不会清空整个目录，删除或重命名 IDL 后需检查残留文件。
- 也可单独设置 TARSC_BIN。取消两个变量后由包内安装脚本在 PATH 或共享缓存查找与 tarsc.lock 匹配的程序。生成时需要 PHP CLI，实际调用还需要 phptars 扩展和对应运行库。Linux arm64 若负数解码异常，请检查扩展的 char 符号位，本轮使用 `-fsigned-char`。配置文件名中的 proto 不代表 Protobuf，.proto 文件仍由 proto2php.php 处理。
