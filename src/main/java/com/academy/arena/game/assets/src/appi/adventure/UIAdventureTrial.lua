local UIAdventureTrial = class('UIAdventureTrial', UIBase)

function UIAdventureTrial:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrial.csb'
	self:createNode()

	if AdventureCache.openData.ctype == 0 then 
		self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getTypchapterData(1)	
	else
		self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getCurchapterData()	
	end

	self:initUI()

	self.Image_hero_type = g_seekWidgetByName(self._root, 'Image_hero_type')

	local ctype, curchapterid, maxchapterid, over, initchapterid = AdventureCache.getTypchapterData(1)	
	-- if maxchapterid < 200 then
		self.Button_colligate:hide()
		self.Button_type:hide()
		self.Button_notify:hide()
		self.Image_hero_type:hide()
	-- else
	-- 	self.Text_type:setString(g_getStrById(651 + AdventureCache.openData.Types[2]))
	-- end

	if self.ctype == 1 then
		self:uiTouchHandler(self.Button_colligate)
	else
		self:uiTouchHandler(self.Button_type)
	end

	self:drawTrial()
	self:drawPassreward()
	self:drawLeasehero()

	self:addReddot(self.__cname, self.nodes.Button_get, -5, -4, AdventureCache.reddotAdvTrialReward, 1)
	self:addReddot(self.__cname, self.nodes.Button_again, -5, -4, AdventureCache.reddotAdvTrialChallenge, 4)
	self:showReddot()

	self.panel_effects = {self.nodes.Panel_effect_1,self.nodes.Panel_effect_2,self.nodes.Panel_effect_4,self.nodes.Panel_effect_5}
	for i,v in ipairs(self.panel_effects) do
		v:removeAllChildren()
		local effect = GameEffect.createEffect(self,4,92, nil, nil, false, false)
		if i > 2 then
			effect = GameEffect.createEffect(self,4,93, nil, nil, false, false)
		end
	    effect:setPosition(cc.p(v:getContentSize().width / 2,0))
	    effect:setAnimation(0,"animation",true)
	    effect:addTo(v)
	end

	local needset = true
	for i,v in ipairs(g_player.lineups[5][1].heroid) do
		if v > 0 then
			needset = false
			break
		end
	end
	if needset then
		local lineup = g_player.lineups[1][1]
		local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
		readerline.lineuptype = 5
		readerline.index = 0
		readerline.formationid = lineup.formationid
		readerline.weaponid = lineup.weaponid
		readerline.heartenid = lineup.heartenid
		readerline.relieferid = lineup.relieferid
		for i,v in ipairs(lineup.heroid) do
			readerline.heroid:append(v)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
	end

	-- 重置00:00状态
	AdventureCache.openData.midnightRefresh = nil
end

function UIAdventureTrial:initUI()
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
	self.Button_explain = g_seekWidgetByName(self._root, 'Button_explain', handler(self, self.uiTouchHandler))

	g_seekWidgetByName(self._root, 'Text_colligate')	
	self.Button_colligate = g_seekWidgetByName(self._root, 'Button_colligate', handler(self, self.uiTouchHandler))
	self.Text_type = g_seekWidgetByName(self._root, 'Text_type')
	self.Button_type = g_seekWidgetByName(self._root, 'Button_type', handler(self, self.uiTouchHandler))
	g_seekWidgetByName(self._root, 'Text_notify')	
	self.Button_notify = g_seekWidgetByName(self._root, 'Button_notify', handler(self, self.uiTouchHandler))

	g_seekWidgetByName(self._root, 'Text_records_des_1')
	self.Text_records_num = g_seekWidgetByName(self._root, 'Text_records_num')
	g_seekWidgetByName(self._root, 'Text_records_des_2')

	--闯关排行
	g_seekWidgetByName(self._root, 'Text_level_rank_des')
	self.Panel_level_rank = g_seekWidgetByName(self._root, 'Panel_level_rank')
	self.Text_no = g_seekWidgetByName(self._root, 'Text_no')
	self.ListView_level_rank = g_seekWidgetByName(self._root, 'ListView_level_rank')
	self.Panel_player_level = g_seekWidgetByName(self._root, 'Panel_player_level')
	self.Text_look_hurt = g_seekWidgetByName(self._root, 'Text_look_hurt', handler(self, self.uiTouchHandler))

	--闯关进度，首通奖励
	self.Text_my_rank = g_seekWidgetByName(self._root, 'Text_my_rank')
	self.ListView_rank_reward = g_seekWidgetByName(self._root, 'ListView_rank_reward')
	self.Text_first_reward = g_seekWidgetByName(self._root, 'Text_first_reward')
	self.ListView_first_reward = g_seekWidgetByName(self._root, 'ListView_first_reward')
	self.Text_look_reward = g_seekWidgetByName(self._root, 'Text_look_reward', handler(self, self.uiTouchHandler))
	self.Text_get = g_seekWidgetByName(self._root, 'Text_get')
	self.Text_get_level = g_seekWidgetByName(self._root, 'Text_get_level')
	self.Button_get = g_seekWidgetByName(self._root, 'Button_get', handler(self, self.uiTouchHandler))
	self.Panel_reward_item = g_seekWidgetByName(self._root, 'Panel_reward_item')

	--通关状态
	self.Text_accounts = g_seekWidgetByName(self._root, 'Text_accounts')
	self.Text_reminder = g_seekWidgetByName(self._root, 'Text_reminder')
	self.Text_reminder_time_num = g_seekWidgetByName(self._root, 'Text_reminder_time_num')
	self.Text_reminder_time = g_seekWidgetByName(self._root, 'Text_reminder_time')
	self.Text_from_level = g_seekWidgetByName(self._root, 'Text_from_level')
	self.Text_today = g_seekWidgetByName(self._root, 'Text_today')
	self.Text_again = g_seekWidgetByName(self._root, 'Text_again')
	self.Button_again = g_seekWidgetByName(self._root, 'Button_again', handler(self, self.uiTouchHandler))
	self.Button_firend_help = g_seekWidgetByName(self._root, 'Button_firend_help', handler(self, self.uiTouchHandler))
	g_seekWidgetByName(self._root, 'Text_firend_help')
	self.Panel_has_helped = g_seekWidgetByName(self._root, 'Panel_has_helped')
	self.Text_select_power = g_seekWidgetByName(self._root, 'Text_select_power')
	self.Panel_hero_head = g_seekWidgetByName(self._root, 'Panel_hero_head')
	g_seekWidgetByName(self._root, 'Text_has_helped_des')
	self.Panel_help_alert = g_seekWidgetByName(self._root, 'Panel_help_alert')
	g_seekWidgetByName(self._root, 'Text_help_alert')
	self.nodes.Text_get_over:hide()
end

function UIAdventureTrial:drawTrial()
	if AdventureCache.openData.ctype == 0 then
		local ctype_ = AdventureCache.openData.Types[self.adventureType]
		local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getTypchapterData(ctype_)	
		if first == 1 then
			self.Text_again:setString(g_getStrById(658))  --开始挑战
			self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
			self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
		else
			self.Text_again:setString(g_getStrById(657)) --重新挑战
			self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
			self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
		end
		self.Text_records_num:setString(maxchapterid)
		UIBase:setBtnBright(self.Text_again, true)
	else
		local ctype_ = AdventureCache.openData.Types[self.adventureType]
		local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getTypchapterData(ctype_)	
		self.Text_records_num:setString(maxchapterid)
		if AdventureCache.openData.over == 1 then
			if AdventureCache.openData.ctype == 0 then
				self.Text_again:setString(g_getStrById(657)) --重新挑战
				UIBase:setBtnBright(self.Text_again, true)
				self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
				self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
			else
				if ctype_ == AdventureCache.openData.ctype then
					self.Text_again:setString(g_getStrById(657)) --重新挑战
					UIBase:setBtnBright(self.Text_again, true)
					self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
					self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
				else
					self.Text_again:setString(g_getStrById(658))  --开始挑战
					UIBase:setBtnBright(self.Text_again, false)
					self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
					self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
				end
			end
		else
			if ctype_ == AdventureCache.openData.ctype then
				UIBase:setBtnBright(self.Text_again, true)
			else
				UIBase:setBtnBright(self.Text_again, false)
			end
			self.Text_again:setString(g_getStrById(658))  --开始挑战
			self.Text_from_level:setString(string.format(g_getStrById(642), initchapterid))
			self.Text_today:setString(string.format(g_getStrById(643), math.max(0, rewardchapterid - initchapterid)))
		end
	end

	local ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(1)
	if maxchapterid >= 200 and AdventureCache.openData.ctype == 0 then
		self.Text_reminder:show()
		if self.adventureType == 1 then
			self.Text_reminder_time:hide()
			self.Text_reminder_time_num:hide()
		else
			self.Text_reminder_time:show()
			self.Text_reminder_time_num:show()
		end
	else 
		self.Text_reminder_time:hide()
		self.Text_reminder_time_num:hide()
		self.Text_reminder:hide()
	end
	self.Text_reminder:hide()

	if self.over == 1 then   --奖励结算
		self.Text_accounts:show()
	else
		self.Text_accounts:hide()
	end
	self.nodes.Text_accounts:hide()
end

function UIAdventureTrial:update()
	if self.Text_reminder_time_num:isVisible() then
		local str,senconds = g_getTimeLoadString(AdventureCache.openData.nexttypetime)
		self.Text_reminder_time_num:setString(str)
	end
end

function UIAdventureTrial:drawRankreward()  				--排行奖励，
	self.ListView_rank_reward:removeAllChildren()
	if self.ranker ~= nil then
		self.Text_my_rank:setString(string.format(g_getStrById(640), self.ranker.index))	
		for i,v in ipairs(g_tab('TAB_EndlessReward', self.ctype, 'u_RewardDrop')) do
			if self.ranker.index >= v[1] and self.ranker.index <= v[2] then
				local dropdatas = {}
				for i_,v_ in ipairs(g_tabSrc("TAB_Drop")) do
					if v[3] == v_.DropID then
						local item = self.Panel_reward_item:clone()
						local Item = G_ItemAll:icon({configid = v_.DropItemID, netData = {count = v_.MaxDropNum}})
						item:addChild(Item)
						g_showItemTips(item, {configid = v_.DropItemID, netData = {count = v_.MaxDropNum}})
						self.ListView_rank_reward:add(item)
						g_seekWidgetByName(self.nodes.Panel_equip, 'Text_21'):hide()
					end
				end
				break
			end
		end
	else
		g_seekWidgetByName(self.nodes.Panel_equip, 'Text_21'):show()
		self.Text_my_rank:setString(g_getStrById(624))
	end
end

function UIAdventureTrial:drawPassreward()
	local plan = g_player.planlist[self.ctype + 2]
	local v = LocalData.getStageClearData(self.ctype + 2, plan.rewardindex + 1)
	if v and v.RewardIndex > plan.rewardindex then
		self.plan = plan
		self.Text_first_reward:setString(string.format(g_getStrById(641), v.Param))
		g_setLabelScale(self.Text_first_reward)
		if plan.val >= v.Param then
			self.Text_get_level:hide()
			self.Button_get:show()
		else
			self.Text_get_level:setString(string.format(g_getStrById(2182), math.max(0, v.Param)))
			self.Text_get_level:show()
			self.Button_get:hide()
		end

		self.ListView_first_reward:removeAllChildren()
		for i_,v_ in ipairs(v.u_Reward) do
			local rewardF0 = self.Panel_reward_item:clone()
			local item0 = G_ItemAll:icon({configid = v_[1], netData = {count = v_[2]}})
			rewardF0:addChild(item0)
			g_showItemTips(rewardF0, {configid = v_[1], netData = {count = v_[2]}})
			self.ListView_first_reward:addChild(rewardF0)
		end
		self.nodes.Text_get_over:hide()
	else
		self.Text_first_reward:setString('')
		-- self.Text_get_level:setString(string.format(g_getStrById(2182), math.max(0, v.Param)))
		self.Text_get_level:hide()
		self.Button_get:hide()
		self.nodes.Text_get_over:show()
	end
end

function UIAdventureTrial:drawRank()
	self.ListView_level_rank:removeAllChildren()	--闯关排行
	for i,ranker in ipairs(self.rankdata) do
		if i < 4 then
			local Panel_player_level = self.Panel_player_level:clone()
			local Image_rank_num = g_seekWidgetByName(Panel_player_level, 'Image_rank_num')
			Image_rank_num:loadTexture('number_'..ranker.index..'.png', 1)
			local Text_player_name = g_seekWidgetByName(Panel_player_level, 'Text_player_name')
			Text_player_name:setString(ranker.name)
			local Text_level_num = g_seekWidgetByName(Panel_player_level, 'Text_level_num')
			Text_level_num:setString(string.format(g_getStrById(614), ranker.param))
			Panel_player_level:setPositionY(Panel_player_level:getContentSize().height * (i-1))
			self.ListView_level_rank:addChild(Panel_player_level)
		else
			break
		end
	end
	if #self.rankdata > 0 then
		self.ListView_level_rank:show()
		self.Text_no:hide()
	else
		self.ListView_level_rank:hide()
		self.Text_no:show()
	end
end

function UIAdventureTrial:drawLeasehero()
	self.playertype = AdventureCache.leasereader.playertype
	self.leaseheroid = AdventureCache.leasereader.leaseheroid
	self.leaselist = AdventureCache.leasereader.leaselist
	self.Panel_has_helped:hide()
	self.Panel_help_alert:show()
	if #self.leaselist > 0 then --援助
		for i,v in ipairs(self.leaselist) do
			if v.used == 1 then
				self.Panel_hero_head:removeAllChildren()
				local pic = G_ItemAll:icon({configid = v.configid, netData = {star = v.star, lv = v.level}})
				self.Panel_hero_head:removeAllChildren()
				self.Panel_hero_head:addChild(pic)
				self.Text_select_power:setString(v.power)
				self.Panel_has_helped:show()
				self.Panel_help_alert:hide()
				break
			end
		end
	end
	self:refReddot()
end

function UIAdventureTrial:refReddot()
	if self.leaseheroid == 0 then
		self:addReddot(self.__cname, self.nodes.Button_firend_help, -15, -26, nil, 1, nil, nil, 'noinsert')
	else
		self:remReddot(self.nodes.Button_firend_help)
	end
end

function UIAdventureTrial:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then  --排行
		self.ranker = nil
		self.rankdata = reader.ranker
		for i,v in ipairs(self.rankdata) do
			if v.id == g_player.id then
				self.ranker = v
			end
		end
		self:drawTrial()
		self:drawRank()
		self:drawPassreward()
		self:drawRankreward()

	elseif msgid == msg_pb.MSGID_PLAYER_GETREWARD_RESP and reader.returncode == 0 then  --领取通关,刷新奖励奖励
		for i,v in ipairs(g_player.planlist) do
			if reader.tid == v.tid then
				v.rewardindex = reader.rewardindex
				break
			end
		end
		g_openDlgWithName("UIReward",nil,reader.award)
		self:drawPassreward()
		-- self:showReddot()
		
	elseif (msgid == msg_pb.MSGID_NFRIEND_SELECT_LEASEHERO_RESP or msgid == msg_pb.MSGID_NFRIEND_SETLEASELIST_RESP) and reader.returncode == 0 then --援助操作
		local reader = nfriend_pb.MSG_NFRIEND_LEASELIST_REQ()
		reader.playertype = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LEASELIST_REQ, reader)

	elseif msgid == msg_pb.MSGID_INFINITETRIAL_CHALLENGE_RESP and reader.returncode == 0 then --挑战
		self.over = reader.over
		self.curchapterid = reader.chapterid
		self.maxchapterid = reader.maxchapterid
		self:drawTrial()
		-- self:showReddot()

	elseif msgid == msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_RESP and reader.returncode == 0 then --取消挑战
		g_openDlgWithName("UIReward",nil,reader.award)
		self:drawTrial()

	elseif msgid == msg_pb.MSGID_NFRIEND_LEASELIST_RESP and reader.returncode == 0 then --援助更新
		self:drawLeasehero()
	end
end

function UIAdventureTrial:uiTouchHandler(sender)
	if sender == self.Text_look_hurt then 						--闯关排行
		g_openDlgWithName('UIAdventureTrialRank', nil, {ctype = AdventureCache.openData.Types[self.adventureType], ranker = self.ranker, rankdata = self.rankdata})

	elseif sender == self.Text_look_reward then 				--奖励排行
		g_openDlgWithName('UIAdventureTrialReward', nil, {ctype = AdventureCache.openData.Types[self.adventureType]})

	elseif sender == self.Button_get then 						--领取首通奖励  		--3综合 4科技 5魔法 6格斗 7神魔
		local ctype, curchapterid, maxchapterid, over
		if self.adventureType == 1 then
			ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[1])
		else
			ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[2])
		end
		-- g_openDlgWithName('UIAdventureTrialGet', nil, {tid = self.plan.tid, rewardindex = curchapterid})
		local reader = player_pb.MSG_PLAYER_GETREWARD_REQ ()
		reader.tid = self.plan.tid
		reader.rewardindex = self.plan.rewardindex + 1
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ, reader)

	elseif sender == self.Button_again then 					--重新开始
		local ctype, curchapterid, maxchapterid, over
		local ctype_ = AdventureCache.openData.Types[self.adventureType]
		local over_ = 0
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3001) then
			return
		end
		if self.Text_again:getString() == g_getStrById(657) then --重新开始
			over_ = 1
			ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(ctype_)
		else
			if AdventureCache.openData.ctype == 0 then
				ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(1)
			else
				ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()
			end
		end
		self:showReddot()
		-- if curchapterid < AdventureCache.getcmaxchapterid(ctype) then
			local leasehero = nil
			for i,v in ipairs(self.leaselist) do
				if v.used == 1 then
					leasehero = {}
					leasehero.id = v.heroid
					leasehero.configid = v.configid
					leasehero.lv = v.level
					leasehero.fight = v.power
					leasehero.star = v.star
					leasehero.skinid = v.skinid
					leasehero.lease = true
					break
				end
			end
			if over_ == 1 then
				g_openDlgWithName("UISureAgain"):setData(g_getStrById(618), function()
					AdventureCache.openData.ctype = ctype
					g_openDlgWithNameMore("UILine",DlgManager._ui,{
						_type = GameConst.FIGHT_TYPE_3001, 
						line_type = 5,
						leasehero = leasehero,
						uifrom = 'UIAdventureTrial',
						uifromZOrder = DlgManager._view
					})
					self:close()
				end, nil, 1)
			else
				AdventureCache.openData.ctype = ctype
				g_openDlgWithNameMore("UILine",DlgManager._ui,{
					_type = GameConst.FIGHT_TYPE_3001, 
					line_type = 5,
					leasehero = leasehero,
					uifrom = 'UIAdventureTrial',
					uifromZOrder = DlgManager._view
				})
				self:close()
			end
		-- else
		-- 	g_showTipsById(540)
		-- end

	elseif sender == self.Button_firend_help then 				--好友助阵
		g_openDlgWithName('UIAdventureTrialHelp', nil, {playertype = self.playertype, leaseheroid = self.leaseheroid, leaselist = self.leaselist})

	elseif sender == self.Button_notify then 					--下期预告
		g_openDlgWithName("UIAdventureTrialType")
	
	elseif sender == self.Button_colligate then 				--综合试炼
		self.adventureType = 1
		self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[self.adventureType])	
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = 8  	--8综合 9科技 10魔法 11格斗 12神魔
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)

	elseif sender == self.Button_type then 						--阵营试炼
		self.adventureType = 2
		self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[self.adventureType])
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = AdventureCache.openData.Types[2] + 7
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
	elseif sender == self.Button_explain then 					--阵营试炼
		g_openDlgWithName("UIRule",nil,{10})
	end
end

return UIAdventureTrial