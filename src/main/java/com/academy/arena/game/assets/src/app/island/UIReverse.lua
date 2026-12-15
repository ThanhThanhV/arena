local UIReverse = class('UIReverse', UIBase)

function UIReverse:onInit()
	self.csbPath = 'res/ccs/UIReverse.csb'
	self:createNode()

	if GAME_NAME == "xiyou" then
        g_manager:find("UIMainHome"):hide()


        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        g_setString(self.Text_coins_num_1,g_player.diamond)
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.reCharge))
        self.Image_coins_1 = g_seekWidgetByName(self._root,"Image_coins_1")


    end
    if g_is_ios_check then
    	self.nodes.Button_rank:hide()
    	self.nodes.Panel_level_rank:hide()
    end
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_explain, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_rank, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.touchHandler))
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, PlayerCache.reverseReddot, 3)
	self:addTouchEventListenerWithType(self.nodes.Text_look_hurt, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_fight, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_raiding, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_buy, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_reward_show, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_bosstips, handler(self, self.touchHandler))
	self.ostime = string.split(os.date("%w %H",g_server_time), ' ')  --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
	dump(self.ostime)
	-- self.ostime = string.split(os.date("%w %H",g_init_servertime), ' ')  --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
	-- dump(self.ostime)
	if tonumber(self.ostime[1]) > 0 and (tonumber(self.ostime[1]) % 2) == 0 then
		if tonumber(self.ostime[2]) < g_tab("TAB_GlobleValue", 10080, 'Value') then --22:00 结算
			if tonumber(self.ostime[2]) >= g_tab("TAB_GlobleValue", 10079, 'Value') then -- 8:00 开启
				self.endtime = g_getAppointTimestamp(59, 59, 21)
				print("111111111111111111111111")
			else
				if tonumber(self.ostime[1]) == 2 then
					self.dayweek = g_getStrById(1333) --周二
				elseif tonumber(self.ostime[1]) == 4 then
					self.dayweek = g_getStrById(1335) --周四
				elseif tonumber(self.ostime[1]) == 6 then
					self.dayweek = g_getStrById(1337) --周六
				end
			end
		else
			if tonumber(self.ostime[1]) == 2 then  --22:00后下期
				self.dayweek = g_getStrById(1335)
			elseif tonumber(self.ostime[1]) == 4 then
				self.dayweek = g_getStrById(1337)
			elseif tonumber(self.ostime[1]) == 6 then
				self.dayweek = g_getStrById(1333)
			end
		end
	else
		if tonumber(self.ostime[1]) < 2 then --非2,4,6当期
			self.dayweek = g_getStrById(1333)
		elseif tonumber(self.ostime[1]) < 4 then
			self.dayweek = g_getStrById(1335)
		elseif tonumber(self.ostime[1]) < 6 then
			self.dayweek = g_getStrById(1337)
		end
	end
	--print('self.endtime:', self.endtime, 'self.dayweek:', self.dayweek)
	local reader = ranking_pb.MSG_RANKING_INFO_REQ()
	reader.rank = 13
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
	NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_OPEN_REQ)
end

function UIReverse:reCharge( ... )
	self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end

function UIReverse:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_DIMENSIONAL_OPEN_RESP and reader.returncode == 0 then
		self.opens = reader
		self.bossLevel = g_tab('TAB_BossLevel', self.opens.bossindex)
		self.nodes.ListView_skill:removeAllChildren()
		for i,v in ipairs(self.bossLevel.u_ShowSkill) do
			local Panel_skill = self.nodes.Panel_skill:clone()
			local skill = g_createImage('res/icon/Skill/skill_'..g_tab('TAB_Skill', v, 'Icon')..'.png')
			skill:setPosition(Panel_skill:getContentSize().width / 2, Panel_skill:getContentSize().height / 2)
			Panel_skill:addChild(skill)
			Panel_skill.data = g_tab('TAB_Skill', v)
			self:addTouchEventListenerWithType(Panel_skill, handler(self, self.showSkilltip))
			self.nodes.ListView_skill:pushBackCustomItem(Panel_skill)
		end
		self.nodes.Text_boss_name:setString(g_tab('TAB_Monster', self.bossLevel.u_Monster[1][1], 's_Name'))
		self.nodes.Text_frequency:setString(self.opens.fightnum)
		if self.cpoytext ~= nil then
			self.cpoytext:hide()
			self.cpoytext:removeFromParent()
		end
		self.cpoytext, self.cpoywidth = g_createRichLabelByCopy(self.nodes.Text_cost, string.format(g_getStrById(1143), g_getVipCount(10052) - self.opens.buynum))
		self:drawBloodInfo()
		if self.dayweek ~= nil then
			self.nodes.Text_times:setString(string.format(g_getStrById(1274), self.nodes.Text_boss_name:getString(), self.dayweek, '08:00'))
		end
		self.nodes.Panel_hero_model:removeAllChildren()
		if self.endtime ~= nil then
			local GameEffect = GameEffect.createEffect(self,3, self.bossLevel.u_Modeid[1], nil, nil, false, true)
			GameEffect:setScale(0.6)
			GameEffect:setPosition(self.nodes.Panel_hero_model:getContentSize().width / 2, 0)
			GameEffect:addTo(self.nodes.Panel_hero_model)
			GameEffect:setAnimation(1, 'holdon', true)
		else
			local GameEffect = GameEffect.createEffect(self,4, self.bossLevel.u_Modeid[2], nil, nil, false, true)
			GameEffect:setScale(0.6)
			GameEffect:setPosition(self.nodes.Panel_hero_model:getContentSize().width / 2, 0)
			GameEffect:addTo(self.nodes.Panel_hero_model)
			GameEffect:setAnimation(1, 'holdon2', true)
		end

	elseif msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		self.ranks = reader
		self.nodes.ListView_level_rank:removeAllChildren()
		self.nodes.Text_no:hide()
		for i,v in ipairs(self.ranks.ranker) do
			if v.id == g_player.id then
				self.myrank = v.index
				break
			end
		end
		g_gray(self.nodes.Button_raiding)
		if self.myrank and self.endtime then
			g_disGray(self.nodes.Button_raiding)
		end
		for i=1,3 do
			local item = self.nodes.Panel_player_rank:clone()
			local Image_rank_num = g_seekWidgetByName(item, 'Image_rank_num')
			local Text_player_name = g_seekWidgetByName(item, 'Text_player_name')
			local Text_hurt_num = g_seekWidgetByName(item, 'Text_hurt_num')
			Image_rank_num:loadTexture('number_'..i..'.png', 1)
			if i <= #self.ranks.ranker then
				Text_player_name:setString(g_name_decode( self.ranks.ranker[i].name))
				Text_hurt_num:setString(string.format(g_getStrById(1276), g_getBigNumString(self.ranks.ranker[i].param)))
			else
				Text_player_name:setString(g_getStrById(1272))
				Text_hurt_num:setString(g_getStrById(1272))
			end
			self.nodes.ListView_level_rank:pushBackCustomItem(item)
		end

	elseif msgid == msg_pb.MSGID_DIMENSIONAL_BUY_RESP and reader.returncode == 0 then
		self.opens.buynum = self.opens.buynum + 1
		self.opens.fightnum = self.opens.fightnum + 1
		-- if self.cpoytext ~= nil then
		-- 	self.cpoytext:hide()
		-- 	self.cpoytext:removeFromParent()
		-- end
		self.nodes.Text_frequency:setString(self.opens.fightnum)
		-- self.cpoytext, self.cpoywidth = g_createRichLabelByCopy(self.nodes.Text_cost, string.format(g_getStrById(1143), g_getVipCount(10052) - self.opens.buynum))
		self.cpoytext:setString(string.format(g_getStrById(1143), g_getVipCount(10052) - self.opens.buynum))

	elseif msgid == msg_pb.MSGID_DIMENSIONAL_AUTO_RESP and reader.returncode == 0 then
		self.opens.serversumhurt = reader.serversumhurt
		self.opens.fightnum = reader.fightnum
		self.opens.lasthust = reader.lasthust
		self.nodes.Text_frequency:setString(self.opens.fightnum)
		self:drawBloodInfo()

		g_openDlgWithName("UIReverseEnd", nil, {
			sweepHurt = true,
			award = reader.award,
			rank = reader.rank,
			curhurt = reader.lasthust,
			sumhurt = reader.sumhurt
		})
		
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = 13
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_OPEN_REQ)

	elseif msgid == msg_pb.MSGID_DIMENSIONAL_ACK_RESP and reader.returncode == 0 then
		self.opens.serversumhurt = reader.serversumhurt
		self.opens.lasthust = reader.sumhurt
		self.opens.fightnum = self.opens.fightnum - 1
		self.nodes.Text_frequency:setString(self.opens.fightnum)
		self:drawBloodInfo()
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = 13
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_OPEN_REQ)
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		if GAME_NAME == "xiyou" then
			g_setString(self.Text_coins_num_1,g_player.diamond)
		end
	end
end

function UIReverse:drawBloodInfo()
	self.hurtsum = 0
	self.nodes.Text_blood:setString('')
	for i,v in ipairs(g_tabSrc('TAB_BossLevelReward')) do
		self.hurtsum = v.id * 10000
		if self.opens.serversumhurt < self.hurtsum then
			self.nodes.Text_blood:setString(self.opens.serversumhurt..'/'..self.hurtsum )
			self.nodes.LoadingBar_blood:setPercent(math.min(100, self.opens.serversumhurt / self.hurtsum * 100))
			break
		end
	end
	if self.nodes.Text_blood:getString() == '' then
		self.nodes.Text_blood:setString(self.opens.serversumhurt..'/'..self.hurtsum)
		self.nodes.LoadingBar_blood:setPercent(math.min(100, self.opens.serversumhurt / self.hurtsum * 100))
	end
end

function UIReverse:showSkilltip(sender)
	g_openDlgWithName("UITipsSkill",DlgManager._border,{sender.data.GroupID,sender.data.Level})
end

function UIReverse:update()
	if self.endtime then
		self.nodes.Text_times:setString(string.format(g_getStrById(1286), self.nodes.Text_boss_name:getString(), '22:00'))
		if self.endtime < g_server_time then
			self.endtime = nil
			if tonumber(self.ostime[1]) == 2 then  --22:00后下期
				self.dayweek = g_getStrById(1335)
			elseif tonumber(self.ostime[1]) == 4 then
				self.dayweek = g_getStrById(1337)
			elseif tonumber(self.ostime[1]) == 6 then
				self.dayweek = g_getStrById(1333)
			end
			self.nodes.Text_times:setString(string.format(g_getStrById(1274), self.nodes.Text_boss_name:getString(), self.dayweek, '08:00'))
		end
	end
end

function UIReverse:touchHandler(sender)
	if sender == self.nodes.Button_explain then
		g_openDlgWithName("UIRule",nil,{33})

	elseif sender == self.nodes.Button_rank then --排行奖励
		g_openDlgWithName("UIReverseReward", nil, {myrank = self.myrank, bossindex = self.opens.bossindex})

	elseif sender == self.nodes.Button_shop then
		-- g_openDlgWithName("UIReverseShop")
		PushManager.push()
		g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,nil,23})
	elseif sender == self.nodes.Text_look_hurt then --伤害排行
		g_openDlgWithName("UIReverseRank", nil, self.ranks.ranker)

	elseif sender == self.nodes.Button_fight then --挑战
		if self.dayweek == nil then
			if self.opens.fightnum > 0 then
				g_openDlgWithNameMore("UILine",DlgManager._ui,{
					_type = GameConst.FIGHT_TYPE_6002, 
					bossindex = self.opens.bossindex,
					rightname = g_tab('TAB_Monster', self.bossLevel.u_Monster[1][1], 's_Name'),
					line_type = 10
				})
			else
				if g_getVipCount(10052) > self.opens.buynum then
					if g_player.diamond >= g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1] then
						g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2077), 8002, g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1]),function ()
					        local reader = dimensional_pb.MSG_DIMENSIONAL_BUY_REQ()
							reader.count = 1
							NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_BUY_REQ,reader)
							g_openDlgWithNameMore("UILine",DlgManager._ui,{
								_type = GameConst.FIGHT_TYPE_6002, 
								bossindex = self.opens.bossindex,
								rightname = g_tab('TAB_Monster', self.bossLevel.u_Monster[1][1], 's_Name'),
								line_type = 10
							})
					    end,nil,1)
					else
						g_openTips(string.format(g_getStrById(312), g_tab("TAB_Item", 8002, 's_Name')))
					end
				else
					g_showTipsById(1287)
				end
			end
		else
			g_openTips(string.format(g_getStrById(1274), self.nodes.Text_boss_name:getString(), self.dayweek, '08:00'))
		end
	elseif sender == self.nodes.Button_bosstips then
		g_openDlgWithName("UIReverseRule", nil, {bossindex = self.opens.bossindex})

	elseif sender == self.nodes.Button_raiding then --一键扫荡
		if self.dayweek == nil then
			if self.opens.fightnum > 0 then
				g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(542), self.opens.lasthust),function ()
					local reader = dimensional_pb.MSG_DIMENSIONAL_AUTO_REQ()
					reader.count = 1
					NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_AUTO_REQ,reader)
			    end, nil, 1)
			else
				if g_getVipCount(10052) > self.opens.buynum then
					if g_player.diamond >= g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1] then
						g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2072), 8002, g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1], self.opens.lasthust),function ()
					        local reader = dimensional_pb.MSG_DIMENSIONAL_BUY_REQ()
							reader.count = 1
							NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_BUY_REQ,reader)
							local reader = dimensional_pb.MSG_DIMENSIONAL_AUTO_REQ()
							reader.count = 1
							NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_AUTO_REQ,reader)
					    end,nil,1)
					else
						g_openTips(string.format(g_getStrById(312), g_tab("TAB_Item", 8002, 's_Name')))
					end
				else
					g_showTipsById(1287)
				end
			end
		else
			g_openTips(string.format(g_getStrById(1274), self.nodes.Text_boss_name:getString(), self.dayweek, '08:00'))
		end
	elseif sender == self.nodes.Button_reward_show then
		g_openDlgWithName("UIReverseHurtReward", nil, {hurtsum = self.opens.serversumhurt})

	elseif sender == self.nodes.Button_buy then --购买挑战次数
		if self.dayweek == nil then
			if g_getVipCount(10052) > self.opens.buynum then
				if g_player.diamond >= g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1] then
					g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(1289), 8002, g_tab('TAB_PurchaseTimes', 12, 'u_Price')[self.opens.buynum + 1]),function ()
				        local reader = dimensional_pb.MSG_DIMENSIONAL_BUY_REQ()
						reader.count = 1
						NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_BUY_REQ,reader)
				    end,nil,1)
				else
					g_openTips(string.format(g_getStrById(312), g_tab("TAB_Item", 8002, 's_Name')))
				end
			else
				g_showTipsById(887)
			end
		else
			g_openTips(string.format(g_getStrById(1274), self.nodes.Text_boss_name:getString(), self.dayweek, '08:00'))
		end
	end
end

function UIReverse:onExit( ... )
	if GAME_NAME == "xiyou" then
        g_manager:find("UIMainHome"):show()
    end
end

return UIReverse