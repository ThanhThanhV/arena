local UIHeroRaceAdd = class("UIHeroRaceAdd",UIBase)

function UIHeroRaceAdd:onInit()
	self.csbPath = "res/ccs/UIHeroRaceAdd.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_125.png",self)
	self.ListView_apply = g_seekWidgetByName(self._root,"ListView_apply")
	self.Panel_player = g_seekWidgetByName(self._root,"Panel_player")
	self.Panel_invitation = g_seekWidgetByName(self._root,"Panel_invitation"):hide()
	self.Panel_apply = g_seekWidgetByName(self._root,"Panel_apply")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Button_apply = g_seekWidgetByName(self._root,"Button_apply",handler(self,self.changeToApply))
	self.Text_aliance = g_seekWidgetByName(self._root,"Text_aliance")
	self.Button_invitation = g_seekWidgetByName(self._root,"Button_invitation",handler(self,self.showInv))
	self.Text_invitation = g_seekWidgetByName(self._root,"Text_invitation")
	self.ListView_level_rank = g_seekWidgetByName(self._root,"ListView_level_rank")
	self.TextField_3 = g_seekWidgetByName(self._root,"TextField_3")
	self.TextteamName = g_replaceInputFiled(self.TextField_3, nil, self.TextField_3:getColor(), self.TextField_3:getFontSize(),nil,nil,nil,1,g_getStrById(298))
	self.Button_search = g_seekWidgetByName(self._root,"Button_search",handler(self,self.search))

	self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.reRefresh))

	local faction = GameUserDefault.getString("team_faction")
	local firend = GameUserDefault.getString("team_firend")
	self.faction = 0
	self.firend = 0
	if faction == "open" or faction == "" then
		self.faction = 1
		GameUserDefault.setString("team_faction","open")
	end

	if firend == "open" or firend == "" then
		self.firend = 1
		GameUserDefault.setString("team_firend","open")
	end	

	self.CheckBox_friend = g_seekWidgetByName(self._root,"CheckBox_friend")
	self.CheckBox_guild = g_seekWidgetByName(self._root,"CheckBox_guild")
	g_seekWidgetByName(self._root,"Panel_friend_box",handler(self,self.setFriend))
	g_seekWidgetByName(self._root,"Panel_guide_box",handler(self,self.getGuild))
	self.CheckBox_friend:setSelected(self.firend == 1 )
	self.CheckBox_guild:setSelected(self.faction == 1 )

	self.Image_no_list1 = g_seekWidgetByName(self.Panel_apply,"Image_no_list")
	self.Image_no_list2 = g_seekWidgetByName(self.Panel_invitation,"Image_no_list")

	local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
	reader.teamid = TeamCache.myTeamInfo.id
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

	local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
	reader.teamid = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

	self.Text_aliance:setColor(cc.c3b(113,49,11))
	self.Text_invitation:setColor(cc.c3b(242,226,176))
	self.Text_invitation:disableEffect()


	self.Button_apply:setBright(false)
	self.Button_invitation:setBright(true)

	self.Panel_invitation:hide()
	self.Panel_apply:show()
	

end

function UIHeroRaceAdd:reRefresh()
	local reader = team_pb.MSG_TEAM_RECOMMENDED_REQ()
	reader.faction = self.faction
	reader.firend = self.firend
	reader.refresh = 1
	reader.findstr = 0
	reader.name = ""
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_RECOMMENDED_REQ,reader)
end

function UIHeroRaceAdd:search()
	if self.TextteamName:getString() == "" then
		g_showTipsById(298)
		return
	end


	local reader = team_pb.MSG_TEAM_RECOMMENDED_REQ()
	reader.faction = self.faction
	reader.firend = self.firend
	reader.refresh = 0
	reader.findstr = 1
	reader.name = self.TextteamName:getString()
	self.isSeach = true
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_RECOMMENDED_REQ,reader)
end

function UIHeroRaceAdd:setFriend( ... )
	if self.firend == 1  then
		self.firend = 0
		GameUserDefault.setString("team_firend","close")
	else
		self.firend = 1
		GameUserDefault.setString("team_firend","open")
	end

	self.CheckBox_friend:setSelected(self.firend == 1 )
end

function UIHeroRaceAdd:getGuild( ... )
	if self.faction == 1  then
		self.faction = 0
		GameUserDefault.setString("team_faction","close")
	else
		self.faction = 1
		GameUserDefault.setString("team_faction","open")
	end

	self.CheckBox_guild:setSelected(self.faction == 1 )
end

function UIHeroRaceAdd:lookPlayer(sender)
	g_look_other_player({id = sender.playerid,linetype = 15})
end

function UIHeroRaceAdd:showInv( ... )
	self.Text_invitation:setColor(cc.c3b(113,49,11))

	self.Text_aliance:setColor(cc.c3b(242,226,176))
	self.Text_aliance:disableEffect()

	self.ListView_level_rank:removeAllChildren()
	self.Panel_invitation:show()
	self.Panel_apply:hide()

	self.Button_apply:setBright(true)
	self.Button_invitation:setBright(false)
	
	local reader = team_pb.MSG_TEAM_RECOMMENDED_REQ()
	reader.faction = self.faction
	reader.firend = self.firend
	reader.refresh = 0
	reader.findstr = 0
	reader.name = ""
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_RECOMMENDED_REQ,reader)
end

function UIHeroRaceAdd:drawFindList( ... )
	-- body
	printLog(self.member)
	table.sort( self.member, function (a,b)
		return a.ftype > b.ftype
	end )
	print("====",#self.member)
	if #self.member == 0 then
		self.Image_no_list2:show()
	else
		self.Image_no_list2:hide()
	end

	self.ListView_level_rank:removeAllChildren()
	for i,v in ipairs(self.member) do
		local Panel_player = self.Panel_player:clone()
		local Button_invi = g_seekWidgetByName(Panel_player,"Button_invi",handler(self,self.inviPlayer))
		local Image_mark = g_seekWidgetByName(Panel_player,"Image_mark")
		local Text_mark = g_seekWidgetByName(Panel_player,"Text_mark")
		Button_invi.Text_inv = g_seekWidgetByName(Panel_player,"Text_inv")
		local Button_agree = g_seekWidgetByName(Panel_player,"Button_agree",handler(self,self.agreePlayer)):hide()
		local Button_refuse = g_seekWidgetByName(Panel_player,"Button_refuse",handler(self,self.refusePlayer)):hide()
		local Text_name = g_seekWidgetByName(Panel_player,"Text_name")
		local Text_team_power = g_seekWidgetByName(Panel_player,"Text_team_power")
		local Image_head = g_seekWidgetByName(Panel_player,"Image_head",handler(self,self.lookPlayer))
		Image_head.playerid = v.actor.playerid
		local Text_level = g_seekWidgetByName(Panel_player,"Text_level")
		Button_invi.playerid = v.actor.playerid
		Button_agree.playerid = v.actor.playerid
		Button_agree.lv = v.actor.lv
		Button_agree.power = v.actor.power
		Button_refuse.playerid = v.actor.playerid
		Text_level:setString(v.actor.lv)
		Text_level:setLocalZOrder(2)
		Text_name:setString(v.actor.name)
		Text_team_power:setString(v.actor.power)

		g_setPlayerIcon(self,Image_head,v.actor.headid,v.actor.frameid)
		
		-- 1 好友  2 公会  3 组队
-- TAB_Describe[2422] = {'上轮队友'}
-- TAB_Describe[2423] = {'同公会'}
		Image_mark:show()
		g_loadTextureByCode(Image_mark,"res/icon/UIHeroRaceAdd/heroraceadd_mark_"..v.ftype..".png",self)
		if v.ftype == 1 then
			Text_mark:setString(g_getStrById(2424))
		elseif v.ftype == 2 then
			Text_mark:setString(g_getStrById(2423))
		elseif v.ftype == 3 then
			Text_mark:setString(g_getStrById(2422))
		else
			Image_mark:hide()
		end
		if v.status == 1 then
			Button_invi.Text_inv:setString(g_getStrById(2441))
			g_gray(Button_invi)
		else
			Button_invi.Text_inv:setString(g_getStrById(2276))
			g_disGray(Button_invi)
		end

		-- Button_invi.Text_inv:setString("已邀请")
		local ListView_hero = g_seekWidgetByName(Panel_player,"ListView_17")

		for k,m in ipairs(v.hero) do
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end
		if v.reliefer and v.reliefer.configid > 0 then
			local m = v.reliefer 
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m,reliefer = true})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end

		self.ListView_level_rank:pushBackCustomItem(Panel_player)
	end

end

function UIHeroRaceAdd:changeToApply( ... )
	self.Text_aliance:setColor(cc.c3b(113,49,11))
	self.Text_invitation:setColor(cc.c3b(242,226,176))
	self.Text_invitation:disableEffect()


	self.Button_apply:setBright(false)
	self.Button_invitation:setBright(true)

	self.Panel_invitation:hide()
	self.Panel_apply:show()
	self:showApply()
end

function UIHeroRaceAdd:showApply( ... )
	if #TeamCache.RequestList == 0 then
		self.Image_no_list1:show()
	else
		self.Image_no_list1:hide()
	end
	self.ListView_apply:removeAllChildren()
	for i,v in ipairs(TeamCache.RequestList) do
		local Panel_player = self.Panel_player:clone()
		local Button_invi = g_seekWidgetByName(Panel_player,"Button_invi",handler(self,self.inviPlayer)):hide()
		local Image_mark = g_seekWidgetByName(Panel_player,"Image_mark"):hide()
		local Button_agree = g_seekWidgetByName(Panel_player,"Button_agree",handler(self,self.agreePlayer))
		local Button_refuse = g_seekWidgetByName(Panel_player,"Button_refuse",handler(self,self.refusePlayer))
		local Text_name = g_seekWidgetByName(Panel_player,"Text_name")
		local Text_team_power = g_seekWidgetByName(Panel_player,"Text_team_power")
		local Image_head = g_seekWidgetByName(Panel_player,"Image_head",handler(self,self.lookPlayer))
		Image_head.playerid = v.actor.playerid
		local Text_level = g_seekWidgetByName(Panel_player,"Text_level")
		Button_invi.requestid = v.id
		Button_agree.requestid = v.id
		Button_refuse.requestid = v.id
		Button_agree.lv = v.actor.lv
		Button_agree.power = v.actor.power
		Text_level:setString(v.actor.lv)
		Text_level:setLocalZOrder(2)
		Text_name:setString(v.actor.name)
		Text_team_power:setString(v.actor.power)
		g_setPlayerIcon(self,Image_head,v.actor.headid,v.actor.frameid)
	
		local ListView_hero = g_seekWidgetByName(Panel_player,"ListView_17")

		for k,m in ipairs(v.hero) do
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end
		dump(v.reliefer)
		if v.reliefer and v.reliefer.configid > 0 then
			local m = v.reliefer
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m,reliefer = true})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end

		self.ListView_apply:pushBackCustomItem(Panel_player)
	end
end

function UIHeroRaceAdd:agreePlayer(sender)
	if #TeamCache.myTeamInfo.member >= 3 then
		-- g_openTips("队伍已满")
		g_showTipsById(2321)
		return
	end
	if TeamCache.myTeamInfo.needpower > sender.power and TeamCache.myTeamInfo.needlv > sender.lv then
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2338),g_getStrById(1296)..g_getStrById(1489)..g_getStrById(479)), function()
			local reader = team_pb.MSG_TEAM_DO_REQUEST_REQ()
			reader.requestid =  sender.requestid
			print("====2==",sender.requestid)
			reader.agree = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_REQUEST_REQ,reader)
		end)
		return
	end
	if TeamCache.myTeamInfo.needpower > sender.power then
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2338),g_getStrById(1296)), function()
			local reader = team_pb.MSG_TEAM_DO_REQUEST_REQ()
			reader.requestid =  sender.requestid
			print("====2==",sender.requestid)
			reader.agree = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_REQUEST_REQ,reader)
		end)
		return
	end

	if TeamCache.myTeamInfo.needlv > sender.lv then
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2338),g_getStrById(479)), function()
			local reader = team_pb.MSG_TEAM_DO_REQUEST_REQ()
			reader.requestid =  sender.requestid
			print("====2==",sender.requestid)
			reader.agree = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_REQUEST_REQ,reader)
		end)
		return
	end

	-- 2338
	-- g_openTips("已同意入队申请")
	g_showTipsById(2416)
	local reader = team_pb.MSG_TEAM_DO_REQUEST_REQ()
	reader.requestid =  sender.requestid
	print("====2==",sender.requestid)
	reader.agree = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_REQUEST_REQ,reader)
end

function UIHeroRaceAdd:inviPlayer(sender)
	local reader = team_pb.MSG_TEAM_INVITE_REQ()
	reader.playerid =  sender.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_INVITE_REQ,reader)

	sender.Text_inv:setString(g_getStrById(2441))
	g_gray(sender)
end

function UIHeroRaceAdd:refusePlayer(sender)
	-- g_openTips("已拒绝入队申请")
	g_showTipsById(2417)
	local reader = team_pb.MSG_TEAM_DO_REQUEST_REQ()
	reader.requestid =  sender.requestid
	print("====1==",sender.requestid)
	reader.agree = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_REQUEST_REQ,reader)
end

function UIHeroRaceAdd:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_REQUEST_LIST_RESP then
		if reader.teamid == 0 then
			self.myRequest = reader.request
			self:showApply()
		end
	elseif msgId == msg_pb.MSGID_TEAM_DO_REQUEST_RESP then
		local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
		reader.teamid = TeamCache.myTeamInfo.id
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

		local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
		reader.teamid = 0
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
	elseif msgId == msg_pb.MSGID_TEAM_RECOMMENDED_RESP then
		self.member = reader.member
		self:drawFindList()
		if self.isSeach then
			self.isSeach = false
			if #self.member > 0 then
				g_showTipsById(2428)
			else
				g_showTipsById(2426)
			end
		end
	end
end

return UIHeroRaceAdd