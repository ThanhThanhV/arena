local UIProbability = class("UIProbability",UIBase)

function UIProbability:onInit()
	self.csbPath = "res/ccs/UIProbability.csb"
	self:createNode()
	 self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.chooseType = self._args.chooseType
	self.ListView_probability = g_seekWidgetByName(self._root,"ListView_probability")
	self.Panel_probability_item = g_seekWidgetByName(self._root,"Panel_probability_item")
	self.Image_probability_bg = g_seekWidgetByName(self._root,"Image_probability_bg")
	self:drawUI()

end


function UIProbability:drawUI()
	local str = g_tab("TAB_ShowLucky",self.chooseType,"s_ShowPro")
	local data = string.split(str,"|")
	self.ListView_probability:stopAllActions()
	self.ListView_probability:removeAllChildren()
	local datas = {}
	self.count = 0
	for i=1,#data do
		local d = {}
		if i%2 == 0 then
			d.probability = data[i]
			d.name = data[i-1]
			table.insert( datas,d )
		end
	end
	self.count = math.ceil((#datas / 2))  + 1
	self.Image_probability_bg:setContentSize(self.Image_probability_bg:getContentSize().width,self.count * self.Panel_probability_item:getContentSize().height)
	g_createListViewItem(self.ListView_probability,self.ListView_probability,2,datas,self.Panel_probability_item,handler(self,self.updateItem),#datas)
	self.ListView_probability:setEnabled(false)
end

function UIProbability:updateItem(item)
	local Text_item_name_show = g_seekWidgetByName(item,"Text_item_name_show")
	Text_item_name_show:setString(item.data.name)
	local Text_item_pro = g_seekWidgetByName(item,"Text_item_pro")
	Text_item_pro:setString(item.data.probability)
end

return UIProbability