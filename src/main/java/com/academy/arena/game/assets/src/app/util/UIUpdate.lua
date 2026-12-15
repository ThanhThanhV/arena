--
-- Author: lxx
-- Date: 2019-03-08 14:05:26
--
local isCloseUpdate = false
local assetsManager       = nil
local UIUpdate = class("UIUpdate", UIBase)
 
function UIUpdate:onInit()
    
    loadTabToKeyTab("TAB_Update")
    self.csbPath = "res/ccs/UIUpdate.csb"
    self:createNode()
    self.Image_2 = g_seekWidgetByName(self._root,"Image_2")
    g_loadTextureByCode(self.Image_2,"res/images/login_bg.png",self)
    self:initView()
    self:assetMgrInit()
    if g_is_ios_check then
        if self.nodes.Text_edition then
            self.nodes.Text_edition:setString("")
        end
    elseif self.nodes.Text_edition then
        self.nodes.Text_edition:setString(g_getVersionId() or "")
    end
    if  device.platform == "android" then
        sdk_getChannelId()
     elseif device.platform == "ios" then
        self:checkDownLoad()
    else
        self:checkDownLoad()
    end
end

function UIUpdate:update()
    if g_sdkChannelId and not self.notCheck then
        self.notCheck = true
        self:checkDownLoad()
    end
end

function os.rmdir(path)
    if CCFileUtils:sharedFileUtils():isDirectoryExist(path) then
        local function _rmdir(path)
            local iter, dir_obj = lfs.dir(path)
            while true do
                local dir = iter(dir_obj)
                if dir == nil then break end
                if dir ~= "." and dir ~= ".." then
                    local curDir = path..dir
                    local mode = lfs.attributes(curDir, "mode") 
                    if mode == "directory" then
                        _rmdir(curDir.."/")
                    elseif mode == "file" then
                        os.remove(curDir)
                    end
                end
            end
            local succ, des = os.remove(path)
            if des then print(des) end
            return succ
        end
        _rmdir(path)
    end
    return true
end

--[[
判断bigVersion >curVersion
]]
function UIUpdate:isBigVersion(bigVersion, curVersion)
    if bigVersion and curVersion and string.utf8len(bigVersion)>0 and string.utf8len(curVersion)>0 then
        local bigVersionList = string.split(bigVersion, ".")
        local bigCurVersion = string.split(curVersion, ".")
        for i=1,3 do
            if tonumber(bigVersionList[i]) > tonumber(bigCurVersion[i]) then
                return true
            elseif tonumber(bigVersionList[i]) < tonumber(bigCurVersion[i]) then
                return false
            end
        end
    end
    return false
end

function UIUpdate:checkPackUncompress( ... )
    -- 
end

function UIUpdate:checkDownLoad()
    if not g_versionData then
        self:enterGame()
        return
    end
    local versionData = g_versionData
    local result = versionData.res
    local update_program = versionData.up_program
    local update = versionData.up_gn
    local py = tonumber(versionData.py)  --1强制强更 2提示强更
    CONNECT_IP_ADDRESS = versionData.way
    g_is_ios_check = versionData.clear
    print("====g_is_ios_check====",g_is_ios_check,versionData.way)
    g_getImeiID()
    if g_is_ios_check then
        self:enterGame()
        return
    end
    
    if result == 0 then
        if update_program then
            self.url_program = versionData.url_program
             if py == 1 then
                g_openDlgWithName("UISureAgain",DlgManager._tips):setData(g_tab("TAB_Update",18, "s_Describe_cn"), handler(self, self.forcedUpdate), nil, nil, nil, function()
                    if device.platform == "windows" then
                        os.exit()
                    else
                        sdk_UserExit()
                    end
                end, nil, nil, nil, {g_tab("TAB_Update",19, "s_Describe_cn"), g_tab("TAB_Update",20, "s_Describe_cn")}, 188)
            elseif py == 2 then
                g_openDlgWithName("UISureAgain",DlgManager._tips):setData(g_tab("TAB_Update",22, "s_Describe_cn"), handler(self, self.enterGame), nil, nil, nil, handler(self, self.forcedUpdate), nil, nil, nil, {g_tab("TAB_Update",23, "s_Describe_cn"), g_tab("TAB_Update",24, "s_Describe_cn")})
            else
                g_openDlgWithName("UISureAgain",DlgManager._tips):setData(g_tab("TAB_Update",3, "s_Describe_cn"), handler(self, self.forcedUpdate), nil, nil, nil, handler(self, self.cancelFunc))
            end
        elseif update then
            local downLoadFilesSize = 0
            local update_packages = versionData.up_packages
            local downFiles = {}
            for k,v in pairs(update_packages) do
                local version = v.ion
                local url_update = v.url
                local md5_update = v.md5
                local size = v.size
                downLoadFilesSize = downLoadFilesSize + size
                local versionFile = v.url_ion
                local lastVersion = v.ion_s
                table.insert(downFiles, {url = url_update, md5 = md5_update, versionFile = versionFile, lastVersion = lastVersion, fileSize = size})
            end
            self.alreadyFiles = {}
            self.downLoadFilesSize = downLoadFilesSize
            self.downFiles = downFiles
            local str = string.format(g_tab("TAB_Update", 1, "s_Describe_cn"), self:getFilleSize( downLoadFilesSize ))
            print("beginUpdate")
            g_openDlgWithName("UISureAgain",DlgManager._tips):setData(str, handler(self, self.toUpdate), nil, nil, nil, handler(self, self.cancelFunc))
        elseif cc.FileUtils:sharedFileUtils():isFileExist("cocos2dx-update-temp-package.zip") then
            local writablePath = cc.FileUtils:sharedFileUtils():getWritablePath()
            cc.ZipUtils:unCompress(writablePath.."cocos2dx-update-temp-package.zip","")
            self:enterGame()
        else
            self:enterGame()
        end
        
    end
end

function UIUpdate:toUpdate()
    self:destroyHttp()
    self:hotUpdate()
    if FAXINGNAME == 'moya' or FAXINGNAME == "moya2" then
        sdk_moyaevent('startPrepare', '')
    end
end

function UIUpdate:cancelFunc()
    -- os.exit() 
    self:toUpdate()
end

function UIUpdate:forcedUpdate()
    print("打开网址：：：：：：：：：：：：：：",self.url_program)
    if device.platform ~= "windows" then
        sdk_openUrl(self.url_program)
    end
    
end

-- 游戏正式的界面
function UIUpdate:initView()
    self.CloseUpDateSever = false

    self.LoadingBar_p = g_seekWidgetByName(self._root, "LoadingBar_p")
    self.LoadingBar_p:setPercent(0)
    self.Text_loading = g_seekWidgetByName(self._root, "Text_loading")
    self.Text_loading:setString("")
    self.Text_dec = g_seekWidgetByName(self._root, "Text_dec")
    self.Text_dec:setString("") 
    self.Panel_effect = g_seekWidgetByName(self._root, "Panel_effect")

    self.Image_1 = g_seekWidgetByName(self._root,"Image_1"):hide()
    self.LoadingBar_p = g_seekWidgetByName(self._root,"LoadingBar_p"):hide()
end

function UIUpdate:getFilleSize( downLoadFilesSize )
    local str 
    downLoadFilesSize = tonumber(downLoadFilesSize)
    if downLoadFilesSize >= 1024*1024 then
        downLoadFilesSize = string.format("%.2f", downLoadFilesSize/1024/1024 ) 
        str =  downLoadFilesSize.."m"
    else
        downLoadFilesSize = string.format("%.2f", downLoadFilesSize/1024 )
        str = downLoadFilesSize.."kb"
    end
    return str
end


function UIUpdate:setUpdatePercent( _curPercent)
    self.Image_1:show()
    self.LoadingBar_p:show()
    local curDownSize = self.curFileSize*_curPercent/100
    local tolPercent = (self.tolFileSize - self.curFileSize + curDownSize) / self.downLoadFilesSize * 100
    self.LoadingBar_p:setPercent(tolPercent)
    self.Text_loading:setString(string.format("%d%%", tolPercent) )
    local width = self.LoadingBar_p:getContentSize().width
    local posx = self.LoadingBar_p:getPositionX()
    if self.curFileSize and tonumber(self.curFileSize) > 0 then
        local curDownSize = self.curFileSize*_curPercent/100
        local fileSize = self.curFileSize
        -- print(curDownSize,fileSize )
        -- print(self:getFilleSize(curDownSize), self:getFilleSize(fileSize))
        local str = string.format(g_tab("TAB_Update", 9, "s_Describe_cn"), self:getFilleSize(self.tolFileSize - self.curFileSize + curDownSize), self:getFilleSize(self.downLoadFilesSize))
        self.Text_dec:setString(str)
    end
    
    self.Panel_effect:setPositionX(posx + width*self.LoadingBar_p:getPercent()/100)


    if _curPercent >= 100 then
        local str = string.format(g_tab("TAB_Update", 10, "s_Describe_cn"), self.curFileIndex, #self.downFiles)
        local ca1 = cc.CallFunc:create(function ( ... )
            print("1111111111111111")
            self.Text_dec:setString(str..".")
        end)

        local ca2 = cc.CallFunc:create(function ( ... )
            print("22222")
            self.Text_dec:setString(str.."..")
        end)

        local ca3 = cc.CallFunc:create(function ( ... )
            print("3333")
            self.Text_dec:setString(str.."...")
        end)
        local de1 = cc.DelayTime:create(0.2)
        local de2 = cc.DelayTime:create(0.2)
        local de3 = cc.DelayTime:create(0.2)
        local seq = cc.Sequence:create(ca1,de1,ca2,de2,ca3,de3)
        self.Text_dec:runAction(cc.RepeatForever:create(seq))
    end
end
    

function UIUpdate:hotUpdate()
    local curVersion = g_getVersionId()
    print("curVersion::::::::",curVersion)
    -- dump(self.downFiles)
    for k,v in pairs(self.downFiles) do
        local url = v.url
        local versionFile = v.versionFile
        local lastVersion = v.lastVersion
        if curVersion == lastVersion  then
            -- url = "https://raw.github.com/samuele3hu/AssetsManagerTest/master/package.zip"
            -- versionFile = "https://raw.github.com/samuele3hu/AssetsManagerTest/master/version"
            local fileSize = v.fileSize
            self:downFile(url, versionFile, fileSize, v)
            return true
        end
    end
    return false
end

function UIUpdate:downFile(downUrl, versionFileUrl, fileSize, v)
    -- 获取设备可写路径
    print("downUrl:",downUrl, versionFileUrl)
    self.curFileSize = fileSize
    if not self.alreadyFiles[downUrl] then
        self.alreadyFiles[downUrl] = v
    end
    self.tolFileSize = 0
    self.curFileIndex = 0
    for k,v in pairs(self.alreadyFiles) do
        self.tolFileSize = self.tolFileSize + v.fileSize
        self.curFileIndex = self.curFileIndex + 1
    end
    -- self.tolFileSize = self.tolFileSize or 0
    -- self.tolFileSize = self.tolFileSize + fileSize
    -- self.curFileIndex = self.curFileIndex or 0
    -- self.curFileIndex = self.curFileIndex + 1
    self.assetsManager:setPackageUrl(downUrl) 
    self.assetsManager:setVersionFileUrl(versionFileUrl)

    self.Text_dec:stopAllActions()
    self:scheduleOnce()
end

-- 延迟  
function UIUpdate:scheduleOnce(  )
    if self._schedule then 
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self._schedule)
        self._schedule = nil
    end 

    local scheduler = cc.Director:getInstance():getScheduler()
    self._schedule = scheduler:scheduleScriptFunc(handler(self,self.ScheduleOnceCallBack),0.8, false)
end

-- 执行下载逻辑
function UIUpdate:ScheduleOnceCallBack(  )
    if self._schedule then 
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self._schedule)
        self._schedule = nil
        self.assetsManager:checkUpdate()
    end 
end 

function UIUpdate:assetMgrInit()
    if self.assetsManager then
        return 
    end
    self.assetsManager = cc.AssetsManager:new("",
        "",
         cc.FileUtils:getInstance():getWritablePath())
    -- 保留所有权，该方法会增加Ref对象的引用计数  
    self.assetsManager:retain()  
    -- 设置一系列委托  
    self.assetsManager:setDelegate(handler(self, self.onError), cc.ASSETSMANAGER_PROTOCOL_ERROR )  
    self.assetsManager:setDelegate(handler(self, self.onProgress), cc.ASSETSMANAGER_PROTOCOL_PROGRESS)  
    self.assetsManager:setDelegate(handler(self, self.onSuccess), cc.ASSETSMANAGER_PROTOCOL_SUCCESS )  
    self.assetsManager:setConnectionTimeout(3)-- 设置连接超时 
    -- 创建一个资源管理器，第一个参数是zip包下载地址，第二个参数是版本文件，第三个参数是保存路径   
end

function UIUpdate:onError(errorCode)
     -- 没有新版本
    if errorCode == cc.ASSETSMANAGER_NO_NEW_VERSION then
        print("111111111no new version")
        self:enterGame()
    elseif errorCode == cc.ASSETSMANAGER_NETWORK then
        -- 网络错误
        print("222222222network error")
        self:hotUpdate()
    elseif errorCode == cc.ASSETSMANAGER_UNCOMPRESS  then 
        print("3333333解压失败") 

    elseif errorCode == cc.ASSETSMANAGER_UNCOMPRESSING then
        print("44444444") 
    elseif errorCode == cc.ASSETSMANAGER_DOWNFINISH  then 
        print("5555555555") 
    end
end

function UIUpdate:onProgress(percent)
    -- 显示下载进度
    self:setUpdatePercent(percent)
end

function UIUpdate:onUncompressProgress(percent)
    print("解压：", percent)
end
-- 下载成功方法回调
function UIUpdate:onSuccess()
    if not self:hotUpdate() then
        self:setUpdatePercent(100)
        self:enterGame()
    end
end

function UIUpdate:destroyHttp()
    if self.m_http then 
        -- self.m_http:destroy()
    end 
end
 
function UIUpdate:enterGame()
    -- 初始化游戏要做的一些事情
    -- 1重新加载
    -- self:destroyHttp()
    -- 初始化游戏之后进入游戏
    -- self.Text_loading:setString("Loading completed")
    if FAXINGNAME == 'moya' or FAXINGNAME == "moya2" then
        sdk_moyaevent('finishPrepare', '')
    end

    g_requireByDecode "src.utils.init"
    g_versonByRemove = nil
    reloadAllSrc()
    
    
    NetWorkResponse = g_requireByDecode("src.pro.NetWorkResponse")
    if g_is_ios_check then
        package.loaded["player_pb"] = nil
        g_requireByDecode("player_pbi")
    end
    NetWorkManager = g_requireByDecode("src.net.NetWorkManager")
    NetWorkManager.sharedInstance()

    
    initCacheFile()

    NetWorkResponse.init()
    initLocalDatasTab()
    AudioUtils.init()
    GameUserDefault.init()
    LocalData.initLocalData()
    FightCache.updateTime()
    display.loadSpriteFrames(g_getdecode("res/plist/common.plist"),g_getdecode("res/plist/common.png"))
    display.loadSpriteFrames(g_getdecode("res/plist/buff.plist"),g_getdecode("res/plist/buff.png"))
    print("111")
    -- self:close()
    print("222")
    g_createLoadingImg()
    NetWorkManager.connect(CONNECT_IP_ADDRESS)
    g_scheduleNodeAction(g_manager,function ( ... )
        g_closeDlgWithName("Logo")
    end)
end
 
return UIUpdate