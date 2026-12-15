
GuildCache.fightLineUp = {}
GuildCache.myCraftPositionInfo = {}
GuildCache.otherPositionInfo = {}

GuildCache.ScoreRanks = {}
GuildCache.WorldRanks = {}

GuildCache.fightEnemyGuildId = 0
GuildCache.fightEnemyGuildName = ""
GuildCache.fightEnemyScore = 0
GuildCache.fightEnemyRank = 0

function GuildCache.initLineUp(reader)
	GuildCache.fightLineUp = {}
	print("----------lineup-",#reader.lineup)
	for i,lineup in ipairs(reader.lineup) do
		table.insert(GuildCache.fightLineUp,GuildCache.getLineUpDataByReader(lineup))
	end
end

function GuildCache.getLineUpInfo(id)
	for i,v in ipairs(GuildCache.fightLineUp) do
		if v.id == id  then
			return v
		end
	end
end

function GuildCache.getMyLineUpInfo()
	local datas = {}
	for i,v in ipairs(GuildCache.fightLineUp) do
		if v.playerid == g_player.id  then
			table.insert(datas,v)
		end
	end
	return datas
end

function GuildCache.getLineUpInfoByPlayerId(playerid)
	local datas = {}
	for i,v in ipairs(GuildCache.fightLineUp) do
		if v.playerid == playerid  then
			table.insert(datas,v)
		end
	end
	return datas
end

function GuildCache.getCanSetCraft()
	local datas = {}
	for i,v in ipairs(GuildCache.fightLineUp) do
		if v.craft == 0  then
			table.insert(datas,v)
		end
	end
	return #datas,datas
end

function GuildCache.getLineUpCraftNum()
	-- local datas = {}
	-- for i,v in ipairs(GuildCache.fightLineUp) do
	-- 	if v.craft ~= 0  then
	-- 		table.insert(datas,v)
	-- 	end
	-- end
	-- return #datas,datas
	local datas = {}
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.pos ~= 0 and v.lineup and v.lineup.hero and #v.lineup.hero > 0 then
			table.insert(datas,v)
		end
	end
	return #datas,datas
end

function GuildCache.getLineUpInfoByCraftAndPos(craft,pos)
	for i,v in ipairs(GuildCache.fightLineUp) do
		if v.craft == craft and v.position == pos then
			return v
		end
	end
end

function GuildCache.getLineUpFight(fightLineUp)
	local num = 0
	for i,v in ipairs(fightLineUp.hero) do
		if v.id ~= 0 then
			num = v.fight + num
		end
	end

	return num
end

-- function GuildCache.getLineUpInfoByCraft(craft)
-- 	local datas = {}
-- 	for i,v in ipairs(GuildCache.fightLineUp) do
-- 		if v.craft == craft  then
-- 			table.insert(datas,v)
-- 		end
-- 	end
-- 	return datas
-- end

function GuildCache.getLineUpInfoByCraft(craft)
	local datas = {}
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.craft == craft and v.pos ~= 0 and v.lineup and v.lineup.hero and #v.lineup.hero > 0 then
			table.insert(datas,v)
		end
	end
	return datas
end

-- message Lineup
-- {
-- 	optional uint64 id			= 1;

-- 	optional uint32 playerid	= 2;

-- 	optional uint32 index		= 3;
	
-- 	optional uint32	craft		= 4;    第几个舰艇

-- 	optional uint32	position	= 5;	舰艇的第几个位置

-- 	repeated hero.Hero	hero	= 6;
-- }

-- message Position
-- {
-- 	optional uint32 craft = 1;

-- 	optional uint32 pos = 2;

-- 	optional uint32 hp = 3;

-- 	optional Lineup lineup = 4;
-- }



function GuildCache.getLineUpDataByReader(lineup,_data) -- 格式化
	if not lineup then
		return
	end
	local data = _data or {}	
	data.id = lineup.id 
	data.playerid = lineup.playerid 
	data.index = lineup.index
	data.craft = lineup.craft 
	data.position = lineup.position
	data.playername = lineup.playername
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        data.playername = g_name_decode(lineup.playername)
    end	
	data.configid = lineup.configid
	data.hero = {}
	for j,hero in ipairs(lineup.hero) do
		local hData = HerosCache.getHeroCopyDataByReader(hero)
		table.insert(data.hero,hData)
	end
	return data
end

function GuildCache.getAllCraftMaxHp()
	local hp = 0
	for i=1,5 do
		hp = hp + GuildCache.getCraftMaxHp(i)
	end
	return hp
end

function GuildCache.getCraftMaxHp(craft)
	return g_tab("TAB_GuildWarCraft",craft,"Hp")
end

function GuildCache.getCrafts(craft)
	local datas = {}
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.craft == craft then
			table.insert(datas,v)
		end
	end
	return datas
end

function GuildCache.getCraftHp(craft)
	local hp = 0
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.craft == craft then
			hp = hp + v.hp
		end
	end
	if hp > 0 then
		hp = hp + g_tab("TAB_GuildWarCraft",craft,"ExtHp")
	end
	return hp
end

function GuildCache.getCraftStarNum(craft,position)
	local craftInfo = g_tab("TAB_GuildWarCraft",craft)
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.craft == craft and v.pos == position then
			local starNum = v.hp/craftInfo.StarHp
			return starNum
		end
	end
	return 0 
end

function GuildCache.getCraftAllStarNum(craft)
	local starNum = 0
	for i=1,6 do
		starNum = GuildCache.getCraftStarNum(craft,i) + starNum
	end
	return starNum
end

function GuildCache.getOtherCrafts(craft)
	local datas = {}
	for i,v in ipairs(GuildCache.otherPositionInfo) do
		if v.craft == craft then
			table.insert(datas,v)
		end
	end
	return datas
end

function GuildCache.getOtherCraftHp(craft)
	local hp = 0
	for i,v in ipairs(GuildCache.otherPositionInfo) do
		if v.craft == craft then
			hp = hp + v.hp
		end
	end

	if hp > 0 then
		hp = hp + g_tab("TAB_GuildWarCraft",craft,"ExtHp")
	end
	return hp
end

function GuildCache.getMyAllCraftHp()
	local hp = 0
	for i=1,5 do
		hp = hp + GuildCache.getCraftHp(i)
	end
	return hp
end

function GuildCache.getOtherAllCraftHp()
	local hp = 0

	for i=1,5 do
		hp = hp + GuildCache.getOtherCraftHp(i)
	end
	
	return hp
end

function GuildCache.getMyLeavePositionNum()
	local num = 0
	for i,v in ipairs(GuildCache.myCraftPositionInfo) do
		if v.hp == 0 then
			num = num + 1
		end
	end
	return num
end

function GuildCache.getLeavePositionNum()
	local num = 0
	for i,v in ipairs(GuildCache.otherPositionInfo) do
		if v.hp == 0 then
			num = num + 1
		end
	end
	return num
end

function GuildCache.getPositionDataByReader(position,_data) -- 格式化
	local data = _data or {}
	data.craft = position.craft
	data.pos = position.pos
	data.hp = position.hp
	data.lineup = GuildCache.getLineUpDataByReader(position.lineup)
	return data
end

function GuildCache.initMyCraftInfo(reader)
	GuildCache.myCraftPositionInfo = {}
	-- test
	-- reader.position = {}

	-- for i =1,5 do
	-- 	for j = 1 , 6 do
	-- 		local data = {}
	-- 		data.craft = i
	-- 		data.pos = j
	-- 		data.hp = 0
	-- 		reader.position[(i-1)*6 +j] = data
	-- 	end
	-- end
	-- dump(reader.position)
	--test
	for i,position in ipairs(reader.position) do
		table.insert(GuildCache.myCraftPositionInfo,GuildCache.getPositionDataByReader(position))
	end
end

function GuildCache.initOtherCraftInfo(reader)
	GuildCache.otherPositionInfo = {}
	GuildCache.fightEnemyGuildId = reader.factionid or 0
	GuildCache.fightEnemyGuildName = reader.factionname or ""
	GuildCache.fightEnemyScore = reader.score or 10000
	GuildCache.fightEnemyRank = reader.rank or 0
		-- test
	-- reader.position = {}

	-- for i =1,5 do
	-- 	for j = 1 , 6 do
	-- 		local data = {}
	-- 		data.craft = i
	-- 		data.pos = j
	-- 		data.hp = 0
	-- 		reader.position[(i-1)*6 +j] = data
	-- 	end
	-- end
	-- dump(reader.position)
	--test

	for i,position in ipairs(reader.position) do
		table.insert(GuildCache.otherPositionInfo,GuildCache.getPositionDataByReader(position))
	end
end

function GuildCache.updateLineUp(reader)
	local lineups = reader.lineup
	for i,lineup in ipairs(lineups) do
		local isUpdate = false
		for j,data in ipairs(GuildCache.fightLineUp) do
			if lineup.id == data.id then
				data.playerid = lineup.playerid 
				data.index = lineup.index 
				data.craft = lineup.craft 
				data.position = lineup.position
				data.playername = lineup.playername
				data.configid = lineup.configid
				data.hero = {}
				for j,hero in ipairs(lineup.hero) do
					local hData = HerosCache.getHeroCopyDataByReader(hero)
					table.insert(data.hero,hData)
				end
				isUpdate = true
				break
			end
		end
		if not isUpdate then
			local data = {}
			data.id = lineup.id 
			data.playerid = lineup.playerid 
			data.index = lineup.index 
			data.craft = lineup.craft 
			data.position = lineup.position
			data.playername = lineup.playername
			data.configid = lineup.configid
			data.hero = {}
			for j,hero in ipairs(lineup.hero) do
				local hData = HerosCache.getHeroCopyDataByReader(hero)
				table.insert(data.hero,hData)
			end
			table.insert(GuildCache.fightLineUp,data)
		end
	end
end

function GuildCache.initWorldRank(reader)
	GuildCache.WorldRanks = {}
	for i,v in ipairs(reader.rank) do
	-- for i=1,10 do
		local data = {}
		data.name = v.name 
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	        data.name = g_name_decode(v.name)
	    end	
		data.faction = {}
		for k,faction in ipairs(v.faction) do
		-- for i=1,3 do
			local factionData = {}
			factionData.name = faction.name
			factionData.icon = faction.icon
			table.insert(data.faction,factionData)
		end

		table.insert(GuildCache.WorldRanks,data)
	end
end

function GuildCache.initFactionScoreRank(reader)
	GuildCache.ScoreRanks = {}
	for i,v in ipairs(reader.rank) do
	-- for i=1,10 do
		local data = {}
		data.id = v.id 
		data.name = v.name 
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	        data.name = g_name_decode(v.name)
	    end	
		data.score = v.score 
		table.insert(GuildCache.ScoreRanks,data)
	end
end
