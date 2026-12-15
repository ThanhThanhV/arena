local UISupportOneKey = class('UISupportOneKey', UIBase)

function UISupportOneKey:onInit()
	self.csbPath = 'res/ccs/UISupportOneKey.csb'
	self:createNode()  
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_createListViewItem(self, self.nodes.ListView_show, 3, self._args.add_exp, self.nodes.Panel_character, handler(self, self.drawItem), #self._args.add_exp)
end

function UISupportOneKey:drawItem(item)
	local Image_character = g_seekWidgetByName(item, 'Image_character')
	g_loadTextureByCode(Image_character, 'res/icon/Support/support_show_'..g_tab('TAB_Hearten', self._args.heartenid[item.index], 'Icon')..'.png',self)
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Hearten', self._args.heartenid[item.index], 's_Name'))
	local Text_ex = g_seekWidgetByName(item, 'Text_ex')
	if item.data == 0 then
		Text_ex:setString(g_getStrById(1454))
	else
		Text_ex:setString(string.format(g_getStrById(1443), item.data))
	end
end

return UISupportOneKey