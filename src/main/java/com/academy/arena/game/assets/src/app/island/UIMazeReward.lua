local UIMazeReward = class("UIMazeReward",UIBase)

function UIMazeReward:onInit()
	self.csbPath = 'res/ccs/UIMazeReward.csb'
	self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.rewardData = g_tabSrc("TAB_LabyrinthGoal")

	g_createListViewItem(self, self.nodes.ListView_chapter_reward, 1, self.rewardData, self.nodes.Panel_get_item, handler(self, self.drawItem), #self.rewardData)

end

function UIMazeReward:drawItem( item )
	local Text_chapter = g_seekWidgetByName(item,"Text_chapter")
	local Button_get = g_seekWidgetByName(item,"Button_get"):hide()
	local Button_goto = g_seekWidgetByName(item,"Button_goto",handler(self,self.close)):hide()
	local Image_ready_reward = g_seekWidgetByName(item,"Image_ready_reward"):hide()
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")

    if self._args.index >= item.index then
        Image_ready_reward:show()
    else
        Button_goto:show()
    end

	Text_chapter:setString(item.data.s_Name..string.format("(%s/%s)",self._args.killnum,item.data.Number))
	-- print("=======",item.data.s_Name..string.format("(%s/%s)",0,item.data.Number))

	local drop = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == item.data.Dropid then
            table.insert( drop,v )
        end
    end
    for i,v in ipairs(drop) do
    	local cell = self.nodes.Panel_goods:clone()
        local netData = {}
        netData.configid = v.DropItemID
        netData.count = v.MinDropNum
        -- cell:setScaleX(-1)
        local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = netData})
        cell:addChild(nitem)
        g_showItemTips(cell, netData)
        ListView_reward:pushBackCustomItem(cell)
    end
end

return UIMazeReward