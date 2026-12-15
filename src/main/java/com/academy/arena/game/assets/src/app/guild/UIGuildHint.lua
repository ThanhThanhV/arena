--
-- Author: lxx
-- Date: 2019-02-19 15:47:51
--
local UIGuildHint = class("UIGuildHint", UIBase)

function UIGuildHint:onInit()
	self.csbPath = "res/ccs/UIGuildHint.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.cancelFunc))
	g_seekWidgetByName(self._root, "Button_sure", handler(self, self.sureFunc))
	g_seekWidgetByName(self._root, "Button_cancel", handler(self, self.cancelFunc))
	self.Text_buy_active = g_seekWidgetByName(self._root, "Text_buy_active")
	self.Text_buy_num = g_seekWidgetByName(self._root, "Text_buy_num")
	g_seekWidgetByName(self._root,"Text_num"):setString(g_tab("TAB_GlobleValue", 114, "Value"))
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_func_des")
	g_seekWidgetByName(self._root,"Text_buy")
	g_seekWidgetByName(self._root,"Text_hint")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_cancle")
	g_seekWidgetByName(self._root,"Text_sure")
	


	self:updateUI()
end

function UIGuildHint:updateUI()
	local haveTime = g_tab("TAB_GlobleValue", 113, "Value") - GuildCache.myGuildData.buyLevel
	self.Text_buy_num:setString(string.format("%d/%d", haveTime, g_tab("TAB_GlobleValue", 113, "Value")))
	self.Text_buy_active:setString(string.format(g_getStrById(1111), GuildCache.myGuildData.enliven))
end

function UIGuildHint:sureFunc()
	if GuildCache.myGuildData.buyLevel >= g_tab("TAB_GlobleValue", 113, "Value") then  --到达购买上限
		g_showTipsById(658)
	elseif g_tab("TAB_GuildAuthority", GuildCache.myGuildData.authority, "Challenge") ~= 1  then  --是否是可以购买的职位
		g_showTipsById(657)
	else
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_BUY_REQ)
		self:cancelFunc()
	end
end

function UIGuildHint:cancelFunc()
	self:close()
end

-- function UIGuildMain:onMessage(msgId,reader)
-- 	if msgId == MSGID_FACTION_LEVEL_BUY_RESP then
-- 		self:updateUI()
-- 	end
-- end

return UIGuildHint