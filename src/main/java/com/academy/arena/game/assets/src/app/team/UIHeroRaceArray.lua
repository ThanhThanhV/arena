 local UIHeroRaceArray = class("UIHeroRaceArray",UIBase)

function UIHeroRaceArray:onInit()
	self.csbPath = "res/ccs/UIHeroRaceArray.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_118.png",self)
	self.Button_save = g_seekWidgetByName(self._root,"Button_save",handler(self,self.saveLine))
	self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.openMyLine))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Panel_no_team = g_seekWidgetByName(self._root,"Panel_no_team")
	self:drawLine()
end

function UIHeroRaceArray:openMyLine( ... )
	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 15,uifrom = 'UIHeroRaceMain'})
end

function UIHeroRaceArray:saveLine( ... )
	if TeamCache.myTeamInfo.signup == 0 then
		return g_showTipsById(2919)
	elseif TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end

	dump(self.playerIds)
	local reader = team_pb.MSG_TEAM_SAVE_LINE_REQ()
	for i,v in ipairs(self.playerIds) do
		reader.playerid:append(v)
	end
	reader.hidden = self.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_SAVE_LINE_REQ,reader)
	g_showTipsById(1028,g_getStrById(69))
end

function UIHeroRaceArray:hideTeam(sender)
	if TeamCache.myTeamInfo.signup == 0 then
		return g_showTipsById(2919)
	elseif TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end

	local reader = team_pb.MSG_TEAM_SAVE_LINE_REQ()
	dump(self.playerIds)
	for i,v in ipairs(self.playerIds) do
		reader.playerid:append(v)
	end
	reader.hidden = sender.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_SAVE_LINE_REQ,reader)
	self.playerid = sender.playerid
end

-- optional uint32		lineuptype	= 1; //是否是挑战方
-- 	optional uint32			index		= 2;
-- 	optional uint32			formationid	= 3;
-- 	optional uint32			weaponid	= 4; // 神器ID
-- 	optional uint32			heartenid	= 5; // 应援ID
-- 	repeated uint64 		heroid		= 6;
-- 	optional uint64			relieferid	= 7; // 援军英雄ID

function UIHeroRaceArray:onMessage(msgId,reader)
	-- if msgId == msg_pb.MSGID_TEAM_SAVE_LINE_RESP then
	-- 	print("------update MSGID_TEAM_SAVE_LINE_RESP")
	-- 	self:drawLine()
	-- elseif msgId == msg_pb.MSGID_LINEUP_SAVE_RESP then
	-- 	print("------update  MSGID_LINEUP_SAVE_RESP")
	-- 	self:drawLine()
	-- else
	if msgId == msg_pb.MSGID_TEAM_UPDATE_RESP then
		print("------update  MSGID_LINEUP_SAVE_RESP")
		self:drawLine()
	end
end

function UIHeroRaceArray:getHero(datas,id)
	for i,v in ipairs(datas) do
		if v.id == id then
			return v
		end
	end
end

function UIHeroRaceArray:changeLine(sender)
	if TeamCache.myTeamInfo.signup == 0 then
		return g_showTipsById(2919)
	elseif TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end
	
	if sender.index == 2 then
		local playerid = self.playerIds[2]
		self.playerIds[2] = self.playerIds[1]
		self.playerIds[1] = playerid
	elseif sender.index == 3 then
		local playerid = self.playerIds[3]
		self.playerIds[3] = self.playerIds[2]
		self.playerIds[2] = playerid
	end

	local reader = team_pb.MSG_TEAM_SAVE_LINE_REQ()
	for i,v in ipairs(self.playerIds) do
		reader.playerid:append(v)
	end
	reader.hidden = self.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_SAVE_LINE_REQ,reader)
end

function UIHeroRaceArray:getMember(id)
	for i,v in ipairs(TeamCache.myTeamInfo.member) do
		if v.actor.playerid == id then
			return v
		end
	end
end

function UIHeroRaceArray:drawLine( ... )
	self.playerid = 0
	self.playerIds = {}
	dump(TeamCache.myTeamInfo.line.playerid)
	for i=1,3 do
		local Panel_lineup = g_seekWidgetByName(self._root,"Panel_lineup_"..i)
		local Text_name = g_seekWidgetByName(Panel_lineup,"Text_name")
		local Text_fight = g_seekWidgetByName(Panel_lineup,"Text_fight")
		local Panel_check_box = g_seekWidgetByName(Panel_lineup,"Panel_check_box",handler(self,self.hideTeam))
		local CheckBox_hide = g_seekWidgetByName(Panel_lineup,"CheckBox_hide")
		local Button_replace = g_seekWidgetByName(Panel_lineup,"Button_replace_"..i,handler(self,self.changeLine))
		if Button_replace then
			Button_replace.index = i
		end
	-- 	data.line.hideid = v.line.hideid
	--  data.line.playerid = {}
		local playerid = TeamCache.myTeamInfo.line.playerid[i]
		local member = self:getMember(playerid)
		-- local member = TeamCache.myTeamInfo.member[i]
		table.insert(self.playerIds,playerid)
		-- table.insert(self.playerIds,TeamCache.myTeamInfo.member[i].actor.playerid)
		
		if member then
			self.Panel_no_team:hide()
			CheckBox_hide.playerid = member.actor.playerid
			Panel_check_box.playerid = member.actor.playerid
			Panel_lineup:show()
			Text_name:setString(member.actor.name)
			Text_fight:setString(member.actor.power)
			if TeamCache.myTeamInfo.line.hideid == member.actor.playerid and TeamCache.myTeamInfo.signup == 1 then
				CheckBox_hide:setSelected(true)
				self.playerid = member.actor.playerid
			else
				CheckBox_hide:setSelected(false)
			end

			for k,v in ipairs(member.lineup.heroid) do
				local Panel_hero_line = g_seekWidgetByName(Panel_lineup,"Panel_hero_line_"..k)
				local hero = self:getHero(member.hero,v)
				Panel_hero_line:removeAllChildren()
				if hero then
					local Panel_hero = self.Panel_hero:clone()
					Panel_hero:setPosition(cc.p(0,0))
					local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
				  	Panel_hero:addChild(nitem)
			        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
			            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = member.item,totem = member.totem})
			        end)
					Panel_hero_line:addChild(Panel_hero)					
				end
			end

			local Panel_hero_line_10 = g_seekWidgetByName(Panel_lineup,"Panel_hero_line_10")
			local Image_hero_line_10 = g_seekWidgetByName(Panel_lineup,"Image_hero_line_10")
			
			if member.lineup.relieferid == 0 then
				Panel_hero_line_10:hide()
				Image_hero_line_10:hide()
			else
				Panel_hero_line_10:show()
				Image_hero_line_10:show()
				local hero = member.reliefer
				if hero then
					local Panel_hero = self.Panel_hero:clone()
					Panel_hero:setPosition(cc.p(0,0))
					local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero, reliefer = true})
				  	Panel_hero:addChild(nitem)
			        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
			            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = member.item,totem = member.totem})
			        end)
					Panel_hero_line_10:addChild(Panel_hero)					
				end
			end
			-- print(member.lineup.weaponid,"member.lineup.weaponid")
			local Image_magic_icon = g_seekWidgetByName(Panel_lineup,"Image_magic_icon")
			local Image_magic_skill = g_seekWidgetByName(Panel_lineup,"Image_magic_skill")
			local Image_lock = g_seekWidgetByName(Image_magic_skill,"Image_lock")
			if member.lineup.weaponid ~= 0 then
				Image_magic_icon:show()
				-- Image_lock:hide()
				-- 绘制神器图片

				local Icon = g_tab('TAB_Artifact', member.lineup.weaponid, 'Icon')
				if member.artifact.configid == member.lineup.weaponid then
					if member.artifact.skinid > 0 then
						Icon = g_tab("TAB_ArtifactTrans",member.artifact.skinid,"Icon")
					end
				end

				g_loadTextureByCode(Image_magic_icon,"res/icon/Item/item_"..Icon..".png",self)
			else
				Image_magic_icon:hide()
				-- Image_lock:show()
			end

				
		else
			Panel_lineup:hide()
		end
	end
end

return UIHeroRaceArray