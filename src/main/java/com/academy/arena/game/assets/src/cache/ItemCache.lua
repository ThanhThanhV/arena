local ItemCache  = {}

ItemCache.itemInfo = {}
function ItemCache.initData(reader)
	ItemCache.itemInfo = {}
	for i,v in ipairs(reader.item) do
		local data = ItemCache.newReaderData(v)
		table.insert(ItemCache.itemInfo,data)
	end
end
function ItemCache.getItemAllInfo()
	return ItemCache.itemInfo
end


function ItemCache.newReaderData(v)
	local data = {}
	data.id				= v.id			
	data.configid		= v.configid	
	data.count			= v.count		
	data.heroid			= v.heroid		
	data.washcount		= v.washcount		
	data.prop			= {}
	data.ItemType       = g_tab("TAB_Item", v.configid, 'ItemType')
	data.u_SkinID   	= g_tab("TAB_Item", v.configid, 'u_SkinID')
	if v.score then
		data.score = v.score
	end
	for k,m in ipairs(v.prop) do
		local tempData = {}
		tempData.id = m.id
		tempData.value = m.value
		tempData.washcount = m.washcount
		table.insert(data.prop,tempData)
	end
	data.skill			= {}
	for k,m in ipairs(v.skill) do
		table.insert(data.skill,m)
	end
	data.ready_prop		= {}
	for k,m in ipairs(v.ready_prop) do
		local tempData = {}
		tempData.id = m.id
		tempData.value = m.value
		tempData.washcount = m.washcount
		table.insert(data.ready_prop,tempData)
	end
	data.ready_skill	= {}
	for k,m in ipairs(v.ready_skill) do
		table.insert(data.ready_skill,m)
	end
	data.refinelv 		= v.refinelv 
	return data
end

function ItemCache.addInfo(reader)
	for i,v in ipairs(reader.item) do
		local data = ItemCache.newReaderData(v)
		table.insert(ItemCache.itemInfo,data)
	end

end

function ItemCache.removeInfo(reader)
	for i,v in ipairs(reader.itemid) do
		local id = v
		table.remove(ItemCache.itemInfo,ItemCache.getItemInfoIndex(id))
	end	
end

function ItemCache.updateInfo(reader)
	for i,v in ipairs(reader.item) do
		local data = ItemCache.getItemInfo(v.id)
		if not data then
			data = ItemCache.newReaderData(v)
			table.insert(ItemCache.itemInfo,data)
		else
			data.id				= v.id			
			data.configid		= v.configid	
			data.count			= v.count		
			data.heroid			= v.heroid		
			data.washcount		= v.washcount		
			data.prop			= {}
			for k,m in ipairs(v.prop) do
				local tempData = {}
				tempData.id = m.id
				tempData.value = m.value
				tempData.washcount = m.washcount
				table.insert(data.prop,tempData)
			end
			data.skill			= {}
			for k,m in ipairs(v.skill) do
				table.insert(data.skill,m)
			end
			data.ready_prop		= {}
			for k,m in ipairs(v.ready_prop) do
				local tempData = {}
				tempData.id = m.id
				tempData.value = m.value
				tempData.washcount = m.washcount
				table.insert(data.ready_prop,tempData)
			end
			data.ready_skill	= {}
			for k,m in ipairs(v.ready_skill) do
				table.insert(data.ready_skill,m)
			end
			data.refinelv 		= v.refinelv 
		end
	end
end

function ItemCache.getItemInfoIndex(id)
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.id == id then
			return i
		end
	end

	return 0
end

function ItemCache.getItemInfo(id)
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.id == id then
			return v
		end
	end

	return nil
end

function ItemCache.getItemCount(configid)
	local num = 0
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.configid == configid then
			num = num + v.count
		end
	end
	if num ~= 0 then
		return num
	end

	configid = tonumber(configid)
	local ItemType = g_tab("TAB_Item",configid,"ItemType")
	if type(ItemType) == 'table' then
		print("------道具不存在",configid)
		return 0 
	end
	if not ItemType then
		print("------道具不存在",configid)
		return 0 
	end
	if ItemType == 5001 then
		return HeroCache.getHeroCount(configid)
	end
	if math.floor(ItemType /1000) == 8 then
		local subType = ItemType
		if subType == 8001 then
			return g_player.gold
		elseif subType == 8002 then
			return g_player.diamond
		elseif subType == 8003 then
			return g_player.risk
		elseif subType == 8004 then
			return g_player.exp
		elseif subType == 8005 then -- 精灵经验
			return g_player.hero_exp
		elseif subType == 8006 then
			return g_player.catch_score
		elseif subType == 8007 then
			return g_player.faction_money
		elseif subType == 8008 then --联盟经验
			return GuildCache.myGuildData.exp or 0
		elseif subType == 8009 then
			return g_player.arena_money
		elseif subType == 8015 then
			return g_player.instance_score or 0
		elseif subType == 8014 then -- 幸运星
			return g_player.pray 
		elseif subType == 8012 then
			return GuildCache.myGuildData.enliven or 0
		elseif subType == 8013 then --个人活跃度
			return g_player.enliven
		elseif subType == 8010 then -- 徽章
			return g_player.badge	
		elseif subType == 8011 then -- 荣誉
			return g_player.honor 
		elseif subType == 8016 then
			return g_player.champion_score
		elseif subType == 8018 then -- 活跃积分
			return g_player.task_score 
		elseif subType == 8017 then -- 冒险积分
			return g_player.adventure_score 
		elseif subType == 8027 then  -- 友情值
			return g_player.friend_gift	
		elseif subType == 8028 then -- 
			return g_player.rune_elite 	
		elseif subType == 8029 then
			return g_player.guess_money -- 竞猜币	
		elseif subType == 8026 then
			return g_player.prophet_crystal -- 竞猜币	
		elseif subType == 8036 then
			return g_player.war_rank_score	
		elseif subType == 8023 then
			return g_player.treasure_score		
		elseif subType == 8037 then
			return g_player.dimensional_score			
		elseif subType == 8021 then
			return g_player.reslove_score
		elseif subType == 8039 then
			return g_player.heroscore
		elseif subType == 8040 then
			return g_player.unrealscore
		end
		return 0
	end
	return 0

end

--支持二维数组
function ItemCache.checkItemEnough(u_arry)
	for i,v in ipairs(u_arry) do
		local id = v[1]
		if not id then
			return true
		end
		local num = v[2]
		if not num then
			return true
		end
		id = tonumber(id)
		num = tonumber(num)
		if not ItemCache.getItemCount(id) then
			return 
		end
		if ItemCache.getItemCount(id) <num then
			return
		end
	end

	return true
end

function ItemCache.getItemInfoByConfigid(configid)
	local item
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.configid == configid then
			if item then
				item.count = item.count + v.count
			else
				item = table.clone(v)
			end
		end
	end
	return item
end

function ItemCache.isHavecardInline(CardId)
	-- body
	for i,v in ipairs(g_player.lineups) do
		if v[1].cards and  table.indexOf(GameConst.GameLineTypeCK,v[1].lineuptype) then
			for _i,_v in ipairs(v[1].cards) do
				if _v == CardId then
					return CardId
				end
			end
		end
	end

	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		if v == CardId then
			return CardId
		end
	end
end

function ItemCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ITEM_BAG_RESP then
		print("道具数据")
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_GRAIL_WAR_INFO_REQ)
		ItemCache.initData(reader)
	elseif msgId == msg_pb.MSGID_ITEM_DELETE_RESP then -- 删除物品
		ItemCache.removeInfo(reader)
	elseif msgId == msg_pb.MSGID_ITEM_CREATE_RESP then -- 增加物品
		ItemCache.addInfo(reader)
	elseif msgId == msg_pb.MSGID_ITEM_UPDATE_RESP then -- 更新物品
		ItemCache.updateInfo(reader)
	elseif msgId == msg_pb.MSGID_ITEM_DAY_COUNT_RESP then
		printLog(reader)
		g_showListTips(string.format( g_getStrById(4488),reader.count,g_tab("TAB_Item", reader.itemid,"s_Name")))
	end
end

function ItemCache.reddotEquipTabs(pushtype, args)
	for i,v in ipairs(g_tabSrc("TAB_EquipComp")) do
        local data = g_tab("TAB_Item",v.id)
        local epic = 0
        if args.buttontype == data.ButtonType and args.itemtype == data.ItemType and not args.epic then
            epic = 1
            if ItemCache.reddotEquipCompose(1, v.id, epic) then
            	return true
            end
        elseif v.Type == 2 and args.epic then
            epic = 2
        	if ItemCache.reddotEquipCompose(1, v.id, epic) then
            	return true
            end
        end
    end
end

function ItemCache.reddotEquipCompose(pushtype, configid, epic)
	local compData = g_tab("TAB_EquipComp",configid)
    local type = compData.Type
    if epic ~= type then
        return false
    end
	local nextDataconfigid = compData.NeeditemId
	local count = ItemCache.getItemCount(nextDataconfigid )
	local num = math.floor( count/compData.NeedNum )
	-- print('local num = math.floor( ', count, '/', compData.NeedNum, ')', 'configid:', configid)
	return num > 0
end

-- 背包
function ItemCache.reddotBagMain()
	-- if ItemCache.reddotSkinPieceMain() then
	-- 	return true
	-- end
	if ItemCache.reddotPieceMain() then
		return true
	end
end

function ItemCache.reddotPieceMain()
	for i,v in ipairs(ItemCache.itemInfo) do
		local data = g_tab("TAB_Item",v.configid)
		if v.heroid == 0 and data.ButtonType == 3 and ItemCache.reddotPieceCompose(1, v.id) then
			return true
		end
	end
end

function ItemCache.reddotSkinPieceMain()
	for i,v in ipairs(ItemCache.itemInfo) do
		local data = g_tab("TAB_Item",v.configid)
		if data.ButtonType == 2 and #data.u_ComposeID > 0 and ItemCache.reddotPieceCompose(1, v.id) then
			return true
		end
	end
end

function ItemCache.reddotPieceCompose(pushtype, id)
	local item = ItemCache.getItemInfo(id)
	local data = g_tab("TAB_Item",item.configid)
	if #data.u_ComposeID > 0 and item.count >= data.u_ComposeID[2] then
		return true
	end
end



return ItemCache