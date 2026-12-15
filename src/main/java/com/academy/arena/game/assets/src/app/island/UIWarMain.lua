local UIWarMain = class('UIWarMain', UIBase)
 
function UIWarMain:onInit()
	self.csbPath = 'res/ccs/UIWarMain.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_left, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_right, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_mop, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Panel_reward_touch, handler(self, self.touchHandler))
	
	self:selectStage(self._args.stage)
	self.nodes.ListView_reward.initpos = cc.p(self.nodes.ListView_reward:getPosition())
	self.nodes.Image_reward_bg.initpos = cc.p(self.nodes.Image_reward_bg:getPosition())
	self:holeMoveRepeat()
	
end

function UIWarMain:selectStage(stage)
	dump(stage)
	self.level = nil
	self.stage = stage
	self.nodes.Text_chapter:setString(g_tab('TAB_TreasureStage', self.stage, 's_Name'))
	local preAtkhold
	local holdAtkdone
	for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
		if v.Stage == self.stage then
			local hold = g_seekWidgetByName(self.nodes.Panel_forts, 'Panel_forts_'..v.Level)
			local Image_line = g_seekWidgetByName(hold, 'Image_line')
			local Image_forts = g_seekWidgetByName(hold, 'Image_forts')
			local Text_num = g_seekWidgetByName(hold, 'Text_num')
			if v.Boss == 0 then
				Text_num:setString(v.s_Name)
			end
			hold.data = nil
			hold.Level = v
			if TreasureCache.mapdata[self.stage] then
				for j,k in ipairs(TreasureCache.mapdata[self.stage].holdlist) do
					if k.level == v.Level then
						hold.data = k
						break
					end
				end
			end
			dump(hold.data)
			if not hold.data then
				hold:setVisible(false)
				if not preAtkhold then
					preAtkhold = hold
					hold:setVisible(true)
				end
				for j=1,3 do
					g_seekWidgetByName(hold, 'Image_star_light_'..j):hide()
				end
			else
				for j=1,3 do
					if j <= #hold.data.startype then
						g_seekWidgetByName(hold, 'Image_star_light_'..j):show()
					else
						g_seekWidgetByName(hold, 'Image_star_light_'..j):hide()
					end
				end
				holdAtkdone = hold
				hold:setVisible(true)
			end
			self:addTouchEventListenerWithType(hold, handler(self, self.selectLevel))
		end
	end
	if preAtkhold then
		self:selectLevel(preAtkhold)
	else
		self:selectLevel(holdAtkdone)
	end
	self:drawStarBox()
	self:setFightCount()
	self:setPagebtnState()
	g_loadTextureByCode(self.nodes.Image_map_bg, 'res/icon/'..g_tab('TAB_TreasureStage', self.stage, 'Background')..'.png',self)
end

function UIWarMain:selectLevel(hold)
	if self.level == hold.Level.Level then
		if hold.data then
			if #hold.data.startype == 3 then 
				g_showTipsById(2533)
			else
				self:touchHandler(self.nodes.Button_challenge)
			end
		else
			self:touchHandler(self.nodes.Button_challenge)
		end
	else
		self.level = hold.Level.Level
		self.holddata = hold.data
		g_seekWidgetByName(self.nodes.Panel_inform, 'Text_level'):setString(string.format(g_getStrById(614), self.level))
		g_seekWidgetByName(self.nodes.Panel_inform, 'Text_fight'):setString(g_getStrById(472)..hold.Level.recommend)
		for i=1,math.max(#hold.Level.u_StarType, 3) do
			local Image_star_dark = g_seekWidgetByName(self.nodes.Panel_inform, 'Image_star_dark_'..i):show()
			local Text_condition = g_seekWidgetByName(self.nodes.Panel_inform, 'Text_condition_'..i)
			if i <= #hold.Level.u_StarType then
				local PurTask = g_tab('TAB_PurgatoryTask', hold.Level.u_StarType[i])
				Text_condition:setString(string.format(PurTask.s_Describe, PurTask.Progress))
				if hold.data and table.indexOf(hold.data.startype, hold.Level.u_StarType[i]) then
					Image_star_dark:hide()
				end
			else
				Text_condition:setString('')
			end
		end
		g_loadTextureByCode(self.nodes.Image_character, 'res/icon/UIWarMain/warmain_'..hold.Level.LevelPicture..'.png',self)
		local ListView_first = g_seekWidgetByName(self.nodes.Panel_inform, 'ListView_first')
		local Button_mop = g_seekWidgetByName(self.nodes.Panel_inform, 'Button_mop'):hide()
		local Button_challenge = g_seekWidgetByName(self.nodes.Panel_inform, 'Button_challenge'):hide()
		ListView_first:removeAllChildren()
		if hold.data then
			if #hold.data.startype == 3 then
				Button_mop:show() 
			else
				Button_challenge:show()
			end
			for i,v in ipairs(g_getRewardByDropId(hold.Level.ResDrop)) do
				local Panel_item = self.nodes.Panel_item:clone()
				Panel_item:addChild(G_ItemAll:icon(v))
				g_showItemTips(Panel_item, v)
				ListView_first:pushBackCustomItem(Panel_item)
			end
			self.nodes.Text_first:setString(g_getStrById(534))
		else
			for i,v in ipairs(g_getRewardByDropId(hold.Level.FirstDrop)) do
				local Panel_item = self.nodes.Panel_item:clone()
				Panel_item:addChild(G_ItemAll:icon(v))
				g_showItemTips(Panel_item, v)
				ListView_first:pushBackCustomItem(Panel_item)
			end
			self.nodes.Text_first:setString(g_getStrById(1738))
			Button_challenge:show()
		end
		for i,v in ipairs(self.nodes.Panel_forts:getChildren()) do
			if i == self.level then
				g_seekWidgetByName(v, 'Image_arrow'):show()
			else
				g_seekWidgetByName(v, 'Image_arrow'):hide()
			end 
		end
	end
end

function UIWarMain:drawStarBox()
	local totolStar = 0
	local boxstatus = 0
	if TreasureCache.mapdata[self.stage] then
		totolStar = TreasureCache.mapdata[self.stage].starnum
		boxstatus = TreasureCache.mapdata[self.stage].boxstatus
	end
	local u_StarPrice = g_tab('TAB_TreasureStage', self.stage, 'u_StarPrice')
	for i,v in ipairs(u_StarPrice) do
		local Panel_box = g_seekWidgetByName(self.nodes.Panel_box, 'Panel_box_'..i)
		local Image_box = g_seekWidgetByName(Panel_box, 'Image_box')
		local Text_num = g_seekWidgetByName(Panel_box, 'Text_num')
		local Panel_effect = g_seekWidgetByName(Panel_box, 'Panel_effect')
		Panel_effect:removeAllChildren()
		Panel_effect.pos = i
		Panel_effect.onreward = nil
		if g_isFinishByIndex(boxstatus, i) then
			Image_box:show()
			g_loadTextureByCode(Image_box, 'res/icon/Box/box_open_'..i..'.png',self)
		else
			if totolStar >= v[1] then
				Image_box:hide()
				local GameEffect = GameEffect.createEffect(self,4, 94, nil, nil, false, true)
				GameEffect:addTo(Panel_effect)
				GameEffect:setPosition(cc.p(Panel_effect:getContentSize().width / 2, Panel_effect:getContentSize().height / 2))
				GameEffect:setAnimation(0,"box_"..i,true)
				GameEffect:setScale(0.6)
				Panel_effect.onreward = true
			else
				Image_box:show()
				g_loadTextureByCode(Image_box, 'res/icon/Box/box_'..i..'.png',self)
			end
		end
		self:addTouchEventListenerWithType(Panel_effect, handler(self, self.onGetRewards))
		Text_num:setString(v[1])
		Panel_box:setPosition(cc.p(self.nodes.Image_reward:getContentSize().width * u_StarPrice[i][1] / u_StarPrice[#u_StarPrice][1] - Panel_box:getContentSize().width / 2, -20))
	end
	self.nodes.Panel_inform_reward:hide()
	self.nodes.Text_star_num:setString(string.format(g_getStrById(1218), totolStar, u_StarPrice[#u_StarPrice][1]))
	self.nodes.LoadingBar_5:setPercent(totolStar/u_StarPrice[#u_StarPrice][1]*100)
end

function UIWarMain:holeMoveRepeat()
	for i,v in ipairs(self.nodes.Panel_forts:getChildren()) do
		local MoveBy = cc.MoveBy:create(0.6, cc.p(0,-7))
		local CallFunc = cc.CallFunc:create(function ()
			local RepeatForever = cc.RepeatForever:create(
				cc.Sequence:create(
					cc.MoveBy:create(1.2, cc.p(0,14)),
					cc.MoveBy:create(1.2, cc.p(0,-14))
				)
			)
			g_seekWidgetByName(v, 'Panel_forts'):runAction(RepeatForever)
		end)
		g_seekWidgetByName(v, 'Panel_forts'):runAction(cc.Sequence:create(MoveBy, CallFunc))
	end
end

function UIWarMain:onGetRewards(sender)
	if sender.onreward then
		local reader = treasure_pb.MSG_TREASURE_GETBOXREWARD_REQ()
		reader.stage = self.stage
		reader.pos = sender.pos
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_GETBOXREWARD_REQ, reader)
	else
		self.nodes.Panel_inform_reward:show()
		self.nodes.ListView_reward:removeAllChildren()
		local dropdatas = g_getRewardByDropId(g_tab('TAB_TreasureStage', self.stage, 'u_StarPrice')[sender.pos][2])
		for i,v in ipairs(dropdatas) do
			local Panel_reward_item = self.nodes.Panel_reward_item:clone()
			local Panel_item = g_seekWidgetByName(Panel_reward_item, 'Panel_item')
			Panel_item:addChild(G_ItemAll:icon(v))
			g_showItemTips(Panel_item, v)
			local Text_item_name = g_seekWidgetByName(Panel_reward_item, 'Text_item_name')
			Text_item_name:setString(g_tab("TAB_Item", v.configid, 's_Name'))
			g_setLabelScale(Text_item_name)
			self.nodes.ListView_reward:pushBackCustomItem(Panel_reward_item)
		end
		self.nodes.Image_reward_bg:setContentSize(#dropdatas * self.nodes.Panel_reward_item:getContentSize().width + (#dropdatas - 1) * self.nodes.ListView_reward:getItemsMargin() + 6, self.nodes.Image_reward_bg:getContentSize().height)
		self.nodes.Image_reward_bg:setPositionX(self.nodes.Image_reward_bg.initpos.x + (sender.pos - 1) * 60)
		self.nodes.ListView_reward:setPositionX(self.nodes.ListView_reward.initpos.x + (sender.pos - 1) * 60)
	end
end

function UIWarMain:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_GETBOXREWARD_RESP and reader.returncode == 0 then
		g_award(reader)
		self:drawStarBox()
		-- self:showReddot()
	elseif msgid == msg_pb.MSGID_TREASURE_AUTO_RESP and reader.returncode == 0 then
		g_award(reader)
		self:setFightCount()
	elseif msgid == msg_pb.MSGID_TREASURE_BUY_RESP and reader.returncode == 0 then
		self:setFightCount()
	elseif msgid == msg_pb.MSGID_TREASURE_INFO_RESP and reader.returncode == 0 then
		self:setFightCount()
		if self.changenext then
			self.changenext = nil
			if TreasureCache.tolstar >= g_tab('TAB_TreasureStage', #TreasureCache.maplist, 'Progress') then
				self:selectStage(#TreasureCache.maplist)
			else
				self:selectStage(self.stage)
			end
		else
			self:selectStage(self.stage)
		end
		-- self:showReddot()
	elseif msgid == msg_pb.MSGID_TREASURE_CHALLENGE_RESP and reader.returncode == 0 then
		if reader.level == 10 and reader.datalist[#reader.datalist].returncode == 1 then
			self.changenext = true
		end
	end
end

function UIWarMain:setFightCount()
	self.nodes.Text_num:setString(TreasureCache.buycount)
	self.nodes.Text_item_num:setString(string.format(g_getStrById(1218), TreasureCache.count, g_getVipCount(90022)))
end

function UIWarMain:setPagebtnState()
	if self.stage == 1 then
		self.nodes.Button_left:hide()
	else
		self.nodes.Button_left:show()
	end
	if self.stage == #TreasureCache.maplist then
		self.nodes.Button_right:hide()
	else
		if self.stage < #g_tabSrc('TAB_TreasureStage') and TreasureCache.tolstar >= g_tab('TAB_TreasureStage', self.stage + 1, 'Progress') then
			self.nodes.Button_right:show()
		else
			self.nodes.Button_right:hide()
		end
	end
end

function UIWarMain:touchHandler(sender)
	if sender == self.nodes.Button_left then
		if self.stage > 1 then
			self:selectStage(self.stage - 1)
		end
	elseif sender == self.nodes.Button_right then
		if self.stage < #TreasureCache.maplist then
			self:selectStage(self.stage + 1)
		end
	elseif sender == self.nodes.Button_details then
		g_openDlgWithName("UIRule",nil,{72}) 
	elseif sender == self.nodes.Button_back then
		self:close()
	elseif sender == self.nodes.Panel_reward_touch then
		self.nodes.Panel_inform_reward:hide()
	elseif sender == self.nodes.Button_mop then
		if TreasureCache.count > 0 then
			local reader = treasure_pb.MSG_TREASURE_AUTO_REQ()
			reader.stage = self.stage
			reader.level = self.level
			NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_AUTO_REQ, reader)
		elseif TreasureCache.buycount > 0 then
			local vipcount = g_getVipCount(90022)
			local leftcount = vipcount - TreasureCache.buycount
			local u_Price = g_tab("TAB_PurchaseTimes",16,"u_Price")
			local cost = u_Price[leftcount + 1] or u_Price[#u_Price]
			g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2780), 8002, cost, 1) , function( ... )
				local reader = treasure_pb.MSG_TREASURE_AUTO_REQ()
				reader.stage = self.stage
				reader.level = self.level
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_BUY_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_AUTO_REQ, reader)
			end, nil, 1)
		else
			g_showTipsById(1731)
		end
		
	elseif sender == self.nodes.Button_challenge then
		if not TreasureCache.mapdata[self.stage] then
			g_showTipsById(2772)
		else
			local thefirst = false
			if self.holddata and #self.holddata.startype == 0 then
				thefirst = false
			end
			if TreasureCache.count > 0 then
				g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_12000,line_type = 14,stage = self.stage,level = self.level,thefirst = thefirst})
			elseif TreasureCache.buycount > 0 then
				local vipcount = g_getVipCount(90022)
				local leftcount = vipcount - TreasureCache.buycount
				local u_Price = g_tab("TAB_PurchaseTimes",16,"u_Price")
				local cost = u_Price[leftcount + 1] or u_Price[#u_Price]
				g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2032), 8002, cost, 1) , function( ... )
					NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_BUY_REQ)
					g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_12000,line_type = 14,stage = self.stage,level = self.level,thefirst = thefirst})
				end, nil, 1)
			else
				g_showTipsById(1731)
			end
		end

	elseif sender == self.nodes.Button_add then
		if TreasureCache.count >= g_getVipCount(90022) then
			g_showTipsById(1739)
		else
			if TreasureCache.buycount > 0 then
				local vipcount = g_getVipCount(90022)
				local leftcount = vipcount - TreasureCache.buycount
				local u_Price = g_tab("TAB_PurchaseTimes",16,"u_Price")
				local cost = u_Price[leftcount + 1] or u_Price[#u_Price]
				g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(543), 8002, cost, 1) , function( ... )
					NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_BUY_REQ)
				end, nil, 1)
			else
				g_showTipsById(1731)
			end
		end
	end
end

return UIWarMain