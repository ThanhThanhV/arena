local UIGuildGameReward = class("UIGuildGameReward",UIBase)

function UIGuildGameReward:onInit()
	self.csbPath = "res/ccs/UIGuildGameReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_apply_title")
	g_seekWidgetByName(self._root,"Text_reward1")
	g_seekWidgetByName(self._root,"Text_reward2")
	g_seekWidgetByName(self._root,"Text_close")

	self.Panel_reward_item = g_seekWidgetByName(self._root,"Panel_reward_item")
	self.Panel_goods_item = g_seekWidgetByName(self._root,"Panel_goods_item")
	self.ListView_all_reward = g_seekWidgetByName(self._root,"ListView_all_reward")
	local datas = table.clone(g_tabSrc("TAB_GuildPikaReward"))
	table.sort(datas,function (a,b)
		return a.id>b.id
	end)
	for i,v in ipairs(datas) do
		local dropId = v.Reward
		local rewardData = g_getRewardByDropId(dropId)

		local Panel_reward_item = self.Panel_reward_item:clone()
		local ListView_reward = g_seekWidgetByName(Panel_reward_item,"ListView_reward")
		local Text_cengshu = g_seekWidgetByName(Panel_reward_item,"Text_cengshu")
		Text_cengshu:setString("x"..(6-i+1))
		-- dump(rewardData)
		for k,goodInfo in ipairs(rewardData) do
			local Panel_goods_item = self.Panel_goods_item:clone()
			g_creatItem(nil,Panel_goods_item,goodInfo.itemId)
			local Text_num = g_seekWidgetByName(Panel_goods_item,"Text_num")
			Text_num:setString(goodInfo.itemNum)
			ListView_reward:addChild(Panel_goods_item)
		end
		self.ListView_all_reward:addChild(Panel_reward_item)
	end
end

return UIGuildGameReward
