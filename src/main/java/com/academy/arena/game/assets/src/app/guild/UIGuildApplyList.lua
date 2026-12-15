local UIGuildApplyList = class("UIGuildApplyList",UIBase)

function UIGuildApplyList:onInit()
	self.csbPath = "res/ccs/UIGuildApplyList.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_30.png",self)
	self.Panel_hero_item = g_seekWidgetByName(self._root,"Panel_hero_item"):hide()

	self.ListView_all_hero = g_seekWidgetByName(self._root,"ListView_all_hero")
	g_seekWidgetByName(self._root,"Text_apply_title")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_apply_man")
	self.Text_apply_man_num = g_seekWidgetByName(self._root,"Text_apply_man_num")
	g_seekWidgetByName(self._root,"Text_apply_app")
	self.Text_apply_app_num = g_seekWidgetByName(self._root,"Text_apply_app_num")
	g_seekWidgetByName(self._root,"Text_apply_title")

	g_seekWidgetByName(self._root,"Button_all_refuse",handler(self,self.allDeAgree))
	g_seekWidgetByName(self._root,"Button_all_agree",handler(self,self.allAgree))
	g_seekWidgetByName(self._root,"Text_all_refuse")
	g_seekWidgetByName(self._root,"Text_all_agree")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
	
	self:drawListView()
end

function UIGuildApplyList:allAgree()
	if #self.ids == 0 then
		return
	end
	local reader = faction_pb.MSG_FACTION_DONE_REQ()
	reader.agree = 1
	for i,v in ipairs(self.ids) do
		reader.requestid:append(v)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DONE_REQ,reader)
end

function UIGuildApplyList:allDeAgree()
	if #self.ids == 0 then
		return
	end
	
	local reader = faction_pb.MSG_FACTION_DONE_REQ()
	reader.agree = 0
	for i,v in ipairs(self.ids) do
		reader.requestid:append(v)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DONE_REQ,reader)
end

function UIGuildApplyList:agree(sender)
	local reader = faction_pb.MSG_FACTION_DONE_REQ()
	reader.agree = 1
	reader.requestid:append(sender.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DONE_REQ,reader)
end

function UIGuildApplyList:deAgree(sender)
	local reader = faction_pb.MSG_FACTION_DONE_REQ()
	reader.agree = 0
	reader.requestid:append(sender.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DONE_REQ,reader)
end

function UIGuildApplyList:drawListView()
	if #GuildCache.myGuildData.request == 0 then
		self.Image_no_list:show()
	end
	self.ListView_all_hero:removeAllItems()	
	self.ids = {}
	-- self.Text_apply_app_num:setString(#GuildCache.myGuildData.request)
	-- self.Text_apply_man_num:setString(GuildCache.myGuildData.curr_member .. "/" .. GuildCache.myGuildData.max_member)
	for i,v in ipairs(GuildCache.myGuildData.request) do
		local Panel_hero_item = self.Panel_hero_item:clone():show()

		local Button_refuse = g_seekWidgetByName(Panel_hero_item,"Button_refuse",handler(self,self.deAgree))
		local Button_agree = g_seekWidgetByName(Panel_hero_item,"Button_agree",handler(self,self.agree))
		local Image_icon = g_seekWidgetByName(Panel_hero_item,"Image_icon",handler(self,self.openPlayerInfo))
		Image_icon.id = v.applyerid
		Button_refuse.id = v.id
		Button_agree.id = v.id
		g_seekWidgetByName(Panel_hero_item,"Text_refuse")
		g_seekWidgetByName(Panel_hero_item,"Text_agree")
		g_seekWidgetByName(Panel_hero_item,"Text_act")
		g_seekWidgetByName(Panel_hero_item,"Text_act_num"):setString(v.power)
		g_seekWidgetByName(Panel_hero_item,"Text_name"):setString(v.name)
		g_seekWidgetByName(Panel_hero_item,"Text_lev"):setString(v.lv):setLocalZOrder(10)
		g_setPlayerIcon(self,Image_icon,v.configid,v.headframe)
		self.ListView_all_hero:pushBackCustomItem(Panel_hero_item)
		UIBase:addTouchEventListenerWithType(Image_icon,function()
			-- dump(v)
			g_look_other_player({playerid = v.applyerid})
		end)
		table.insert(self.ids,v.id)
	end
end

function UIGuildApplyList:openPlayerInfo(sender)
	local reader = player_pb.MSG_PLAYER_LOOK_REQ()
	reader.playerid = sender.id
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
end

function UIGuildApplyList:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_DONE_RESP then
		if reader.returncode == 0 then
			self:drawListView()
		else
			-- g_openTips(g_tab("TAB_Error",reader.returncode,"s_ErrorInformation"))
		end
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_FACTION_DELETE_REQUEST_RESP then
		self:drawListView()
	end
end

return UIGuildApplyList