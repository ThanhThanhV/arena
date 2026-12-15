local UIActivityTitleGoldReward = class('UIActivityTitleGoldReward', UIBase)

function UIActivityTitleGoldReward:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleGoldReward.csb'
	self:createNode()
	self.nodes.Text_rank_all_my:setString(g_getStrById(660))
	self.nodes.Image_rank_all_my:hide()
	self.nodes.ListView_reward_my:removeAllChildren()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	-- printLog(self._args.reader)
	if self._args.reader then
		for i,v in ipairs(self._args.reader.ranker) do
			-- print(g_player.id, i, v)
			if v.id == g_player.id then
				self.rankindex = i
			end
		end
	end
	g_createListViewItem(self, self.nodes.ListView_rank_reward, 1, self._args.rank, self.nodes.Panel_get_item, handler(self, self.drawItem), #self._args.rank)
end

function UIActivityTitleGoldReward:drawItem(item)
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	local Image_rank = g_seekWidgetByName(item, 'Image_rank')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	--print('item.data.id == g_player.id', item.data.id == g_player.id, item.data.id , g_player.id)
	if self.rankindex and self.rankindex >= item.data.condition[1] and item.data.condition[2] >= self.rankindex then
		if item.data.index <= 3 then
			self.nodes.Text_rank_all_my:setString('')
			self.nodes.Image_rank_all_my:show()
			self.nodes.Image_rank_all_my:loadTexture('number_'..item.data.index..'.png', 1)
		else
			self.nodes.Text_rank_all_my:setString(self.rankindex)
			self.nodes.Image_rank_all_my:hide()
		end
		self.nodes.ListView_reward_my:removeAllChildren()
		for i,v in ipairs(item.data.award) do
			local Panel_goods = self.nodes.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
			g_showItemTips(Panel_goods, {configid = v.configid, netData = v})
			self.nodes.ListView_reward_my:addChild(Panel_goods)
		end
	end
	--for i,v in ipairs(item.data.condition) do
		--print(i,v)
	--end
	if item.data.index <= 3 then
		Text_rank:setString('')
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.data.index..'.png', 1)
	else
		Text_rank:setString(item.data.condition[1]..'-'..item.data.condition[2])
		Image_rank:hide()
	end
	ListView_reward:removeAllChildren()
	for i,v in ipairs(item.data.award) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		Panel_goods:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = v})
		ListView_reward:addChild(Panel_goods)
	end
end

return UIActivityTitleGoldReward