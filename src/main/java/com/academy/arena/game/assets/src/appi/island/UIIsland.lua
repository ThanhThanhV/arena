local UIIsland = class('UIIsland', UIBase)

function UIIsland:onInit()
	self.csbPath = 'res/ccs/UIIsland.csb'
	self:createNode()
	self.tabsrc = table.clone(g_tabSrc('TAB_Island'))
	table.sort(self.tabsrc, function(a, b)
		if a.Order ~= b.Order then
			return a.Order < b.Order
		end
	end)
	g_loadTextureByCode(self.nodes.Image_3,"res/icon/UIIsland/ui_island_title.png",self)
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_createListViewItem(self, self.nodes.ListView_island, 1, self.tabsrc, self.nodes.Panel_island, handler(self, self.drawItem), #self.tabsrc)
end

function UIIsland:drawItem(item)
	local Image_island = g_seekWidgetByName(item, 'Image_island')
	item:setName("Panel_island_"..item.index)
	g_loadTextureByCode(Image_island, 'res/icon/UIIsland/ui_island_'..item.data.IconShow..'.png',self)
	local Text_openlv = g_seekWidgetByName(item, 'Text_openlv')
	Text_openlv:setString(item.data.s_Open)
	local Text_des = g_seekWidgetByName(item, 'Text_des')
	Text_des:setString(item.data.s_Des)
	local Image_noopen = g_seekWidgetByName(item, 'Image_noopen')
	local openlv2 = false
	if #item.data.u_OpenLv2 > 0 then
		if g_player.lv >= item.data.u_OpenLv2[1] and g_player.worldLv >= item.data.u_OpenLv2[2] then
			openlv2 = true
		end
	end
	if item.data.OpenLv <= g_player.lv and item.data.SeverTime <= g_player.svropenday or openlv2 then
		Image_noopen:hide()
		Text_openlv:hide()
		item.open = true
	end
	self:addTouchEventListenerWithType(item, handler(self, self.openUI))
	local ListView_item = g_seekWidgetByName(item, 'ListView_item')
	for i,v in ipairs(item.data.u_ItemShow) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v}))
		g_showItemTips(Panel_item,{configid = v})
		ListView_item:addChild(Panel_item)
	end

	if item.index == 1 and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotMaze, 1)
	elseif item.index == 2 and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotReverse, 1)
	elseif item.index == 3 and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotChaos, 1)
	elseif item.index == 4 and item.open then
		self:addReddot(self.__cname, item, -17, -17, TreasureCache.reddotTreasureMain, 1)
	end

	if item.index == #item.allDatas then
		self:showReddot()
	end
end

function UIIsland:openUI(sender)
	print("=========",sender.data.s_OpenUI)
	if sender.open == true then
		if sender.data.s_OpenUI == "UIReverse" and FightCache.battleData[GameConst.FIGHT_TYPE_6002] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_6002) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_6002,line_type = 10})
			return
		end
		if sender.data.s_OpenUI == "UIMaze" and FightCache.battleData[GameConst.FIGHT_TYPE_9000] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_9000) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_9000,line_type = 1})
			return
		end
		if sender.data.s_OpenUI == "UIMaze" and g_player.lv >= sender.data.OpenLv then
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		else
			g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
		end
	else
		g_openTips(sender.data.s_Open)
	end
end

function UIIsland:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		if reader.returncode == 0 then
			if #MazeCache.MazeData.herolist <= 0 then
				g_openDlgWithName("UIMazeLine")
			else
				g_openDlgWithName("UIMaze", DlgManager._ui)
			end
			-- self:showReddot()
		end
	end
end

function UIIsland:onExit()
	if not  g_manager:find("UICity") then
		g_openDlgWithName("UICity",DlgManager._view)
	end
end

return UIIsland