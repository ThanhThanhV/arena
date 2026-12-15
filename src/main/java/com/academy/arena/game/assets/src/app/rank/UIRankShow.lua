local UIRankShow = class('UIRankShow', UIBase)

function UIRankShow:onInit()
	self.csbPath = 'res/ccs/UIRankShow.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	-- print('#self._args', #self._args)
	g_createListViewItem(self, self.nodes.ListView_1, 1, self._args, self.nodes.Panel_rank, handler(self, self.drawItem))
end

function UIRankShow:drawItem(item)
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_rank = g_seekWidgetByName(item, 'Image_rank')
	local Image_head = g_seekWidgetByName(item, 'Image_head')
	local Text_player_name = g_seekWidgetByName(item, 'Text_player_name')
	local Text_times = g_seekWidgetByName(item, 'Text_times')
	if item.index <= 3 then 
		Text_rank_all:hide()
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.index..'.png', 1)
	else
		Text_rank_all:show()
		Image_rank:hide()
		Text_rank_all:setString(item.index)
	end
	g_setPlayerIcon(self,Image_head, item.data.head, item.data.headframe, nil, item.data.lv)
	Text_player_name:setString(g_name_decode(item.data.name))
	Text_times:setString(os.date("%Y-%m-%d %H:%M %S", item.data.completiontime))
end

return UIRankShow