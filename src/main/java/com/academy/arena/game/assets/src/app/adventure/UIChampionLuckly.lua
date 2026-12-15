local UIChampionLuckly = class("UIChampionLuckly",UIBase)

function UIChampionLuckly:onInit()
	self.csbPath = "res/ccs/UIChampionLuckly.csb"
	self:createNode()
	self.position = self._args[1]
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeUI))
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_cancle")
	g_seekWidgetByName(self._root,"Text_sure")
	
	g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.okGet))
	

end

function UIChampionLuckly:closeUI( ... )
	if g_manager:find("UIChampion") then
		g_manager:find("UIChampion"):setUserEffectPosition()
	end
	self:close()
end

function UIChampionLuckly:okGet()
	local reader = champion_pb.MSG_CHAMPION_LUCK_REQ()
	reader.location = self.position
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAMPION_LUCK_REQ,reader)
	self:close()
end

return UIChampionLuckly