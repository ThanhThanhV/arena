local UIGuildHome = class("UIGuildHome",UIBase)

function UIGuildHome:onInit()
	self.csbPath = "res/ccs/UIGuildHome.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Button_join",handler(self,self.openJoin))
	g_seekWidgetByName(self._root,"Button_found",handler(self,self.openCreate))
	g_seekWidgetByName(self._root,"Text_join")
	g_seekWidgetByName(self._root,"Text_found")
	
	g_main_home:show()
end

function UIGuildHome:openJoin()
	g_openDlgWithName("UIGuildList")
end

function UIGuildHome:openCreate()
	if FAXINGNAME == "legu" then
		local needVipLv = g_tab("TAB_GlobleValue",344,"Value")
		local rmb = (g_tab("TAB_GlobleValue",344,"Value") - g_tab("TAB_GlobleValue",332,"Value"))/300
		if g_player.vipexp < needVipLv then
			g_showTipsById(1903,rmb)
			return
		end
		g_openDlgWithName("UIGuildCreate")
	else
		g_openDlgWithName("UIGuildCreate")
	end
end

return UIGuildHome