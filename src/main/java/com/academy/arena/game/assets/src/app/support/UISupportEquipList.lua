local UISupportEquipList = class("UISupportEquipList",UIBase)

function UISupportEquipList:onInit()
	self.csbPath = 'res/ccs/UISupportEquipList.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch", handler(self, self.close))
	self.Panel_activate_att = g_seekWidgetByName(self._root,"Panel_activate_att")
	self:drawUI()
end

function UISupportEquipList:drawUI()
	for i,v in ipairs(g_tabSrc("TAB_HeartenEquipHandbook")) do
		local Panel_activate_att = self.Panel_activate_att:clone()
		local Text_name = g_seekWidgetByName(Panel_activate_att,"Text_name")
		local Text_equip_des = g_seekWidgetByName(Panel_activate_att,"Text_equip_des")
		local Panel_item = g_seekWidgetByName(Panel_activate_att,"Panel_item")
		local Text_get_des = g_seekWidgetByName(Panel_activate_att,"Text_get_des")
		local Image_lucency = g_seekWidgetByName(Panel_activate_att,"Image_lucency")
		local nItem = G_ItemAll:icon({configid = v.Item})
		g_loadTextureByCode(Image_lucency,"res/icon/Support/support_equip_list_"..i..".png",self)
		Panel_item:addChild(nItem)
		Text_name:setString(g_tab("TAB_Item",v.Item,"s_Name"))
		Text_equip_des:setString(v.s_Desc)
		Text_get_des:setString(v.s_Get)
		self.nodes.ListView_activate_att:pushBackCustomItem(Panel_activate_att)
	end
end

return UISupportEquipList