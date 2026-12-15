local UIReverseReward = class('UIReverseReward', UIBase)

function UIReverseReward:onInit()
	self.csbPath = 'res/ccs/UIReverseReward.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.rewardlist = {}
	self.Bosslevel = g_tab('TAB_BossLevel', self._args.bossindex)
	table.insert(self.rewardlist, {KoiRewardid = self.Bosslevel.KoiReward})
	for i,v in ipairs(self.Bosslevel.u_EndReward) do
		table.insert(self.rewardlist, v)
	end
	self.nodes.Image_rank_all_my:hide()
	self.nodes.Text_rank_all_my:setString(g_getStrById(624))
	self.nodes.ListView_reward_my:removeAllChildren()
	self.mathchme = false
	g_createListViewItem(self, self.nodes.ListView_rank_reward, 1, self.rewardlist, self.nodes.Panel_get_item, handler(self, self.drawItem), #self.rewardlist)
end

function UIReverseReward:drawItem(item)
	local Image_lucky = g_seekWidgetByName(item, 'Image_lucky')
	local Image_rank = g_seekWidgetByName(item, 'Image_rank')
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	if item.data.KoiRewardid ~= nil then
		Image_lucky:show()
		Image_rank:hide()
		Text_rank:setString('')
		for i,v in ipairs(g_getRewardByDropId(item.data.KoiRewardid)) do
			local Panel_goods = self.nodes.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon(v))
			g_showItemTips(Panel_goods, v)
			ListView_reward:addChild(Panel_goods)
		end
	else
		Image_lucky:hide()
		if item.data[1] == item.data[2] then
			Image_rank:show()
			Image_rank:loadTexture('number_'..(item.index - 1)..'.png', 1)
			Text_rank:setString('')
		else
			Image_rank:hide()
			Text_rank:setString(item.data[1]..'-'..item.data[2])
		end
		for i,v in ipairs(g_getRewardByDropId(item.data[3])) do
			local Panel_goods = self.nodes.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon(v))
			g_showItemTips(Panel_goods, v)
			ListView_reward:addChild(Panel_goods)
		end
		if not self.mathchme then
			if self._args.myrank and self._args.myrank <= item.data[2] then
				self.mathchme = true
				if item.data[1] == item.data[2] then
					self.nodes.Image_rank_all_my:show()
					self.nodes.Image_rank_all_my:loadTexture('number_'..(item.index - 1)..'.png', 1)
					self.nodes.Text_rank_all_my:setString('')
				else
					self.nodes.Image_rank_all_my:hide()
					self.nodes.Text_rank_all_my:setString(item.data[1]..'-'..item.data[2])
				end
				for i,v in ipairs(g_getRewardByDropId(item.data[3])) do
					local Panel_goods = self.nodes.Panel_goods:clone()
					Panel_goods:addChild(G_ItemAll:icon(v))
					g_showItemTips(Panel_goods, v)
					self.nodes.ListView_reward_my:addChild(Panel_goods)
				end
			end
		end
	end
end

return UIReverseReward