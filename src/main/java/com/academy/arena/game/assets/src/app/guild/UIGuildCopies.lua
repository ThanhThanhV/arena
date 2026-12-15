--公会副本
local UIGuildCopies = class("UIGuildCopies", UIBase)

function UIGuildCopies:onInit()
	self.csbPath = 'res/ccs/UIGuildCopies.csb'
	self:createNode()
	
	self.levelid = GuildCache.myGuildData.curLevel
	self.levelid = math.max(1, self.levelid) --加入公会即点
	self.selectLevel = self.levelid
	self.levelcfg = g_tab('TAB_GuildLevel', self.selectLevel)
	self.HeroTypes = {
        "common_28.png",
        "common_29.png",
        "common_30.png",
        "common_31.png"
    }

    self.loglist = nil
    self.award = nil

    g_setDefaultLinetype(4)

	self:initUI()
	self:initLvlist()
	self:lvItemTouch(self.ListView_monster.cells[self.levelid])
end

function UIGuildCopies:initUI()
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.uiTouchHandler))
	self.Panel_touch = g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.uiTouchHandler))
	self.Button_activate = g_seekWidgetByName(self._root, 'Button_activate', handler(self, self.uiTouchHandler))
	self.Button_challenge = g_seekWidgetByName(self._root, 'Button_challenge', handler(self, self.uiTouchHandler))
	self.Button_raiding = g_seekWidgetByName(self._root, 'Button_raiding', handler(self, self.uiTouchHandler))
	self.Button_add_num = g_seekWidgetByName(self._root, 'Button_add_num', handler(self, self.uiTouchHandler))
	self.Button_rewards = g_seekWidgetByName(self._root, 'Button_rewards', handler(self, self.uiTouchHandler))
	self.Button_gather = g_seekWidgetByName(self._root, 'Button_gather', handler(self, self.uiTouchHandler))
	self.Text_look_hurt = g_seekWidgetByName(self._root, 'Text_look_hurt', handler(self, self.uiTouchHandler))
	self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
	
	g_seekWidgetByName(self._root, 'Text_activate')
	g_seekWidgetByName(self._root, 'Text_rewards')
	g_seekWidgetByName(self._root, 'Text_gather')
	g_seekWidgetByName(self._root, 'Text_challenge')
	g_seekWidgetByName(self._root, 'Text_raiding')
	g_seekWidgetByName(self._root, 'Text_last_buy_des')
	g_seekWidgetByName(self._root, 'Text_buy_num_des')
	g_seekWidgetByName(self._root, 'Text_hurt_reward')
	g_seekWidgetByName(self._root, 'Text_kill_reward')
	g_seekWidgetByName(self._root, 'Text_notice')
	g_seekWidgetByName(self._root, 'Text_hurt_rank_des') 

	self.ListView_monster = g_seekWidgetByName(self._root, 'ListView_monster') --boss列表
	self.Panel_monster = g_seekWidgetByName(self._root, 'Panel_monster')
	self.Text_buff_des = g_seekWidgetByName(self._root, 'Text_buff_des')
	self.Text_end_time = g_seekWidgetByName(self._root, 'Text_end_time')

	self.Text_chapter = g_seekWidgetByName(self._root, 'Text_chapter') --当前boss详情
	self.Text_69 = g_seekWidgetByName(self._root, 'Text_69')
	self.Image_type = g_seekWidgetByName(self._root, 'Image_type')
	self.Image_kill_over = g_seekWidgetByName(self._root, 'Image_kill_over')
	self.LoadingBar_hp = g_seekWidgetByName(self._root, 'LoadingBar_hp')
	self.LoadingBar_hp_action = g_seekWidgetByName(self._root, 'LoadingBar_hp_action')
	self.Panel_hero = g_seekWidgetByName(self._root, 'Panel_hero')
	
	self.ListView_hurt_rank = g_seekWidgetByName(self._root, 'ListView_hurt_rank') --伤害排行
	self.Panel_player_hurt = g_seekWidgetByName(self._root, 'Panel_player_hurt')
	self.Text_no = g_seekWidgetByName(self._root, 'Text_no')
	
	self.ListView_hurt_reward = g_seekWidgetByName(self._root, 'ListView_hurt_reward') --当前奖励
	self.ListView_kill_reward = g_seekWidgetByName(self._root, 'ListView_kill_reward')
	self.Panel_item = g_seekWidgetByName(self._root, 'Panel_item')
	self.Text_last_buy_num = g_seekWidgetByName(self._root, 'Text_last_buy_num')
	self.Text_buy_num = g_seekWidgetByName(self._root, 'Text_buy_num')
end

function UIGuildCopies:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{2})
end

function UIGuildCopies:initLvlist(sender)
	local tab = g_tabSrc('TAB_GuildLevel')
	self:stopAllActions()
	self.ListView_monster:removeAllChildren()
	self.ListView_monster.cells = {}
	for i,v in ipairs(tab) do
		local Panel_monster = self.Panel_monster:clone()
		Panel_monster.index = i
		Panel_monster.data = v
		table.insert(self.ListView_monster.cells, Panel_monster)
		self:updateLvitem(Panel_monster)
		self.ListView_monster:addChild(Panel_monster)
	end
	local percent = math.min(self.levelid - 1, (#tab - 5)) * 100 / (#tab - 5)
	self.ListView_monster:jumpToPercentHorizontal(percent)
end

function UIGuildCopies:updateLvitem(item)
	local Image_over = g_seekWidgetByName(item, 'Image_over')
	local Image_lock = g_seekWidgetByName(item, 'Image_lock')
	local Text_monster_chapter = g_seekWidgetByName(item, 'Text_monster_chapter')
	local Image_select = g_seekWidgetByName(item, 'Image_select')
	local Image_monster_hero = g_seekWidgetByName(item, 'Image_monster_hero')

	if item.index < self.levelid then
		Image_over:show()
		Image_lock:hide()
		g_disGray(Image_monster_hero)
	elseif item.index == self.levelid then
		Image_over:hide()
		Image_lock:hide()
		g_disGray(Image_monster_hero)
	else 
		Image_over:hide()
		Image_lock:show()
		g_gray(Image_monster_hero)
	end
	Image_select:hide()
	Text_monster_chapter:setString(item.data.s_Name)
	g_loadTextureByCode(Image_monster_hero,"res/icon/HeroHead/herohead_"..g_tab('TAB_Monster', item.data.u_Monster[1][1], 'Icon')..".png",self)
	self:addTouchEventListenerWithType(item, handler(self, self.lvItemTouch))
end

function UIGuildCopies:lvItemTouch(sender)
	if sender.index <= self.levelid then
		self.selectLevel = sender.index
		self.levelcfg = g_tab('TAB_GuildLevel', self.selectLevel)

		local reader = faction_pb.MSG_FACTION_LEVEL_LIST_REQ() 
		reader.levelid:append(self.selectLevel)
	    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ,reader)

	    for i,item in ipairs(self.ListView_monster.cells) do
	    	if sender.index == item.index then
	    		g_seekWidgetByName(item, 'Image_select'):show()
	    	else
	    		g_seekWidgetByName(item, 'Image_select'):hide()
	    	end
	    end
	else
		g_showTipsById(1031)
	end
end

function UIGuildCopies:midnightRefresh()
	local reader = faction_pb.MSG_FACTION_LEVEL_LIST_REQ() 
	reader.levelid:append(self.selectLevel)
    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ,reader)
end

function UIGuildCopies:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTION_LEVEL_LIST_RESP and reader.returncode == 0 then --请求副本进度
		self.levelListResp = reader
		self:updateLvinfo(self.levelListResp.level[1])
		-- self:lvItemTouch({index = self.selectLevel})
		if self.levelListResp.addcount < g_tab('TAB_GlobleValue', 10016, 'Value') then
			self.Button_activate:setBright(true)
		else
			self.Button_activate:setBright(false)
		end

	elseif msgid == msg_pb.MSGID_FACTION_BUY_LEVEL_RESP and reader.returncode == 0 then --购买次数
		self.levelListResp.count = reader.count
		self.levelListResp.buycount = reader.buycount
		self.Text_last_buy_num:setString(self.levelListResp.buycount)
		self.Text_buy_num:setString(self.levelListResp.count)
		-- self:showReddot()

	elseif msgid == msg_pb.MSGID_FACTION_LEVELAUTO_RESP and reader.returncode == 0 then --扫荡
		g_openDlgWithName("UIGuildCopiesEnd", nil, {sweepHurt = reader.sumhurt, award = reader.award, leveleid = self.autolevel})
		g_openTips(string.format(g_getStrById(1180), g_tab('TAB_GuildLevel', self.autolevel, 's_Name')))
		self.levelListResp.count = self.levelListResp.count - 1
		-- self:showReddot()

	elseif msgid == msg_pb.MSGID_FACTION_LEVEL_BUY_RESP and reader.returncode == 0 then --会长副会长购买加成
		self.levelListResp.addcount = reader.addcount
		self.levelListResp.endtime = reader.endtime
		self.Text_buff_des:setString(string.format(g_getStrById(520), (self.levelListResp.addcount * g_tab('TAB_ExtraAttributes', 2, 'u_AddAtt')[1][2]) / 100) .. '%')
		if self.levelListResp.addcount < g_tab('TAB_GlobleValue', 10016, 'Value') then
			self.Button_activate:setBright(true)
		else
			self.Button_activate:setBright(false)
		end
		self:showReddot()

	elseif msgid == msg_pb.MSGID_FACTION_LEVEL_UPDATE_RESP and reader.returncode == 0 then --更新帮会副本
		if self.levelListResp then --成员挑战刷新
			self.levelListResp.curhp = reader.curhp
			self.levelListResp.maxhp = reader.maxhp
			self.levelid = reader.levelid
			self.levelListResp.level[1] = reader.curlevel
			self.Text_buy_num:setString(self.levelListResp.count)
			
			for i,item in ipairs(self.ListView_monster.cells) do
		    	self:updateLvitem(item)
		    end
			self:lvItemTouch({index = reader.levelid})
			local len = #self.ListView_monster.cells
			local percent = math.min(self.levelid - 1, (len - 5)) * 100 / (len - 5)
			self.ListView_monster:jumpToPercentHorizontal(percent)
			-- self:showReddot()
		end
	end
end

function UIGuildCopies:updateLvinfo(level)
	self.Text_buff_des:setString(string.format(g_getStrById(520), (self.levelListResp.addcount * g_tab('TAB_ExtraAttributes', 2, 'u_AddAtt')[1][2]) / 100) .. '%')
	self.Text_chapter:setString(self.levelcfg.s_Name)

	if self.selectLevel < self.levelid then
		self.Image_kill_over:show()
		g_gray(self.Button_raiding)
		g_gray(self.Button_challenge)
	elseif self.selectLevel == self.levelid then
		self.Image_kill_over:hide()
		g_gray(self.Button_raiding)
		if self.levelListResp.hurt > 0 then
			g_disGray(self.Button_raiding)
		end
		g_disGray(self.Button_challenge)
	else
		self.Image_kill_over:hide()
		g_gray(self.Button_raiding)
		g_gray(self.Button_challenge)
	end
	self.Image_type:loadTexture(self.HeroTypes[g_tab("TAB_Hero", self.levelcfg.u_HeroId[1], 'HeroType')],1)
	self.Panel_hero:removeAllChildren()
	local effect = GameEffect.createEffect(self,0, g_tab('TAB_Monster', self.levelcfg.u_Monster[1][1], 'RoleShapesID'), nil, nil, false, true)
	effect:setScale(0.5)
	effect:setPosition(cc.p(self.Panel_hero:getContentSize().width / 2, 0))
	effect:setAnimation(0,"holdon",true)
	effect:addTo(self.Panel_hero)
	self.nodes.Text_boss_name:setString(g_tab("TAB_Hero", self.levelcfg.u_HeroId[1], 's_Name'))


	local dropdatas = {}
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if self.levelcfg.u_Drop[1] == v.DropID then
			table.insert(dropdatas, v)
		end
	end
	self.ListView_hurt_reward:removeAllChildren()
	for i,v in ipairs(dropdatas) do
		local atkItem = self.Panel_item:clone()
		atkItem:addChild(G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}}))
		g_showItemTips(atkItem, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
		self.ListView_hurt_reward:addChild(atkItem)
	end
	local dropdatas = {}
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if self.levelcfg.u_Drop[2] == v.DropID then
			table.insert(dropdatas, v)
		end
	end
	self.ListView_kill_reward:removeAllChildren()
	for i,v in ipairs(dropdatas) do
		local atkItem = self.Panel_item:clone()
		atkItem:addChild(G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}}))
		g_showItemTips(atkItem, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
		self.ListView_kill_reward:addChild(atkItem)
	end
	self.Text_last_buy_num:setString(self.levelListResp.buycount)
	self.Text_buy_num:setString(self.levelListResp.count)

	local percent = 0
	if self.selectLevel < self.levelid then
		percent = 0
	elseif self.selectLevel == self.levelid then
		percent = math.ceil(self.levelListResp.curhp / self.levelListResp.maxhp * 100)
	else
		percent = 100
	end
	if percent == 0 then
		self.Image_kill_over:show()
	end
	self.percent = percent
	self.LoadingBar_hp:setPercent(percent)
	self.Text_69:setString(percent..'%')

	if level.loglist ~= nil and #level.loglist > 0 then
		self.Text_no:hide()
		table.sort(level.loglist, function(a, b) 
			return a.hurtsum > b.hurtsum
		end)
		local ranks = {}
		for i=1,3 do
			if #level.loglist >= i then
				table.insert(ranks, level.loglist[i])
			end
		end
		self:stopAllActions()
		self.nodes.ListView_hurt_rank:removeAllChildren()
		g_createListViewItem(self, self.nodes.ListView_hurt_rank, 1, ranks, self.nodes.Panel_player_hurt, handler(self, self.updateRankItem), #ranks)
	else
		self.Text_no:show()
		self:stopAllActions()
		self.nodes.ListView_hurt_rank:removeAllChildren()
	end
	
end

function UIGuildCopies:update( ... )
	if self.levelListResp ~= nil and self.levelListResp.endtime ~= nil then
		if self.levelListResp.endtime - g_server_time > 0 then
			self.Text_end_time:setString(string.format(g_getStrById(674), g_getTimeLoadString(self.levelListResp.endtime)))
			self.Text_end_time:show()
			-- if 
			-- self.Button_activate:setPositionX(self.Text_end_time:getPositionX() + self.Text_end_time:getContentSize().width + 40)
		else
			self.Text_end_time:hide()
			-- self.Button_activate:setPositionX(self.Text_end_time:getPositionX() + 20)
		end
	end
end

function UIGuildCopies:updateRankItem(item)
	local Image_rank_num = g_seekWidgetByName(item, 'Image_rank_num')
	local Text_player_name = g_seekWidgetByName(item, 'Text_player_name')
	local Text_hurt_num = g_seekWidgetByName(item, 'Text_hurt_num')
	Image_rank_num:loadTexture('number_'..item.index..'.png', 1)
	Text_player_name:setString(g_name_decode(item.data.name))
	Text_hurt_num:setString('['..g_getBigNumString(item.data.hurtsum)..g_getStrById(525)..']')
end

function UIGuildCopies:uiTouchHandler(sender)
	if sender == self.Panel_touch or sender == self.Button_back then
		self:close()
		g_openDlgWithName("UIGuildHall", DlgManager._ui)

	elseif sender == self.Button_activate then --激活
		if self.levelListResp then
			if not self.Button_activate:isBright() then
				return g_showTipsById(1092)
			end
			if self.levelListResp.addcount < g_tab('TAB_GlobleValue', 10016, 'Value') then
				g_openDlgWithName('UISureAgain'):setData(
					string.format(
						g_getStrById(531), 
						8002,
						g_tab('TAB_GlobleValue', 10015, 'Value'), 
						((self.levelListResp.addcount + 1) * g_tab('TAB_ExtraAttributes', 2, 'u_AddAtt')[1][2] / 100) .. '%'
					),  function() 
							NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_BUY_REQ)
						end, nil, 1
				)
			else
				g_showTipsById(1092)
			end
		end

	elseif sender == self.Button_challenge then --挑战
		if self.levelListResp then
			if self.selectLevel == self.levelid then
				if self.levelListResp.count > 0 then
					g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_4000,line_type = 4, leveleid = self.levelid, uifrom = self.__cname, uifromZOrder = DlgManager._view, percent = self.percent})
					self:close()
				else
					if self.levelListResp.buycount > 0 then
						local price = g_tab('TAB_PurchaseTimes', 9, 'u_Price')[1]
						g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(2032), 8002, price, 1), function()
							if self.levelListResp.buycount > 0 then
								if price <= g_player.diamond then
									local reader = faction_pb.MSG_FACTION_BUY_LEVEL_REQ()
									reader.count = 1
								    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BUY_LEVEL_REQ,reader)
								    g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_4000,line_type = 4, leveleid = self.levelid, uifrom = self.__cname, uifromZOrder = DlgManager._view, percent = self.percent})
								    self:close()
								else
									g_openTips(string.format(g_getStrById(312), g_tab('TAB_Item', 8002, 's_Name')))
								end
							else
								g_openTips(g_getStrById(526)..'0')
							end
						end, nil, 1)
					else
						g_showTipsById(2034)
					end
				end
			else
				g_openTips(g_getStrById(98)..g_getStrById(157))
			end
		end

	elseif sender == self.Button_raiding then --扫荡
		if self.levelListResp then
			if self.selectLevel == self.levelid then 
				local log = nil
				for i,v in ipairs(self.levelListResp.level[1].loglist) do
					if v.playerid == g_player.id then
						log = v
					end
				end
				if self.levelListResp.count > 0 then
					if log ~= nil then
						g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(542), self.levelListResp.hurt), function()
							self.autolevel = self.selectLevel
							NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVELAUTO_REQ)
						end, nil, 1)
					else
						g_openTips(g_getStrById(637))
					end
				else
					if self.levelListResp.buycount > 0 then
						if log ~= nil then
							local price = g_tab('TAB_PurchaseTimes', 9, 'u_Price')[1]
							g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(2033), 8002, price, 1, self.levelListResp.hurt), function()
								if self.levelListResp.buycount > 0 then
									if price <= g_player.diamond then
										local reader = faction_pb.MSG_FACTION_BUY_LEVEL_REQ()
										reader.count = 1
									    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BUY_LEVEL_REQ,reader)
									    self.autolevel = self.selectLevel
										NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVELAUTO_REQ)
									else
										g_openTips(string.format(g_getStrById(312), g_tab('TAB_Item', 8002, 's_Name')))
									end
								else
									g_openTips(g_getStrById(526)..'0')
								end
							end, nil, 1)                      
						else                      
							g_openTips(g_getStrById(637))                      
						end                      
					else                      
						g_showTipsById(2034)
					end
				end
			else
				g_showTipsById(386)
			end
		end

	elseif sender == self.Button_add_num then --增加次数
		if self.levelListResp then
			if self.levelListResp.count == 0 then
				if self.levelListResp.buycount > 0 then
					local price = g_tab('TAB_PurchaseTimes', 9, 'u_Price')[1]
					g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(543), 8002, price, 1), function()
						if self.levelListResp.buycount > 0 then
							if price <= g_player.diamond then
								local reader = faction_pb.MSG_FACTION_BUY_LEVEL_REQ()
								reader.count = 1
							    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_BUY_LEVEL_REQ,reader)
					    	else
								g_openTips(string.format(g_getStrById(312), g_tab('TAB_Item', 8002, 's_Name')))
							end
						else
							g_openTips(g_getStrById(526)..'0')
						end
					end, nil, 1)
				else
					g_showTipsById(2034)
				end
			else
				g_showTipsById(541)
			end
		end

	elseif sender == self.Button_rewards then --排行奖励
		g_openDlgWithName('UIGuildCopiesReward', nil, {levelid = self.selectLevel})
		self:close()

	elseif sender == self.Text_look_hurt then --排名详情
		if self.levelListResp then
			if self.levelListResp.level ~= nil and #self.levelListResp.level > 0 then
				g_openDlgWithName('UIGuildCopiesRank', nil, {loglist = self.levelListResp.level[1].loglist})
			else
				g_openDlgWithName('UIGuildCopiesRank', nil, {loglist = nil})
			end
			self:close()
		end

	elseif sender == self.Button_gather then --集结号
		if GuildCache.myGuildData.authority and GuildCache.myGuildData.authority > 1 then
			local gatherTime = tonumber(GameUserDefault.getString('guild_gather_'..g_player.id)) or 0
			if gatherTime + 3600 < g_server_time then
				g_openDlgWithName('UISureAgain'):setData(g_getStrById(530), function() 
					local channel = 3
					-- local context = string.format(g_getStrById(1033), g_player.name)
					local context = "1033:" .. g_player.name
					if GuildCache.myGuildData.authority == 3 then  --3会长 2 副会长
						-- context = string.format(g_getStrById(621), g_player.name)
						context = "621:" .. g_player.name
					end
					g_shareMsg({context = context}, 1, channel, g_player.id)
					g_showTipsById(623)
					GameUserDefault.setString('guild_gather_'..g_player.id, g_server_time)
				end, nil, 1)
			else
				g_showTipsById(2235)
			end
		else
			g_showTipsById(493)
		end
		
	end
end

return UIGuildCopies
