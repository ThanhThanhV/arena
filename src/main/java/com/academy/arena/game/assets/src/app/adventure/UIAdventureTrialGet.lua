local UIAdventureTrialGet = class('UIAdventureTrialGet', UIBase)

function UIAdventureTrialGet:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialGet.csb'
	self:createNode()

	self.tid = self._args.tid
	self.rewardindex = self._args.rewardindex

	self:initUI()
end

function UIAdventureTrialGet:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_51.png",self)
	self.Text_get_level = g_seekWidgetByName(self._root, 'Text_get_level')
	self.ListView_reward = g_seekWidgetByName(self._root, 'ListView_reward')
	 g_seekWidgetByName(self._root, 'Text_sure')
	self.Button_Sure = g_seekWidgetByName(self._root, 'Button_Sure', handler(self, self.getReward))
	self.ListView_reward = g_seekWidgetByName(self._root, 'ListView_reward')
	self.Panel_array = g_seekWidgetByName(self._root, 'Panel_array')

	local plan = g_player.planlist[self.tid]
	local v = LocalData.getStageClearData(self.tid, plan.rewardindex + 1)
	self.plan = plan
	if v and v.RewardIndex > plan.rewardindex then
		local rewardData = v.u_Reward
		local layout = ccui.Layout:create()
		layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_array:getContentSize().height)
		self.ListView_reward:removeAllChildren()
			self.ListView_reward:addChild(layout)
		local num = 5
		local boder = 0 
		local rewardDataNum = #rewardData
		local margin = self.ListView_reward:getItemsMargin()
		local allMargin = (rewardDataNum - 1)*margin
		boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_array:getContentSize().width*rewardDataNum)/2
		
		for i_,v_ in ipairs(v.u_Reward) do
			local rewardF0 = self.Panel_array:clone()
			local item0 = G_ItemAll:icon({configid = v_[1], netData = {count = v_[2]}})
			local Panel_root =  g_seekWidgetByName(item0,"Panel_root")
			local x = (i_-1)*(Panel_root:getContentSize().width + margin +20) + boder
  			rewardF0:setPosition(cc.p(x,0))
  			item0:addTo(rewardF0)
  			g_showItemTips(rewardF0, {configid = v_[1], netData = {count = v_[2]}})
			layout:addChild(rewardF0)
		end

		self.Text_get_level:setString(string.format(g_getStrById(603), v.Param))
	end
end

function UIAdventureTrialGet:getReward()
	local reader = player_pb.MSG_PLAYER_GETREWARD_REQ ()
	reader.tid = self.plan.tid
	reader.rewardindex = self.plan.rewardindex + 1
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ, reader)
end

function UIAdventureTrialGet:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_PLAYER_GETREWARD_RESP and reader.returncode == 0 then
		g_openDlgWithName("UIReward",nil,reader.award)
		self:close()
	end
end

return UIAdventureTrialGet