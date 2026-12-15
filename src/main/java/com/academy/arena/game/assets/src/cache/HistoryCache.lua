local HistoryCache = class("HistoryCache")
-- ht_hero = 1;
-- ht_skill = 2;
HistoryCache.historyDatas = {}

HistoryCache.showNewHero = {}


HistoryCache.tempReward = {}
function HistoryCache.initHistory(history)
	for i,v in ipairs(history) do
		HistoryCache.historyDatas[v.htype] = HistoryCache.historyDatas[v.htype] or {}
		table.insert(HistoryCache.historyDatas[v.htype],v.configid)	
	end
	-- dump(HistoryCache.historyDatas)
end

function HistoryCache.addInfo(history)
	HistoryCache.historyDatas[history.htype] = HistoryCache.historyDatas[history.htype] or {}
	table.insert(HistoryCache.historyDatas[history.htype],history.configid)	
	-- dump(HistoryCache.historyDatas)
end

function HistoryCache.addHeroHistory(heroId)
	HistoryCache.historyDatas[1] = HistoryCache.historyDatas[1] or {}
	table.insert(HistoryCache.historyDatas[1],heroId)
end

function HistoryCache.addSkillHistory(goodsId)
	HistoryCache.historyDatas[2] = HistoryCache.historyDatas[2] or {}
	table.insert(HistoryCache.historyDatas[2],goodsId)
end

function HistoryCache.addRuneHistory(goodsId)
	HistoryCache.historyDatas[3] = HistoryCache.historyDatas[3] or {}
	table.insert(HistoryCache.historyDatas[3],goodsId)
end

function HistoryCache.haveHero(id)
	HistoryCache.historyDatas[1] = HistoryCache.historyDatas[1] or {}
	for i,v in ipairs(HistoryCache.historyDatas[1]) do
		if v == id then
			return true
		end
	end
	return false
end

function HistoryCache.haveSkill(id)
	HistoryCache.historyDatas[2] = HistoryCache.historyDatas[2] or {}
	for i,v in ipairs(HistoryCache.historyDatas[2]) do
		if v == id then
			return true
		end
	end
	return false
end

function HistoryCache.haveRune(id)
	HistoryCache.historyDatas[3] = HistoryCache.historyDatas[3] or {}
	for i,v in ipairs(HistoryCache.historyDatas[3]) do
		if v-v%10 == id-id%10 then
			return true
		end
	end
	return false
end

function HistoryCache.addShowNewHero(v)
	local data = {}
	data.id = v.id
	data.configid = v.configid
	table.insert(HistoryCache.showNewHero,data)
	HistoryCache.openSpriteNew()
end

function HistoryCache.openSpriteNew()
	if g_manager:find("UISpriteNew") then
		return
	end
	if g_manager:find("UISpriteGashaponGet") then
		return
	end
	if g_manager:find("UISpriteGashapon") then
		return
	end

	if FAXINGNAME ~= "yunding" and g_is_ios_check then 
		return
	end
	-- if g_manager:find("UIHuntDetails") then
	-- 	return
	-- end
	
	if #HistoryCache.showNewHero > 0 then
		g_openDlgWithName("UISpriteNew",DlgManager._border)
	end
end

function HistoryCache.haveNewHero(configid)
	for i,v in ipairs(HistoryCache.showNewHero) do
		if v.configid == configid then
			return true
		end
	end
end

function HistoryCache.checkAward(award,showUI)
	-- if not award or #award == 0 then
	-- 	return
	-- end

	-- if g_manager:find("UILoading") then
	-- 	for i,v in ipairs(award) do
	-- 		table.insert(HistoryCache.tempReward,v)
	-- 	end
	-- 	return
	-- end

	-- if showUI == nil then
	-- 	showUI = true
	-- end
	-- for i,v in ipairs(award) do
	-- 	local heroId = v.configid
	-- 	local Quality = g_tab("TAB_Hero",heroId,"InitialStar")
	-- 	-- local OpenReward = g_tab("TAB_Hero",heroId,"OpenReward")
	-- 	if v.award_type == 2 and Quality >= 3  then
	-- 		HistoryCache.addShowNewHero(v)
	-- 	elseif v.award_type == 2 then 
	-- 		if not HistoryCache.haveHero(heroId) and not HistoryCache.haveNewHero(heroId)  then
	-- 			HistoryCache.addShowNewHero(v)
	-- 		end
	-- 	elseif g_tab("TAB_Hero",heroId,"ItemType") == GameConst.IT_HERO_ITEM then
	-- 		if not HistoryCache.haveHero(heroId) and not HistoryCache.haveNewHero(heroId)  then
	-- 			HistoryCache.addShowNewHero(v)
	-- 		end
	-- 	end
		
	-- end

	-- if showUI then
	-- 	local uiSpriteNew = g_manager:find("UISpriteNew")
	-- 	if uiSpriteNew then
	-- 		uiSpriteNew.closeFunc = function ()
	-- 			g_openDlgWithName("UIReward",DlgManager._border,award)
	-- 		end
	-- 	else
	-- 		g_openDlgWithName("UIReward",DlgManager._border,award)
	-- 	end
	-- end

end

function HistoryCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_ENTER_SECEN_RESP then -- 所有背包信息
		-- HistoryCache.initHistory(reader.player.extend.history)
	elseif msgId == msg_pb.MSGID_HISTORY_CREATE_RESP then
		if reader.returncode == 0 then
			-- HistoryCache.addInfo(reader.history)
			-- if reader.history.htype == 1 then
			-- 	HistoryCache.addShowNewHero(reader.history.configid)
			-- end
		end
	elseif msgId == msg_pb.MSGID_HERO_CONTINUITY_CATCH_RESP then
		if reader.award and #reader.award >0 then
			HistoryCache.checkAward(reader.award,false)
		end
	elseif msgId == msg_pb.MSGID_HERO_SENIOR_CATCH_RESP then
		if reader.award and #reader.award >0 then
			HistoryCache.checkAward(reader.award,false)
		end
	elseif msgId == msg_pb.MSGID_HERO_NORMAL_CATCH_RESP then
		if reader.award and #reader.award >0 then
			HistoryCache.checkAward(reader.award,false)
		end
	end
end

return HistoryCache