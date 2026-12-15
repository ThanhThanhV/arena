local orbmentCache = {}
orbmentCache.info = {}
orbmentCache.allOrbData = {}
orbmentCache.allOrbSkill = {}
orbmentCache.forceAtt = {}
orbmentCache.allOrb = {}
orbmentCache.allForce = {}
-- optional	uint32					configid	= 1;
-- 	optional	uint32					star		= 2;
-- 	repeated	KeyValue				grid		= 3;
-- 	repeated	KeyValue				heroids		= 4;
-- 	optional	uint32					level		= 5;
function orbmentCache.initInfo(reader)
    for i, v in ipairs(reader.orbment) do
        orbmentCache.info[v.configid] = {}
        orbmentCache.info[v.configid].configid = v.configid
        orbmentCache.info[v.configid].star = v.star
        orbmentCache.info[v.configid].skill_lv = v.skill_lv
        local grid = {}
        for i, v in ipairs(v.grid) do
            local data = {}
            data.key = v.key
            data.value = tonumber(v.value)
            table.insert(grid,data)
        end
        orbmentCache.info[v.configid].grid = grid
        local heroids = {}
        for i, v in ipairs(v.heroids) do
            local data = {}
            data.key = v.key
            data.value = tonumber(v.value)
            table.insert(heroids,data)
        end
        orbmentCache.info[v.configid].heroids = heroids
        orbmentCache.info[v.configid].level = v.gem_lv 
    end
   
end


function orbmentCache.onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_ACTIVATE_RESP or msg_pb.MSGID_ORBMENT_GETINFO_RESP == msgid then
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_UPSTAR_RESP then
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTUP_RESP then
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then   
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMUP_RESP then   
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMDOWN_RESP then   
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GRIDOPEN_RESP then  
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end 
    elseif msgid == msg_pb.MSGID_ORBMENT_UPDATE_RESP    then
        if reader.returncode == 0 then
            orbmentCache.initInfo(reader)
        end 
    end                         
end

function orbmentCache.getOrbmentByConfigid(configid,StarID)
    if StarID then
        local data = {}
        data = {}
        data.configid = configid
        data.star = #orbmentCache.forceAtt[StarID]
        data.skill_lv = #orbmentCache.getOrbSkill(StarID)
        local grid = {}
        -- for i, v in ipairs(orbmentCache.forceAtt[StarID][data.star].u_Attributes) do
        --     local data = {}
        --     data.key = v[1]
        --     data.value = tonumber(v[2])
        --     table.insert(grid,data)
        -- end
        data.grid = grid
        local heroids = {}
        data.heroids = heroids
        data.level = 0 
        return data
    end
    return orbmentCache.info[configid]
end

function orbmentCache.getOrbData(configid)
    configid = tonumber(configid)
    if not next(orbmentCache.allOrbData) then
        for i, v in ipairs(g_tabSrc("TAB_OrbmentGem")) do
            orbmentCache.allOrbData[v.ItemID] = v
            orbmentCache.allOrbData[v.ItemID].info = g_tab("TAB_Item",v.ItemID)
        end
    end
    return orbmentCache.allOrbData[configid]
end

function orbmentCache.getForceData(configid)
    configid = tonumber(configid)
    if not next(orbmentCache.allForce) then
        for i, v in ipairs(g_tabSrc("TAB_Orbment")) do
            orbmentCache.allForce[v.Icon] = v
        end
    end
    
    return orbmentCache.allForce[configid]
end

function orbmentCache.checkHaveHero(id)
    for i, v in pairs(orbmentCache.info) do
        for i_, v_ in ipairs(v.heroids) do
            if tonumber(v_.value) == tonumber(id) then
                return true
            end
        end
    end
end

function orbmentCache.getOrbSkill(id)
    if not next(orbmentCache.allOrbSkill) then
        for i, v in ipairs(g_tabSrc("TAB_OrbmentSkill")) do
            orbmentCache.allOrbSkill[v.SkillGroup] = orbmentCache.allOrbSkill[v.SkillGroup] or {}
            orbmentCache.allOrbSkill[v.SkillGroup][v.Level] = v
        end
    end

    return orbmentCache.allOrbSkill[id]
   
end

function orbmentCache.getForceAtt(id)
    if not next(orbmentCache.forceAtt) then
        for i, v in ipairs(g_tabSrc("TAB_OrbmentStar")) do
            orbmentCache.forceAtt[v.StarID] = orbmentCache.forceAtt[v.StarID] or {}
            orbmentCache.forceAtt[v.StarID][v.StarLevel] = v
        end
    end

    return orbmentCache.forceAtt[id]
   
end

function orbmentCache.checkOrbIsEquip(id)
    for k, v in pairs(orbmentCache.info) do
        for i_, v_ in ipairs(v.grid) do
            if i_ == id then
                return v
            end
        end
    end
end

function orbmentCache.reddotForce()
    local data = {}
    for i, v in ipairs(g_tabSrc("TAB_Orbment")) do
        data[v.Group] = data[v.Group] or {}
        table.insert(data[v.Group],v)
    end
    for i=1, 3 do
        local d = data[i+1]
        if orbmentCache.groupReddot(nil,{data = d}) then
            return true
        end
    end
end

function orbmentCache.reddotLock(pushType,v)
    -- for i, v in ipairs(g_tabSrc("TAB_Orbment")) do
        if not v.id then
            return false
        end    
        if not orbmentCache.info[v.id] then
            for i_, v_ in ipairs(v.u_Cost) do
                if ItemCache.getItemCount(v_[1]) < v_[2] then
                    return false
                end
            end
            return true
        end
    -- end
end

function orbmentCache.groupReddot(pushType,args)
    for i_, v_ in ipairs(args.data) do
        local starData = orbmentCache.getForceAtt(v_.StarID)
        local orbData = orbmentCache.info[v_.id]
        if not orbData then
            if orbmentCache.reddotLock(pushType,v_) then
                return true
            end
        else
            if orbmentCache.reddotCanGmt(pushType,{data = v_, orbData = orbData,starData = starData[orbData.star]}) then
                return true
            end
        end
    end
   
    return false
end

function orbmentCache.reddotUp(pushType,data)
    if not data or #data.u_Cost == 0 then
        return false
    end
    for i, v in ipairs(data.u_Cost) do
        if ItemCache.getItemCount(v[1]) < v[2] then
            return false
        end    
    end

    return true
end

function orbmentCache.reddotMain()
    if g_player.lv < g_tab("TAB_OpenShow",30,"OpenLv") then
        return false
    end    
    for i, v in ipairs(g_tabSrc("TAB_Orbment")) do
        if orbmentCache.reddotLock(1,v) then
            return true
        end

        local data = orbmentCache.getForceAtt(v.StarID)
        if orbmentCache.info[v.id] then
            local starData = data[orbmentCache.info[v.id].star]
            if orbmentCache.reddotUp(1,starData) then
                return true
            end
            if orbmentCache.reddotCanGmt(1,{data = v,orbData = orbmentCache.info[v.id],starData = starData}) then
                return true
            end
        end
    end

    if orbmentCache.gmesAllComp(1) then
        return true
    end
end

function orbmentCache.reddotCanGmt(pushType,args)
    local orbData = args.orbData
    local starData = args.starData
    if not orbData then
        return false
    end
    for i, v in ipairs(orbData.grid) do
        if v.value == 0 then
            
            if orbmentCache.reddotGmtIndex(1,{grid = v,starData = starData,index = i}) then
                return true
            end
        end
    end
    if orbmentCache.reddotUp(1,starData) then
        return true
    end
    if not orbData.heroids then
        return false
    end
    -- for i, v in ipairs(orbData.heroids) do
    --     if orbmentCache.reddothero(1,v) then
    --         return true
    --     end
    -- end

    if starData.u_Cost == 0 then
        return false
    end
    local data = table.clone( g_tab("TAB_Orbment",orbData.configid))
    data.id = orbData.configid
    if data.Pos + data.ExtraPos <= #orbData.heroids then
        return false
    end
end

function orbmentCache.lockHero(pushtype,args)
    local data = args.data
    if not data then
        return false
    end
    local starData = orbmentCache.getForceAtt(data.StarID)
    local orbData = orbmentCache.info[data.id]
    if #starData > orbData.star then
        return false
    end    
    if #data.u_ExtraCost == 0 then
        return false
    end
    for i, v in ipairs(data.u_ExtraCost) do
        if ItemCache.getItemCount(v[1]) < v[2] then
            return false
        end    
    end

    return true
    
end

function orbmentCache.reddothero(pushtype,heroids)
    local herolist = {}
	for i, v in ipairs(HeroCache.heroInfo) do
		if  not orbmentCache.checkHaveHero(v.id) and v.star >= g_tab("TAB_GlobleValue",10466,"Value") then
			table.insert(herolist, v)
		end
	end
    if #herolist == 0 then
        return false
    end
    if heroids.value == 0 then
        return true
    end
end

function orbmentCache.reddotGmtIndex(pushtype,args)
    local grid = args.grid
    local starData = args.starData
    if not starData then
        return false
    end
    local index = args.index
    if grid.value ~= 0 then
        return false
    end
    if #starData.u_Holes == 0  then
        for i_, v_ in ipairs(ItemCache.itemInfo) do
            if v_.info.ButtonType == 7 then
                return true
            end
        end
        return false
    end
    local hole = starData.u_Holes[index]
    local gmtType = g_tab("TAB_OrbmentHole",hole)
    
    for i_, v_ in ipairs(ItemCache.itemInfo) do
        local data = g_tab("TAB_Item",v_.configid)
        if data.ButtonType == 7 then
            if #gmtType.u_GemType == 0 then
                return true
            end
            local orb = orbmentCache.getOrbData(v_.configid)
            if table.indexof(gmtType.u_GemType,orb.Type )   then
                return true
            end
        end
    end

    return false
end

function orbmentCache.getOrbGm(id)
    if not next(orbmentCache.allOrb) then
        for i, v in ipairs(g_tabSrc("TAB_OrbmentHole")) do
            orbmentCache.allOrb[v.Position] = orbmentCache.allOrb[v.Position] or {}
            orbmentCache.allOrb[v.Position] = v
        end
    end

    return orbmentCache.allOrb[id]
end

function orbmentCache.gmesAllComp(pushType,id)
    
    for i = 1, 4 do
        if orbmentCache.gmesTypeComp(pushType,i) then
            return true
        end
    end
end    

function orbmentCache.gmesTypeComp(pushType,type)
    for i_, v_ in ipairs(ItemCache.itemInfo) do
        local data = g_tab("TAB_Item",v_.configid)
        if data.ButtonType == 7 then
            local orb = orbmentCache.getOrbData(v_.configid)
            if orb.Type == type and orbmentCache.gmesComp(1,v_.configid)  then
                return true
            end
        end
    end
end

function orbmentCache.gmesComp(pushType,id)
    local orb = orbmentCache.getOrbData(id)
    local count = ItemCache.getItemCount(id)
    if orb.Cost == 0 then
        return false
    end
    if math.floor(count/orb.Cost) <= 0 then
        return false
    end    
    return true
end

return orbmentCache