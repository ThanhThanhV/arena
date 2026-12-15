--公会副本奖励
local UIGuildCopiesReward = class("UIGuildCopiesReward", UIBase)

function UIGuildCopiesReward:onInit()
	self.csbPath = 'res/ccs/UIGuildCopiesReward.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	self.levelid = self._args.levelid

	self:initUI()
	self:drawList()
end

function UIGuildCopiesReward:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))
	g_seekWidgetByName(self._root, 'Text_des_1')
	g_seekWidgetByName(self._root, 'Text_des_2')
	g_seekWidgetByName(self._root, 'Text_notice')

	self.Panel_get_item = g_seekWidgetByName(self._root, 'Panel_get_item')
	self.Panel_goods = g_seekWidgetByName(self._root, 'Panel_goods')
	self.ListView_chapter_reward = g_seekWidgetByName(self._root, 'ListView_chapter_reward')
end

function UIGuildCopiesReward:drawList()
	local datas = g_tab('TAB_GuildLevel', self.levelid, 'u_RewardDrop')
	g_createListViewItem(self,self.ListView_chapter_reward,1,datas,self.Panel_get_item,handler(self,self.updateItem),#datas,nil,nil,nil,nil)
end

function UIGuildCopiesReward:updateItem(item)
	local Image_rank = g_seekWidgetByName(item, 'Image_rank')
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	if item.data[1] == item.data[2] then
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.data[1]..'.png', 1)
		Text_rank:hide()
	else
		Image_rank:hide()
		Text_rank:show()
		Text_rank:setString(item.data[1]..'-'..item.data[2])
	end

	local reward = {}
	local dropgropid = tonumber(item.data[3])
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if dropgropid == v.DropID then
			table.insert(reward,v)
		end
	end
	for i,drop in ipairs(reward) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = G_ItemAll:icon({configid = drop.DropItemID, netData = {count = drop.MaxDropNum}})
		Panel_goods:addChild(Item)
		ListView_reward:pushBackCustomItem(Panel_goods)
		g_showItemTips(Panel_goods, {configid = drop.DropItemID, netData = {count = drop.MaxDropNum}})
	end
end

function UIGuildCopiesReward:closeUI()
	self:close()
	g_openDlgWithName('UIGuildCopies')
end

function UIGuildCopiesRank:itemTouch(sender)
end

return UIGuildCopiesReward