local SkinCache 		= {}
SkinCache.skinList 		= {}

function SkinCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_SKIN_LIST_RESP and reader.returncode == 0 then
		print('皮肤列表', '#reader.skin = ',  #reader.skin)
		SkinCache.skinList 		= {}
		for i,v in ipairs(reader.skin) do
			local skin = {}
			skin.configid 	= v.configid
			skin.start_time = v.start_time
			skin.exist_time = v.exist_time
			table.insert(SkinCache.skinList, skin)
		end

	elseif msgid == msg_pb.MSGID_SKIN_UPDATE_RESP and reader.returncode == 0 then
		print('更新皮肤', 'reader.skin.configid = ', reader.skin.configid)
		local skin = {}
		skin.configid 	= reader.skin.configid
		skin.start_time = reader.skin.start_time
		skin.exist_time = reader.skin.exist_time
		table.insert(SkinCache.skinList, skin)

	elseif msgid == msg_pb.MSGID_SKIN_DELETE_RESP and reader.returncode == 0 then
		print('删除皮肤', 'reader.configid = ', reader.configid)
		for i,v in ipairs(SkinCache.skinList) do
			if v.configid == reader.configid then
				table.remove(SkinCache.skinList, i)
				break
			end
		end

	elseif msgid == msg_pb.MSGID_SKIN_CHANG_RESP and reader.returncode == 0 then
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_SKIN_UPLV_RESP and reader.returncode == 0 then
		print('升级皮肤', 'reader.configid = ', reader.configid)
		for i,v in ipairs(SkinCache.skinList) do
			if v.configid == reader.configid then
				table.remove(SkinCache.skinList, i)
				break
			end
		end
		print('更新 #reader.hero = ', #reader.hero)
		printLog(reader.hero)
		HeroCache.updateInfos(reader.hero)

	elseif msgid == msg_pb.MSGID_SKIN_RESOLVE_RESP and reader.returncode == 0 then
		print('分解皮肤', '#reader.hero:', #reader.hero)
		HeroCache.updateInfos(reader.hero)
	end
end

function SkinCache.getSkinByConfigid(configid)
	for i,v in ipairs(SkinCache.skinList) do
		if v.configid == configid then
			return v
		end
	end
end

function SkinCache.getSkinsByHeroid(heroid, skintype)
	local skinlv = nil
	for i,v in ipairs(SkinCache.skinList) do
		local Skin = g_tab('TAB_Skin', v.configid)
		if Skin.HeroId == heroid and Skin.SkinType == skintype then
			if not skinlv then
				skinlv = v
			elseif skinlv.configid > v.configid then
				skinlv = v
			end
		end
	end
	return skinlv
end

function SkinCache.reddotSkinMain()
	if not g_player.lineups then
		return false
	end
	if g_player.lv < g_tab('TAB_Source', 83, 'NeedPlayerLv') then
		return
	end
	if not SkinCache.hero_u_Skin then
		SkinCache.hero_u_Skin = {}
		for i,v in ipairs(g_tabSrc('TAB_Skin')) do
			if not table.indexOf(SkinCache.hero_u_Skin, v.HeroId) then
				table.insert(SkinCache.hero_u_Skin, v.HeroId)
			end
		end
	end
	for i,v in ipairs(HeroCache.heroInfo) do
		if table.indexOf(SkinCache.hero_u_Skin, v.configid) then
			if SkinCache.reddotSkinEach(1, v) then
				return true
			end
		end
	end
end

function SkinCache.reddotSkinEach(pushtype, hero)
	if g_player.lv < g_tab('TAB_Source', 83, 'NeedPlayerLv') then
		return
	end
	if SkinCache.reddotSkinStateByid(1, hero) then
		return true
	end
	for i,v in ipairs(g_player.lineups[1][1].heroid) do
		if v == hero.id then
			if SkinCache.reddotSkinLineupCanup(1, hero) then
				return true
			end
			break
		end
	end
end

-- 未上阵皮肤入口
function SkinCache.reddotSkinEachNotline(pushtype, hero)
	if g_player.lv < g_tab('TAB_Source', 83, 'NeedPlayerLv') then
		return
	end
	if SkinCache.reddotSkinStateByid(1, hero) then
		return true
	end
	if SkinCache.reddotSkinLineupCanup(1, hero) then
		return true
	end
end

-- 有皮肤可升级时
-- 若该英雄在主线阵容上，英雄icon，英雄页签，英雄头像，皮肤功能入口上添加红点
-- 该红点每次上线后显示一次，点进皮肤界面后消除
-- 英雄未穿戴该皮肤也按如下规则显示

-- 若该英雄不在主线阵容上，则仅在皮肤功能入口上添加红点，不层级穿透
function SkinCache.reddotSkinLineupCanup(pushtype, hero)
	local reddotalive =  GameUserDefault.getString('UIMyHero'..'_'..'Button_skin_btn'..''..'_'..g_player.id)  -- 每次上线，在勇者圣殿功能入口增加红点，点进界面一次后消失
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
	if not enters then
		return
	end
	local heroinfo = hero
	local skinup_appoint = GameUserDefault.getString('skinup_appoint_'..g_player.id)
	local skinid = heroinfo.skinid
	if skinid > 0 then
		local skin = g_tab("TAB_Skin", skinid)
		local maxskin = nil
		for j,k in ipairs(g_tabSrc('TAB_Skin')) do
			if not maxskin then
				maxskin = k
			elseif k.Level > maxskin.Level then
				maxskin = k
			end
		end
		if skin.Level < maxskin.Level then
			if #skin.u_Cost[1] > 0 then
				if skinup_appoint == 'true' then
					return ItemCache.getItemCount(skin.u_Cost[2][1]) >= skin.u_Cost[2][2]
				else
					return ItemCache.getItemCount(skin.u_Cost[1][1]) >= skin.u_Cost[1][2]
				end
			end
		end
	else
		for i,v in ipairs(ItemCache.itemInfo) do
			local u_SkinID = v.u_SkinID
			if u_SkinID and #u_SkinID > 0 and g_tab("TAB_Skin", u_SkinID[1], 'HeroId') == heroinfo.configid then
				local skin = g_tab("TAB_Skin", u_SkinID[1], 'HeroId')
				if #skin.u_Cost[1] > 0 then
					if skinup_appoint == 'true' then
						return ItemCache.getItemCount(skin.u_Cost[2][1]) >= skin.u_Cost[2][2]
					else
						return ItemCache.getItemCount(skin.u_Cost[1][1]) >= skin.u_Cost[1][2]
					end
				end
			end
		end
	end
end

-- 有皮肤道具且对应皮肤未激活时（无论该英雄是否在主线阵容上）
-- 英雄icon，英雄页签，英雄头像，皮肤功能入口上添加红点
function SkinCache.reddotSkinStateByid(pushtype, hero)
	-- dump(id)
	if g_player.lv < g_tab('TAB_Source', 83, 'NeedPlayerLv') then
		return
	end
	
	if not hero then
		return
	end
	if hero.skinid > 0 then
		return
	end
	if not SkinCache.item_u_Skin then
		SkinCache.item_u_Skin = {}
		for i,v in ipairs(g_tabSrc("TAB_Item")) do
			if v.u_SkinID and #v.u_SkinID > 0 and not table.indexOf(SkinCache.item_u_Skin, v.id) then
				table.insert(SkinCache.item_u_Skin, v.id)
			end
		end
	end
	for i,v in ipairs(ItemCache.itemInfo) do
		if table.indexOf(SkinCache.item_u_Skin, v.configid) then
			local u_SkinID = g_tab("TAB_Item", v.configid, 'u_SkinID')
			if u_SkinID and #u_SkinID > 0 and g_tab("TAB_Skin", u_SkinID[1], 'HeroId') == hero.configid then
				return true
			end
		end
	end
end

return SkinCache