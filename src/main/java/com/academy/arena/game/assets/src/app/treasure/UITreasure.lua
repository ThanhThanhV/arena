local UITreasure = class('UITreasure', UIBase)

function UITreasure:onInit()
	self.csbPath = 'res/ccs/UITreasure.csb'
	self:createNode()
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
	self:drawList()
end

function UITreasure:drawList()
	self.tabsrc = g_tabSrc('TAB_SecretTreasure')
	for i,v in ipairs(self.tabsrc) do
		local Panel_activity = self.nodes.Panel_activity:clone()
		local Image_activity = g_seekWidgetByName(Panel_activity, 'Image_activity')
		g_loadTextureByCode(Image_activity, 'ui_treasure_'..v.IconShow..'.png',self)
		local Text_act_describe = g_seekWidgetByName(Panel_activity, 'Text_act_describe')
		Text_act_describe:setString(v.s_Des)
		local Image_noopen = g_seekWidgetByName(Panel_activity, 'Image_noopen')
		local Image_lock = g_seekWidgetByName(Panel_activity, 'Image_lock')
		local Text_openlv = g_seekWidgetByName(Panel_activity, 'Text_openlv')
		Text_openlv:setString(v.s_Open)
		local openlv2 = false
		if #v.u_OpenLv2 > 0 then
			if g_player.lv >= v.u_OpenLv2[1] and g_player.worldLv >= v.u_OpenLv2[2] then
				openlv2 = true
			end
		end
		if v.OpenLv <= g_player.lv and v.SeverTime <= g_player.svropenday or openlv2 then
			Text_openlv:hide()
			Text_act_describe:show()
			Image_noopen:hide()
			Image_lock:hide()
			Panel_activity.open = true
		else
			Text_openlv:show()
			Text_act_describe:hide()
			Image_noopen:show()
			Image_lock:show()
		end
		self:addTouchEventListenerWithType(Panel_activity, handler(self, self.openUI))
		if i == 1 and Panel_activity.open then
			self:addReddot(self.__cname, Panel_activity, -17, -17, TreasureCache.reddotTreasureBuilding, 1)
		end
		Panel_activity.data = v
		self.nodes.ListView_activity:pushBackCustomItem(Panel_activity)
	end
	self:showReddot()
	local Panel_activity = self.nodes.Panel_no_activity:clone()
	Panel_activity.wait = true
	self.nodes.ListView_activity:pushBackCustomItem(Panel_activity)
	self:addTouchEventListenerWithType(Panel_activity, handler(self, self.openUI))
end

function UITreasure:openUI(sender)
	if sender.wait then
		g_showTipsById(1677)
	else
		if sender.open == true then
			g_openDlgWithName(sender.data.s_OpenUI)
		else
			g_openTips(sender.data.s_Open)
		end
	end
end

function UITreasure:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_BOX_RESP and reader.returncode == 0 then
		-- self:showReddot()
	end
end

return UITreasure