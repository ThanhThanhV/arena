local DueldiskCache = {}

DueldiskCache.cardlist = {}
DueldiskCache.cardstatus = {}
DueldiskCache.dueldisk = {}
DueldiskCache.openlist = {}

function DueldiskCache.onMessage(msgid,reader)
	print('msgid', msgid, 'reader.returncode', reader.returncode)
	if msgid == msg_pb.MSGID_CARD_LIST_RESP and reader.returncode == 0 then
		DueldiskCache.cardlist = {}
		print('鉴定孔 #reader.card', #reader.card)
		local openindex = {}
		for i,v in ipairs(reader.card) do
			local card = {}
			card.index = v.index
			card.startime = v.startime or 0
			card.itemid = v.cardbagid
			dump(card)
			table.insert(DueldiskCache.cardlist, card)
			table.insert(openindex, card.index)
		end
		for i=1,4 do
			if not table.indexOf(openindex, i) then
				local card = {}
				card.id = 0
				card.configid = i
				card.index = i
				card.startime = 0
				card.itemid = 0
				table.insert(DueldiskCache.cardlist, card)
			end
		end
		table.sort( DueldiskCache.cardlist, function(a, b)
			if a.index ~= b.index then
				return a.index < b.index
			end
		end )
		DueldiskCache.cardstatus = {}
		for i,v in ipairs(reader.statues) do
			table.insert(DueldiskCache.cardstatus, v)
		end
		print('鉴定孔状态')
		dump(DueldiskCache.cardstatus)
		
	elseif msgid == msg_pb.MSGID_DUELDISK_LIST_RESP and reader.returncode == 0 then 
		-- printLog(reader.dueldisk)
		DueldiskCache.initDuelDisk(reader.dueldisk)

	elseif msgid == msg_pb.MSGID_DUELDISK_UP_LV_RESP and reader.returncode == 0 then 
		DueldiskCache.initDuelDisk(reader.artifact)

	elseif msgid == msg_pb.MSGID_DUELDISK_BREAK_LV_RESP and reader.returncode == 0 then 
		DueldiskCache.initDuelDisk(reader.artifact)

	elseif msgid == msg_pb.MSGID_CARD_IDENTIFY_CARD_SPEED_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)

	elseif msgid == msg_pb.MSGID_CARD_IDENTIFY_CARD_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)

	elseif msgid == msg_pb.MSGID_CARD_IDENTIFY_CARD_INLAY_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)

	elseif msgid == msg_pb.MSGID_CARD_IDENTIFY_CARD_STRIP_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)

	elseif msgid == msg_pb.MSGID_CARD_IDENTIFY_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)

	elseif msgid == msg_pb.MSGID_CARD_LOCK_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LIST_REQ)
		
	elseif msgid == msg_pb.MSGID_CARD_UP_STAR_RESP and reader.returncode == 0 then 
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)
		
	end
end

function DueldiskCache.initDuelDisk(dueldisk)
	local disk = {}
	disk.lv = dueldisk.lv
	disk.breaklv = dueldisk.breaklv
	disk.hole = {}
	for i,v in ipairs(dueldisk.hole) do
		disk.hole[i] = v
	end
	disk.power = dueldisk.power
	disk.attribute = {}
	for i,v in ipairs(dueldisk.attribute) do
		local attr = {}
		attr.id = v.id
		attr.value = v.value
		table.insert(disk.attribute, attr)
	end
	disk.addattribute = {}
	if dueldisk.addattribute then
		for i,v in ipairs(dueldisk.addattribute) do
			local attr = {}
			attr.id = v.id
			attr.value = v.value
			table.insert(disk.addattribute, attr)
		end
	end
	if not DueldiskCache._attribute then
		DueldiskCache._attribute = table.clone(disk.attribute)
	end
	if not DueldiskCache._addattribute then
		DueldiskCache._addattribute = table.clone(disk.addattribute)
	end
	if not DueldiskCache._power then
		DueldiskCache._power = dueldisk.power
	end
	DueldiskCache.dueldisk = disk
end

function DueldiskCache.reddotDueldisk()
	if g_tab("TAB_GlobleValue", 10292, 'Value') then
		if g_player.lv >= g_tab("TAB_GlobleValue", 10292, 'Value') then
		else
			return
		end
	end
	if DueldiskCache.reddotTaskIde() then
		return true
	end
	local dueopen = true
	for i,v in ipairs(MissionCache.duedisk) do
		if v.status == 0 then
			dueopen = false
			break
		end
	end
	if #MissionCache.duedisk > 0 and dueopen then
	else
		return
	end
	if DueldiskCache.reddotTabIde() then
		return true
	end
	if DueldiskCache.reddotTabCard() then
		return true
	end
end

function DueldiskCache.reddotTaskIde()
	for i,v in ipairs(g_tabSrc('TAB_DueldiskOpen')) do
		for j,k in ipairs(MissionCache.duedisk) do
			if k.configid == v.id then
				if k.status == 0 and k.progress >= v.Progress and v.Type ~= 13 and v.Type ~= 27 then
					return true
				end
				 if v.Type == 13 then
		            if  g_player.lv >= v.u_Param[1] and v.status == 0 then
		                return true
		            end
		        end
		        if  v.Type == 27 then
		            if  g_player.fightpower >= v.u_Param[1] and v.status == 0 then
		                return true
		            end
		        end


			end

		end
	end
end

function DueldiskCache.reddotTabIde()

	if DueldiskCache.reddotCanIde() then
		return true
	end
	if DueldiskCache.reddotIdeFinish() then
		return true
	end
end

function DueldiskCache.reddotTabCard()
	if DueldiskCache.reddotCardInlay() then
		return true
	end
	if DueldiskCache.reddotIdeUp() then
		return true
	end
	if DueldiskCache.reddotCardUp() then
		return true
	end
end

--有已解锁且不在鉴定中的鉴定位，且背包中有未鉴定的卡片时，决斗盘页签，鉴定子页签，鉴定位上显示红点。
function DueldiskCache.reddotCanIde()
	local baglist = {}
	for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
		if not table.indexOf(baglist, v.Item) then
			table.insert(baglist, v.Item)
		end
	end
	local hascardbag
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		if table.indexOf(baglist, v.configid) then
			hascardbag = true
			break
		end
	end
	for i,v in ipairs(DueldiskCache.cardstatus) do
		if i <= 2 then
			if hascardbag and v == 1 and DueldiskCache.cardlist[i].startime == 0 then
				return true
			end
		else
			if hascardbag and RechargeCache.dueldisk and DueldiskCache.cardlist[i].startime == 0 then
				return true
			end
		end
	end
end

--有已鉴定完成但未领取的卡片时，决斗盘页签，鉴定子页签上显示红点。领取后红点消除
function DueldiskCache.reddotIdeFinish()
	local gettime = function(itemtype)
		for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
			if v.Item == itemtype then
				return v.Time
			end
		end
	end
	for i,v in ipairs(DueldiskCache.cardlist) do
		if v.startime > 0 and g_server_time >= v.startime + gettime(v.itemid) then
			return true
		end
	end
end

--有已解锁且未镶嵌卡片的镶嵌位时，决斗盘页签，决斗盘子页签，镶嵌位上显示红点，镶嵌后红点消除
function DueldiskCache.reddotCardInlay()
	local cardnum = 0
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		local data = g_tab("TAB_Item",v.configid)
		if data.ButtonType == 5 then
			if v.heroid ~= 0 then
				if v.count == 1 then
				else
					cardnum = cardnum - 1 + v.count
				end
			else
				cardnum = cardnum + v.count
			end
		end
	end
	if cardnum == 0 then
		return
	end
	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
			if i <= 2 then
				if v == 0 and DueldiskCache.cardstatus[i] ~= 0 then
					return true
				end
			else
				if v == 0 and RechargeCache.dueldisk then
					return true
				end
			end
		end
	end
end

--决斗盘可升级/升阶时，决斗盘页签，决斗盘子页签，升级/升阶按钮上显示红点，不可升级/升阶后红点消除
function DueldiskCache.reddotIdeUp()
	if DueldiskCache.dueldisk.lv and DueldiskCache.dueldisk.lv > 0 and DueldiskCache.dueldisk.lv < g_tab('TAB_DueldiskGrade', #g_tabSrc('TAB_DueldiskGrade'), 'MaxLevel') then
		local u_Cost = {}
		if DueldiskCache.dueldisk.lv < g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'MaxLevel') then
			u_Cost = g_tab('TAB_DueldiskLevel', DueldiskCache.dueldisk.lv, 'u_Cost')
		else
			u_Cost = g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'u_Cost')
		end
		for i,v in ipairs(u_Cost) do
			if ItemCache.getItemCount(v[1]) < v[2] then
				return nil
			end
		end
		return true
	end
end

--已镶嵌卡片，且该卡片可以升星/进化时，决斗盘页签，决斗盘子页签，镶嵌了卡片的镶嵌位上显示红点，不可升星/进化后红点消除
function DueldiskCache.reddotCardUp()
	local getnextLvdata = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.Star > card.Star then
				return v
			end
		end
	end
	local getnextEvodata = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.EvoLevel > card.EvoLevel then
				return v
			end
		end
	end
	local iscanEvo = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.EvoLevel > 0 then
				return true
			end
		end
	end
	local getitemnum = function(costid)
		local costitem = g_tab('TAB_Item', costid)
		local netitem = ItemCache.getItemInfoByConfigid(costid)
		if netitem then
			if costitem.ButtonType == 5 then
				if netitem.heroid ~= 0 then
					return netitem.count - 1 - 1
				else
					return netitem.count -1
				end
			else
				return netitem.count
			end
		end
		return 0
	end
	if not DueldiskCache.dueldisk.hole then
		return
	end
	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		if v > 0 then
			local card = g_tab("TAB_DuelCard", v)
			local nextlvdata = getnextLvdata(card)
			local u_Cost
			if nextlvdata then
				u_Cost = card.u_StarCost
			elseif g_tab("TAB_GlobleValue", 10293, 'Value') and g_player.lv >= g_tab("TAB_GlobleValue", 10293, 'Value') and iscanEvo(card) then
				local nxtevodata = getnextEvodata(card)
				if nxtevodata then
					u_Cost = card.u_EvoCost
				end
			end
			if u_Cost then
				for j,k in ipairs(u_Cost) do
					if getitemnum(k[1])-1 < k[2] then
						return
					end
				end
				return true
			end
		end
	end
end

function DueldiskCache.reddotEachcardUp(pushtype, index)
	local getnextLvdata = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.Star > card.Star then
				return v
			end
		end
	end
	local getnextEvodata = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.EvoLevel > card.EvoLevel then
				return v
			end
		end
	end
	local iscanEvo = function(card)
		for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
			if v.Type == card.Type and v.EvoLevel > 0 then
				return true
			end
		end
	end

	local getitemnum = function(costid)
		local costitem = g_tab('TAB_Item', costid)
		local netitem = ItemCache.getItemInfoByConfigid(costid)
		if netitem then

			if DueldiskCache.dueldisk.hole[index] == costitem.CardId then
				if costitem.ButtonType == 5 then
					if netitem.heroid ~= 0 then
						return netitem.count - 1 -1
					else
						return netitem.count - 1
					end
				else
					return netitem.count-1
				end
			else
				if costitem.ButtonType == 5 then
					if netitem.heroid ~= 0 then
						return netitem.count - 1
					else
						return netitem.count
					end
				else
					return netitem.count
				end
			end
		end
		return 0
	end
	if not DueldiskCache.dueldisk.hole then
		return
	end
	local cardnum = 0
	local cardtypes = {}
	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		if v > 0 then
			table.insert(cardtypes, g_tab("TAB_DuelCard", v, 'Type'))
		end
	end
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		local data = g_tab("TAB_Item",v.configid)
		if data.ButtonType == 5 then
			if not table.indexOf(cardtypes, g_tab("TAB_DuelCard", data.CardId, 'Type')) then
				if v.heroid ~= 0 then
					if v.count == 1 then
					else
						cardnum = cardnum - 1 + v.count
					end
				else
					cardnum = cardnum + v.count
				end
			end
		end
	end
	if cardnum > 0 then
		for i,v in ipairs(g_tabSrc('TAB_DueldiskHole')) do
			if i == index then
				if DueldiskCache.dueldisk.breaklv and DueldiskCache.dueldisk.breaklv >= v.ClearGrade and DueldiskCache.dueldisk.hole[i] == 0 then
					return true
				end
			end
		end
	end
	for i,v in ipairs(DueldiskCache.dueldisk.hole) do
		if i == index then
			if v > 0 then
				local card = g_tab("TAB_DuelCard", v)
				local nextlvdata = getnextLvdata(card)
				local u_Cost
				if nextlvdata then
					u_Cost = card.u_StarCost
				elseif g_tab("TAB_GlobleValue", 10293, 'Value') and g_player.lv >= g_tab("TAB_GlobleValue", 10293, 'Value') and iscanEvo(card) then
					local nxtevodata = getnextEvodata(card)
					if nxtevodata then
						u_Cost = card.u_EvoCost
					end
				end
				if u_Cost then
					for j,k in ipairs(u_Cost) do
						if getitemnum(k[1]) < k[2] then
							return
						end
					end
					return true
				end
			end
		end
	end
end
return DueldiskCache