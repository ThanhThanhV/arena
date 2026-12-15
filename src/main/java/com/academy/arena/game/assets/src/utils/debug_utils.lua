
local KEY_F6 = 52
local KEY_F7 = 53
local KEY_F8 = 54
local KEY_F9 = 55
local KEY_F10 = 56
local KEY_F11 = 57
local KEY_F12 = 58
local KEY_M = 136
local KEY_W = 146
local KEY_S = 142
local KEY_A = 124
local KEY_D = 127 
local KEY_CTRL = 14 
local KEY_SHIFT = 12 
local KEY_ALT = 16 
local KEY_Z = 149 
local KEY_X = 147 
local KEY_B = 125
local KEY_C = 126 
local KEY_V = 145
local KEY_NUM1 = 77
local KEY_NUM2 = 78
local KEY_NUM3 = 79
local KEY_NUM4 = 80
local KEY_NUM5 = 81
local KEY_NUM6 = 82
local KEY_NUM7 = 83
local KEY_ESC = 6
local KEY_L = 135
local KEY_W = 146
local KEY_I = 132
local KEY_P = 139
local KEY_Q = 140
local KEY_E = 128
local KEY_K = 134


local exDirPath = "G:/client/xinyoulingdong/01_project/PokemonAdventure/win32/res/"
function encodeMp3(path)
    local iter, dir_obj = lfs.dir(path)
    while true do
        local dir = iter(dir_obj)
        if dir == nil then break end
        if dir ~= "." and dir ~= ".." then
            local curDir = path..dir
            local mode = lfs.attributes(curDir, "mode") 
            if mode == "directory" then
                encodeMp3(curDir.."/")
            elseif mode == "file" then
                if string.find(curDir,"mp3") then
                    local newCurDir = string.gsub(curDir,".mp3","")
                    cc.ZipUtils:EncryptStrFile(curDir,newCurDir,"ABCDEFGHIJKLMN")
                    cc.FileUtils:getInstance():removeFile(curDir)
                elseif string.find(curDir,"mp4") then
                    local newCurDir = string.gsub(curDir,".mp4","")
                    cc.ZipUtils:EncryptStrFile(curDir,newCurDir,"ABCDEFGHIJKLMN")
                    cc.FileUtils:getInstance():removeFile(curDir)
                end
            end
        end
    end
end

function t_autoTestMonster()
    if t_test_monster_group then
        local lG = function(configid)
            for i,v in ipairs(HeroCache.heroInfo) do
                if v.configid == configid then
                    return v.id
                end
            end
        end
       if t_test_monster_list.index <= #t_test_monster_list.list then
            local each = t_test_monster_list.list[t_test_monster_list.index]
            for i,v in ipairs(t_test_monster_group[each[1]][1]) do
                if not lG(v.configid) then
                    local reader = item_pb.MSG_ITEM_DEBUG_REQ()
                    reader.configid = v.configid
                    reader.count = 1
                    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_DEBUG_REQ,reader)
                end
            end
            for i,v in ipairs(t_test_monster_group[each[2]][2]) do
                if not lG(v.configid) then
                    local reader = item_pb.MSG_ITEM_DEBUG_REQ()
                    reader.configid = v.configid
                    reader.count = 1
                    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_DEBUG_REQ,reader)
                end
            end
            g_delay(1, function()
                NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BAG_REQ)
            end)
            g_delay(3, function()
                -- 主线
                local lineup = g_player.lineups[1][1]
                for i,v in ipairs(lineup.heroid) do
                    lineup.heroid[i] = 0
                end
                for i,v in ipairs(t_test_monster_group[each[1]][1]) do
                    local reader = hero_pb.MSG_HERO_AUTO_UP_REQ()
                    reader.heroid = lG(v.configid)
                    if reader.heroid then
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_UP_REQ,reader)
                        lineup.heroid[v.pos] = reader.heroid
                    end
                end
                local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
                for i,v in ipairs(lineup.heroid) do
                    readerline.heroid:append(v)
                end
                readerline.lineuptype = 1
                readerline.index = 0
                readerline.formationid = lineup.formationid
                readerline.weaponid = lineup.weaponid
                readerline.heartenid = lineup.heartenid
                readerline.relieferid = lineup.relieferid
                NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)

                -- 竞技场防守
                local lineup = g_player.lineups[6][1]
                for i,v in ipairs(lineup.heroid) do
                    lineup.heroid[i] = 0
                end
                for i,v in ipairs(t_test_monster_group[each[2]][2]) do
                    local reader = hero_pb.MSG_HERO_AUTO_UP_REQ()
                    reader.heroid = lG(v.configid)
                    if reader.heroid then
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_UP_REQ,reader)
                        lineup.heroid[v.pos] = reader.heroid
                    end
                end
                local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
                for i,v in ipairs(lineup.heroid) do
                    readerline.heroid:append(v)
                end
                readerline.lineuptype = 6
                readerline.index = 0
                readerline.formationid = lineup.formationid
                readerline.weaponid = lineup.weaponid
                readerline.relieferid = lineup.relieferid
                readerline.heartenid = lineup.heartenid
                NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
            end)

            --主线 VS 竞技场防守
            g_delay(5, function()
                NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_CONSULT_REQ)
            end)

            g_closeDlgWithName('UIArenaEnd')
       end
       t_test_monster_list.index = t_test_monster_list.index + 1
   end
end

local pro = 'win32moyaUSA-RC'
local keypath = {}
local dirs = {
    'ccsfr', 'ccsgr', 
    'common_bgfr', 'common_bggr', 
    'iconfr', 'icongr', 
    'imagesfr', 'imagesgr', 
    'plistfr', 'plistgr', 
    'uieffectfr', 'uieffectgr'
}
function getdirpath(path, key)
    local iter, dir_obj = lfs.dir(path)
    while true do
        local dir = iter(dir_obj)
        if dir == nil then break end
        if dir ~= "." and dir ~= ".." then
            local curDir = path..dir
            local mode = lfs.attributes(curDir, "mode") 
            if mode == "directory" then
                getdirpath(curDir.."/", key)
            elseif mode == "file" then
                keypath[key] = keypath[key] or {}
                table.insert(keypath[key], string.split(curDir,pro..'/')[2])
            end
        end
    end
end

function initDebugTools()

    local listener = cc.EventListenerKeyboard:create()
    listener:registerScriptHandler(function(keyCode)
        print("keyCode = " .. keyCode)

        if device.platform == "android" or device.platform == "ios"  then
        else
            if keyCode == KEY_F1 then
                for k,v in pairs(dirs) do
                    getdirpath("E:/Advence/01_project/"..pro.."/res/"..v..'/', v)
                end
                dump(keypath)
                local filec = 'local keypath = '..tableToStr(keypath)..' return keypath'
                local writefile = io.open("E:/Advence/01_project/"..pro.."/src/i188.lua","w+")
                writefile:write(filec)
                writefile:close()
                print("文件写入完毕")
            elseif keyCode == KEY_F8 then
                -- reRequire("init","utils.init")
                reloadAllSrc()
                print("重新载入代码文件完毕")
            elseif keyCode == KEY_F9 then

                local data = cc.FileUtils:getInstance():getStringFromFile(g_getdecode("debug_test.lua"))
                local func, msg = loadstring(data)
                if func then
                    func()
                else
                    print(msg)
                end
            elseif keyCode == 28 then -- + sound
                local sound = math.min(1,AudioUtils.getMusicVolume() + 0.1)
                AudioUtils.setMusicVolume(sound)
            elseif keyCode == 29 then -- - sound
                local sound = math.max(0.1,AudioUtils.getMusicVolume() - 0.1)
                AudioUtils.setMusicVolume(sound)
            elseif keyCode == KEY_A then
                local reader = faction_pb.MSG_FACTION_BATTLE_DEBUG_REQ()
                reader.command = 1
                NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BATTLE_DEBUG_REQ,reader)

            elseif keyCode == KEY_S then
                local reader = faction_pb.MSG_FACTION_BATTLE_DEBUG_REQ()
                reader.command = 2
                NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BATTLE_DEBUG_REQ,reader)
            elseif keyCode == KEY_D then
                local reader = faction_pb.MSG_FACTION_BATTLE_DEBUG_REQ()
                reader.command = 3
                NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BATTLE_DEBUG_REQ,reader)
            elseif keyCode == 130 then
                g_openDlgWithName("UIDebug",DlgManager._touchLayer)
            elseif keyCode == KEY_W then
                g_openTips("已经关闭新手引导")
                -- GuideMessage.isInitGuide = false
                -- g_manager:getStudyLayer():removeAllChildren()
                g_closeDlgWithName("UIGuildTask")
                g_closeDlgWithName("UIWeakGuide")
                local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
                reader.guidid2 = 0
                reader.guidid = 9999
                g_is_guide_task = false
                g_learn_id = 9999
                -- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
                g_isNotShowGuide = true
            elseif keyCode == KEY_B then
                g_openTips("开启新手引导")
                -- GuideMessage.isInitGuide = true
                -- g_learn_id = 1001
                -- g_closeDlgWithName("UIGuildTask")
                g_isNotShowGuide = false
                g_checkNeedGuildTask()
            elseif keyCode == 136 then
                local uiDebug = g_manager:find("UIDebug")
                if uiDebug then
                    uiDebug.mIndex = uiDebug.mIndex or 0
                    uiDebug.mIndex = uiDebug.mIndex + 1
                    if uiDebug.mIndex >= 10 then
                        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_DEBUG_JSON_REQ)
                        uiDebug.mIndex = 0
                    end
                end
            -- elseif keyCode == 32 then
                -- local ui = DlgManager[DlgManager._touchLayer]:getChildByTag(555888555)
                -- if ui then
                --     DlgManager[DlgManager._touchLayer]:removeChildByTag(555888555)
                -- else
                --     package.loaded["src.app.util.UIGuideDebug"] = nil
                --     local UIGuideDebug = g_requireByDecode("src.app.util.UIGuideDebug")
                --     local UIGuideDebug = UIGuideDebug:new()
                --     UIGuideDebug:setTag(555888555)
                --     DlgManager[DlgManager._touchLayer]:addChild(UIGuideDebug)
                -- end
            elseif keyCode == KEY_I then
                g_auto_fight_count = nil
                NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_CONSULT_REQ)
            elseif keyCode == KEY_P then
                if g_manager:find("UIMyHero") then
                    local reader = hero_pb.MSG_HERO_AUTO_UP_REQ()
                    reader.heroid = g_manager:find("UIMyHero").heroData.id
                    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_UP_REQ,reader)
                end
            elseif keyCode == 56 then
                local reader = player_pb.MSG_PLAYER_ENTER_SECEN_REQ()
                reader.channel = tonumber(g_sdkChannelId)
                reader.language = g_language
                NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ENTER_SECEN_REQ,reader)
                g_closeDlgWithName("UIFirstFight")
                g_closeDlgWithName("FirstFightUI")
                g_openDlgWithName("UILoading")
            elseif keyCode == 47 then
                encodeMp3(exDirPath)
            elseif keyCode == KEY_L then
                local ui = g_manager:find('UIFight')
                if ui then
                    local battledata = UILine:getBattleData({data = g_manager:find("UIFight").battleData})
                    GameUserDefault.saveLocalData("战斗录像",battledata)
                else
                    g_openTips('请在回放界面保存录像')
                end
            elseif keyCode == KEY_Q then
                if g_manager:find('UITheFirst') then
                    g_manager:find('UITheFirst'):closeUI()
                end
                g_closeDlgWithName('UIGuideFirst')
                g_openDlgWithName("UIRole")
            elseif keyCode == KEY_E then
                g_auto_fight_count = 1
                g_left_win = 0
                g_right_win = 0
                for i=1,200 do
                    g_scheduleNodeAction(g_manager, function ( ... )
                        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_CONSULT_REQ)
                    end, 0.01)
                end
            elseif keyCode == KEY_K then
                t_test_monster_group    = {}
                t_test_monster_list     = {list = {}, index = 1}
                local group     = {{}, {}}
                local postion   = {}
                local index     = 0
                for i,v in ipairs(g_tabSrc('TAB_Hero')) do
                    if index == 10 then
                        table.insert(t_test_monster_group, group)
                        group = {{}, {}}
                        postion = {}
                        index = 0
                    end
                    if v.InitialStar == 5 then
                        if index < 5 then
                            local p = math.random(9)
                            while true do
                                p = math.random(9)
                                if not table.indexOf(postion, p) then
                                    table.insert(postion, p)
                                    break
                                end
                            end
                            table.insert(group[1], {pos = p, configid = v.id})
                        else
                            local p = math.random(9)
                            while true do
                                p = math.random(10, 18)
                                if not table.indexOf(postion, p) then
                                    table.insert(postion, p)
                                    break
                                end
                            end
                            table.insert(group[2], {pos = p - 9, configid = v.id})
                        end
                        index = index + 1
                    end
                end
                for j=1,#t_test_monster_group do
                    for k=1,#t_test_monster_group do
                        table.insert(t_test_monster_list.list, {j, k})
                    end
                end
                t_autoTestMonster()
            elseif keyCode == 32 then --  -
                local time = cc.Director:getInstance():getScheduler():getTimeScale()
                time = math.max(time-0.2,0)
                g_openTips("当前速度"..time)
                cc.Director:getInstance():getScheduler():setTimeScale(time)
            elseif keyCode == 31 then --  +
                local time = cc.Director:getInstance():getScheduler():getTimeScale()
                g_openTips("当前速度"..time + 0.2)
                cc.Director:getInstance():getScheduler():setTimeScale(time + 0.2)
            elseif keyCode == 35 then
                cc.Director:getInstance():getScheduler():setTimeScale(1)
            end
        end
        
        if keyCode == KEY_ESC then
            if device.platform == "android" then
                sdk_UserExit()
            end
        end
        doubleFlag = true
    end, cc.Handler.EVENT_KEYBOARD_RELEASED)
    local dispatcher = cc.Director:getInstance():getEventDispatcher() 
    dispatcher:addEventListenerWithFixedPriority(listener, -1) 
    doubleFlag = false
end



initDebugTools()

