local UIChampionRaiding = class("UIChampionRaiding",UIBase)

function UIChampionRaiding:onInit()
	self.csbPath = "res/ccs/UIChampionRaiding.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))

	self.Text_tips_des_5 = g_seekWidgetByName(self._root,"Text_tips_des_5")
	self.Text_tips_des_8 = g_seekWidgetByName(self._root,"Text_tips_des_8")
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.getReward))
	--self.Button_sure.data = ChampionCache.RaidingAward
	g_seekWidgetByName(self._root,"Text_sure")

	self:updateDrow()

end

function UIChampionRaiding:updateDrow()
	self.Text_tips_des_5:setString(string.format(g_getStrById(1953),ChampionCache.lastlayer))
	self.Text_tips_des_8:setString(string.format("%s/%s",ChampionCache.layer,ChampionCache.lastlayer-2))
end

function UIChampionRaiding:getReward()
	self:close()
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAMPION_AUTOCHALLENGE_REQ)
end

return UIChampionRaiding