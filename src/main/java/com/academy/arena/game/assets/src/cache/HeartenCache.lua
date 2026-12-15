local HeartenCache 		= {}
HeartenCache.hearten 	= {}
HeartenCache.heartennum = 0
HeartenCache.favor = 0
HeartenCache.active = 0
HeartenCache.nfree_time = 0
HeartenCache.rewarded = {}
HeartenCache.HeartenEquip = {}
HeartenCache.HeartenAssistList = {}
function HeartenCache.crtInitHearten()
	local hearten = {}
	hearten.configid  	= 1
	hearten.exp			= 1
	hearten.lv			= 1
	hearten.skilllv		= 1
	hearten.refinelv	= 1
	hearten.sealcount	= 1
	return hearten
end

function HeartenCache.getHeartenInfoByconfigid(configid)
	for p,q in pairs(HeartenCache.hearten) do
		if q.configid == configid then
			return q
		end
	end
end

function HeartenCache.initAssistData(reader)
	HeartenCache.HeartenAssistList = {}
	for i,v in ipairs(reader.list) do
		local data = HeartenCache.updateAssistlist(v)
		HeartenCache.HeartenAssistList[v.configid] = data
	end
end

function HeartenCache.updateAssistlist(reader)
	local data = {}
	data.configid   = reader.configid
	data.primary_id = reader.primary_id
	data.hold_count = reader.hold_count
	data.assits_ids = {}
	table.insert(data.assits_ids,data.primary_id)
	for i,v in ipairs(reader.assits_ids) do
		table.insert(data.assits_ids,v)
	end
	return data
end

function HeartenCache.getAssistByconfigid(configid)
	for i,v in ipairs(HeartenCache.HeartenAssistList) do
		if v.configid == configid then
			return v
		end
	end
end

function HeartenCache.getAssistIndexByconfigid(configid)
	for i,v in pairs(HeartenCache.HeartenAssistList) do
		if v.primary_id == configid then
			return true,i
		elseif table.indexOf(v.assits_ids,configid) then
			return false,i
		end
	end
end


function HeartenCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_HEARTEN_NEW_LIST_RESP and reader.returncode == 0 then
		HeartenCache.favor = reader.favor
		HeartenCache.active = reader.active
		HeartenCache.nfree_time = reader.free_time + g_init_zone_time
	elseif msgid == msg_pb.MSGID_HEARTEN_LIST_RESP and reader.returncode == 0 then
		HeartenCache.hearten 	= {}
		HeartenCache.free_time = reader.free_time
		HeartenCache.free_count = reader.free_count
		HeartenCache.rewarded = {}
		for i,v in ipairs(g_tabSrc('TAB_HeartenOpen')) do
			HeartenCache.rewarded[i] = 0
		end
		-- dump(reader.rewarded)
		if reader.rewarded then
			for i,v in ipairs(reader.rewarded) do
				HeartenCache.rewarded[v] = v
			end
		end
		HeartenCache.daily_awarded = reader.daily_awarded
		-- printLog(reader)
		HeartenCache.heartennum = 0
		--print('-=-=-=-=MSGID_HEARTEN_LIST_RESP-=-=-=-=-')
		for i,v in ipairs(reader.hearten) do
			--print(i, v)
			HeartenCache.hearten[v.configid] = v
			HeartenCache.heartennum = HeartenCache.heartennum + 1
		end

		if HeartenCache.heartennum > 0 then
			if g_manager:find('UICity') then
				g_manager:find('UICity'):updateBtns()
				g_manager:find('UICity'):updateAllFuncOpenState()
			end
		end
		
		-- 剧情解锁进度
		if not HeartenCache.operaProgress then
			if GameUserDefault.getString('supportprogress_'..g_player.id) ~= '' then
				HeartenCache.operaProgress = strToTable(GameUserDefault.getString('supportprogress_'..g_player.id))
			else
				local Tabsrc = g_tabSrc('TAB_HeartenOpen')
				HeartenCache.operaProgress = {}
				for i=1,#Tabsrc do
					HeartenCache.operaProgress[i] = 0
				end
				GameUserDefault.setString('supportprogress_'..g_player.id, tableToStr(HeartenCache.operaProgress))
			end
		end

		if g_manager:find('UICityActivity') then
			g_manager:find('UICityActivity'):initTimeAct()
		end
	elseif msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		local ishave = false
		for i,v in pairs(HeartenCache.hearten) do
			if v.configid == reader.hearten.configid then
				ishave = true
			end
		end
		if ishave then
			HeartenCache.hearten[reader.hearten.configid] = reader.hearten
		else
			NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_LIST_REQ)
		end
	elseif msgid == msg_pb.MSGID_HEARTEN_EQUIP_LIST_RESP then
		printLog(reader)
		HeartenCache.is_rewards = reader.is_rewards
		HeartenCache.HeartenEquip = {}
		for i,v in ipairs(reader.equip) do
			local data = {}
			data.pos = v.pos
			data.configid = v.configid
			data.star = v.star
			table.insert(HeartenCache.HeartenEquip,data)
		end
		
	elseif msgid == msg_pb.MSGID_HEARTEN_UPLV_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_SEAL_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_REFINE_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_FREE_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_AUTO_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_OPEN_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_HEARTEN_FREE_INFO_RESP and reader.returncode == 0 then
		HeartenCache.free_time = reader.free_time
		HeartenCache.free_count = reader.free_count
	elseif msgid == msg_pb.MSGID_HEARTEN_RESETSKILL_RESP and reader.returncode == 0 then
		g_award(reader)	
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_LIST_RESP and reader.returncode == 0 then
		HeartenCache.initAssistData(reader)
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_RESP and reader.returncode == 0 then
		-- local data = HeartenCache.updateAssistlist(reader.combine)
		-- HeartenCache.HeartenAssistList[reader.combine.configid] = data
		-- NetWorkManager
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_COMBINE_LIST_REQ)
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_DISMISS_RESP and reader.returncode == 0 then
		-- HeartenCache.HeartenAssistList[reader.configid] = nil
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_COMBINE_LIST_REQ)
	end
end

function HeartenCache.calsuit()
	local suit
	if not HeartenCache.HeartenEquip or  #HeartenCache.HeartenEquip < 4 then
		suit = 0
	else
		for i,v in ipairs(HeartenCache.HeartenEquip) do
			if not suit then
				suit = v.star
			end
			suit = math.min(suit,v.star)
		end
	end
	return suit
end

function HeartenCache.spriteMaxLv(configid)
	local count = 0
	for i,v in ipairs(g_tabSrc("TAB_HeartenSprite")) do
		if configid == v.HeartenID then
			count = count + 1
		end
	end
	return count
end

function HeartenCache.isCheckAssist()
	return true
end

-- 应援导入
function HeartenCache.redddotSupImportMain()
	if HeartenCache.reddotDailyReward() then
		return true
	end
	if HeartenCache.reddotSupImportActivate() then
		return true
	end
	if HeartenCache.reddotHeartenOpen() then
		return true
	end
	if HeartenCache.reddotHeartenEquip() then
		return true
	end
end

function HeartenCache.reddotHeartenEquipByPos(pos)
	
	for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
		if _v.Position == pos then
			local ispos = false
			for i,v in ipairs(HeartenCache.HeartenEquip) do
				if _v.Position == v.pos then
					ispos = true
					if _v.Amount == v.star then
						if #_v.u_Consume[1] > 0 and ItemCache.getItemCount(_v.u_Consume[1][1]) >= _v.u_Consume[1][2]  and  ItemCache.getItemCount(_v.u_Consume[2][1]) >= _v.u_Consume[1][2] then
							return true
						end
					end
				end
			end
			if not ispos and _v.Amount == 0 then
				if #_v.u_Consume[1] > 0 and ItemCache.getItemCount(_v.u_Consume[1][1]) >= _v.u_Consume[1][2]  and  ItemCache.getItemCount(_v.u_Consume[2][1]) >= _v.u_Consume[1][2] then
					return true
				end
			end
		end
	end
end

function HeartenCache.reddotHeartenEquip()
	
	for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
		local ispos = false
		for i,v in ipairs(HeartenCache.HeartenEquip) do
			if _v.Position == v.pos then
				ispos = true
				if _v.Amount == v.star then
					if #_v.u_Consume[1] > 0 and ItemCache.getItemCount(_v.u_Consume[1][1]) >= _v.u_Consume[1][2]  and  ItemCache.getItemCount(_v.u_Consume[2][1]) >= _v.u_Consume[1][2] then
						return true
					end
				end
			end
		end
		if not ispos and _v.Amount == 0 then
			if #_v.u_Consume[1] > 0 and ItemCache.getItemCount(_v.u_Consume[1][1]) >= _v.u_Consume[1][2]  and  ItemCache.getItemCount(_v.u_Consume[2][1]) >= _v.u_Consume[1][2] then
				return true
			end
		end
	end
	if HeartenCache.reddotdayBox() then
		return true
	end
end

-- 应援导入
function HeartenCache.redddotGoFavor()
	if g_player.lv < g_tab("TAB_GlobleValue", 10307, 'Value') then
		return
	end
	if HeartenCache.active > 0 then
		return true
	end
	if HeartenCache.reddotSupImportActivate() then
		return true
	end
	if HeartenCache.reddotHeartenOpen() then
		return true
	end
end

-- 进入剧情
function HeartenCache.reddotHeartenOpen()
	if g_player.lv < g_tab("TAB_GlobleValue", 10307, 'Value') then
		return
	end
	for i,v in ipairs(g_tabSrc('TAB_HeartenOpen')) do
		if HeartenCache.redddotSupImportOpra(1, i) then
			return true
		end 
	end
end

--应援激活
function HeartenCache.reddotSupImportActivate()
	if not HeartenCache.operaProgress then
		return
	end
	local heartennum = 0
	for i,v in ipairs(HeartenCache.operaProgress) do
		if v > 0 then
			heartennum = heartennum + 1
		end
	end
	local tab_open = g_tabSrc('TAB_HeartenOpen')
	return (heartennum == #g_tabSrc('TAB_HeartenOpen')) and HeartenCache.favor >= tab_open[#tab_open].Favor
end

-- 剧情
function HeartenCache.redddotSupImportOpra(pushtype, group)
	if HeartenCache.redddotSupImportOpraLevel(pushtype, group) then
		return true
	end
	if HeartenCache.redddotSupImportOpraReward(pushtype, group) then
		return true
	end
end

-- 等级剧情
function HeartenCache.redddotSupImportOpraLevel(pushtype, group)
	local localKey = GameUserDefault.getString('redddot_hearten_level_'..g_tab('TAB_HeartenOpen', group, 'Favor')..'_'..g_player.id)
	if HeartenCache.rewarded[group] ~= 0 and localKey ~= 'true' then
		GameUserDefault.setString('redddot_hearten_level_'..g_tab('TAB_HeartenOpen', group, 'Favor')..'_'..g_player.id,"true")
		return false
	end	
	return HeartenCache.favor >= g_tab('TAB_HeartenOpen', group, 'Favor') and localKey ~= 'true'
end

-- 等级领奖
function HeartenCache.redddotSupImportOpraReward(pushtype, group)
	if not HeartenCache.operaProgress then
		return
	end
	local Progress = HeartenCache.operaProgress[group]
	local Rewarded = HeartenCache.rewarded[group]
	if Rewarded and Rewarded >= 1 then
		return 
	end
	return Progress and Progress == 1
end

function HeartenCache.reddotSupportMain()
	if HeartenCache.heartennum == 0 then
		return
	end
	-- print('HeartenCache.reddotSupportMain --enter')
	if HeartenCache.reddotSupportFree() then
		return true
	end
	for k,v in pairs(HeartenCache.hearten) do
		if HeartenCache.reddotHeartenEach(1, v.configid) then
			return true
		end
	end
	-- print('HeartenCache.reddotSupportMain --exit')
end

function HeartenCache.reddotSupportFree()
	for k,hearten in pairs(HeartenCache.hearten) do
		for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
			if level.HeartenID == hearten.configid and hearten.lv < level.Lv then
				return HeartenCache.free_count == g_getVipCount(200001) 
			end
		end
	end
end

function HeartenCache.reddotDailyReward()
	return HeartenCache.heartennum == 0 and HeartenCache.daily_awarded == 0
end

function HeartenCache.reddotdayBox()
	if HeartenCache.heartennum == 0 then
		return
	end
	local curStar = 0
	local maxStar = 0
	local isShow = false
	for i=1,4 do
		if HeartenCache.HeartenEquip then
			for _i,_v in ipairs(HeartenCache.HeartenEquip) do
				if i == _v.pos then
					curStar = _v.star
				end
			end
		end
		for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
			if _v.Position == i then
				maxStar = _v.Amount
			end
		end
		if curStar < maxStar and not isShow then
			isShow = true
		end
	end
	return HeartenCache.is_rewards and HeartenCache.is_rewards == 0 and isShow
end

-- 
function HeartenCache.reddotHeartenEach(pushtype, configid)
	if HeartenCache.reddotHeartenDate(1, configid) then
		return true
	end
	if HeartenCache.reddotHeartenGift(1, configid) then
		return true
	end
	if HeartenCache.reddotHeartenSkill(1, configid) then
		return true
	end
	if HeartenCache.reddotHeartenGood(1, configid) then
		return true
	end
 end

--约会
function HeartenCache.reddotHeartenDate(pushtype, configid)
	for k,hearten in pairs(HeartenCache.hearten) do
		if hearten.configid == configid then
			for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
				if level.HeartenID == hearten.configid and level.Lv == hearten.lv then
					if #level.u_Material > 0 then
						return ItemCache.getItemCount(level.u_Material[1]) >= level.u_Material[2] and ItemCache.getItemCount(level.u_Consume[1][1]) >= level.u_Consume[1][2]
					end
				end
			end
		end
	end
end

--礼物
function HeartenCache.reddotHeartenGift(pushtype, configid)
	for k,hearten in pairs(HeartenCache.hearten) do
		if hearten.configid == configid then
			for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
				if level.HeartenID == hearten.configid and level.Lv == hearten.lv and hearten.sealcount < level.MaxSealNumber then
					return math.min(level.MaxSealNumber - hearten.sealcount, ItemCache.getItemCount(g_tab("TAB_Hearten", hearten.configid, 'HolySeal'))) > 0
				end
			end
		end
	end
end

--技能
function HeartenCache.reddotHeartenSkill(pushtype, configid)
	local Level = nil
	local Hearten = nil
	for k,hearten in pairs(HeartenCache.hearten) do
		if hearten.configid == configid then
			Hearten = hearten
			for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
				if level.HeartenID == hearten.configid and level.Lv == hearten.lv then
					Level = level
					break
				end
			end
			break
		end
	end
	local Skill = nil
	if Level then
		for i,v in ipairs(g_tabSrc('TAB_HeartenSkill')) do
			if v.GroupID == g_tab('TAB_Hearten', Hearten.configid, 'Skill') and v.Level == Hearten.skilllv then
				Skill = v
				break
			end
		end
	end
	if Skill and Hearten.skilllv < Level.MaxSkillLv then
		return ItemCache.getItemCount(Skill.u_Material[1]) >= Skill.u_Material[2] and ItemCache.getItemCount(Skill.u_Consume[1][1]) >= Skill.u_Consume[1][2]
	end
end

--出游
function HeartenCache.reddotHeartenGood(pushtype, configid)
	local Level = nil
	local Hearten = nil
	for k,hearten in pairs(HeartenCache.hearten) do
		if hearten.configid == configid then
			Hearten = hearten
			for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
				if level.HeartenID == hearten.configid and level.Lv == hearten.lv then
					Level = level
					break
				end
			end
			break
		end
	end
	local Refine = nil
	for i,v in ipairs(g_tabSrc('TAB_HeartenRefine')) do
		if v.HeartenID == Hearten.configid and v.Lv == Hearten.refinelv then
			Refine = v
			break
		end
	end
	if Refine and Hearten.refinelv < Level.MaxRefineLv then
		return ItemCache.getItemCount(Refine.u_Material[1]) >= Refine.u_Material[2] and ItemCache.getItemCount(Refine.u_Consume[1][1]) >= Refine.u_Consume[1][2]
	end
end

return HeartenCache
