local MissionCache = {}

MissionCache.daliyTask = {}
MissionCache.achievement = {}
MissionCache.advanced = {}
MissionCache.magic = {}
MissionCache.magicSkin = {}
MissionCache.completeTask = {}
MissionCache.completeDaliyTask = {}
MissionCache.maintask = {}
MissionCache.helptask = {}
MissionCache.duedisk = {}
MissionCache.HunterAchieve = {}

MissionCache.contest = {}

function MissionCache.initMission(reader)
    
    for i,v in ipairs(reader.list) do
        -- print(i, v)
        local data = {}
        data.id = v.id
        data.configid = v.configid
        data.progress = v.progress
        data.datatype = v.datatype
        data.status = v.status
        -- print("============================data.datatype=",data.datatype)
        if data.datatype == 1 then
            table.insert(MissionCache.daliyTask , data )

        elseif data.datatype == 2 and data.status ~= 1 then
            table.insert(MissionCache.achievement , data )
        elseif data.datatype == 3 then
            table.insert(MissionCache.advanced , data )
        elseif data.datatype == 4 then
            table.insert(MissionCache.magic , data )
        elseif data.datatype == 5 then
            table.insert(MissionCache.magicSkin , data )
        elseif data.datatype == 6 then
            table.insert(MissionCache.maintask, data )
        elseif data.datatype == 7 then
            table.insert(MissionCache.helptask, data )
        elseif data.datatype == 8 then
            table.insert(MissionCache.contest, data )
        elseif data.datatype == 9 then
            table.insert(MissionCache.duedisk, data )
        elseif data.datatype == 10 then
            table.insert(MissionCache.HunterAchieve,data)
        end
    end
end

function MissionCache.updateMission(reader)
    if reader.mission.datatype == 1 then
        for i,v in ipairs(MissionCache.daliyTask) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end
    if reader.mission.datatype == 2 then
        local taskData = g_tab("TAB_Achievement",reader.mission.configid) 
        local _type = {}
        local inType = false
        for i,v in ipairs(MissionCache.achievement) do
            if reader.mission.status == 1 then
                -- for i,v in ipairs(MissionCache.achievement) do
                    if v.configid == reader.mission.configid  then
                        table.remove( MissionCache.achievement, i )
                        return 
                    -- end
                end
            end
            if g_tab("TAB_Achievement",v.configid,"Group") == taskData.Group  then
                    v.id = reader.mission.id
                    v.configid = reader.mission.configid
                    v.progress = reader.mission.progress
                    v.datatype = reader.mission.datatype
                    v.status = reader.mission.status
                return 
            else
                table.insert( _type,g_tab("TAB_Achievement",v.configid,"Type") )
            end
            
        end
        -- if not table.indexOf(_type, taskData.Type) then
        --     local data = {}
        --     data.id = reader.mission.id
        --     data.configid = reader.mission.configid
        --     data.progress = reader.mission.progress
        --     data.datatype = reader.mission.datatype
        --     data.status = reader.mission.status
          
        --     table.insert(MissionCache.achievement , data )
            
        -- end
    end
    if reader.mission.datatype == 3 then
        for i,v in ipairs(MissionCache.advanced) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end
    if reader.mission.datatype == 4 then
        for i,v in ipairs(MissionCache.magic) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 5 then
        for i,v in ipairs(MissionCache.magicSkin) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 6 then
        for i,v in ipairs(MissionCache.maintask) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 7 then
        for i,v in ipairs(MissionCache.helptask) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 8 then
        for i,v in ipairs(MissionCache.contest) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 9 then
        for i,v in ipairs(MissionCache.duedisk) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end

    if reader.mission.datatype == 10 then
        for i,v in ipairs(MissionCache.HunterAchieve) do
            if v.configid == reader.mission.configid then
                v.id = v.id
                v.configid = reader.mission.configid
                v.progress = reader.mission.progress
                v.datatype = reader.mission.datatype
                v.status = reader.mission.status
            end
        end
    end
end
function MissionCache.reddotHunter( ... )
    local isUp = true
    for i,v in ipairs(MissionCache.HunterAchieve) do
        if v.status == 0 and v.progress >=  g_tab("TAB_MainQuestAdv",v.configid,"Progress") then
            return true
        end
        if v.status == 0 then
            isUp = false
        end
    end
    return isUp
end

function MissionCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_MISSION_GET_LIST_RESP then
        print("====================", #reader.list)
        -- printLog(reader)
        if reader.returncode == 0 then
            if reader.datatype == 1 then
                MissionCache.daliyTask = {}
            end
            if reader.datatype == 2 then
                MissionCache.achievement = {}
            end
            if reader.datatype == 3 then
                MissionCache.advanced = {}
            end
            if reader.datatype == 4 then
                MissionCache.magic = {}
            end

            if reader.datatype == 5 then
                MissionCache.magicSkin = {}
            end

             if reader.datatype == 6 then
                MissionCache.maintask = {}
            end

            if reader.datatype == 7 then
                MissionCache.helptask = {}
            end
          
            if reader.datatype == 8 then
                MissionCache.contest = {}
            end

            if reader.datatype == 9 then
                MissionCache.duedisk = {}
            end
            if reader.datatype == 10 then
                MissionCache.hunterLv = reader.hunterLv
                MissionCache.HunterAchieve = {}
            end
            MissionCache.initMission(reader)
        end
    elseif msgId == msg_pb.MSGID_MISSION_UPDATE_RESP then  
        if reader.returncode == 0 then
            MissionCache.updateMission(reader)
            if g_player and g_player.id and g_player.id ~= 0 then
                local progress = {}
                if reader.mission.datatype == 1 then
                    local data = GameUserDefault.getDayCache(g_player.id.."MissionCache_Daily")
                    dump(data)
                    local isShow = false
                    if data and data ~= ""   then
                        for i,v in ipairs(data.value) do
                            if reader.mission.datatype == v.datatype and reader.mission.configid == v.configid then
                                return 
                            else
                                isShow = true  
                            end
                        end
                    else
                        isShow = true    
                    end
                    if isShow then
                        progress = g_tab("TAB_DailyMission",reader.mission.configid) 
            
                        if  reader.mission.progress >= progress.Progress and g_player.lv >= progress.Open and reader.mission.status == 0 then
                            local d = {datatype = reader.mission.datatype,configid = reader.mission.configid}
                            GameUserDefault.setDayCache(g_player.id.."MissionCache_Daily",d)
                            local data = {}
                            data.configid = reader.mission.configid
                            data.datatype = reader.mission.datatype
                            table.insert( MissionCache.completeDaliyTask,data )
                            g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = data.configid,datatype = data.datatype,data = progress})
                        end
                    end
                    
                elseif     reader.mission.datatype == 2 then
                    -- local data = GameUserDefault.getString(g_player.id.."MissionCache_Achievement")
                    local data = GameUserDefault.getLocalData(g_player.id.."MissionCache_Achievement")
                    local isShow = true
                    progress = g_tab("TAB_Achievement",reader.mission.configid) 
                    if next(data) then
                        -- data = json.decode(data)
                        -- dump(data)
                        for i,v in ipairs(data) do
                            local task = g_tab("TAB_Achievement",v.configid) 
                            if reader.mission.datatype == v.datatype and progress.Group == task.Group   then    
                                isShow = false 
                                return 
                            else
                                
                            end
                        end
                    else
                        data = {}
                        isShow = true    
                    end
                    if isShow then
                        local task = {}
                        local taskdata = {}
                        local adTask = g_tab("TAB_Achievement",reader.mission.configid) 
                        for i,v in ipairs(g_tabSrc("TAB_Achievement")) do
                            if v.Group == adTask.Group   and g_player.lv >= adTask.Open   then
                                if adTask.CompareType == 1 and adTask.u_Param[1] >= v.u_Param[1] and  reader.mission.progress >= v.Progress and reader.mission.configid <= v.id   then
                                    local data = {}
                                    data.configid = v.id
                                    data.datatype = reader.mission.datatype
                                    data.progress =v.Progress
                                    -- table.insert( MissionCache.completeTask,data )
                                    v.datatype = reader.mission.datatype
                                    table.insert( task,v )
                                end
                                if adTask.CompareType == 2 and adTask.u_Param[1] >= v.u_Param[1] and reader.mission.progress <= v.Progress and reader.mission.configid <= v.id  then
                                    local data = {}
                                    data.configid = v.id
                                    data.datatype = reader.mission.datatype
                                    data.progress =v.Progress
                                    v.datatype = reader.mission.datatype
                                    table.insert( task,v )
                                end
                             
                               
                            end
                        end
                        -- dump(task)
                        if #task ~= 0 then
                            taskdata = task[#task]
                            local d = {datatype = reader.mission.datatype,configid = taskdata.id}
                            table.insert( MissionCache.completeTask,taskdata )
                            table.insert( data,d )
                            GameUserDefault.saveLocalData(g_player.id.."MissionCache_Achievement",data)--MissionCache_Achievement
                            g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = taskdata.id,datatype =reader.mission.datatype,data = taskdata })
                            if  reader.mission.progress >= progress.Progress and g_player.lv >= progress.Open and reader.mission.status == 0 then
                            
                            end
                        end
                        
                    end
                elseif     reader.mission.datatype == 3 then
                    local data = GameUserDefault.getLocalData(g_player.id.."MissionCache_AdvAchievement")
            
                    local isShow = false
                    if next(data) then
                        -- data = json.decode(data)
            
                        for i,v in ipairs(data) do
                            if reader.mission.datatype == v.datatype and reader.mission.configid == v.configid then
                                return 
                            else
                                isShow = true  
                            end
                        end
                    else
                        data = {}
                        isShow = true    
                    end
                    if isShow and reader.mission.configid and g_player.fightpower then
                        progress = g_tab("TAB_AdvAchievement",reader.mission.configid)   
                        local d = {datatype = reader.mission.datatype,configid = reader.mission.configid}
                        table.insert( data,d )
                        GameUserDefault.saveLocalData(g_player.id.."MissionCache_AdvAchievement",data)
                        if  reader.mission.progress >= progress.Progress and g_player.lv >= progress.Open and reader.mission.status == 0 and progress.Type ~= 13 and progress.Type ~= 27 then
                            g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = reader.mission.configid,datatype = reader.mission.datatype,data = progress})
                            -- local data = {}
                            -- data.configid = reader.mission.configid
                            -- data.datatype = reader.mission.datatype
                            -- progress.datatype = reader.mission.datatype
                            -- table.insert( MissionCache.completeTask,progress )
                        end  
                        if progress.Type == 13 then
                            if g_player.lv >= progress.Open and g_player.lv >= progress.u_Param[1] and reader.mission.status == 0 then
                               g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = reader.mission.configid,datatype = reader.mission.datatype,data = progress})
                            end
                        end
                        if  progress.Type == 27 then
                            if g_player.lv >= progress.Open and g_player.fightpower >= progress.u_Param[1] and reader.mission.status == 0 then
                                g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = reader.mission.configid,datatype = reader.mission.datatype,data = progress})
                            end
                        end
                    end
                   
                end
                -- end
                -- if reader.mission.configid == 1 and reader.mission.datatype == 1 then
                -- else
                    
                   
                -- end
            
            end
            -- table.sort( MissionCache.completeTask, function(a,b)
            --     return g_sort_table_min(a,b,{"datatype","configid"})
            -- end )
            -- MissionCache.openDailyComplete()
        end  
    elseif msgId == msg_pb.MSGID_MISSION_DAY_ENLIVEN_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            
        end    
    elseif msgId == msg_pb.MSGID_MISSION_GET_MAINQUEST_REWARD_RESP then
        printLog(reader)
    end
end

function MissionCache.openDailyComplete(isShow)
    if isShow then
        MissionCache.completeTask = {}
        MissionCache.completeDaliyTask = {}
        return 
    end
    if #MissionCache.completeDaliyTask ~= 0 then
        local data = MissionCache.completeDaliyTask[#MissionCache.completeDaliyTask]
        g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = data.configid,datatype = data.datatype})
    else
        local data = MissionCache.completeTask[1]
        if data then
            if data.datatype == 2 then
                g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = data.id,datatype = data.datatype,data = data })
            else
                g_openDlgWithName("UIDailyComplete",DlgManager._tips,{ configid = data.id,datatype = data.datatype,data = data})
            end
            table.removebyvalue( MissionCache.completeTask,data)
            -- table.remove( list, [pos,] )
        end
    end
    
    
    
end
function MissionCache.reddotActivityHunter()
    local isUp = true
    for i,v in ipairs(MissionCache.HunterAchieve) do
        if v.status == 0 then
            isUp = false
            break
        end
    end
    if #MissionCache.HunterAchieve <= 0 then
        isUp = false
    end
    return isUp
end

function MissionCache.reddotHookMain()
    if MissionCache.reddotAchievement() then
        return true
    end
    if MissionCache.reddotDaily() then
        return true
    end
end

--成就
function MissionCache.reddotAchievement()
    for i,v in ipairs(MissionCache.achievement) do
        local tabA = g_tab('TAB_Achievement', v.configid)
        if tabA.CompareType == 1 then
            if g_player.lv >= tabA.Open and v.progress >= tabA.Progress and v.status == 0 and tabA.Type ~= 13 and tabA.Type ~= 27 then
                --dump(v)
                return true
            end
        elseif tabA.CompareType == 2 then
            if g_player.lv >= tabA.Open and v.progress > 0 and v.progress <= tabA.Progress and v.status == 0 and tabA.Type ~= 13 and tabA.Type ~= 27 then
                --dump(v)
                return true
            end
        end
        if tabA.Type == 13 then
            if g_player.lv >= tabA.Open and g_player.lv >= tabA.u_Param[1] and v.status == 0 then
                return true
            end
        end
        if  tabA.Type == 27 then
            if g_player.lv >= tabA.Open and g_player.fightpower >= tabA.u_Param[1] and v.status == 0 then
                return true
            end
        end
    end
end

--日常
function MissionCache.reddotDaily()
    if g_tab("TAB_Source",37,"NeedPlayerLv") > g_player.lv then
        return
    end
    for i,v in ipairs(MissionCache.daliyTask) do --日常宝箱
        if g_player.lv >= g_tab('TAB_DailyMission', v.configid, 'Open') and v.progress >= g_tab('TAB_DailyMission', v.configid, 'Progress') and v.status == 0 then
            return true
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_DailyActive")) do --日常进度
        if MissionCache.reddotDailyActive(1, i) then
            return true
        end
    end
end

--日常
function MissionCache.reddotDailyActive(pushType, args)
    for i,v in ipairs(g_tabSrc("TAB_DailyActive")) do
        if i == args then
            if g_player.enliven >= v.Enliven then
                if not g_isFinishByIndex(g_player.enliven_award, i) then
                    return true
                end
            end
        end
    end
end

--进阶历练
function MissionCache.reddotAdvAchievement(pushType, args)
   for i,v in ipairs(MissionCache.advanced) do
        local tabA = g_tab('TAB_AdvAchievement', v.configid)
        print('v.configid', v.configid)
        if tabA then
            if tabA.CompareType == 1 then
               if tabA.Type == 13  then
                    if g_player.lv >= tabA.Open and g_player.lv >= tabA.u_Param[1] and v.status == 0 then
                        return true
                    end
                elseif tabA.Type == 27 then   
                     if g_player.lv >= tabA.Open and g_player.fightpower >= tabA.u_Param[1] and v.status == 0 then
                        return true
                    end
                else
                     if g_player.lv >= tabA.Open and v.progress >= tabA.Progress and v.status == 0 then
                        --dump(v)
                        return true
                    end    
                end    
               
            elseif tabA.CompareType == 2 then
                if tabA.Type == 13  then
                    if g_player.lv >= tabA.Open and g_player.lv >= tabA.u_Param[1] and v.status == 0 then
                        return true
                    end
                elseif tabA.Type == 27 then   
                     if g_player.lv >= tabA.Open and g_player.fightpower >= tabA.u_Param[1] and v.status == 0 then
                        return true
                    end
                else
                    if g_player.lv >= tabA.Open and v.progress > 0 and v.progress <= tabA.Progress and v.status == 0 then
                        --dump(v)
                        return true
                    end
                end    
            end
        end
    end
end

function MissionCache.reddotRelieferTask()
    if g_tab("TAB_Source",114,"NeedPlayerLv") > g_player.lv then
        return
    end
    if MissionCache.isRelieferOpen() then
        return
    end
    for i,v in ipairs(MissionCache.helptask) do
        local Task = g_tab("TAB_SupportTask", v.configid)
        if v.status == 0 and ((v.progress >= Task.Progress and Task.Type ~= 13 and Task.Type ~= 27 ) or (Task.Type == 13 and g_player.lv  >= Task.u_Param[1] ) or (Task.Type == 27 and g_player.fightpower  >= data.u_Param[1])) then
            return true
        end
    end
end

function MissionCache.isRelieferOpen()
    for i,v in ipairs(MissionCache.helptask) do
        if v.status == 0 then
            return false
        end
    end
    return true
end

return MissionCache