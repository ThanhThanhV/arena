local UIHeroRaceFightReward = class("UIHeroRaceFightReward",UIBase)

function UIHeroRaceFightReward:onInit()
	self.csbPath = "res/ccs/UIHeroRaceFightReward.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_122.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.ListView_rank_reward = g_seekWidgetByName(self._root,"ListView_rank_reward")
	self:updateDraw()
end

function UIHeroRaceFightReward:updateDraw( ... )
	local data = {}

	self.ListView_rank_reward:removeAllChildren()
	for i,v in ipairs(g_tabSrc("TAB_GroupReward")) do
		if v.Type == 1 then
			table.insert(data,v)
		end
	end
	
	for i,v in ipairs(data) do
		local Panel_get_item = self.Panel_get_item:clone()
		local Text_rank = g_seekWidgetByName(Panel_get_item,"Text_rank")
		local ListView_reward = g_seekWidgetByName(Panel_get_item,"ListView_reward")
		local Button_get = g_seekWidgetByName(Panel_get_item,"Button_get",handler(self,self.getReward))
		local Button_go = g_seekWidgetByName(Panel_get_item,"Button_go",handler(self,self.close))
		local Text_num = g_seekWidgetByName(Panel_get_item,"Text_num")
		local Text_get = g_seekWidgetByName(Panel_get_item,"Text_get")
		Button_get.index = i
		local count = TeamCache.myTeamInfo.ackcount
		Text_rank:setString(v.s_Name)
		Text_num:setString(TeamCache.myTeamInfo.ackcount.."/"..v.u_Param[1])
		if g_isFinishByIndex(TeamCache.rewardmark,i) then
			Button_get:show()
			Button_go:hide()
			Text_get:setString(g_getStrById(846))
			g_gray(Button_get)
		elseif count >= v.u_Param[1] then
			Button_go:hide()
			Button_get:show()
		else
			Button_go:show()
			Button_get:hide()
		end
		
		local rewards = g_getRewardByDropId(v.Dropid)
		dump(rewards)
		for k,m in ipairs(rewards) do
			local Panel_goods = self.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon(m))
			ListView_reward:pushBackCustomItem(Panel_goods)
			g_showItemTips(Panel_goods, m)
		end


		self.ListView_rank_reward:pushBackCustomItem(Panel_get_item)
	end

-- TAB_GroupReward[1] = {1, {5}, 101, 10000}
-- TAB_GroupReward[2] = {1, {10}, 102, 10000}
-- TAB_GroupReward[3] = {1, {15}, 103, 10000}
-- TAB_GroupReward[4] = {1, {20}, 104, 10000}
-- TAB_GroupReward[5] = {1, {25}, 105, 10000}
end

function UIHeroRaceFightReward:getReward(sender)
	local reader = team_pb.MSG_TEAM_GETREWARD_REQ()
	reader.pos = sender.index
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_GETREWARD_REQ,reader)
end

function UIHeroRaceFightReward:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_GETREWARD_RESP then
		g_award(reader)
		TeamCache.rewardmark = reader.rewardmark
		self:updateDraw()
	end
end

return UIHeroRaceFightReward