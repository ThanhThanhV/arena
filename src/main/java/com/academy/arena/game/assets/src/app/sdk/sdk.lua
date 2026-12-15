local sdk = class("sdk")
local className
local methodName
local signs
local luajava
if cc.PLATFORM_OS_ANDROID == cc.Application:getInstance():getTargetPlatform() then
    className = "org/cocos2dx/lua/AppActivity"
    methodName = 'sendLua'
    signs = "(I)V"
    luajava = require("cocos.cocos2d.luaj")
elseif cc.PLATFORM_OS_IPAD == cc.Application:getInstance():getTargetPlatform() or cc.PLATFORM_OS_IPHONE == cc.Application:getInstance():getTargetPlatform() then
    className = "RootViewController"
    methodName = 'sendLua'
    signs = "(I)V"
    luajava = require("cocos.cocos2d.luaoc")
end


function sdk:ctor()

end

function sdk:getInstance()
    if self.instance == nil then
        self.instance = sdk.new()
    end
    return self.instance
end


function sdk:callbackJava(data)
    
    local function sendjavatolua(prame)
        self:callBackLua(prame)
    end
    if type(data) == "table" then
        data = json.encode(data)
    end
    local ok , ret
    if cc.PLATFORM_OS_ANDROID == cc.Application:getInstance():getTargetPlatform() then
        ok , ret = luajava.callStaticMethod(className,methodName,{data,sendjavatolua})
    elseif cc.PLATFORM_OS_IPAD == cc.Application:getInstance():getTargetPlatform()
        or cc.PLATFORM_OS_IPHONE == cc.Application:getInstance():getTargetPlatform() then
        ok , ret = luajava.callStaticMethod(className,methodName,{data = data,func = sendjavatolua})
    end

    if not ok then
        print("luajerror:",ret)
    else
        print("Thereturn value = ",ret)
    end
end

function sdk:callBackLua(prame)
    local data = json.decode(prame)
    if data ~= nil and type(data) == "table" then

    end
    
end

function sdk:share()
    local data = {funName = "share",data = {}}
    self:callbackJava(data)
end

function sdk:video()
    local data = {funName = "video",data = {videotype = "1"}}
    self:callbackJava(data)
end

function sdk:copy(str)
    local data = {funName = "copy",data = { text = str}}
    self:callbackJava(data)
end

function sdk:initDeviceInfo()
    local className_
    local methodName_
    local signs_
    local luajava_
    if cc.PLATFORM_OS_IPAD == cc.Application:getInstance():getTargetPlatform() or cc.PLATFORM_OS_IPHONE == cc.Application:getInstance():getTargetPlatform() then
        className_ = "AppController"
        methodName_ = 'getDeviceInfo'
        luajava_ = require("cocos.cocos2d.luaoc")

        local ok , ret = luajava_.callStaticMethod(className_,methodName_,{func = function()

        end})
        if ok then
            local info = json.decode(ret)
            dump(info,"getDeviceInfo")
            self._deviceInfo = info
        end
    elseif cc.PLATFORM_OS_ANDROID == cc.Application:getInstance():getTargetPlatform() then
        className_ = "org/cocos2dx/lua/AppActivity"
        methodName_ = 'getDeviceInfo'
        luajava_ = require("cocos.cocos2d.luaj")
        signs_ = "()Ljava/lang/String;"

        local ok , ret = luajava_.callStaticMethod(className_,methodName_,{},signs_)
        if ok then
            local info = json.decode(ret)
            dump(info,"getDeviceInfo")
            self._deviceInfo = info
        end
    end
end

function sdk:getDeviceInfo()
    return self._deviceInfo
end


function sdk:isAndroid()
    return cc.PLATFORM_OS_ANDROID == cc.Application:getInstance():getTargetPlatform()
end

function sdk:isIos()
    return cc.PLATFORM_OS_IPAD == cc.Application:getInstance():getTargetPlatform() or cc.PLATFORM_OS_IPHONE == cc.Application:getInstance():getTargetPlatform()
end

function sdk:isWindows()
    return cc.PLATFORM_OS_WINDOWS == cc.Application:getInstance():getTargetPlatform()
end

return sdk