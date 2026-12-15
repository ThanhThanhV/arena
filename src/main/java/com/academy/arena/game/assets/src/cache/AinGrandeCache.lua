local AinGrandeCache = {}
AinGrandeCache.floorData = g_tabSrc("TAB_AinGrandeLevel")
AinGrandeCache.currFightData = {}
function AinGrandeCache.initData(reader)
    AinGrandeCache.diff = reader.difficulty
    AinGrandeCache.floor = reader.floor
    AinGrandeCache.open_time = reader.open_time
    AinGrandeCache.end_time = reader.end_time
    AinGrandeCache.porogress = {}
    for i, v in ipairs(reader.porogress) do
        table.insert(AinGrandeCache.porogress,v.id)
    end
    AinGrandeCache.fir_porogress = {}
    AinGrandeCache.fir_openTime = {}

    for i, v in ipairs(reader.fir_porogress) do
        local data = {}
        data.id = v.id
        data.open_time = v.open_time
        table.insert( AinGrandeCache.fir_porogress,v.id)
        AinGrandeCache.fir_openTime[v.id] = data
        -- table.insert( ,data)
    end

    
end

function AinGrandeCache.reddotBox()
    local floorData = {}
    for i, v in ipairs(AinGrandeCache.floorData) do
        if v.Difficulty == AinGrandeCache.diff then
            table.insert(floorData,v)
        end
    end
    
    for i, v in ipairs(floorData) do
        if v.ProgressDrop ~= 0 then
            if AinGrandeCache.floor >= v.Level then
                if not table.indexof(AinGrandeCache.fir_porogress,v.id) then
                     return true   
                end                    
            end
        end    
    end

    for i, v in ipairs(floorData) do
        if v.ProgressDrop ~= 0 then
            if AinGrandeCache.floor >= v.Level then
                local time = AinGrandeCache.fir_openTime[v.id]
                if time and time.open_time and not g_checkOneDay(time.open_time) then
                    if not table.indexof(AinGrandeCache.porogress,v.id) then
            
                        return true   
                    end    
                end                    
            end
        end    
    end
end

function AinGrandeCache.reddotMain()
    if g_player.lv < g_tab("TAB_GlobleValue",10467,"Value") then
        return false
    end    
    local week = tonumber(os.date("%w",g_server_time))
    if week == 0 then
        week = 7
    end
    local str = tostring(g_tab("TAB_GlobleValue",10454,"Value"))
    if not string.find(str,week) then
        return false
    end
    if AinGrandeCache.reddotBox() then
        return true
    end
    if AinGrandeCache.isCanFight(2, nil, 'UICourt', 'Panel_Tran_2', '4') then
        return true
    end
end

function AinGrandeCache.isCanFight(...)
    local args = {...}
    local floorData = {}
    for i, v in ipairs(AinGrandeCache.floorData) do
        if v.Difficulty == AinGrandeCache.diff then
            table.insert(floorData,v)
        end
    end
    if not AinGrandeCache.floor or AinGrandeCache.floor >= #floorData then
        return false
    end
    -- if AinGrandeCache.end_time and AinGrandeCache.end_time ~= 0 then
       
        local reddotalive = ""
        local red1 = GameUserDefault.getString("UICourt_Panel_Tran_2_"..g_player.id)
        local red2 = GameUserDefault.getString(args[3]..'_'..args[4]..'4'..'_'..g_player.id)
        if red2 ~= "" then
            reddotalive = red2
        elseif red1 ~= "" then
            reddotalive = red1
        end
    
        local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
        if enters then
            return true
        end
    
    -- end
end

function AinGrandeCache.onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_AINGRADE_GETINFO_RESP then
        if reader.returncode == 0 then
            AinGrandeCache.initData(reader.aingrade)
        end 
    elseif msgid == msg_pb.MSGID_AINGRADE_CHALLENGE_RESP   then
        if reader.returncode == 0 then
            NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_GETINFO_REQ)  
        end
    elseif msgid == msg_pb.MSGID_AINGRADE_REWARD_RESP   then    
        if reader.returncode == 0 then
            AinGrandeCache.porogress = {}
            for i, v in ipairs(reader.aingrade.porogress) do
                table.insert(AinGrandeCache.porogress,v.id)
            end
            AinGrandeCache.fir_porogress = {}
            AinGrandeCache.fir_openTime = {}
        
            for i, v in ipairs(reader.aingrade.fir_porogress) do
                local data = {}
                data.id = v.id
                data.open_time = v.open_time
                table.insert( AinGrandeCache.fir_porogress,v.id)
                AinGrandeCache.fir_openTime[v.id] = data
            end
        end       
    end
end

return AinGrandeCache