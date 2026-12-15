local BuffTips = class("BuffTips",UIBase)

function BuffTips:onInit()
	self.csbPath = "res/ccs/BuffTips.csb"
	self:createNode()
	self.pos = self._args[1]
	self.id = self._args[2]

	local data = g_tab("TAB_EffectShow",self.id)
	local Text_BuffName = g_seekWidgetByName(self._root,"Text_BuffName")
	local Text_BuffType = g_seekWidgetByName(self._root,"Text_BuffType")
	local Text_des = g_seekWidgetByName(self._root,"Text_des")
	local Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	Text_BuffName:setString(data.s_EffectName)
	Text_BuffType:setString(data.s_Type)
	Text_des:setString(data.s_Describe)
	dump(self._root:getContentSize())
	Image_bg:setPosition(self.pos)
end

return BuffTips
