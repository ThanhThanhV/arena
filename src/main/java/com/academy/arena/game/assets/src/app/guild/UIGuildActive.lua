local UIGuildActive = class("UIGuildActive",UIBase)

function UIGuildActive:onInit()
	self.csbPath = "res/ccs/UIGuildActive.csb"
	self:createNode()

	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_GETTASK_REQ)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_53.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_guild_tips_1")
	g_seekWidgetByName(self._root,"Text_acitve_show")
	g_seekWidgetByName(self._root,"Text_guild_now_active")
	g_seekWidgetByName(self._root,"Text_guild_tips_2")
	g_seekWidgetByName(self._root,"Text_active_lv")
	g_seekWidgetByName(self._root,"Text_att_add")
	g_seekWidgetByName(self._root,"Text_lv_reward")
	g_seekWidgetByName(self._root,"Text_46"):setString(g_getStrById(1140))

	self.Text_guild_now_num = g_seekWidgetByName(self._root,"Text_guild_now_num")
	self.Text_active_lv_num = g_seekWidgetByName(self._root,"Text_active_lv_num")
	self.ListView_magic_ob_att = g_seekWidgetByName(self._root,"ListView_magic_ob_att")
	self.ListView_magic_ob_att_0 = g_seekWidgetByName(self._root,"ListView_magic_ob_att_0")
	self.LoadingBar_active = g_seekWidgetByName(self._root,"LoadingBar_active")
	self.Text_active_add_num = g_seekWidgetByName(self._root,"Text_active_add_num")
	self.Text_reward_open = g_seekWidgetByName(self._root,"Text_reward_open")
	self:addTouchEventListenerWithType(self.Text_reward_open,handler(self,self.reward_open))
	self.ListView_item_reward = g_seekWidgetByName(self._root,"ListView_item_reward")
	self.Text_get_reward = g_seekWidgetByName(self._root,"Text_get_reward")
	self.Button_get_reward = g_seekWidgetByName(self._root,"Button_get_reward",handler(self,self.getReward))
	self.Text_days = g_seekWidgetByName(self._root,"Text_days")
	self.ListView_mission = g_seekWidgetByName(self._root,"ListView_mission")
	self.Panel_magic_ob_att = g_seekWidgetByName(self._root,"Panel_magic_ob_att")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Panel_mission_show = g_seekWidgetByName(self._root,"Panel_mission_show")
	self.Image_55 = g_seekWidgetByName(self._root,"Image_55")

	self:addReddot(self.__cname, self.nodes.Button_get_reward, -6, -5, GuildCache.reddotActive, 1)
	self:showReddot()
end

function UIGuildActive:updateUI( ... )
	-- for i,v in ipairs(self.memberLvData) do
	-- 	print("====",self.activeData.totalactive,v.LvActive)
	-- 	if self.activeData.totalactive >= v.LvActive then
	-- 		self.activeLv = i
	-- 	end
	-- end
	if self.activeData.activelv then
		self.activeLv = self.activeData.activelv
	end
	-- print("-=-==-=-=-=-self.activelv",self.activeLv,self.activeData.activelv)

	-- self.levelReward = {}
	-- for i,v in ipairs(g_tabSrc("TAB_StageClear")) do
	-- 	if v.Type == 8 then
	-- 		 if self.planlist.rewardindex >= v.RewardIndex then
	-- 		 else
	-- 			table.insert(self.levelReward,v)
	-- 		end
	-- 	end
	-- end

	self.Text_guild_now_num:setString(GuildCache.myGuildData.enliven)
	local str = string.format(g_getStrById(763),self.activeData.dayactive,self.activeData.weekactive)
	g_createRichLabelByCopy(self.Text_days, str,OUTLINE_FLAG)
	self.Text_active_lv_num:setString(self.activeLv)
	local lastActive = g_tab("TAB_GuildMembersLv",self.activeLv,"LvActive") or 0
	if self.activeLv + 1 <= #g_tabSrc("TAB_GuildMembersLv") then
		self.LoadingBar_active:setPercent((self.activeData.totalactive - lastActive)/(g_tab("TAB_GuildMembersLv",self.activeLv + 1,"LvActive")-lastActive)*100)
		self.Text_active_add_num:setString(string.format("%s/%s",self.activeData.totalactive - lastActive,g_tab("TAB_GuildMembersLv",self.activeLv + 1,"LvActive")-lastActive,"LvActive"))
	else
		self.Image_55:hide()
		self.LoadingBar_active:setPercent(100)
		self.Text_active_add_num:setString(string.format("(%s/%s)",self.activeData.totalactive - lastActive,g_tab("TAB_GuildMembersLv",#g_tabSrc("TAB_GuildMembersLv"),"LvActive") - lastActive))
	end

	self.ListView_magic_ob_att:removeAllItems()
	if self.activeLv <= 0 then
		for i,v in ipairs(g_tab("TAB_GuildMembersLv",1 ,"u_AddAttribute")) do
			local item = self.Panel_magic_ob_att:clone()
			local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
			local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
			g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
			Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),0))
			self.ListView_magic_ob_att:pushBackCustomItem(item)
		end
	else
		for i,v in ipairs(g_tab("TAB_GuildMembersLv",self.activeLv ,"u_AddAttribute")) do
			local item = self.Panel_magic_ob_att:clone()
			local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
			local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
			g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
			Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),v[2]))
			self.ListView_magic_ob_att:pushBackCustomItem(item)
		end
	end

	self.ListView_magic_ob_att_0:removeAllItems()
	self.ListView_item_reward:removeAllItems()
	print("------",self.activeLv)
	for i,v in ipairs(g_tabSrc("TAB_GuildMembersLv")) do
		if i == self.activeLv + 1 then
			dump(v)
			for k,m in ipairs(v.u_AddAttribute) do
				local item = self.Panel_magic_ob_att:clone()
				local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
				local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
				g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",m[1],"Icon")..".png",self)
				Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",m[1],"s_Describe"),m[2]))
				self.ListView_magic_ob_att_0:pushBackCustomItem(item)
			end

			for k,m in ipairs(v.u_Reward) do
				local cell = self.Panel_item:clone()
				local itemData = {}
				itemData.count = m[2]
				-- itemData.star = g_tab("TAB_Item",v[1],"Star")
				local nitem = G_ItemAll:icon({configid = m[1],netData = itemData})
				cell:addChild(nitem)
				g_showItemTips(cell,{configid = m[1]})
				self.ListView_item_reward:pushBackCustomItem(cell)
			end
			if self.activeData.totalactive >= g_tab("TAB_GuildMembersLv",self.activeLv + 1,"LvActive") then
				self.Button_get_reward:show()
				self.Text_get_reward:hide()
			else
				self.Text_get_reward:show()
				self.Button_get_reward:hide()
				self.Text_get_reward:setString(string.format(g_getStrById(758),v.id))
			end
		elseif self.activeLv + 1 > #g_tabSrc("TAB_GuildMembersLv") then
			self.Button_get_reward:hide()
			self.Text_get_reward:hide()
		end
	end

	-- for i,v in ipairs(self.levelReward) do
	-- 	if i == 1 then
	-- 		for k,m in ipairs(v.u_Reward) do
	-- 			local cell = self.Panel_item:clone()
	-- 			local itemData = {}
	-- 			itemData.count = m[2]
	-- 			-- itemData.star = g_tab("TAB_Item",v[1],"Star")
	-- 			local nitem = G_ItemAll:icon({configid = m[1],netData = itemData})
	-- 			cell:addChild(nitem)
	-- 			self.ListView_item_reward:pushBackCustomItem(cell)
	-- 		end
	-- 		self.Button_get_reward.tid = v.Type
	-- 		self.Button_get_reward.rewardindex = v.RewardIndex
	-- 		print("=====",self.planlist.rewardindex,v.RewardIndex,self.planlist.val,v.Param)
	-- 		if self.planlist.rewardindex < v.RewardIndex  and self.planlist.val >= v.Param then  --可领取
	-- 			self.Button_get_reward:show()
	-- 			self.Text_get_reward:hide()
	-- 		else
	-- 			self.Button_get_reward:hide()
	-- 			self.Text_get_reward:setString(string.format(g_getStrById(758),v.RewardIndex))
	-- 			self.Text_get_reward:show()
	-- 		end
	-- 	end
	-- end
	self.ListView_mission:removeAllItems()
	g_createListViewItem(self,self.ListView_mission,1,self.activeData.tasklist,self.Panel_mission_show,handler(self,self.Mission))
end

function UIGuildActive:Mission( item )
	dump(item.data)
	local Text_mission_name = g_seekWidgetByName(item,"Text_mission_name")
	local Text_active_num = g_seekWidgetByName(item,"Text_active_num")
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.jump))
	local Image_over = g_seekWidgetByName(item,"Image_over")
	local Text_times = g_seekWidgetByName(item,"Text_times")
	local Image_mission = g_seekWidgetByName(item,"Image_mission")
	for i,v in ipairs(self.taskData) do
		if item.data.id == i then
			Text_mission_name:setString(v.s_Name)
			Text_active_num:setString(v.ActiveReward)
			Button_go.Sourceid = v.Sourceid

			if v.ResetType == 1 then -- 日
				Image_mission:loadTexture("common_"..213 ..".png",1)
			else
				Image_mission:loadTexture("common_"..212 ..".png",1)
			end

			local times
			if item.data.progress >= v.Time then
				times = v.Time
				Image_over:show()
				Button_go:hide()
			else
				times = item.data.progress
				Image_over:hide()
				Button_go:show()
			end
			Text_times:setString(string.format("(%s/%s)",times,v.Time))
		end
	end
end

function UIGuildActive:jump( sender )
	g_openUIBySouceType(sender.Sourceid)
	-- local source = sender.data

	-- if g_player.lv < source.NeedPlayerLv then
	-- 	return g_openTips(string.format(g_getStrById(7), source.NeedPlayerLv))
	-- end

	-- if g_checkCanJump(source) then
	-- 	g_openUIBySouceType(source)
	-- end
end

function UIGuildActive:reward_open( ... )
	g_openDlgWithName("UIGuildActiveReward")
end

function UIGuildActive:getReward( sender )
	-- local reader = player_pb.MSG_PLAYER_GETREWARD_REQ()
	-- print("*******",sender.tid,sender.rewardindex)
	-- reader.tid = sender.tid
	-- if sender.rewardindex == (self.planlist.rewardindex + 1) then
	-- 	reader.rewardindex = sender.rewardindex
	
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ,reader)
	-- else
	-- 	-- print("不准跳着领")
	-- 	g_openTips(g_getStrById(741))
	-- end
	if self.activeData and self.activeData.totalactive >= g_tab("TAB_GuildMembersLv",self.activeLv + 1,"LvActive") then
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_ACTIVEUP_REQ)
	else
		-- print("当前活跃值不足")
		g_openTips(g_getStrById(899))
	end
end

function UIGuildActive:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_GETTASK_RESP then
		if reader.returncode == 0 then
			GuildCache.activeData.totalactive = reader.totalactive  --个人活跃
			GuildCache.activeData.dayactive =   reader.dayactive 	--日活跃
			GuildCache.activeData.weekactive = reader.weekactive 	--周活跃
			GuildCache.activeData.tasklist = {} --任务

			for i,v in ipairs(reader.tasklist) do
				local data = {}
				data.id = v.id
				data.progress = v.progress
				table.insert(GuildCache.activeData.tasklist,data)
			end
			self.activeData = GuildCache.activeData
			self.memberLvData = g_tabSrc("TAB_GuildMembersLv")
			self.taskData = g_tabSrc("TAB_GuildActive")
			self.planlist = {}

			for i,v in ipairs(g_player.planlist) do
				if v.tid == 8 then
					self.planlist.tid = v.tid
					self.planlist.val = v.val
					self.planlist.rewardindex = v.rewardindex
				end
			end
			self.activeLv = 0
			dump(self.activeData)
			self:updateUI()
		end
	elseif msgId == msg_pb.MSGID_FACTION_ACTIVEUP_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_GETTASK_REQ)
			g_openDlgWithName("UIReward",DlgManager._border,reader.award)
			-- self:showReddot()
		end
	end
end

return UIGuildActive