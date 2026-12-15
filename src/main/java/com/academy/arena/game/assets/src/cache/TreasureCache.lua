local TreasureCache = {}

--副本
TreasureCache.maplist = {}
TreasureCache.mapdata = {}
TreasureCache.count = 0
TreasureCache.buycount = 0

--抽奖
TreasureCache.luckdraw = {}
TreasureCache.luckdraw.boxstatus = 0
TreasureCache.luckdraw.luckycount = 0
TreasureCache.luckdraw.totalcount = 0
TreasureCache.luckdraw.free = 0
TreasureCache.luckdraw.mylog = {}
TreasureCache.luckdraw.slog = {}
TreasureCache.adventureNumTen = 0

--方案
TreasureCache.schemelist = {}

function TreasureCache.onMessage(msgid,reader)
	TreasureCache.onMapMessage(msgid,reader)
	TreasureCache.onLuckMessage(msgid,reader)
	TreasureCache.onSchemeMessage(msgid,reader)
end

function TreasureCache.onLuckMessage(msgid,reader)
	if msgid == msg_pb.MSGID_TREASURE_OPEN_LUCKDRAW_RESP and reader.returncode == 0 then
		TreasureCache.luckdraw = {}
		TreasureCache.luckdraw.boxstatus = reader.boxstatus
		TreasureCache.luckdraw.luckycount = reader.luckycount
		TreasureCache.luckdraw.totalcount = reader.totalcount
		TreasureCache.luckdraw.free = reader.free
		TreasureCache.luckdraw.mylog = {}
		for i,v in ipairs(reader.mylog) do
			local log = {}
			log.name = v.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        log.name = g_name_decode(v.name)
		    end	
			log.rewardid = v.rewardid
			TreasureCache.luckdraw.mylog[#reader.mylog - i + 1] = log
		end
		TreasureCache.luckdraw.slog = {}
		for i,v in ipairs(reader.slog) do
			local log = {}
			log.name = v.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        log.name = g_name_decode(v.name)
		    end	
			log.rewardid = v.rewardid
			TreasureCache.luckdraw.slog[#reader.slog - i + 1] = log
		end
	elseif msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_RESP and reader.returncode == 0 then
		TreasureCache.luckdraw.luckycount = reader.luckycount
		TreasureCache.luckdraw.totalcount = reader.totalcount
		TreasureCache.luckdraw.free = reader.free
		TreasureCache.luckdraw.mylog = {}
		for i,v in ipairs(reader.mylog) do
			local log = {}
			log.name = v.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        log.name = g_name_decode(v.name)
		    end	
			log.rewardid = v.rewardid
			TreasureCache.luckdraw.mylog[#reader.mylog - i + 1] = log
		end
		TreasureCache.luckdraw.slog = {}
		for i,v in ipairs(reader.slog) do
			local log = {}
			log.name = v.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        log.name = g_name_decode(v.name)
		    end	
			log.rewardid = v.rewardid
			TreasureCache.luckdraw.slog[#reader.slog - i + 1] = log
		end
	elseif msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_BOX_RESP and reader.returncode == 0 then
		TreasureCache.luckdraw.boxstatus = reader.boxstatus
		if TreasureCache.luckdraw.boxstatus == 0  then
			TreasureCache.luckdraw.totalcount = TreasureCache.luckdraw.totalcount - g_tab('TAB_TreasureLotteryReward', #g_tabSrc('TAB_TreasureLotteryReward'), 'RewardNum')
		end
	end
end

function TreasureCache.onMapMessage(msgid,reader)
	if msgid == msg_pb.MSGID_TREASURE_INFO_RESP and reader.returncode == 0 then
		TreasureCache.maplist = {}
		TreasureCache.mapdata = {}
		TreasureCache.tolstar = 0
		for i,v in ipairs(reader.maplist) do
			if g_tab('TAB_TreasureStage', v.stage) then
				local map = {}
				map.stage = v.stage
				map.boxstatus = v.boxstatus
				map.holdlist = {}
				map.starnum = 0
				for j,k in ipairs(v.holdlist) do
					local hold = {}
					hold.level = k.level
					hold.startype = {}
					for m,n in ipairs(k.startype) do
						print(m,n)
						table.insert(hold.startype, n)
					end
					map.starnum = map.starnum + #hold.startype
					table.insert(map.holdlist, hold)
				end
				table.insert(TreasureCache.maplist, map)
				TreasureCache.mapdata[v.stage] = map
				TreasureCache.tolstar = TreasureCache.tolstar + map.starnum
			end
		end
		TreasureCache.count = reader.count
		TreasureCache.buycount = reader.buycount

	elseif msgid == msg_pb.MSGID_TREASURE_GETBOXREWARD_RESP and reader.returncode == 0 then
		if TreasureCache.mapdata[reader.stage] then
			TreasureCache.mapdata[reader.stage].boxstatus = reader.boxstatus
		end
    elseif msgid == msg_pb.MSGID_TREASURE_GRAIL_WAR_INFO_RESP and reader.returncode == 0 then
    	    TreasureCache.adventureNumTen = reader.diamond_play_count
	elseif msgid == msg_pb.MSGID_TREASURE_CHALLENGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_INFO_REQ)

	elseif msgid == msg_pb.MSGID_TREASURE_AUTO_RESP and reader.returncode == 0 then
		TreasureCache.count = reader.count
		TreasureCache.buycount = reader.buycount

	elseif msgid == msg_pb.MSGID_TREASURE_BUY_RESP and reader.returncode == 0 then
		TreasureCache.count = reader.count
		TreasureCache.buycount = reader.buycount
	end
end

function TreasureCache.onSchemeMessage(msgid,reader)
	if msgid == msg_pb.MSGID_TREASURE_SCHEME_LIST_RESP and reader.returncode == 0 then
		TreasureCache.schemelist = {}
		for i,v in ipairs(reader.scheme) do
			local scheme = {}
			scheme.configid = v.configid
			scheme.name = v.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        scheme.name = g_name_decode(v.name)
		    end	
			scheme.itemid = {}
			for i,v in ipairs(v.itemid) do
				table.insert(scheme.itemid, v)
			end
			table.insert(TreasureCache.schemelist, scheme)
		end
		table.sort(TreasureCache.schemelist, function(a, b)
			if a.configid ~= b.configid then
				return a.configid < b.configid
			end
		end)

	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_OPEN_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_LIST_REQ)

	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_NAME_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_LIST_REQ)

	elseif msgid == msg_pb.MSGID_TREASURE_SCHEME_SAVE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_LIST_REQ)
	end
end

function TreasureCache.setSchemeAvailability()
	for i,v in ipairs(TreasureCache.schemelist) do
		for j,k in ipairs(v.itemid) do
			if not ItemCache.getItemInfo(k) then
				v.itemid[j] = 0
			end
		end
	end
end

function TreasureCache.reddotTreasureMain()
	if g_is_ios_check then
		return
	end
	local island = g_tab("TAB_Adventure", 9)
	local openlv2 = false
	if #island.u_OpenLv2 > 0 then
		if g_player.lv >= island.u_OpenLv2[1] and g_player.worldLv >= island.u_OpenLv2[2] then
			openlv2 = true
		end
	end
	if island.OpenLv <= g_player.lv and island.SeverTime <= g_player.svropenday or openlv2 then
	else
		return
	end
	if TreasureCache.count > 0 then
		return true
	end
	for i=1,#g_tabSrc('TAB_TreasureStage') do
		if TreasureCache.reddotTreasureReward(1, i) then
			return true
		end
	end
	if TreasureCache.reddotTreasureBox() then
		return true
	end

	if ActivityCache.reddotWarMainFund() then
		return true
	end

	if TreasureCache.reddotTreasureBuilding() then
		return true
	end
end

function TreasureCache.reddotTreasureBuilding()
	if TreasureCache.reddotTreasureLuck() then
		return true
	end
	if TreasureCache.reddotTreasureBox() then
		return true
	end
end

function TreasureCache.reddotTreasureLuck()
	if g_is_ios_check then
		return
	end
	local island = g_tab("TAB_Adventure", 9)
	local openlv2 = false
	if #island.u_OpenLv2 > 0 then
		if g_player.lv >= island.u_OpenLv2[1] and g_player.worldLv >= island.u_OpenLv2[2] then
			openlv2 = true
		end
	end
	if island.OpenLv <= g_player.lv and island.SeverTime <= g_player.svropenday or openlv2 then
	else
		return
	end
	if TreasureCache.luckdraw.free == 0 then
		return true
	end
end

function TreasureCache.reddotTreasureReward(pushtype, stage)
	if TreasureCache.mapdata[stage] then
		local totolStar = TreasureCache.mapdata[stage].starnum
		local boxstatus = TreasureCache.mapdata[stage].boxstatus
		for i,v in ipairs(g_tab('TAB_TreasureStage', stage, 'u_StarPrice')) do
			if not g_isFinishByIndex(boxstatus, i) and totolStar >= v[1] then
				return true
			end
		end
	end
end

function TreasureCache.reddotTreasureBox()
	for i,v in ipairs(g_tabSrc('TAB_TreasureLotteryReward')) do
		if not g_isFinishByIndex(TreasureCache.luckdraw.boxstatus, i) and TreasureCache.luckdraw.totalcount >= v.RewardNum then
			return true
		end
	end
end

return TreasureCache