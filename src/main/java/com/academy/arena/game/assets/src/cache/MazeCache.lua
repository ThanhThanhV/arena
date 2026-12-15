local MazeCache = {}
MazeCache.MazeData = {}
MazeCache.MazeData.challengeCount = 0
MazeCache.MazeData.worldbossCount = 0

function MazeCache.initMazeData(reader)
	MazeCache.MazeData.curlayer = reader.curlayer
	MazeCache.MazeData.maxlayer = reader.maxlayer
	MazeCache.MazeData.mould = reader.mould
	MazeCache.MazeData.resettime = reader.resettime --重置时间
	MazeCache.MazeData.selecthero = reader.selecthero
	MazeCache.MazeData.autonum = reader.autonum

	MazeCache.MazeData.InterfaceData = {}
	MazeCache.MazeData.InterfaceData.hppotion = reader.info.hppotion
	MazeCache.MazeData.InterfaceData.exorcism = reader.info.exorcism
	MazeCache.MazeData.InterfaceData.summon = reader.info.summon
	MazeCache.MazeData.InterfaceData.killnum = reader.info.killnum
	MazeCache.MazeData.InterfaceData.rewardindex = reader.info.rewardindex
	MazeCache.MazeData.InterfaceData.keynum = reader.info.keynum
	MazeCache.MazeData.InterfaceData.usehppotion = reader.info.usehppotion
	MazeCache.MazeData.InterfaceData.useexorcism = reader.info.useexorcism

	MazeCache.MazeData.shoplist = {}
	for i,v in ipairs(reader.shoplist) do
		local data = {}
		data.pos = v.pos
		data.itemid = v.itemid
		data.itemnum = v.itemnum
		data.costid = v.costid
		data.costnum = v.costnum
		data.buycount = v.buycount
		data.limitcount = v.limitcount
		data.discount = v.discount
		data.coordinates = v.coordinates
		data.summon = v.summon

		table.insert(MazeCache.MazeData.shoplist,data)
	end

	MazeCache.MazeData.bufflist = {}
	for i,v in ipairs(reader.bufflist) do
		table.insert(MazeCache.MazeData.bufflist,v)
	end

	MazeCache.MazeData.herolist = {}
	for i,v in ipairs(reader.herolist) do
		local data = {}
		data.configid = v.configid
		data.lv = v.lv
		data.power = v.power
		data.star = v.star
		data.skinid = v.skinid
		data.position = v.position or 0
		data.id = v.id
		data.skillid = {}
		for a,b in ipairs(v.skillid) do
			table.insert(data.skillid,b)
		end
		data.value = {}
		for a,b in ipairs(v.value) do
			table.insert(data.value,b)
		end
		data.value2 = {}
		for a,b in ipairs(v.value2) do
			table.insert(data.value2,b)
		end

		table.insert(MazeCache.MazeData.herolist,data)
	end

	MazeCache.MazeData.bosslist = {}
	for i,v in ipairs(reader.bosslist) do
		local data = {}
		data.pos = v.pos
		data.maxhp = v.maxhp
		data.curhp = v.curhp
		data.failnum = v.failnum
		table.insert(MazeCache.MazeData.bosslist,data)
	end

	MazeCache.MazeData.openpos = {}
	for i,v in ipairs(reader.openpos) do
		table.insert(MazeCache.MazeData.openpos,v)
	end

	-- dump(MazeCache.MazeData.herolist)
	-- dump(MazeCache.MazeData.InterfaceData)
	-- dump(MazeCache.MazeData.bufflist)
	-- dump(MazeCache.MazeData.openpos)
	-- print("====",MazeCache.MazeData.curlayer)
end

function MazeCache.reddotIsland()
	-- if MazeCache.reddotMaze() then
	-- 	return true
	-- end
	-- if MazeCache.reddotChaos() then
	-- 	return true
	-- end
	-- if MazeCache.reddotReverse() then
	-- 	return true
    -- end
    -- if ChessCache.reddotcheck() then
    --     return true
    -- end
	-- if TreasureCache.reddotTreasureMain() then
	-- 	return true
	-- end
	if DuelkingCache.reddotFirstClick() then
		return true
	end
	
	if RebirthCache.rebirthReddot() then
		return true
	end

	if ThreeWaysCache.reddota() then
		return true
	end	

	if AinGrandeCache.reddotMain() then
		return true
	end
end

function MazeCache.reddotReverse()
	if g_is_ios_check then
		return
	end
	if g_player.lv < g_tab('TAB_Adventure', 6, 'OpenLv') or g_player.svropenday < g_tab('TAB_Adventure', 6, 'SeverTime') then
		return
	end
	local ostime = string.split(os.date("%w %H",g_server_time), ' ')
	if tonumber(ostime[1]) > 0 and (tonumber(ostime[1]) % 2) == 0 then
		if tonumber(ostime[2]) < g_tab("TAB_GlobleValue", 10080, 'Value') then --22:00 结算
			if tonumber(ostime[2]) >= g_tab("TAB_GlobleValue", 10079, 'Value') then -- 8:00 开启
				if MazeCache.MazeData.worldbossCount > 0 then
					return true
				end
			end
		end
	end

	if PlayerCache.reverseReddot() then
		return true
	end	
end

function MazeCache.reddotChaos()
	if g_player.lv < g_tab('TAB_Adventure', 8, 'OpenLv') or g_player.svropenday < g_tab('TAB_Adventure', 8, 'SeverTime') then
		return
	end
	if g_player.chaos_free_count > 0 then
		return true
	end
end

function MazeCache.reddotMaze( ... )
	if g_player.lv < g_tab('TAB_Adventure', 5, 'OpenLv') or g_player.svropenday < g_tab('TAB_Adventure', 5, 'SeverTime') then
		return
	end
	if MazeCache.MazeData.herolist and #MazeCache.MazeData.herolist <= 0 then
		return true
	end
	if MazeCache.awardBoxRot() then
		return true
	end
	if MazeCache.changeRot() then
		return true
	end
end

function MazeCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		if reader.returncode == 0 then
			MazeCache.initMazeData(reader)
		end
	elseif msgId == msg_pb.MSGID_MAZE_SELECEHERO_RESP and reader.returncode == 0 then
		MazeCache.MazeData.challengeCount = 0
	elseif msgId == msg_pb.MSGID_DIMENSIONAL_OPEN_RESP and reader.returncode == 0 then
		MazeCache.MazeData.worldbossCount = reader.fightnum
		PushManager.push()
	elseif msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP and reader.returncode == 0 then
		MazeCache.MazeData.herolist = {}
		for i,v in ipairs(reader.herolist) do
			local data = {}
			data.configid = v.configid
			data.lv = v.lv
			data.power = v.power
			data.star = v.star
			data.position = v.position or 0
			data.id = v.id
			data.skillid = {}
			for a,b in ipairs(v.skillid) do
				table.insert(data.skillid,b)
			end
			data.value = {}
			for a,b in ipairs(v.value) do
				table.insert(data.value,b)
			end
			data.value2 = {}
			for a,b in ipairs(v.value2) do
				table.insert(data.value2,b)
			end

			table.insert(MazeCache.MazeData.herolist,data)
		end
	elseif msgId == msg_pb.MSGID_MAZE_AUTOSELECTPOS_RESP and reader.returncode == 0 then
		MazeCache.MazeData.shoplist = MazeCache.MazeData.shoplist or {}
		for i,v in ipairs(reader.shoplist) do
			local data = {}
			data.pos = v.pos
			data.itemid = v.itemid
			data.itemnum = v.itemnum
			data.costid = v.costid
			data.costnum = v.costnum
			data.buycount = v.buycount
			data.limitcount = v.limitcount
			data.discount = v.discount
			data.coordinates = v.coordinates
			data.summon = v.summon

			table.insert(MazeCache.MazeData.shoplist,data)
		end
	end
end

function MazeCache.awardBoxRot()
	local totalData = MazeCache.MazeData.InterfaceData
	if totalData then
		local index = totalData.rewardindex + 1
		if index > #g_tabSrc("TAB_LabyrinthGoal") then
			
		else
			
			local rewardNum = g_tab("TAB_LabyrinthGoal",index,"Number")
			if totalData.killnum >= rewardNum then
				return true
			end	

		end
	end
end

function MazeCache.changeRot( ... )
	if MazeCache.MazeData.openpos and MazeCache.MazeData.curlayer == MazeCache.MazeData.maxlayer then
		local boss = {7,9,17,19,13}
		local deadNum = 0
		for i,v in ipairs(MazeCache.MazeData.openpos) do
			for k,m in ipairs(boss) do
				if v == m then
					deadNum = deadNum + 1
				end
			end
		end
		if deadNum == 5 then
			return
		end
	end
	if MazeCache.MazeData.autonum then
		if g_tab("TAB_GlobleValue",10085,"Value") - MazeCache.MazeData.autonum >0 and g_player.fightpower >= g_tab("TAB_GlobleValue",10084,"Value") then
			return true
		end
	end
end

return MazeCache