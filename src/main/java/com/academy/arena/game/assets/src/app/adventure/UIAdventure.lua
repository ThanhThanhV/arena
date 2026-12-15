local UIAdventure = class('UIAdventure', UIBase)

function UIAdventure:onInit()
	self.csbPath = 'res/ccs/UIAdventure.csb'
	self:createNode()

	self.tab = table.clone(g_tabSrc('TAB_Adventure'))
	-- table.sort( self.tab2, function(a,b)
	-- 	return a.Order < b.Order
	-- end )
	local count = 1
	self.data = {}
	for i,v in ipairs(self.tab) do
		self.data[count] =  self.data[count] or {}
		table.insert(self.data[count],v)
		if #self.data[count] >= 2 then
			count = count + 1
		end
	end
	if #self.tab % 2 ~= 0 then
		self.lastData = self.tab[#self.tab] 
		table.remove(self.data,#self.data)
	end
	local black = {}
	table.insert(self.data,black)
	-- dump(self.lastData)
	-- dump(#self.data)
	if g_player.lv >= g_tab("TAB_Adventure",7,"OpenLv") or g_player.lv >= 65 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- ×¨Êô
	end
	self:initUI()
	self:drawUI()
end

function UIAdventure:initUI()
	-- self.Panel_Tran = g_seekWidgetByName(self._root, 'Panel_Tran')
	-- self.Panel_item = g_seekWidgetByName(self._root, 'Panel_item')
	-- self.ListView_Tran = g_seekWidgetByName(self._root, 'ListView_Tran')
end

function UIAdventure:drawUI()
	self:stopAllActions()
	self.nodes.ListView_Tran:removeAllItems()
	self.nodes.ListView_Tran.cells = {}
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_Tran, -- 列表
		    num = 1, --每行多少列
		    datas = self.data, --所有数据
		    item = self.nodes.Panel_Tran, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateTranDate), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #self.data -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
	if self.lastData then
		local Panel_war = self.nodes.Panel_war:clone()
		Panel_war.data = self.lastData
		self:addTouchEventListenerWithType(Panel_war, handler(self, self.tranItemTouch))
		-- local Text_openlv = g_seekWidgetByName(Panel_war, 'Text_openlv')
		-- Text_openlv:setString(string.format(g_getStrById(7), data.OpenLv))
		local Image_Tran = g_seekWidgetByName(Panel_war,"Image_Tran")
		local Text_describe = g_seekWidgetByName(Panel_war,"Text_describe")
		local Image_Tran_black = g_seekWidgetByName(Panel_war,"Image_Tran_black")
		local Button_treasure = g_seekWidgetByName(Panel_war,"Button_treasure",handler(self,self.openTreasure))
		local Image_lock = g_seekWidgetByName(Panel_war,"Image_lock")
		local ListView_item = g_seekWidgetByName(Panel_war,"ListView_item")
		local Text_openlv = g_seekWidgetByName(Panel_war,"Text_openlv")
		Text_openlv:setString(string.format(g_getStrById(7),  self.lastData.OpenLv))
		g_loadTextureByCode(Image_Tran, 'res/icon/UIAdventure/ui_adventure_'..self.lastData.IconShow..'.png',self)
		Button_treasure:loadTextureNormal(g_getdecode( "res/icon/UIAdventure/ui_adventure_btn_1.png"),0)
		Button_treasure:loadTexturePressed(g_getdecode( "res/icon/UIAdventure/ui_adventure_btn_1.png"),0)
		Button_treasure:loadTextureDisabled(g_getdecode( "res/icon/UIAdventure/ui_adventure_btn_1.png"),0)
		Text_describe:setString(self.lastData.s_Des)
		g_setLabelScale(Text_describe)
		if g_player.lv >=self.lastData.OpenLv then
	        Image_Tran_black:hide()
	        Image_lock:hide()
	        Text_openlv:hide()
	    else
	    	Text_openlv:show()
	        g_gray(Panel_war)    
	    end
	    local openlv2 = false
		if #self.lastData.u_OpenLv2 > 0 then
			if g_player.lv >= self.lastData.u_OpenLv2[1] and g_player.worldLv >= self.lastData.u_OpenLv2[2] then
				openlv2 = true
			end
		end
		if (self.lastData.OpenLv <= g_player.lv and self.lastData.SeverTime <= g_player.svropenday) or openlv2 then
			Image_Tran_black:hide()
	        Image_lock:hide()
	        Text_openlv:hide()
			Panel_war.open = true
		end
		
		if Panel_war.open then
			Text_openlv:hide()
			-- self:addReddot(self.__cname, Panel_war, -115, -25, TreasureCache.reddotTreasureBuilding, 1)
			self:addReddot(self.__cname, Panel_war, -125, -17, TreasureCache.reddotTreasureMain, 1)
		else
			g_gray(Button_treasure)
		end
		self:showReddot()
	    g_createListViewItemWidth(self, ListView_item, 1, self.lastData.u_ItemShow, self.nodes.Panel_item, handler(self,self.updateItem), #self.lastData.u_ItemShow,nil,nil,nil,nil)
	    Panel_war:setPosition(self.nodes.ListView_Tran.posInfo[#self.data].pos.x , self.nodes.ListView_Tran.posInfo[#self.data].pos.y-20)
		Panel_war:setLocalZOrder(3)
		self.nodes.ListView_Tran.parentLayer:addChild(Panel_war)
		-- dump(self.nodes.ListView_Tran.parentLayer)
	end
end

function UIAdventure:openTreasure()
	g_openDlgWithName("UITreasureFete",nil)
end

function UIAdventure:update( ... )
	if self.nodes.ListView_Tran and self.nodes.ListView_Tran.cells then
		for i,v in ipairs(self.nodes.ListView_Tran.cells) do
			if v and v.index == 3 then
				local Text_reset = g_seekWidgetByName(v,"Text_reset")
				Text_reset:setString(string.format(g_getStrById(3267),self:getResetTime()))
			end
		end
	end
end

function UIAdventure:updateTranDate(item)
	if #item.data > 0 then
		local Panel_temple = g_seekWidgetByName(item,"Panel_temple"):hide()
		local info = g_seekWidgetByName(item,"Panel_Tran_1")
		info.data = item.data[1]
		info.index = item.index
		info.allDatas = item.allDatas
		self:updateTran(info)

		local info2 = g_seekWidgetByName(item,"Panel_Tran_2")
		info2.data = item.data[2]
		info2.allDatas = item.allDatas
		info2.index = item.index
		info2.Panel_temple = Panel_temple
		self:updateTran(info2)
	else
		local Panel_temple = g_seekWidgetByName(item,"Panel_temple"):hide()
		local info = g_seekWidgetByName(item,"Panel_Tran_1"):hide()
		local info2 = g_seekWidgetByName(item,"Panel_Tran_2"):hide()
		item:hide()
	end
end

function UIAdventure:updateTran(item)
	local data = item.data
	-- dump(data)
	item:setName("Panel_Tran_"..data.id)
	self:addTouchEventListenerWithType(item, handler(self, self.tranItemTouch))
	local Text_openlv = g_seekWidgetByName(item, 'Text_openlv')
	Text_openlv:setString(data.s_Open)
	local Image_Tran = g_seekWidgetByName(item, 'Image_Tran')
	g_loadTextureByCode(Image_Tran, 'res/icon/UIAdventure/ui_adventure_'..data.IconShow..'.png',self)
	local ListView_item = g_seekWidgetByName(item, 'ListView_item')
    local Image_Tran_black = g_seekWidgetByName(item,"Image_Tran_black")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Text_describe = g_seekWidgetByName(item,"Text_describe")
    Text_describe:setString(data.s_Des)
    g_setLabelScale(Text_describe)
    if g_player.lv >=data.OpenLv then
        Image_Tran_black:hide()
        Image_lock:hide()
    else
        g_gray(item)    
    end
	if data.OpenLv <= g_player.lv then
		Text_openlv:hide()
		item.R_OFF = nil
	else
		Text_openlv:show()
		item.R_OFF = true
	end
	local openlv2 = false
	if #item.data.u_OpenLv2 > 0 then
		if g_player.lv >= item.data.u_OpenLv2[1] and g_player.worldLv >= item.data.u_OpenLv2[2] then
			openlv2 = true
		end
	end
	if item.data.OpenLv <= g_player.lv and item.data.SeverTime <= g_player.svropenday or openlv2 then
		Text_openlv:hide()
		item.open = true
	end

	-- dump(item.s_OpenUI)
	if data.s_OpenUI == "UIAdventureDaily" then
		self:addReddot(self.__cname, item, -17, -17, InstanceCache.reddotAdvDaily, 1)
	elseif data.s_OpenUI == "UIAdventureTrial" then 
		self:addReddot(self.__cname, item, -17, -17, AdventureCache.reddotAdvTrial, 1)
	elseif data.s_OpenUI == "UIChampion" then
		Text_describe.s_Des = data.s_Des
		self.UIChampionDes = Text_describe
		self.UIChampionDes.open = item.open
		self:addReddot(self.__cname, item, -17, -17, ConquerCache.reddotAdvChampion, 3 ,nil ,'3')
	elseif data.s_OpenUI == "UITemple" then
		if item.Panel_temple then
			for i,v in ipairs(AdventureCache.bosslist) do
				local temple = g_tab('TAB_Temple', v.pos)
				if v.info.id > 0 and g_player.id == v.info.id then
					item.Panel_temple:show()
					local Image_honor = g_seekWidgetByName(item.Panel_temple,"Image_honor")
					local titleData = g_tab('TAB_RoleTitle', temple.GetTitle)
					g_loadTextureByCode(Image_honor,"res/icon/Honor/honor_".. titleData.TitlesIcon..".png",self)
					Text_describe:setString(string.format(g_getStrById(4301),titleData.s_Name))
				end
			end
		end
		self:addReddot(self.__cname, item, -17, -17, AdventureCache.reddotAdvTemple, 2, nil, '4')
	elseif item.data.s_OpenUI == "UIMazeLine" and item.open then
		Text_describe.s_Des = data.s_Des
		self.UIMazeDes = Text_describe
		self.UIMazeDes.open = item.open
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotMaze, 1)
	elseif item.data.s_OpenUI == "UIReverse" and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotReverse, 1)
	elseif item.data.s_OpenUI == "UIChaos" and item.open then
		self:addReddot(self.__cname, item, -17, -17, MazeCache.reddotChaos, 1)
	elseif item.data.s_OpenUI == "UIChess" and item.open then
		self:addReddot(self.__cname, item, -17, -17, ChessCache.reddotcheck, 1)
	elseif item.data.s_OpenUI == "UIWar" and item.open then
		self:addReddot(self.__cname, item, -17, -17, TreasureCache.reddotTreasureMain, 1)
	end
	if item.data.s_OpenUI == "UIChess" and ChessCache.info.floor  then
		Text_openlv:hide()
		item.open = true
	end
	if item.index == #item.allDatas then
		self:showReddot()
	end
	g_createListViewItemWidth(self, ListView_item, 1, data.u_ItemShow, self.nodes.Panel_item, handler(self,self.updateItem), #data.u_ItemShow,nil,nil,nil,nil)
end

function UIAdventure:update()
	if self.UIChampionDes and self.UIChampionDes.open and ConquerCache.start_time then
		local endtime = ConquerCache.start_time + 48 * 3600
		local str = g_getTimeLoadString(endtime)
		self.UIChampionDes:setString(self.UIChampionDes.s_Des..str)
	end
	if self.UIMazeDes and self.UIChampionDes.open and MazeCache.MazeData.resettime then
		local time = g_getTimeLoadString(MazeCache.MazeData.resettime)
		self.UIMazeDes:setString(self.UIMazeDes.s_Des..time)
	end
end

function UIAdventure:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLANEWAR_GET_AWARD_RESP then
		self:drawUI()
	elseif msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		if reader.returncode == 0 and self.isOpenMAZE then
			self.isOpenMAZE = false
			if g_manager:find("UIDuelKingdom") then
				return
			end
			if #MazeCache.MazeData.herolist <= 0 then
				g_openDlgWithName("UIMazeLine")
			else
				g_openDlgWithName("UIMaze", DlgManager._ui)
			end
			-- self:showReddot()
		end
	end
end

function UIAdventure:getReward()
	local last_award_time = PlanewarCache.last_award_time or 0
	local data = os.date("*t",last_award_time)
	data.hour = 24
	data.min = 0
	data.sec = 0
	local nextTime = os.time(data)
	if not PlanewarCache.last_award_time or PlanewarCache.last_award_time == 0 or g_server_time >= nextTime then
		NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_GET_AWARD_REQ)
	end
	self:drawUI()
end

function UIAdventure:getResetTime()
	local data = os.date("*t",g_server_time)
	data.hour = 24
	data.min = 0
	data.sec = 0
	local newS = os.time(data)
	local leavetime = newS - g_server_time
	return g_getLeaveTimeH(leavetime)
end

function UIAdventure:tranItemTouch(sender)
	-- if sender.data.s_OpenUI == "UIChampion" then
	-- 	g_showTipsById(3891)
	-- 	return 
	-- end
	if sender.open == true then
		if sender.data.s_OpenUI == "UIReverse" and FightCache.battleData[GameConst.FIGHT_TYPE_6002] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_6002) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_6002,line_type = 10})
			return
		end
		if sender.data.s_OpenUI == "UIMazeLine" and FightCache.battleData[GameConst.FIGHT_TYPE_9000] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_9000) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_9000,line_type = 1})
			return
		end
		if sender.data.s_OpenUI == "UIMazeLine" and g_player.lv >= sender.data.OpenLv then
			self.isOpenMAZE = true
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
			return
		else
			g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
			return
		end
	-- end

	-- if sender.data.OpenLv <= g_player.lv then
		if FightCache.battleData[GameConst.FIGHT_TYPE_3000] and sender.data.s_OpenUI == "UIAdventureDaily" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3000) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_3000,line_type = 1})
			return
		end
		if FightCache.battleData[GameConst.FIGHT_TYPE_3002] and sender.data.s_OpenUI == "UIChampion" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3002) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 29,_type = GameConst.FIGHT_TYPE_3002,back = true})
			return
		end	
		if FightCache.battleData[GameConst.FIGHT_TYPE_3001] and sender.data.s_OpenUI == "UIAdventureTrial" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3001) then
				return
			end
			local ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_3001, 
				line_type = 5,
				leasehero = AdventureCache.leasehero
			})
			return
		end	
		if FightCache.battleData[GameConst.FIGHT_TYPE_3003] and sender.data.s_OpenUI == "UITemple" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3003) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 1,
				_type = GameConst.FIGHT_TYPE_3003
			})
			return
		end	

		if not AdventureCache.lineupHaveAliveHeros() then
			GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')
		end
		if GameUserDefault.getString('adv_chooseskill'..g_player.id) == 'true' then
			AdventureCache.trialSkill.advnoticetime = nil
			AdventureCache.setTrialSkills()
			g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = true, openline = true})
			return 
		end
		if g_manager:find("UIAdventureDaily") then
			g_closeDlgWithName("UIAdventureDaily")
		end
		g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
	else
		-- g_openTips(string.format(g_getStrById(7), sender.data.OpenLv))
		g_openTips(sender.data.s_Open)
		return
	end
end

function UIAdventure:onExit()
	if g_manager:find("UIWeakGuide") then
		g_closeDlgWithName("UIWeakGuide")
	end
end

function UIAdventure:updateItem(item)
	local icon = G_ItemAll:icon({configid = item.data})
	-- icon:setScale(0.63)
	item:addChild(icon)
	g_showItemTips(item,{configid = item.data})
end

return UIAdventure