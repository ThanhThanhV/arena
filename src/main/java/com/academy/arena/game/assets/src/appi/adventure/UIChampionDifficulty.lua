local UIChampionDifficulty = class("UIChampionDifficulty",UIBase)

function UIChampionDifficulty:onInit()
	self.csbPath = "res/ccs/UIChampionDifficulty.csb"
	self:createNode()

	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Text_des_1")
	g_seekWidgetByName(self._root,"Text_des_2")
	g_seekWidgetByName(self._root,"Text_des_3")
	g_seekWidgetByName(self._root,"Text_des_4")
	self.Text_factor_1 = g_seekWidgetByName(self._root,"Text_factor_1")
	self.Text_factor_2 = g_seekWidgetByName(self._root,"Text_factor_2")
	self.Text_factor_3 = g_seekWidgetByName(self._root,"Text_factor_3")
	self.Text_factor_4 = g_seekWidgetByName(self._root,"Text_factor_4")
	g_seekWidgetByName(self.Panel_easy,"Text_sure")
	g_seekWidgetByName(self.Panel_difficulties,"Text_sure")

	self.Panel_easy = g_seekWidgetByName(self._root,"Panel_easy")
	self.Button_sure = g_seekWidgetByName(self.Panel_easy,"Button_sure",handler(self,self.nextLayer))
	self.Button_sure.layer = 3

	self.Panel_difficulties = g_seekWidgetByName(self._root,"Panel_difficulties")
	self.Button_sure_dif = g_seekWidgetByName(self.Panel_difficulties,"Button_sure",handler(self,self.nextLayer))
	self.Button_sure_dif.layer = 4

end

function UIChampionDifficulty:nextLayer(sender)
	local reader = planewar_pb.MSG_PLANEWAR_NEXTLAYER_REQ()
	reader.layer = sender.layer
	NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_NEXTLAYER_REQ,reader)
	self:close()
end

return UIChampionDifficulty