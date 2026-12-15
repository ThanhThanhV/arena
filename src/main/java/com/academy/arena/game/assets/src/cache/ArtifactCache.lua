local ArtifactCache = {}
ArtifactCache.artifact = {}
ArtifactCache.callyData = {}
ArtifactCache.firstinit = false
ArtifactCache.bless_lv = 0
ArtifactCache.reopen_lv = 0
ArtifactCache.create_time = 0

function ArtifactCache.initTable()
	ArtifactCache.reopen = g_tabSrc("TAB_ArtifactReopen")
	ArtifactCache.blessing = g_tabSrc("TAB_ArtifactBlessing")
end

function ArtifactCache.initData(reader)
	local artifact = {}

	for i,v in ipairs(reader.artifact) do
		local data = {}
	    data.configid  = v.configid --配置id
	    data.exp       = v.exp      --经验
	    data.lv        = v.lv 		--等级
	    data.skilllv   = v.skilllv 	--技能等级
	    data.refinelv  = v.refinelv --静炼等级
		data.sealcount = v.sealcount --封印数量
		data.skinid    = v.skinid   --幻化id

		data.attribute = {} --升级增加属性
		for k,m in ipairs(v.att) do
			local tempData = {}
			tempData.id    = m.id
			tempData.value = m.value
			table.insert(data.attribute,tempData)
		end

	    table.insert(artifact, data)
		
	end
	if ArtifactCache.firstinit and #ArtifactCache.artifact ~= #artifact then
		ArtifactCache.unlockNewEquip = true
	end
	ArtifactCache.firstinit = true
	ArtifactCache.artifact = artifact
	table.sort( ArtifactCache.artifact, function (a,b )
		if a.lv ~= b.lv then
			return a.lv > b.lv
		end
		if a.configid ~= b.configid then
			return a.configid > b.configid
		end
	end )
end

function ArtifactCache.updateArtifact( reader ,isShow, magicData)
	-- dump(magicData)
	if magicData then
		for i,v in ipairs(reader.artifact) do
			print('v.configid', v.configid, 'v.lv', v.lv)
			if v.configid == magicData.configid then
				if v.lv > magicData.lv then
					g_openDlgWithName("UIMagicLevelUp",nil,{magicData, v})
				end

			end
		end
	end
	-- 		v.configid  = reader.configid --配置id
	-- 	    v.exp       = reader.exp      --经验
	-- 	    v.lv        = reader.lv 		--等级
	-- 	    v.skilllv   = reader.skilllv 	--技能等级
	-- 	    v.refinelv  = reader.refinelv --静炼等级
	-- 		v.sealcount = reader.sealcount --封印数量

	-- 		v.attribute = {} --升级增加属性
	-- 		for k,m in ipairs(reader.att) do
	-- 			local tempData = {}
	-- 			tempData.id    = m.id
	-- 			tempData.value = m.value
	-- 			table.insert(v.attribute,tempData)
	-- 		end
	-- 		break
	-- 	end
	-- end
	-- table.sort( ArtifactCache.artifact, function (a,b )
	-- 	if a.lv ~= b.lv then
	-- 		return a.lv > b.lv
	-- 	end
	-- 	if a.configid ~= b.configid then
	-- 		return a.configid > b.configid
	-- 	end
	-- end )
	ArtifactCache.initData(reader)
	return ArtifactCache.artifact
end

function ArtifactCache.getArtifact()
	return ArtifactCache.artifact
end

function ArtifactCache.initCallyData(reader)
	ArtifactCache.callyData = {}
	for i,v in ipairs(reader.skin) do
		local data = {}
		data.configid	= v.configid   --配置id
		data.start_time	= v.start_time --开始时间
		data.exist_time	= v.exist_time --持续时间
		data.type       = v.type       --类型
		table.insert(ArtifactCache.callyData,data)
	end
end

function ArtifactCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ARTIFACT_LIST_RESP then
		if reader.returncode == 0 then
			ArtifactCache.initData(reader)
		end
	elseif msgId == msg_pb.MSGID_ARTIFACT_SKIN_LIST_RESP then
		if reader.returncode == 0 then
			ArtifactCache.initCallyData(reader)
		end
	elseif msgId == msg_pb.MSGID_ARTIFACT_SKIN_LV_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)
	elseif msgId == msg_pb.MSGID_ARTIFACT_SKIN_ACTIVATION_RESP then
		if reader.returncode == 0 then
			-- if reader.skin ~= 0 then
			-- 	ArtifactCache.initCallyData(reader)
			-- end
			-- if #reader.artifact ~= 0 then
			-- 	ArtifactCache.initData(reader)
			-- end
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_LIST_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
		end	
	elseif msgId == msg_pb.MSGID_ARTIFACT_SKIN_ACTIVATE_RESP then
		if reader.returncode == 0 then
			-- ArtifactCache.initData(reader)
		end		
	elseif msgId == msg_pb.MSGID_ARTIFACT_BLESSING_INFO_RESP then
		if reader.returncode == 0 then
			ArtifactCache.bless_lv = reader.info.bless_lv
			ArtifactCache.reopen_lv = reader.info.reopen_lv
			ArtifactCache.create_time = reader.info.create_time
		end	
	elseif msgId == msg_pb.MSGID_ARTIFACT_REOPEN_UP_RESP   then
		if reader.returncode == 0 then
			ArtifactCache.reopen_lv = reader.current_lv
		end		
	elseif msgId ==  msg_pb.MSGID_ARTIFACT_BLESSING_UP_RESP	then
		if reader.returncode == 0 then
			ArtifactCache.bless_lv = reader.current_lv
		end	
	end
end

--主线神器穿戴
function ArtifactCache.reddotArtifactLines(pushtype, line_type)
	if g_player.lineups then
		local lines = g_player.lineups[line_type]
		if ArtifactCache.unsaveLine then
			lines = ArtifactCache.unsaveLine
		end
		if lines[1].weaponid == 0 then
			return true
		end
	end
	if ArtifactCache.reddotGetNew() then
		return true
	end
end

function ArtifactCache.reddotArtifactEquip(pushtype, configid)
	if #ArtifactCache.artifact > 0 then
		return configid == ArtifactCache.artifact[1].configid --神器已实时排序
	end
end

function ArtifactCache.reddotArtMainhome()
	if ArtifactCache.reddotArtMainlineUp() then
		return true
	end
	if ArtifactCache.reddotArtSeal() then
		return true
	end
	if ArtifactCache.reddotArtTask() then
		return true
	end

	if ArtifactCache.reddotCally() then
		return true
	end
end

--神器解锁养成
function ArtifactCache.reddotArtMainlineUp()
	if #ArtifactCache.artifact == 5 then
		for i,v in ipairs(ArtifactCache.artifact) do
			if ArtifactCache.reddotArtUpper(v.configid) then
				return true
			end
			if ArtifactCache.reddotArtSkill(v.configid) then
				return true
			end
			if ArtifactCache.reddotArtRefine(v.configid) then
				return true
			end
		end
	end
	if ArtifactCache.artWishReddot() then
		return true
	end
end

--升级
function ArtifactCache.reddotArtUpper(configid)
	for m,art in ipairs(ArtifactCache.artifact) do
		if art.configid == configid then
			for i,data in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
				if data.Lv == art.lv then
					if data.u_Material and #data.u_Material > 0 then
						if ItemCache.getItemCount(data.u_Material[1]) >= data.u_Material[2] and ItemCache.getItemCount(data.u_Consume[1][1]) >= data.u_Consume[1][2] then
							return true
						end
					end
				end
			end
		end
	end
end

--技能
function ArtifactCache.reddotArtSkill(configid)
	for _type,magicData in ipairs(ArtifactCache.artifact) do
		if magicData.configid == configid then
			local skillAtt = {}
			for i,v in ipairs(g_tabSrc("TAB_ArtifactSkillUp")) do
				if v.GroupID == g_tab("TAB_Artifact",_type,"Skill") then
					table.insert( skillAtt,v )
				end
			end
			local magicSkillData = skillAtt[magicData.skilllv]
			local art = {}
			for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
				if v.Lv == magicData.lv then
					art = v
				end
			end
			if magicSkillData and art then
				if magicData.skilllv >= art.MaxSkillLv then
					return
				end
			end
			if magicSkillData then
				if #magicSkillData.u_Material > 0 then
					if ItemCache.getItemCount(magicSkillData.u_Material[1]) >= magicSkillData.u_Material[2]  and ItemCache.getItemCount(magicSkillData.u_Consume[1][1]) >= magicSkillData.u_Consume[1][2] then
						return true
					end
				end
			end
		end
	end
end

--精炼
function ArtifactCache.reddotArtRefine(configid)
	for _type,magicData in ipairs(ArtifactCache.artifact) do
		if magicData.configid == configid then
			local skillAtt = {}
			for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
				table.insert( skillAtt,v )
			end
			local data = {}
			for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
				if v.Lv == magicData.lv then
					data = v
				end
			end
			if magicData.refinelv >= data.MaxRefineLv then
				return
			end
			local magicSkillData =  skillAtt[magicData.refinelv + 1]
			if magicSkillData then
				if #magicSkillData.u_Material > 0 then
					if ItemCache.getItemCount(magicSkillData.u_Material[1]) >= magicSkillData.u_Material[2]  and ItemCache.getItemCount(magicSkillData.u_Consume[1][1]) >= magicSkillData.u_Consume[1][2] then
						return true
					end
				end
			end
		end
	end
end

--圣印
function ArtifactCache.reddotArtSeal()
	for i,v in ipairs(ArtifactCache.artifact) do
		if v.configid == g_player.lineups[1][1].weaponid then
			local data = {}
			for i,n in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
				if n.Lv == ArtifactCache.artifact[1].lv then
					data = n
				end
			end
			if data.MaxSealNumber then
				local isRedNum = v.sealcount < data.MaxSealNumber;
				local isHaveNum = ItemCache.getItemCount(1024) > 0;
				return isRedNum and isHaveNum;
			end
		end
	end
end

--任务
function ArtifactCache.reddotArtTask()
	for i,v in ipairs(MissionCache.magic) do
		-- print("v.progress >= g_tab('TAB_ArtifactOpen', v.configid, 'Progress')", v.progress , g_tab('TAB_ArtifactOpen', v.configid, 'Progress'), v.status)
		local open = g_tab('TAB_ArtifactOpen', v.configid)
		if (#ArtifactCache.artifact == 0 and open.Groupid == 1) or (ArtifactCache.artifact[1] and ArtifactCache.artifact[1].configid + 1 == open.Groupid) then
			if v.progress >= open.Progress and v.status == 0 and open.Type ~= 13 and open.Type ~= 27 then
				return true
			end
			if  v.status == 0 and open.Type == 13 and g_player.lv >= open.u_Param[1] then
				return true
			end
			if v.status == 0 and open.Type == 27 and g_player.fightpower >= open.u_Param[1] then
				return true
			end
		end
	end
end

--幻化
function ArtifactCache.reddotCally()
	if #ArtifactCache.artifact < 5 then
		return
	end
	if g_player.lv < g_tab('TAB_Source', 84, 'NeedPlayerLv') then
		return
	end
	if ArtifactCache.reddotGettask() then
		return true
	end
	if ArtifactCache.reddotItemActive() then
		return true
	end
	if ArtifactCache.redotLevelup() then
		return true
	end
end

--当有任务激活的神器幻化，任务奖励可领取时
function ArtifactCache.reddotGettask(returnid)
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.EffTime == -1 and v.Level == 1 and v.GroupID > 0 and v.Ifhide == 1 then
			local isActivate = false
			for k,m in ipairs(ArtifactCache.callyData) do
				if v.TransType == g_tab('TAB_ArtifactTrans', m.configid, 'TransType') then
					isActivate = true
				end
			end
			if not isActivate then
				for k,m in ipairs(g_tabSrc("TAB_ArtifactTaskAct")) do
			        if m.GroupiD == v.id then
			            for a,b in ipairs(MissionCache.magicSkin) do
						    if b.progress >= m.Progress and b.status == 0 and b.configid == m.id and m.Type ~= 13 and m.Type ~= 27  then
					    		if returnid then
					    			return v.id
					    		end
					    		return true
							end
							if m.Type == 13 and  b.configid == m.id then
					            if  g_player.lv >= m.u_Param[1] and b.status == 0 then
					            	if returnid then
						    			return v.id
						    		end
					                return true
					            end
					        end
					        if  m.Type == 27 and  b.configid == m.id then
					            if  g_player.fightpower >= m.u_Param[1] and b.status == 0 then
					            	if returnid then
						    			return v.id
						    		end
					                return true
					            end
					        end
			            end
			        end
			    end
			end
		end
	end
end

--当有道具激活的神器幻化可以激活时
function ArtifactCache.reddotItemActive(returnid)
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.EffTime == -1 and v.Level == 1 and #v.u_ActCost > 0  then
			local isActivate = false
			for k,m in ipairs(ArtifactCache.callyData) do
				if v.TransType == g_tab('TAB_ArtifactTrans', m.configid, 'TransType') then
					isActivate = true
				end
			end
			if not isActivate then
				if ItemCache.getItemCount(v.u_ActCost[1]) >= v.u_ActCost[2] then
					dump('return true')
					if returnid then
						return v.id
					end
					return true
				end
			end
		end
	end
end

--当有神器幻化可以升级时
function ArtifactCache.redotLevelup()
	for k,m in ipairs(ArtifactCache.callyData) do
		for i,v in ipairs(g_tabSrc('TAB_ArtifactTrans')) do
			if m.exist_time == 0 and g_tab('TAB_ArtifactTrans', m.configid, 'TransType') == v.TransType and v.Level > g_tab('TAB_ArtifactTrans', m.configid, 'Level') then
				if #v.u_Cost > 0 then
					if ItemCache.getItemCount(v.u_Cost[2][1]) >= v.u_Cost[2][2] then
						dump('return true')
						return true
					end
				end
			end
		end
	end
end

function ArtifactCache.reddotGetNew()
	return ArtifactCache.unlockNewEquip
end

function ArtifactCache.artReponLv(id)
	if not ArtifactCache.reopen_lv or ArtifactCache.reopen_lv == 0 then
		return -1
	end
	local lv = math.floor(ArtifactCache.reopen[ArtifactCache.reopen_lv].Lv/5)
	local mof =  ArtifactCache.reopen[ArtifactCache.reopen_lv].Lv%5

	if mof >= id then
		lv = lv + 1
	end

	return lv
end

function ArtifactCache.artWishReddot()
	if not ArtifactCache.reopen_lv or ArtifactCache.reopen_lv == 0 then
		return false
	end
	if g_player.lv < g_tab("TAB_GlobleValue",10467,"Value") then
		return false
	end	
	if ArtifactCache.reopen[ArtifactCache.reopen_lv].NeedRoleLv > g_player.lv then
		return false
	end
	local reopenData = ArtifactCache.reopen[ArtifactCache.reopen_lv]
    local blessData = ArtifactCache.blessing[ArtifactCache.bless_lv]
    local currMaxBlessLv = reopenData.BlessingMax
    if  currMaxBlessLv == ArtifactCache.bless_lv then
		local data = reopenData.u_Consume[1]
		if not next(data) then
			return false
		end
		for i, v in ipairs(reopenData.u_Consume) do
			if ItemCache.getItemCount(v[1]) < v[2] then
				return false
			end
		end
		return true
	else
		if not blessData then
			return false
		end
		local cost = blessData.u_Consume
		if not cost[1][1] then
			return false
		end
		for i, v in ipairs(cost) do
			if ItemCache.getItemCount(v[1]) < v[2] then
				return false
			end
		end

		return true
	end		
end

function ArtifactCache.getSkillDes(id)
	local des = ""
	for i, v in ipairs(ArtifactCache.reopen) do
		if v.id <= ArtifactCache.reopen_lv and id == v.MagicId then
			des = v.s_Skill
		end
	end
	return des
end

return ArtifactCache