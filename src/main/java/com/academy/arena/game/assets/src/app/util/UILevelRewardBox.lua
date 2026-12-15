local UILevelRewardBox = class("UILevelRewardBox",UIBase)

function UILevelRewardBox:onInit()
	self.csbPath = "res/ccs/UILevelRewardBox.csb"
	self:createNode()


	local Panel_touch =  g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	local Text_title = g_seekWidgetByName(self._root,"Text_title")
	local Text_pos = g_seekWidgetByName(self._root,"Text_pos")
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	local Text_reward_1 = g_seekWidgetByName(self._root,"Text_reward_1")
	local Text_reward_2 = g_seekWidgetByName(self._root,"Text_reward_2")
	local Text_close = g_seekWidgetByName(self._root,"Text_close")

	self.ListView_reward_1 = g_seekWidgetByName(self._root,"ListView_reward_1")
	self.ListView_reward_2 = g_seekWidgetByName(self._root,"ListView_reward_2")

	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self:updateDraw()
	self._actions:play("window_open",false)
end

function UILevelRewardBox:updateItem(cell)
	local Panel_item = cell
	local data = cell.data
	local Icon = g_tab("TAB_Item",data.itemId,"Icon")
	local Quality = g_tab("TAB_Item",data.itemId,"Quality")
	g_creatItem(nil,Panel_item,data.itemId)
	local Text_num = g_seekWidgetByName(Panel_item,"Text_num")
	Text_num:setString(data.itemNum)
	-- local Text_name = g_seekWidgetByName(Panel_item,"Text_name")
	-- Text_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
	-- Text_name:setColor(g_getColor(g_tab("TAB_Item",data.itemId,"Quality")))
end

function UILevelRewardBox:updateDraw()
	local chapterDropId = g_tab("TAB_Chapter",ChapterCache.nowChapter,"HangupReward")
	local levelDropId = g_tab("TAB_Level",ChapterCache.nowLevel,"FirstClearReward")
	self.Text_name:setString(g_tab("TAB_Chapter",ChapterCache.nowChapter,"s_Name"))
	local chapterdata = g_getRewardByDropId(chapterDropId)
	local levelData = g_getRewardByDropId(levelDropId)

	for i,v in ipairs(levelData) do
		local cell = self.Panel_goods:clone():show()
		cell.data = v
		self:updateItem(cell)
		self.ListView_reward_1:pushBackCustomItem(cell)
	end

	for i,v in ipairs(chapterdata) do
		local cell = self.Panel_goods:clone():show()
		cell.data = v
		self:updateItem(cell)
		self.ListView_reward_2:pushBackCustomItem(cell)
	end
end

function UILevelRewardBox:closeUI()
	self:close()
end

return UILevelRewardBox