local ConquerCache = {}
ConquerCache.blocks = {}
ConquerCache.heros = {}
function ConquerCache.initBlock(v)
	local data = {}
	data.block_id = v.block_id
	data.block_state = v.block_state
	data.block_type  = v.block_type
	data.configid = v.configid
	data.data = {}
	if v.data and #v.data > 0 then
		for _i,_v in ipairs(v.data) do
			table.insert(data.data,_v)
		end
	end
	if v.heroes and #v.heroes > 0 then
		data.heroes,data.weapon,data.hearten,data.monster,data.reliefer,data.dueldisk,data.support= ConquerCache.initConquerHero(v.heroes)
		-- data.fightpower = ConquerCache.getRivalFight(data.heroes)
	end
	data.goods = {}
	if v.goods and #v.goods > 0 then
		for i,v in ipairs(v.goods) do
			table.insert(data.goods,ConquerCache.initConquerGoods(v))
		end
	end
	if v.rival  then
		data.rival = {}
		data.rival.level		= v.rival.level		
		data.rival.name		    = v.rival.name		
		data.rival.headid		= v.rival.headid		
		data.rival.headframe	= v.rival.headframe	
		data.rival.titleid		= v.rival.titleid		
		data.rival.modelid		= v.rival.modelid		
		data.rival.fightpower	= v.rival.fightpower	
		data.fightpower         = v.rival.fightpower
	end
	return data
end

function ConquerCache.initConquerHero(heroes) 
	-- herotp 	= 1;
	-- weapon	= 2;
	-- hearten = 3;
	-- monster = 4;
	-- reliefer = 5;
	-- dueldisk = 6;
	-- support = 7; //援军载具
	local herotp = {}
	local weapon = {}
	local hearten= {}
	local monster= {}
	local reliefer = {}
	local dueldisk = {}
	local support = {}
	for i,v in ipairs(heroes) do
		local data = {}
		data.id         = v.id
		data.configid	= v.configid
		data.level		= v.level		
		data.fightpower	= v.fightpower	
		data.position	= v.position	
		data.lv         = v.level
		data.hp_percent	= v.hp_percent or 100
		data.star = v.star
		data.btype  = v.btype
		data.fight     = v.fightpower
		if v.btype == 1 then
			table.insert(herotp,data)
		elseif v.btype == 2 then
			weapon = data
		elseif v.btype == 3 then
			hearten = data
		elseif v.btype == 4 then
			monster = data
		elseif v.btype == 5 then
			reliefer = data
		elseif v.btype == 6 then
			dueldisk = data
		elseif v.btype == 7 then
			support = data
		else
			table.insert(herotp,data)
		end

	end
	
	return herotp,weapon,hearten,monster,reliefer,dueldisk,support
end



function ConquerCache.initConquerGoods(shop)
	local data = {}
	data.pos		= shop.pos			
	data.itemid		= shop.itemid		
	data.itemnum	= shop.itemnum		
	data.costid		= shop.costid		
	data.costnum	= shop.costnum		
	data.buycount	= shop.buycount	
	data.limitcount	= shop.limitcount	
	data.discount	= shop.discount	
	return data
end

function ConquerCache.updateBlock(block_infos)
	for i,v in ipairs(ConquerCache.blocks) do
		for _i,_v in ipairs(block_infos) do
			if v.block_id == _v.block_id then
				ConquerCache.blocks[i] = ConquerCache.initBlock(_v)
			end
		end
	end
end

function ConquerCache.updateBlockDShop(block_id,shop) 
	for i,v in ipairs(ConquerCache.blocks) do
		if v.block_id == block_id then
			ConquerCache.blocks[i] = ConquerCache.initBlock(v)
		end
	end
end

function ConquerCache.updateHeros(heroes) 
	for i,v in ipairs(ConquerCache.heros) do
		for _i,_v in ipairs(heroes) do
			if v.id == _v.id then
				ConquerCache.heros[i].hp_percent = _v.hp_percent
			end
		end
	end
end

function ConquerCache.updateSingleHeros(heroes)
	for i,v in ipairs(ConquerCache.heros) do
		if v.id == heroes.id then
			ConquerCache.heros[i] = heroes
		end
	end
end

function ConquerCache.getRivalFight(heroes)
	local fightpower = 0
	for i,v in ipairs(heroes) do
		fightpower = fightpower + v.fightpower
	end
	return fightpower
end

function ConquerCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_INFO_RESP and reader.returncode == 0 then 
		-- printLog(reader)
		ConquerCache.blocks = {}
		ConquerCache.GoldCoin = reader.item1
		ConquerCache.medal = reader.item2
		ConquerCache.floor = reader.floor
		ConquerCache.box_open = reader.box_open
		ConquerCache.start_time = reader.start_time
		ConquerCache.last_record = reader.last_record
		ConquerCache.auto_challenge = reader.auto_challenge
		for i,v in ipairs(reader.blocks) do
			table.insert(ConquerCache.blocks,ConquerCache.initBlock(v))
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HIRE_LIST_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_HERO_LIST_RESP and reader.returncode == 0 then     --获取英雄列表
		-- printLog(reader)
		if reader.heroes and #reader.heroes > 0 then
			for i,v in ipairs(reader.heroes) do
			    ConquerCache.updateHeroList(v)
			end
		end
	elseif msgId == msg_pb.MSG_CONQUER_SKILL_LIST_RESP and reader.returncode == 0 then      --获取技能列表
		
		ConquerCache.skills_ids = reader.skills_ids
	elseif msgId == msg_pb.MSGID_CONQUER_SELECT_SKILL_RESP and reader.returncode == 0 then  --技能选择
		ConquerCache.updateBlock(reader.block_infos)
		ConquerCache.skill_ids = reader.skill_ids
	elseif msgId == msg_pb.MSGID_CONQUER_BUY_RESP and reader.returncode == 0 then           --商店购买
		ConquerCache.updateBlock(reader.block_infos)
	elseif msgId == msg_pb.MSGID_CONQUER_GIVE_UP_SHOP_RESP and reader.returncode == 0 then  --放弃购买
		ConquerCache.updateBlock(reader.block_infos)
	elseif msgId == msg_pb.MSGID_CONQUER_RELIVE_RESP and reader.returncode == 0 then        --复活
		ConquerCache.updateBlock(reader.block_infos)
		ConquerCache.updateSingleHeros(reader.hero)
	elseif msgId == msg_pb.MSGID_CONQUER_WATER_RESP and reader.returncode == 0 then         --泉水
		ConquerCache.updateBlock(reader.block_infos)
		ConquerCache.updateHeros(reader.heroes) 
	elseif msgId == msg_pb.MSGID_CONQUER_CHALLENGE_RESP and reader.returncode == 0 then     --挑战
		ConquerCache.GoldCoin = reader.item1
		ConquerCache.medal = reader.item2
		ConquerCache.updateBlock(reader.block_infos)
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HIRE_LIST_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_HIRE_RESP and reader.returncode == 0 then          --租英雄
		local data = {}
		data.id = reader.hero.id
		data.configid = reader.hero.configid
		data.level = reader.hero.level
		data.lv   = reader.hero.level
		data.star = reader.hero.star
		data.fightpower = reader.hero.fightpower
		data.fight = reader.hero.fightpower
		data.btype = reader.hero.btype
		table.insert(ConquerCache.heros,data)
		ConquerCache.updateBlock(reader.block_infos)
	elseif msgId == msg_pb.MSGID_CONQUER_NEXTFLOOR_RESP and reader.returncode == 0  then    --进下层
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_INFO_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_OPEN_BOX_RESP and reader.returncode == 0 then      --开宝箱
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_INFO_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_INFO_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_HIRE_LIST_RESP and reader.returncode == 0 then
		ConquerCache.setHireList(reader.heroes)
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HERO_LIST_REQ)
	elseif msgId == msg_pb.MSGID_CONQUER_RESET_RESP and reader.returncode == 0 then
		if g_player.lineups then
			g_player.lineups[29] = g_player.lineups[1]
			g_player.lineups[29][1].lineuptype = 29
			local lineup = g_player.lineups[29][1]
			local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
			readerline.lineuptype = lineup.lineuptype
			readerline.index = 0
			readerline.formationid = lineup.formationid
			readerline.weaponid = lineup.weaponid
			readerline.heartenid = lineup.heartenid
			readerline.relieferid = lineup.relieferid
			for i,v in ipairs(lineup.heroid) do
				readerline.heroid:append(v)
			end
			for i,v in ipairs(lineup.cards) do --临时阵容无法镶嵌卡片
				readerline.cards:append(v)
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
		end
	end
end

function ConquerCache.updateHeroList(heros)
	local heroInfo = table.clone(ConquerCache.heros)
	for i,v in ipairs(heroInfo) do
		if v.id == heros.id then
			local data = {}
			if v.lease then
				data = ConquerCache.heros[i]
				data.hp_percent = heros.hp_percent or 100
				ConquerCache.heros[i] = data
				break
			else
				data = HeroCache.copyReaderData(v)
				data.hp_percent	= heros.hp_percent or 100
				ConquerCache.heros[i] = data
				break
			end
		end
	end
end

function ConquerCache.setHireList(heroes)
	-- ConquerCache.heros = table.clone(HeroCache.heroInfo)
	ConquerCache.heros = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.lv > 20 then
			table.insert(ConquerCache.heros,v)
		end
	end
	if heroes and #heroes > 0 then
		for i,v in ipairs(heroes) do
			local data = {}
			data.id         = v.id
			data.configid	= v.configid	
			data.level		= v.level		
			data.fightpower	= v.fightpower	
			data.position	= v.position	
			data.lv         = v.level
			data.hp_percent	= v.hp_percent or 100
			data.star       = v.star
			data.btype      = v.btype
			data.fight      = v.fightpower
			data.lease = true
			table.insert(ConquerCache.heros,data)
		end
	end
end

function ConquerCache.getHeroInfo(id)
	for i,v in ipairs(ConquerCache.heros) do
		if v.id == id then
			return v
		end
	end
end

function ConquerCache.getLineup()
	if not ConquerCache.islinehasHero() then
		g_player.lineups[29] = g_player.lineups[1]
		g_player.lineups[29][1].lineuptype = 29
	end
	local line =  table.clone(g_player.lineups[29][1])
	for i,v in ipairs(line.heroid) do
		if v ~= 0 and ConquerCache.getHeroInfo(v) then
			local hp = ConquerCache.getHeroInfo(v).hp_percent or 100
			if hp <= 0 then
				g_player.lineups[29][1].heroid[i] = 0
			end
		else
			g_player.lineups[29][1].heroid[i] = 0
		end
	end
	if line.relieferid ~= 0 and ConquerCache.getHeroInfo(line.relieferid)  then
		local hp = ConquerCache.getHeroInfo(line.relieferid).hp_percent or 100
		if hp <= 0 then
			g_player.lineups[29][1].relieferid = 0
		end
	else
		g_player.lineups[29][1].relieferid = 0
	end
	return g_player.lineups[29][1]
end

function ConquerCache.islinehasHero()
	local isHave = false
	for i,v in ipairs(g_player.lineups[29][1].heroid) do
		if v~= 0 then
			isHave = true
		end
	end 
	if g_player.lineups[29][1].relieferid ~= 0 then
		isHave = true
	end
	return isHave
end

function ConquerCache.reddotAdvChampion(...)
	if next(ConquerCache.blocks) and ConquerCache.blocks[1] and  ConquerCache.blocks[1].block_state == 3 then 
        return true
	else
		return false
	end
end

return ConquerCache