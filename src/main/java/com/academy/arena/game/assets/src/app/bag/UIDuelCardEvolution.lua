local UIDuelCardEvolution = class('UIDuelCardEvolution', UIBase)

function UIDuelCardEvolution:onInit()
	self.csbPath = "res/ccs/UIDuelCardEvolution.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	if self._args.card then --背包升卡
		g_seekWidgetByName(self.nodes.Panel_two, 'Button_change'):hide()
		g_seekWidgetByName(self.nodes.Panel_one, 'Button_change'):hide()
		g_seekWidgetByName(self.nodes.Panel_two, 'Button_evo'):setPositionX(display.width/2 - self.nodes.Panel_two:getPositionX())
		g_seekWidgetByName(self.nodes.Panel_two, 'Text_tips_1'):setPositionX(display.width/2 - self.nodes.Panel_two:getPositionX())
	end
	if g_manager:find("UIMyHeroBag") then
		g_seekWidgetByName(self.nodes.Panel_two, 'Button_evo'):hide()
		self.Button_change = g_seekWidgetByName(self.nodes.Panel_two, 'Button_change')
		self.Button_change:setPositionX(display.width/2 + 20 - (self.Button_change:getContentSize().width / 2))
	end
	self:drawUpView()
end

function UIDuelCardEvolution:drawUpView()
	self.nodes.Panel_one:hide()
	self.nodes.Panel_two:hide()
	self.nodes.Panel_evo:hide()
	self.nodes.Panel_evo_1:hide()
	if self._args.card then 
		self.localdata = g_tab('TAB_DuelCard', self._args.card.configid)
	else --决斗盘升卡
		self.localdata = g_tab('TAB_DuelCard', DueldiskCache.dueldisk.hole[self._args.index])
	end
	dump(self.localdata)
	local nextlvdata = self:getnextLvdata()
	self.uplv = nil
	self.breaklv = nil
	self.alertstr = nil
	if nextlvdata then
		self.nodes.Panel_evo_1:show()
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Panel_after'):show()
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Image_go'):show()
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Text_max'):hide()
		g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UITitle/title_181.png', self)
		for i,panel in ipairs({g_seekWidgetByName(self.nodes.Panel_evo_1, 'Panel_now'), g_seekWidgetByName(self.nodes.Panel_evo_1, 'Panel_after')}) do
			local Panel_item = g_seekWidgetByName(panel, 'Panel_item')
			local Text_card_name = g_seekWidgetByName(panel, 'Text_card_name')
			local Text_tips_1 = g_seekWidgetByName(panel, 'Text_tips_1')
			local Text_des = g_seekWidgetByName(panel, 'Text_des')
			local edata = self.localdata
			if i == 2 then
				edata = nextlvdata
			end
			-- dump(edata)
			Panel_item:addChild(G_ItemAll:icon({configid = edata.Item}))
			local locitem = g_tab("TAB_Item", edata.Item)
			Text_card_name:setString(locitem.s_Name)
			Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",locitem.Quality+1,"s_Color")))
			g_setLabelScale(Text_card_name,true)
			for j,k in ipairs(edata.u_Skill) do
				if k[1] == 1 then
					local locskill = g_tab('TAB_Skill', k[2])
					Text_tips_1:setString(locskill.s_Describe)
					Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
				end
			end
		end
		self.nodes.Panel_two:show()
		self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_two, 'Button_change'), handler(self, self.changecard))
		self.nodes.Text_evo:setString(g_getStrById(3382))
		self.uplv = true
		self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_two, 'Button_evo'), handler(self, self.evolcard))
		self:setupcost(self.localdata.u_StarCost)
		g_seekWidgetByName(self.nodes.Panel_two, 'Text_tips_1'):hide()
	elseif g_player.lv >= g_tab("TAB_GlobleValue", 10293, 'Value') and self:iscanEvo() then
		g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UITitle/title_183.png', self)
		self.nodes.Panel_evo:show()
		local nxtevodata = self:getnextEvodata()
		if nxtevodata then
			g_seekWidgetByName(self.nodes.Panel_evo, 'Panel_after'):show()
			g_seekWidgetByName(self.nodes.Panel_evo, 'Image_go'):show()
			g_seekWidgetByName(self.nodes.Panel_evo, 'Text_max'):hide()
			for i,panel in ipairs({g_seekWidgetByName(self.nodes.Panel_evo, 'Panel_now'), g_seekWidgetByName(self.nodes.Panel_evo, 'Panel_after')}) do
				local Panel_item = g_seekWidgetByName(panel, 'Panel_item')
				local Text_card_name = g_seekWidgetByName(panel, 'Text_card_name')
				local Text_tips_1 = g_seekWidgetByName(panel, 'Text_tips_1')
				local Text_tips_2 = g_seekWidgetByName(panel, 'Text_tips_2')
				local Image_new = g_seekWidgetByName(panel, 'Image_new')
				local Text_des = g_seekWidgetByName(panel, 'Text_des')
				local edata = self.localdata
				print('I', i)
				if i == 2 then
					Image_new:hide()
					edata = nxtevodata
				end
				dump(edata)
				Panel_item:addChild(G_ItemAll:icon({configid = edata.Item}))
				local locitem = g_tab("TAB_Item", edata.Item)
				Text_card_name:setString(locitem.s_Name)
				Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",locitem.Quality+1,"s_Color")))
				g_setLabelScale(Text_card_name,true)
				Text_tips_2:setString(g_getStrById(3377))
				for j,k in ipairs(edata.u_Skill) do
					if k[1] == 1 then
						local locskill = g_tab('TAB_Skill', k[2])
						Text_tips_1:setString(locskill.s_Describe)
						Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
					elseif k[1] == 2 then
						local locskill = g_tab('TAB_Skill', k[2])
						Text_tips_2:setString(locskill.s_Describe)
						Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
						if not self.localdata.u_Skill[2] or self.localdata.u_Skill[2][2] ~= k[2] then
							Image_new:show()
						end
					end
				end
			end
			self.nodes.Panel_two:show()
			self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_two, 'Button_change'), handler(self, self.changecard))
			self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_two, 'Button_evo'), handler(self, self.evolcard))
			self:setupcost(self.localdata.u_EvoCost)
			self.breaklv = true
			self.nodes.Text_evo:setString(g_getStrById(3381))
			dump(self.localdata)
			if nxtevodata.EvoNeedLevel > DueldiskCache.dueldisk.lv then
				self.alertstr = string.format(g_getStrById(3379), nxtevodata.EvoNeedLevel)
				g_seekWidgetByName(self.nodes.Panel_two, 'Text_tips_1'):show()
				g_seekWidgetByName(self.nodes.Panel_two, 'Text_tips_1'):setString(string.format(g_getStrById(3379), nxtevodata.EvoNeedLevel))
			else
				g_seekWidgetByName(self.nodes.Panel_two, 'Text_tips_1'):hide()
			end
		else
			g_seekWidgetByName(self.nodes.Panel_evo, 'Panel_after'):hide()
			g_seekWidgetByName(self.nodes.Panel_evo, 'Image_go'):hide()
			g_seekWidgetByName(self.nodes.Panel_evo, 'Text_max'):show()
			local panel = g_seekWidgetByName(self.nodes.Panel_evo, 'Panel_now')
			local Panel_item = g_seekWidgetByName(panel, 'Panel_item')
			local Text_card_name = g_seekWidgetByName(panel, 'Text_card_name')
			local Text_tips_1 = g_seekWidgetByName(panel, 'Text_tips_1')
			local Text_tips_2 = g_seekWidgetByName(panel, 'Text_tips_2')
			local Text_des = g_seekWidgetByName(panel, 'Text_des')
			local edata = self.localdata
			dump(edata)
			Panel_item:addChild(G_ItemAll:icon({configid = edata.Item}))
			local locitem = g_tab("TAB_Item", edata.Item)
			Text_card_name:setString(locitem.s_Name)
			Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",locitem.Quality+1,"s_Color")))
			g_setLabelScale(Text_card_name,true)
			Text_tips_2:setString(g_getStrById(3377))
			for j,k in ipairs(edata.u_Skill) do
				if k[1] == 1 then
					local locskill = g_tab('TAB_Skill', k[2])
					Text_tips_1:setString(locskill.s_Describe)
					Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
				elseif k[1] == 2 then
					local locskill = g_tab('TAB_Skill', k[2])
					Text_tips_2:setString(locskill.s_Describe)
					Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
				end
			end
			self.nodes.Panel_one:show()
			self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_one, 'Button_change'), handler(self, self.changecard))
		end
	else
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Panel_after'):hide()
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Image_go'):hide()
		g_seekWidgetByName(self.nodes.Panel_evo_1, 'Text_max'):show()
		g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UITitle/title_181.png', self)
		self.nodes.Panel_evo_1:show()
		local panel = g_seekWidgetByName(self.nodes.Panel_evo_1, 'Panel_now')
		local Panel_item = g_seekWidgetByName(panel, 'Panel_item')
		local Text_card_name = g_seekWidgetByName(panel, 'Text_card_name')
		local Text_tips_1 = g_seekWidgetByName(panel, 'Text_tips_1')
		local Text_des = g_seekWidgetByName(panel, 'Text_des')
		local edata = self.localdata
		dump(edata)
		Panel_item:addChild(G_ItemAll:icon({configid = edata.Item}))
		local locitem = g_tab("TAB_Item", edata.Item)
		Text_card_name:setString(locitem.s_Name)
		Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",locitem.Quality+1,"s_Color")))
		g_setLabelScale(Text_card_name,true)
		for j,k in ipairs(edata.u_Skill) do
			if k[1] == 1 then
				local locskill = g_tab('TAB_Skill', k[2])
				Text_tips_1:setString(locskill.s_Describe)
				Text_des:setString(locskill.s_Name..'Lv.'..locskill.Level)
			end
		end
		self.nodes.Panel_one:show()
		self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_one, 'Button_change'), handler(self, self.changecard))
	end
end

function UIDuelCardEvolution:setupcost(u_StarCost)
	self.noenoughid = 0
	local getitemnum = function(costid)
		local costitem = g_tab('TAB_Item', costid)
		local netitem = ItemCache.getItemInfoByConfigid(costid)
		if netitem then
			if self._args.card then
				if self._args.card.configid == costitem.CardId then
					if netitem.heroid ~= 0 then
						return netitem.count - 1 - 1  --升级消耗本体 且叠加卡片本身已镶嵌
					else
						return netitem.count - 1
					end
				else
					if costitem.ButtonType == 5 then
						if netitem.heroid ~= 0 then
							return netitem.count - 1
						else
							return netitem.count
						end
					else
						return netitem.count
					end
				end
			else
				if costitem.ButtonType == 5 then
					if netitem.heroid ~= 0 then
						return netitem.count - 1
					else
						return netitem.count
					end
				else
					return netitem.count
				end
			end
		end
		return 0
	end
	for i,v in ipairs(u_StarCost) do
		local Panel_card = g_seekWidgetByName(self.nodes.Panel_two, 'Panel_card_'..i)
		Panel_card:addChild(G_ItemAll:icon({configid = v[1]}))
		g_showItemTips(Panel_card, {configid = v[1]})
		local Image_cost = g_seekWidgetByName(self.nodes.Panel_two, 'Image_cost_'..i)
		local Text_num = g_seekWidgetByName(Image_cost, 'Text_num')
		Text_num:setString(string.format(g_getStrById(1264), g_getBigNumString(getitemnum(v[1])), g_getBigNumString(v[2])))
		Text_num:setColor(cc.c3b(0,255,5))
		if getitemnum(v[1]) < v[2] then
			Text_num:setColor(g_convertColor('#FF221D'))
			self.noenoughid = v[1]
		end
		local Text_card_name = g_seekWidgetByName(self.nodes.Panel_two, 'Text_card_name_'..i)
		local locitem = g_tab("TAB_Item", v[1])
		Text_card_name:setString(locitem.s_Name)
		g_setLabelScale(Text_card_name,true)
		Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",locitem.Quality+1,"s_Color")))
	end
end

function UIDuelCardEvolution:evolcard(sender)
	if self.alertstr then
		return g_openTips(self.alertstr)
	end
	if self.noenoughid > 0 then
		g_showItemNotEnough(self.noenoughid)
	else
		local opid = 0
		if self._args.card then
			local reader = card_pb.MSG_CARD_UP_STAR_REQ()
			reader.id = self._args.card.configid
			opid = self._args.card.configid
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_UP_STAR_REQ, reader)
		else
			local reader = card_pb.MSG_CARD_UP_STAR_REQ()
			reader.id = DueldiskCache.dueldisk.hole[self._args.index]
			opid = DueldiskCache.dueldisk.hole[self._args.index]
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_UP_STAR_REQ, reader)
		end
		local synccard
		for i,v in ipairs(g_player.lineups) do
			if v[1].cards then
				for j,k in ipairs(v[1].cards) do
					if k == opid then
						synccard = true
					end
				end
			end
		end
		if synccard then
			print('刷新镶嵌卡片')
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
		end
	end
end

function UIDuelCardEvolution:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_CARD_UP_STAR_RESP and reader.returncode == 0 then
		print('升级 reader.itemid', reader.itemid)
		g_openDlgWithName('UIDuelCardUpSuc', nil, {itemid = reader.itemid, uplv = self.uplv, breaklv = self.breaklv})
		if self._args.card then
			self._args.card = {configid = g_tab('TAB_Item', reader.itemid, 'CardId')}
		end
	elseif msgid == msg_pb.MSGID_DUELDISK_LIST_RESP and reader.returncode == 0 then
		self:drawUpView()
	end
end

function UIDuelCardEvolution:changecard(sender)
	g_openDlgWithName('UIDuelCardChoose', nil, {index = self._args.index})
	self:close()
end

function UIDuelCardEvolution:getnextLvdata()
	for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
		if v.Type == self.localdata.Type and v.Star > self.localdata.Star then
			return v
		end
	end
end

function UIDuelCardEvolution:getnextEvodata()
	for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
		if v.Type == self.localdata.Type and v.EvoLevel > self.localdata.EvoLevel then
			return v
		end
	end
end

function UIDuelCardEvolution:iscanEvo()
	for i,v in ipairs(g_tabSrc("TAB_DuelCard")) do
		if v.Type == self.localdata.Type and v.EvoLevel > 0 then
			return true
		end
	end
end

return UIDuelCardEvolution

