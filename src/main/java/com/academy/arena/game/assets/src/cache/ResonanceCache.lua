local ResonanceCache 	= {}
ResonanceCache.hero 	= {}
ResonanceCache.resonate = {}
ResonanceCache.towerHistory = {}
ResonanceCache.equipInfo = {}
function ResonanceCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_RESONATE_INIT_RESP and reader.returncode == 0 then
		ResonanceCache.hero = reader.hero
		ResonanceCache.resonate = {}
		for i,v in ipairs(reader.resonate) do
			ResonanceCache.resonate[v.configid] = v
		end
		ResonanceCache.lv = reader.lv
		ResonanceCache.maxlv = reader.maxlv
	elseif msgid == msg_pb.MSGID_RESONATE_UPDATE_RESP and reader.returncode == 0 then
		ResonanceCache.resonate[reader.resonate.configid] = reader.resonate
	elseif msgid == msg_pb.MSGID_RESONATE_UPLV_RESP	and reader.returncode == 0 then
		if reader.lv then
			ResonanceCache.lv = reader.lv
		else
			ResonanceCache.lv = ResonanceCache.lv +1
		end	
	elseif msgid == msg_pb.MSGID_RESONATE_HISTORY_RESP and reader.returncode == 0 then
		ResonanceCache.towerHistory = {}
		for i,v in ipairs(reader.list) do
			local data = {}
			data.configid = v.congfigid
			data.star = v.star
			data.lv = v.lv
			data.break_lv = data.break_lv
			table.insert(ResonanceCache.towerHistory,data)
		end
	elseif msgid == msg_pb.MSGID_RESONATE_ADVANCED_RESP and reader.returncode == 0 then	
		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_INIT_REQ)
	elseif msgid == msg_pb.MSGID_RESONATE_GETEXTENDS_RESP and reader.returncode == 0 then
		ResonanceCache.equipInfo = {}
		for i,v in ipairs(reader.list) do
			local hero = {}
			hero.heroid = v.base.heroid
			hero.index = v.base.index

			local sun = {}
			for k,p in ipairs(v.extends) do
				local hero = {}
				hero.baseid = p.baseid
				hero.heroid = p.heroid
				hero.index = p.index
				hero.Rune = p.Rune
				hero.Treasure = p.Treasure
				hero.Fixed_skill = p.Fixed_skill
				table.insert(sun,hero)
			end
			ResonanceCache.equipInfo[i] = ResonanceCache.equipInfo[i] or {}
			ResonanceCache.equipInfo[i].hero = hero
			ResonanceCache.equipInfo[i].sun = sun
		end
	end
end

-- 5改6补丁
function ResonanceCache.isOpend()
	local girdnum = 0
	local firsron = false
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		for k,v in pairs(ResonanceCache.resonate) do
			girdnum = girdnum + 1
			if v.configid == 1 and v.heroid > 0 then
				firsron = true
			end
		end
	else
		for k,v in ipairs(ResonanceCache.resonate) do
			girdnum = girdnum + 1
			if v.configid == 1 and v.heroid > 0 then
				firsron = true
			end
		end	
	end	
	
	if firsron or girdnum > 1 then
		return true
	end
end

function ResonanceCache.isResonateHero(heroid)
	if heroid == 0 then
		return
	end
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		for k,v in pairs(ResonanceCache.resonate) do
			if v.heroid == heroid then
				return v
			end
		end
	else
		for k,v in ipairs(ResonanceCache.resonate) do
			if v.heroid == heroid then
				return v
			end
		end
	end	
	
end

function ResonanceCache.reddotGirdMatrial()

	if ResonanceCache.lockItem( ) then
		return true
	end	
	if ResonanceCache.reddotAct() then
		return true
	end	
	if ResonanceCache.reddotLevelUp() then
		return true
	end	
end

function ResonanceCache.lockItem( )
	local num = 0
	
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		num = 0
		for k,v in pairs(ResonanceCache.resonate) do
			if v.configid < 36 then
				num = num + 1
			end	
		end
	else
		for k,v in ipairs(ResonanceCache.resonate) do
			num = num + 1
		end	
	end	
	print(num)
	if num < #g_tabSrc('TAB_Resonance') then
		local u_ClearKey = g_tab('TAB_Resonance', num + 1, 'u_ClearKey')
		if not u_ClearKey then
			return
		end
		if ItemCache.getItemCount(u_ClearKey[1]) and u_ClearKey[2] and ItemCache.getItemCount(u_ClearKey[1]) >= u_ClearKey[2] then
			return true
		end
	end
end
function ResonanceCache.reddotAct()
	if g_tab("TAB_GlobleValue",10355,"Value") and g_player.lv < g_tab("TAB_GlobleValue",10355,"Value") then
		return false
	end	
	local list = {}
	for i,v in ipairs(ResonanceCache.hero) do
		--print(i, v)
		table.insert(list, HeroCache.getHeroInfo(v))
	end
	if not ResonanceCache.lv or ResonanceCache.lv == 0 and #list == 6 then
		for i,v in ipairs(list) do
			if v.lv < 340 or v.star <13 then
				return false
			end	
		end
		return true
	end	
	return false
end

function ResonanceCache.reddotLevelUp( ... )
	if not ResonanceCache.lv or ResonanceCache.lv == 0 then
		return false
	end	
	for i,v in ipairs(g_tabSrc("TAB_ResonanceLevel")) do
		if v.id == ResonanceCache.lv then
			for k,p in ipairs(v.u_Levelup) do
				if ItemCache.getItemCount(p[1]) < p[2] then
					return false
				end	
			end	
		end		
	end
	local data = g_tabSrc("TAB_ResonanceLevel")
	
	if data[#data].id <= ResonanceCache.lv or ResonanceCache.lv >=ResonanceCache.maxlv  then
		return false
	end	
	return true
end

function ResonanceCache.isSunHero(id)
	for i,v in ipairs(ResonanceCache.equipInfo) do
		for k,p in ipairs(v.sun) do
			if p.heroid == id then
				return p,v.hero.heroid
			end	
		end
	end

	return false
end

function ResonanceCache.isBaseHero(id)
	for i,v in ipairs(ResonanceCache.equipInfo) do
		if v.hero.heroid == id then
			return v.hero
		end	
	end

	return false
end

function ResonanceCache.getBaseHero(id)
	for i,v in ipairs(ResonanceCache.equipInfo) do
		if v.hero.heroid == id then
			return v
		end	
	end
	for i,v in ipairs(ResonanceCache.equipInfo) do
		for k,p in ipairs(v.sun) do
			if p.heroid == id then
				return v,k
			end	
		end	
	end
	return false
end

function ResonanceCache.getBaseByIndex(index)
	if ResonanceCache.equipInfo[index] then
		return ResonanceCache.equipInfo[index].hero.heroid
	else
		return false
	end		
end

function ResonanceCache.getChildAtt( id,att )
    if not id or not att then
        return 
    end
    local  sunData,baseid = ResonanceCache.isSunHero(id)   
    local sunhero = g_tab("TAB_Hero",HeroCache.getHeroInfo(sunData.heroid).configid,"HeroType")
    local basehero =  g_tab("TAB_Hero",HeroCache.getHeroInfo(baseid).configid,"HeroType")
   
    -- local data = g_tab("TAB_Attribute",att)
    print(att,sunhero,basehero)
    for k,p in ipairs(g_tabSrc("TAB_ResonanceAtt")) do
        if att == p.AttributeA and table.indexOf(p.u_HeroTypeA,basehero ) and table.indexOf(p.u_HeroTypeB,sunhero)  then
            -- for a,b in ipairs(g_tabSrc("TAB_Attribute")) do
            --     if b.id == p.AttributeB  then
            --         att = b.id
            --         return att
            --     end    
            -- end
            return p.AttributeB
            -- break
        end     
    end 
    return att
end

function ResonanceCache.getChildSkill( id,skill )
    if not id or not skill then
        return 
    end
    local  sunData,baseid = ResonanceCache.isSunHero(id)   
    local sunhero = g_tab("TAB_Hero",HeroCache.getHeroInfo(sunData.heroid).configid,"HeroType")
    local basehero =  g_tab("TAB_Hero",HeroCache.getHeroInfo(baseid).configid,"HeroType")
   
    local data = g_tab("TAB_Skill",skill)
    for k,p in ipairs(g_tabSrc("TAB_ResonanceSkill")) do
        if data.GroupID == p.HeroGroupSkillA and table.indexOf(p.u_HeroTypeA,basehero ) and table.indexOf(p.u_HeroTypeB,sunhero)  then
            for a,b in ipairs(g_tabSrc("TAB_Skill")) do
                if b.GroupID == p.HeroGroupSkillB and data.Level == b.Level then
                	dump(b.id)
                    skill = b.id
                    return skill
                end    
            end
            break
        end     
    end 
    return skill
end

function ResonanceCache.getResonanceEquip()
	local lock = {}
	for i,v in ipairs(ResonanceCache.equipInfo) do
		for k,p in ipairs(v.sun) do
			if p.heroid == -1 then
				local data = {}
				data.x = i
				data.y = k
				data.value = p
				table.insert(lock,data)
			end	
		end
	end

	table.sort(lock,function ( a,b )
		if a.y ~= b.y then	
			return a.y <b.y
		end	
		if a.x ~= b.x then
			return a.x <b.x
		end
		
	end)
	if not next(lock) then
		return  false
	end

	if ResonanceCache.getResonanceEquipXandY(lock[1]) then
		return true
	end	
end

function ResonanceCache.getResonanceEquipXandY(lock)
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_ResonanceEquipopen")) do
		if lock.x == v.OriginPost and lock.y == v.Position then
			data = v
			break
		end	
	end
	if g_player.lv < data.OpenLv then
		return false
	end	
	if not next(data.u_OpenNeed) then
		return false
	end	
	if ItemCache.getItemCount(data.u_OpenNeed[1]) < data.u_OpenNeed[2] then
		return false
	end

	return true
end

function ResonanceCache.checkLineSunAndBase(sdata,lineup)
	if not sdata then
		return
	end
	local sunData,baseid = ResonanceCache.isSunHero(sdata.id)
	local lineup = lineup
	if sunData then
		for i,v in ipairs(lineup.heroid) do
			if v == baseid and v ~= 0 then
				return true
			end
			if v ~= 0 and v ~= sdata.id then
				local s,b = ResonanceCache.isSunHero(v)
				if b == baseid then
					return true
				end	
			end	
		end

		if lineup.relieferid ~= 0 and lineup.relieferid == baseid then
			return true
		end
		if lineup.relieferid ~= 0 and v ~= sdata.id  then
			local s,b = ResonanceCache.isSunHero(lineup.relieferid)
			if b == baseid then
				return true
			end	
		end	
	end	
	local isBase = ResonanceCache.isBaseHero(sdata.id)
	if isBase then
		local baseData = ResonanceCache.getBaseHero(sdata.id)
		local data = baseData
		for k,p in ipairs(data.sun) do
			for i,v in ipairs(lineup.heroid) do
				if v == p.heroid and v ~= 0 then
					return true
				end
			end	
			if lineup.relieferid ~= 0 and lineup.relieferid == p.heroid then
				return true
			end
		end	
		print("-----12")
	end
	return false
end

return ResonanceCache
