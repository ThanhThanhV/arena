local MyApp = class("MyApp")
if device.platform == "windows" then
    __G__TRACKBACK__ = function (errorMessage)
        print("-ts---------------------------------------")
        local luaError = "LUA ERROR: " .. tostring(errorMessage)
        local traceback = debug.traceback()
        release_print(luaError..traceback)
        -- writeErrorLog(str)
        if NO_PRINT_LOG then
        else
            g_openDlgWithName("UIErrorCode",DlgManager._tips,{luaError..traceback})
        end
        -- reportLuaException(luaError, traceback)
        writeLuaExceptionToLocal(luaError, traceback)
        print("-te---------------------------------------")
    end 
else
     __G__TRACKBACK__ = function (errorMessage)
        print("-Gs---------------------------------------")
        local traceback = debug.traceback()
        local luaError = "LUA ERROR: " .. tostring(errorMessage)
        local str = luaError .. "\n"..traceback
        release_print(str)
        -- writeErrorLog(str)
        reportLuaException(luaError, traceback)
        if  SHOW_ERROR_LOG then
            g_openDlgWithName("UIErrorCode",DlgManager._tips,{luaError..traceback})
        end
        print("-Ge---------------------------------------")
    end
end


g_srcAddData = {}
g_srcPaths = {}
function reRequire(className,srcPath)
    -- package.loaded[srcPath] = nil
    g_packageloadedBydecode(srcPath)
    local class = g_requireByDecode(srcPath)
    g_srcAddData[className] = class
    g_srcPaths[className] = srcPath
    return class
end
function reloadAllSrc()
    for className,srcPath in pairs(g_srcPaths) do
        package.loaded[srcPath] = nil
        g_packageloadedBydecode(srcPath)
        local class = reRequire(className,srcPath)
        g_srcPaths[className] = srcPath
        g_srcAddData[className] = class
    end
end


function MyApp:ctor()
    
end

function MyApp:run()
    math.randomseed(os.time())
    
    if not g_manager then
        if device.platform == "android" then
            luaj = g_requireByDecode ("cocos.cocos2d.luaj") --引入luaj
        elseif device.platform == "ios" then
            luaoc = g_requireByDecode ("cocos.cocos2d.luaoc")
        end
        if device.platform == "android"  then
            SdkManager = reRequire("SdkManager","src.app.sdk.android.SdkManager")
        elseif device.platform == "ios" then
            SdkManager = reRequire("SdkManager","src.app.sdk.ios.SdkManager")
        end
        FixUIUtils = reRequire("FixUIUtils","src.app.util.FixUIUtils")
        debug_utils = g_requireByDecode("src.utils.debug_utils")
        g_requireByDecode("src.utils.GameHttp")
        help = reRequire("help","src.utils.help")
        cc.utils = g_requireByDecode("src.framework.cc.utils.init")
        cc.net   = g_requireByDecode("src.framework.cc.net.init")
        framework = g_requireByDecode("src.framework.cc.init")
        initData = reRequire("initData","src.utils.initData")
        UIBase = reRequire("UIBase","src.utils.UIBase")
        AudioUtils = reRequire("AudioUtils","src.utils.AudioUtils")
        GameUserDefault = reRequire("GameUserDefault","src.utils.GameUserDefault")
        UISureAgain = reRequire("UISureAgain","src.app.util.UISureAgain") 
        UILoadResouse = reRequire ("UILoadResouse","src.utils.UILoadResouse")
        PushManager = reRequire("PushManager","src.utils.PushManager") 
        DlgManager = reRequire ("DlgManager","src.utils.DlgManager")
        Logo = reRequire("Logo","src.app.login.Logo")
        UIUpdate = reRequire("UIUpdate","src.app.util.UIUpdate") 
        UILoginArea = reRequire("UILoginArea","src.app.login.UILoginArea")
        UILoginLanguage = reRequire("UILoginLanguage","src.app.login.UILoginLanguage")
        UITipsList = reRequire("UITipsList","src.app.util.UITipsList") 
        g_manager = DlgManager.new()
        if device.platform == "android" or device.platform == "ios" then
            -- sdk_initKeyBoard()
        end
    end
    -- device.platform = "windows"
    if GameUserDefault.getString("game_language") ~= "" then
		g_language = GameUserDefault.getString("game_language")
    else
        g_language = device.language
	end
    if getIsLiuhaiping then
        getIsLiuhaiping()
    end
    if sdk_getIosDevice then
        sdk_getIosDevice()
    end
    if sdk_getTlGamelevelStatus then
        sdk_getTlGamelevelStatus()
    end
    if sdk_get_device_rem then
        sdk_get_device_rem()
    end
    if sdk_getImeiID then
        sdk_getImeiID()
    end
    if FAXINGNAME == "mz3" and device.platform == "android" then
        sdk_getChannelId()
    end
    g_checkResNeedReplay("res/font/fangzheng.ttf")
    g_checkResNeedReplay("res/font/kuhei.ttf")
    g_checkResNeedReplay("src/version")
    g_checkResNeedReplay("res/images/login_bg.png")
    g_checkResNeedReplay("res/icon/update_1.png")
    g_checkResNeedReplay("res/icon/update_2.png")
    g_checkResNeedReplay("res/icon/update_title.png")
    
    -- g_manager:addBgImg()
    g_decodeAllResourse()
    cc.Director:getInstance():setDepthTest(false)--关闭深度测试
    cc.Director:getInstance():setProjection(kCCDirectorProjection2D)
    g_requireByDecode("sgp_pb")
    -- NetWorkResponse = g_requireByDecode("src.pro.NetWorkResponse")
    -- NetWorkManager = g_requireByDecode("src.net.NetWorkManager")
    -- NetWorkManager.sharedInstance()

    -- NetWorkResponse.init()
    if FAXINGNAME == "jxle7" then
        if device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    elseif FAXINGNAME == "jxbh" then
        if device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    elseif FAXINGNAME == "chitu" then
        if device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    elseif FAXINGNAME == "mz3" then
        if device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    elseif FAXINGNAME == "moya" then
        if device.platform == "ios" then
            g_openDlgWithName("Logo")
        elseif device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    elseif FAXINGNAME == "xmt3" then
        if device.platform == "android" then
            g_openDlgWithName("Logo")
        else
            g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
        end
    else
        g_openDlgWithName("Logo"):playAcitonHealthyEndIOS()
    end

    -- collectgarbage("setpause",100)
    -- collectgarbage("setstepmul",2000)

    -- g_requireByDecode "src.utils.init"
 
    -- reloadAllSrc()
    -- initCacheFile()

    -- initLocalDatasTab()
    -- AudioUtils.init()
    -- GameUserDefault.init()
    -- g_openDlgWithName("UILoading")


    -- g_getUpdateResHttpInfo()



--     local data = {}

-- data.sceneid = 1
-- data.maxround = 3
-- data.round = {
--     {
--         round   = 1,
--         warrior = {
--             {
--                 id          = 1,
--                 wtype       = 2,
--                 configid    = 1001,
--                 position    = 1,
--                 level       = 1,
--                 curr_hp     = 100,
--                 max_hp      = 100,
--                 cooldown    = 1,
--                 star = 2,
--                 effect      = {}
--             },
--             {
--                 id          = 1,
--                 wtype       = 2,
--                 configid    = 1001,
--                 position    = 10,
--                 level       = 1,
--                 curr_hp     = 100,
--                 max_hp      = 100,
--                 star = 2,
--                 cooldown    = 1,
--                 effect      = {}
--             }
--         },
--         action = {
--             {
--                 atype = 1,
--                 configid = 11001201,
--                 fireindex = 1,
--                 skillid = 110011,
--                 byeffectid = 1,
--                 costerid = 1,
--                 position = 1,
--                 flag = 0,
--                 off_hp = 0,
--                 target = {
--                    { id = 1,
--                                        off_hp = -20,
--                                        position = 10,
--                                        max_hp = 100,
--                                        flag = 0}
--                 }
--             },
--             {
--                 atype = 1,
--                 configid = 11001201,
--                 fireindex = 2,
--                 skillid = 110011,
--                 byeffectid = 1,
--                 costerid = 1,
--                 position = 10,
--                 flag = 0,
--                 off_hp = 0,
--                 target = {
--                    { id = 1,
--                                        off_hp = -10,
--                                        position = 1,
--                                        max_hp = 100,
--                                        flag = 0}
--                 }
--             },
--             {
--                 atype = 1,
--                 configid = 11001201,
--                 fireindex = 3,
--                 skillid = 110011,
--                 byeffectid = 1,
--                 costerid = 1,
--                 position = 1,
--                 flag = 0,
--                 off_hp = 0,
--                 target = {
--                    { id = 1,
--                                        off_hp = -20,
--                                        position = 10,
--                                        max_hp = 100,
--                                        flag = 0}
--                 }
--             },
--             {
--                 atype = 1,
--                 configid = 11001201,
--                 fireindex = 4,
--                 skillid = 110011,
--                 byeffectid = 1,
--                 costerid = 1,
--                 position = 10,
--                 flag = 0,
--                 off_hp = 0,
--                 target = {
--                    { id = 1,
--                                        off_hp = -10,
--                                        position = 1,
--                                        max_hp = 100,
--                                        flag = 0}
--                 }
--             },
--             {
--                 atype = 1,
--                 configid = 11001201,
--                 fireindex = 5,
--                 skillid = 110011,
--                 byeffectid = 1,
--                 costerid = 1,
--                 position = 1,
--                 flag = 0,
--                 off_hp = 0,
--                 target = {
--                    { id = 1,
--                                        off_hp = -80,
--                                        position = 10,
--                                        max_hp = 100,
--                                        flag = 0}
--                 }
--             }
--         },
--     }
-- }
-- data.atk = {
--     id          = 1,    -- 玩家时：playerid  怪物时：配置id
--     etype       = 2,    -- 玩家或怪物
--     name        = "heheda", -- 玩家名
--     formationid = 1,    -- 阵型id
--     warrior = {
--             {
--                 id          = 1,
--                 wtype       = 2,
--                 configid    = 11001,
--                 position    = 1,
--                 level       = 1,
--                 curr_hp     = 100,
--                 max_hp      = 100,
--                 cooldown    = 1,
--                 star = 2,
--                 effect      = {}
--             },
--         },
-- }
-- data.def = {
--     id          = 1,    -- 玩家时：playerid  怪物时：配置id
--     etype       = 1,    -- 玩家或怪物
--     name        = "heheda", -- 玩家名
--     formationid = 1,    -- 阵型id
--     warrior = {
--             {
--                 id          = 1,
--                 wtype       = 1,
--                 configid    = 11001,
--                 position    = 10,
--                 level       = 1,
--                 curr_hp     = 100,
--                 max_hp      = 100,
--                 star = 2,
--                 cooldown    = 1,
--                 effect      = {}
--             },
--         },

-- }
-- data.notes = {}
-- --  wtype
--     -- herotp  = 1;
--     -- weapon  = 2;
--     -- sprite  = 3;
--     -- monster = 4;
-- data.notes = {}



--     g_openDlgWithNameMore("UIFight",nil,{battleData = data})

-- print("==========",g_now_time())
-- local map = cc.TMXTiledMap:create("test.tmx")
-- DlgManager[DlgManager._bg]:addChild(map)
-- map:setPosition(display.width/2,display.height/2)
-- dump(map:getContentSize())

-- -- local points = map:getObjectGroup("road");
-- -- points = points:getObjects()
-- print("==========",g_now_time())
end

return MyApp


