local help = class("helpClass")

local notPushMsg = nil--{
-- = 20004; 
-- = 20008;
-- = 20009;
-- = 20010;
-- = 20012;
-- = 20013;
-- = 20014;
-- = 20020;
-- = 20065;
-- = 20066;
-- = 20067;
-- = 20068;
-- = 20069;
-- = 20070;
-- = 20071;
-- = 20074;
-- = 20111;
-- = 20122;
-- = 20123;
-- = 20135;
-- = 20145;
-- = 20146;
-- = 20161;
-- = 20162;
-- = 20163;
-- = 20172;
-- = 20186;
-- = 20192;
-- = 20193;
-- = 20194; 
-- }

local manager = ccs.ArmatureDataManager:getInstance()
function g_openDlgWithName(uiName,zorder,args,seedZorder,isGuide)
    local requireIns
    for k,v in pairs(g_srcAddData) do
        if uiName == k then
            requireIns = v
        end
    end
    local ui = g_manager:find(uiName)
    if ui and ui.__cname then
        ui:show()
        g_manager:findGuideFunc()
        if   g_is_guide_task and g_manager:find("UIGuildTask") and uiName ~= "UIBulletin" and uiName ~= "UIGuideFirst"  and uiName ~= "UIRaceLampConsole" and not isGuide then
            if g_checkLearnBfoFinish() then
            else
                g_checkLearnTaskEnd()
            end
        end
        if not g_manager:find("UIGuildTask") and uiName ~= "UIBulletin" and uiName ~= "UIRaceLampConsole" and uiName ~= "UIGuideFirst" and  not isGuide then
            if g_checkLearnBfoFinish() then
            else
                g_checkLearnTaskEnd()
            end
        end
        return ui
    elseif requireIns then
        
    else
        for k,v in pairs(g_classPath) do
            if uiName == k then
                requireIns = v
                break
            end
        end
        requireIns = reRequire(uiName, requireIns)
    end
    if requireIns then
        local ui = requireIns:create(args)
        g_manager:openNew(ui, zorder, seedZorder)
        g_manager:findGuideFunc()
        if   g_is_guide_task and g_manager:find("UIGuildTask") and uiName ~= "UIBulletin" and uiName ~= "UIRaceLampConsole" and uiName ~= "UIGuideFirst" then
            if g_checkLearnBfoFinish() then
            else
                g_checkLearnTaskEnd()
            end
        end
        if not g_manager:find("UIGuildTask") and uiName ~= "UIBulletin" and uiName ~= "UIRaceLampConsole" and uiName ~= "UIGuideFirst" then
            if g_checkLearnBfoFinish() then
            else
                g_checkLearnTaskEnd()
            end
        end
        if g_main_task_id ~=5074 and  uiName ~= "UIBulletin" and uiName ~= "UIWeakGuide" and uiName ~= "UIGuide" and (not g_manager:findMore("UILine",1001) or g_main_task_id == 5107) then
            g_checkWeakGuideOver(nil,uiName)
        end
        if device.platform ~= "ios" and ui and ui.haveNoAllRes then
            g_opendownload_small_packUI(uiName,ui.uType)
        end
        return ui
    end

    print(uiName .. " can't find className")
    return nil
end

function g_CheckDitingPingbi(content,context_type,callback)
    local token = "QTUBY24L9KSR7NM1"
    local params = {
        token = token,
        context_type = context_type,
        context = content,
        data_id = g_player.id .. socket.gettime()
    }
    local url = 'https://gtf.ai.xingzheai.cn/v2.0/game_chat_ban/detect_text'
    g_httpPost(url,params,function ( type,response )      
        callback( type,response)
    end,nil,callback)
end 

function g_openDlgWithNameMore(uiName,zorder,args)
    if  g_is_guide_task and g_manager:find("UIGuildTask")  then
         -- if not g_manager:findMore("UILine",1001) then
            g_checkLearnTaskEnd()    
        -- end
    end
    if not g_manager:find("UIGuildTask")  then
        g_checkLearnTaskEnd()
    end
    local requireIns
    for k,v in pairs(g_srcAddData) do
        if uiName == k then
            requireIns = v
            
        end
    end
    if requireIns then
    else
        for k,v in pairs(g_classPath) do
            if uiName == k then
                requireIns = v
            end
        end
        requireIns = reRequire(uiName, requireIns)
    end
    if requireIns then
        local ui = requireIns:create(args)
        g_manager:openNewMore(ui,zorder)
        g_checkWeakGuideOver(nil,uiName)

        if device.platform ~= "ios" and ui and ui.haveNoAllRes then
            g_opendownload_small_packUI(uiName,ui.uType)
        end

        return  ui
    end
    print(uiName .. " can't find className")
    return nil
end

function g_closeDlgWithName(uiName,zorder)
    --AudioUtils.playEffect("ui_close")
    -- g_checkLearnTaskEnd()
    if not uiName then
        return
    end
    if "UIAdventure" == uiName then
    end
    return g_manager:closeWindowByName(uiName)
end


function g_closeMoreDlgWithName(className,moreUIType)
    --AudioUtils.playEffect("ui_close")
    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        for k,ui in ipairs(DlgManager[v]:getChildren()) do
            if ui and ui.onMessage and ui.__cname == className and ui.moreUIType == moreUIType then
                print('[-=-=g_closeMore-=-=-]', 'className:'..className, 'moreUIType:'..moreUIType)
                ui:removeFromParent()
            end
        end
    end
end

function g_closeAllMoreDlgWithName(className)
    --AudioUtils.playEffect("ui_close")
    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        for k,ui in ipairs(DlgManager[v]:getChildren()) do
            if ui and ui.onMessage and ui.__cname == className then
                ui:removeFromParent()
            end
        end
    end
end

function g_sendOnMessage(msgId,reader)
    if UIMessageList then
        UIMessageList.onMessage(msgId,reader)
    end
    if LoginCache then
        LoginCache.onMessage(msgId,reader)
    end
    
    if PlayerCache then
        PlayerCache.onMessage(msgId,reader)
    end

    if ItemCache then
        ItemCache.onMessage(msgId,reader)
    end
    
    if HeroCache then
        HeroCache.onMessage(msgId,reader)
    end

    if MailCache then
        MailCache.onMessage(msgId,reader)
    end

    if HistoryCache then
        HistoryCache.onMessage(msgId,reader)
    end
    if ShopCache then
        ShopCache.onMessage(msgId,reader)
    end    

    if ChatCahe then
        ChatCahe.onMessage(msgId,reader)
    end
    if FriendCache then
        FriendCache.onMessage(msgId,reader)
    end

    if HandbookCache then
        HandbookCache.onMessage(msgId,reader)
    end

    if AdventureCache then
        AdventureCache.onMessage(msgId,reader)
    end
    
    if GuildCache then
        GuildCache.onMessage(msgId,reader)
    end

    if RechargeCache then
        RechargeCache.onMessage(msgId,reader)
    end

    if FightCache then
        FightCache.onMessage(msgId,reader)
    end
    
    if ActivityCache then
        ActivityCache.onMessage(msgId,reader)
    end

    if HeadCache then
        HeadCache.onMessage(msgId,reader)
    end
    
    if ArenaCache then
        ArenaCache.onMessage(msgId,reader)
    end

    if ArenaHighCache then
        ArenaHighCache.onMessage(msgId,reader)
    end
    if ZoneCache then
        ZoneCache.onMessage(msgId,reader)
    end
    if TrainingCache then
        TrainingCache.onMessage(msgId,reader)
    end
    if ZoneChampion then
        ZoneChampion.onMessage(msgId,reader)
    end

    if SacristyCache then
        SacristyCache.onMessage(msgId,reader)
    end
    if MissionCache then
        MissionCache.onMessage(msgId,reader)
    end
    if VideoCache then
        VideoCache.onMessage(msgId,reader)
    end
    if HeartenCache then
        HeartenCache.onMessage(msgId,reader)
    end
    if ResonanceCache then
        ResonanceCache.onMessage(msgId,reader)
    end
    if PlanewarCache then
        PlanewarCache.onMessage(msgId,reader)
    end
    if InstanceCache then
        InstanceCache.onMessage(msgId,reader)
    end
    if MazeCache then
        MazeCache.onMessage(msgId,reader)
    end
    if vipCache then
        vipCache.onMessage(msgId,reader)
    end
    if RankCache then
        RankCache.onMessage(msgId,reader)
    end
    if ArtifactCache then
        ArtifactCache.onMessage(msgId,reader)
    end
    if TowerPurgatoryCache then
        TowerPurgatoryCache.onMessage(msgId,reader)
    end
     if SkinCache then
        SkinCache.onMessage(msgId,reader)
    end

    if TeamCache then
        TeamCache.onMessage(msgId,reader)
    end
    if TreasureCache then
        TreasureCache.onMessage(msgId,reader)
    end
    if ExpeditionCache then
        ExpeditionCache.onMessage(msgId,reader)
    end
    if ContestCache then
        ContestCache.onMessage(msgId,reader)
    end
    if CompetitionCache then
        CompetitionCache.onMessage(msgId,reader)
    end
    if TopCompetitionCache then
        TopCompetitionCache.onMessage(msgId,reader)
    end
    if CrosspvpCache then
        CrosspvpCache.onMessage(msgId,reader)
    end
    if CardCache then
        CardCache.onMessage(msgId,reader)
    end
    if DueldiskCache then
        DueldiskCache.onMessage(msgId,reader)
    end

    if DuelkingCache then
        DuelkingCache.onMessage(msgId,reader)
    end
    if ExclusiveCache then
        ExclusiveCache.onMessage(msgId,reader)
    end

    if ChessCache then
        ChessCache.onMessage(msgId,reader)
    end

    if FavorCache then
        FavorCache.onMessage(msgId,reader)
    end
    if supportVehicleCache then
        supportVehicleCache.onMessage(msgId,reader)
    end    
    if RaceTowerCache then
        RaceTowerCache.onMessage(msgId,reader)
    end    
    if ConquerCache then
        ConquerCache.onMessage(msgId,reader)
    end
    if RebirthCache then
        RebirthCache.onMessage(msgId,reader)
    end    
    if ThreeWaysCache then
        ThreeWaysCache.onMessage(msgId,reader)
    end    
    if orbmentCache then
        orbmentCache.onMessage(msgId,reader)
    end
    if AinGrandeCache then
        AinGrandeCache.onMessage(msgId,reader)
    end
    if ForceFightCache then
        ForceFightCache.onMessage(msgId,reader)
    end
    local uiTables = table.clone(DlgManager.uiTables)
    local orders = {100,200,300,400,500,600,700,1000}
    for i,v in ipairs(orders) do
        local children = table.clone(DlgManager[v]:getChildren())
        for k,ui in ipairs(children) do
            if ui and ui.onMessage and not uiTables[ui.__cname] then
                ui:onMessage(msgId,reader)
            end
        end
    end
    for k,v in pairs(uiTables) do
        if v and v.onMessage   then
            v:onMessage(msgId,reader)
        end
    end
    -- print("-----------msgId--",msgId)

   PushManager.push()
end


local _print = print
function print(...)
    if NOT_SHOW_PRINTINFO then
        return
    end
    _print(...)
end

--战斗报错写本地
function writeLuaExceptionToLocal(luaError, traceback)
    if device.platform == "windows" then
        for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
            local uiline = g_manager:findMore("UILine",v.id)
            if uiline then
                t_test_monster_group = nil
                if not uiline.roundIndex or not uiline.fireindex or not uiline.actionindex or not uiline.battleData then
                    
                else
                    local data = {}
                    data.error = tostring(luaError.."\n"..traceback)
                    data.info = 'roundIndex:'..uiline.roundIndex..'fireindex:'..uiline.fireindex..'actionindex:'..uiline.actionindex
                    GameUserDefault.saveLocalData("kasierror",data)
                    GameUserDefault.saveLocalData("zhandoukasi",uiline.battleData)
                end
            end
        end
    end
end

function reportLuaExceptionToHttp()
     print("reportLuaException")
    -- print(":发送错误日志222",luaError,traceback)
    if g_is_ios_check then
        return
    end

    g_luaError_rp = g_luaError_rp or {}
    for k,v in pairs(g_luaError_rp) do
        local str = tostring(k)
         -- 战斗数据上传
        
        -- print(":发送错误日志1")
        local platName = FAXINGNAME..'_'..IOS_CHECK_PACK_VERSION
        platName = tostring(platName)
        -- print(":发送错误日志2")
        local playerId = 0
        if g_player and g_player.id then
            playerId = tostring(g_player.id)
        end
        local deviceplat = device.platform
        if deviceplat == 'ios' and g_device_tol_yp then
            deviceplat = g_device_tol_yp
        end
        -- print(":发送错误日志3")
        local serverTime = g_server_time or os.time()
        serverTime = tostring(serverTime)
        local name = g_player and g_player.name or "none"
        local lv = g_player and g_player.lv or 0
        local serverId = g_player and g_player.serverid or "00000"
        -- luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "reportBugError",{str})
        local url = "http://47.92.71.45/master/GM/api/clienterror?roleid=".. playerId ..  "&rolename="..name .. "&channel=".. platName .. "&time=".. serverTime .. "&errinfo="..str ..  "&serverid="..serverId.."&baoname="..PACKAGE_NAME.."&domain="..CONNECT_IP_ADDRESS.."&platform="..deviceplat.."&version="..g_getVersionId().."&lv="..lv
        -- print("------",url)
        url = string.gsub(url," ","\\t")
        url = string.gsub(url,"\n","\\n")
        url = string.gsub(url,"\r","\\r")
        url = string.gsub(url,"\t","\\t")
        -- local htp = GameHttp:create(url, nil, function(returnType, response)
        -- end )
        g_requestHttpServer(url,function (returnType, response)
        end, false, 'POST')
    end
    
end

function reportLuaException(luaError, traceback)
    -- if device.platform == "windows" then
    --     return 
    -- end
    g_luaError_rp = g_luaError_rp or {}
    if g_luaError_rp[luaError] then
        return
    end

    -- if g_player and g_player.id and g_manager:findMoreAny('UILine') then
    --     for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
    --         local uiline = g_manager:findMore("UILine",v.id)
    --         if uiline then
    --             if not uiline.roundIndex or not uiline.fireindex or not uiline.actionindex or not uiline.roundData then
    --                 luaError = '[BATTLE]'..luaError..'\n'..'-DT-NULL-'
    --             else
    --                 luaError = '[BATTLE]'..luaError..'\n'..' roundIndex:'..uiline.roundIndex..' fireindex:'..uiline.fireindex..' actionindex:'..uiline.actionindex..''..'\n'..tableToStr(uiline.roundData)
    --             end
    --         end
    --     end
    -- end
    
    g_luaError_rp[luaError] = 1
    
    g_last_report_error_time = g_last_report_error_time or 0
    if g_server_time - g_last_report_error_time > 3600 then
        g_last_report_error_time = g_server_time
        reportLuaExceptionToHttp()
    end
end



function g_TableSize(t)
    local len = 0
    if t then
        for _,v in pairs(t) do
            len = len +1
        end
    end
    return len
end

--字符串处理工具
function tableToStr(t)
    local mark={}
    local assign={}
    local function ser_table(tbl,parent)
        mark[tbl]=parent
        local tmp={}
        for k,v in pairs(tbl) do
            local key= type(k)=="number" and "["..k.."]" or "[".. string.format("%q", k) .."]"
            if type(v)=="table" then
                local dotkey= parent.. key
                if mark[v] then
                    table.insert(assign,dotkey.."='"..mark[v] .."'")
                else
                    table.insert(tmp, key.."="..ser_table(v,dotkey))
                end
            elseif type(v) == "string" then
                table.insert(tmp, key.."=".. string.format('%q', v))
            elseif type(v) == "number" or type(v) == "boolean" then
                table.insert(tmp, key.."=".. tostring(v))
            end
        end
        return "{"..table.concat(tmp,",").."}"
    end
    return ser_table(t,"ret")
end 

function strToTable(str)
    if str == nil or type(str) ~= "string" then
        print("not string")
        return
    end
    if not loadstring("return " .. str) then
        return
    end
    
    return loadstring("return " .. str)()
end

function tonumberEx(str)
    if str == nil or str == "" then
        return 0
    end
    return tonumber(str)
end

function table.indexOf(tabs,tb)
    for i,v in pairs(tabs) do
        if tb == v then
            return i
        end
    end
    return nil
end

-- function seekWidgetByName(root,nodeName)
--     if root == nil then
--         print("parent node is nill",nodeName)
--         return nil
--     end

--     if root:getName() == nodeName then
--         return root
--     end

--      for k,v in pairs(root:getChildren()) do
--          local node = seekWidgetByName(v,nodeName)
--          if node ~= nil then
--              return node
--          end
--     end

--     return nil
-- end

function seekWidgetByNameSpe(root, nodeName)
    for k,v in pairs(root:getChildren()) do
         if v:getName() == nodeName then
             return v
         else
             local node = seekWidgetByNameSpe(v,nodeName)
             if node ~= nil then
                 return node
             end
         end
    end
    return nil
end

function seekWidgetByName(root,nodeName)
    if root == nil then
        print("parent node is nill",nodeName)
        return nil
    end
    local name = root:getName()
    if name == "Layer" then
        return seekWidgetByNameSpe(root,nodeName)
    end

    if name == "Node" then
        return seekWidgetByNameSpe(root,nodeName)
    end

    if name == "" then
        return seekWidgetByNameSpe(root,nodeName)
    end

    local node = ccui.Helper:seekWidgetByName(root,nodeName)
    if node then
        return node
    end
    return seekWidgetByNameSpe(root,nodeName)
end

function getChildByName(root,name)
    for k,v in pairs(root:getChildren()) do
        if v:getName() == nodeName then
            return v
        end
    end
    return nil
end

function getChildByTag(root,tag)
    if root == nil then
        print("parent node is nill")
        return nil
    end
    for k,v in pairs(root:getChildren()) do
        if v:getTag() == tag then
            return v
        else
            local node = getChildByTag(v,tag)
            if node ~= nil then
                return node
            end
        end
    end
    return nil
end

--ui处理工具
function g_seekWidgetByName(root,name,func,params,scale)
    local widget = seekWidgetByName(root,name)
    if widget then
        if widget:getDescription() == "Label" then
            if widget:getTag() == 0 then
            else
                local str = g_getStrById(widget:getTag())
                if str ~= "???" then
                    widget:setString(str)
                end
            end
        end

        if widget:getDescription() == "ScrollView" then
            widget:setScrollBarEnabled(false)
        end

        if widget:getDescription()== "ListView" then
            widget:setScrollBarEnabled(false)
        end
            
        if func then
            UIBase:addTouchEventListenerWithType(widget,func,params,scale)
        end
    end
  
    return widget
end

function tabIndexOf(datas,data)
    for k,v in pairs(datas) do
        if v == data then
            return true
        end
    end
    return false
end

--创建输入框
function g_createEditBox(contentSize,bgRes,resType)
    -- local editBoxBg = ccui.Scale9Sprite:create(bgRes)
    resType = resType or 0
    local editBox = ccui.EditBox:create(contentSize, bgRes,resType)
    return editBox
end

local targetPlatform = cc.Application:getInstance():getTargetPlatform()

function g_replaceInputFiled(inputFiled,bgRes,fontColor,fontSize,maxLngth,contentSize,callback,resType,initText)
    assert(inputFiled)
    inputFiled:setTextHorizontalAlignment(1)
    inputFiled:setTextVerticalAlignment(1)
    
    -- if device.platform == "windows" then
    --     return inputFiled
    -- end
    -- if device.platform == "windows" then
        fontColor = fontColor or cc.c3b(255, 255, 255)
        local fontSize = inputFiled:getFontSize()
        local parent = inputFiled:getParent()
        local scaleX = inputFiled:getScaleX()
        local scaleY = inputFiled:getScaleY()
        local size = inputFiled:getBoundingBox()
        contentSize = contentSize or cc.size(size.width, size.height)
        local x,y =  inputFiled:getPosition()
        local anchorPoint = inputFiled:getAnchorPoint()
        local zOrder = inputFiled:getLocalZOrder()

        local maxLen = inputFiled:getMaxLength()
        local text = inputFiled:getPlaceHolder()
        inputFiled:removeFromParent(true)
        -- 新建个editBox 加在inputFiled上

        local editBox = g_createEditBox(contentSize,bgRes)

        -- editBox:setIgnoreAnchorPointForPosition(false)
        editBox:setPosition(cc.p(x,y))
        editBox:setAnchorPoint(anchorPoint)
        if maxLen > 0 then
            editBox:setMaxLength(maxLen)
        else
            editBox:setMaxLength(200)
        end

        if maxLngth then
            editBox:setMaxLength(maxLngth)
        end
        editBox.getString = editBox.getText
        editBox:setPlaceHolder(initText)
        editBox:setPlaceholderFontName(g_getdecode("res/font/fangzheng.ttf"))
        editBox:setFontName("Microsoft Yahei")
        editBox:setPlaceholderFontSize(fontSize)
        editBox:setPlaceholderFontColor(fontColor)
        editBox:setFontColor(fontColor) --cc.c3b(255,0,0)
        editBox:setFontSize(fontSize)
        editBox:setLocalZOrder(zOrder)
        parent:addChild(editBox)

        --cclog("最大长度是%d",editBox:getMaxLength())
        editBox:setInputFlag(cc.EDITBOX_INPUT_FLAG_SENSITIVE)
        editBox:setInputMode(cc.EDITBOX_INPUT_MODE_SINGLELINE)
        editBox:setReturnType(2) -- 返回键
        editBox.setString = editBox.setText
        editBox:registerScriptEditBoxHandler(function (eventName)

            if eventName == "began" then

            elseif eventName == "changed" then
            elseif eventName == "return" then
                
            end
        end)

        return editBox
    -- end
    -- return inputFiled

end


function g_playUIeffect(effectId,eventfunc,endFunc,isRemove,isLoop)
    assert(effectId ~= 0,"特效id错误:"..effectId)
    isLoop = isLoop or -1

    isRemove = isRemove
    if isRemove == nil then
        isRemove = true
    end
    local csbPath = "res/uieffect/uieffect_"..effectId ..".csb"
    local animName = "uieffect_".. effectId
    if not  g_isFileExist(csbPath) then
        assert(false,"动画资源没有"..effectId)
    else
        if g_loadingPngOrPvrCsb(csbPath) then
        elseif g_isFileExist("res/uieffect/uieffect_".. effectId ..".png") then
            g_addArmatureFileInfos("res/uieffect/uieffect_"..effectId..".png","res/uieffect/uieffect_"..effectId..".plist",csbPath)
        elseif g_isFileExist("res/uieffect/uieffect_".. effectId ..".pvr.ccz") then
            g_addArmatureFileInfos("res/uieffect/uieffect_"..effectId..".pvr.ccz","res/uieffect/uieffect_"..effectId..".plist",csbPath)
        else
            assert(false,"动画资源异常，检查 png pvr csb 名字是否对应:uieffect/uieffect_".. effectId ..".csb")
        end
    end
    local eff = ccs.Armature:create("uieffect_"..effectId)
    eff:getAnimation():playWithIndex(0, -1, isLoop)
    eff:setPosition(cc.p(0,0))

    if eventfunc then
        eff:getAnimation():setFrameEventCallFunc(eventfunc)
    end
    eff:getAnimation():setMovementEventCallFunc(function (frame,event)
        if event == 0 then
            -- print("play___start",event)
        elseif event == 1 then
            if isRemove then
                eff:removeFromParent()
                eff = nil
                g_removeArmatureFileInfo("res/uieffect/uieffect_".. effectId ..".csb")
            end
            if endFunc then
                endFunc(frame,event)
            end
        end
    end)
    eff:setAnchorPoint(cc.p(0.5,0.5))
    return eff
end

function g_playBodyAni(effectId,eventfunc,endFunc,isRemove)
    assert(effectId ~= 0,"特效id错误:"..effectId)
    isRemove = isRemove
    if isRemove == nil then
        isRemove = true
    end
    local animName = "body_".. effectId
    local csbPath = "res/body/body_".. effectId ..".csb"
    if not  g_isFileExist(csbPath) then
        assert(false,"动画资源没有"..effectId)
    else
        if g_loadingPngOrPvrCsb(csbPath) then
        elseif g_isFileExist("res/body/body_".. effectId ..".png") then
            g_addArmatureFileInfos("res/body/body_".. effectId ..".png","res/body/body_".. effectId ..".plist",csbPath)
        elseif g_isFileExist("body/body_".. effectId ..".pvr.ccz") then
            g_addArmatureFileInfos("res/body/body_".. effectId ..".pvr.ccz","res/body/body_".. effectId ..".plist",csbPath)
        else
            assert(false,"动画资源异常，检查 png pvr csb 名字是否对应:body/body_".. effectId ..".csb")
        end

    end
    local eff = ccs.Armature:create("body_"..effectId)
    eff:getAnimation():playWithIndex(0, -1, 1)
    eff:setPosition(cc.p(0,0))
    if effectId > 1000 then
        eff:setScale(1/0.7)
    end
    if eventfunc then
        eff:getAnimation():setFrameEventCallFunc(eventfunc)
    end
    eff:getAnimation():setMovementEventCallFunc(function (frame,event)
        if event == 0 then
            -- print("play___start",event)
        elseif event == 1 then
            if isRemove then
                eff:removeFromParent()
                eff = nil
                g_removeArmatureFileInfo("res/body/body_".. effectId ..".csb")
            end
            if endFunc then
                endFunc(frame,event)
            end
        end
    end)
    eff:setAnchorPoint(cc.p(0.5,0.5))
    return eff
end

function g_playeffect(effectId,eventfunc,endFunc,isRemove,isLoop)
    assert(effectId ~= 0,"特效id错误:"..effectId)
    return GameEffect.createEffect(nil,1,effectId,eventfunc,endFunc,isRemove,isLoop)
end

function g_playbuffeffect(effectId,eventfunc,endFunc,isRemove,isLoop)
    assert(effectId ~= 0,"特效id错误:".. effectId )
    return GameEffect.createEffect(nil,2,effectId,eventfunc,endFunc,isRemove,isLoop)
end

function g_createPlayerAnimation(aniId,eventfunc,endFunc,isLoop,playName)
    if isLoop then
        isLoop = 1
    else
        isLoop = -1
    end
    local csbPath = "res/anim/anim_".. aniId ..".csb"
    if not  g_isFileExist(csbPath) then
        assert(false,"动画资源没有"..aniId)
    else
        if g_loadingPngOrPvrCsb(csbPath) then
        elseif g_isFileExist("res/anim/anim_".. aniId ..".png") then
            g_addArmatureFileInfos("res/anim/anim_"..aniId..".png","res/anim/anim_"..aniId..".plist",csbPath)
        elseif g_isFileExist("anim/anim_".. aniId ..".pvr.ccz") then
            g_addArmatureFileInfos("res/anim/anim_"..aniId..".pvr.ccz","res/anim/anim_"..aniId..".plist",csbPath)
        else
            assert(false,"动画资源异常，检查 png pvr csb 名字是否对应:anim/anim_".. aniId ..".csb")
        end

    end

    playName = playName or "holdon"
    print("-------aniId----",aniId)
    local ani = ccs.Armature:create("anim_"..aniId)
    ani.animation = ani:getAnimation()
    -- ani.animation:play(playName, -1, isLoop)
    ani.animation:playWithIndex(0, -1, isLoop)
    ani:setPosition(cc.p(0,0))
    if eventfunc then
        ani.animation:setFrameEventCallFunc(eventfunc)
    end

    ani.animation:setMovementEventCallFunc(function (frame,event)
        if event == 0 then
            -- print("play___start",event)
        elseif event == 1 then
            if endFunc then
                endFunc(frame,event)
            end
        end
    end)
    ani:setAnchorPoint(cc.p(0.5,0.5))
    return ani
end

function g_loadingPngOrPvrCsb(path)
    local manager = ccs.ArmatureDataManager:getInstance()
    local data = g_tab("TAB_RoleCsbPath")
    if not data then
        return
    end
    for i,v in ipairs(g_tabSrc("TAB_RoleCsbPath")) do
        if v.s_csb == path then
            if g_isFileExist(v.s_pvr) then
                g_addArmatureFileInfos(v.s_pvr,v.s_plist,v.s_csb)
                return true
            elseif g_isFileExist(v.s_png) then
                g_addArmatureFileInfos(v.s_png,v.s_plist,v.s_csb)
                return true
            end
        end
    end
    
end

function g_createHookAnimation(aniId,eventfunc,endFunc,isLoop,playName)
-- print("aniId:::::::::::::",aniId)
    if isLoop then
        isLoop = 1
    else
        isLoop = -1
    end
    local manager = ccs.ArmatureDataManager:getInstance()
    local path = "res/hook/hook_" .. aniId .. ".csb"

    local animName = "hook_".. aniId
    if not  g_isFileExist(path) then
        -- print("挂机资源没有！--自动换成皮卡丘")
        if g_is_ios_check then
            aniId = 101
        else
            aniId = 22011
        end
    end
    path = "res/hook/hook_" .. aniId .. ".csb"
    g_removeArmatureFileInfo(path)
    if g_loadingPngOrPvrCsb(path) then

    elseif g_isFileExist("res/hook/hook_".. aniId ..".png") then
        g_addArmatureFileInfos("res/hook/hook_"..aniId..".png","res/hook/hook_"..aniId..".plist",path)
    elseif g_isFileExist("hook/hook_".. aniId ..".pvr.ccz") then
        g_addArmatureFileInfos("res/hook/hook_"..aniId..".pvr.ccz","res/hook/hook_"..aniId..".plist",path)
    else
        assert(false,"动画资源异常，检查 png pvr csb 名字是否对应:hook/hook_".. aniId ..".png")
    end



    playName = playName or "holdon_right"
    local ani = ccs.Armature:create("hook_"..aniId)
    ani.animation = ani:getAnimation()
    -- ani.animation:play(playName, -1, isLoop)
    ani.animation:playWithIndex(0, -1, isLoop)
    ani:setPosition(cc.p(0,0))
    if eventfunc then
        ani.animation:setFrameEventCallFunc(eventfunc)
    end

    ani.animation:setMovementEventCallFunc(function (frame,event)
        if event == 0 then
            -- print("play___start",event)
        elseif event == 1 then
            if endFunc then
                endFunc()
            end
        end
    end)
    ani:setAnchorPoint(cc.p(0.5,0.5))
    return ani
end

function getAngleByPos(p1,p2)
    local p = {}
    p.x = p2.x - p1.x
    p.y = p2.y - p1.y
           
    local r = math.atan2(p.y,p.x)*180/math.pi
    return r
end

function g_getStrById(id)
    return g_tab("TAB_Describe",id,"s_Describe_cn") or "???"
end

function g_getRewardByDropId(id)
    local datas = {}
    for i,v in pairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == id then
            local data = {
                itemId = v.DropItemID,
                itemNum = v.MaxDropNum,
                count = v.MaxDropNum,
                configid = v.DropItemID,
                netData = {count = v.MaxDropNum}
            }
            table.insert(datas,data)
        end
    end
    return datas
end

function g_creatItem(haveTouch,item,_data,netData)
    local data = _data
    dump(data)
    local id = 0
    local _type = 1
    if haveTouch == nil then
        haveTouch = true
    end
    if item.piece then
        item.piece:removeFromParent()
        item.piece = nil
    end

    if item.shineEffect then
        item.shineEffect:removeFromParent()
        item.shineEffect = nil
    end
    if type(_data) == "number" then
        id = _data
        data = g_tab("TAB_Item",id)
        if not data then
            data = g_tab("TAB_Monster",id)
            _type = 2
        end
        if data.ItemType == GameConst.IT_HERO_ITEM then
            _type = 2
            data = g_tab("TAB_Hero",id)
        end
    else
        dump(data)
        id = data.configid
        local ItemType = g_tab("TAB_Item",data.configid,"ItemType")
        if ItemType == GameConst.IT_HERO_ITEM then
            _type = 2
        end
    end

    if not data then
        print("找不到数据,请确认是传值错误还是数据表错误",id)
    end

    local Image_special_lv = g_seekWidgetByName(item,"Image_special_lv")
    local Image_quality = g_seekWidgetByName(item,"Image_quality")
    local icon = g_seekWidgetByName(item,"Image_icon")
    local Image_bg = g_seekWidgetByName(item,"Image_bg")
    local Panel_Effect_Quality = g_seekWidgetByName(item, "Panel_Effect_Quality")

    local Image_icon_type = g_seekWidgetByName(item,"Image_icon_type")
    if Image_icon_type then
        if data.Category == 0 then
            Image_icon_type:hide()
        else
            Image_icon_type:show()
            Image_icon_type:loadTexture("common_".. data.Category..".png",1)
        end
    end

    local Quality = data.Quality
    local Icon = data.Icon
    if not Icon then
        Icon = g_tab("TAB_Item",id,"Icon")
    end
    if not Quality then
        Quality = g_tab("TAB_Item",id,"Quality")
    end

    local QualityAdd = data.QualityAdd
    if not data.QualityAdd  or data.QualityAdd == 0 then
        QualityAdd =  g_tab("TAB_Hero",id,"QualityAdd")
    end
    if Image_quality then
        Image_quality:loadTexture("quality_" .. Quality .. ".png",1)
    end
    
    -- data.FlashMark = data.FlashMark or g_tab("TAB_Hero",id,"FlashMark")
    
    -- if data.FlashMark == 1 then
    --     item.shineEffect = g_playUIeffect(1147)
    --     item.shineEffect:setPosition(item:getContentSize().width/2,item:getContentSize().height/2-1)
    --     icon:addChild(item.shineEffect)
    -- end

    local Panel_star = g_seekWidgetByName(item,"Panel_star")
    if _type == 2 then
        if Image_special_lv then
            g_setHeroSpecailLv(Image_special_lv,{SpeciesLv = data.SpeciesLv,QualityAdd =  QualityAdd})
            Image_special_lv:show()
        end
        icon:loadTexture("hero_icon_"..Icon..".png",1)
        local star = data.star or data.InitialStar
        local advancelv = data.advancelv or 0
        g_setStar(Panel_star,star,false,advancelv)
    else
        if Panel_star then
            Panel_star:hide()
        end
        if Image_special_lv then
            Image_special_lv:hide()
        end
        if Icon ~= 0 then
            icon:loadTexture(g_getdecode("res/icon/item/item_"..Icon..".png"))
        end
        if data.ItemType then
            if math.floor(data.ItemType / 1000) == 7 then
                local InitialStar = g_tab("TAB_Rune",id,"InitialStar")
                if netData then
                    local runeinfo = ItemCache.getItemInfo(netData.id)
                    g_setStar(Panel_star,runeinfo.star or InitialStar)
                else
                    g_setStar(Panel_star,data.star or InitialStar)
                end
            elseif math.floor(data.ItemType/1000) == 6 then
                local piece = ccui.ImageView:create("common (165).png",1)
                if icon:getContentSize().width >= 94 then
                    piece:setScale(1)
                elseif icon:getContentSize().width <= 80 then
                    piece:setScale(0.7)
                end
                piece:setAnchorPoint(0.5,0.5)
                if Image_quality then
                    piece:setPosition(Image_quality:getContentSize().width/2,Image_quality:getContentSize().height/2)
                    item.piece = piece
                    Image_quality:addChild(piece)
                end
                if data.ItemType == 6001 then
                    local composeId = data.u_ComposeID[1]
                    local newIcon = g_tab("TAB_Hero",composeId,"Icon")
                    if newIcon then
                        icon:loadTexture("hero_icon_"..newIcon..".png",1)
                    else
                         print("-----composeId------no",composeId)
                    end
                else
                    local composeId = data.u_ComposeID[1]
                    local newIcon = g_tab("TAB_Item",composeId,"Icon")
                    icon:loadTexture("item_"..newIcon..".png",1)
                end
            end
        end
    end
    
    if Image_bg then
        Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)

        if Panel_Effect_Quality and data and data.ItemType and data.ItemType ~= 5001 then
            local effect = {"org", "red", "glod"}
            if Quality >= 4 then
                local lightEffect = g_playUIeffect(1190, nil, nil, true, 1)
                lightEffect:getAnimation():play(effect[Quality-3], -1, 1)
                lightEffect:setPosition(Panel_Effect_Quality:getContentSize().width/2, Panel_Effect_Quality:getContentSize().height/2)
                lightEffect:setScale(Panel_Effect_Quality:getScale())
                lightEffect:addTo(Panel_Effect_Quality)
                lightEffect:setScale(Panel_Effect_Quality:getScale())
                
            end
        end
        

    end
    

    if haveTouch then
        -- icon:setTouchEnabled(true)
        -- icon:setSwallowTouches(false)
        g_setTipsFunc(item, id,netData)
    else
        -- icon:setTouchEnabled(false)
    end
end

--收集的
function g_setCollectStar(Panel_star,starNum,notNeedSetPos,advancelv)
     if Panel_star then
        Panel_star:show()
        local sizeW = Panel_star:getContentSize().width
        if starNum then
            local star = starNum %6
            local starColorIndex = 1
            if star == 0 and starNum ~= 0 then
                star = 6
                starColorIndex = starNum/6
            else
                starColorIndex = math.floor(starNum/6) + 1
            end
            local stars = {}
            for i=1,6 do
                local Image_star = g_seekWidgetByName(Panel_star,"Image_star_"..i)
                if i > star then
                    Image_star:hide()
                else
                    Image_star:loadTexture("star_"..( starColorIndex +1 )..".png",1)
                    Image_star:show()
                    table.insert(stars,Image_star)
                end
                
            end

            advancelv = advancelv or 0

            if starNum <= 6 then
                for i=1,6 do
                    local Image_star = g_seekWidgetByName(Panel_star,"Image_star_"..i)
                    Image_star:loadTexture("star_".. advancelv + 2 ..".png",1)
                end
            end

            if notNeedSetPos then
                return
            end
            
            for i,Image_star in ipairs(stars) do
                local index = i + (6 - star) /2 
                Image_star:setPositionX((index- 1) / 6 * sizeW + 8 )
            end
        end
    end
end

function g_3bTo4f(color)
    if not color then
        return cc.c4f(1, 1, 1, 1)
    end

    local r = color.r/255
    local g = color.g/255
    local b = color.b/255

    return cc.c4f(r, g, b, 1)
end

function g_convertColor(xStr)
-- print("-=-=-=-----------------------",xStr)
    local function toTen(v)
        return tonumber("0x" .. v)
    end
    local b = string.sub(xStr, -2, -1) 
    local g = string.sub(xStr, -4, -3) 
    local r = string.sub(xStr, -6, -5)
    local red = toTen(r) or 255
    local green = toTen(g) or 255
    local blue = toTen(b) or 255
    return cc.c3b(red, green, blue)
end

function g_getColor(colorid)
    local color = g_tab("TAB_Color",colorid,"s_Color")
    if color and color ~= "" then
        return g_convertColor(color)
    end
    return cc.c3b(255, 255, 255)
end

function g_createRichLabelByCopy(label,str,_flag,_outlineColor,lineHeight,lineSpace)
    lineHeight = lineHeight or label:getFontSize()
    lineSpace = lineSpace or 0
    local ap = label:getAnchorPoint()
    local pos = cc.p(label:getPosition())
    local fontName = label:getFontName()
    local fSize = label:getFontSize()
    local flag = _flag
    local size = label:getContentSize()
    local outlineColor = _outlineColor or cc.BLACK
    local params = {
        fontName = fontName,
        fontSize = fSize,
        str = str ,
        flag = flag,
        _outlineColor = outlineColor,
        lineHeight = lineHeight,
        lineSpace = lineSpace,
    }
    -- print("fontName",fontName)
    local newlabel = RichText:create(params)
    newlabel:setPosition(pos)
    newlabel:setAnchorPoint(ap)
    newlabel:setSize(size)
    newlabel:ignoreContentAdaptWithSize(true)
    newlabel:formatText()

    if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
        local isneed = false
        local num = nil
        if str then
            local num = string.gmatch(str, "%d+")
        end
        if num then
            for v in num do
                if #v > 12 then
                    isneed = true
                end
            end
        end
        if isneed then
            newlabel:setWrapMode(1)
        else
            newlabel:setWrapMode(0)
        end
    else
        newlabel:setWrapMode(1)
    end

    if label:getParent() then
        newlabel:addTo(label:getParent())
    end
    label:hide()
    return newlabel,newlabel:getContentSize().width
end


function g_replaceRichText(text,str)
    local label = g_createRichLabel({
        fSize = text:getFontSize(),
        str = str or "",
        fontName = text:getFontName()
    })
    label:setPosition(cc.p(text:getPosition()))
    label:setAnchorPoint(text:getAnchorPoint())
    text:getParent():addChild(label)
    text:hide()
    return label
end

function g_createRichLabel(args)
    local pos = args.pos or cc.p(0,1)
    local func = args.func
    local fSize = args.fSize
    local flag = args.flag
    local size = args.size 
    local str = args.str or ""

    local params = {
        fontName = args.fontName or "font/fangzheng.ttf",
        fontSize = fSize,
        str = str ,
        flag = flag,
        lineHeight = fSize,
        lineSpace = 0,
    }

    local label = RichText:create(params)
    label:setPosition(pos)
    label:openUrlHandler(func)
    label:setSize(size)
    return label
end

function g_checkFuncOpen(id,needTips)
    if NO_OPEN_LEVEL then
        return true
    end

    if not g_player.lv then
        return
    end
    if needTips == nil then
        needTips = true
    end
    local openData = g_tab("TAB_OpenFunction", id)
    if not openData then
        return false
    end
    local isOpen = true
    local insetStr = {}
    if openData.GradeNum > 0 then
        if g_player.lv < openData.GradeNum then
            isOpen =  false
            -- table.insert(insetStr,"#C(#FF0000)" .. openData.GradeNum .. "#C(#FEFFD0)")
            table.insert(insetStr,openData.GradeNum)
        end
    end
    if openData.ChapterNum > 0 then
        if ChapterCache.getChapterStatus(openData.ChapterNum) <= 0 then
            isOpen =  false
            -- table.insert(insetStr,"#C(#FF0000)" .. openData.ChapterNum .. "#C(#FEFFD0)")
            table.insert(insetStr,openData.ChapterNum)
        end
    end
    if openData.LevelNum > 0 then
        if not ChapterCache.getLevelState(openData.LevelNum) then
            isOpen =  false
            -- table.insert(insetStr,"#C(#FF0000)" .. openData.LevelNum .. "#C(#FEFFD0)")
            table.insert(insetStr,openData.LevelNum)
        end
    end
    if needTips and not isOpen then
        local datas = string.split(openData.s_Tips,"%s")
        if #datas > 1 then
            if openData.GradeNum == 999 then
                g_showTipsById(941)
            else
                -- dump(openData.s_Tips)
                -- dump(insetStr)
                g_openTips(openData.s_Tips,insetStr)
            end
        else
            if openData.GradeNum == 999 then
                g_showTipsById(941)
            else
                g_openTips(openData.s_Tips)
            end
        end
    end

    return isOpen
end

function g_showTipsById(id,...)
    local data = ...
    local str = g_getStrById(id)
    local datas = string.split(str,"%s")
    if #datas > 1 then
        g_openTips(str,data)
    else
        g_openTips(str)
    end
end

function g_openTips(...)
    -- g_closeDlgWithName("UITips")
    -- g_openDlgWithName("UITips",DlgManager._tips):playAction(...)
    local args = {...}
    local str = args[1]
    local strs = string.split(str,"%s")
    local endStr = {}

    if type(args[2]) == "table" then
        for i,v in ipairs(strs) do
            table.insert(endStr,v)
            if args[2][i] then
                table.insert(endStr,args[2][i])
            end
        end
    elseif #args > 1 then
        for i,v in ipairs(strs) do
            table.insert(endStr,v)
            if args[i+1] then
                table.insert(endStr,args[i+1])
            end
        end
    else
        table.insert(endStr,str)
    end

    str = table.concat(endStr)
    g_showListTips(str)
end


--创建圆形进度条
function g_createCircleLoadingBar(parent,imgName,imgBgName)
    --创建一个图片精灵作为背景 需要一个空心圆形的图片

    imgBgName = g_getdecode(imgBgName..".png")
    imgName = g_getdecode(imgName..".png")

    local spriteBg = cc.Sprite:create(imgBgName)
    --创建一个进度条图片精灵 需要一个空心圆形的图片
    local sprite = cc.Sprite:create(imgName)
    --创建进度条
    local circleProgressBar = cc.ProgressTimer:create(sprite)
    --设置类型
    circleProgressBar:setType(cc.PROGRESS_TIMER_TYPE_RADIAL)
    --指定父节点
    parent:addChild(spriteBg)
    parent:addChild(circleProgressBar)
    --指定位置
    spriteBg:setPosition(parent:getContentSize().width/2,parent:getContentSize().height/2)
    circleProgressBar:setPosition(parent:getContentSize().width/2,parent:getContentSize().height/2)
    --还可以指定层级 名字
    circleProgressBar:setLocalZOrder(0)
    --设置进度
    circleProgressBar:setPercentage(0)

    return circleProgressBar,spriteBg
end

function g_showItemNotEnough(itemId,maxNeed,need)
    if g_is_ios_check then
        if type(itemId) == "table" then
            g_openTips(string.format( g_getStrById(312),g_tab("TAB_Item",itemId[1][1],"s_Name") ))
        else
            g_openTips(string.format( g_getStrById(312),g_tab("TAB_Item",itemId,"s_Name") ))
        end
        return
    end
    if type(itemId) == "table" then
        for i,v in ipairs(itemId) do
            dump(v)
            if ItemCache.getItemCount(v[1]) < v[2] then
                local SourceID = g_tab("TAB_Item",v[1],"u_SourceID")
                if SourceID and SourceID[1] then
                    g_openDlgWithName("UIGetAway",DlgManager._border,{v[1]})
                else
                    local name = g_tab("TAB_Item",v[1],"s_Name")
                    print('itemId = ', v[1])
                    g_openTips(string.format(g_getStrById(312),name))
                end
            end
        end
    else
        local SourceID = g_tab("TAB_Item",itemId,"u_SourceID")
        if SourceID and SourceID[1] then
            g_openDlgWithName("UIGetAway",DlgManager._border,{itemId})
        else
            local name = g_tab("TAB_Item",itemId,"s_Name")
            print('itemId = ', itemId)
            g_openTips(string.format(g_getStrById(312),name))
        end    
    end
    

end

function g_showError(returnCode,reader)
    if returnCode == 1019 or returnCode == 1248 then
        print("收到无效响应")
        return
    end
    if string.find(FAXINGNAME,'moya') and returnCode == 1000 then
        return
    end
    if returnCode == 1081 then
        -- g_showTipsById(895)
        if g_manager:find("UITipsCompose") then
            g_closeDlgWithName("UITipsCompose")
        end
        if g_manager:find("UITipsSelect") then
            g_closeDlgWithName("UITipsSelect")
        end
        g_openDlgWithName("UISureAgain"):setData( g_getStrById(3332) , function( ... )
               g_openUIBySouceType(185)
        end,nil,2)
        return 
    end
    if g_manager:find("UILoading") then
        
        return
    end
    dump(returnCode)
    local data = g_tab("TAB_Error",returnCode)
    if data then
        dump(data.s_ErrorInformation)
    end
    if not data then
        print("错误码描述无配置",returnCode)
        return
    end
    if data.WhetherShow == 0 then
        return
    end
    if returnCode == 1326 or returnCode == 1341 or returnCode == 1236 or returnCode == 1340 then
        -- if tonumber(os.date("%w",g_server_time)) == 0 then
        --     return
        -- end
        -- if not g_manager:find("UISupremacy") then
        --     return
        -- end
        return
    end
    if returnCode == 1325 then
        return
    end
    if returnCode == 1200 then
        g_init_time_go = 0
        g_zone_subtime = reader.subTime
        g_init_servertime = reader.servertime
        g_init_zone_time = (g_zone_subtime - os.difftime(g_init_servertime, os.time(os.date("!*t", g_init_servertime)))/3600) * 3600 + (os.date("*t", g_init_servertime).isdst and -1 or 0) * 3600
        g_server_time = g_init_servertime + g_init_zone_time + g_init_time_go
        local opentime = reader.opentime + g_init_zone_time
        local strTime = os.date("%Y/%m/%d %H:%M",opentime)
        if string.find(FAXINGNAME,"obt") or  FAXINGNAME == "obt2" then
            strTime = os.date("%d/%m/%Y",opentime)
            local time = os.date("%Hh%M",opentime)
            local month = os.date("%d/%m",opentime)
            g_openTips(string.format(data.s_ErrorInformation,time,strTime))
        else
        g_openTips(string.format(data.s_ErrorInformation,strTime))
        end
        return
    end
    if returnCode == 1002 then
        g_init_time_go = 0
        g_zone_subtime = reader.subTime
        g_init_servertime = reader.servertime
        g_init_zone_time = (g_zone_subtime - os.difftime(g_init_servertime, os.time(os.date("!*t", g_init_servertime)))/3600) * 3600 + (os.date("*t", g_init_servertime).isdst and -1 or 0) * 3600
        g_server_time = g_init_servertime + g_init_zone_time + g_init_time_go
        g_sub_time = g_server_time - os.time()
        g_repairendtime = reader.repairendtime + g_init_zone_time
        g_openTips(string.format(data.s_ErrorInformation,g_getTimeLoadString(g_repairendtime, 1, true)))
        return
    end
    if returnCode == 1003 then
        g_init_time_go = 0
        g_zone_subtime = reader.subTime
        g_init_servertime = reader.servertime
        g_init_zone_time = (g_zone_subtime - os.difftime(g_init_servertime, os.time(os.date("!*t", g_init_servertime)))/3600) * 3600 + (os.date("*t", g_init_servertime).isdst and -1 or 0) * 3600
        g_server_time = g_init_servertime + g_init_zone_time + g_init_time_go
        g_openTips(string.format(data.s_ErrorInformation,g_getTimeLoadString(g_server_time, 1, true)))
        return
    end
    g_openTips(data.s_ErrorInformation)
end

function g_setString(label,num)
    if num == "" then
        label:setString("")
        return 
    end
    num = g_getBigNumString(num)
    label:setString(num)
end

function g_getBigNumString(num, f)
    if FAXINGNAME == "shandian" then
        num = num or 0
        if num < 100000 then
            num = num
        elseif num >= 100000 and num < 999999 then
            num = math.floor(num/1000)
            local t1 = math.floor(num/10)
            local t2 = math.floor(num%10)

            if t2 == 0 then
                t2 = ""
            else
                t2 = "."..t2
            end
            num = t1..t2 .."만"
        elseif num >= 1000000 then
            num = math.floor(num/10000) .."만"
        end
        return num
    end
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  then
        num = num or 0
        if num >= 10000000000 then
            return string.format("%.1f", num/1000000000)..'B'
        elseif num >= 10000000 then
            return string.format("%.1f", num/1000000)..'M'
        elseif num >= 10000 then
            return string.format("%.1f", num/1000)..'K'
        end
        return num
    end
    num = num or 0

    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        if num < 10000 then
            num = num
        elseif num >=10000 and num < 100000000 then
            -- if  num < 100000 then
                num = math.floor(num/100)
                local t1 = math.floor(num/10)
                local t2 = math.floor(num%10)
                if t2 == 0 then
                    t2 = ""
                else
                    t2 = "."..t2
                end
                num = t1..t2.. g_getStrById(1577)
                -- num = string.format("%.1f", num/10000) .. g_getStrById(1577)
            -- else
            --     num = string.format("%.1f", num/10000)..g_getStrById(1577)
            -- end  
        elseif num >= 100000000 and num < 1000000000 then
            num = math.floor(num/100000)
            local t1 = math.floor(num/10)
            local t2 = math.floor(num%10)
            if t2 == 0 then
                t2 = ""
            else
                t2 = "."..t2
            end
            num = t1..t2.. g_getStrById(1578)
        elseif num >= 1000000000 then   
            num = string.format("%.1f", num/1000000)..g_getStrById(1578)
        end
        return num
    end
    if f then
        num = num or 0
        if num >= 100000000 then
            return string.format("%.1f", num/100000000)..g_getStrById(1578)
        elseif num >= 10000 then
            return string.format("%.1f", num/10000)..g_getStrById(1577)
        end
        return num
    end
    num = num or 0
    if num < 10000 then
        num = num
    elseif num >=10000 and num < 100000000 then
        -- if  num < 100000 then
            num = math.floor(num/1000)
            local t1 = math.floor(num/10)
            local t2 = math.floor(num%10)
            if t2 == 0 then
                t2 = ""
            else
                t2 = "."..t2
            end
            num = t1..t2.. g_getStrById(1577)
            -- num = string.format("%.1f", num/10000) .. g_getStrById(1577)
        -- else
        --     num = string.format("%.1f", num/10000)..g_getStrById(1577)
        -- end  
    elseif num >= 100000000 and num < 1000000000 then
        num = math.floor(num/10000000)
        local t1 = math.floor(num/10)
        local t2 = math.floor(num%10)
        if t2 == 0 then
            t2 = ""
        else
            t2 = "."..t2
        end
        num = t1..t2.. g_getStrById(1578)
    elseif num >= 1000000000 then   
        num = string.format("%.1f", num/100000000)..g_getStrById(1578)
    end
    -- if num < 10000 then
    --     num = num
    -- elseif num >= 10000 and num < 999999 then
    --     num = math.floor(num/1000)
    --     local t1 = math.floor(num/10)
    --     local t2 = math.floor(num%10)
    --     t2 = ""
    --     if t2 == 0 then
    --         t2 = ""
    --     else
    --         t2 = ""
    --     end
    --     num = t1..t2 .."K"
    -- elseif num < 100000000 and  num >= 1000000 then
    --     num = math.floor(num/10000) .."K"
    -- elseif num >= 100000000 and num < 1000000000 then
    --     num = math.floor(num/100000)
    --     local t1 = math.floor(num/10)
    --     local t2 = math.floor(num%10)
    --     t2 = ""
    --     if t2 == 0 then
    --         t2 = ""
    --     else
    --         t2 = ""
    --     end
    --     num = t1..t2 .."M"
    -- elseif num >= 1000000000 then
    --     num = math.floor(num/100000000) .."M"
    -- end
    return num
end

function g_createCircleImg()
    local rot = cc.RotateBy:create(0.3, -70)
    local action_ = cc.RepeatForever:create(rot)
    g_circleImg = g_createImage(g_getdecode("res/icon/UIMain/loading.png")) --小菊花
    DlgManager[DlgManager._tips]:addChild(g_circleImg)
    g_circleImg:setPosition(display.width/2,display.height/2)
    g_circleImg:runAction(action_)
end

function g_creatloadDataCircle()
    local rot = cc.RotateBy:create(0.3, -70)
    local action_ = cc.RepeatForever:create(rot)
    g_loadingDataImg = g_createImage(g_getdecode("res/icon/UIMain/loading_1.png")) --小菊花
    DlgManager[DlgManager._tips]:addChild(g_loadingDataImg)
    g_loadingDataImg:setPosition(display.width/2,display.height/2)
    g_loadingDataImg:runAction(action_)
end

function g_removeLoadDataCircle()
     if g_loadingDataImg and g_loadingDataImg:getParent() then
        g_loadingDataImg:stopAllActions()
        g_loadingDataImg:removeFromParent()
        g_loadingDataImg = nil
    else
        g_loadingDataImg = nil
    end
end

function g_removeCircleImg()
    if g_circleImg and g_circleImg:getParent() then
        g_circleImg:stopAllActions()
        g_circleImg:removeFromParent()
        g_circleImg = nil
    else
        g_circleImg = nil
    end
end

function g_createLoadingImg()
    print('')
    print('---------')
    print('g_createLoadingImg')
    print('g_createLoadingImg')
    print('g_createLoadingImg')
    print('---------')
    print('')
    if g_loadingImg then
        return
    end
    g_offline = ccui.Layout:create()
    g_offline:setTouchEnabled(true)
    g_offline:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
    g_offline:setBackGroundColor(cc.c3b(0,0,0))
    g_offline:setOpacity(80)
    g_offline:setAnchorPoint(0.5, 0.5)
    DlgManager[DlgManager._tips]:addChild(g_offline)
    g_offline:setContentSize(display.width,display.height)
    g_offline:setPosition(display.width/2,display.height/2)
    
    local rot = cc.RotateBy:create(0.3, -70)
    local delay = 10
    local action_ = cc.RepeatForever:create(rot)
    g_loadingImg = g_createImage(g_getdecode("res/icon/UIMain/loading.png")) --小菊花
    DlgManager[DlgManager._tips]:addChild(g_loadingImg)
    g_loadingImg:setPosition(display.width/2,display.height/2)
    g_loadingImg:runAction(action_)
                                    -- g_network_reconnet = false
                                    -- NetWorkManager.socket:disconnect()
                                    -- NetWorkManager.socket = nil
                                    -- g_manager:cleanAll()
                                    -- g_loadingImg = nil
                                    -- g_offline = nil
                                    -- g_openDlgWithName("Logo")
    local times_ = 10
    if g_manager then
        if g_manager:find("UILogin") or g_manager:find("UIUpdate") or g_manager:find("UILoadResouse") then
            g_scheduleNodeAction(g_manager,
                function ( ... )
                    -- funcDes,callBack,needExit,_type,time, cacelCall,moreUIType
                    local ui = g_openDlgWithNameMore("UISureAgain",DlgManager._tips):setData(
                                g_getStrById(2132),
                                function ( ... )
                                    g_is_need_re_connect = true
                                    g_restart()
                                end,
                                false,nil,nil,
                                function()
                                    g_removeLoadingImg()
                                    g_createLoadingImg()
                                end,
                                10086
                            )
                end,20,false,10086)
        else
            g_scheduleNodeAction(g_manager,
                function ( ... )
                    -- funcDes,callBack,needExit,_type,time, cacelCall,moreUIType
                    local ui = g_openDlgWithNameMore("UISureAgain",DlgManager._tips):setData(
                                g_getStrById(2132),
                                function ( ... )
                                    g_is_need_re_connect = true
                                    g_restart()
                                end,
                                false,nil,nil,
                                function()
                                    g_removeLoadingImg()
                                    g_createLoadingImg()
                                end,
                                10086
                            )
                end,10,false,10086)
        end
        if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  then
            times_ = 7
    end
        g_scheduleNodeAction(g_manager,
            function ( ... )
                -- funcDes,callBack,needExit,_type,time, cacelCall,moreUIType
                local ui = g_openDlgWithNameMore("UISureAgain",DlgManager._tips):setData(
                            g_getStrById(2132),
                            function ( ... )
                                g_is_need_re_connect = true
                                g_restart()
                            end,
                            false,nil,nil,
                            function()
                                g_removeLoadingImg()
                                g_createLoadingImg()
                            end,
                            10086
                        )
            end,times_,false,10086)
end
end

function g_removeLoadingImg()
    if g_manager then
        g_manager:stopActionByTag(10086)
    end
    if g_loadingImg and g_loadingImg:getParent() then
        g_loadingImg:removeFromParent()
        g_offline:removeFromParent()
        g_loadingImg = nil
        g_offline = nil
    else
        g_loadingImg = nil
        g_offline = nil
    end
end

function g_changeTesterChannel()
    CONNECT_IP_ADDRESS = "http://gm.198274.com"
    CONNECT_IP_ADDRESS_D = "http://gm.198274.com"
    CONNECT_PPORTR_ADDRESS_D = "10003"
    sdk_ip_address = "http://gm.198274.com"
    console_ip_address = "http://gm.198274.com"
    console_ip_notice_address = "http://gm.198274.com"
    CONNECT_HTTP_IP_ADDRESS = "http://gm.198274.com"

    g_can_not_to_re_connect = true
    g_network_reconnet = nil
    if NetWorkManager.socket then
        NetWorkManager.socket:disconnect()
        NetWorkManager.socket = nil
    end
    -- if sdk_UserLoginOut then
    --     sdk_UserLoginOut()
    -- end
    g_removeLoadingImg()
    g_manager:cleanAll()
    g_loadingImg = nil
    g_offline = nil
    device.platform = "windows"
    g_openDlgWithName("Logo"):playAcitonHealthyEnd()
end

function g_restart(release)
    g_can_not_to_re_connect = true
    g_network_reconnet = nil
    if NetWorkManager.socket then
        NetWorkManager.socket:disconnect()
        NetWorkManager.socket = nil
    end
    -- if sdk_UserLoginOut then
    --     sdk_UserLoginOut()
    -- end
    g_removeLoadingImg()
    g_manager:cleanAll()
    if release then
        display.removeSpriteFrames(g_getdecode("res/plist/common.plist"), g_getdecode("res/plist/common.png"))
    end
    g_loadingImg = nil
    g_offline = nil
    g_openDlgWithName("Logo"):playAcitonHealthyEnd()
end

function g_reLanguageStart(language, release, relogo)
    g_reloadLanguage()
    g_manager:cleanAll()
    if release then
        display.removeSpriteFrames(g_getdecode("res/plist/common.plist"), g_getdecode("res/plist/common.png"))
    end
    cc.Director:getInstance():getTextureCache():removeUnusedTextures()
    g_language = language
    GameUserDefault.setString("game_language",language) 
    display.loadSpriteFrames(g_getdecode("res/plist/common.plist"),g_getdecode("res/plist/common.png"))
    if LocalData then
        LocalData.initLocalData()
    end
    
    g_loadingImg = nil
    g_offline = nil
    if relogo then
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
        end
        g_show_login_UI()
    end
end

function SubStringUTF8(str, startIndex, endIndex)
    if startIndex < 0 then
        startIndex = SubStringGetTotalIndex(str) + startIndex + 1;
    end

    if endIndex ~= nil and endIndex < 0 then
        endIndex = SubStringGetTotalIndex(str) + endIndex + 1;
    end

    if endIndex == nil then 
        return string.sub(str, SubStringGetTrueIndex(str, startIndex));
    else
        return string.sub(str, SubStringGetTrueIndex(str, startIndex), SubStringGetTrueIndex(str, endIndex + 1) - 1);
    end
end

function SubStringGetTotalIndex(str)
    local curIndex = 0;
    local i = 1;
    local lastCount = 1;
    repeat 
        lastCount = SubStringGetByteCount(str, i)
        i = i + lastCount;
        curIndex = curIndex + 1;
    until(lastCount == 0);
    return curIndex - 1;
end

function SubStringGetTrueIndex(str, index)
    local curIndex = 0;
    local i = 1;
    local lastCount = 1;
    repeat 
        lastCount = SubStringGetByteCount(str, i)
        i = i + lastCount;
        curIndex = curIndex + 1;
    until(curIndex >= index);
    return i - lastCount;
end

function SubStringGetByteCount(str, index)
    local curByte = string.byte(str, index)
    local byteCount = 1;
    if curByte == nil then
        byteCount = 0
    elseif curByte > 0 and curByte <= 127 then
        byteCount = 1
    elseif curByte>=192 and curByte<=223 then
        byteCount = 2
    elseif curByte>=224 and curByte<=239 then
        byteCount = 3
    elseif curByte>=240 and curByte<=247 then
        byteCount = 4
    end
    return byteCount;
end


function table.clone(object)
    local lookup_table = {}
    local function _copy(object)
        if type(object) ~= "table" then
            return object
        elseif lookup_table[object] then
            return lookup_table[object]
        end
        local new_table = {}
        lookup_table[object] = new_table
        for key, value in pairs(object) do
            new_table[_copy(key)] = _copy(value)
        end
        return setmetatable(new_table, getmetatable(object))
    end
    return _copy(object)
end


--释放战斗资源
function g_releaseFightRes()
    -- local manager = ccs.ArmatureDataManager:getInstance()
    if not g_is_ios_check and g_manager:find("UICamp"):isVisible() then
    else
        g_manager:find("UIHook"):show()
    end
    g_fight_animationids = g_fight_animationids or {}
    for i,id in ipairs(g_fight_animationids) do
        local path = "res/anim/anim_" .. id .. ".csb"
        print("remove:",path)
        g_removeArmatureFileInfo(path)
    end
    
    -- cc.Director:getInstance():getTextureCache():removeUnusedTextures()
    -- dump(cc.Director:getInstance():getTextureCache():getCachedTextureInfo())

    g_isInFighting = false
    g_manager:findGuideFunc()
end


function g_loadingFightRes(data,callback,fightloadingUI)
    -- release_print("g_loadingFightRes1:------------------->",os.clock())
    -- cc.Director:getInstance():getTextureCache():removeUnusedTextures()
    -- dump(cc.Director:getInstance():getTextureCache():getCachedTextureInfo())
    -- release_print("g_loadingFightRes2:------------------->",os.clock())
    local manager = ccs.ArmatureDataManager:getInstance()
    local fileUtils = cc.FileUtils:getInstance()
    local heroids = {}
    local monsterids = {}
    for i,v in ipairs(data.notes) do
        local configid = v.configid
        local star = v.star
        if star == 0 then
            if not table.indexOf(monsterids,configid) then
                table.insert(monsterids,configid)
            end

        else
            if not table.indexOf(heroids,configid) then
                table.insert(heroids,configid)
            end
        end
        
    end

    local animationIds = {}

    for i,v in ipairs(heroids) do
        local data = g_tab("TAB_Hero",v)
        if not table.indexOf(animationIds,data.RoleShapesID) then
            table.insert(animationIds,data.RoleShapesID)
        end
    end

    for i,v in ipairs(monsterids) do
        local data = g_tab("TAB_Monster",v)
        if not table.indexOf(animationIds,data.RoleShapesID) then
            table.insert(animationIds,data.RoleShapesID)
        end
    end
    
    local _callback = callback
    local callback2 = function ()
        local func1 = function (index)
            local id = animationIds[index]
            local path = "res/anim/anim_" .. id .. ".csb"
            print("loading animation:",path)
            local animName = "anim_" .. id
            if not manager:getAnimationData(animName) then
                g_addArmatureFileInfo(path)
            -- else
            end
        end

        -- dump(animationIds)
        g_loadingFunc(fightloadingUI,animationIds,1,func1,nil,function ()
            print("----_callback-----callback2-回调成功")
            _callback()
        end)
    end
    -- g_fight_effecid = effectIds
    g_fight_animationids = animationIds
    g_loadFightAnimation(callback2)

end

function g_loadFightAnimation(callback2)
    g_pathes = {}
    local index = 0
    for k,id in ipairs(g_fight_animationids) do
        print("--------------------------------::",k)
        -- print(id)
        local u_Resources = g_tab("TAB_ResourcesCombat",id,"u_Resources") or {}
        for i,v in ipairs(u_Resources) do
            local pngPath = "res/effect/effect_" .. v .. ".png"
            local plistPath = "res/effect/effect_" .. v .. ".plist"
            local csbPath = "res/effect/effect_" .. v .. ".csb"
            index = index + 1
            g_pathes[index] = {}
            g_pathes[index].pngPath = pngPath
            g_pathes[index].plistPath = plistPath
            g_pathes[index].csbPath = csbPath
        end
        index = index + 1
        local pngPath = "res/anim/anim_" .. id .. ".png"
        local plistPath = "res/anim/anim_" .. id .. ".plist"
        g_pathes[index] = {}
        g_pathes[index].pngPath = pngPath
        g_pathes[index].plistPath = plistPath
    end
    g_loadFightAnimationPath(1,callback2)
end

function g_loadFightAnimationPath(index,callback2)
    print("===========g_loadFightAnimationPath==",index)
    if not g_pathes[index] then
        print("===========g_loadFightAnimationPath==end",index)
        -- release_print("g_loadingFightRes4:------------------->",os.clock())
        callback2()
        -- release_print("g_loadingFightRes5:------------------->",os.clock())
        return
    end
    local time = os.clock()
    display.loadSpriteFrames("res/plist/FightUI.plist","res/plist/FightUI.png")
    -- release_print("---------->loadingBegin:",index,plistFilename,imageFilename,index,#g_pathes)
    display.loadSpriteFrames(g_pathes[index].plistPath, g_pathes[index].pngPath,function (plistFilename,imageFilename)
        -- release_print("---------->loadingEnd:",index,plistFilename,imageFilename)
        g_loadFightAnimationPath(index+1,callback2)
        -- NetWorkManager.sendMsg(sgp_pb.MSGID_KEEPALIVE)
    end)
end

function g_realeaseFightAnimation()
    -- print("------1111111---",os.clock())
    for k,path in ipairs(g_pathes) do
        if path.csbPath then
            g_removeArmatureFileInfo(path.csbPath)
        end
    end

    -- print("------22222222222---",os.clock())
    for k,path in ipairs(g_pathes) do
        display.removeSpriteFrames(path.plistPath,path.pngPath)
    end
    g_pathes = {}
end


function g_realease_cname_textures()

    -- g_release_index = g_release_index or 0
    -- if g_release_index <= 10 then -- 阀值 避免频繁 释放
    --     g_release_index = g_release_index + 1
    --     return
    -- end
    -- g_release_index = 0
    -- -- cc.SpriteFrameCache:getInstance():removeUnusedSpriteFrames()
    -- -- dump(cc.Director:getInstance():getTextureCache():getAllCachedTextures())
    -- -- g_realease_textures_bypath()

    -- local index = 1
    -- while GameEffect.allEffect[index] do
    --     local v = GameEffect.allEffect[index]
    --     if not v or not v.parent or not v.animationKey then
    --         table.remove(GameEffect.allEffect,index)
    --     else
    --         index = index + 1
    --     end
    -- end

    -- local allKeys = string.split(sp.SkeletonAnimation:getAllSkeletonDataKeys(),",")
    -- print('removeUI---->',__cname)
    -- for i,v in ipairs(allKeys) do
    --     if v ~= "" then
    --         local canRemove = true
    --         for k,m in ipairs(GameEffect.allEffect) do
    --             if v == m.animationKey then
    --                 canRemove = false
    --                 break
    --             end
    --         end
    --         if canRemove then
    --             sp.SkeletonAnimation:removeSkeletonData(v)
    --             local pngPath = "res/"..string.split(v,"_")[1].."/"..v..".png"
    --             print("remove hero key",v,pngPath)
    --         end
    --     end
    -- end
    local str = cc.Director:getInstance():getTextureCache():getCachedTextureInfo()
    local dd = string.split(str,"textures,")
    dd = string.split(dd[2],"KB")
    dd = string.split(dd[2],"MB")
    dd = string.split(dd[1],"(")
    local mem = tonumber(dd[2])
    if mem <= 800 then
        return
    end

    if mem >= 1000 and device.platform == "ios" then
        -- reportLuaException("内存到1G")
    end

    cc.Director:getInstance():getTextureCache():removeUnusedTextures()
end

function g_realease_heroup_uieffect()
    -- for i=9,17 do
    --     sp.SkeletonAnimation:removeSkeletonData('uieffect_'..i)
    --     display.removeImage('res/uieffect/uieffect_'..i..'.png')
    -- end
end

function g_realease_textures_bypath()
    local cachedTexture = cc.Director:getInstance():getTextureCache():getAllCachedTextures()
    for i,path in ipairs(cachedTexture:split(',')) do
        print('[path] = ', path)
        display.removeImage(path)
    end
end
---置灰可点击
function g_grayCanClick(node, text, color, isGrayImage)
    if node:getDescription() == "Button" or node:getDescription() == "ImageView" then
        node:getVirtualRenderer():setState(1)
    end
    if text then
        if color then
            text:setColor(color)
        else
            text:setColor(cc.c3b(33, 33, 33))
        end
    end
end

function g_gray(node,notCloseTouch)
    if node:getDescription() == "ImageView" then
        node:getVirtualRenderer():setState(1)
    elseif node:getDescription() == "Button" then
        node:getVirtualRenderer():setState(1)
        node:setTouchEnabled(false)
    end
end

function g_disGray(node)
    if node:getDescription() == "ImageView" then
        node:getVirtualRenderer():setState(0)
    elseif node:getDescription() == "Button" then
        node:getVirtualRenderer():setState(0)
        node:setTouchEnabled(true)
    end
end

function g_sort_table_max(a,b,sortNames)
    for i,v in ipairs(sortNames) do
        if a[v] ~= b[v] then
            return a[v] > b[v]
        end
    end
end

function g_sort_table_min(a,b,sortNames)
    for i,v in ipairs(sortNames) do
        if a[v] ~= b[v] then
            return a[v] < b[v]
        end
    end
end

--[[
icon,   控件
configid,   头像id
headLineId  头像框id
]]
function g_setPlayerIcon(parent,icon,configid,headLineId,isTailoring,lv,gender,isNotShowBg)
    -- if configid ~= 1 or configid ~= 0 then
        -- configid = 1
    -- end
    -- print("configid",configid)
    local headInfo = g_tab("TAB_RoleHead", configid)
    -- print('-------------------------------configid:', configid, 'headInfo:', headInfo, 'icon:', icon)
    if not headInfo then
        headInfo = g_tab("TAB_RoleHead", 1001)
        print("找不到头像数据：：：：Id == "..configid)
        configid = 134051
        headInfo = g_tab("TAB_RoleHead", 134051)
    end
    -- if headInfo.Headtype == 1 then
    --     g_loadTextureByCode(icon,string.format("res/icon/HeroHead/herohead_%s.png", headInfo.Photoid))
    -- elseif headInfo.Headtype == 2 then
    --     if not cc.SpriteFrameCache:getInstance():getSpriteFrame(string.format("hero_icon_%s.png", headInfo.Photoid)) then

    --     else
    --         icon:loadTexture(string.format("hero_icon_%s.png", headInfo.Photoid), 1)
    --     end
    -- end
    -- local d = LocalData.getHeroBaseInfo(configid,g_tab("TAB_Hero",configid,"InitialStar"))
    -- if not d then
    --     d = LocalData.getHeroBaseInfo(configid,g_tab("TAB_Hero",configid,"InitialStar"))
    -- end
    if GAME_NAME == "xiyou" then
        isNotShowBg = true
    end
    if not headInfo.s_HeadIcon then
        return
    end
    if isNotShowBg then
        g_loadTextureByCode(icon,"res/icon/HeadCircle/headcircle_".. headInfo.s_HeadIcon ..".png",parent)
    else   
        g_loadTextureByCode(icon,"res/icon/HeroHead/herohead_".. headInfo.s_HeadIcon ..".png",parent)
    end
    if parent and parent.haveNoAllRes then
        return
    end
    if (FAXINGNAME == 'obt'  or  FAXINGNAME == "obt2") and g_is_ios_check then
        return
    end
    -- g_loadTextureByCode(icon,string.format("res/icon/HeroHead/herohead_%s.png", headInfo.Photoid))
    local panret = icon:getParent()
      -- if panret:getChildByTag(99999) then
    --     panret:getChildByTag(99999):removeFromParent()
    -- end

    -- if panret:getChildByTag(88888) then
    --     panret:getChildByTag(88888):removeFromParent()
    -- end
    -- if panret:getChildByTag(77777) then
    --     panret:getChildByTag(77777):removeFromParent()
    -- end
   
    if panret.headLine then
        panret.headLine:removeFromParent()
        panret.headLine = nil
    end
    if panret.headBg then
        if not isNotShowBg then
            panret.headBg:removeFromParent()
            panret.headBg = nil
        end
    end
    if panret.lvlabel then
        panret.lvlabel:removeFromParent()
        panret.lvlabel = nil
    end
    local bg = ccui.ImageView:create("quality_bg_" .. headInfo.Quality .. ".png",1)
    bg:setAnchorPoint(icon:getAnchorPoint())
    bg:ignoreContentAdaptWithSize(false)
    bg:setPosition(panret:getContentSize().width/2,panret:getContentSize().height/2)
    bg:setContentSize(cc.size(icon:getContentSize().width,icon:getContentSize().height))
    -- bg:setContentSize(74, 74)
    bg:setLocalZOrder(0)
    icon:setLocalZOrder(1)
    bg:setTag(88888)
    panret.headBg = bg
    if not isNotShowBg then
        bg:addTo(panret)
    end
    -- icon:setScale(0.85)
    
    headLineId = headLineId or 1
    if headLineId == 0 then
        headLineId = 1
    end
    local headLineInfo = g_tab("TAB_RoleHeadFrame", headLineId)
    if not headLineInfo then
        print("找不到头像框数据：：：：Id == "..headLineId)
        headLineInfo = g_tab("TAB_RoleHeadFrame", 1)
    end
    local headLine = g_createImage(string.format("res/icon/HeadFrame/headframe_%s.png", headLineInfo.HeadFrameIcon))
    headLine:setAnchorPoint(0.5, 0.5)
    headLine:setPosition(icon:getContentSize().width/2, icon:getContentSize().height/2)
    -- local scaleW = icon:getContentSize().width/headLine:getContentSize().width
    -- local scaleH = icon:getContentSize().height/headLine:getContentSize().height
    local scale = icon:getContentSize().width/95
    -- headLine:setScale(scale*0.98)
    -- headLine:setTag(99999)
    panret.headLine = headLine
    headLine:addTo(icon)
-- bg:setScale(0.9)
    icon.bg = bg
    if lv ~= nil then
        local fontSize = 18
        local ttf = "font/fangzheng.ttf"
        if GAME_NAME == "xiyou" then
            ttf = "font/shuzi.ttf"
        end
        local label = ccui.Text:create()
        label:setFontName(ttf)
        label:setFontSize(fontSize)
        label:setAnchorPoint(cc.p(0, 1))
        label:setTextColor(cc.c3b(255, 255, 255))
        label:setString(lv..'')
        label:enableOutline(cc.c4b(0,0,0,255), 2)
        if GAME_NAME == "xiyou" then
            fontSize = 24
            label:setPosition(icon:getContentSize().width/2,43)
            label:setAnchorPoint(cc.p(0.5, 1))
        else
            label:setPosition(2, icon:getContentSize().height)
        end
        label:setFontSize(fontSize)
        label:addTo(icon)
        label:setLocalZOrder(2)
        label:setTag(77777)
        panret.lvlabel = label
    end
    -- if gender then
    --     local genderImage = g_createImage(string.format("res/icon/HeadFrame/HeadFrame_%s.png", headLineInfo.HeadFrameIcon))
    --     genderImage:setAnchorPoint(0.5, 0.5)
    --     genderImage:setPosition(icon:getContentSize().width/2, icon:getContentSize().height/2)
    -- end
end 


function g_getCallFunc(func)
    local callFunc = cc.CallFunc:create(
    function(node)
        if func then
            func(node)
        end
    end
    )
    return callFunc
end


function g_scheduleNodeAction( node,func,time,isForever,tag )
    time = time or 0.001
    local dt1 = cc.DelayTime:create(time)
    local c1 = g_getCallFunc(func)
    local action = cc.Sequence:create(dt1,c1)
    if isForever then
        action = cc.RepeatForever:create(action)
    end

    if tag then
        node:stopActionByTag(tag)
        action:setTag(tag)
    end
    node:runAction(action)
    return action
end


--是否含有特殊字符
function g_isHaveSpecialCharacters(_str)
    local strlen = string.len(_str)
    for i=1,strlen do
        local _b = string.byte(_str, i)
        if _b < 48  then return true end
        if _b >57 and _b<65  then return true end
        if _b >90 and _b<97  then return true end
        if _b >122 and _b<=127  then return true end
    end
    return false
end

--判断num的n位是否是1 按位取
function g_isFinishByIndex(num, n)
    local _nData = num
    local _bit = {}
    local _n = 32
    for i=1,32 do
        if _nData >= 2^(_n-i) then
            _bit[i] = 1
            _nData = _nData - 2^(_n-i)
        else
            _bit[i] = 0
        end
    end
    return _bit[32-n+1] == 1
end

function g_setFinishByIndex( num, n )
    if not g_isFinishByIndex(num, n) then
        return num+2^(n-1)
    else
        return num
    end
end

function g_getFinishByIndex(num, n)
    local _nData = num
    local _bit = {}
    local _n = 32
    for i=1,32 do
        if _nData >= 2^(_n-i) then
            _bit[i] = 1
            _nData = _nData - 2^(_n-i)
        else
            _bit[i] = 0
        end
    end
    return _bit[32-n+1]
end


--绿蓝紫橙红金
function g_getQuilityColorStr(quality)
    local tb = {}
    tb[1] = g_getStrById(644)
    tb[2] = g_getStrById(457)
    tb[3] = g_getStrById(496)
    tb[4] = g_getStrById(458)
    tb[5] = g_getStrById(484)
    tb[6] = g_getStrById(517)
    
    return tb[quality]
end

-- index 多场战斗
function g_showFightUI(args,index)
    index = index or 1
    if g_manager:find("FightLoading") then
        return
    end
    g_openDlgWithName("FightLoading",DlgManager._tips,{args,index})
    g_manager:find("UIHook"):hide()
end

--当前版本
function g_getVersionId()
    if cc.FileUtils:getInstance():isFileExist("version") then
        g_version = g_versonByRemove or cc.FileUtils:getInstance():getStringFromFile("version")
    else
        g_version = g_versonByRemove or cc.FileUtils:getInstance():getStringFromFile(g_decodeByAes("version"))
    end
    return g_version
end

--安装包版本
function g_getBigVersionId()
    if cc.FileUtils:getInstance():isFileExist("version_big") then
        g_bigVersion =  cc.FileUtils:getInstance():getStringFromFile("version_big")
    else
        g_bigVersion = cc.FileUtils:getInstance():getStringFromFile(g_decodeByAes("version_big"))
    end
    return g_bigVersion
end

function g_setTipsFunc(item, goodsId,netData)
    item:setTouchEnabled(true)
    -- if not item.haveTouchEvent then
        -- item.haveTouchEvent = true
        item:onTouch(function(event)
            if event.name == "began" then
                print("goodsId:", goodsId)

                local data = g_tab("TAB_Item", goodsId)
                if (data.ItemType ==7001
                    or data.ItemType == 7002
                    or data.ItemType == 7003
                    or data.ItemType == 7004
                    or data.ItemType == 7005
                    or data.ItemType == 7006) and netData then
                        local runeinfo = ItemCache.getItemInfo(netData.id)
                        if runeinfo then
                            local cal = cc.CallFunc:create(function ()
                                g_openDlgWithName("UISpriteRuneDetails",DlgManager._border,{4,runeinfo,nil,nil})
                            end)
                            local seq = cc.Sequence:create(cc.DelayTime:create(0.2),cal)
                            seq:setTag(999)
                            item:runAction(seq)
                        end
                else
                    local cal = cc.CallFunc:create(function ()
                       g_openDlgWithName("UIItemTip", DlgManager._border, {parent = item, goodsId = goodsId})
                    end)
                    local seq = cc.Sequence:create(cc.DelayTime:create(0.2),cal)
                    seq:setTag(999)
                    item:runAction(seq)
                end
            elseif event.name == "moved" then
                -- item:stopAllActions()
            elseif event.name == "ended" then
                if g_manager:find("UIItemTip") then
                    g_manager:find("UIItemTip"):close()
                elseif g_manager:find("UISpriteRuneDetails") then
                    g_manager:find("UISpriteRuneDetails"):close()
                else
                    if item.endFunc then
                        item.endFunc(item)
                    end
                end
                item:stopActionByTag(999)
                item:stopAllActions()
            elseif event.name == "cancelled" then
                if g_manager:find("UIItemTip") then
                    g_manager:find("UIItemTip"):close()
                end
                item:stopActionByTag(999)
                item:stopAllActions()
            end
        end)
    -- end
end

-- 活动跳转
function g_checkActivityOpenJump(ruletype)
    dump(ruletype)
    local locTab        = g_tab('TAB_ActivityJump', ruletype)
    local jumpId        = locTab.Jumpid
    local JumpOtherid   = false
    dump(locTab)
    if #locTab.u_JumpAct > 0 then
        local gmdata = ActivityCache.getGmdataByPicidAndActid(locTab.u_JumpAct[1], locTab.u_JumpAct[2])
        if gmdata and ActivityCache.actIsOnline(gmdata.gmid) ~= -1 then
            if gmdata.sinfo then
                if gmdata.sinfo.status ~= 1 then
                   JumpOtherid = true
                end
            end
        else
            JumpOtherid = true
        end
    end
    dump(JumpOtherid)
    if JumpOtherid then
        jumpId = locTab.JumpOtherid
    end
    if locTab.JumpActType > 0 then --调指定活动id的
        for i,v in ipairs(g_tabSrc('TAB_Source')) do
            if #v.u_Activity > 0 and v.u_Activity[1] == locTab.JumpActType then
                if ActivityCache.getActAvailability(v.u_Activity[1], v.u_Activity[2]) then
                    print('跳指定id单开活动 jumpId：', v.id)
                    dump(v)
                    jumpId = v.id
                    break
                end
            end
        end
    end
    local jump, open = g_checkCanJump(jumpId)
    if open then
        g_closeActivityView()
    end
    if jump then
        g_openUIBySouceType(jumpId)
    end
end

function g_checkCanJump(id,isShowTips)
    print('jumpid = ', id)
    if id == 0 or not id then--没有跳转类型
        if isShowTips then
            return
        end
        g_showTipsById(370)
        return false
    end
    local tab = {}
    if type(id) == "number" then
        tab = g_tab("TAB_Source",id)
        if not tab then
            if isShowTips then
                return
            end
            g_showTipsById(370)
            return false
        end
    else
        tab = id
    end
    if tab.NeedPlayerLv > g_player.lv then
        if tab.NeedPlayerLv == 999 then
            if isShowTips then
                return
            end
            g_showTipsById(161)
            return
        else
            if #tab.u_NeedSpecial >0 and tab.u_NeedSpecial[1] == 5 then
                if g_player.lv >= tab.u_NeedSpecial[3] and g_player.worldLv >= tab.u_NeedSpecial[2] or g_player.lv >= tab.NeedPlayerLv then
                else
                    if isShowTips then
                        return
                    end
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[4]), tab.u_NeedSpecial[3], tab.u_NeedSpecial[2], tab.NeedPlayerLv))
                    return
                end
            else
                if isShowTips then
                    return
                end
                g_openTips(string.format(g_getStrById(7), tab.NeedPlayerLv) )
                return
            end
        end
    end
    --有特殊跳转的判断  第一个参数 类型  目前1炼狱塔星数 2 无限之塔层数 3淬炼,狂级及以上   第二个参数开启条件  第三个descr表描述

    if #tab.u_NeedSpecial >0 then
        local myData = 0
        if  tab.u_NeedSpecial[1] == 1 then
            myData = TowerPurgatoryCache.allStar
        elseif tab.u_NeedSpecial[1] == 2 then
            myData = g_player.tower_process
         elseif tab.u_NeedSpecial[1] == 3 then
            myData = g_player.runeacquired
        elseif tab.u_NeedSpecial[1] == 4 then
            myData = g_player.worldLv
        elseif tab.u_NeedSpecial[1] == 5 then
            
        end    
        if tab.u_NeedSpecial[1] == 5 then
            if g_player.lv >= tab.u_NeedSpecial[3] and g_player.worldLv >= tab.u_NeedSpecial[2] or g_player.lv >= tab.NeedPlayerLv then
            else
                if isShowTips then
                    return
                end
                g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[4]), tab.u_NeedSpecial[3], tab.u_NeedSpecial[2], tab.NeedPlayerLv))
                return
            end
        elseif tab.u_NeedSpecial[1] == 6 then
            if TopCompetitionCache.openday and TopCompetitionCache.openday >= g_tab('TAB_StageSeason', 4, 'StartTime') and TopCompetitionCache.openday <= g_tab('TAB_StageSeason', 4, 'FinishTime') then
            elseif TopCompetitionCache.openday then
                if isShowTips then
                    return
                end
                local time = g_getAppointTimestamp(59, 59, 23) + (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday - 1) * 24 * 3600
                if time - g_server_time < 24 * 3600 then
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), g_getTimeLoadString(time , 1, true)))
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), g_getTimeLoadString(time , nil, true)))
                end
                return
            else
                if isShowTips then
                    return
                end
                g_openTips(string.format(g_getStrById(3018),g_tab("TAB_GlobleValue",10245,"Value"),g_tab("TAB_GlobleValue",10246,"Value")))
                return
            end
        else
            if myData < tab.u_NeedSpecial[2] then
                if isShowTips then
                    return
                end
                if tab.u_NeedSpecial[1] == 4 then
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), tab.u_NeedSpecial[2],tab.u_NeedSpecial[2]) )
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), tab.u_NeedSpecial[2]) )
                end
                return
            end
        end
    end
    if ChapterCache.MaxLevel ~= nil and tab.NeedLevel > ChapterCache.MaxLevel then
        if isShowTips then
            return
        end
        g_openTips(string.format(g_getStrById(368), g_tab("TAB_Level",tab.NeedLevel,"s_Name")) )
        return false
    end
    if tab.NeedGuild > 0 then
        local guild = GuildCache.myGuildData
        if guild.lv == nil or guild.id == nil  or guild.id == 0 then
            g_openDlgWithName('UIGuildCreate', DlgManager._ui)
            return false, true --参数2打开界面标识
        elseif tab.NeedGuild > guild.lv then
            -- g_showTipsById()
            if isShowTips then
                return
            end
            g_openTips(string.format(g_getStrById(369), tab.NeedGuild) )
            return 
        end
    end
    if #tab.u_Activity > 0 then
        if not ActivityCache.getActAvailability(tab.u_Activity[1], tab.u_Activity[2]) then
            if isShowTips then
                return
            end
            g_showTipsById(2221)
            return false
        end
    end
    return true, true
end

function g_openUIBySouceType(id, args)
    if id == 0 then--没有跳转类型
        g_showTipsById(370)
        return false
    end
    dump(id)
    local tab = {}
    local jumpId
    if type(id) == "number" then
        if id == 251 then 
              g_closeDlgWithName("UIBag")
        end
        jumpId = id
        tab = g_tab("TAB_Source",id)
    else
        tab = id
    end
    dump(tab)
    if g_player.svropenday < tab.NeedDay   then
        g_openTips(string.format(g_getStrById(2425), tab.NeedPlayerLv, tab.NeedDay) )
        return
    end
    if tab.NeedPlayerLv > g_player.lv then
        if tab.NeedPlayerLv == 999 then
            g_showTipsById(161)
            return
        else
            -- 至尊段位赛
            if #tab.u_NeedSpecial >0 and tab.u_NeedSpecial[1] == 4 then
                g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), tab.u_NeedSpecial[2],tab.u_NeedSpecial[2]) )
                return
            elseif #tab.u_NeedSpecial >0 and tab.u_NeedSpecial[1] == 5 then
                if g_player.lv >= tab.u_NeedSpecial[3] and g_player.worldLv >= tab.u_NeedSpecial[2] or g_player.lv >= tab.NeedPlayerLv then
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[4]), tab.u_NeedSpecial[3], tab.u_NeedSpecial[2], tab.NeedPlayerLv))
                    return
                end
            else
                g_openTips(string.format(g_getStrById(7), tab.NeedPlayerLv))
                return
            end
        end
    end
    --有特殊跳转的判断  第一个参数 类型  目前1炼狱塔星数 2 无限之塔层数 3淬炼,狂级及以上   第二个参数开启条件  第三个descr表描述
    if #tab.u_NeedSpecial >0 then
        local myData = 0
        if  tab.u_NeedSpecial[1] == 1 then
            myData = TowerPurgatoryCache.allStar
        elseif tab.u_NeedSpecial[1] == 2 then
            myData = g_player.tower_process
         elseif tab.u_NeedSpecial[1] == 3 then
            myData = g_player.runeacquired
        elseif tab.u_NeedSpecial[1] == 4 then
            myData = g_player.worldLv
        elseif tab.u_NeedSpecial[1] == 5 then
        end    
        dump(tab.u_NeedSpecial[1])
        if tab.u_NeedSpecial[1] == 5 then
            if g_player.lv >= tab.u_NeedSpecial[3] and g_player.worldLv >= tab.u_NeedSpecial[2] or g_player.lv >= tab.NeedPlayerLv then
            else
                g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[4]), tab.u_NeedSpecial[3], tab.u_NeedSpecial[2], tab.NeedPlayerLv))
                return
            end
        elseif tab.u_NeedSpecial[1] == 6 then
            if TopCompetitionCache.openday and TopCompetitionCache.openday >= g_tab('TAB_StageSeason', 4, 'StartTime') and TopCompetitionCache.openday <= g_tab('TAB_StageSeason', 4, 'FinishTime') then
            elseif TopCompetitionCache.openday then
                local time = g_getAppointTimestamp(59, 59, 23) + (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday - 1) * 24 * 3600
                if time - g_server_time < 24 * 3600 then
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), g_getTimeLoadString(time , 1, true)))
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), g_getTimeLoadString(time , nil, true)))
                end
                return
            else
                g_openTips(string.format(g_getStrById(3018),g_tab("TAB_GlobleValue",10245,"Value"),g_tab("TAB_GlobleValue",10246,"Value")))
                return
            end
        elseif tab.u_NeedSpecial[1] == 7 then
            if tab.u_NeedSpecial[2] == 0 then   -- 判断应援是否开启
                if HeartenCache.heartennum > 0 then
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3])))
                    return
                end
            elseif tab.u_NeedSpecial[2] == 1 then  -- 神器幻化
                if #ArtifactCache.artifact >= 5 then
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3])))
                    return
                end

            end
        else
            if myData < tab.u_NeedSpecial[2] then
                if tab.u_NeedSpecial[1] == 4 then
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), tab.u_NeedSpecial[2],tab.u_NeedSpecial[2]) )
                else
                    g_openTips(string.format(g_getStrById(tab.u_NeedSpecial[3]), tab.u_NeedSpecial[2]) )
                end
                return
            end
        end
    end
    if ChapterCache.MaxLevel ~= nil and tab.NeedLevel > ChapterCache.MaxLevel then
        g_openTips(string.format(g_getStrById(368), g_tab("TAB_Level",tab.NeedLevel,"s_Name")) )
        return false
    end
    if tab.NeedGuild > 0 then
        local guild = GuildCache.myGuildData
        print("_+_+_+_+_+_+_+_+_+_+_+",guild.lv,guild.id,tab.NeedGuild,guild.lv,guild.id)
        if guild.lv == nil or guild.id == nil or guild.id == 0 then
            g_openDlgWithName('UIGuildCreate', DlgManager._ui)
            return false, true --参数2打开界面标识
        end
        if tab.NeedGuild > guild.lv then
            g_openTips(string.format(g_getStrById(312),g_getStrById(882)))
            return
        end
    end
    if #tab.u_Activity > 0 then
        dump(tab.u_Activity)
        dump(ActivityCache.getActAvailability(tab.u_Activity[1], tab.u_Activity[2]))
        if not ActivityCache.getActAvailability(tab.u_Activity[1], tab.u_Activity[2]) then
            g_showTipsById(2221)
            return false
        end
        g_closeActivityView()
    end
    -- if id == 13 then --幻境迷宫
    --     if MazeCache.MazeData.herolist and #MazeCache.MazeData.herolist > 0 then
    --         g_openDlgWithName("UIMaze", DlgManager._view)
    --     else
    --         g_openDlgWithName("UIMazeLine")
    --     end
    -- else
        -- print('-=-=-=tab.s_OpenInter-=-=-tab.s_OpenInter-=-=tab.s_OpenInter:', tab.s_OpenInter)
        -- if id == 16 or id == 17 or id == 43 or id == 44 or id == 63 then
        --     -- body
        -- end
        local func, msg = loadstring(tab.s_OpenInter)
        print('-=-=-=-=-=-=-tab.s_OpenInter:', tab.s_OpenInter, '-=-=-=-=-=-=-=-=msg:', msg)

        if func then
            if tab.WhetherClose  == 1 then
                for i,v in ipairs(g_manager:find("UIMainHome").btnFuncs) do
                    print(tab.s_Belong)
                    print(v:getName())
                    if v:getName() == tab.s_Belong  then
                        print("1======2===========",v)
                        g_manager:find("UIMainHome"):touchBtnFunc(v,func)
                        break
                    end
                end
            end
            if tab.s_Belong == "Button_btn_func9" then  --主线缓存不打开挂机
                g_jump_UIHook_check_cache()
            elseif tab.FightGround > 0 and FightCache.battleData[tab.FightGround] then --当前正有战斗数据
                if g_manager:findMore("UILine",tab.FightGround) then
                    
                else
                    g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = tab.FightGround,line_type = 1})
                end
            else
                func()    
            end
        end
    -- end
    return true, true
end


function g_getCacheItemCsb(name)
    UILoading.uiCsbItems = UILoading.uiCsbItems or {}
    for i,v in ipairs(UILoading.uiCsbItems) do
        if v.name == name and not v.root:getParent() then
            return v.root
        end
    end
end


function g_raceLampAction(str)
    local uiRaceLamp = g_manager:find("UIRaceLamp")
    if uiRaceLamp then
        uiRaceLamp:playActions(str)
    else
        g_openDlgWithName("UIRaceLamp",DlgManager._tips):playActions(str)
    end
end

function g_raceLampActionConsole()
    local uiRaceLamp = g_manager:find("UIRaceLampConsole")
    if uiRaceLamp then
        uiRaceLamp:playActions()
    else
        g_openDlgWithName("UIRaceLampConsole",DlgManager._tips):playActions()
    end
end

--[[
    判断是否在引导中
]]
function g_IsInGuide()
    local children = g_manager:getStudyLayer():getChildren()
    for k,v in pairs(children) do
        return true
    end
    return false
end


--[[
    特殊处理的引导跳过  id  == TAB_RookieGuideSpecial.i_id
]]
function g_saveAutoGuideIndex(id)    
    local index = g_tab("TAB_RookieGuideSpecial", id, "GuideID")
    g_saveNextGuideIndex(index)
end

--引导触发条件
function g_isShowGuide()
    -- print("!!!!!!!")
    if g_isInFighting then--战斗中返回
        return false
    end

    if g_manager:find("UIPlayerLevelUp") then
        return false
    end

    if g_manager:find("UIReward") then
        return false
    end

    if g_manager:find("UISpriteEvolution") then
        return false
    end

    if g_manager:find("UISpriteBreakSuccess") then
        return false
    end

    if g_manager:find("UISpriteNew") then
        return false
    end

    if g_manager:find("UIChapterMapTips") then
        return false
    end

    if g_manager:find("UIGetAway") then
        return false
    end

    if g_manager:find("UISpriteSkillStudy") then
        return false
    end

    if g_manager:find("UIChapterRewardShow") then
        return false
    end

    if g_manager:find("UIVip") then
        return false
    end

    if g_manager:find("UIActivityRecharge") then
        return false
    end

    if g_manager:find("UIActivityFirst") then
        return false
    end
    
    if g_manager:find("UIActivityShow") then
        return false
    end
    
    if g_manager:find("UIActivityOpenGift") then
        return false
    end

    if g_manager:find("UIRemainsPrompt") then
        return false
    end
    
    if not ChapterCache.MaxLevel then
        return false
    end

    if not g_player.lv then
        return false
    end

    return true
end

--[[
    判断是否在主界面
]]
function g_checkIsInMainHomePage()
    local unInclude = {"MainHome", "MainHomeChat", "MainHomeTitle", "UICamp", "UIHook", "UIRaceLampConsole", "UIRaceLamp"}
    for k,v in pairs(DlgManager.uiTables) do
        local mark = false
        for __,className in pairs(unInclude) do
            if className == k  then
                mark = true
                break
            end
        end

        if not mark then
            return false
        end

    end
    return true
end

function g_getGuideNextId(curId)
    local guideData = g_tab("TAB_RookieGuide", curId)
    if guideData then
        if guideData.NextID > 0 then
            return guideData.NextID, G_MARK_GUIDE
        elseif guideData.NextID == 0 then
            local mark = G_MARK_GUIDE
            for k,v in ipairs(g_tabSrc("TAB_RookieGuidLv")) do
                local toOverId = v.toOverId
                if toOverId == curId then
                    mark = g_setFinishByIndex(G_MARK_GUIDE, k)
                    break
                end
            end
            return 0, mark
        end  
    else
        return G_BEGINNER_GUIDE_ID, G_MARK_GUIDE
    end
    
end

--[[
    普通引导跳过  curIndex  引导id
]]
function g_saveNextGuideIndex(curIndex)
    if not GuideMessage.isInitGuide then
        return 
    end
    print("普通引导跳过::::::",curIndex, G_BEGINNER_GUIDE_ID)
    if curIndex == G_BEGINNER_GUIDE_ID then
        local guideData = g_tab("TAB_RookieGuide", curIndex)
        G_BEGINNER_GUIDE_ID = guideData.NextID
        local nextInfo = g_tab("TAB_RookieGuide", guideData.NextID)
        if nextInfo then   --下一步上传给服务器
            if nextInfo.LogOut == 1 then  
                local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
                reader.guidid = G_BEGINNER_GUIDE_ID
                reader.guidid2 = G_MARK_GUIDE
                NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ, reader)
            end
        elseif G_BEGINNER_GUIDE_ID == 0 then--阶段最后一步  "toOverId"
            for k,v in ipairs(g_tabSrc("TAB_RookieGuidLv")) do
                local toOverId = v.toOverId
                if toOverId == curIndex then
                    G_MARK_GUIDE = g_setFinishByIndex(G_MARK_GUIDE, k)
                end
            end

            local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
            reader.guidid = G_BEGINNER_GUIDE_ID
            reader.guidid2 = G_MARK_GUIDE
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ, reader)
        end
        
        -----1111
        g_manager:getStudyLayer():removeAllChildren()

        --22222
        if G_BEGINNER_GUIDE_ID > 0 then
            DlgManager:newGuideMusk()
        end
        
        ------3333  --寻找下一次引导
        if nextInfo then
            if g_checkIsInMainHomePage() then
                g_manager:findGuideFunc()
            else
                if nextInfo.s_UIName ~= "UITaskDialogue" then
                    g_manager:findGuideFunc()
                end
            end
        end

        ------44444 刷新引导debug
        local ui = DlgManager[DlgManager._study]:getChildByTag(555888555)
        if ui then
            ui:updateUI()
        end
    end

end

function g_setPushPostion(node,x,y)
    if g_is_ios_check then
        return
    end
    node.imagePush:setPosition(node:getContentSize().width + x,node:getContentSize().height + y)
end

function g_loadingEndCallBack(node,func1,func2,func3)
    local seq = cc.Sequence:create(
            cc.DelayTime:create(0.001),
            cc.CallFunc:create(func1),
            cc.CallFunc:create(func2),
            cc.CallFunc:create(func3)
            )
    node:runAction(seq)
end


function g_loadingFunc(node,tab,index,func,updatefunc,endFunc,addIndex)
    addIndex = addIndex or 1
   if tab[index] then
        g_scheduleNodeAction(node,
            function ()
                func(index)
                if updatefunc then
                    updatefunc()
                end
                g_loadingFunc(node,tab,index+addIndex,func,updatefunc,endFunc,addIndex)
            end
            )
    else
        -- release_print("g_loadingFightRes3:------------------->", os.clock(), endFunc)
        endFunc()
    end
end

-- _type  1精灵 2冒险 3战斗
function g_shareMsg(data,_type,channel,playerid)
    local datas = {
        _type = _type,
        data = data,
        sharename = g_player.name
    }
    channel = channel or 1
    -- local str = tableToStr(datas)
    local str = json.encode(datas)
    print(str,"分享字符")
    local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
    reader.channel = channel
    reader.context = ""
    reader.param = str
    reader.playerid = playerid or 0
    reader.context = ""
    if _type == 3 then
        reader.sharefight = 1
    end
    reader.appplatform = 1 
    NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
end



function g_jumpToCampFunc(btnName,jumpType)
    local camp = g_manager:find("UICamp")
    if not camp then
        return
    end
    local u_Radian = nil    
    for i,v in ipairs(g_tabSrc("TAB_CampJump")) do
        if v.JumpID == jumpType or v.s_ButtonName == btnName then
            u_Radian = v.u_Radian
            break
        end
    end
    u_Radian = u_Radian or {}
    for i,v in ipairs(camp.Image_bgs) do
        v:setRotation(u_Radian[i])
    end
end

function g_checkLevelUp()
    if g_manager:find("UILogin")  then
        return
    end
    if g_player.lv ~= g_player.last_lv  then
        
        if g_manager:find('UICity') then
            g_manager:find('UICity'):updateBtns()
            g_manager:find('UICity'):updateAllFuncOpenState()
        end
        if g_manager:find('UICityActivity') then
            g_manager:find('UICityActivity'):initTimeAct()
            g_manager:find('UICityActivity'):drawEventsAct()
        end

        if g_manager:find("UIHook") then
            g_manager:find("UIHook"):checkCanIFight()
        end
        if g_tab("TAB_GlobleValue", 10333, 'Value') and g_player.lv >= g_tab("TAB_GlobleValue", 10333, 'Value') and not g_ref_hunter_open then
            g_ref_hunter_open = true
            NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_INFO_REQ)           --猎人试炼
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_INIT_REQ)
        -- if g_tab("TAB_Guide",g_learn_id,"activity") == 1 then
        -- end
        g_openDlgWithName("UILevelUp",DlgManager._tips):startUp()
        g_player.last_lv = g_player.lv
        print("角色升级")
        g_manager:findGuideFunc()

        if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
            if g_main_chat then
                g_main_chat:hide()
            end
            
        else
            if g_main_chat then
                g_main_chat:show()
            end
            -- g_main_chat:show()  
        end
        if g_player.lv >= g_tab("TAB_GlobleValue",308,"Value") then
            -- if not CavesCache.data.enemy then
            --     NetWorkManager.sendMsg(msg_pb.MSGID_EXPLORER_INIT_REQ)
            -- end
        end

        local updatelevel = function (str)
            if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  then
                if device.platform == "android" or device.platform == "ios" then
                    sdk_obteventUp(str)
                end
            end
        end
        if g_player.lv == 9 then
            -- if sdk_finishTaskUpload then
            --     sdk_finishTaskUpload()
            -- end
            updatelevel("af_tutorial_completion")
            g_sdk_uploadDatasByServer("level_9")
        elseif g_player.lv == 10 then
            updatelevel("user_lv10")
        elseif g_player.lv == 26 then
            updatelevel("user_lv26")
        elseif g_player.lv == 30 then
            g_sdk_uploadDatasByServer("level_30")
        elseif g_player.lv == 33 then
            updatelevel("user_lv33")
        elseif g_player.lv == 40 then
            g_sdk_uploadDatasByServer("level_40")
            updatelevel("user_lv40")
        elseif g_player.lv == 50 then
            g_sdk_uploadDatasByServer("level_50")
        elseif g_player.lv == 60 then
            g_sdk_uploadDatasByServer("level_60")
        elseif g_player.lv == 70 then
            g_sdk_uploadDatasByServer("level_70")
        elseif g_player.lv == 80 then
            g_sdk_uploadDatasByServer("level_80")
        elseif g_player.lv == 90 then
            g_sdk_uploadDatasByServer("level_90")
        elseif g_player.lv == 100 then
            g_sdk_uploadDatasByServer("level_100")
        end
        local isHaveArean = false
        for i,v in ipairs(g_player.lineups[6][1].heroid) do
            if v ~= 0 then
                isHaveArean = true
                break
            end
        end
        if g_player.lv>7 and not isHaveArean then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)                 --竞技场初始化
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_TARGET_REQ)          --竞技场排位赛刷新挑战目标
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LIST_REQ)            --竞技场排位赛排行榜
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)           --冠军赛初始化
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)           --冠军赛排行数据
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_BULLET_LIST_REQ)
        end
        if g_player.lv >= g_tab("TAB_GlobleValue",10396,"Value") then        ---王者赛
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_STATE_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
        end
        if g_player.lv >= g_tab("TAB_Adventure",5,"OpenLv") then
            NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)                  --幻境迷宫
        end
        if g_player.lv >= g_tab("TAB_Adventure",3,"OpenLv") then
            NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_INFO_REQ)
        end

        if g_player.lv >= g_tab("TAB_Adventure",7,"OpenLv") or g_player.lv >= 65 then
            NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
        end
        if g_player.lv >= g_tab("TAB_GlobleValue",10367,"Value") and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value") then   -- 多阵容
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_RECORD_REQ)
        end

        if g_tab("TAB_GlobleValue",10407,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10407,"Value")  then
            NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ) -- 石子海
        end
        if g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") and not g_manager:find("UIMagicWishFight") then
            NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_GETINFO_REQ)       
        end
        
    else
        -- if g_checkHaveLevelLearn() then
        
        -- g_checkHaveLevelLearn()
        -- else
        --     if not FightCache.battleData[1001] then
                g_checkNeedGuildTask()    
        --     end
        -- end
        
    end 
end

function g_checkVIPLevelUp()
    if g_manager:find("UILogin") then
        return
    end
    if g_is_ios_check then
        return
    end
    if g_player.vipLv ~= g_player.lastVipLv then
        -- g_openDlgWithName("UIVipLevelUp",DlgManager._border)
            g_openDlgWithName("UIVipUp",DlgManager._touchLayer)
        g_player.lastVipLv = g_player.vipLv
        print("角色升级")
        g_vip_up_push = true
        if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2" then
            if device.platform == "android" or device.platform == "ios" then
                local str = "user_vip"..g_player.vipLv
                sdk_obteventUp(str)
            end
        end
    end 
end

function g_getGuideIdBySpecialId(id)
    return g_tab("TAB_RookieGuideSpecial", id, "GuideID")
end

function g_addShowSkillInfoTouch(node,SkillID,isBook)
    print("g_addShowSkillInfoTouch0000")
    if not g_tab("TAB_Skill",SkillID) then
        print("---------",SkillID)
        return
    end
    
    node:setTouchEnabled(true)
    node:addTouchEventListener(function(sender,_type)
        if _type == TOUCH_EVENT_BEGAN then
            local pos = sender:getTouchBeganPosition()
            local ui = g_openDlgWithName("UISkillTips",DlgManager._border,{SkillID,isBook})
            dump(ui:getContentSize())
            local size = ui:getContentSize()
            
            local x = math.min(pos.x,display.width - size.width)
            local y = math.min(pos.y,display.height - size.height)
            ui:setPosition(cc.p(x,y))

        elseif _type == TOUCH_EVENT_MOVED then
            
        elseif _type == TOUCH_EVENT_ENDED then
            g_closeDlgWithName("UISkillTips")
        elseif _type == TOUCH_EVENT_CANCELED then
            g_closeDlgWithName("UISkillTips")
        end
    end)
end

-- 倒计时
function g_getTimeLoadString(endTime, _type, nowidth)
    endTime = endTime + g_init_zone_time
    -- print(os.date("%Y/%m/%d-%H-%M-%S",endTime))
    -- print(os.date("%Y/%m/%d-%H-%M-%S",os.time()))
    local senconds = endTime - g_server_time
    local str
    local payEnd
    if _type == 1 then--主界面活动
        local senconds = endTime - g_server_time
        local day = math.floor(senconds/(24*60*60))
        local hour = math.floor((senconds - day*24*60*60)/(60*60))
        local min = math.floor((senconds - day*24*60*60 - hour*60*60)/60)
        senconds = math.floor(senconds - day*24*60*60 - hour*60*60 - min*60)
        if day > 0 then    
            payEnd = 0                                                                            --当X天<倒计时时长<X天1小时，显示为X天，不显示小时数
            if hour>0 then
                str = day..g_getStrById(403)..hour..g_getStrById(404)
            else
                str = day..g_getStrById(403)
            end
        elseif day == 0 and hour>0 then
             payEnd = 1                                                                 --当1小时<=倒计时时长<1天时，显示如下图，按 时：分：秒的格式显示
            if hour < 10 then
                hour = '0'..hour
            end
            if min < 10 then
                min = '0'..min
            end
            if senconds < 10 then
                senconds = '0'..senconds
            end
            str = hour..':'..min..':'..senconds         
        elseif day == 0 and hour ==0 and senconds > 0 then  
        payEnd = 1                                            --当倒计时时长<1分钟时，同样按该格式显示，分钟部分显示为00
            if min < 10 then
                min = '0'..min
            end
            if senconds < 10 then
                senconds = '0'..senconds
            end
            str = min..':'..senconds                                  
        else
       payEnd = 0 
            str = "00:00"
        end


    else
        local senconds = endTime - g_server_time
        local day = math.floor(senconds/(24*60*60))
        local hour = math.floor((senconds - day*24*60*60)/(60*60))
        local min = math.floor((senconds - day*24*60*60 - hour*60*60)/60)
        senconds = math.floor(senconds - day*24*60*60 - hour*60*60 - min*60)
        if day > 0 then
              payEnd = 0
            str = day..g_getStrById(403)..hour..g_getStrById(404)..min..g_getStrById(405)  --"%s天%s小时%s分"
        elseif day == 0 and hour>0 then
            payEnd = 1
            str = hour..g_getStrById(404).. min..g_getStrById(405)  --"%s小时%s分"
        elseif day == 0 and hour ==0 and min > 0 then
              payEnd = 1
            str = min..g_getStrById(405)..senconds..g_getStrById(406)  --"%s分%s秒"
        elseif day == 0 and hour ==0 and min == 0 and senconds>0 then
                payEnd = 1
            str = senconds..g_getStrById(406)  --"%s秒"
        else
              payEnd = 0
            str = "00:00"
        end
        -- print(day , hour , min , senconds)
    end
    if nowidth then
        return str
    end
    return str,senconds,payEnd
end


--g_getModeId(g_player.modelid)
function g_getModeId(id)
    local characterInfo = g_tab("TAB_CharacterImage", id)
    assert(characterInfo, "TAB_CharacterImage 找不到数据===============id"..id)
    return characterInfo.Configure
end


function g_topLayerTouchFalse(time)
    time = time or 0.5
    local delay = cc.DelayTime:create(0.5)
    local cal = cc.CallFunc:create(function ()
        g_tou_top_layer:setTouchEnabled(false)
    end)
    local seq = cc.Sequence:create(delay,cal)
    g_tou_top_layer:stopAllActions()
    g_tou_top_layer:runAction(seq)            
end

-- 1 支付成功 
-- 2 支付失败
-- 3 用户token验证失败
-- 4 服务器繁忙
-- 5 支付处理中，应按照支付成功处理

function g_showPayResponse(_type)
    if g_is_ios_check then
        return
    end
    if not g_manager then
        return
    end

    if g_manager:find("UILoading") then
        return
    end

    _type = tonumber(_type)
    if _type == 1 then
        g_showTipsById(1142)
        if FAXINGNAME == "shandian" then
            if sdk_MisOk then
                sdk_MisOk()
            end
        end
    elseif _type == 2 then
        g_showTipsById(1143)
    elseif _type == 3 then
        g_showTipsById(1144)
    elseif _type == 4 then
        -- g_showTipsById(1145)
    elseif _type == 5 then
        g_showTipsById(1146)
    end
    g_recharId = g_recharId or 0
    local url = "https://koudaiwangpai.heyouyi.com/master/GM/api/orderlog?serverid="..g_serverid.."&roleid= "..g_player.id.."&product=".. g_recharId.."&status=".._type
    GameHttp:create(url, nil, function(returnType, response)
    end )
    g_recharId = nil
end
--[[ 
    args = {
        recharId = , --后端发货id
        productName =, --商品名
        productDes =, --商品描述
        price =, -- 价格
        currency =, --币种 cyn  usd
        rechargeproduct  --android 渠道商品id
        commodityid  --ios 渠道商品id
    }
]]
function g_payFunc(args)
    dump(args)
    if g_server_is_closed then
        g_showTipsById(1857)
        return
    end
    -- print("=====",g_id_card)
   
    local payfun = function()
        if g_id_card and #g_id_card >= 15 and FAXINGNAME ~= "xmt" then
            local year = tonumber(os.date("%Y",g_server_time)) - tonumber(string.sub(g_id_card,7,10))
            local month = tonumber(os.date("%m",g_server_time)) - tonumber(string.sub(g_id_card,11,12))
            local day = tonumber(os.date("%d",g_server_time)) - tonumber(string.sub(g_id_card,13,14))
            local age = year
            if (month == 0 and day < 0) or month < 0 then
                    age = year - 1
            end
            print("=====age",age,g_summonrecharge,args.price)
            if age < 18 then
                g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3263),function ( ... )
                    g_closeDlgWithName("UISureAgain")
                end)
            else
                if device.platform == "ios" or device.platform == "android" then
                    g_recharId = args.recharId
                    args.productDes = ""
                    if args.productDes == "" then
                        args.productDes = args.productName
                    end
                    sdk_payFunc(args)
                    sdk_updateUserInfo("Pay")
                    if g_is_ios_check then
                        return
                    end
                    local url = console_ip_address.."/master/GM/api/orderlog?serverid="..g_serverid.."&roleid="..g_player.id.."&product=".. args.recharId.."&status=0"
                        GameHttp:create(url, nil, function(returnType, response)
                    end )
                elseif device.platform == "windows" then
                    -- local url = "http://192.168.0.106:8080/master/GM/Payment/PCChannel/android?user_id=".. g_player.id ..  "&product_id="..args.rechargeproduct .. "&amount=".. args.price .. "&server_id=".. g_serverid .. "&gearid=" ..args.recharId.. "&name="..g_player.name .. "&level=" ..g_player.lv .."&viplevel=" ..g_getPlayerVipLevel()
                    
                    local url = console_ip_notice_address .. "/master/GM/Payment/PCChannel/android?user_id=".. g_player.id ..  "&product_id="..args.rechargeproduct .. "&amount=".. args.price .. "&server_id=".. g_serverid .. "&gearid=" ..args.recharId.. "&name="..g_encodeURI(g_player.name) .. "&level=" ..g_player.lv .."&viplevel=" ..g_getPlayerVipLevel()
                    print("------",url)
                    local htp = GameHttp:create(url, nil, function(returnType, response)
                        print("returnType-",returnType,response)
                    end )
                end
            end
        else
            if device.platform == "ios" or device.platform == "android" then
                g_recharId = args.recharId
                args.productDes = ""
                if args.productDes == "" then
                    args.productDes = args.productName
                end
                sdk_payFunc(args)
                sdk_updateUserInfo("Pay")
                if g_is_ios_check then
                    return
                end
                local url = console_ip_address.."/master/GM/api/orderlog?serverid="..g_serverid.."&roleid="..g_player.id.."&product=".. args.recharId.."&status=0"
                    GameHttp:create(url, nil, function(returnType, response)
                end )
            elseif device.platform == "windows" then
                -- local url = "http://192.168.0.106:8080/master/GM/Payment/PCChannel/android?user_id=".. g_player.id ..  "&product_id="..args.rechargeproduct .. "&amount=".. args.price .. "&server_id=".. g_serverid .. "&gearid=" ..args.recharId.. "&name="..g_player.name .. "&level=" ..g_player.lv .."&viplevel=" ..g_getPlayerVipLevel()
                
                local url = console_ip_notice_address .. "/master/GM/Payment/PCChannel/android?user_id=".. g_player.id ..  "&product_id="..args.rechargeproduct .. "&amount=".. args.price .. "&server_id=".. g_serverid .. "&gearid=" ..args.recharId.. "&name="..g_encodeURI(g_player.name) .. "&level=" ..g_player.lv .."&viplevel=" ..g_getPlayerVipLevel()
                print("------",url)
                local htp = GameHttp:create(url, nil, function(returnType, response)
                    print("returnType-",returnType,response)
                end )
            end
        end
    end

    if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  and not g_is_ios_check and ItemCache.getItemCount(88888) > 0  then
        g_openDlgWithName("UILoginExpend",nil,{func = payfun,args = args})
        return
    else
        payfun()
        if g_is_ios_check then
        else
            g_showTipsById(3779)
        end
    end
end

function g_getCoinCharacterByCoin(paydata)
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        if g_moya_pay_commodity then
            for i,v in ipairs(g_moya_pay_commodity) do
                if v[1] == paydata.commodityid then
                    return string.sub(v[2], 1, string.find(v[2], '%d') - 1)
                end
            end
        else
            for i,v in ipairs(g_tabSrc("TAB_Currency")) do
                if v.s_Kind == paydata.currency then
                    return v.s_Sign
                end
            end
        end
    else
        for i,v in ipairs(g_tabSrc("TAB_Currency")) do
            if v.s_Kind == paydata.currency then
                return v.s_Sign
            end
        end
    end
    return paydata.currency
end

function g_getChannelPaypriceByPaydata(paydata)
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        if g_moya_pay_commodity then
            for i,v in ipairs(g_moya_pay_commodity) do
                if v[1] == paydata.commodityid then
                    return v[2]
                end
            end
        end
        if paydata.costnum then
           return string.format("%s%s", g_getCoinCharacterByCoin(paydata), paydata.costnum)
        end
        return string.format("%s%s", g_getCoinCharacterByCoin(paydata), paydata.price)
    else
        if paydata.costnum then
           return string.format("%s%s", g_getCoinCharacterByCoin(paydata), paydata.costnum)
        end
        return string.format("%s%s", g_getCoinCharacterByCoin(paydata), paydata.price)
    end
end

function g_checkDesIsOk(str,isReplace)
    if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  then
        for i,v in ipairs(g_tabSrc("TAB_ScreenWord")) do
            local a = v.s_ScreenWord
            local b = str
            a = string.gsub(a,"-","&")
            b = string.gsub(b,"-","&")
            a = string.gsub(a,"*","&")
            b = string.gsub(b,"*","&")
            
            if string.find(b,a) then
                local len = string.utf8len(v.s_ScreenWord)
                if isReplace then
                    local strXin = ""
                    for i=1,len do
                        strXin = strXin .."*"
                    end
                    local c = 0
                    str,c = string.gsub(str,v.s_ScreenWord,strXin)
                    print(c,v.s_ScreenWord)
                else
                    return false
                end
            end
        end
        return str

    end

    for i,v in ipairs(g_tabSrc("TAB_ScreenWord")) do
        local a = string.gsub(v.s_ScreenWord,"*","")
        local b = str
        if string.find(b,a) then
            local len = string.utf8len(v.s_ScreenWord)
            if isReplace then
                local strXin = ""
                for i=1,len do
                    strXin = strXin .."*"
                end
                local b = 0
                str,b = string.gsub(str,v.s_ScreenWord,strXin)
            else
                return false
            end
        end
    end

    return str
end



function g_checkRiskFull()
    local next_num = g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit")+ g_getVipData(20).configure_2
    if g_player.risk >= next_num then
        return true
    end
end


function g_getImeiID()
    if g_is_ios_check then
        return
    end
    if GameUserDefault.getString("IMEIID_GAME") == "" then
        local htp = GameHttp:create(console_ip_address.."/master/GM/api/roleOnly", nil, function(returnType, response)
            GameUserDefault.setString("IMEIID_GAME",response)
        end )    
    end
end


function g_bindImeiID()
    g_sdkChannelId = g_sdkChannelId or 0
    if g_is_ios_check then
        return
    end
    local playerid = g_player.id
    if playerid == 0 or not playerid then
        playerid = ""
    end
    local url = console_ip_address.."/master/GM/api/roleOnly?only=" .. GameUserDefault.getString("IMEIID_GAME") ..  "&account=".. g_account .. "&playerid=" .. playerid .."&channel=" ..g_sdkChannelId .. "&serverid=" .. g_serverid
    local htp = GameHttp:create(url, nil, function(returnType, response)
        if returnType then
            dump(response,"唯一识别")
            GameUserDefault.setString("IMEIID_GAME",response)
        end
    end ) 
end

function g_checkCampPushFight()
    -- if g_is_ios_check then
    --     return
    -- end
    if g_IsInGuide() then
        return
    end
    if not g_manager:find("MainHome") then
        return
    end
    if not g_player.lv then
        return
    end
    
    local level = g_tab("TAB_GlobleValue",205,"Value")
    if g_player.lv >= level then
        return
    end
    local seconds = g_tab("TAB_GlobleValue",206,"Value")
    local delay = cc.DelayTime:create(seconds)
    local cal = cc.CallFunc:create(function ()
        if g_IsInGuide() then
            return
        end
        if g_is_ios_check then
        else
            if not g_manager:find("UICamp"):isVisible() then
                return
            end
        end
        if g_manager:find("MainHome") and not g_manager:find("UIHook"):isVisible() then
            if g_is_ios_check then
                if #HerosCache.heroInfo >= 1 then
                    g_manager:find("MainHome"):addFinderEffect()    
                end
            else
                g_manager:find("MainHome"):addFinderEffect()
            end
        end

        if g_manager:find("UIHook") then
            g_manager:find("UIHook"):addFinderEffect()
        end
    end)
    g_manager:find("MainHome"):stopActionByTag(206)
    local action = cc.Sequence:create(delay,cal)
    action:setTag(206)
    g_manager:find("MainHome"):runAction(action)
end


function g_checkNeedShowGuildFightOpen(ui)
    if ui and GuildCache and GuildCache.myGuildData and GuildCache.myGuildData.enemyid and GuildCache.myGuildData.enemyid > 0 then
        ui._closeFunc = function ()
            g_openDlgWithName("UIGuildwarNotice",DlgManager._border)
        end
    end
end

-- lt_arena = 1,               //竞技场防守
-- lt_chase = 2,               //火箭队
-- lt_hungUp = 3,                  //挂机
-- lt_instance = 4,                //试炼
-- lt_tower = 5,                   //爬塔
-- lt_boss = 6,                    //神兽
-- lt_factioncopy=7,             //联盟副本
-- =8,             //奖章\
-- 9 工会战
-- 10 工会战设置l
-- 11 竞技场出战

--  12 大师赛
--13 大师赛防守
function g_checkHeroIsInLineUp(_heroid,checkTrain,checkDef)
    local isInLineDatas = {}
    local datas = {}
    local hero = HerosCache.getHeroInfo(_heroid)
    if not hero then
        return isInLineDatas
    end
    local name = g_tab("TAB_Hero",hero.configid,"s_Name")
    local Quality = g_tab("TAB_Hero",hero.configid,"Quality")
    if checkTrain then
        local isCoAc = false
        for i,v in ipairs(hero.collectionlist) do
            if v.lv > 0 then
                isCoAc = true
                break
            end
        end

        if hero.lv > 1 or hero.breaklv > 0 or isCoAc then
            table.insert(isInLineDatas,{_type = 999,id = _heroid,name = name,Quality = Quality})
        end
        
    end
    if not checkDef then
        return isInLineDatas
    end
    for i=1,13 do
        if i == 1 then -- 竞技场设置
            local data = PlayerCache.ArenaLineData or {}
            datas[i] = {data}
        elseif i == 10 then --工会战设置l
            local data = GuildCache.getMyLineUpInfo() or {}
            datas[i] = data
        elseif i == 13 then --大师赛防守
            local data = PlayerCache.lineInfos[13]
            datas[i] = data
        end
    end

    for k,data in pairs(datas) do
        if #data ~= 0 then
            for i,line in ipairs(data) do
                if line.heroid then
                    for j,heroid in ipairs(line.heroid) do
                        if heroid == _heroid then
                            local heroT = {
                                _type = k,
                                id = heroid,
                                name = name,
                                Quality = Quality
                            }
                            table.insert(isInLineDatas,heroT)
                        end
                    end
                end
                if line.hero then
                    for j,hero in ipairs(line.hero) do
                        if hero.id == _heroid then
                            local heroT = {
                                _type = k,
                                id = _heroid,
                                name = name,
                                Quality = Quality
                            }
                            table.insert(isInLineDatas,heroT)
                        end
                    end
                end
            end
        end
    end
    return isInLineDatas
end

function g_checkHeroIsInLineUps(heroids,func,checkTrain,checkDef)
    local isInLineDatas = {}
    for i,heroid in ipairs(heroids) do
        local data = g_checkHeroIsInLineUp(heroid,checkTrain,checkDef)
        for k,v in ipairs(data) do
            table.insert(isInLineDatas,v)
        end
    end

    if #isInLineDatas >0 then
        if checkTrain and checkDef then
            g_openDlgWithName("UISureTips",DlgManager._border,{isInLineDatas,func})
        elseif checkTrain then
            g_openDlgWithName("UISureEatTips",DlgManager._border,{isInLineDatas,func})
        else
            g_openDlgWithName("UISureTips",DlgManager._border,{isInLineDatas,func})
        end
        return true 
    end
end

function g_setHeroSpecailLv(icon,data)
    if data.QualityAdd == 1 then
        icon:loadTexture("special_lv_4_1.png",1)
    elseif data.QualityAdd == 2 then
        icon:loadTexture("special_lv_3_1.png",1)
    elseif data.QualityAdd == 3 then
        icon:loadTexture("special_lv_5_1.png",1)
    else
        icon:loadTexture("special_lv_"..data.SpeciesLv..".png",1)
    end
        
end

function g_findGuideFunc()
    if g_is_ios_check then
        return
    end
    if g_player == nil or g_player.lv == nil then
        return
    end
    if not GuideMessage then
        return
    end
    if not GuideMessage.isInitGuide then
        return
    end

    if ChapterCache.MaxLevel == nil then
        return 
    end

    if g_manager:getStudyLayer():getChildByTag(110) then
        return
    end

    if G_BEGINNER_GUIDE_ID == nil or G_MARK_GUIDE == nil then
        return
    end

    if G_BEGINNER_GUIDE_ID == 0 then
        local data = g_tabSrc("TAB_RookieGuidLv")
        for i,info in ipairs(data) do
            -- if i>0 then
                local isFinish = g_isFinishByIndex(G_MARK_GUIDE, i)
                if not isFinish then
                    local _type = info.u_Trigger[1]
                    local num = info.u_Trigger[2]
                    if _type == 1 then --等级
                        if g_player.lv >= num then
                            G_BEGINNER_GUIDE_ID = info.toJumpId
                            break
                         end
                    elseif _type == 2 then  --关卡
                        if ChapterCache.MaxLevel >= num then
                            G_BEGINNER_GUIDE_ID = info.toJumpId
                            break
                        end
                    elseif _type == 3 then  --异次元危机
                        if DivergentCache.getPosInfo(1) >= num then
                            G_BEGINNER_GUIDE_ID = info.toJumpId
                            break
                        end
                    end

                end

        end

    end

    if G_BEGINNER_GUIDE_ID == 0 then  --强制引导结束才会走下面的流程  引导未结束不会进入弹出各种活动界面
        if G_IS_FIRST_TIME_INTO_GAME then
            return
        end
        G_IS_FIRST_TIME_INTO_GAME = true
        --初始化7日狂欢7天的时间
        GameUserDefault.initSevenDayActivity()
        
        --弹出各种推送
        print("---------------********************------------")
        print("---------------第一次弹出各种推送------------")
        print("---------------********************------------")
        
        function pushFunc()
            if not g_checkIsInMainHomePage() then
                return 
            end

            if #g_pushDlgNameList == 0 then
                GameUserDefault.setFirstPushDay()
                g_manager:stopActionByTag(88945646)
            else
                local dlgName = g_pushDlgNameList[1]
                if "UIActivityRecharge" == dlgName then
                    if rechargeCache.getSilverCardTime()==0 or rechargeCache.getGoldCardTime() == 0 then  
                        g_openDlgWithName("UIActivityRecharge", nil, {2})
                    end
                else
                    g_openDlgWithName(dlgName)
                end
                
                table.remove(g_pushDlgNameList, 1)

                g_player = g_player or {}
                g_player.id = g_player.id or 0
                if GameUserDefault.getInteger("fchpter"..g_player.id.."1") == 0 then
                    g_needShowTips = true
                end

            end
            
        end
        
        if GameUserDefault.isFirstPushActivity() then--每日只弹出一次逻辑
            local _list = {}
            for i,v in ipairs(g_tabSrc("TAB_ActivityOpen")) do
                if v.Popup == 1 and ActivityCache.getInfoByTypeId(v.Activityid) and v.LvOpen <= g_player.lv and v.PassOpen <= ChapterCache.MaxLevel and ((v.FirstOpen == 1 and not ActivityCache.isHaveFirstRecharge()) or  v.FirstOpen == 0) then
                    table.insert(_list, v)
                elseif v.s_activity == "UIActivityRecharge" and v.Popup == 1 then  
                    table.insert(_list, v)
                end
            end

            table.sort(_list, function(a, b)
                return a.PopupID<b.PopupID
            end)

            g_pushDlgNameList = {}

            --添加活动
            for k,v in pairs(_list) do
                table.insert(g_pushDlgNameList, v.s_activity)
            end
            --添加联盟战公告
            if GuildCache and GuildCache.myGuildData and GuildCache.myGuildData.enemyid and GuildCache.myGuildData.enemyid > 0 then
                table.insert(g_pushDlgNameList, "UIGuildwarNotice")
            end

            g_scheduleNodeAction(g_manager , pushFunc, 0.5, true, 88945646)
        end

    elseif G_BEGINNER_GUIDE_ID > 0 then
        local guideInfo = g_tab("TAB_RookieGuide", G_BEGINNER_GUIDE_ID)
        if guideInfo then
            if not g_isShowGuide() then
                g_manager:exitGuideMask()
                return
            end
            
            if guideInfo.s_UIName == "UITaskDialogue" then 
                g_manager:openGuideDlg()
            elseif guideInfo.s_UIName == "UINewOpen" then
                g_manager:openGuideDlg()
            elseif g_manager:find(guideInfo.s_UIName) then
                g_manager:openGuideDlg()
            end     
            g_manager:exitGuideMask()
        end
    end
end


function g_getCollectInfoAttr(collectInfo)
    local attrdata = {}
    for i,v in ipairs(LocalData.tabCollectLvData[collectInfo.id]) do
        if v.LvUp <= collectInfo.lv then
            for j,n in ipairs(v.u_LvPropertyAdd) do
                local data = {
                    _type = 1 , -- 属性
                    attType = n[1],
                    attValue = n[2],
                    isLevel = true
                }

                local isHave = false
                for k,m in ipairs(attrdata) do
                    if m._type == data._type and m.attType == data.attType then
                        m.attValue = m.attValue + data.attValue
                        isHave = true
                    end
                end

                if not isHave then
                    table.insert(attrdata,data)
                end
            end
        end
    end

-- i_id CollectId   Star    Grade   u_StarCost  u_PropertyAdd   SkillId
    for i,v in ipairs(LocalData.tabCollectStarData2[collectInfo.id]) do
        if v.Grade < collectInfo.gradeid or (v.Grade == collectInfo.gradeid and v.Star <= collectInfo.star)  then
            for j,n in ipairs(v.u_PropertyAdd) do
                local data = {
                    _type = 1 , -- 属性
                    attType = n[1],
                    attValue = n[2],
                    isStar = true
                }

                local isHave = false
                for k,m in ipairs(attrdata) do
                    if m._type == data._type and m.attType == data.attType then
                        m.attValue = m.attValue + data.attValue
                        isHave = true
                        m.isStar = true
                    end
                end

                if not isHave then
                    table.insert(attrdata,data)
                end
            end
            if v.SkillId and v.SkillId ~= 0 then
                local data = {
                    _type = 2 , --技能
                    skillId = v.SkillId
                }
                local isHave = false
                for j,n in ipairs(attrdata) do
                    if n._type == 2 then
                        n.skillId = v.SkillId
                        isHave = true
                    end
                end
                dump(data)
                if not isHave then
                    table.insert(attrdata,data)
                end
            end
        end
    end

    local checkHaveType = function (attType)
        for i,v in ipairs(attrdata) do
            if v.attType == attType then
                return true,i
            end
        end
    end

    local checkHaveTypeData = function (_type1,_type2)
        local have1= checkHaveType(_type1)
        local have2,index= checkHaveType(_type2)
        if have1 and have2 then
            table.remove(attrdata,index)
            for i,v in ipairs(attrdata) do
                if _type1 == v.attType or _type2 == v.attType then
                    if v.attType == 5 then
                        v.attType = 996
                    elseif v.attType == 6 then
                        v.attType = 997
                    elseif v.attType == 12 then
                        v.attType = 998
                    elseif v.attType == 13 then
                        v.attType = 999
                    end
                end
            end
        end
    end

-- TAB_Describe[907] = {'全攻'}
-- TAB_Describe[908] = {'全防'}
    checkHaveTypeData(5,7)
    checkHaveTypeData(6,8)
    checkHaveTypeData(12,14)
    checkHaveTypeData(13,15)

    
    -- 5,7全攻    6,8全防】、
    -- 12,14  全攻百分比  13，15全防百分比
    return attrdata
end


--[[
1 攻击类型
2 防御类型
3 辅助类型
]]
function g_getDescByHeroType(_type)
    if _type == 1 then
        return g_getStrById(1410)
    elseif _type == 2 then
        return g_getStrById(1411)
    elseif _type == 3 then
        return g_getStrById(1412)
    end
    return ""
end

function g_getVipMaxLevel()
    local data = g_tabSrc("TAB_VipPrivilege")
    local levelMax = 0
    for i,v in ipairs(data) do
        if v.Vip > levelMax then
            levelMax = v.Vip
        end
    end

    return levelMax
end



function g_getPlayerVipLevel()
    local vipLevel = 0
    if g_player and g_player.vipexp then
        local data = g_tabSrc("TAB_VipPrivilege")
        if g_player.vipexp >data[#data].VipExp   then
            return data[#data].Vip
        end

        for i,v in ipairs(data) do
            if v.VipExp > g_player.vipexp then
                vipLevel = v.Vip - 1
                break
            elseif v.VipExp == g_player.vipexp then
                vipLevel = v.Vip
                break
            end
        end
    end
    return vipLevel
end

function g_getVipData(subType,_type)
    _type = _type or 4
    local vipLv = g_player.vipLv
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.Type == 1 then
            if v.Type == _type and subType == v.VIPType and vipLv == v.param then
                return v
            end
        else
            if v.Type == _type and subType == v.VIPType then
                return v
            end
        end
    end
end

function g_getVipCount(VIPType)
    local vipdata = {}
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == VIPType then
            table.insert(vipdata, v)
        end
    end
    local initcount = 0
    for i,v in ipairs(vipdata) do
        if v.Type == 0 then
            initcount = v.u_Configure[1]
        elseif v.Type == 1 then
            if g_player.vipLv == v.param then
                return v.u_Configure[1] + initcount
            end
        end
    end
    return initcount
end

function g_getNextVipData(subType,_type)
    _type = _type or 4
    local vipLv = g_player.vipLv + 1
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.Type == _type and subType == v.VIPType and vipLv == v.param then
            return v
        end
    end
end

function g_getVipDataActive(subType,_type)
     _type = _type or 4
    -- local vipLv = g_getPlayerVipLevel()
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.Type == _type and subType == v.VIPType then
            if v.configure_2 > 0 then
                return v
            end
        end
    end
end

function g_getCardData(subType,_type)
    _type = _type or 5
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.Type == _type and subType == v.VIPType then
            return v
        end
    end
end

function g_checkShowRechargeTips()
    if g_is_ios_check then
        return
    end
    if g_IsInGuide() then
        return
    end
    if g_showRechargeTips and g_last_showRechargeTips ~= g_showRechargeTips then
        if not g_isInFighting then
            if g_showRechargeTips == 1 then
                g_openDlgWithName("UIActivityFirst",DlgManager._border)
                g_last_showRechargeTips = g_showRechargeTips
            elseif g_showRechargeTips == 2 then
                g_closeDlgWithName("UIActivityShow")
                g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = 51048, jumpDlgName = "UIActivityRecharge"})
                g_last_showRechargeTips = g_showRechargeTips
             elseif g_showRechargeTips == 4 then
                g_closeDlgWithName("UIActivityShow")
                g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = 51043, jumpDlgName = "UIActivityRecharge"})
                g_last_showRechargeTips = g_showRechargeTips
            elseif g_showRechargeTips == 3 then
                local spriteId 
                local needLevel = g_tab("TAB_GlobleValue", 246, "Value")
                for _,re in pairs(rechargeCache.getRewardsByVipLevel(needLevel)) do
                    if g_tab("TAB_Hero", re.objid) then
                        spriteId = re.objid
                    end
                end
                if spriteId then
                    g_closeDlgWithName("UIActivityShow")
                    g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = spriteId, jumpDlgName = "UIVip",jumpLV = needLevel})
                end
                g_last_showRechargeTips = g_showRechargeTips
            elseif g_showRechargeTips == 5 then
                local spriteId 
                local needLevel = g_tab("TAB_GlobleValue", 303, "Value")
                for _,re in pairs(rechargeCache.getRewardsByVipLevel(needLevel)) do
                    if g_tab("TAB_Hero", re.objid) then
                        spriteId = re.objid
                    end
                end
                if spriteId then
                    g_closeDlgWithName("UIActivityShow")
                    g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = spriteId, jumpDlgName = "UIVip",jumpLV = needLevel})
                end
                g_last_showRechargeTips = g_showRechargeTips
            elseif g_showRechargeTips == 6 then
                local spriteId 
                local needLevel = g_tab("TAB_GlobleValue", 304, "Value")
                for _,re in pairs(rechargeCache.getRewardsByVipLevel(needLevel)) do
                    if g_tab("TAB_Hero", re.objid) then
                        spriteId = re.objid
                    end
                end
                if spriteId then
                    g_closeDlgWithName("UIActivityShow")
                    g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = spriteId, jumpDlgName = "UIVip",jumpLV = needLevel})
                end
                g_last_showRechargeTips = g_showRechargeTips
            elseif g_showRechargeTips == 12 then
                local spriteId 
                local needLevel = g_tab("TAB_GlobleValue", 340, "Value")
                for _,re in pairs(rechargeCache.getRewardsByVipLevel(needLevel)) do
                    if g_tab("TAB_Hero", re.objid) then
                        spriteId = re.objid
                    end
                end
                if spriteId then
                    g_closeDlgWithName("UIActivityShow")
                    g_openDlgWithName("UIActivityShow", DlgManager._border, {pic = spriteId, jumpDlgName = "UIVip",jumpLV = needLevel})
                end
                g_last_showRechargeTips = g_showRechargeTips
            end
        end
    end

    if g_showRechargeTips2 and g_last_showRechargeTips2 ~= g_showRechargeTips2 then
        if not g_isInFighting then
            if g_showRechargeTips2 == 7 then
                g_closeDlgWithName("UIActivityTwo")
                g_openDlgWithName("UIActivityTwo",DlgManager._border)
                g_last_showRechargeTips2 = g_showRechargeTips2
            elseif g_showRechargeTips2 == 8 then
                g_closeDlgWithName("UIActivityThree")
                g_openDlgWithName("UIActivityThree",DlgManager._border)
                g_last_showRechargeTips2 = g_showRechargeTips2
            end
        end
    end
end

function g_getColorName(id)
    return g_tab("TAB_ColorName",id,"s_Name")
end

function g_getGradeColorName(id)
    return g_tab("TAB_GradeName",id,"s_Name")
end

function g_getNumFromString(strC)
    local len = string.utf8len(strC)
    local strs = {}
    for i=1,len do
        local value = string.sub(strC,i,i)
        if tonumber(value) then
            print(value)
            table.insert(strs,value)
        end
    end

    local str = ""
    for i,v in ipairs(strs) do
        str = str..v
    end
    return tonumber(str)
end


function table.random(t)
    if type(t)~="table" then
        return
    end
    local tab={}
    local index=1
    while #t~=0 do
        local n=math.random(0,#t)
        if t[n]~=nil then
            tab[index]=t[n]
            table.remove(t,n)
            index=index+1
        end
    end
    return tab
end

function g_removeArmatureFileInfo(name)
    name = g_getdecode(name)
    local fileUtils = cc.FileUtils:getInstance()
    manager:removeArmatureFileInfo(name)
    if string.find(name,".csb") then
        local newName1 = string.gsub(name,".csb",".png")
        if fileUtils:isFileExist(newName) then
            display.removeImage(newName1)
        else
            newName1 = string.gsub(name,".csb",".pvr.ccz")
            display.removeImage(newName1)
        end
    elseif string.find(name,".ExportJson") then
        local newName1 = string.gsub(name,".ExportJson",".png")
        if fileUtils:isFileExist(newName) then
            display.removeImage(newName1)
        else
            newName1 = string.gsub(name,".ExportJson",".pvr.ccz")
            display.removeImage(newName1)
        end
    end
end

function g_removeAllActionsTextures( ... )
    --  for k,v in pairs(manager:getAnimationDatas()) do
    --     if string.find(k,"uieffect_") then
    --         g_removeArmatureFileInfo("res/uieffect/"..k..".csb")
    --         g_removeArmatureFileInfo("res/uieffect/"..k..".ExportJson")
    --     elseif string.find(k,"effect_") then
    --         g_removeArmatureFileInfo("res/effect/"..k..".csb")
    --     elseif string.find(k,"firsteffect_") then
    --         g_removeArmatureFileInfo("res/firstfight/"..k..".ExportJson")
    --         g_removeArmatureFileInfo("res/firstfight/"..k..".csb")
    --     elseif string.find(k,"hook_") then
    --         g_removeArmatureFileInfo("res/hook/"..k..".csb")
    --     elseif string.find(k,"anim_") then
    --         g_removeArmatureFileInfo("res/anim/"..k..".csb")
    --     elseif string.find(k,"body_") then
    --         g_removeArmatureFileInfo("res/body/"..k..".csb")
    --     elseif string.find(k,"buff_") then
    --         g_removeArmatureFileInfo("res/buff/"..k..".csb")
    --     end
    -- end
     -- local sharedDirector         = cc.Director:getInstance()
    local sharedTextureCache     = cc.Director:getInstance():getTextureCache()
        local sharedSpriteFrameCache = cc.SpriteFrameCache:getInstance()
    --     g_release_index = 0

        -- sharedSpriteFrameCache:removeUnusedSpriteFrames()
    sharedTextureCache:removeUnusedTextures()
        -- sharedTextureCache:removeAllTextures()


end

function g_sdk_uploadDatas(str)
    if sdk_uploadDatas then
        sdk_uploadDatas(str)
    end
end

function g_sdk_uploadDatasByServer(str)
    local reader = player_pb.MSG_PLAYER_BURYINGPOINT_REQ()
    reader.key = str
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_BURYINGPOINT_REQ,reader)

    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        if device.platform == 'ios' then
            str = str .. '_ios'
        end
        for i,v in ipairs(g_tabSrc('TAB_BuryingPoint')) do
            if v.s_Name == str then
                local url = console_ip_address.."/master/GM/api/Get_Equipment?equipid="..GameUserDefault.getString("IMEIID_GAME").."&type="..v.id
                print('-url', url)
                GameHttp:create(url, nil, function(returnType, response)
                    --print(response)
                end )
                break
            end
        end
    end
end

function g_sdk_updateLoginDay(loginDay)
    if string.find(FAXINGNAME,"obt")  or  FAXINGNAME == "obt2"  then
        if loginDay <= 8 then
            if device.platform == "android" or device.platform == "ios" then
                local str = "user_checkinday_"..loginDay
                sdk_obteventUp(str)
            end
        end
    end
end

--截取字符串中所有数字
function g_getNumberFromString(str)
    local strs = string.split(str,".")
    str = strs[#strs]
    local len = string.utf8len(str)
    local newstr = ""
    for i=1,len do
        local ch = tonumber(string.sub(str,i,i))
         if ch then
             newstr = newstr .. ch
         end
    end
    if newstr == "" then
        return 0
    end
    return tonumber(newstr)
end

function g_getdecode(path)
    -- print("====g_is_ios_check",g_is_ios_check)
    if G_VIEW_PATH and G_VIEW_PATH ~= "" then
        path = string.gsub(path,"res/","res"..G_VIEW_PATH.."/")
    end
    if device.platform == "android" then
        if FAXINGNAME == "jxle7" then
            return path
        elseif FAXINGNAME == "chitu" then
            return path
        elseif FAXINGNAME == "chitu2" then
            return path
        elseif FAXINGNAME == "chitu3" then
            return path
        elseif FAXINGNAME == "chitu4" then
            return  path
        elseif FAXINGNAME == "mz" then
            return path
        elseif FAXINGNAME == "mz2" then
            return path
        elseif FAXINGNAME == "kol" then
            return path
        end
    end
    g_language = g_language or device.language
    local keys = {'icon', 'ccs', 'plist', 'images', 'uieffect', 'common_bg'}
    if g_is_ios_check then
        path = string.gsub(path,"ccs/","ccsi/")
        path = string.gsub(path,"common_bg/","common_bgi/")
        path = string.gsub(path,"plist/","plisti/")
        path = string.gsub(path,"images/","imagesi/")
        path = string.gsub(path,"uieffect/","uieffecti/")
        path = string.gsub(path,"maps/","mapsi/")
        path = string.gsub(path,"icon/","iconi/")
    elseif g_language == "cn" then 
    elseif g_default_lang() then
    elseif FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        keys =  {'icon', 'ccs', 'plist', 'images', 'uieffect', 'common_bg','sanim','seffect','map','sbuff','sbody'}
        g_i188_path = g_i188_path or g_requireByDecode("src.i188")
        g_rpath_map = g_rpath_map or {}
        g_rpath_key = g_rpath_key or {}
        local pname = string.split(path, '/')[2]
        local rpath = ''
        for k,v in pairs(keys) do
            if string.find(path, v..'/') then
                rpath = string.gsub(path, v.."/", v..g_language.."/")
                break
            end
        end
        if g_rpath_key[rpath] == 1 then
            return g_rpath_map[rpath]
        elseif g_rpath_key[rpath] == -1 then
            return path
        else
            g_rpath_key[rpath] = -1
            for k,v in pairs(keys) do
                if pname == v and g_i188_path[v..g_language] then
                    for j,k in ipairs(g_i188_path[v..g_language]) do
                        if rpath == k then
                            g_rpath_key[rpath] = 1
                            g_rpath_map[rpath] = rpath
                            path = rpath
                            break
                        end
                    end
                    break
                end
            end
        end
    else
        for k,v in pairs(keys) do
            if string.find(path, v..'/') then
                path = string.gsub(path, v.."/", v..g_language.."/")
                break
            end
        end
    end
    -- release_print("---g_getdecode-",path)
    if NEED_RECORD_RESOURCE then
        g_writeResoucePath(path)
    end
    -- g_checkResNeedReplay(path)
    -- release_print("---isFileExist-",cc.FileUtils:getInstance():isFileExist(path))
    if g_isFileExist(path) or ( cc.FileUtils:getInstance().isDataFileExist and cc.FileUtils:getInstance():isDataFileExist(path) )  then
        return path
    elseif FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        if g_is_ios_check then
            path = g_replPath(path)
            g_checkResNeedReplay(path)
            return path
        end
    else
        path = g_replPath(path)
        g_checkResNeedReplay(path)
        if cc.FileUtils:getInstance():isFileExist(path) or ( cc.FileUtils:getInstance().isDataFileExist and cc.FileUtils:getInstance():isDataFileExist(path) )  then
            return path
        end
    end
    -- if device.platform ~= "ios" and not cc.FileUtils:getInstance():isFileExist(path) then
    --     g_opendownload_small_packUI()
    --     return path
    -- end
    
    return path
end

function g_replPath( path )
    if  g_is_ios_check then
        path = string.gsub(path,"ccsi/","ccszh_TW/")
        path = string.gsub(path,"common_bgi/","common_bgzh_TW/")
        path = string.gsub(path,"uieffecti/","uieffectzh_TW/")
        path = string.gsub(path,"plisti/","plistzh_TW/")
        path = string.gsub(path,"imagesi/","imageszh_TW/")
        path = string.gsub(path,"iconi/","iconzh_TW/")
        g_checkResNeedReplay(path)
        if not cc.FileUtils:getInstance():isFileExist(path) or (cc.FileUtils:getInstance().isDataFileExist and not cc.FileUtils:getInstance():isDataFileExist(path)) then
            path = string.gsub(path,"ccszh_TW/","ccs/")
            path = string.gsub(path,"common_bgzh_TW/","common_bg/")
            path = string.gsub(path,"uieffectzh_TW/","uieffect/")
            path = string.gsub(path,"plistzh_TW/","plist/")
            path = string.gsub(path,"imageszh_TW/","images/")
            path = string.gsub(path,"iconzh_TW/","icon/")
        end    
    else
        if g_language == 'cn' then
        else
            path = string.gsub(path,"ccs"..g_language.."/","ccs/")
            path = string.gsub(path,"common_bg"..g_language.."/","common_bg/")
            path = string.gsub(path,"uieffect"..g_language.."/","uieffect/")
            path = string.gsub(path,"plist"..g_language.."/","plist/")
            path = string.gsub(path,"images"..g_language.."/","images/")
            path = string.gsub(path,"icon"..g_language.."/","icon/")  
        end
    end
    return path
end

function g_default_lang()
    if FAXINGNAME == 'moya' and g_language == 'en' then
        return true
    end
end

function g_loadTextureByCode(node,path,parentUI)
    path = g_getdecode(path)
    -- g_language = g_language or device.language
    -- if g_is_ios_check then
    --     path = string.gsub(path,"ccs/","ccsi/")
    --     path = string.gsub(path,"common_bg/","common_bgi/")
    --     path = string.gsub(path,"plist/","plisti/")
    --     path = string.gsub(path,"images/","imagesi/")
    --     path = string.gsub(path,"icon/","iconi/")
    -- elseif g_language == "cn" then
    -- elseif g_default_lang() then
    -- else       
    --     if string.find(path, 'icon/') then
    --         path = string.gsub(path,"icon/","icon"..g_language.."/") 
    --     elseif string.find(path, 'ccs/') then
    --         path = string.gsub(path,"ccs/","ccs"..g_language.."/")
    --     elseif string.find(path, 'plist/') then
    --         path = string.gsub(path,"plist/","plist"..g_language.."/")
    --     elseif string.find(path, 'images/') then
    --         path = string.gsub(path,"images/","images"..g_language.."/")
    --     elseif string.find(path, 'uieffect/') then
    --         path = string.gsub(path,"uieffect/","uieffect"..g_language.."/")
    --     elseif string.find(path, 'common_bg/') then
    --         path = string.gsub(path,"common_bg/","common_bg"..g_language.."/")
    --     end
    -- end
    -- if NEED_RECORD_RESOURCE then
    --     g_writeResoucePath(path)
    -- end
    -- -- g_checkResNeedReplay(path)
    -- if g_isFileExist(path) then
    --     node:loadTexture(path)
    --     return
    -- else
    --     path = g_replPath(path)
    --     if g_checkResNeedReplay(path) then
    --         node:loadTexture(path)
    --         return 
    --     end
    -- end
    -- if device.platform ~= "ios" and not cc.FileUtils:getInstance():isFileExist(path) then
    --     g_opendownload_small_packUI(parentUI.__cname,parentUI.uType)
    --     if parentUI then
    --         print('资源缺失 -- path = ', path)
    --         parentUI.haveNoAllRes = true
    --     end
    --     return
    -- end
    node:loadTexture(path)
end

function g_createLizi(path)
    if NEED_RECORD_RESOURCE then
        g_writeResoucePath(path)
    end
    g_checkResNeedReplay(path)
    if cc.FileUtils:getInstance():isFileExist(path) then
        return cc.ParticleSystemQuad:create(path)
    end
    if device.platform ~= "ios" and not cc.FileUtils:getInstance():isFileExist(path) then
        g_opendownload_small_packUI()
        return cc.ParticleSystemQuad:create(path)
    end
    
    return cc.ParticleSystemQuad:create(path)
end

function g_isFileExist(path)
    g_redis_file_path = g_redis_file_path or {}
    if g_redis_file_path[path] then
        return true
    else
        g_redis_file_path[path] = g_checkResNeedReplay(path)
        return g_redis_file_path[path]
    end
end

function g_createImage(path)
    path = g_getdecode(path)
    -- g_language = g_language or device.language
    -- if g_is_ios_check then
    --     path = string.gsub(path,"ccs/","ccsi/")
    --     path = string.gsub(path,"common_bg/","common_bgi/")
    --     path = string.gsub(path,"plist/","plisti/")
    --     path = string.gsub(path,"images/","imagesi/")
    --     path = string.gsub(path,"icon/","iconi/")
    -- elseif g_language == "cn" then
    -- elseif g_default_lang() then
    -- else
    --     if string.find(path, 'icon/') then
    --         path = string.gsub(path,"icon/","icon"..g_language.."/") 
    --     elseif string.find(path, 'ccs/') then
    --         path = string.gsub(path,"ccs/","ccs"..g_language.."/")
    --     elseif string.find(path, 'plist/') then
    --         path = string.gsub(path,"plist/","plist"..g_language.."/")
    --     elseif string.find(path, 'images/') then
    --         path = string.gsub(path,"images/","images"..g_language.."/")
    --     elseif string.find(path, 'uieffect/') then
    --         path = string.gsub(path,"uieffect/","uieffect"..g_language.."/")
    --     elseif string.find(path, 'common_bg/') then
    --         path = string.gsub(path,"common_bg/","common_bg"..g_language.."/")
    --     end
    -- end
    -- if NEED_RECORD_RESOURCE then
    --     g_writeResoucePath(path)
    -- end
    -- -- g_checkResNeedReplay(path)
    
    -- if g_isFileExist(path) then
    --     return ccui.ImageView:create(path)
    -- else
    --     path = g_replPath(path)
    --     if g_checkResNeedReplay(path) then
    --         return ccui.ImageView:create(path)
    --     end
    -- end
    -- if device.platform ~= "ios" and not cc.FileUtils:getInstance():isFileExist(path) then
    --     g_opendownload_small_packUI()
    --     return ccui.ImageView:create(path)
    -- end
    return ccui.ImageView:create(path)
end

--直接取加密的文件
function g_decodeByAes(name)
    if string.find(name,"%l") then
        local outName = cc.ZipUtils:EncryptStr(name,AESKEY)
        return outName
    end

    return name
end

function g_addArmatureFileInfo(csbPath)
    if NODECODE then
        return
    end
    csbPath = g_getdecode(csbPath)
    local plist = string.gsub(csbPath,".csb",".plist")
    local png = string.gsub(csbPath,".csb",".png")
    g_getdecode(plist)
    g_getdecode(png)
    manager:addArmatureFileInfo(csbPath)
end

function g_addArmatureFileInfos(png,plist,csbPath)
    if NODECODE then
        return
    end
    png = g_getdecode(png)
    plist = g_getdecode(plist)
    csbPath = g_getdecode(csbPath)
    manager:addArmatureFileInfo(png,plist,csbPath)
end

function g_checkHaveFileCreate(path)
    local pathToSave = cc.FileUtils:getInstance():getWritablePath()
    local dirPath = pathToSave
    local datas = string.split(path,"/")
    for i,v in ipairs(datas) do
        if i == 1 then
            dirPath = dirPath..v
        else
            dirPath = dirPath.."/"..v
        end
        if i ==#datas then
            break
        end
        if cc.FileUtils:getInstance():isFileExist(dirPath) then
        else
            cc.FileUtils:getInstance():createDirectory(dirPath)
        end
    end
end

function g_loadAllMap()
     if NODECODE then
        return
    end
    if ANDROIDNEWCODE then
        local  v =  g_duizhaobiao[path] 
        if v then
        elseif g_duizhaobiao["res/"..path] then
            v = g_duizhaobiao["res/"..path] 
        elseif g_duizhaobiao["src/"..path] then
            v = g_duizhaobiao["src/"..path]
        else
            print("未找到对应文件路径：",path)
            return
        end
        checkHaveFileCreate(v.now)
        if cc.FileUtils:getInstance():isFileExist(v.new) then
            cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,AllKEY,v.twoKey)
        end
    else
    for i,v in ipairs(g_duizhaobiao) do
        if v.isMapFile then
            g_checkHaveFileCreate(v.now)
            if cc.FileUtils:getInstance():isFileExist(v.new) then
                if (FAXINGNAME == "moya3" or FAXINGNAME == "moya4" or FAXINGNAME == "moya6" or FAXINGNAME == "obt2" ) and device.platform == "ios" then
                    cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,v.twoKey,"")
                else
                    cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,AllKEY,v.twoKey)
                end
                    return true
            end
        end
    end
end
end

function g_checkResNeedReplay(path)
    g_redis_file_path = g_redis_file_path or {}
    g_filed_duizhaobiao = g_filed_duizhaobiao or {}
    if g_redis_file_path[path] then
        return true
    end
    g_redis_file_path[path] = cc.FileUtils:getInstance():isFileExist(path)
    if g_redis_file_path[path] then
        return true
    end
    if NODECODE then
        return
    end
    -- if string.find(path,"maps/") then
    --     g_loadAllMap()
    --     return
    -- end
    if g_filed_duizhaobiao[path] then
        return
    end
    -- if string.find(path,"maps/") then
    --     g_loadAllMap()
    --     return
    -- end
    g_filed_duizhaobiao[path] = true
    if ANDROIDNEWCODE then
        local  v =  g_duizhaobiao[path] 
        if v then
        elseif g_duizhaobiao["res/"..path] then
            v = g_duizhaobiao["res/"..path] 
        elseif g_duizhaobiao["src/"..path] then
            v = g_duizhaobiao["src/"..path]
        else
            print("未找到对应文件路径：",path)
            return
        end
        checkHaveFileCreate(v.now)
        if cc.FileUtils:getInstance():isFileExist(v.new) then
            g_redis_file_path[v.now] = true
            cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,AllKEY,v.twoKey)
            return true
        end
    else
    for i,v in ipairs(g_duizhaobiao) do
        if string.find(v.now,path) then
            g_checkHaveFileCreate(v.now)
            if cc.FileUtils:getInstance():isFileExist(v.new) then
                g_redis_file_path[v.now] = true
                if (FAXINGNAME == "moya3" or FAXINGNAME == "moya4" or FAXINGNAME == "moya6" or FAXINGNAME == "obt2") and device.platform == "ios" then
                    cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,v.twoKey,"")
                else
                    cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,AllKEY,v.twoKey)
                end
                return true
            end
            return 
        end
    end
    end
    
end

function g_decode_duizhaobiao(path,now,new,twoKey)
     g_redis_file_path = g_redis_file_path or {}
    g_filed_duizhaobiao = g_filed_duizhaobiao or {}
    if g_redis_file_path[path] then
        return true
    end
    g_redis_file_path[path] = cc.FileUtils:getInstance():isFileExist(path)
    if g_redis_file_path[path] then
        return true
    end
    if NODECODE then
        return
    end
    -- if string.find(path,"maps/") then
    --     g_loadAllMap()
    --     return
    -- end
    if g_filed_duizhaobiao[path] then
        return
    end
    -- if string.find(path,"maps/") then
    --     g_loadAllMap()
    --     return
    -- end
    g_filed_duizhaobiao[path] = true
    g_checkHaveFileCreate(now)
    if cc.FileUtils:getInstance():isFileExist(new) then
        g_redis_file_path[now] = true
        if (FAXINGNAME == "moya3" or FAXINGNAME == "moya4" or FAXINGNAME == "moya6" or FAXINGNAME == "obt2") and device.platform == "ios" then
            cc.ZipUtils:DecryptStrFile(new,cc.FileUtils:getInstance():getWritablePath()..now,twoKey,"")
        else
            cc.ZipUtils:DecryptStrFile(new,cc.FileUtils:getInstance():getWritablePath()..now,AllKEY,twoKey)
        end
        return true
    end
    return 

end

function g_getUpdateResHttpInfo()
   if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")  then
        -- if g_tl_gamelevel_status == 'ONE' and device.platform == "android" then
        --     GameUserDefault.setString("loginArea","")
        -- end
        if GameUserDefault.getString("loginArea") == "eu" then
            CONNECT_IP_ADDRESS = LOGINARRA.EU.CONNECT_IP_ADDRESS
            CONNECT_IP_ADDRESS_D = LOGINARRA.EU.CONNECT_IP_ADDRESS_D
            sdk_ip_address = LOGINARRA.EU.sdk_ip_address
            console_ip_address = LOGINARRA.EU.console_ip_address
            console_ip_notice_address = LOGINARRA.EU.console_ip_notice_address
            CONNECT_HTTP_IP_ADDRESS = LOGINARRA.EU.CONNECT_HTTP_IP_ADDRESS
        elseif GameUserDefault.getString("loginArea") == "na" then
            CONNECT_IP_ADDRESS = LOGINARRA.NA.CONNECT_IP_ADDRESS
            CONNECT_IP_ADDRESS_D = LOGINARRA.NA.CONNECT_IP_ADDRESS_D
            sdk_ip_address = LOGINARRA.NA.sdk_ip_address
            console_ip_address = LOGINARRA.NA.console_ip_address
            console_ip_notice_address = LOGINARRA.NA.console_ip_notice_address
            CONNECT_HTTP_IP_ADDRESS = LOGINARRA.NA.CONNECT_HTTP_IP_ADDRESS
        end
    end

    local curVersion = g_getVersionId()--当地版本
    local bigVersion = g_getBigVersionId()--安装包版本


    local curVersion = g_versonByRemove or g_getVersionId()--当地版本
    local app = cc.Application:getInstance()
    local target = app:getTargetPlatform()
    local platform = ""
    if target == cc.PLATFORM_OS_WINDOWS then
        platform = "Android"
    elseif target == cc.PLATFORM_OS_ANDROID then
        platform = "Android"
    elseif target == cc.PLATFORM_OS_IPHONE or target == cc.PLATFORM_OS_IPAD then
        platform = "Ios"
    end
    local channel = "FeiLiu"
    local server = "GongCe170"
    local gamechannel = "10001"
    if device.platform == "ios" or device.platform == "android" then
        gamechannel = g_sdkChannelId or "heitao"
    end
    if FAXINGNAME == "xiao7" then
        gamechannel = 777
    end
    local chck = 0 --不管状态，走后台
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        chck = 1--强制不审核
        if g_tl_gamelevel_status == 'ONE' then
            chck = 2 --强制审核
        end
        if FAXINGNAME == "moya4" or FAXINGNAME == "moya6" then
            chck = 0
        end
    end
    -- local strHttp = "%s/def/login_ing.php?ion=%s&form=%s&nel=%s&gamechannel=%s&tion=%s"
    local endata = "{'ion':'%s','form':'%s','nel':'%s','gamechannel':'%s','tion':'%s','rad':'%s','chk':'%s'}"
    local newendata = string.format(endata,curVersion,platform,channel,gamechannel,IOS_CHECK_PACK_VERSION,math.random(1,10000),chck)
    endata = cc.ZipUtils:EncryptStr(newendata,"1234567890123456")
    local phpname = "login_ing.php"
    if FAXINGNAME == "shandian" then
        phpname = "res_mm.php"
    end
      if FAXINGNAME == "obt2" then
        phpname = "wudasdhbasdk.php"
    end
    endata = CONNECT_HTTP_IP_ADDRESS.."/def/"..phpname.."?admin="..endata
    -- local url = string.format(strHttp,tostring(console_ip_address), tostring(curVersion), tostring(platform), tostring(channel), tostring(gamechannel),tostring(IOS_CHECK_PACK_VERSION))
    if device.platform == "ios" then -- 优先走代理
        g_is_ios_check = true
    end
    release_print(endata)
    local func = function (id,response)
        print("endata",endata)
        -- dump(response)
        if response == "" then
            g_getUpdateResHttpInfo()
           return
        end
        g_getImeiID()
        response = string.gsub(response, "\\", "")
        local versionData = json.decode(response)
        if g_tl_gamelevel_status == 'ONE' and FAXINGNAME ~= "moya4" then
            print('g_tl_gamelevel_status = ', g_tl_gamelevel_status)
        end
        -- dump(versionData)
        print("versionData",versionData)
        g_versionData = versionData
        local result = versionData.res
        local update_program = versionData.up_program
        local update = versionData.up_gn
        local py = versionData.py  --1强制强更 2提示强更
        CONNECT_IP_ADDRESS = versionData.way
        g_is_ios_check = versionData.clear
        if g_is_ios_check ~= true then
            NODECODE = false
            g_parseduizhaobiao()
        end
        -- g_authentication = tonumber(versionData.honest)
        -- print('g_authentication', g_authentication)
        
        -- if device.platform == "android" or device.platform == "ios" then
        --     if sdk_getObbPath and sdk_getObbPath() then
        --     else
        --         g_openDlgWithName("UIUpdate")    
        --     end
        -- else
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
            if g_is_ios_check then
                g_language = 'en'
                g_openDlgWithName("UIUpdate")
            elseif FAXINGNAME == "moya" then
                g_language = 'en'
                GameUserDefault.setString("game_language",'en')
                GameUserDefault.setString("loginArea","na")
                g_openDlgWithName("UIUpdate")
            else
                if GameUserDefault.getString("game_language") ~= "" then
                    g_language = GameUserDefault.getString("game_language")
                    if GameUserDefault.getString("loginArea") == "" then
                        g_openDlgWithName("UILoginArea")
                    else
                        g_openDlgWithName("UIUpdate")
                    end
                else
                    g_language = device.language
                    g_openDlgWithName("UILoginLanguage")
                end
            end
        elseif FAXINGNAME == 'xmttw' or FAXINGNAME == "xmttw2" then
            if g_is_ios_check then
                g_language = 'th'
                g_openDlgWithName("UIUpdate")
            else
                if g_language ~= "th" then
                    g_language = "en"
                else
                    g_language =  device.language
                end
                g_openDlgWithName("UIUpdate")
            end
        else
            g_openDlgWithName("UIUpdate")
        end

    end
    --断线重连重置状态
    g_network_reconnet = nil
    if NetWorkManager and NetWorkManager._keepAliveHandler then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(NetWorkManager._keepAliveHandler)
        NetWorkManager._keepAliveHandler = nil
    end
    print("请求代理服务")
    if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")) and not NO_PRINT_LOG then
        --reportLuaException('HttpReport', endata)
    end
    g_requestHttpServer(endata,func)
end
function g_parseduizhaobiao( ... )
    if cc.FileUtils:getInstance():isFileExist("src/duizhaobiao") then
    else
        cc.FileUtils:getInstance():createDirectory(cc.FileUtils:getInstance():getWritablePath().."src")
        cc.ZipUtils:DecryptStrFile("src/"..YINGSHENAME,cc.FileUtils:getInstance():getWritablePath().."src/duizhaobiao",AllKEY,"")
    end
    g_duizhaobiao = cc.FileUtils:getInstance():getStringFromFile("src/duizhaobiao")
    if g_duizhaobiao ~= nil and g_duizhaobiao ~= "" then
        g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
    else
        g_duizhaobiao = {}
    end
    if ANDROIDNEWCODE then
        if not g_duizhaobiao["src/version"]  then
            cc.ZipUtils:DecryptStrFile("src/"..YINGSHENAME,cc.FileUtils:getInstance():getWritablePath().."src/duizhaobiao",AllKEY,"")
            g_duizhaobiao = cc.FileUtils:getInstance():getStringFromFile("src/duizhaobiao")
            g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
            if g_duizhaobiao ~= nil and g_duizhaobiao ~= "" then
                g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
            else
                g_duizhaobiao = {}
            end
        end
    else
    if #g_duizhaobiao == 0 then
        cc.ZipUtils:DecryptStrFile("src/"..YINGSHENAME,cc.FileUtils:getInstance():getWritablePath().."src/duizhaobiao",AllKEY,"")
        g_duizhaobiao = cc.FileUtils:getInstance():getStringFromFile("src/duizhaobiao")
        g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
        if g_duizhaobiao ~= nil and g_duizhaobiao ~= "" then
            g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
        else
            g_duizhaobiao = {}
        end

    end
end
end
function g_offlineGetUpdateResHttpInfo(callFunc)
    local curVersion = g_getVersionId()--当地版本
    local bigVersion = g_getBigVersionId()--安装包版本


    local curVersion = g_versonByRemove or g_getVersionId()--当地版本
    local app = cc.Application:getInstance()
    local target = app:getTargetPlatform()
    local platform = ""
    if target == cc.PLATFORM_OS_WINDOWS then
        platform = "Android"
    elseif target == cc.PLATFORM_OS_ANDROID then
        platform = "Android"
    elseif target == cc.PLATFORM_OS_IPHONE or target == cc.PLATFORM_OS_IPAD then
        platform = "Ios"
    end
    local channel = "FeiLiu"
    local server = "GongCe170"
    local gamechannel = "10001"
    if device.platform == "ios" or device.platform == "android" then
        gamechannel = g_sdkChannelId or "heitao"
    end
    if FAXINGNAME == "xiao7" then
        gamechannel = 777
    end
    -- local strHttp = "%s/def/login_ing.php?ion=%s&form=%s&nel=%s&gamechannel=%s&tion=%s"
    local endata = "{'ion':'%s','form':'%s','nel':'%s','gamechannel':'%s','tion':'%s','rad':'%s'}"
    local newendata = string.format(endata,curVersion,platform,channel,gamechannel,IOS_CHECK_PACK_VERSION,math.random(1,10000))
    endata = cc.ZipUtils:EncryptStr(newendata,"1234567890123456")
    local phpname = "login_ing.php"
    if FAXINGNAME == "shandian" then
        phpname = "res_mm.php"
    end
    endata = CONNECT_HTTP_IP_ADDRESS.."/def/"..phpname.."?admin="..endata
    -- local url = string.format(strHttp,tostring(console_ip_address), tostring(curVersion), tostring(platform), tostring(channel), tostring(gamechannel),tostring(IOS_CHECK_PACK_VERSION))
    dump("REGENGX ")
    release_print(endata)
    local func = function (id,response)
        print("endata",endata)
        dump(response)
        if response == "" then
            g_offlineGetUpdateResHttpInfo(callFunc)
            return
        end
        response = string.gsub(response, "\\", "")
        local versionData = json.decode(response)
        dump(versionData)
        print("versionData",versionData)
        local update_packages = versionData.up_packages
        local downFiles = {}
        if update_packages and versionData.up_gn then
            for k,v in pairs(update_packages) do
                local version = v.ion
                local url_update = v.url
                local md5_update = v.md5
                local size = v.size
                local versionFile = v.url_ion
                local lastVersion = v.ion_s
                table.insert(downFiles, {url = url_update, md5 = md5_update, versionFile = versionFile, lastVersion = lastVersion, fileSize = size})
            end
        end
        for k,v in pairs(downFiles) do
            local url = v.url
            local versionFile = v.versionFile
            local lastVersion = v.lastVersion
            if curVersion == lastVersion  then
                callFunc(true)
                return 
            end
        end
        callFunc(false)
    end
    g_requestHttpServer(endata,func)
end

-- function g_enterGame()
--     g_requireByDecode "utils.init"
--     reloadAllSrc()
--     initCacheFile()
    
--     NetWorkResponse = g_requireByDecode("src.pro.NetWorkResponse")
--     NetWorkManager = g_requireByDecode("src.net.NetWorkManager")
--     NetWorkManager.sharedInstance()

--     NetWorkResponse.init()
--     initLocalDatasTab()
--     AudioUtils.init()
--     GameUserDefault.init()
--     if device.platform == "android" or device.platform == "ios" then
--     else
--         NetWorkManager.connect(CONNECT_IP_ADDRESS)
--     end
    
--     g_closeDlgWithName("UIUpdate")
--     g_closeDlgWithName("UILoadResouse")
--     g_openDlgWithName("UILogin")
-- end

function g_requestURlRecharge()
    if device.platform == "android" and FAXINGNAME == "shandian" then
        local reader = activity_pb.MSG_ACTIVITY_SAFETYPAYMENT_REQ()
        reader.channel = PACKAGE_NAME or "xywpxjlzhbb.kkrr"
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SAFETYPAYMENT_REQ, reader)
    end
end


function g_rectTuoCircle(pos,cirPos,a,b)
    local x = pos.x - cirPos.x
    local y = pos.y - cirPos.y
    if ((x*x) /(a*a)+(y*y)/(b*b))<=1 then
        return true
    end
end


function g_getRandomDropReward(dropId)
    -- local dropTabs = g_tabSrc("TAB_Drop")
    -- local datas = {}

    -- local weights = {}
    -- local drapGroup = {}
    -- local NeedCard = {}
    -- for i,v in ipairs(dropTabs) do
    --     if v.DropID == dropId and UserDataCache.playinfo.mylevelId >= v.NeedLevel then
    --         weights[v.DropGroup] = weights[v.DropGroup] or 0
    --         if v.DropType == 2 then
    --             weights[v.DropGroup] = weights[v.DropGroup] + v.Weight
    --             NeedCard[v.DropGroup] = v.NeedCard
    --         else
    --             weights[v.DropGroup] = 10000
    --             NeedCard[v.DropGroup] = v.NeedCard
    --         end
    --         drapGroup[v.DropGroup] = drapGroup[v.DropGroup] or {}
    --         v.nowWeight = weights[v.DropGroup] + v.Weight
    --         table.insert(drapGroup[v.DropGroup],v)
    --     end
    -- end

    -- for k,v in pairs(weights) do
    --     local randGroup = math.random(1,v)
    --     for i,m in pairs(drapGroup[k]) do
    --         if m.DropType == 1 then
    --             if math.random(1,v) <= m.Weight then
    --                 local reward = {configid = m.ItemID,itemNum = math.random(m.Min,m.Max)}
    --                 table.insert(datas,reward)
    --                 if reward.itemNum < NeedCard[k] then
    --                     local cardTable = table.clone(drapGroup[k])
    --                     table.remove( cardTable,i)
    --                     if reward.itemNum < NeedCard[k] then
    --                         local cardTable = table.clone(drapGroup[k])
    --                         table.remove( cardTable,i)
    --                         datas =  g_randomCardNum(cardTable,NeedCard[k]-reward.itemNum,datas)
    --                     end
    --                 end
    --             end
    --         elseif m.DropType == 2 then
    --             if randGroup <= m.nowWeight  then
    --                 local reward = {configid = m.ItemID,itemNum = math.random(m.Min,m.Max)}   
    --                 table.insert(datas,reward)
    --                 if reward.itemNum < NeedCard[k] then
    --                     local cardTable = table.clone(drapGroup[k])
    --                     table.remove( cardTable,i)
    --                     datas =  g_randomCardNum(cardTable,NeedCard[k]-reward.itemNum,datas)
                           
    --                 end
    --                 break
    --             end
    --         end
    --     end
    -- end

    --     local function generateIndex( ty )
    --         assert(type(ty) == "number")
    --         return ty * 1000000  
    --     end
    --     -- 合并
    --     local temp = {}
    --     local tempx = {}
    --     local pos = 0
    --     for i, v in ipairs(datas) do
    --         local index = generateIndex( v.configid )
    --         local p = temp[index]
    --         if p then
    --             local re = tempx[p]
    --             re.itemNum = re.itemNum + v.itemNum
    --         else
    --             table.insert(tempx,{configid = v.configid,itemNum = v.itemNum})
    --             pos = pos + 1
    --             temp[index] = pos
    --         end
    --     end
    -- if #tempx == 0 then
    --     return datas
    -- end
    -- return tempx
end

function g_randomCardNum(cardData,num,data)
    for t,p in pairs(cardData) do
        for x,y in ipairs(data) do
            repeat
                if p.ItemID ~= y.configid then
                    local reward2
                    if p.Min > num then
                         reward2 = {configid = p.ItemID,itemNum =num }
                    else
                         reward2 = {configid = p.ItemID,itemNum = math.random(p.Min, num) }
                    end
                    table.insert(data,reward2)
                    if reward2.itemNum < num then
                        local cardTable2 = table.clone(cardData)
                        table.remove( cardTable2,t) 
                        return g_randomCardNum(cardTable2,num  - reward2.itemNum,data )
                    else
                        return  data  
                    end
                    break
                end  
            until true  
            break
        end
        break
    end  
end    

function g_getRandomSlugSecondary()
    local dropTabs = g_tabSrc("TAB_SlugSecondary")
    local datas = {}

    local weights = {}
    local drapGroup = {}
    for i,v in ipairs(dropTabs) do
        weights[v.Group] = weights[v.Group] or 0
        weights[v.Group] = weights[v.Group] + v.Weight
        drapGroup[v.Group] = drapGroup[v.Group] or {}
        v.nowWeight = weights[v.Group] + v.Weight
        table.insert(drapGroup[v.Group],v)   
    end

    for k,v in pairs(weights) do
        local randGroup = math.random(1,v)
            local ranAtt = math.random(1,#drapGroup[k])
            datas = table.clone(drapGroup[k][ranAtt].u_Att)
            return datas
    end
    return datas
end


function g_subNumLastNum(num,count,floatNum)
    local strs = {}
    local strs2 = {}
    local len = string.utf8len(num)
    for i=1,len - count do
        local value = string.sub(num,i,i)
        if tonumber(value) then
            table.insert(strs,value)
        end
    end

    for i=len - count+1 ,len do
        local value = string.sub(num,i,i)
        if tonumber(value) then
            table.insert(strs2,value)
        end
    end

    local str = ""
    for i,v in ipairs(strs) do
        str = str..v
    end
    local floatStr = ""

    for i,v in ipairs(strs2) do
         floatStr = floatStr..v
    end
    floatStr = floatStr..floatNum
    return tonumber(str),tonumber(floatStr)
end

function g_changeUnit(intNum,unit,floatNum)
    if unit == 0 then
        unit = unit + 1
        local Figure = g_tab("TAB_Unit",unit,"Figure")
        local UnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        if string.utf8len(intNum) >= Figure then
            local newNum,newFloat = g_subNumLastNum(intNum,UnitNum-1,floatNum)
            return newNum,unit,newFloat
        end

        return intNum,unit - 1,floatNum
    else
        local nowFigure = g_tab("TAB_Unit",unit,"Figure")
        local nowUnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        unit = unit + 1
        local Figure = g_tab("TAB_Unit",unit,"Figure")
        local UnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        if string.utf8len(intNum) > 3 then
            local newNum,newFloat = g_subNumLastNum(intNum,3,floatNum)
            return newNum,unit,newFloat
        end
        return intNum,unit-1,floatNum
    end

end

function g_getLvParm(lv)
    local parm = g_tab("TAB_GlobleValue",6,"f_Value")
    local lvParm = 1.5
    local unit = 0

 -- 7481.8276426796     0
 -- 7481.8276426792
 -- lv----------------  23
 -- 11.741464019        1
 -- 11222.741464019

    for i=1,lv do
        if i == 1 then
            lvParm = lvParm
        else
            lvParm = lvParm*parm
        end
        local intNum = string.split(lvParm,".")[1]
        local floatNum = string.split(lvParm,".")[2] or 0
        lvParm ,unit,floatNum = g_changeUnit(intNum,unit,floatNum)
        lvParm = tonumber(lvParm.."."..floatNum)
    end
    return lvParm,unit
end

--变成单位最高的数
function g_changeUnitForNum(num,unit)
    local intNum = string.split(num,".")[1]
    local floatNum = string.split(num,".")[2] or 0
    if unit == 0 then
        unit = unit + 1
        local Figure = g_tab("TAB_Unit",unit,"Figure")
        local UnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        if string.utf8len(intNum) >= Figure then
            local newNum,newFloat = g_subNumLastNum(intNum,UnitNum-1,floatNum)
            return g_changeUnitForNum(newNum.."."..newFloat,unit)
        end

       return num,unit-1
    else
        local nowFigure = g_tab("TAB_Unit",unit,"Figure")
        local nowUnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        unit = unit + 1
        local Figure = g_tab("TAB_Unit",unit,"Figure")
        local UnitNum = g_tab("TAB_Unit",unit,"UnitNum")
        if string.utf8len(intNum) > 3 then
            local newNum,newFloat = g_subNumLastNum(intNum,3,floatNum)
            return g_changeUnitForNum(newNum.."."..newFloat,unit)
        end
        return num,unit-1
    end
end

--变成指定单位的数
function g_changeUnitForNumByUnit(num,unit,changeUnit)
    if changeUnit > unit then
        local x = math.pow(1000,(changeUnit - unit))
        return num / x
    elseif changeUnit == unit then
        return num
    else
        local x = math.pow(1000,(unit - changeUnit))
        return num * x
    end
end

function g_unitNumToNum(num,unit)
    return num * math.pow(10,g_tab("TAB_Unit",unit,"UnitNum"))
end

--单位减
function g_unintNumSub(num1,unit1,num2,unit2)
    if unit1 == unit2 then
        return num1 - num2 , unit1
    elseif unit1>unit2 then
        -- return num1-num2/((unit1 - unit2)*1000) , unit1
        local num = g_changeUnitForNumByUnit(num2,unit2,unit1)
        return num1 - num , unit1
    else --
        return 0 ,0
    end
end
--单位加
function g_unintNumAdd(num1,unit1,num2,unit2)
    if unit1 == unit2 then
        return num1 - num2 , unit1
    else
        return num1 + num2/((unit1 - unit2)*1000) , unit1
    end
end

function g_enterGameAfterConnect(isHaveConnect)
    if isHaveConnect then
        -- if device.platform == "windows" then
        -- else
        --     g_loginUser()
        -- end

        g_loginUser()
        g_server_connect = true
        g_openDlgWithName("MapRoad",DlgManager._bg)
        g_openDlgWithName("UIMainHome")
        g_openDlgWithName("UIMainHomeTitle")
    else
        g_server_connect = false
        g_openDlgWithName("MapRoad",DlgManager._bg)
        g_openDlgWithName("UIMainHome")
        g_openDlgWithName("UIMainHomeTitle")
    end
    g_closeDlgWithName("UILoading")
end


function g_loginUser()
    local reader = login_pb.MSG_LOGIN_ACCOUNT_REQ()
    local st = math.random(1,100000)
    reader.account = tostring(st)
    reader.passwd = tostring(st)
    reader.version = g_getVersionId()
    print("登录发送")
    printLog(reader)
    NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_ACCOUNT_REQ,reader)
end

function g_checkLearnBfoFinish()
    if g_learn_id == 1013 then
        return g_checkLearnTaskEnd(nil, 1016)
    end
end


function g_checkLearnTaskEnd(isEnd, _learn_id)
    if g_isNotShowGuide then
        return
    end

    if GAME_NAME == "xiyou" then
        return
    end
    
    local _g_learn_id = g_learn_id
    if _learn_id then
        _g_learn_id = _learn_id
    end
    if FightCache and FightCache.battleData and FightCache.battleData[1001] then
        print("0000000000000000000000000000000000000")
        return 
    end

    local taskEnd = false
    local guildData = g_tab("TAB_Guide",_g_learn_id)
    -- if g_player and  g_player.lv >50 then
    --     _g_learn_id = nil
    -- end    
    -- dump(guildData)
    if not guildData then
        return
    end
    if _g_learn_id and  _g_learn_id == 9999 then
        return
    end
    if g_actors_jump_learn == 1 then
        local locdata = GameUserDefault.getString('actors_jump_learn'..g_player.id)
        if locdata == 'true' then
            return
        elseif locdata == nil or locdata == '' then
            if g_player.levelid and g_player.levelid < 1 then
                g_openDlgWithName("UISureAgain", nil, nil, nil, true):setData(string.format(g_getStrById(2984), g_actors_maxlv), 
                    function()
                        GameUserDefault.setString('actors_jump_learn'..g_player.id, 'true')
                    end, nil, nil, nil, 
                    function()
                        g_actors_jump_learn = 2
                        g_checkLearnTaskEnd(isEnd, _learn_id)
                    end
                )
                return
            end
        end
    end
    -- dump(guildData)
    if guildData.Type == 1 then -- 打开界面\
        if isEnd then
            taskEnd = true
            print("mmpppppp ")
        end
        
        if #guildData.u_TypeParameter ~= 0 and  ( g_manager:find(guildData.u_TypeParameter[1][1]) or g_manager:findMore(guildData.u_TypeParameter[1][1],GameConst.FIGHT_TYPE_1001) or
        g_manager:findMore(guildData.u_TypeParameter[1][1],GameConst.FIGHT_TYPE_2000) or g_manager:findMore(guildData.u_TypeParameter[1][1],GameConst.FIGHT_TYPE_3000) ) then
            taskEnd = true
        end
    elseif guildData.Type == 2 then -- 开始战斗
        taskEnd = isEnd
    elseif guildData.Type == 3 then -- 获得物品
        if HeroCache.getHeroInfoByConfigid(guildData.u_TypeParameter[1][1]) then
            taskEnd = true
        end
    elseif guildData.Type == 4 then
        if isEnd then
            taskEnd = true
        end 
        if #guildData.u_TypeParameter ~= 0 and not g_manager:find(guildData.u_TypeParameter[1][1]) then
            taskEnd = true
        end  
    elseif  guildData.Type == 5 then
        taskEnd = isEnd
        dump(taskEnd)
    elseif guildData.Type == 6 then
        
        if ItemCache.getItemCount(guildData.u_TypeParameter[1][1]) >=guildData.u_TypeParameter[1][2]  then
            taskEnd = true
        end
    elseif guildData.Type == 10 then
        for i, v in ipairs(HeroCache.heroInfo) do
            print("=========================",v.configid,guildData.u_TypeParameter[1][1])
            if v.configid == guildData.u_TypeParameter[1][1] then
                taskEnd = true
                break
            end
        end
    elseif guildData.Type == 7 then --
        for i, v in ipairs(HeroCache.heroInfo) do
            if v.configid == guildData.u_TypeParameter[1][1] then
                if v.lv >= guildData.u_TypeParameter[1][2] then
                    taskEnd = true
                    break
                end
            end
        end
    elseif guildData.Type == 8 then --
        if isEnd then
            taskEnd = true
        else
            for i, v in ipairs(HeroCache.heroInfo) do
                if v.configid == guildData.u_TypeParameter[1][1] then
                    for i,v in ipairs(v.equip_hole) do
                        if v ~= 0 then
                            taskEnd = true
                            break
                        end
                    end
                    -- if #v.equip_hole >0 then
                    --     taskEnd = true
                    --     break
                    -- end
                end
            end   
        end
        
    elseif guildData.Type == 9 then -- 
        if isEnd then
            taskEnd = true
        else
            -- if ItemCache.getItemCount(guildData.u_TypeParameter[1][1]) >=guildData.u_TypeParameter[1][2] then
            --     taskEnd = true
            -- end 
        end
        
    elseif guildData.Type == 11 then -- 
        -- for i, v in ipairs(guildData.u_TypeParameter[1]) do
            
            if ItemCache.getItemCount(guildData.u_TypeParameter[1][1]) >=1 then
                
                taskEnd = true
                -- break
            end
        -- end    
    elseif  guildData.Type == 12 then
        taskEnd = isEnd
        print("=============================",isEnd,taskEnd,g_learn_id)
     elseif  guildData.Type == 13 then
        -- taskEnd = g_isReader   
        -- if not g_manager:find("UIGuide") then
        --     -- taskEnd = true
        -- end   
        -- if not g_manager:find("UIGuide") and not FightCache.battleData[1001]  and g_player.lv == guildData.u_Factor[1] then
        --     g_openDlgWithName("UIGuide",DlgManager._tips)
        -- end    
    end
       
    if taskEnd then
        if guildData.u_Factor  then
            if #guildData.u_Other ~= 0   then
                print("guildData.s_Other",guildData.u_Other[1])
                local func, msg = loadstring(guildData.u_Other[1],'"'..guildData.u_Other[2]..'"')
                if func then
                    func()
                end
            end
            if  g_tab("TAB_Guide",_g_learn_id,"Operate") == 3 then
                g_closeDlgWithName("UIGuildTask")
            end  
            g_learn_id =   guildData.JumpId 
            
            local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
            reader.guidid2 = g_main_task_id
            reader.guidid = g_learn_id
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
            -- g_manager:cleanAll()
            
            g_is_guide_task = false
            if guildData.u_Factor[1] ~= g_tab("TAB_Guide",_g_learn_id).u_Factor[1] and #guildData.u_Factor == 1 then
                g_closeDlgWithName("UIGuildTask")
            end
            if #guildData.u_Factor == 3 then
            end
            g_closeDlgWithName("UIGuide")
            -- if g_manager:findMore("UILine",guildData.Fight) and guildData.Operate == 3 then
            --     if g_manager:find("UILose") or g_manager:find("UIWin")  then
            --         g_closeMoreDlgWithName("UILine",guildData.Fight)
            --     end
            -- else
                if guildData.u_Reward[1] and #guildData.u_Reward[1] ~= 0  then
                    g_closeDlgWithName("UIGuildTask")
                    local reader = player_pb.MSG_PLAYER_GETGUIDIDREWARD_REQ()
                    dump(guildData.JumpId-1)
                    reader.guidid = guildData.JumpId-1 
                    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETGUIDIDREWARD_REQ,reader)
                    g_checkNeedGuildTask()
                else
                    g_checkNeedGuildTask()    
                end
                
            -- end
            
            return true
        end
        
    end

end


function g_checkNeedGuildTask( ... )
    -- g_learn_id = tonumber(cc.UserDefault:getInstance():getStringForKey(g_player.id.."g_learn_id")) or 9999
      -- if g_manager:find("UIGuildTask") then
      --       --print(g_manager:find("UIGuildTask") )
      --       g_closeDlgWithName("UIGuildTask")
      --       -- g_manager:find("UIGuildTask"):closeUI()
      --   end    

    if g_isNotShowGuide then
        return
    end

    if GAME_NAME == "xiyou" then
        return
    end
    
    if g_is_ios_check then
        return
    end

    if FightCache and FightCache.battleData and next(FightCache.battleData) then
        return 
    end
    if not g_learn_id then
        return
    end
    local guildData = g_tab("TAB_Guide",g_learn_id)
    if g_jumpLv and g_jumpLv == g_player.lv then
        return
    end
    if g_actors_jump_learn == 1 then
        local locdata = GameUserDefault.getString('actors_jump_learn'..g_player.id)
        if locdata == 'true' then
            return
        elseif locdata == nil or locdata == '' then
            if g_player.levelid and g_player.levelid < 1 then
                g_openDlgWithName("UISureAgain", nil, nil, nil, true):setData(string.format(g_getStrById(2984), g_actors_maxlv), 
                    function()
                        GameUserDefault.setString('actors_jump_learn'..g_player.id, 'true')
                    end, nil, nil, nil, 
                    function()
                        g_actors_jump_learn = 2
                        g_checkNeedGuildTask()
                    end
                )
                return
            end
        end
    end
    if g_learn_id == 1016 then --幻境迷宫引导上阵提前完成
        if next(MazeCache.MazeData) and MazeCache.MazeData.herolist and  next(MazeCache.MazeData.herolist) then
            g_learn_id = 1019
            g_checkNeedGuildTask()
            return 
        end
    end
    if g_learn_id == 1024 then --美人提前领奖
        if HeartenCache.daily_awarded == 1 then
            g_learn_id = 1025
            g_checkNeedGuildTask()
            return 
        end
    end
    print("==============================",g_learn_id)
    local isGuide = false 
    if guildData and  #guildData.u_Factor == 3 and ((g_player.lv == guildData.u_Factor[1] and g_player.worldLv >= guildData.u_Factor[2]) or g_player.lv == guildData.u_Factor[3]) then
        isGuide = true
    elseif  guildData and  #guildData.u_Factor == 1 and g_player.lv == guildData.u_Factor[1]   then
        isGuide = true
    end    
    if guildData and guildData.u_Jump and #guildData.u_Jump ~= 0 and guildData.u_Factor and isGuide then
        if not g_manager:find(guildData.u_Jump[1]) then
            g_learn_id = guildData.u_Jump[2]
            for i,v in pairs(table.clone(g_manager.uiTables)) do
                if i == 'UICityActivity' or i == "UIMainHomeTitle" or i == "UIGuildTask"  or i == "UIMainHome" or i == "UIMainHomeChat" or i=="UIReward"  then
                else    
                    g_closeDlgWithName(i)     
                end
                
            end  
            g_openDlgWithName("UICity",DlgManager._view)
            g_checkNeedGuildTask()
            return 
        end
    else
        if guildData and guildData.u_Factor and  isGuide and #guildData.u_Open ~= 0 then
            for i,v in ipairs(guildData.u_Open) do
                if v[1] and not g_manager:find(v[1]) and v[1] ~= "UIObtain" then
                    for i,v in pairs(table.clone(g_manager.uiTables)) do
                        if i == 'UICityActivity' or i == "UIMainHomeTitle" or i == "UIGuildTask"  or i == "UIMainHome" or i == "UIMainHomeChat"  or i == "UIGuide"  then
                        else
                           
                        end
                        
                    end 
                    
                    if guildData.activity == 1 then
                       
                       if  guildData.u_InitialScript[1] then
                            local func, msg = loadstring(string.format( guildData.u_InitialScript[1],'"'..guildData.u_InitialScript[2]..'"' ))
                            if func then
                                func()
                            end
                        end   
                       
                     else   
                        g_openDlgWithName(v[1],v[2]) 
                            
                     end

                end
             end
        end
        
    end     

    if not guildData or g_learn_id == 99999 then
        if  g_manager:find("UIGuildTask") then
            g_manager:find("UIGuildTask"):hide()
            g_closeDlgWithName("UIGuildTask",DlgManager._tips)
        end
        return
    end

    if guildData.FactorLv == 1 then 
        local isGuide = false 
        if #guildData.u_Factor == 3 and ((g_player.lv == guildData.u_Factor[1] and g_player.worldLv >= guildData.u_Factor[2]) or g_player.lv == guildData.u_Factor[3]) then
            isGuide = true
        elseif  #guildData.u_Factor == 1 and g_player.lv == guildData.u_Factor[1]   then
            isGuide = true
        end    
        if isGuide  then
            if g_checkLearnTaskEnd() then
            else
                print("==============================",g_learn_id)

                if  g_manager:find("UIHangUp")   then
                    g_closeDlgWithName("UIGuildTask")
                    return 
                end   
                if  guildData.activity == 1  then
                    g_closeDlgWithName("UILevelUp")
                end   
                g_is_guide_task = true
                dump(guildData.u_InitialScript)
                print("======================================-----------------------",guildData.JumpId)
                if  guildData.u_InitialScript[1] then
                    local func, msg = loadstring(string.format( guildData.u_InitialScript[1],'"'..guildData.u_InitialScript[2]..'"' ))
                    if func then
                        func()
                    end
                end    
               
                    dump(guildData)
                    if  guildData.Operate ~=2 then
                        local openData  = {}
                        dump(guildData.u_Open)
                        for i,v in ipairs(guildData.u_Open) do
                            if  v[1] then
                                table.insert( openData, v[1])
                            end    
                        end
                        table.insert( openData, "UIMainHomeTitle")
                        table.insert( openData, "UIMainHomeChat")
                        table.insert( openData, "UICityActivity")
                        table.insert( openData, "UIMainHome")
                        table.insert( openData,"UIGuildTask" )
                        table.insert( openData,"UIGuide" )
                        table.insert( openData,"UIGuideFirst" )
                       
                        dump(guildData.u_PageOpen)
                        for i_,v_ in ipairs(guildData.u_PageOpen) do
                            table.insert( openData, v_)
                        end
                        if guildData.u_ExecuteScript[1] == "UIMainHome" then
                            g_manager:find("UIMainHome"):setBtnStage(guildData.u_ExecuteScript[2])
                        end
                        if guildData.u_ExecuteScript[1] == "UIMainHome" and guildData.u_ExecuteScript[2] == "Button_btn_func6" then
                            table.removebyvalue( openData,"UICity")
                        else    
                            table.insert( openData,"UICity")
                        end
                        for i_,v_ in pairs(table.clone(g_manager.uiTables)) do
                            if table.indexOf(openData,i_) then
                                if  i_ == "UICity" and not g_manager:find("UICity") then
                                    g_openDlgWithName("UICity",DlgManager._view)
                                end
                            else
                                g_closeDlgWithName(i_)
                                
                            end 
                        end 
                        g_closeMoreDlgWithName("UILine",0)
                        if guildData.Fight == 0 then
                            for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
                                -- if v.id == GameConst.FIGHT_TYPE_1001 then
                                -- else
                                    -- if g_manager:findMore("UILine",v.id) then
                                    --     g_closeMoreDlgWithName("UILine",v.id)
                                    -- end
                                    -- if g_manager:findMore("UIWin",v.id) then
                                    --     g_closeMoreDlgWithName("UIWin",v.id)
                                    -- end
                                    -- if g_manager:findMore("UILose",v.id) then
                                    --     g_closeMoreDlgWithName("UILose",v.id)
                                    -- end
                                -- end
                            end
                        end
                        --  这里为啥是5792421  因为这是Admin随手写的  我也不知道他为啥这么写-，-
                        if g_manager:findMore("UITipsItem",5792421) then
                            g_closeMoreDlgWithName("UITipsItem",5792421)
                        end
                        
                    end
                    
                    
                -- end     
                 
                if guildData.Operate ==2   then
                    g_closeDlgWithName("UIGuildTask")
                    -- if g_manager:find("UIReward") or g_manager:find("UIObtain") or g_manager:find("UIHangUp")  then
                        
                    -- else
                        g_closeDlgWithName("UITipsItem")
                        g_openDlgWithName("UIGuide",DlgManager._study)
                    -- end
                else
                    if g_manager:find("UIGuildTask") then
                        g_manager:find("UIGuildTask"):drawLearnUI()
                    else
                        if  not g_manager:find("UIGuide") then
                            g_openDlgWithName("UIGuildTask",DlgManager._study)
                        end
                    end    
                end
            end
        elseif  g_player.lv > guildData.u_Factor[1] and #guildData.u_Factor == 1  then
            
            -- g_checkLearnTaskEnd()
            for k,v in ipairs(g_tabSrc("TAB_Guide")) do
                if g_player.lv  == v.u_Factor[1] then
                    g_learn_id = v.JumpId 
                     local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
                    reader.guidid2 = 0
                    reader.guidid = g_learn_id
                    g_checkNeedGuildTask() 
                    break
                 end   
            end
        elseif g_player.lv < guildData.u_Factor[1] then
            g_closeDlgWithName("UIGuildTask")  
           
        end
    elseif guildData.FactorLv == 2 then --  战斗
        local leaveMonster = 0
        
        if g_player.lv == guildData.u_Factor[1] and leaveMonster == guildData.u_Factor[2] then
            if g_checkLearnTaskEnd() then
            else
                -- DlgManager:cleanUp(DlgManager._window)
                local func, msg = loadstring(guildData.s_InitialScript)
                if func then
                    func()
                end
                if g_manager:find("UIGuildTask") then
                    g_manager:find("UIGuildTask"):drawLearnUI()
                else
                    g_openDlgWithName("UIGuildTask",DlgManager._study)
                end
                
                if guildData.u_Dialogue ~= "" then
                    g_openDlgWithName("UIGuideDialogue",DlgManager._study)
                end
            end
        end

    end
    print("--------------------------------------------------------")
end

function g_checkGuildMoveHeroOK(index)
    local ui = g_manager:find("UIGuildTask")
    if not ui then
        return true
    end
    if not ui.drawUINodes[2] then
        return true
    end
    if ui.drawUINodes[2].index == index then
        return true
    end

    local lock = g_tab("TAB_Guide",g_learn_id,"Locked") 
    if lock == 0 then
        return true
    end
end

function g_checkFuncOpenLevel(id,needTips)
    local Level = g_tab("TAB_OpenFunction",id,"OpenValue")
    if g_player.lv >= Level then 
        return true
    else
        if needTips then
            g_openTips(string.format(g_getStrById(79),Level))
        end
    end
end


function g_guildtaskreDrawFinder()
    if g_manager:find("UIGuildTask") then
        g_manager:find("UIGuildTask"):drawLearnUI()
    end
end

--看视频  
--父界面名、回调函数名
function g_lookVideo(parentName,callBackName)
    print("parentName",parentName,callBackName)
    if device.platform == "windows" then
        g_lookVideoCallBack(parentName,callBackName)
        return
    end
    --调用ios 或者 安卓的 函数
    g_lookVideoCallBack(parentName,callBackName)
end

--看视频成功之后回调
function g_lookVideoCallBack(parentName,callBackName)
    local str = "g_manager:find('" .. parentName ..  "'):"..callBackName.."()"
    loadstring(str)()
end

function g_redPoint(node,name)
    local redPoint = display.newNode()
    local imageview  =  ccui.ImageView:create("res/icon/UIMain/push_tips.png");
    redPoint:addChild(imageview)
    redPoint:setName(name)
    if name == "taskRedPoint" or name == "achieveRedPoint" then
        redPoint:setPosition(node:getContentSize().width/8 *7,node:getContentSize().height/8 *7)
    else
        redPoint:setPosition(node:getContentSize().width/4 *3,node:getContentSize().height/4 *3)
    end    
    node:addChild(redPoint)
end


function g_requestHttpServer(url,responseFunc,Decrypt,rType)
    -- local func = function (id,response)
    --     print(response.."31321")
    -- end
    if Decrypt == nil then
        Decrypt = true
    end
    g_requstReponse(url,responseFunc,Decrypt,rType)
end


function g_requstReponse(url,responseFunc,Decrypt,rType)
    -- if g_is_ios_check then
    --     local strs = string.split(CONNECT_IP_ADDRESS_D,"://")
    --     local ip = strs[2]
    --     print("g_requstReponse ip:",ip)
    --     g_socket = cc.net.SocketTCP.new(ip, CONNECT_PPORTR_ADDRESS_D, false) -- wai 发布
    --     g_socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECTED,       g_onHttpConnected)
    --     g_socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSE,           g_onHttpClose)
    --     g_socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSED,          g_onHttpClosed)
    --     g_socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECT_FAILURE, g_onConnectHttpFailed)
    --     g_socket:addEventListener(cc.net.SocketTCP.EVENT_DATA,            g_onHttpData)
    --     g_socket:connect()
    --     g_socket.url = url
    --     g_socket.Decrypt = Decrypt
    --     g_socket.responseFunc = responseFunc


    -- else
        local m_http = GameHttp:create(url, rType, function(returnType, response)
            if returnType then
                -- if string.find(response,"success") then
                    if Decrypt then
                        response = cc.ZipUtils:DecryptStr(response,"1234567890123456")
                    end
                    print("--response--1",response)
                    responseFunc(99,response)
                -- else
                --      print("后台失败")
                -- end     
            else
                g_requstReponse(url,responseFunc,Decrypt,rType)
            end
        end)
    -- end

end
function g_requstReponse2(url,responseFunc)
    local strs = string.split(CONNECT_IP_ADDRESS,"://")
    local ip = console_ip_notice_address
    print("ip",ip)
    g_socket = cc.net.SocketTCP.new(ip, 10003, false) -- wai 发布
    g_socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECTED,       g_onHttpConnected)
    g_socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSE,           g_onHttpClose)
    g_socket:addEventListener(cc.net.SocketTCP.EVENT_CLOSED,          g_onHttpClosed)
    g_socket:addEventListener(cc.net.SocketTCP.EVENT_CONNECT_FAILURE, g_onConnectHttpFailed)
    g_socket:addEventListener(cc.net.SocketTCP.EVENT_DATA,            g_onHttpData)
    g_socket:connect()
    g_socket.url = url
    g_socket.responseFunc = responseFunc
end


function g_onHttpClose()
    print("http 链接关闭")
end
function g_onHttpClosed()
    print("http 链接关闭d")
end
function g_onConnectHttpFailed()
    print('http 链接失败')  
end

function g_parsePackets(byteString)
    local PACKET_FLAGS_LEN = 0
    local PACKET_PAYLOAD_LEN = 4
    local PACKET_MESSAGE_ID_LEN = 2
    local PACKET_HEADER_LEN = (PACKET_FLAGS_LEN + PACKET_PAYLOAD_LEN + PACKET_MESSAGE_ID_LEN)
    g_buf = g_buf or cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
    local msgs = {}
    print("-----------------getMsg",byteString)
    g_buf:setPos(g_buf:getLen() + 1)
    g_buf:writeStringBytes(byteString)
    g_buf:setPos(1)
    -- local flags = nil
    local payloadLen = 0
    local messageId = 0
    -- print("-------协议长度为 1：",g_buf:getAvailable())
    -- if g_buf:getAvailable() >= 2048 then
        print("-------协议长度为",g_buf:getAvailable())
    -- end
    print("---------")

    while g_buf:getAvailable() >= PACKET_HEADER_LEN do
        -- flags = g_buf:readByte()
        payloadLen = g_buf:readInt()
        messageId = g_buf:readUShort()
        -- print("receive msgId:", messageId,socket.gettime())
        print("payloadLen",payloadLen)
        if g_buf:getAvailable() < payloadLen then
            g_buf:setPos(g_buf:getPos() - PACKET_HEADER_LEN)
            break
        else
            local msg = {}
            msg.id = messageId
            msg.payload = nil
            local msgId = msg.id

            if payloadLen > 0 then
                msg.payload = g_buf:readStringBytes(payloadLen)
            end

            msgs[#msgs+1] = msg
        end
    end

    if g_buf:getAvailable() <= 0 then
        g_buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
    else
        local bytes = g_buf:readStringBytes(g_buf:getLen()- g_buf:getPos()+1)
        g_buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
        g_buf:writeBuf(bytes)     
        -- local tmp = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
        -- NetWorkManager._buf:readBytes(tmp, 1, NetWorkManager._buf:getAvailable())
        -- NetWorkManager._buf = tmp
    end
    return msgs
end

function g_onHttpData(event)
    -- if sStatus == Network_Status_SGPing then
    --  if event.data == sSGP_4 then
    --      NetWorkManager.sendAuth()
    --  end
    --  return
    -- end
    if not httpCallBackFunc then
        httpCallBackFunc = {}
        httpCallBackFunc[sgp_pb.MSGID_AUTHENTICATE] = sgp_pb.MSG_AUTHENTICATE_RESP
        httpCallBackFunc[sgp_pb.MSGID_HTTP_RESPONE] = sgp_pb.MSG_HTTP_RESPONE
        httpCallBackFunc[sgp_pb.MSGID_CLOSE] = sgp_pb.MSG_CLOSE
    end
    local msgs = g_parsePackets(event.data)
    for i=1,#msgs do
        print(msgs[i].id)
        -- local msgId , reader = g_parseMsg(msgs[i])
        local reader = httpCallBackFunc[msgs[i].id]()
        reader:ParseFromString(msgs[i].payload)
        if msgs[i].id == sgp_pb.MSGID_AUTHENTICATE then
            local reader = sgp_pb.MSG_HTTP_REQUEST()
            reader.url = g_socket.url
            g_sendMsgToHttpServer(sgp_pb.MSGID_HTTP_REQUEST,reader)
        elseif msgs[i].id == sgp_pb.MSGID_HTTP_RESPONE then
            local response = reader.body
            print("收到http回复",reader.body)
            if g_socket.Decrypt then
                response = cc.ZipUtils:DecryptStr(reader.body,"1234567890123456")
            end
            if response == "" or not response then
                -- if not g_manager:find("MapRoad") then
                    -- g_openDlgWithName("UISureAgain"):setData(g_getStrById(182),function ( ... )
                    --  g_enterGameAfterConnect(false)
                    -- end,true)
                -- end
                return
            end
            g_socket.responseFunc(msgId,response)
            g_socket:disconnect()
            g_socket = nil
        end
    end
end

function g_sendMsgToHttpServer(msgId,reader)
    local payloadData = nil
    local payloadLen = 0
    if reader then
        payloadData = reader:SerializeToString()
        payloadLen = string.len(payloadData)
    end
    if msgId ~= sgp_pb.MSGID_KEEPALIVE then
        print("send msgId:", msgId,socket.gettime())
    end
    local buf = cc.utils.ByteArrayVarint.new(cc.utils.ByteArrayVarint.ENDIAN_BIG)
    -- buf:writeUByte(0xC0)
    buf:writeInt(payloadLen)
    buf:writeUShort(msgId)
    -- print("payloadLen:",payloadLen)
    if payloadData ~= nil then
        buf:writeBuf(payloadData)
    end
    -- print("send data:", cc.utils.ByteArray.toString(buf:getBytes(), 16))
    -- print("-------------sendMsg",socket.gettime())
    if g_socket then
        if g_socket.isConnected then
            g_socket:send(buf:getBytes())
        else
            print('g_socket已断开')
        end
    end

end


function g_onHttpConnected()
    local reader = sgp_pb.MSG_AUTHENTICATE_REQ()
    reader.AuthKey = "f6fef1f09a413b7be0b7b260ed9541a5"
    g_sendMsgToHttpServer(sgp_pb.MSGID_AUTHENTICATE,reader)

end


function g_show_login_UI( ... )
    g_openDlgWithName("UILoginMain")
    g_removeLoadingImg()
end

function g_setStar(Panel_star,Panel_star_high,nowStar,notNeedSetPos)
    if Panel_star == nil or Panel_star_high == nil or nowStar == nil then return end
    if nowStar <= 9 then
        local oldStar = nowStar
        if nowStar >= 6 then
            nowStar = nowStar - 5
        end
        for i,v in ipairs(Panel_star:getChildren()) do
            if oldStar >= 6 then
                v:loadTexture("star_2.png",1)
            else
                v:loadTexture("star_1.png",1)
            end
            if i > nowStar then
                v:hide()
            else
                v:show()
            end
            if notNeedSetPos then
            else
                local index = (5 - nowStar) /2  + i
                v:setPositionX((index - 1) * (Panel_star:getContentSize().width / 5) + v:getContentSize().width/2)
            end
        end
        Panel_star:show()
        Panel_star_high:hide()
    else

        local Text_star_lv = g_seekWidgetByName(Panel_star_high, 'Text_star_lv')
        local Image_star = g_seekWidgetByName(Panel_star_high,"Image_star")
        if nowStar > 10 then
            if nowStar >= 13 and nowStar <18 then
                Text_star_lv:setString(3)
            else
                Text_star_lv:setString(nowStar - 10)    
            end 
            Text_star_lv:show()
            g_seekWidgetByName(Panel_star_high, 'Image_star'):loadTexture("star_3.png", 1)
            -- if nowStar >= 14 and nowStar < 18 then
            --     Text_star_lv:hide()
            --     Image_star:loadTexture("common_395.png",1)
            -- else
            if  nowStar >= 18 and  nowStar <23 then
                Image_star:loadTexture("common_395.png",1)
                Text_star_lv:hide()
            elseif nowStar >= 23 then
                Image_star:loadTexture("common_398.png",1)
                Text_star_lv:hide()
            end   
        else
            Text_star_lv:hide()
            g_seekWidgetByName(Panel_star_high, 'Image_star'):loadTexture("star_3.png", 1)
        end
        
        Panel_star:hide()
        Panel_star_high:show()
    end


end



-- local args = {
--     parentUI = self, -- 父节点
--     listView = self.ListView_item, -- 列表
--     num = 2, --每行多少列
--     datas = datas, --所有数据
--     item = self.panel_item, -- 需要多次创建的控件
--     updateFunc = nil, -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
--     maxNum = #datas, --最大数据  应该跟datas 长度 一样
--     itemAction = nil, -- 控件效果 有默认的
--     parentLayer = nil, -- 默认参数 可以不传
--     boder = nil, -- 默认参数 可以不传 会自动计算
--     index = nil, -- 默认参数 可以不传 默认从1 开始
--     haveAction = nil, -- 是否要动画
--     showNum = showNum -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
-- }
-- self.ListView_item:stopAllActions()
-- self.ListView_item:removeAllChildren()
--  g_createListViewItemNew(args)
function g_createListViewItemNew(args)
    local boder = args.boder or 0
    local index = args.index or 1
    local dieSure = args.dieSure or 0 --默认为0  1为不销毁
    local maxNum = args.maxNum or #args.datas
    local haveAction = args.haveAction
    local parentLayer = args.parentLayer
    local listView = args.listView
    local num = args.num
    local showNum = args.showNum
    local itemAction = args.itemAction
    local updateFunc = args.updateFunc
    local parentUI = args.parentUI
    local item = args.item
    local datas = args.datas
    local endFunc = args.endFunc
    showNum = math.min(showNum,#datas)
    if haveAction == nil then
        haveAction = true
    end
   
    if index == 1 then
        listView:stopAllActions()
        listView:removeAllChildren()
    end
    if maxNum == 0 then
        return
    end
    if not parentLayer then
        listView.cells = {}
        local allItems = math.ceil(maxNum/num)
        local innserSizeH = allItems * item:getContentSize().height + (allItems-1)*listView:getItemsMargin()
        innserSizeH = math.max(innserSizeH,listView:getContentSize().height)
        listView:getInnerContainer():setContentSize(listView:getContentSize().width,innserSizeH)
        parentLayer = ccui.Layout:create()
        parentLayer:setContentSize(listView:getContentSize().width,innserSizeH)
        listView:pushBackCustomItem(parentLayer)
        listView:jumpToTop()
        listView.jumpToIndexFunc = function (itemIndex)
            local toY = math.min(0,(listView:getContentSize().height - innserSizeH) + (innserSizeH - listView.posInfo[itemIndex].pos.y) - item:getContentSize().height)
            listView:getInnerContainer():setPositionY(toY)
        end
        args.parentLayer = parentLayer
        listView.parentLayer = parentLayer
        listView.innserSizeH = innserSizeH
        listView.datas = datas
    end
    if boder == 0 then
        if num == 1 then
            boder = 0
        else
            boder = (listView:getContentSize().width - num*item:getContentSize().width) / (num - 1)
        end
        args.boder = boder
    end
   
    local indexNum = index%num
    if index % num == 0 then
        indexNum = num
    end
    if not listView.posInfo or index == 1 then
        listView.posInfo = {}
        for i=1,maxNum do
             local iNum = i%num
            if i % num == 0 then
                iNum = num
            end
            local addY = listView:getInnerContainer():getContentSize().height - math.ceil(i/num)*item:getContentSize().height - (math.ceil(i/num) -1)*listView:getItemsMargin() + (item:getAnchorPoint().y)*item:getContentSize().height
            local dt = {
                    info = listView.datas[i],
                    pos  =  cc.p(((iNum-1)*(item:getContentSize().width+ boder) + item:getContentSize().width*(item:getAnchorPoint().x)),addY),
                    index = i
                }
            table.insert(listView.posInfo,dt)
        end
    end
    if index <= showNum then
        local cell = item:clone()
        cell:setOpacity(0)
        cell.data = listView.datas[index]
        cell.allDatas = listView.datas
        cell.index = index
        table.insert(listView.cells,cell)
        if updateFunc then
            updateFunc(cell)
        end
        cell:setPosition(listView.posInfo[index].pos)

        if haveAction then
            if not itemAction then
                local function actionfunction()
                    local scale1 = cc.ScaleTo:create(0.05,1.1)
                    local scale2 = cc.ScaleTo:create(0.05,1)
                    local seq = cc.Sequence:create(scale1,scale2)
                    local fadeAction = cc.FadeIn:create(0.3)
                    local spa = cc.Spawn:create(seq,fadeAction)
                    -- local seq2 = cc.Sequence:create(cc.DelayTime:create(0.02*index),spa)
                    return spa
                end 
                cell:runAction(actionfunction())
            else
                cell:runAction(itemAction)
            end
        else
            cell:setOpacity(255)
        end
        parentLayer:addChild(cell)
    else
        table.insert(listView.cells,"nil") 
    end
    
    if index >= maxNum then
        print("添加列表滑动监听：",index >= maxNum)
        local cal = cc.CallFunc:create(function ( ... )
            if listView then
                local innerSize = listView:getInnerContainerSize()
                local listviewSize = listView:getContentSize()
                local posY = listView:getInnerContainer():getPositionY()
                if posY ~= listView.posY then
                    local itemSize = item:getContentSize()
                    for i,v in ipairs(listView.posInfo) do
                        local cell = listView.cells[i]
                        local itemPosY = v.pos.y
                        if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
                            if cell and cell ~= "nil" then
                                cell:show()
                            else
                                local cell = item:clone()
                                cell.data = listView.datas[i]
                                cell.allDatas = listView.datas
                                cell.index = i
                                if updateFunc then
                                    updateFunc(cell)
                                end
                                cell:setPosition(v.pos)
                                listView.cells[i] = cell
                                cell:show()
                                parentLayer:addChild(cell)
                            end
                        else
                            if cell and cell ~= "nil" then
                                cell:hide()
                                if dieSure == 1 then 
                                else
                                    listView.cells[i]:removeFromParent()
                                    listView.cells[i] = "nil"
                                end
                            end
                        end
                    end

                  
                    listView.posY = listView:getInnerContainer():getPositionY()
                end
            end

        end)
        listView:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.DelayTime:create(0.01),cal)))
        if endFunc then
            endFunc()
        end
        return
    end

    if index <= showNum then
        local del = cc.DelayTime:create(0.01)
        local cal = cc.CallFunc:create(function ( ... )
            args.index = index + 1
            g_createListViewItemNew(args)
        end)
        local seq = cc.Sequence:create(del,cal)
        listView:runAction(seq)
    elseif index >= 100 then
        args.index = maxNum
        g_createListViewItemNew(args)
    else
        args.index = index + 1
        g_createListViewItemNew(args)
    end
end

function g_createListViewItem(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index,isPlayAction,haveAction, eachnum,zerosize)
    boder = boder or 0
    index = index or 1
    maxNum = maxNum or #datas
    if haveAction == nil then
        haveAction = true
    end
    
    -- print(isPlayAction)
    -- isPlayAction = isPlayAction or true
    -- print(isPlayAction)
    if maxNum == 0 then
        return
    end
    if not parentLayer then
        -- parentUI:stopAllActions()
        listView.cells = {}
        local allItems = math.ceil(maxNum/num)
        local innserSizeH = allItems * item:getContentSize().height + (allItems-1)*listView:getItemsMargin()
        innserSizeH = math.max(innserSizeH,listView:getContentSize().height)
        listView:getInnerContainer():setContentSize(listView:getContentSize().width,innserSizeH)
        parentLayer = ccui.Layout:create()
        -- parentLayer:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
        -- parentLayer:setBackGroundColor(cc.c3b(200,0,0))
        -- parentLayer:setOpacity(50)
        parentLayer:setContentSize(listView:getContentSize().width,innserSizeH)
        listView:pushBackCustomItem(parentLayer)
        listView:jumpToTop()
    end

    if boder == 0 then
        if num == 1 then
            boder = (listView:getContentSize().width - num*item:getContentSize().width)
        else
            boder = (listView:getContentSize().width - num*item:getContentSize().width) / (num - 1)
        end
    end

    local indexNum = index%num
    if index % num == 0 then
        indexNum = num
    end
    -- item:setOpacity(0)
    local cell = item:clone()
    cell:setOpacity(0)
    cell.data = datas[index]
    cell.allDatas = datas
    cell.index = index
    table.insert(listView.cells,cell)
    if updateFunc then
        updateFunc(cell)
    end
    if parentUI.haveNoAllRes then
        return
    end
    local addY = listView:getInnerContainer():getContentSize().height - math.ceil(index/num)*item:getContentSize().height - (math.ceil(index/num) -1)*listView:getItemsMargin() + (item:getAnchorPoint().y)*item:getContentSize().height
    cell:setPosition((indexNum-1)*(item:getContentSize().width+ boder) + item:getContentSize().width*(item:getAnchorPoint().x),addY)
    if haveAction then
        if not itemAction then
            if zerosize then
                cell:setScale(0.2)
                local function actionfunction()
                    local scale1 = cc.ScaleTo:create(0.15,1.05)
                    local scale2 = cc.ScaleTo:create(0.1,1)
                    local itemAction = cc.Sequence:create(scale1,scale2)
                    return itemAction
                end 
                cell:runAction(actionfunction())
            else
                local function actionfunction()
                    local scale1 = cc.ScaleTo:create(0.05,1.1)
                    local scale2 = cc.ScaleTo:create(0.05,1)
                    local itemAction = cc.Sequence:create(scale1,scale2)
                    return itemAction
                end 
                cell:runAction(actionfunction())
            end
        else
            cell:runAction(itemAction)
        end
    end
    if not isPlayAction then
        local fadeAction = cc.FadeIn:create(0.3)
        cell:runAction(fadeAction)
    end

    parentLayer:addChild(cell)
    if index >= maxNum then
        return
    end
    if eachnum then
        if (index % eachnum) == 0 then
            local del = cc.DelayTime:create(0.01)
            local cal = cc.CallFunc:create(function ( ... )
                g_createListViewItem(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index+1,isPlayAction,haveAction,eachnum,zerosize)
            end)
            local seq = cc.Sequence:create(del,cal)
            parentUI:runAction(seq)
        else
            g_createListViewItem(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index+1,isPlayAction,haveAction,eachnum,zerosize)
        end
    else
        local del = cc.DelayTime:create(0.01)
        local cal = cc.CallFunc:create(function ( ... )
            g_createListViewItem(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index+1,isPlayAction,haveAction,eachnum,zerosize)
        end)
        local seq = cc.Sequence:create(del,cal)
        parentUI:runAction(seq)
    end
end 

function g_createListViewItemWidth(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index,isPlayAction)
    boder = boder or 0
    index = index or 1
    num = 1
    maxNum = maxNum or #datas
    if maxNum == 0 then
        return
    end
    -- isPlayAction = isPlayAction or true
    if not parentLayer then
        -- parentUI:stopAllActions()
        local allItems = math.ceil(maxNum/num)
        local innserSizeH = allItems * item:getContentSize().width + (allItems-1)*listView:getItemsMargin()
        innserSizeH = math.max(innserSizeH,listView:getContentSize().width)
        listView:getInnerContainer():setContentSize(innserSizeH ,listView:getContentSize().height)
        parentLayer = ccui.Layout:create()
        -- parentLayer:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
        -- parentLayer:setBackGroundColor(cc.c3b(200,0,0))
        -- parentLayer:setOpacity(50)
        parentLayer:setContentSize(innserSizeH ,listView:getContentSize().height)
        listView:pushBackCustomItem(parentLayer)
        listView:jumpToLeft()
    end
    listView.parentLayer = parentLayer
    if boder == 0 then
        if num == 1 then
            boder = (listView:getContentSize().width - num*item:getContentSize().width)
        else
            boder = (listView:getContentSize().width - num*item:getContentSize().width) / (num - 1)
        end
    end

    local indexNum = index%num
    if index % num == 0 then
        indexNum = num
        if num == 1 then
            indexNum = index
        end
    end
    local cell = item:clone()
    cell.data = datas[index]
    cell.allDatas = datas
    cell.index = index
    if listView.cells == nil then
        listView.cells = {}
    end
    table.insert(listView.cells,cell)
    if updateFunc then
        updateFunc(cell)
    end
    local addY = listView:getInnerContainer():getContentSize().width - math.ceil(index/num)*item:getContentSize().width - (math.ceil(index/num) -1)*listView:getItemsMargin() + (item:getAnchorPoint().y)*item:getContentSize().width
    cell:setPosition((indexNum-1)*(item:getContentSize().width) + item:getContentSize().width*(item:getAnchorPoint().x) + (indexNum-1)*listView:getItemsMargin(),0)
    if not itemAction then
        local function actionfunction()
            local scale1 = cc.ScaleTo:create(0.1,1.1)
            local scale2 = cc.ScaleTo:create(0.1,1)
            local itemAction = cc.Sequence:create(scale1,scale2)
            return itemAction
        end 
        if not isPlayAction then
            cell:runAction(actionfunction())
        end
    else
        if not isPlayAction then
            cell:runAction(itemAction())
        end
    end
    parentLayer:addChild(cell)
    if index >= maxNum then
        return
    end
    local del = cc.DelayTime:create(0.01)
    local cal = cc.CallFunc:create(function ( ... )
        g_createListViewItemWidth(parentUI,listView,num,datas,item,updateFunc,maxNum,itemAction,parentLayer,boder,index+1)
    end)
    local seq = cc.Sequence:create(del,cal)
    parentUI:runAction(seq)
end 

function g_getWigthForFont(str,font)
    local fontSize = font
    local lenInByte = #str
    local width = 0
    for i=1,lenInByte do
        local curByte = string.byte(str, i)
        local byteCount = 1;
        if curByte>0 and curByte<=127 then
            byteCount = 1
        elseif curByte>=192 and curByte<223 then
            byteCount = 2
        elseif curByte>=224 and curByte<239 then
            byteCount = 3
        elseif curByte>=240 and curByte<=247 then
            byteCount = 4
        end    
        local char = string.sub(str, i, i+byteCount-1)
        i = i + byteCount -1
        if byteCount == 1 then
            width = width +1
        else
            width = width + fontSize
        end
    end
    return width
    
end

-- 倒计时
function g_getLeaveTimeH(leaveSecond)
    local newHour = math.floor(leaveSecond/3600)
    local newMin = math.floor(leaveSecond%3600/60)
    local newSecond = leaveSecond%60

    if leaveSecond < 0 then
        newHour = 0
        newMin = 0
        newSecond = 0
    end

    local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
    return str
end

function g_playLoadingPercentAction(loading,percent)
    local lastPercent = loading:getPercent()
    local op = (lastPercent - percent)/20
    local seqs = {}
    for i=1,20 do
        local delay = cc.DelayTime:create(0.01)
        local cal = cc.CallFunc:create(function ()
            loading:setPercent(lastPercent - op*i)
        end)
        table.insert(seqs,delay)
        table.insert(seqs,cal)
    end
    local seq = cc.Sequence:create(seqs)
    loading:runAction(seq)
end

--延迟调用
function g_delayTrigger(time,fun)
    if time == nil or fun == nil then
        return
    end
    local schedulerTmp = nil
    schedulerTmp = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function()
        if schedulerTmp == nil then
            return
        end
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(schedulerTmp)
        fun()
        schedulerTmp = nil
    end,time,false)
    return schedulerTmp
end

--@brief 切割字符串，并用“...”替换尾部
--@param sName:要切割的字符串
--@return nMaxCount，字符串上限,中文字为2的倍数
--@param nShowCount：显示英文字个数，中文字为2的倍数,可为空
--@note         函数实现：截取字符串一部分，剩余用“...”替换
function g_stringSplitName(sName,nMaxCount,nShowCount)
    if sName == nil or nMaxCount == nil then
        return ""
    end
    local sStr = sName
    local tCode = {}
    local tName = {}
    local nLenInByte = #sStr
    local nWidth = 0
    if nShowCount == nil then
       nShowCount = nMaxCount - 3
    end
    for i=1, nLenInByte do
        local curByte = string.byte(sStr, i)
        local byteCount = 0;
        if curByte>0 and curByte<=127 then
            byteCount = 1
        elseif curByte>=192 and curByte<223 then
            byteCount = 2
        elseif curByte>=224 and curByte<239 then
            byteCount = 3
        elseif curByte>=240 and curByte<=247 then
            byteCount = 4
        end
        local char = nil
        if byteCount > 0 then
            char = string.sub(sStr, i, i+byteCount-1)
            i = i + byteCount -1
        end
        if byteCount == 1 then
            nWidth = nWidth + 1
            table.insert(tName,char)
            table.insert(tCode,1)
            
        elseif byteCount > 1 then
            nWidth = nWidth + 2
            table.insert(tName,char)
            table.insert(tCode,2)
        end
    end
    
    if nWidth > nMaxCount then
        local _sN = ""
        local _len = 0
        for i=1,#tName do
            _sN = _sN .. tName[i]
            _len = _len + tCode[i]
            if _len >= nShowCount then
                break
            end
        end
        sName = _sN .. "..."
    end
    return sName
end

--日志打印
function g_print(class, line, ...)
    print('')
    if ... ~= nil then
        print('['..class..'] '..'line'..line, ...)
    else
        print(class, line, ...)
    end
    print('')
end

--装备战斗力计算
function g_getEquipScore(configid)
    if ItemCache.equipScore == nil then
        ItemCache.equipScore = {}
    end
    if ItemCache.equipScore[configid] ~= nil then
        return ItemCache.equipScore[configid]
    end
            
    local itemLocalData = g_tab("TAB_Item",configid)
    local score = 0
    for i,v in ipairs(itemLocalData.u_AttributeID) do
        local attType = v[1]
        local attVale = v[2]
        local f_Score = g_tab("TAB_Attribute",attType,"f_Score")
        score = score + f_Score * attVale
    end
    score = math.floor(score)
    ItemCache.equipScore[configid] = score
    -- print(score)
    return score
end


--显示浮动提示
function g_showFloatText(text)
    
    if  type(text) == "number" then
        text = g_getStrById(text)
    end    
    local panel = ccui.ImageView:create()

    panel:loadTexture("common_221.png",1)
    panel:setPosition(cc.p(display.width/2, display.height/2))
    panel:setScale9Enabled(true)

    DlgManager[DlgManager._tips]:addChild(panel, DlgManager._tips)

    local sz = panel:getContentSize()
    panel:setContentSize(cc.size(display.width/1.2, display.height * 0.16))
    sz = panel:getContentSize()

    panel:setCapInsets( cc.rect(50, 53, 1, 1) )
    local fontSize = 18
    local ttf = "font/fangzheng.ttf"
    local label = ccui.Text:create()
    label:setFontName(ttf)
    label:setFontSize(fontSize)
    label:setAnchorPoint(cc.p(0.5, 0.5))
    label:setTextColor(cc.c4b( 165, 93, 40, 255))

    label:setContentSize(display.width/1.2 - 50,30)

    local size = label:getContentSize()

    panel:setContentSize(cc.size(sz.width, 36))

    local sz = panel:getContentSize()
    label:setPosition(cc.p(sz.width/2, sz.height/2))

    panel:addChild(label)
    g_createRichLabelByCopy(label,text)

    panel:setOpacity(100)
    panel:setScale(0.1)

    local actions = {}
    local scaleTo = cc.ScaleTo:create(0.05, 1)
    local fadeTo = cc.FadeTo:create(0.05, 255)
    local moveTo = cc.MoveTo:create(0.1, cc.p(display.width/2,display.height/2 + 50))
    actions[#actions+1] = cc.Spawn:create(scaleTo, fadeTo, moveTo)
    actions[#actions+1] = cc.DelayTime:create(0.3)
    actions[#actions+1] = cc.Spawn:create( cc.MoveBy:create(0.6, cc.p(0, display.height/5)), cc.FadeTo:create(0.6, 0) )
    actions[#actions+1] = cc.RemoveSelf:create()

    local seq = cc.Sequence:create(actions)
    panel:runAction(seq)
end


function g_showItemTips(item,data,scale)
    if  not item or  g_manager:find("UIGuildTask") then
       return
    end   
    local itemData = g_tab("TAB_Item",data.configid)  
    UIBase:addTouchEventListenerWithType(item,function()
        -- if itemData.ButtonType ~= 5 then
           if orbmentCache.getOrbData(data.configid) then 
              g_openDlgWithName("UITipsGems", DlgManager._tips, {grid = orbmentCache.getOrbData(data.configid),pos = "help"})
              return
           end 
            if    g_manager:find("UIGuildTask") then
                g_learn_id = g_tab("TAB_Guide",g_learn_id,"JumpId")
                g_checkNeedGuildTask()
                return
             end   
            local d = table.clone( itemData)
            d.configid = data.configid
            d.nogetway = data.nogetway
            if data.star then
                d.star = data.star
            end
            -- if g_manager:find("UIReward") then
            --     g_manager:find("UIReward"):closeUI()
            -- end
            if g_manager:find("UILevelUp") then
                g_manager:find("UILevelUp"):closeUI()
            end
            if g_manager:find("UIHangUp") then
                g_manager:find("UIHangUp"):close()
            end
            if  itemData.ButtonType == 1 then
                g_openDlgWithName("UITipsEquip",DlgManager._tips,d)
            elseif  itemData.ButtonType == 6 then
                dump(data)
                local netData = data.netData
                local uiFrom = data.uiFrom
                local scheme = data.scheme
                local heroid = data.heroid
                if not uiFrom then
                    uiFrom = "no"
                end    
                if not netData or not netData.heroid then
                    netData = {
                        prop = {},
                            
                        configid        = data.configid,    
                        count           = 0 ,   
                        heroid          = 0 ,   
                        washcount       = 0 ,   
                    }
                end    
                dump(netData)
                g_openDlgWithName("UITipsTreasure",DlgManager._tips,{configid = data.configid, data = netData,uiFrom = uiFrom,heroData = data.heroData,item = data.item,scheme = scheme,heroid = data.heroid })
            else    
                -- g_closeDlgWithName("UITipsItem")
                if g_manager:find("UITipsItem") then
                    local UITipsItem = g_openDlgWithNameMore("UITipsItem",DlgManager._tips,d)
                    UITipsItem.moreUIType = 5792421
                else
                    g_openDlgWithName("UITipsItem",DlgManager._tips,d)
                end    
            end
        -- end
    end, nil, scale)
    
end

--创建遮罩节点
--@showurl 实际显示图 url||image
--@maskurl 遮罩图     url||image
function g_createMaskLayout(maskurl, showurl, scale)
    local stencilNode = cc.Node:create()--创建一个遮罩底纹的容器
    local stencil = nil
    if type(maskurl) == 'string' then
        stencil = ccui.ImageView:create(g_getdecode(maskurl))--用sprite、display.newSprite都行
        if scale then
            stencil:setScale(scale)
        end
    else
        stencil = maskurl
    end
    stencilNode:addChild(stencil)--把遮罩底纹放进遮罩底纹的容器里，，相当于框，这个框外面的东西不展示
    local clippingNode = cc.ClippingNode:create(stencilNode)--创建遮罩层，这个东西加载的图形斗湖会被遮罩
    clippingNode:setInverted(false)
    clippingNode:setAlphaThreshold(0)
    --到这里遮罩层就创建好了，用clippingNode来加载你要展示的头像之类的图形吧
    --使用：
    local headImage = nil
    if type(showurl) == 'string' then
        headImage = ccui.ImageView:create(g_getdecode(showurl))--用sprite、display.newSprite都行
        if scale then
            headImage:setScale(scale)
        end
    else
        headImage = showurl
    end
    clippingNode:addChild(headImage)--headImage就是被遮罩裁剪的对象
    clippingNode.headImage = headImage
    return clippingNode
end

--获取字符长度
function g_getUTFLen(s)
    local sTable = g_stringToTable(s)

    local len = 0
    local charLen = 0

    for i=1,#sTable do
        local utfCharLen = string.len(sTable[i])
        if utfCharLen > 1 then -- 长度大于1的就认为是中文
            charLen = 1
        else
            charLen = 1
        end

        len = len + charLen
    end

    return len
end
function g_stringToTable(s)
    local tb = {}
    
    for utfChar in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
        table.insert(tb, utfChar)
    end
    
    return tb
end
--获取字符数
function g_strRellen(str)
    local Rellen = 0
    local ZHlen = 0
    local ENlen = 0
    for ch in string.gmatch(str, '([%z\1-\127\194-\244][\128-\191]*)') do
        Rellen = Rellen + 1
        if #ch == 3 then 
            ZHlen = ZHlen + 1
        else
            ENlen = ENlen + 1
        end
    end
    return Rellen, ZHlen, ENlen
end

function g_award(reader)
    local award = {}
    for i,v in ipairs(reader.award) do
        local data = {}
        data.configid = v.configid
        data.count =  v.count
        data.id = v.id
        if v.star and v.star ~= 0 then
            data.star = v.star
        end
        if v.lv and v.lv ~= 0 then
            data.lv = v.lv
        end
        if v.breaklv and v.breaklv ~= 0 then
            data.breaklv = v.breaklv
        end
        table.insert( award,data )
    end
    if  #award == 0 then
        return
    end
    if  #award >= 10 then
        g_openDlgWithName("UIRewardNew",DlgManager._tips,award)
    else
        if g_manager:findMoreAny('UIReward') then
            g_openDlgWithNameMore("UIReward",DlgManager._tips,{award = award, moreui= math.random(999999)})
        else
            g_openDlgWithName("UIReward",DlgManager._tips,award)
        end
    end        
end    

function g_fightVideo(data)
    if type(data) == "number" then
        local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
        reader.battleid = data
        reader.instance = g_player.instance
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
    else
        if  data.instance then
            local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
            reader.battleid = data.battleid
            reader.instance = data.instance
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)    
        else
            local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
            reader.battleid = data.battleid
            reader.instance = g_player.instance
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
        end    
       
    end   
    
end    

--post请求
--@url 链接
--@data 发送数据
--@callback 回调方法
function g_httpPost(url,data,callback,Type)
    if not data then
        return
    end
    if not Type then
        Type = "application/json"
    end
    print("post请求",url)
    local xhr = cc.XMLHttpRequest:new()
    xhr.responseType = cc.XMLHTTPREQUEST_RESPONSE_JSON
    xhr:setRequestHeader("Content-Type", Type)
    xhr:open("POST", url,true)

    local function onReadyStateChange()
        if xhr.readyState == 4 and xhr.status == 200 then
            callback(nil, xhr.response)
            dump(xhr.status,"状态码")
            dump(xhr.response)
        else
            callback("http response error")
        end
    end

    xhr:registerScriptHandler(onReadyStateChange)
    local sendData = json.encode(data)
    if Type == "application/x-www-form-urlencoded" then
        sendData = data
    elseif Type == "application/json" then
        
    end
    dump(sendData)
    xhr:send(sendData)
end


--获取指定时间点时间戳
--sec   [00 - 59]
--min   [01 - 12]
--hour  [00 - 23]
--day   [00 - 31]
--month [01 - 12]
--year  4位完整年份
function g_getAppointTimestamp(...)
    local args = {...}
    local nowtime = string.split(os.date("%S-%M-%H-%d-%m-%Y", g_server_time), '-')
    for i,v in ipairs(args) do
        nowtime[i] = v
    end
    local form = {'sec', 'min', 'hour', 'day', 'month', 'year'}
    local date = {}
    for i,v in ipairs(form) do
        date[v] = nowtime[i]
    end
    return os.time(date)
end

function g_getColorOfRGB(str)
    -- 去掉#字符
    -- local newstr = string.gsub(str, '#', '')
    -- -- print("newstr is --"..newstr)

    -- 每次截取两个字符 转换成十进制
    local colorlist = {}
    local index = 1
    while index < 6 do
        local tempstr = string.sub(str, index, index + 1)
        table.insert(colorlist, tonumber(tempstr, 16))
        index = index + 2
    end
    -- print("colorlist is ---", table.tostring(colorlist))
    
    return cc.c3b(colorlist[1] or 0, colorlist[2] or 0, colorlist[3] or 0)
end

--活动跳转
function g_activityJump(ruletype)
    local Jump = g_tab('TAB_ActivityJump', ruletype)
    if not g_openUIBySouceType(Jump.Jumpid) then
        g_openUIBySouceType(Jump.Jumpid)
    end
end

--chakan
function g_look_other_player(data)
    if g_is_ios_check then
        return
    end    
    local id = data.id or data.playerid
    local linetype = data.linetype
    if not linetype then
        linetype = 1
    end
    local reader = player_pb.MSG_PLAYER_LOOK_REQ()
    if not data.serverinstance or data.serverinstance == '' then
        data.serverinstance = g_player.instance
    end

    -- reader.playerid = id
    -- reader.instance = data.serverinstance
    -- reader.linetype = 1
    -- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
    -- local reader = player_pb.MSG_PLAYER_LOOK_EX_REQ()
    -- reader.playerid = id
    -- reader.linetype:append(linetype)
    -- reader.linetype:append(35)
    -- reader.instance = data.serverinstance
    -- printLog(reader)
    -- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_EX_REQ,reader)

    local reader = player_pb.MSG_PLAYER_LOOK_ROUGH_REQ()
    reader.playerid = id
    reader.instance = data.serverinstance
    reader.linetype:append(linetype)
    reader.linetype:append(35)
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_ROUGH_REQ,reader)
end   

function g_look_all_hero(data)
    local id = data.id or data.playerid
    local linetype = data.linetype
    if not linetype then
        linetype = 1
    end
    local heroid = data.heroid
    if not data.serverinstance or data.serverinstance == '' then
        data.serverinstance = g_player.instance
    end
    local reader = player_pb.MSG_PLAYER_LOOK_HERO_REQ()
    reader.playerid = id 
    reader.instance = data.serverinstance
    reader.heroid = heroid
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_HERO_REQ,reader)
end

--创建文本提示
--@str 文本
--@color 字体颜色  非富文本传
--@type 传2 富文本  传1 普通文本
--@isHideBg 是否隐藏背景 true隐藏
function g_showListTips(str,_type,color,isHideBg)
    --print('str,_type,color,isHideBg', str,_type,color,isHideBg)
    if type(str) == "number" and g_getStrById(str) ~= "???" then
        str = g_getStrById(str) 
    end    
    if g_manager:find("UITipsList") then
        g_manager:find("UITipsList"):addMsg(str,color,_type,isHideBg)
    else
        g_openDlgWithName("UITipsList",DlgManager._tips):addMsg(str,color,_type,isHideBg)    
    end    
end    
--16进制转RGB
function g_sixNumToRGB(str_num)
    local str_num_six
    if string.len(str_num) == 6 then
        str_num_six = str_num
    else
        str_num_six = string.sub(str_num, 1, 7)
    end

    local RGB = {}
    RGB.r = tonumber(string.sub(str_num_six, 1, 2), 16)
    RGB.g = tonumber(string.sub(str_num_six, 3, 4), 16)
    RGB.b = tonumber(string.sub(str_num_six, 5, 6), 16)

    return RGB
end

--活动页面
function g_closeActivityView()
    local openCname = {}
    for i,v in ipairs(ActivityCache.openlist) do
        table.insert(openCname, v)
    end
    for i,v in ipairs(openCname) do
        if v.uType == 'ActBase' then
            v:onReset()
        end
        g_closeDlgWithName(v.__cname)
    end
    if g_manager:find('UIActivitySupportMission') then
        g_manager:find('UIActivitySupportMission'):closeUI()
    end
    g_first_popup_opening = nil
end

--关闭充值活动
function g_closeChargeActivity()
    local needclose
    for i,v in ipairs(ActivityCache.openlist) do
        if v.uType == 'ActBase' and v.reader and v.reader.rule then
            for j,rule in ipairs(v.reader.rule) do
               if rule.ruletype == 1001 or rule.ruletype == 1033 or rule.ruletype == 1035 then
                    needclose = true
                    break
               end
            end
        end
    end
    if needclose then
        local openCname = {}
        for i,v in ipairs(ActivityCache.openlist) do
            table.insert(openCname, v)
        end
        for i,v in ipairs(openCname) do
            if v.uType == 'ActBase' then
                v:onReset()
            end
            g_closeDlgWithName(v.__cname)
        end
        if g_manager:find('UIActivitySupportMission') then
            g_manager:find('UIActivitySupportMission'):closeUI()
        end
    end
end

function g_delay(time, func)
    local node = cc.Node:create()
    local de = cc.DelayTime:create(time)
    local rm = cc.CallFunc:create(function ()
        if node and node:getParent() then
            node:removeFromParent()
        end
    end)
    local ca = cc.CallFunc:create(func)
    local se = cc.Sequence:create(de,rm,ca)
    node:addTo(DlgManager[DlgManager._touchLayer])
    node:runAction(se)
    return node
end

function g_jump_UIHook_check_cache()
    if FightCache.battleData[GameConst.FIGHT_TYPE_1001] then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_1001) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1})
    else
        g_openDlgWithName("UIHook",DlgManager._view)
    end 
end

function g_loadRankImage(icon,rankid,parentUI)
    g_loadTextureByCode(icon,"res/icon/UIRank/rank_black_"..math.min(rankid, 4) ..".png",parentUI)
end

-- 记录lua层调用资源
NEED_RECORD_RESOURCE = true
if device.platform ~= "windows" then
    NEED_RECORD_RESOURCE = false
end
function g_writeResoucePath(path)
    if not NEED_RECORD_RESOURCE then
        return
    end
    -- g_resource_paths = g_resource_paths or {}
    -- for i,v in ipairs(g_resource_paths) do
    --     if v == path then
    --         return
    --     end
    -- end
    -- table.insert(g_resource_paths,path)


    -- local cachedTexture = cc.Director:getInstance():getTextureCache():getCachedTextureInfo()
    -- for i,path in ipairs(cachedTexture:split('"')) do
    --     if string.find(path, "res/") then
    --         local nPath = path
    --         if string.find(path,"win32/") then
    --             nPath = string.split(path,"win32/")[2]
    --         end
    --         local canAdd = true
    --         for j,m in ipairs(g_resource_paths) do
    --             if m == nPath then
    --                 canAdd = false
    --                 break
    --             end
    --         end
    --         if canAdd then
    --             table.insert(g_resource_paths,nPath)
    --         end
    --     end
    -- end

    -- -- GameUserDefault.saveLocalData(os.time().."_resouce_path",g_resource_paths)
    --     local str = "cd %~dp0/\n"

    --     for i,v in ipairs(g_resource_paths) do
    --         local oupth = "echo f|xcopy  win32/"..v  .. " win32_out/"..v
    --         oupth = string.gsub(oupth,"/","\\")
    --         oupth = oupth.." /y/e/i"
    --         -- print(oupth)
    --         str = str.. oupth.."\n"
    --     end
    --     str = str .. "\necho f| pause"
    --     local path = string.format("%s/".. os.time() .."resouce_path.bat",cc.FileUtils:getInstance():getWritablePath())
    --     local file = io.open(path,"wb")
    --     file:write(str)
    --     file:close()

end

function g_FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end

-- 奖励居中显示
function g_centerDrawAward(award, listView, panelitem,isSetCount)
    local rewardDataNum = #award
    local margin = listView:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (listView:getContentSize().width - allMargin - panelitem:getContentSize().width*rewardDataNum)/2
    local layout = nil
    listView:removeAllChildren()
    for i,v in ipairs(award) do
        local Panel_item = panelitem:clone()
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        if isSetCount then
            nitem.Text_num:setString(g_getBigNumString( ItemCache.getItemCount(v.configid)).."/"..v.count)
            if ItemCache.getItemCount(v.configid) < v.count then
                nitem.Text_num:setColor(cc.c3b(255,0,0))
            else
                nitem.Text_num:setColor(cc.c3b(0,211,0))
            end
        end
        Panel_item:addChild(nitem)
        local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(listView:getContentSize().width,panelitem:getContentSize().height)
            listView:addChild(layout)
        end
        local x = (i-1)*(Panel_root:getContentSize().width + margin) + boder
        Panel_item:setPosition(cc.p(x,0))
        layout:addChild(Panel_item)
    end
    listView.layout = layout
end

function g_centerNewDrawAward(award,listView,panelitem,func)
    local rewardDataNum = #award
    local margin = listView:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (listView:getContentSize().width - allMargin - panelitem:getContentSize().width*rewardDataNum)/2
    local layout = nil
    listView:removeAllChildren()
    for i,v in ipairs(award) do
        local Panel_item = panelitem:clone()
        Panel_item.data = v
        Panel_item.index = i
        Panel_item.allDatas = award
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(listView:getContentSize().width,panelitem:getContentSize().height)
            listView:addChild(layout)
        end
        func(Panel_item)
        local x = (i-1)*(Panel_item:getContentSize().width + margin) + boder
        Panel_item:setPosition(cc.p(x,0))
        layout:addChild(Panel_item)
    end
    listView.layout = layout
end

function g_createClickIcon(nodes,configid,parentUI)
    g_loadTextureByCode(nodes,"res/icon/Item/item_"..g_tab("TAB_Item",configid,"Icon")..".png",parentUI)
    g_showItemTips(nodes,{configid = configid})
end    

function g_cheackNeedWeekGuide()
    -- if false then
        -- if FightCache and FightCache.battleData and next(FightCache.battleData) then
        --     return 
        -- end

        if GAME_NAME == "xiyou" then
            return
        end

        if g_isNotShowGuide then
            return
        end
        dump(g_main_task_id)
        if g_main_task_id == 0 or not g_main_task_id then
            g_closeWeekGuide()
            return
        end
        if g_actors_jump_learn == 1 then
            local locdata = GameUserDefault.getString('actors_jump_learn'..g_player.id)
            if locdata == 'true' then
                return
            elseif locdata == nil or locdata == '' then
                if g_player.levelid and g_player.levelid < 1 then
                    g_openDlgWithName("UISureAgain", nil, nil, nil, true):setData(string.format(g_getStrById(2984), g_actors_maxlv), 
                        function()
                            GameUserDefault.setString('actors_jump_learn'..g_player.id, 'true')
                        end, nil, nil, nil, 
                        function()
                            g_actors_jump_learn = 2
                            g_cheackNeedWeekGuide()
                        end
                    )
                    return
                end
            end
        end
        if g_main_task_id == 50814 then
            local gmdata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1001, 1)
            if gmdata then
                local rule = gmdata.rule[1]
                if rule.rewardstatus ~= 0 then
                    g_main_task_id = 5082
                end
            end
            g_city_activity:openChargeArea()
        end
        local data = {}
        
        data = g_tab("TAB_GuideTask",g_main_task_id)
        -- dump(data)
        -- if g_manager:findMore("UILine",data.Fight) then
        --     g_closeWeekGuide()   
        --     return
        -- end
        local str = data.u_InitialScript[1]
        if  data.u_InitialScript[1] and  (g_main_task_id == 5174  or g_main_task_id == 5136  or g_main_task_id == 5071 or g_main_task_id == 5134  or g_main_task_id == 5143 or string.find( str,"guideBgMove"))  then
            local func, msg = loadstring(string.format( data.u_InitialScript[1],'"'..data.u_InitialScript[2]..'"' ))
            if func then
                func()
            end
        end   
        if  next(data) then
            local openData  = {}
            for i,v in ipairs(data.u_Open) do
                if  v[1] then
                    table.insert( openData, v[1])
                end    
            end
            table.insert( openData, "UIMainHomeTitle")
            table.insert( openData, "UIMainHomeChat")
            table.insert( openData, "UICityActivity")
            table.insert( openData, "UIMainHome")
            table.insert( openData,"UIWeakGuide")
            table.insert( openData,"UIBigMove")
            table.insert( openData,"UICombat")
            if data.u_ExecuteScript[1] == "UIMainHome" then
                g_manager:find("UIMainHome"):setBtnStage(data.u_ExecuteScript[2])
            end
            if data.u_ExecuteScript[1] == "UIMainHome" and data.u_ExecuteScript[2] == "Button_btn_func6" then
                table.removebyvalue( openData,"UICity")
            else    
                table.insert( openData,"UICity")
            end
            for i_,v_ in ipairs(data.u_PageOpen) do
                table.insert( openData, v_)
            end
            dump(openData)
            if data.Locked == 1 then
                for i_,v_ in pairs(table.clone(g_manager.uiTables)) do
                    if table.indexOf(openData,i_) then
                    else
                        print(i_)
                        g_closeDlgWithName(i_)
                    end
                    
                end 
                if data.u_ExecuteScript[1] == "UIWin" then
                    for i,v in ipairs(data.u_Open) do
                        if v[1] and not g_manager:find(v[1])  then
                            g_openDlgWithName(v[1],v[2])   
                        end
                    end
                end
            end
            
            
            --  print("==============***********************")
            --  dump(g_manager:find("UIWeakGuide"))
            -- if g_manager:find("UIWeakGuide") then
            --     g_delayTrigger(0.2,function()
            --         g_openDlgWithName("UIWeakGuide",DlgManager._study)
            --     end)
            -- else
                if data.Operate ==2   then
                    g_closeDlgWithName("UIWeakGuide")
                    -- if g_manager:find("UIReward") or g_manager:find("UIObtain") or g_manager:find("UIHangUp")  then
                        
                    -- else
                        g_closeDlgWithName("UITipsItem")
                        g_openDlgWithName("UIGuide",DlgManager._study,{view = "UIWeakGuide"})

                else
                    if g_manager:find("UIWeakGuide") then
                        g_manager:find("UIWeakGuide"):drawLearnUI()
                    else
                        if  not g_manager:find("UIGuide") then
                            g_openDlgWithName("UIWeakGuide",DlgManager._study)
                        end
                    end    
                end
        end   
    -- end
end
function g_checkWeakGuideOver(isEnd,uiName)
    -- if not g_manager:find("UIWeakGuide") then
    --     return
    -- end
    -- if FightCache and FightCache.battleData and next(FightCache.battleData) then
    --     return 
    -- end
    
   if GAME_NAME == "xiyou" then -- 教学引导屏蔽
        return
    end

    if g_isNotShowGuide  then
        return
    end    
    if not g_main_task_id or  g_main_task_id == 0 then
        g_closeWeekGuide()
        return
    end
    local taskEnd = false
    local guildData = g_tab("TAB_GuideTask",g_main_task_id)
    
    if not guildData then
        return
    end
    if g_actors_jump_learn == 1 then
        local locdata = GameUserDefault.getString('actors_jump_learn'..g_player.id)
        if locdata == 'true' then
            return
        elseif locdata == nil or locdata == '' then
            if g_player.levelid and g_player.levelid < 1 then
                g_openDlgWithName("UISureAgain", nil, nil, nil, true):setData(string.format(g_getStrById(2984), g_actors_maxlv), 
                    function()
                        GameUserDefault.setString('actors_jump_learn'..g_player.id, 'true')
                    end, nil, nil, nil, 
                    function()
                        g_actors_jump_learn = 2
                        g_checkWeakGuideOver(isEnd,uiName)
                    end
                )
                return
            end
        end
    end
    dump(guildData.u_PageOpen)
    if uiName ~= "UIWeakGuide" then
        print("mmpppppp ",uiName,g_main_task_id)
    end

    if guildData.Locked ~= 1 and uiName ~= nil then
        if guildData.Type == 1 and  not table.indexOf(guildData.u_PageOpen,uiName)    and uiName ~= "UIWeakGuide" then
            g_closeDlgWithName("UIWeakGuide")
            g_main_task_id = 0
            return
        end  
    end
    print("]]]]]",guildData.Type)
    if guildData.Type == 1 then 
        if isEnd then
            taskEnd = true
        end
        if guildData.Fight ~= 100 and "UILevelUp" ~= guildData.u_TypeParameter[1][1] and guildData.Fight ~= 0 then
            if #guildData.u_TypeParameter ~= 0 and  g_manager:findMore(guildData.u_TypeParameter[1][1],guildData.Fight) then
                taskEnd = true
            end
        else
            if #guildData.u_TypeParameter ~= 0 and  g_manager:find(guildData.u_TypeParameter[1][1]) then
                taskEnd = true
            end

            print(isEnd)
            print("---",g_main_task_id)
            if guildData.u_TypeParameter[1][1] == "UILine" and g_manager:findMore("UILine",0) then
                taskEnd = true
            end
        end
        
    elseif guildData.Type == 2 then -- 开始战斗
        taskEnd = isEnd
    elseif guildData.Type == 3 then -- 获得物品
        if HeroCache.getHeroInfoByConfigid(guildData.u_TypeParameter[1][1]) then
            taskEnd = true
        end
    elseif guildData.Type == 4 then
        if isEnd then
            taskEnd = true
        end 
        if guildData.Fight ~= 100 then
            dump(guildData.u_TypeParameter)
            if #guildData.u_TypeParameter ~= 0 and not g_manager:findMore(guildData.u_TypeParameter[1][1],guildData.Fight) and not FightCache.battleData[guildData.Fight] then
                taskEnd = true
            end 
        else
            if #guildData.u_TypeParameter ~= 0 and not g_manager:find(guildData.u_TypeParameter[1][1]) and not FightCache.battleData[guildData.Fight] then
                taskEnd = true
            end 
        end
        if  uiName == guildData.u_TypeParameter[1][1] then
            taskEnd = false
        end    
         
    elseif  guildData.Type == 5 then
        taskEnd = isEnd
        dump(taskEnd)
    elseif guildData.Type == 6 then
        
        if ItemCache.getItemCount(guildData.u_TypeParameter[1][1]) >=guildData.u_TypeParameter[1][2]  then
            taskEnd = true
        end
    elseif guildData.Type == 10 then
        for i, v in ipairs(HeroCache.heroInfo) do
            print("=========================",v.configid,guildData.u_TypeParameter[1][1])
            if v.configid == guildData.u_TypeParameter[1][1] then
                taskEnd = true
                break
            end
        end
    elseif guildData.Type == 7 then --
        for i, v in ipairs(HeroCache.heroInfo) do
            if v.configid == guildData.u_TypeParameter[1][1] then
                if v.lv >= guildData.u_TypeParameter[1][2] then
                    taskEnd = true
                    break
                end
            end
        end
    elseif guildData.Type == 8 then --
        if isEnd then
            taskEnd = true
        else
            for i, v in ipairs(HeroCache.heroInfo) do
                if v.configid == guildData.u_TypeParameter[1][1] then
                    for i,v in ipairs(v.equip_hole) do
                        if v ~= 0 then
                            taskEnd = true
                            break
                        end
                    end
                end
            end   
        end
        
    elseif guildData.Type == 9 then -- 
        if isEnd then
            taskEnd = true
        else 
        end
    elseif guildData.Type == 11 then -- 
            if ItemCache.getItemCount(guildData.u_TypeParameter[1][1]) >=1 then
                taskEnd = true
            end
    elseif  guildData.Type == 12 then
        taskEnd = isEnd
    elseif  guildData.Type == 13 then
    end
    dump(taskEnd)
    if taskEnd then
        if #guildData.u_Other ~= 0   then
            print("guildData.s_Other",guildData.u_Other[1])
            local func, msg = loadstring(guildData.u_Other[1],'"'..guildData.u_Other[2]..'"')
            if func then
                func()
            end
        end  
        if  guildData.Operate == 3 then
            g_closeDlgWithName("UIWeakGuide")
        end 
        dump(g_main_task_id)
        local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
        reader.guidid2 = g_main_task_id
        reader.guidid = g_learn_id
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
        g_main_task_id =   guildData.JumpId 
        if g_manager:findMore("UILine",guildData.Fight) and guildData.Operate == 3 then
            if g_manager:find("UILose") or g_manager:find("UIWin")  then
                g_closeMoreDlgWithName("UILine",guildData.Fight)
            end
        else
            if g_main_task_id == 0 then
                -- local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
                -- reader.guidid2 = MissionCache.maintask[1].configid
                -- reader.guidid = g_learn_id or 99999
                -- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
                local dataId = GameUserDefault.getLocalData(g_player.id.."maintaskId")
                if next(dataId) then
                    table.insert(dataId,guildData.taskId)
                else
                    dataId = {guildData.taskId}
                end    
                GameUserDefault.saveLocalData(g_player.id.."maintaskId",dataId)
                g_closeDlgWithName("UIWeakGuide")
            else
                g_closeDlgWithName("UIWeakGuide")
                g_cheackNeedWeekGuide()   
            end
        end    
    
    end
end   

function g_closeWeekGuide()
    g_closeDlgWithName("UIWeakGuide")
end    
function g_checkIsHaveGuideView()
    -- g_closeDlgWithName("UIWeakGuide")
    if g_manager:find("UIWeakGuide") then
        return true
    end
end   

-- 检测是否需要UILoadingResource 界面  是否解压obb 是否需要解压未解压完的 热更新包  
-- 是否需要ios 解密  判断条件为 首次安装
function g_checkNeedUILoadResource( ... )
    -- body
    if g_obb_path then
        local writablePath = cc.FileUtils:getInstance():getWritablePath()
        if string.find(g_obb_path,"obb") then
            -- release_print("========解压缩路径",g_obb_path)
            -- release_print("========释放路径",writablePath)
            return true
        end
    end    

    if tonumberEx(GameUserDefault.getString("startCount")) == 0 then -- 首次登陆
        return true
    end

    if cc.FileUtils:getInstance():isFileExist("cocos2dx-update-temp-package.zip") then
        return true
    end
end

function g_Modelid(id)
    return g_tab("TAB_RoleModel",id,"s_Modelid")
end    
function g_getDayOpenServer()
    local time = g_FormatUnixTime2Date(g_server_time)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    -- time = g_server_time - newHour*3600 - newMin*60 - newSecond 
    return math.ceil((g_server_time - newHour*3600 - newMin*60 - newSecond  - g_player.open_time)/(24*3600))
end    
function g_setLabelScale(node, noset)
    if not node.initpx then
        node.initpx = node:getPositionX()
    end
    if node:getContentSize().width <= node:getParent():getContentSize().width then
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        else
            return
        end
    end
    node:stopAllActions()
    node:setPositionX(node.initpx)
    local textFont = node:getFontSize()
    local text = node:getString()
    local length = g_getStringLength(text)
    -- node:getVirtualRenderer():setMaxLineWidth(node:getContentSize().width)
    -- node:ignoreContentAdaptWithSize(true)
    local data = g_tabSrc("TAB_WordZoom")
    if length and  length > data[1].Zoom then
        local x = node:getPositionX()
        local speed = data[4].Zoom
        if node:getAnchorPoint().x == 0.5 then
            if noset then
                x = node:getContentSize().width / 2
                node:setPositionX(node:getContentSize().width / 2)
            else
                node:setAnchorPoint(cc.p(0.3,0.5))
            end
        end    
        -- node:setTextHorizontalAlignment(cc.TEXT_ALIGNMENT_LEFT)
        local width = node:getContentSize().width - node:getParent():getContentSize().width + 40
        print('---width---', width)
        local moveAction = cc.MoveTo:create(width/speed,cc.p(x-width ,node:getPositionY()))
        -- local moveAction2 = cc.MoveTo:create(1.4,cc.p(x,node:getPositionY()))
        local delaytimeStar = cc.DelayTime:create(data[2].Zoom/1000)
        local delaytimeEnd = cc.DelayTime:create(data[3].Zoom/1000)
        local callfunc = cc.CallFunc:create(function (  )
            node:setPositionX(x)
            node:setOpacity(0)
        end)
        -- local actionEnd = cc.CallFunc:create(function ( ... )
        --     node:hide()
        -- end)
        local fadeIn = cc.FadeIn:create(data[5].Zoom/1000)
        -- local spa = cc.Spawn:create(fadeIn)
        local seq = cc.Sequence:create(delaytimeStar,moveAction,delaytimeEnd,callfunc)
        local spa = cc.Spawn:create(seq,fadeIn)
        local RepeatForever = cc.RepeatForever:create(spa)
        
        node:stopAllActions()
        node:runAction(RepeatForever)
    end
end    
function g_getStringLength(inputstr)
    if not inputstr or type(inputstr) ~= "string" or #inputstr <= 0 then
        return nil
    end
    local length = 0  -- 字符的个数
    local i = 1
    while true do
        local curByte = string.byte(inputstr, i)
        local byteCount = 1
        if curByte > 239 then
            byteCount = 4  -- 4字节字符
            length = length + 2
        elseif curByte > 223 then
            byteCount = 3  -- 汉字
            length = length + 2
        elseif curByte > 128 then
            byteCount = 2  -- 双字节字符
            length = length + 2
        else
            byteCount = 1  -- 单字节字符
            length = length + 1
        end
     
        i = i + byteCount
        if i > #inputstr then
            break
        end
    end
    return length
end

function g_decodeURI(s)
    s = string.gsub(s, '%%(%x%x)', function(h) 
        return string.char(tonumber(h, 16)) 
    end)
    return s
end

function g_encodeURI(s)
    s = string.gsub(s, "([^%w%.%- ])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    return string.gsub(s, " ", "+")
end



function filter_spec_chars(s)  
    if true then
        return false
    end
    local ss = {}  
    for k = 1, #s do  
        local c = string.byte(s,k)  
        if not c then break end  
        if (c>=48 and c<=57) or (c>= 65 and c<=90) or (c>=97 and c<=122) then  
            table.insert(ss, string.char(c))  
        elseif c>=228 and c<=233 then  
            local c1 = string.byte(s,k+1)  
            local c2 = string.byte(s,k+2)  
            if c1 and c2 then  
                local a1,a2,a3,a4 = 128,191,128,191  
                if c == 228 then a1 = 184  
                elseif c == 233 then a2,a4 = 190,c1 ~= 190 and 191 or 165  
                end  
                if c1>=a1 and c1<=a2 and c2>=a3 and c2<=a4 then  
                    k = k + 2  
                    table.insert(ss, string.char(c,c1,c2))  
                end  
            end  
        end  
    end  
    return  #table.concat(ss) ~= #s
end

function g_setBaoWuName(node,configid)
    local quil = {
        2773,2774,2775
    }
    local localData = g_tab("TAB_Item",configid)
    local attData = g_tab("TAB_Treasure",configid)
    node:setString("["..g_getStrById(quil[attData.Grade]).."]"..localData.s_Name)

end


--本地战报
function g_playLocalReport(reportid)
    reportid = "report_"..reportid
    dump(reportid)
    local battledata
    g_checkResNeedReplay(reportid)
    if cc.FileUtils:getInstance():isFileExist(reportid) then
        battledata = cc.FileUtils:getInstance():getStringFromFile(reportid)
    end
    battledata = UILine:getBattleData({data = strToTable(battledata)})
    g_openDlgWithName("UIFight", DlgManager._ui, {battleData = battledata}, 9999)
end


function g_opendownload_small_packUI(uiName,uType)
    -- if not g_highthanversion("1.2.13") then
    --     return
    -- end
    if device.platform == "android" then
        return
    end
    if not g_dowload_small_net_data then
        return
    end

    if not g_dowload_small_net_data.downurls then
        return
    end

    if not #g_dowload_small_net_data.downurls == 0 then
        return
    end

    if g_manager:find("TAB_ActivityDescribe") then
        return
    end
    if GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) ~= "ok" then -- 特效资源没有下载完 所有小包没有下载完 临时小包数量   (其他情况可能不是没小包，就是没资源)
        g_openDlgWithName("UIDownloadReward",DlgManager._tips)
        g_closeDlgWithName(uiName)
        g_closeAllMoreDlgWithName(uiName)
        print(debug.traceback())

        if uType == "AViewBase" or uType == "ActBase" then
            g_scheduleNodeAction(g_manager,function ()
                g_closeDlgWithName("UIActivityTitle")
                g_closeDlgWithName("UIWelfareTitle")
            end)
            
        end
        return
    end

end

function g_dowload_small_pack( ... )
    if g_downloadsmallpack_check() then
        g_begin_small_pack_download(1)
    end
end

function g_highthanversion(version)
    local curVersion = version
    local bigVersion = g_getBigVersionId()--安装包版本
    print(bigVersion)
    local higherVersion = false
    if bigVersion and curVersion and string.utf8len(bigVersion)>0 and string.utf8len(curVersion)>0 then
        local bigVersionList = string.split(bigVersion, ".")
        local bigCurVersion = string.split(curVersion, ".")
        for i=1,3 do
            if tonumber(bigVersionList[i]) > tonumber(bigCurVersion[i]) then
                higherVersion = true
                break
            elseif tonumber(bigVersionList[i]) < tonumber(bigCurVersion[i]) then
                higherVersion = false
                break
            end
        end
    end

    
    return higherVersion
end

function g_downloadsmallpack_check( ... )
    if device.platform == "ios" then
        return
    end
    if g_is_ios_check then
        return
    end
    if g_is_downing then
        return
    end
    -- if not g_highthanversion("1.2.13") then
    --     return
    -- end
    if g_dowload_small_net_data and g_dowload_small_net_data.downurls and #g_dowload_small_net_data.downurls>0 then
    else
        return
    end

    if not cc.FileUtils:getInstance():isFileExist("src/small_pack1") then --如果清除缓存了  重新设置下载标记 重新下载小包
        for i=1,10 do
            GameUserDefault.setString("play_down_load"..i,"no")
            GameUserDefault.setString("is_compressed"..i,"no")
        end
    end

    if GameUserDefault.getString("is_compressed"..#g_dowload_small_net_data.downurls) == "ok" then
        return
    end

    if sdk_is_in_wifi and not sdk_is_in_wifi() and g_player and g_player.lv and g_player.lv >=14 then -- 不在wifi情况下
         g_openDlgWithName("UISureAgain"):setData("当前没有链接wifi，是否继续下载",function ( ... )
            g_begin_small_pack_download(1)
         end)
        return
    end
    return true
end

function g_begin_small_pack_download(index)
    if not g_dowload_small_net_data then
        return
    end
    if not g_dowload_small_net_data.downurls[index] then
        return
    end
    local function onError ( errcode)
        -- body
        print("--------onError---",errcode)
        g_is_downing = false
        g_begin_small_pack_download(index+1)
    end

    local function onProgress ( percent )
        print("percent",percent)
        g_is_downing = true
        if percent == 100 then
            g_begin_small_pack_download(index+1)
            print("包下载成功,等待解压,开始下载下一个包:",index)
            if index == #g_dowload_small_net_data.downurls then
                g_is_downing_over = true
                if g_manager:find("UIDownloadReward") then
                    g_manager:find("UIDownloadReward"):setPercentInfo(99,index)
                end
            end
        else
            if g_manager:find("UIDownloadReward") then
                g_manager:find("UIDownloadReward"):setPercentInfo(percent,index)
            end
        end
    end

    local function onSuccess ( ... )
        print("包下载并且解压成功:",index)
        -- g_begin_small_pack_download(index+1)
        if index == #g_dowload_small_net_data.downurls then
            g_is_commpress_over = true
            if g_manager:find("UIDownloadReward") then
                g_manager:find("UIDownloadReward"):setPercentInfo(100,index)
            end
            
            GameUserDefault.setString("is_compressed"..index,"ok")            
        end
    end
    if GameUserDefault.getString("play_down_load"..index) == "ok" and GameUserDefault.getString("is_compressed"..index) == "ok" then
        index = index + 1
        g_begin_small_pack_download(index)
    else
        print("downurls",g_dowload_small_net_data.downurls[index].packurl)
        local assetsManager = cc.AssetsManager:new(index,g_dowload_small_net_data.downurls[index].packurl,
        g_dowload_small_net_data.packverurl,
         cc.FileUtils:getInstance():getWritablePath().."resource/")
    -- 保留所有权，该方法会增加Ref对象的引用计数  
        assetsManager:setDelegate(onError, cc.ASSETSMANAGER_PROTOCOL_ERROR )  
        assetsManager:setDelegate(onProgress, cc.ASSETSMANAGER_PROTOCOL_PROGRESS)  
        assetsManager:setDelegate(onSuccess, cc.ASSETSMANAGER_PROTOCOL_SUCCESS )  
        assetsManager:retain()  
        assetsManager:checkUpdate()
    end
       
    print("1111")
    
end


function g_decodeAllResourse( ... )
    local needReplaceRes = {}
    if ANDROIDNEWCODE then
      for i,v in pairs(g_duizhaobiao) do
            if cc.FileUtils:getInstance():isFileExist(v.now) then
               elseif string.find(v.now,"res/icon/ItemSmall/") then
                    table.insert(needReplaceRes,v)
               elseif string.find(v.now,"res/plist/") then
                   table.insert(needReplaceRes,v)
               elseif string.find(v.now,"res/common_bg/") then
                   table.insert(needReplaceRes,v)
               -- elseif string.find(v.now,"res/ccs/") then
               --     table.insert(self.needReplaceRes,v)
               elseif string.find(v.now,"res/icon/Item") then
                table.insert(needReplaceRes,v)
               elseif string.find(v.now,"res/icon/ActivitySkin/") then
                table.insert(needReplaceRes,v)
               elseif string.find(v.now,"res/icon/HeroQuality/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/Support/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/TipsQuality/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIActivityBg/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIActivityNewHero/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIAttribute/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIChampion/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIContest/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIFight/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIGuild/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIIsland/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIMain/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIMaze/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UISeverFightMain/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UISvip/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITitle/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITower/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITowerChoice/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITreasureSuit/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITowerPur/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UITreasure/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIUpdate/") then
                table.insert(needReplaceRes,v)
            elseif string.find(v.now,"res/icon/UIWarMain/") then
                    table.insert(needReplaceRes,v)
       --         elseif string.find(v.now,"res/firstfight/") then
       --             table.insert(self.needReplaceRes,v)
       --         elseif string.find(v.now,"res/imagesi/") then
       --             table.insert(self.needReplaceRes,v)
       --         elseif string.find(v.now,"res/plisti/") then
       --             table.insert(self.needReplaceRes,v)
       --         elseif string.find(v.now,"res/common_bgi/") then
       --             table.insert(self.needReplaceRes,v)
       --         elseif string.find(v.now,"res/ccsi/") then
       --             table.insert(self.needReplaceRes,v)
       --         elseif string.find(v.now,"res/iconi/") then
       --             table.insert(self.needReplaceRes,v)
               elseif string.find(v.now,"res/fnt/") then
                   table.insert(needReplaceRes,v)
       --         elseif string.find(v.now,"res/slizhi/") then
       --             table.insert(self.needReplaceRes,v)
               elseif string.find(v.now,"res/images/") then
                table.insert(needReplaceRes,v)
               elseif string.find(v.now,"res/maps/") then
                table.insert(needReplaceRes,v)
       --         elseif string.find(v.now,"res/mapsi/") then
       --           table.insert(self.needReplaceRes,v)
               elseif string.find(v.now,"res/uieffect/") then
                table.insert(needReplaceRes,v)
               elseif string.find(v.now,"src/") then
                if string.find(v.now,"src/data/") then
                elseif string.find(v.now,"src/datai/") then
                elseif string.find(v.now,"src/version") then
                elseif string.find(v.now,"src/main") then
                else
                    table.insert(needReplaceRes,v)
                end
            end
        end
    else
    for i,v in ipairs(g_duizhaobiao) do
        if cc.FileUtils:getInstance():isFileExist(v.now) then
        elseif string.find(v.now,"res/images/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/plist/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/common_bg/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/ccs/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/icon/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/firstfight/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/imagesi/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/plisti/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/common_bgi/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/ccsi/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/iconi/") then
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/fnt/") then 
            table.insert(needReplaceRes,v)
        elseif string.find(v.now,"res/slizhi/") then 
            table.insert(needReplaceRes,v)
        end
    end
    end
    return needReplaceRes
end

function g_rmdir(path)
    if CCFileUtils:getInstance():isDirectoryExist(path) then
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
end


function g_playerVideo(panel,path,func)
    if cc.FileUtils:getInstance():isFileExist(path) then
    else
        checkResNeedReplay(path)
    end
    if device.platform == "windows" then
        func()
    end
    local visibleSize = cc.Director:getInstance():getVisibleSize()
    local videoPlayer = ccexp.VideoPlayer:create() --创建
    if device.platform == "ios" then
        local function onVideoEventCallback(sener,eventType)--播放完成回调
            if tonumber(eventType) == ccexp.VideoPlayerEvent.COMPLETED then
                videoPlayer:stop()
                g_scheduleNodeAction(g_manager, function( ... )
                    videoPlayer:removeFromParent()
                    func()
                end,0.01)
            elseif tonumber(eventType) == ccexp.VideoPlayerEvent.PAUSED then
                videoPlayer:stop()
                g_scheduleNodeAction(g_manager, function( ... )
                    videoPlayer:removeFromParent()
                    func()
                end,0.01)
            end
        end
        videoPlayer:addEventListener(onVideoEventCallback)
    else
        local function onVideoEventCallback(sener,eventType)--播放完成回调
            if eventType == ccexp.VideoPlayerEvent.COMPLETED then
                videoPlayer:removeFromParent()
                func()
            elseif eventType == ccexp.VideoPlayerEvent.PAUSED then
                videoPlayer:removeFromParent()
                func()
            end
        end
        videoPlayer:addEventListener(onVideoEventCallback)
    end
    
    videoPlayer:setPosition(cc.p(display.cx, display.cy))
    videoPlayer:setAnchorPoint(cc.p(0.5, 0.5))
    videoPlayer:setContentSize(cc.size(display.width, display.height))
    videoPlayer:setFileName(path)--资源文件位置
    if device.platform == "ios" then
    else
        videoPlayer:setKeepAspectRatioEnabled(true)
        videoPlayer:setTouchEnabled(false)
        videoPlayer:setFullScreenEnabled(true)
    end
    videoPlayer:setVisible(true)
    panel:addChild(videoPlayer)
    panel:show()
    videoPlayer:play()
end

function g_needReplaceRes()
    if ANDROIDNEWCODE then
        for i,v in pairs(g_duizhaobiao) do
        if string.find(v.now,"icon/UIActivity/") then
            g_decode_duizhaobiao("icon/UIActivity/",v.now,v.new,v.twoKey)
        elseif string.find(v.now,"icon/UIRechargeTitle") then
            g_decode_duizhaobiao("icon/UIRechargeTitle",v.now,v.new,v.twoKey)
        elseif string.find(v.now,"icon/UIRank") then
            g_decode_duizhaobiao("icon/UIRank",v.now,v.new,v.twoKey)
        elseif string.find(v.now,"icon/ActivityArtifact") then
            g_decode_duizhaobiao("icon/ActivityArtifact",v.now,v.new,v.twoKey)
        elseif string.find(v.now,"icon/Box") then
            g_decode_duizhaobiao("icon/Box",v.now,v.new,v.twoKey)
        elseif string.find(v.now,"res/Default/") then
            g_decode_duizhaobiao("res/Default/",v.now,v.new,v.twoKey)
        end
    end
    else
        for i,v in ipairs(g_duizhaobiao) do
            if string.find(v.now,"icon/UIActivity/") then
                g_checkResNeedReplay(v.now)
            elseif string.find(v.now,"icon/UIRechargeTitle") then
                g_checkResNeedReplay(v.now)
            elseif string.find(v.now,"icon/UIRank") then
                g_checkResNeedReplay(v.now)
            elseif string.find(v.now,"icon/ActivityArtifact") then
                g_checkResNeedReplay(v.now)
            elseif string.find(v.now,"icon/Box") then
                g_checkResNeedReplay(v.now)
            elseif string.find(v.now,"res/Default/") then
                g_checkResNeedReplay(v.now)
            end
        end
    end

    g_getdecode("res/icon/HeroSee/herosee_224071.png")
    g_getdecode("res/icon/HeadFrame/headframe_bg.png")
    g_getdecode("res/icon/UIHookPassReward/passreward_bg_1.png")
    g_getdecode("res/icon/UIHookPassReward/passreward_bg_2.png")

    g_getdecode("res/seffect/seffect_225161101112.png")
    g_getdecode("res/seffect/seffect_525112101112.png")
    g_getdecode("res/seffect/seffect_625011101112.png")
    g_getdecode("res/seffect/seffect_625011101113.png")
    g_getdecode("res/seffect/seffect_625011101114.png")

    g_getdecode("res/icon/UIExped/exped_name_1.png")
    g_getdecode("res/icon/UIExped/exped_name_2.png")
    g_getdecode("res/icon/UIExped/exped_name_3.png")
    g_getdecode("res/icon/UIExped/exped_name_4.png")
    g_getdecode("res/icon/UIExped/exped_name_5.png")
    g_getdecode("res/icon/UIExped/exped_name_6.png")

    g_getdecode("res/icon/Item/item_8001.png")
    g_getdecode("res/icon/Item/item_8002.png")
    g_getdecode("res/sanim/Item/sanim_1002.png")

    for i,v in ipairs(g_tabSrc('TAB_Plural')) do
        g_getdecode(v.s_Name)
    end
end

--设置默认阵容
function g_setDefaultLinetype(linetype)
    local needset = true
    for i,v in ipairs(g_player.lineups[linetype][1].heroid) do
        if v > 0 and HeroCache.getHeroInfo(v) then
            needset = false
            break
        end
    end
    if needset then
        local lineup = g_player.lineups[1][1]
        local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
        readerline.lineuptype = linetype
        readerline.index = 0
        readerline.formationid = lineup.formationid
        readerline.weaponid = lineup.weaponid
        readerline.heartenid = lineup.heartenid
        readerline.relieferid = lineup.relieferid
        for i,v in ipairs(lineup.heroid) do
            readerline.heroid:append(v)
        end
        for i,v in ipairs(lineup.cards) do
            readerline.cards:append(v)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
    end
end

function g_getReaderLinetype(linetype)
    local lineup = g_player.lineups[linetype][1]
    local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
    readerline.index = 0
    readerline.lineuptype = lineup.lineuptype
    readerline.formationid = lineup.formationid
    readerline.weaponid = lineup.weaponid
    readerline.heartenid = lineup.heartenid
    readerline.relieferid = lineup.relieferid
    for i,v in ipairs(lineup.heroid) do
        readerline.heroid:append(v)
    end
    for i,v in ipairs(lineup.cards) do
        readerline.cards:append(v)
    end
    return readerline
end

function g_getChatExtTime(channel)
    for i,v in ipairs(g_tabSrc("TAB_ExtraInterval")) do
        if  v.Channel == channel and g_player.levelid >=v.u_Level[1] and g_player.levelid<=v.u_Level[2] then
            if v.Vip and v.Vip <= g_player.vipLv then
                return 0
            else    
                return v.ExtraInterval
            end    
        end    
    end
   
    return 0
end    

function g_unloadCompleteT(path, tabname, index)
    if g_isFileExist(path..'/'..tabname..'_'..index..".lua") then
        _G[tabname] = nil
        package.loaded[path..'/'..tabname..'_'..index] = nil
        return g_unloadCompleteT(path, tabname, index + 1) 
    end
end

function g_reloadLanguage( ... )
    if g_is_ios_check then
    else
        for k,v in pairs(g_readyload_tabs) do
            if k == 'TAB_local' then
            else
                if g_language == 'cn' then
                    g_unloadCompleteT("src/data", k, 1)
                else
                    if (FAXINGNAME == 'xmttw' or FAXINGNAME == "xmttw2") and g_language == 'th' then
                        g_unloadCompleteT("src/data", k, 1)
                    else
                        g_unloadCompleteT("src/data"..g_language, k, 1)
                    end
                end
            end
        end
        g_readyload_tabs = {}
        if LocalData then
            LocalData.myLocalDatas = {}
        end
    end
end

function g_str_i188n(str)
    if string.find(str, 'http') then
        return str
    end
    local simbl = '∑'
    if FAXINGNAME == 'xmt' or FAXINGNAME == 'xmt2' or FAXINGNAME == 'xmt3' or FAXINGNAME == "xmt4" then
        simbl = '='
    end
    local strs = string.split(str, simbl)
    if #strs > 1 then
        local langen = ''
        local langch = ''
        for i,v in ipairs(strs) do
            local simb = '∅'
            if FAXINGNAME == 'xmt' or FAXINGNAME == 'xmt2' or FAXINGNAME =='xmt3' or FAXINGNAME == "xmt4" then
                simb = '-'
            end
            local langs = string.split(v, simb)
            if langs[1] == 'cn' then
                langch = langs[2]
            end
            if langs[1] == 'en' then
                langen = langs[2]
            end
            if langs[1] == g_language then
                return langs[2]
            end
        end
        if langen ~= '' then
            return langen
        end
        if langch ~= '' then
            return langch
        end
    else
        return str
    end
end

function g_checkVersion(curVersion)
    if not curVersion then
        return true
    end
    local bigVersion = g_getVersionId()--当前版本
    local higherVersion = false
    if bigVersion and curVersion and string.utf8len(bigVersion)>0 and string.utf8len(curVersion)>0 then
        local bigVersionList = string.split(bigVersion, ".")
        local bigCurVersion = string.split(curVersion, ".")
        for i=1,3 do
            if tonumber(bigVersionList[i]) > tonumber(bigCurVersion[i]) then
                higherVersion = true
                break
            elseif tonumber(bigVersionList[i]) < tonumber(bigCurVersion[i]) then
                higherVersion = false
                break
            end
        end
    end
    return bigVersion
end  

function g_price_sell2off(node, off)
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        node:setString(''..((10-off)*10)..'%off')
    elseif FAXINGNAME == "xmttw" or FAXINGNAME =="xmttw2" then
        if g_language == "en" then
            node:setString(string.format(g_getStrById(951), off * 10).."%")
        else
            node:setString(string.format(g_getStrById(951), off * 10).."%")
        end
    else
        node:setString(string.format(g_getStrById(951), off))
    end
end

function g_handlerSyncHeroinfo()
    if g_need_sync_heroinfo then
        g_need_sync_heroinfo = nil
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BAG_REQ)
    end
end

-- 截取字符串
function g_StringHelper_GetBytes(char)
   if not char then
      return 0
   end
   local code = string.byte(char)
   if code < 127 then
      return 1
   elseif code <= 223 then
      return 2
   elseif code <= 239 then
      return 3
   elseif code <= 247 then
      return 4
   else
      -- 讲道理不会走到这里^_^
      return 0
   end
end

function g_StringHelper_Sub(str, startIndex, endIndex)
   local tempStr = str 
   local byteStart = 1 -- string.sub截取的开始位置
   local byteEnd = -1 -- string.sub截取的结束位置
   local index = 0  -- 字符记数
   local bytes = 0  -- 字符的字节记数

   startIndex = math.max(startIndex, 1)
   endIndex = endIndex or -1
   while string.len(tempStr) > 0 do     
      if index == startIndex - 1 then
         byteStart = bytes+1;
      elseif index == endIndex then
         byteEnd = bytes;
         break;
      end
      bytes = bytes + g_StringHelper_GetBytes(tempStr)
      tempStr = string.sub(str, bytes+1)

      index = index + 1
   end
   return string.sub(str, byteStart, byteEnd)
end

-- 判断英雄是否有专属
function g_checkHeroHaveExc(configid)
    if not g_all_have_exc then
        g_all_have_exc = g_all_have_exc or {}
        for i,v in ipairs(g_tabSrc("TAB_Exclusive")) do
            table.insert(g_all_have_exc,v.Hero)
        end
    end
    return tabIndexOf(g_all_have_exc,configid)
    
end

function g_name_check_Tai(str)
    local newstr = g_encodeURI(str)
    print("newsdddsdsdstr...",newstr)
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        local zz = string.split(newstr,"%")
        local ee = "" 
        if string.find(newstr,"%%") then
            ee = "@"..table.concat(zz,"")
        else
            ee = "@".. "#" ..table.concat(zz,"")
        end
        return ee ,string.len(ee)
    end
    return newstr ,string.len(newstr)
end
function g_racetype_seven_open()
    for i,v in ipairs(HeroCache.heroInfo) do
        if g_tab("TAB_Hero", v.configid, 'HeroRace') == 7 then
            return true
        end
    end
    local herocfg = {}
    for i,v in ipairs(g_tabSrc('TAB_Hero')) do
        if v.HeroRace == 7 then
            table.insert(herocfg, 1)
        end
    end
    local actcfg = {}
    for i,v in ipairs(ActivityCache.gethandbookData()) do
        if type(v) == 'number' and not table.indexOf(actcfg, v) and g_tab("TAB_Hero", v, 'HeroRace') == 7 then
            table.insert(actcfg, v)
        end
    end
    dump(herocfg)
    dump(actcfg)
    if #herocfg == #actcfg then
        return false
    end
    return true
end

function g_name_check_Tai(str)
    local newstr = g_encodeURI(str)
    print("newsdddsdsdstr...",newstr)
    -- local zz = string.split(newstr,"%")
    -- local ee = "" 
    -- if string.find(newstr,"%%") then
    --     ee = "@"..table.concat(zz,"")
    -- else
    --     ee = "@".. "#" ..table.concat(zz,"")
    -- end
    return newstr ,string.len(newstr)
    end

function g_name_decode(str)
    -- print("sssssssss",str)
    -- print(string.find(str,"@"))
    if string.find(str,"@") and not string.find(str,"#") then
        str =  string.gsub(str,"@","")
        str =  string.gsub(str,"#","")
        str =  string.gsub(str,"%%","")
        local len = string.len(str)
        local stssss = ""
        for i=1,len do
            if i % 2 == 1 then
                stssss = stssss .. "%" .. string.sub(str, i,i)
            else
                stssss = stssss .. string.sub(str, i,i)
            end
        end
        local kl = g_decodeURI(stssss) 
        kl =  string.gsub(kl,"%%","")
        kl =  string.gsub(kl,"@","")
        return kl
    else
        str =  string.gsub(str,"@","")
        str =  string.gsub(str,"#","")
        return g_decodeURI(str)
    end
end

function g_lang_classtype()
    for i,v in ipairs(g_tabSrc('TAB_LanguageClass')) do
        if v.s_Type == g_language then
            return i
        end
    end
    return 1
end

function g_now_time()
    return g_server_time or socket.gettime()
end

function g_skyEye_system(id,chattype,channel,content,func)
    if not chattype or chattype == "" or chattype == 0 then
        chattype = "null"
    end
    dump(chattype)
    local data = 
        {
            id= "1b88",
            data= {
                {
                    id = g_guid(),
                    from = {
                        playerId = g_player.id,
                        userId = g_sdkUserId,
                        nickname = g_player.name,
                        level = g_player.lv,
                        vipLevel = g_player.vipLv,
                        zoneId = g_serverid,
                        serverId = g_sdkChannelId or 0,
                        extra = "null"
                    },
                    to= chattype,
                    channel= channel,
                    content= content,
                    ip= g_sdk_ip,
                    extra= "null"
                }
            }
        }
    local url = "http://api.gamegs.cn:8743/api/v1/chat/receive"
    g_httpPost(url,data,function ( type,response )
        if response then
            local str = response
            str = string.gsub(str,"\\","")
            str = string.gsub(str,"http://","")
            local info = {json.decode(str)}
            if info[1].data[1] and info[1].data[1].status then
                if tonumber( info[1].data[1].status ) == 0 or  info[1].data[1].status == "0" then
                    dump("消息验证")
                    func()
                end
            else
                func()
            end
        end          
    end,nil,func)
    
end


function g_guid()
    local seed={'0','1','2','3','4','5','6','7','8','9','a','b','c','d','e','f'}
    local tb={}
    for i=1,32 do
        table.insert(tb,seed[math.random(1,16)])
    end
    local sid=table.concat(tb)
    return string.format('%s-%s-%s-%s-%s',
        string.sub(sid,1,8),
        string.sub(sid,9,12),
        string.sub(sid,13,16),
        string.sub(sid,17,20),
        string.sub(sid,21,32)
    )
end

function g_checkShowSvip(vip,showType)
    if vip < 0 then
        return "V"
    end    
    if vip >g_tab("TAB_GlobleValue",10393,"Value") then
        return "S"..vip-g_tab("TAB_GlobleValue",10393,"Value")
    end
    if showType == 1 then
        return "V"..vip  
    elseif  showType == 2 then
        return vip 
    else  
        return "V"..vip  
    end    
end

function g_checkOneDay(time)
    return os.date("%Y%m%d",time) == os.date("%Y%m%d",g_server_time)
end


function ExtendGameObject(nodes)

end

function logError(...)
    print(...)
end

function g_add_UITexture(uiParend,heroPanel,heroId,func,dragNode,modelSize,skinId,showImgClearly)

end