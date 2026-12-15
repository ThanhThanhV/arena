local UIGuildMemberInfo = class("UIGuildMemberInfo",UIBase)

function UIGuildMemberInfo:onInit()
	self.csbPath = "res/ccs/UIGuildMemberInfo.csb"
	self:createNode()

	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	local s_AuthName = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"s_AuthName")

	g_seekWidgetByName(self._root,"Text_title_pick")

	g_seekWidgetByName(self._root,"Text_guild_name"):setString(GuildCache.myGuildData.name)
	g_seekWidgetByName(self._root,"Text_guild"):setString(g_getStrById(136)..":")
	g_seekWidgetByName(self._root,"Text_fight_num"):setString(g_player.fightpower)
	g_seekWidgetByName(self._root,"Text_fight")
	self.name = g_seekWidgetByName(self._root,"Text_name"):setString(g_player.name)
	g_seekWidgetByName(self._root,"Text_close_pick")
	g_seekWidgetByName(self._root,"Text_give_man")

	g_seekWidgetByName(self._root,"Button_give_man",handler(self,self.selectPeoPle))
	g_seekWidgetByName(self._root,"Text_lev"):setString(g_player.lv)
	g_seekWidgetByName(self._root,"Text_pick_des"):setString(g_getStrById(469))
	g_setPlayerIcon(self,g_seekWidgetByName(self._root,"Image_icon"),g_player.configid,g_player.head_frame)
	self.Text_pick_job = g_seekWidgetByName(self._root,"Text_pick_job"):setString("【"..s_AuthName.."】")
	self.Text_pick_job:setPositionX(self.name:getPositionX() + self.name:getContentSize().width)

end

function UIGuildMemberInfo:selectPeoPle()
	g_openDlgWithName("UIGuildlSelectHeader",nil,{2})
	self:close()
end

return UIGuildMemberInfo