local UIActivityTitle = class('UIActivityTitle', AViewBase)

function UIActivityTitle:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitle.csb'
	self:createNode()
	if GAME_NAME == "xiyou" then
        self.needHideTop = true
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
    end

end

function UIActivityTitle:Recharge( )
	--todo 充值界面
	-- g_showTipsById(161)
	self:closeUI()
	if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
		-- g_showListTips()
		g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
		return 
	end
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UIActivityTitle:onMessage(msgId,reader)
	if GAME_NAME == "xiyou" then
		if msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
			self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
		end
	end
end

return UIActivityTitle