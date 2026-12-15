local UIIsland = class('UIIsland', UIBase)

function UIIsland:onInit()
	self.csbPath = 'res/ccs/UIIsland.csb'
	self:createNode()
	self.tabsrc = table.clone(g_tabSrc('TAB_Island'))
	for i,v in ipairs(self.tabsrc) do
		if v.Order == 0 then
			table.remove(self.tabsrc,i)
		end
	end
	table.sort(self.tabsrc, function(a, b)
		if a.Order ~= b.Order then
			return a.Order < b.Order
		end
	end)
	g_loadTextureByCode(self.nodes.Image_3,"res/icon/UIIsland/ui_island_title.png",self)
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_createListViewItem(self, self.nodes.ListView_island, 1, self.tabsrc, self.nodes.Panel_island, handler(self, self.drawItem), #self.tabsrc)

	-- if g_player.lv >= g_tab("TAB_Island",5,"OpenLv") or g_player.lv >= 65 then
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
	-- end
end

function UIIsland:drawItem(item)
	local Image_island = g_seekWidgetByName(item, 'Image_island')
	local Text_reset = g_seekWidgetByName(item,"Text_reset")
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
	if item.data.s_OpenUI == "UIMaze" then
		Text_reset:show()

		self.Text_reset = g_createRichLabelByCopy(Text_reset,"")
		self.Text_reset:setString(string.format(g_getStrById(1348),g_getLeaveTimeH(MazeCache.MazeData.resettime-g_server_time + g_init_zone_time)))
		
	else
		Text_reset:hide()
	end

	self:addTouchEventListenerWithType(item, handler(self, self.openUI))
	local ListView_item = g_seekWidgetByName(item, 'ListView_item')
	for i,v in ipairs(item.data.u_ItemShow) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v}))
		g_showItemTips(Panel_item,{configid = v})
		ListView_item:addChild(Panel_item)
	end
	if item.data.s_OpenUI == "UIChess" and ChessCache.info.floor  then
		Image_noopen:hide()
		Text_openlv:hide()
		item.open = true
	end
	if item.data.s_OpenUI == "UIMaze" and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotMaze, 1)
	elseif item.data.s_OpenUI == "UIReverse" and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotReverse, 1)
	elseif item.data.s_OpenUI == "UIChaos" and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotChaos, 1)
	elseif item.data.s_OpenUI == "UIChess" and item.open then
		self:addReddot(self.__cname, item, -17, -17, ChessCache.reddotcheck, 1)
	elseif item.data.s_OpenUI == "UIWar" and item.open then
		self:addReddot(self.__cname, item, -17, -17, TreasureCache.reddotTreasureMain, 1)
	elseif item.data.s_OpenUI == "UIAdventureRebirth" and item.open then
		self:addReddot(self.__cname, item, -17, -17, RebirthCache.rebirthReddot, 1)
	elseif item.data.s_OpenUI == "UIDuelKingdom" then
        self:addReddot(self.__cname,item,-17,-17,DuelkingCache.reddotFirstClick,3)
    elseif item.data.s_OpenUI == "UIThreeWays" then
        self:addReddot(self.__cname,item,-17,-17,ThreeWaysCache.reddota,3)   
    elseif item.data.s_OpenUI == "UIMagicWishFight" then -- 凤凰矿洞
        self:addReddot(self.__cname, item, -17, -17, AinGrandeCache.reddotMain, 2,nil,"4")
	end
	if item.index == #item.allDatas then
		self:showReddot()
	end
end

function UIIsland:update( ... )
	if self.Text_reset then
		self.Text_reset:setString(string.format(g_getStrById(1348),g_getLeaveTimeH(MazeCache.MazeData.resettime-g_server_time + g_init_zone_time)))
	end
end

function UIIsland:openUI(sender)
	print("=========",sender.data.s_OpenUI)
	if sender.open == true then
		-- if sender.data.s_OpenUI == "UIReverse" and FightCache.battleData[GameConst.FIGHT_TYPE_6002] then
		-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_6002) then
		-- 		return
		-- 	end
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_6002,line_type = 10})
		-- 	return
		-- end
		if sender.data.s_OpenUI == "UIThreeWays" and FightCache.battleData[GameConst.FIGHT_TYPE_19000] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_19000) then
				return
			end
			local linetype = 36
			if ThreeWaysCache.battleData.SupportID then
				linetype = 37
			end	
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_19000,line_type = linetype})
			return
		end
		-- if sender.data.s_OpenUI == "UIMaze" and g_player.lv >= sender.data.OpenLv then
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		-- else
		-- 	g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
		-- end
		if sender.data.s_OpenUI == "UIAdventureRebirth" then
			if FightCache.battleData[GameConst.FIGHT_TYPE_3004] then
				g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 29,_type = GameConst.FIGHT_TYPE_3004,back = true, bossData = g_bossData})
				return
			end
	    elseif sender.data.s_OpenUI == "UIDuelKingdom" then
	        if FightCache.battleData[GameConst.FIGHT_TYPE_17000] then
	            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_17000,line_type = 23,curLevel = DuelkingCache.curLevel,rightName = DuelkingCache.alllevel[DuelkingCache.curIndex].s_Name})
	            return
	        else
	            NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_GETLINELIST_REQ)
	            -- g_openDlgWithName("UIDuelKingdom",DlgManager._ui)
	        end
	    elseif sender.data.s_OpenUI == "UIMagicWishFight" then
            if FightCache.battleData[GameConst.FIGHT_TYPE_5006] then
                g_openDlgWithNameMore("UILine", DlgManager._ui, {
                    _type = GameConst.FIGHT_TYPE_5006,
                    line_type = 39,
                    floorData = AinGrandeCache.currFightData,
                    rightname = AinGrandeCache.currFightData.s_Name,
                    monster = AinGrandeCache.currFightData.u_Monster
                })
                return
            end
		end	
		g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
	else
		g_openTips(sender.data.s_Open)
	end
end

function UIIsland:onMessage(msgId,reader)
	
end

function UIIsland:onExit()
	if not  g_manager:find("UICity") then
		g_openDlgWithName("UICity",DlgManager._view)
	end
end

return UIIsland