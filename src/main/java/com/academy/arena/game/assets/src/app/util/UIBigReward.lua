local UIBigReward = class("UIBigReward",UIBase)

function UIBigReward:onInit()
	self.csbPath = "res/ccs/UIActivityGet.csb"
	self:createNode()
	self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
	self._reader = self._args
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root, "Button_sure",  handler(self, self.close)):setPositionX(300)
	g_seekWidgetByName(self._root,"Button_go"):hide()
	g_seekWidgetByName(self._root,"Image_go_ball"):hide()
	g_seekWidgetByName(self._root,"Text_go_num"):hide()
	g_seekWidgetByName(self._root,"Panel_other_one"):hide()
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Panel_title:removeAllChildren()
	local effect = g_playUIeffect(1074, nil, nil, false, -1)
	effect:getAnimation():playWithIndex(0, -1, 0)
	effect:setPosition(self.Panel_title:getContentSize().width/2, self.Panel_title:getContentSize().height/2)
	self.Panel_title:addChild(effect)

	self.ListView_sprite = g_seekWidgetByName(self._root,"ListView_sprite")

    self.Text_go = g_seekWidgetByName(self._root, "Text_go")
    self.Text_sure = g_seekWidgetByName(self._root, "Text_sure")
    
	self:updateDraw()
end

function UIBigReward:updateDraw()
	local rewardData = self._reader
	local layout = nil
	local num = 5
	local boder = 0 
	self.cells = {}	
	local rewardDataNum = #rewardData
	local margin = self.ListView_sprite:getItemsMargin()
	boder = (self.ListView_sprite:getContentSize().width - num*self.Panel_goods:getContentSize().width) / (num - 1)
	for i,v in ipairs(rewardData) do
		local cell = ListCell:create(self.Panel_goods,v,i,100,handler(self,self.updateItem))
		if i%num == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_sprite:getContentSize().width,cell:getContentSize().height)
			self.ListView_sprite:addChild(layout)
		end

		local indexNum = i%num
		if i % num == 0 then
			indexNum = num
		end
		cell:setPosition((indexNum-1)*(self.Panel_goods:getContentSize().width+ boder ),0)
		layout:addChild(cell)
	end

end


function UIBigReward:updateItem(cell)
	local Panel_item = cell.root
	if not Panel_item then
		return
	end
	local data = cell.data
	dump(data)
	local Icon = 0
	local name = g_tab("TAB_Item",data.configid,"s_Name")
	local Quality = g_tab("TAB_Item",data.configid,"Quality")
	local Stack = g_tab("TAB_Item",data.configid,"Stack")

	g_creatItem(nil,Panel_item,data.configid,data)

	local Text_num = g_seekWidgetByName(Panel_item,"Text_num")
	local Text_name = g_seekWidgetByName(Panel_item,"Text_name")
	Text_name:setString(name)
	if Stack == 1 then
		g_setString(Text_num,"")
	else
		g_setString(Text_num,data.count)
	end
	Text_name:setColor(g_getColor(Quality))

end

return UIBigReward