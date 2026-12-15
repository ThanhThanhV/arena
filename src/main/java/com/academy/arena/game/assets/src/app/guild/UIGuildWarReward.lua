--成就奖励
local UIGuildWarReward = class('UIGuildWarReward', UIBase)

function UIGuildWarReward:onInit()
	self.csbPath = 'res/ccs/UIGuildWarReward.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_67.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_personal, handler(self, self.uiTouchHandler), nil, 1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_guild, handler(self, self.uiTouchHandler), nil, 1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.uiTouchHandler))
	for i,v in ipairs(g_tabSrc("TAB_GuildWarAdv")) do
		self.localdata 							= self.localdata or {}
		self.localdata[v.Type] 					= self.localdata[v.Type] or {}
		self.localdata[v.Type][v.RewardIndex] 	= v
	end
	self.btns = {self.nodes.Button_personal, self.nodes.Button_guild}
	self:addReddot(self.__cname, self.nodes.Button_personal, -12, -10, GuildCache.reddotWarAchieveType, 1, 1)
	self:addReddot(self.__cname, self.nodes.Button_guild, -12, -10, GuildCache.reddotWarAchieveType, 1, 2)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_ACHIEVEMENT_REQ)
end

function UIGuildWarReward:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_ACHIEVEMENT_RESP and reader.returncode == 0 then
		self.wincount = reader.wincount
		self.factionwincount = reader.factionwincount
		self.readerlist = reader.achievelist
		self:uiTouchHandler(self.nodes.Button_personal)
		-- self:showReddot()
	elseif msgid == msg_pb.MSGID_FACTIONWAR_GETACHIEVEMENT_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.achievelist) do
			if v.RewardIndex == reader.rewardid and v.Type == reader.atype then
				table.remove(self.achievelist, i)
				break
			end
		end
		for i,v in ipairs(self.readerlist) do
			if v.rewardid == reader.rewardid and v.atype == reader.atype then
				table.remove(self.readerlist, i)
				break
			end
		end
		table.sort(self.achievelist, function(a, b)
			local dA = self.wincount >= a.Param
			if dA then
				dA = 1
			else
				dA = 0
			end
			local dB = self.wincount >= b.Param
			if dB then
				dB = 1
			else
				dB = 0
			end
			if dA ~= dB then
				return dA > dB
			end
			if a.status ~= b.status then
				return a.status < b.status
			end
			if a.Param ~= b.Param then
				return a.Param < b.Param
			end
		end)
		-- self:showReddot()
		if #self.achievelist > 0 then
			self.nodes.Image_no_list:hide()
		else
			self.nodes.Image_no_list:show()
		end
		self:stopAllActions()
		self.nodes.ListView_reward:removeAllChildren()
		g_createListViewItem(self, self.nodes.ListView_reward, 1, self.achievelist, self.nodes.Panel_rewardcontent, handler(self,self.drawItem), #self.achievelist)
		g_award(reader)
	end
end

function UIGuildWarReward:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIGuildWarReward:uiTouchHandler(sender)

	if sender == self.nodes.Button_details then
		g_openDlgWithName("UIRule",nil,{25})
	elseif self.readerlist then
		
		self:updatePageBtns(sender)
		self:stopAllActions()
		self.nodes.ListView_reward:removeAllChildren()
		self.achievelist = {}
		local Type = 1
		if sender == self.nodes.Button_guild then
			Type = 2
		end
		for i,v in ipairs(self.readerlist) do
			if v.atype == Type and v.status == 0 then
				local item = self.localdata[v.atype][v.rewardid]
				item.status = v.status
				table.insert(self.achievelist, item)
			end
		end
		if #self.achievelist > 0 then
			self.nodes.Image_no_list:hide()
		else
			self.nodes.Image_no_list:show()
		end
		table.sort(self.achievelist, function(a, b)
			local dA = self.wincount >= a.Param
			if dA then
				dA = 1
			else
				dA = 0
			end
			local dB = self.wincount >= b.Param
			if dB then
				dB = 1
			else
				dB = 0
			end
			if dA ~= dB then
				return dA > dB
			end
			if a.status ~= b.status then
				return a.status < b.status
			end
			if a.Param ~= b.Param then
				return a.Param < b.Param
			end
		end)
		g_createListViewItem(self, self.nodes.ListView_reward, 1, self.achievelist, self.nodes.Panel_rewardcontent, handler(self,self.drawItem), #self.achievelist)
	end
end

function UIGuildWarReward:getAchievement(sender)
	local reader = factionwar_pb.MSG_FACTIONWAR_GETACHIEVEMENT_REQ()
	reader.atype = sender.atype
	reader.rewardid = sender.rewardid
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_GETACHIEVEMENT_REQ, reader)
end

function UIGuildWarReward:drawItem(item)
	local Text_achievement_name = g_seekWidgetByName(item, 'Text_achievement_name')
	Text_achievement_name:setString(item.data.s_Description)
	local Text_frequency = g_seekWidgetByName(item, 'Text_frequency')
	local IsDone = false
	if self.wincount >= item.data.Param then
		IsDone = true
	end
	Text_frequency:setString(string.format(g_getStrById(1108), self.wincount, item.data.Param))
	if item.data.Type == 2 then
		IsDone = false
		if self.factionwincount >= item.data.Param then
			IsDone = true
		end
		Text_frequency:setString(string.format(g_getStrById(1108), self.factionwincount, item.data.Param))
	end
	local Text_receive = g_seekWidgetByName(item, 'Text_receive')
	local Button_receive = g_seekWidgetByName(item, 'Button_receive')
	if item.data.status == 1 then
		g_gray(Button_receive)
		Text_receive:setString(g_getStrById(846))
	else
		if IsDone then
			Text_receive:setString(g_getStrById(138))
			Button_receive.atype = item.data.Type
			Button_receive.rewardid = item.data.RewardIndex
			self:addTouchEventListenerWithType(Button_receive, handler(self, self.getAchievement))
			g_disGray(Button_receive)
		else
			Text_receive:setString(g_getStrById(691))
			g_gray(Button_receive)
		end
	end
	local ListView_content = g_seekWidgetByName(item, 'ListView_content')
	for i,v in ipairs(item.data.u_Reward) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = G_ItemAll:icon({configid = v[1], netData = {count = v[2]}})
		Panel_goods:addChild(Item)
		ListView_content:addChild(Panel_goods)
		g_showItemTips(Panel_goods, {configid = v[1], netData = {count = v[2]}})
	end
end

return UIGuildWarReward