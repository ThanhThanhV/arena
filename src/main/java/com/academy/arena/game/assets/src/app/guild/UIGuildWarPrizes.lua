--战绩排行奖励
local UIGuildWarPrizes = class('UIGuildWarPrizes', UIBase)

function UIGuildWarPrizes:onInit()
	self.csbPath = 'res/ccs/UIGuildWarPrizes.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local Tabs = g_tabSrc('TAB_GuildWarRank')
	g_createListViewItem(self,self.nodes.ListView_rank_reward,1,Tabs,self.nodes.Panel_get_item,handler(self,self.updateItem),#Tabs)
end

function UIGuildWarPrizes:updateItem(item)
	local Image_rank = g_seekWidgetByName(item, 'Image_rank')
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	if item.data.u_Rank[1] == item.data.u_Rank[2] then
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.data.u_Rank[1]..'.png', 1)
		Text_rank:hide()
	else
		Image_rank:hide()
		Text_rank:show()
		Text_rank:setString(item.data.u_Rank[1]..'-'..item.data.u_Rank[2])
	end

	local reward = {}
	local dropgropid = tonumber(item.data.DropId)
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if dropgropid == v.DropID then
			table.insert(reward,v)
		end
	end
	for i,drop in ipairs(reward) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = G_ItemAll:icon({configid = drop.DropItemID, netData = {count = drop.MaxDropNum}})
		Panel_goods:addChild(Item)
		ListView_reward:addChild(Panel_goods)
		g_showItemTips(Panel_goods, {configid = drop.DropItemID, netData = {count = drop.MaxDropNum}})
	end
end

return UIGuildWarPrizes