local SacristyCache = {}
SacristyCache.info = {}
SacristyCache.haveAchieveData = {}
function SacristyCache.initSacristy(reader)
   for i,v in ipairs(reader.hallow) do
       local data = {}
      
       data.configid = v.configid
       data.exp = v.exp
       data.lv = v.lv
       data.advlv = v.advlv
       data.starlv = v.starlv
       data.strenglv = v.strenglv
       table.insert(SacristyCache.info,data)
   end
end

function SacristyCache.updateSacristy(reader)
    -- SacristyCache.info = {}
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == reader.hallow.configid then
            v.configid = reader.hallow.configid
            v.exp = reader.hallow.exp
            v.lv = reader.hallow.lv
            v.advlv = reader.hallow.advlv
            v.starlv = reader.hallow.starlv
            v.strenglv = reader.hallow.strenglv
        end
    end
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == reader.chaos.configid then
            v.configid = reader.chaos.configid
            v.exp = reader.chaos.exp
            v.lv = reader.chaos.lv
            v.advlv = reader.chaos.advlv
            v.starlv = reader.chaos.starlv
            v.strenglv = reader.chaos.strenglv
        end
    end
end
function SacristyCache.lockSacristy( reader )
    
        local data = {}
        data.configid = reader.hallow.configid
        data.exp = reader.hallow.exp
        data.lv = reader.hallow.lv
        data.advlv = reader.hallow.advlv
        data.starlv = reader.hallow.starlv
        data.strenglv = reader.hallow.strenglv
        table.insert(SacristyCache.info,data)
    
    
end


function SacristyCache.insertListAchieve(reader)
    for a,b in ipairs(reader.infos) do
        local data = {}
        for c,d in ipairs(b.receive_level) do
            table.insert(data,d)
        end     
        SacristyCache.haveAchieveData[b.camp_type] = data   
    end
    for i,v in pairs(SacristyCache.haveAchieveData)do 
         local list = {}
         for a,b in ipairs(v) do
            if table.indexOf(list,b) then 
            else
               table.insert(list,b)
            end
         end 
       SacristyCache.haveAchieveData[i] = list 
    end 
end

function SacristyCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_HALLOW_LIST_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            SacristyCache.initSacristy(reader)
        end
    elseif msgId == msg_pb.MSGID_HALLOW_LEVEL_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            
        end
    elseif msgId == msg_pb.MSGID_HALLOW_OPEN_RESP then
        printLog(reader)
        if  reader.returncode == 0 then
            SacristyCache.lockSacristy(reader)
        end  
    elseif msgId == msg_pb.MSGID_HALLOW_MISSION_INFO_RESP then
        if reader.returncode == 0 then
           if #reader.infos > 0 then 
              SacristyCache.insertListAchieve(reader)
           else
           end
        end  
    elseif msgId == msg_pb.MSGID_HALLOW_ADV_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            
        end 
    elseif msgId == msg_pb.MSGID_HALLOW_STRENG_RESP then  
        if reader.returncode == 0 then
            -- SacristyCache.updateSacristyStong(reader)
             for i,v in ipairs(SacristyCache.info) do
                if v.configid == reader.hallow.configid then
                    v.configid = reader.hallow.configid
                    v.exp = reader.hallow.exp
                    v.lv = reader.hallow.lv
                    v.advlv = reader.hallow.advlv
                    v.starlv = reader.hallow.starlv
                    v.strenglv = reader.hallow.strenglv
                end
            end
        end                    
    end
end

function SacristyCache.heroReddot(pushType,race)
    if not g_player.lineups then
        return false
    end
    local isHave = false
    for i,v in ipairs(g_player.lineups[1][1].heroid) do
        if v ~= 0 then
            local info =  HeroCache.getHeroInfo(v)
            if g_tab("TAB_Hero",info.configid,"HeroRace") == race then
                isHave = true
                break
            end
        end
    end
    if isHave then
        if type(race) == "number" then
            if SacristyCache.lockReddot(0,race) or SacristyCache.checkCanLvUp(0,race) or SacristyCache.checkCanAdvUp(0,race) then
                return true
            end
            return false
        else
            for i=1,5 do
                if SacristyCache.lockReddot(0,i) or SacristyCache.checkCanLvUp(0,i) or SacristyCache.checkCanAdvUp(0,i) then
                    return true
                end
            end    
        end
        
        if SacristyCache.strongRedDot() then
            return true
        end  
    end     
    if SacristyCache.achieveReddot(nil,race) then 
        return true
    end
end

function SacristyCache.lockReddot(pushType,race)
    if not g_player or g_player.lv < g_tab("TAB_GlobleValue", 10480, 'Value') then
        return false
    end
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == race then
            return false
        end
    end
    local data = g_tab("TAB_HallowsRule",race)
    if data then
        if race == 7 then
            local opennum = 0
            for j=1,5 do
                for i,v in ipairs(SacristyCache.info) do
                    if v.configid == j then
                        opennum = opennum + 1
                        break
                    end
                end
            end
            if opennum == 5 then
                return true
            end
        else
            for i,v in ipairs(HeroCache.heroInfo) do
                local heroData = g_tab("TAB_Hero",v.configid)
                if heroData.HeroRace == data.u_NeedHero[1] and v.star == data.u_NeedHero[2] then
                    return true
                end
            end
        end
    end
end

function SacristyCache.achieveReddot(pushType,race)
    if race == 7 then
        return
    end
    local tabDate = {} -- 当前圣纹成就对应表上数据
    for i,v in ipairs(g_tabSrc("TAB_HallowsMisson")) do
        if v.Type == race then 
           table.insert(tabDate, v)
        end
    end
    table.sort(tabDate, function(a,b)
        return a.Lv < b.Lv--重新排序 从低往高
    end)
    local myLv = 0 --当前圣纹的等级
    local tableLv = 0 --表上最大领取成就等级
    local count = 0 --当前到第几个成就等级了

    for i,v in ipairs(SacristyCache.info) do
        if v.configid == race then
           myLv = v.lv
        end
    end
    for i,v in ipairs(tabDate) do
        if v.Lv > tableLv then 
          tableLv = v.Lv --当前表上最多配置的等级
        end 
       if myLv >= v.Lv then 
          count = i
        end 
    end
    local num = 0
    if SacristyCache.haveAchieveData[race] then 
          num = #SacristyCache.haveAchieveData[race]
    end 
    if num == 0 then 
        if count == 0 then 
           return false
        else 
           return true
        end
    else
        --已经有领取过的
        if count == num then 
           return false
        else
           return true
        end
    end
    
end

function SacristyCache.checkCanLvUp(pushType,race)
    if race == 7 then
        return
    end
    local sacristyLevel = {}
    for i,v in ipairs(g_tabSrc("TAB_HallowsLevel")) do
        sacristyLevel[v.Race] = sacristyLevel[v.Race] or {}
        table.insert( sacristyLevel[v.Race],v )
    end
    local data = {}
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == race then
            data = v
        end
    end
    if not next(data) then
        return false
    end
    local currLvData = sacristyLevel[race][data.lv]
    if #currLvData.u_Cost[1] == 0 then
        return false
    else
        local canLeve = true
        for i,v in ipairs(currLvData.u_Cost) do
            local data = v
            if ItemCache.getItemCount(data[1]) < data[2] then
                canLeve =  false
            end
        end
        return canLeve
    end
end

function SacristyCache.checkCanAdvUp(pushType,race)
    if race == 7 then
        return
    end
    local data = {}
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == race then
            data = v
        end
    end
    if not next(data) then
        return false
    end
    local currAdvData = {}
    for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
        if v.Race == race and v.Adv == data.advlv and v.Star == data.starlv  then
            currAdvData = v
        end
    end
    
    if not next(currAdvData) or #currAdvData.u_Cost == 0 then
        return false
    else
        if data.lv < currAdvData.NeedHallLv or g_player.lv < currAdvData.NeedLv then
            return false
        end
        local isCan = true
        for i,v in ipairs(currAdvData.u_Cost) do
            local data = v
            
            if ItemCache.getItemCount(data[1]) < data[2] then
            
                isCan = false
            end
        end
        return isCan
    end
end

function SacristyCache.strongRedDot()
    if  not g_tab("TAB_GlobleValue",10356,"Value") or g_player.lv < g_tab("TAB_GlobleValue",10356,"Value")  then
        return false
    end    
    if #SacristyCache.info < 5 then
       return false
    else
        local isShowStrong = false
        for k,p in ipairs(SacristyCache.info) do
            if p.configid ~= 7 then
                if SacristyCache.getOneStrongRedDot(nil,p.configid) then
                    isShowStrong = true
                end    
            end    
        end
        if isShowStrong then
            return true
        end    
    end   
    
end

function SacristyCache.getOneStrongRedDot(pushType, configid )
     if configid == 7 then
        return false
    end    
    print(configid,"configid")
    local currLvData = {}
    local data = {}
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == configid then
            data = v
        end    
    end

    if not next(data) then
        return false
    end    
    local configid = configid
    local lv = data.strenglv
    for i,v in ipairs(g_tabSrc("TAB_HallowStrengthen")) do
        if v.Race == configid then
            if v.Lv == lv then
                currLvData = v
                break
            end 
           
        end  
    end 
    local info = table.clone(currLvData.u_Cost)
    if currLvData.u_Extra[1] and next(currLvData.u_Extra[1]) then
        table.insert(info,1,currLvData.u_Extra[1])
    end 
    for i,v in ipairs(SacristyCache.info[configid]) do
       if v.strenglv < currLvData.NeedLevel then
            return false
       end 
    end
    if data.lv < currLvData.NeedLevel  then
        return false
    end 
    for i,v in ipairs(info) do
        if ItemCache.getItemCount(v[1]) < v[2] then
            return false
        end 
    end
    if lv < currLvData.HallowLevel then
        return false
    end

    return true
end

return SacristyCache