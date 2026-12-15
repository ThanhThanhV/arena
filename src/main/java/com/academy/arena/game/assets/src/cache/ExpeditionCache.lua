local ExpeditionCache = {}

ExpeditionCache.levelid = 0
ExpeditionCache.level = {}
ExpeditionCache.stand = 0
ExpeditionCache.blocks = {}
ExpeditionCache.assistance = {}
ExpeditionCache.hero = {}
ExpeditionCache.buff = {}
ExpeditionCache.assistances = {}

function ExpeditionCache.onMessage(msgid,reader) 
	if msgid == msg_pb.MSGID_EXPEDITION_INIT_RESP and reader.returncode == 0 then
		ExpeditionCache.levelid = reader.levelid
		ExpeditionCache.level = {}
		for i,v in ipairs(reader.level) do
			local level = {}
			level.levelid = v.levelid
			level.progress = v.progress
			table.insert(ExpeditionCache.level, level)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_ENTER_RESP and reader.returncode == 0 then
		ExpeditionCache.stand = reader.stand
		ExpeditionCache.blocks = {}
		print('#reader.block', #reader.block)
		for i,v in ipairs(reader.block) do
			local block = {}
			block.blockid = v.blockid
			block.opened = v.opened
			block.canpick = v.canpick
			block.canjump = v.canjump
			block.item = {}
			-- print('v.blockid', v.blockid, '#v.item', #v.item)
			for j,k in ipairs(v.item) do
				local item = {}
				item.dynamicid = k.dynamicid
				item.hpper = k.hpper
				table.insert(block.item, item)
			end
			table.insert(ExpeditionCache.blocks, block)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_STAND_RESP and reader.returncode == 0 then
		ExpeditionCache.stand = reader.blockid
		print('站立 reader.blockid：', reader.blockid)

	elseif msgid == msg_pb.MSGID_EXPEDITION_BLOCK_RESP and reader.returncode == 0 then
		for i,v in ipairs(ExpeditionCache.blocks) do
			for j,block in ipairs(reader.block) do
				if v.blockid == block.blockid then
					v.opened = block.opened
					v.canpick = block.canpick
					v.canjump = block.canjump
					v.item = {}
					for j,k in ipairs(block.item) do
						local item = {}
						item.dynamicid = k.dynamicid
						item.hpper = k.hpper
						table.insert(v.item, item)
					end
					break
				end
			end
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_ASSISTANCE_LIST_RESP and reader.returncode == 0 then
		ExpeditionCache.assistances = {}
		for i,v in ipairs(reader.assistance) do
			local assis = {}
			assis.hero = HeroCache.copyReaderData(v.hero)
			assis.item = {}
			for j,item in ipairs(v.item) do
				table.insert(assis.item, ItemCache.newReaderData(item))
			end
			table.insert(ExpeditionCache.assistances, assis)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_ASSISTANCE_RESP and reader.returncode == 0 then
		ExpeditionCache.assistance = {}
		for i,v in ipairs(reader.assistance) do
			local assis = {}
			assis.hero = HeroCache.copyReaderData(v.hero)
			assis.item = {}
			for j,item in ipairs(v.item) do
				table.insert(assis.item, ItemCache.newReaderData(item))
			end
			table.insert(ExpeditionCache.assistance, assis)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_HERO_LIST_RESP and reader.returncode == 0 then
		ExpeditionCache.hero = {}
		for i,v in ipairs(reader.hero) do
			local hero = {}
			hero.heroid = v.heroid
			hero.hpper = v.hpper
			table.insert(ExpeditionCache.hero, hero)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_BUFFER_LIST_RESP and reader.returncode == 0 then
		ExpeditionCache.buff = {}
		for i,v in ipairs(reader.bufferid) do
			table.insert(ExpeditionCache.buff, v)
		end

	elseif msgid == msg_pb.MSGID_EXPEDITION_UPDATE_STAND_RESP and reader.returncode == 0 then
		ExpeditionCache.stand = reader.blockid
		print('更新站立 reader.blockid：', reader.blockid)

	elseif msgid == msg_pb.MSGID_EXPEDITION_RESET_LEVEL_RESP and reader.returncode == 0 then
		ExpeditionCache.levelid = 0
		GameUserDefault.setString('exped_signet_10_'..g_player.id, '')
		GameUserDefault.setString('exped_signet_11_'..g_player.id, '')
        GameUserDefault.setString('exped_level_'..g_player.id, '')
        GameUserDefault.setString('exped_mcirc_1_'..g_player.id, '')
        GameUserDefault.setString('exped_mcirc_2_'..g_player.id, '')
        GameUserDefault.setString('exped_monster_'..g_player.id, '')
    elseif msgid == msg_pb.MSGID_EXPEDITION_CLICK_RESP and reader.returncode == 0 then
    	NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_INIT_REQ)
	end
end

function ExpeditionCache.reddotChallenge()
	local reddotalive = GameUserDefault.getString('UIHookFunction'..'_'..'Button_Expedition'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
	print(reddotalive, g_player.entertimes)
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
	if not enters then
		return false
	end
	for i,v in ipairs(ExpeditionCache.level) do
		if g_tab('TAB_ExpeditionLevel', v.levelid, 'ClearLevel') and g_player.levelid >= g_tab('TAB_ExpeditionLevel', v.levelid, 'ClearLevel') and v.progress ~= 100 then
			return true
		end
	end
end

return ExpeditionCache