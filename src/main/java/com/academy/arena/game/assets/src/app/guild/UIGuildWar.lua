--公会战主UI
local UIGuildWar = class('UIGuildWar', UIBase)

function UIGuildWar:onInit()
	self.csbPath = 'res/ccs/UIGuildWar.csb'
	self:createNode()
	self:initUI()
	self.Button_tipsshow = g_seekWidgetByName(self._root,"Button_tipsshow",handler(self,self.showTips))
end

function UIGuildWar:initUI()
	self:hideElement()
	self.ostime = string.split(os.date("%w %H",g_server_time), ' ')  --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
	if (tonumber(self.ostime[1]) % 2) == 1 then
		local timeend = g_tab('TAB_GlobleValue', 10063, 'Value')
		local timestart = g_tab('TAB_GlobleValue', 10062, 'Value')
		if tonumber(self.ostime[2]) < timestart then
			self.eventstate = 1
			self:beforeClockView()
		elseif tonumber(self.ostime[2]) >= timestart and tonumber(self.ostime[2]) < timeend then
			self.eventstate = 2
			self.endtime = g_getAppointTimestamp(0, 0, timeend)
			self:eventOpenView()
		else
			self.eventstate = 3
			self.endtime = g_getAppointTimestamp(59, 59, 23)
			self:eventOpenView()
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_OPEN_REQ)
	else
		self.eventstate = 0
		self:outWeekdayView()
	end
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addReddot(self.__cname, self.nodes.Button_box_show, -16, -22, GuildCache.reddotWarBoxReward, 1)
	self:addReddot(self.__cname, self.nodes.Button_box, -16, -22, GuildCache.reddotWarBoxReward, 1)
	self:addReddot(self.__cname, self.nodes.Button_achieve_show, -16, -22, GuildCache.reddotWarAchieve, 1)
	self:addReddot(self.__cname, self.nodes.Button_achieve, -16, -22, GuildCache.reddotWarAchieve, 1)
	self:addReddot(self.__cname, self.nodes.Button_shop_show, -16, -16, GuildCache.shopReddot, 3)
	self:showReddot()
end

function UIGuildWar:showTips( ... )
    g_openDlgWithName("UIRule",nil,{53})
end

function UIGuildWar:hideElement()
	for i,v in ipairs(self._root:getChildren()) do
		if v:getName() ~= 'ScrollView_map' and v:getName() ~= 'Image_title' and v:getName() ~= 'Button_back' then
			v:hide()
		end
	end
end

--不在周1,3,5时间内
function UIGuildWar:outWeekdayView()
	self.nodes.Panel_inform_noopen:show()
	self.nodes.Panel_noopen:show()
	self.nodes.Button_list:hide()
	self:addTouchEventListenerWithType(self.nodes.Button_box_show, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_achieve_show, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_shop_show, handler(self, self.openWindow))
end

--周1,3,5中午12点之前
function UIGuildWar:beforeClockView()
	self.nodes.Panel_inform_noopen:show()
	self.nodes.Panel_noopen:show()
	self:addTouchEventListenerWithType(self.nodes.Button_box_show, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_achieve_show, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_shop_show, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_list, handler(self, self.openWindow))
end

--公会战开启
function UIGuildWar:eventOpenView()
	self.nodes.Panel_inform_left:show()
	self.nodes.Panel_inform_right:show()
	self.nodes.Image_buff:show()
	self.nodes.Panel_countdown:show()
	self:addTouchEventListenerWithType(self.nodes.Button_faceoff, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_logbook, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_reward, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_box, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_achieve, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_view_rank, handler(self, self.openWindow))
	self:addTouchEventListenerWithType(self.nodes.Button_switch, handler(self, self.openWindow))

	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_OPEN_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_RANK_REQ)
end

function UIGuildWar:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_OPEN_RESP and reader.returncode == 0 then
		self.openReader = reader
		print('公会战状态')
		print('self.openReader.status', self.openReader.status)
		print('self.openReader.status', self.openReader.status)
		if self.openReader.status == 1 then --参战
			self:drawWarInfo()
			self.nodes.Text_tips_show:setString("")
		elseif self.openReader.status == 2 then --轮空
			self:hideElement()
			self:beforeClockView()
			self.nodes.Text_tips_show:setString(g_getStrById(1770))
		elseif self.openReader.status == 3 then --有资格，进入太晚
			self:hideElement()
			self:beforeClockView()
			self.nodes.Button_list:hide()
			self.nodes.Text_tips_show:setString(g_getStrById(1769))
		elseif self.openReader.status == 0 then --没资格，未参与
			self:hideElement()
			self:beforeClockView()
			self.nodes.Button_list:hide()
			self.nodes.Text_tips_show:setString(g_getStrById(1769))
		end
		
	elseif msgid == msg_pb.MSGID_FACTIONWAR_RANK_RESP and reader.returncode == 0 then
		self.rankReader = reader
		self.nodes.ListView_rank:removeAllChildren()
		for i=1,3 do
			local item = self.nodes.Panel_rankshow:clone()
			local Image_11 = g_seekWidgetByName(item, 'Image_11')
			local Text_10 = g_seekWidgetByName(item, 'Text_10')
			Image_11:loadTexture('number_'..i..'.png', 1)
			if i <= #self.rankReader.ranklist then
				Text_10:setString(self.rankReader.ranklist[i].name)
			else
				Text_10:setString(g_getStrById(660))
			end
			self.nodes.ListView_rank:pushBackCustomItem(item)
		end

	elseif msgid == msg_pb.MSGID_FACTIONWAR_UPDATE_RESP and reader.returncode == 0 then
		print('刷新据点 update')
		printLog(reader)
		print('reader.mstar', reader.mstar)
		print('reader.tstar', reader.tstar)
		print('reader.info.id', reader.info.id)
		print('reader.info.star', reader.info.star)
		print('reader.info.ruinsnum', reader.info.ruinsnum)
		print('reader.info.defsussnum', reader.info.defsussnum)
		if self.openReader then
			self.openReader.mstar = reader.mstar
			self.nodes.Text_mystar_num:setString(self.openReader.mstar)
			self.openReader.bufflevel = reader.bufflevel
			self.nodes.Text_buff_lv:setString(string.format(g_getStrById(1218), math.min(self.openReader.bufflevel, g_tab('TAB_GlobleValue', 10070, 'Value')), g_tab('TAB_GlobleValue', 10070, 'Value')))
			self.openReader.tstar = reader.tstar
			self.nodes.Text_star_num:setString(self.openReader.tstar)
			local holdlist = self.openReader.targer
			if self.nodes.Text_switch:getString() == g_getStrById(1197) then
				holdlist = self.openReader.mine
			end
			for i,v in ipairs(self.openReader.targer) do
				if v.id == reader.info.id then
					self.openReader.targer[i] = reader.info
				end
			end
			for i,v in ipairs(self.openReader.mine) do
				if v.id == reader.info.id then
					self.openReader.mine[i] = reader.info
				end
			end
			for i,v in ipairs(holdlist) do
				if v.id == reader.info.id then
					holdlist[i] = reader.info
					local child = self.nodes.Panel_position:getChildren()[i]
					child.data = reader.info
					self:drawItem(child)
				end
			end
		end
	elseif msgid == msg_pb.MSGID_FACTIONWAR_CHANGELL_RESP and reader.returncode == 0 then
		if self.openReader then
			self.openReader.fightcount = reader.fightcount
			self.nodes.Text_challenge_num:setString(string.format(g_getStrById(1198), g_tab('TAB_GlobleValue', 10064, 'Value') - self.openReader.fightcount, g_tab('TAB_GlobleValue', 10064, 'Value')))
		end
	end
end

function UIGuildWar:drawWarInfo()
	self.nodes.Text_myguild:setString(GuildCache.myGuildData.name)
	self.nodes.Text_mystar_num:setString(self.openReader.mstar)
	self.nodes.Text_guild:setString(self.openReader.tfactionname)
	self.nodes.Text_star_num:setString(self.openReader.tstar)
	self.nodes.Text_buff_lv:setString(string.format(g_getStrById(1218), math.min(self.openReader.bufflevel, g_tab('TAB_GlobleValue', 10070, 'Value')), g_tab('TAB_GlobleValue', 10070, 'Value')))
	local extra = g_tab('TAB_ExtraAttributes', 3, 'u_AddAtt')
	local attra = g_tab('TAB_Attribute', extra[1][1])
	g_loadTextureByCode(self.nodes.Image_buff_icon, 'res/icon/Skill/skill_9213.png',self)
	if self.eventstate == 2 then --对战中
		self.nodes.Image_mywinner:hide()
		self.nodes.Image_winner:hide()
		self.nodes.Text_challenge_num:setString(string.format(g_getStrById(1198), g_tab('TAB_GlobleValue', 10064, 'Value') - self.openReader.fightcount, g_tab('TAB_GlobleValue', 10064, 'Value')))
	elseif self.eventstate == 3 then --对战结束
		self.nodes.Text_challenge_num:setString(g_getStrById(1219))
		if self.openReader.result == 1 then
			self.nodes.Image_mywinner:show()
			self.nodes.Image_winner:hide()
		elseif self.openReader.result == 2 then
			self.nodes.Image_mywinner:hide()
			self.nodes.Image_winner:show()
		else
			self.nodes.Image_mywinner:hide()
			self.nodes.Image_winner:hide()
		end
	end
	self.nodes.Text_switch:setString(g_getStrById(1196))
	self:initHoldPos()
	self:drawMemberList()
end

function UIGuildWar:initHoldPos()
	if self.holdpos == nil then
		self.holdpos = {{}, {}}
		local Tlen = math.max(#self.openReader.targer, 24)
		local size = self.nodes.Panel_position:getContentSize()
		local eachhight = size.height / Tlen
		local Panel_forts = self.nodes.Panel_forts
		for i=1,Tlen do
			local pox = 110 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2 --x{130 410}
			if (i % 2) == 0 then
				pox = 390 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2
			end
			table.insert(self.holdpos[1], cc.p(pox, size.height - Panel_forts:getContentSize().height / 2 - eachhight * (i - 1)))
		end
		for i=1,Tlen do
			local pox = 110 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2 --x{130 410}
			if (i % 2) == 0 then
				pox = 390 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2
			end
			table.insert(self.holdpos[2], cc.p(pox, size.height - Panel_forts:getContentSize().height / 2 - eachhight * (i - 1)))
		end
		for i,v in ipairs(self.openReader.mine) do
			if v.id == g_player.id then
				self.canChallenge = true --是否有自己据点，没有据点不可挑战
				break
			end
		end
	end
end

function UIGuildWar:drawMemberList()
	local holelist = self.openReader.targer
	local holepos = self.holdpos[1]
	if self.nodes.Text_switch:getString() == g_getStrById(1197) then
		holelist = self.openReader.mine
		holepos = self.holdpos[2]
	end
	self.nodes.Panel_position:removeAllChildren()
	for i,v in ipairs(holelist) do
		local Panel_forts = self.nodes.Panel_forts:clone()
		Panel_forts.data = v
		Panel_forts.index = i
		Panel_forts:setName('forts_'..i)
		self:drawItem(Panel_forts)
		self:addTouchEventListenerWithType(Panel_forts, handler(self, self.openWindow))
		local pox = 110 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2 --x{130 410}
		if (i % 2) == 0 then
			pox = 390 + 40 * (0.5 - math.random()) - Panel_forts:getContentSize().width / 2
		end
		Panel_forts:show()
		self.nodes.Panel_position:addChild(Panel_forts)
		Panel_forts:setPosition(holepos[i])
	end
	-- if self.nodes.Text_switch:getString() == g_getStrById(1196) then ------敌方阵地 显示自己
		self.nodes.Image_buff:show()
	-- else
	-- 	self.nodes.Image_buff:hide()
	-- end
	if self.eventstate == 1 then
		self.nodes.Image_buff:hide()
	end
end

function UIGuildWar:drawItem(Panel_forts)
	local Panel_break_effect = g_seekWidgetByName(Panel_forts, 'Panel_break_effect')
	local Image_buff = g_seekWidgetByName(Panel_forts, 'Image_buff')
	local Image_16 = g_seekWidgetByName(Panel_forts, 'Image_16')
	local Text_buff = g_seekWidgetByName(Panel_forts, 'Text_buff')
	Image_buff:hide()
	Panel_break_effect:removeAllChildren()
	if Panel_forts.data.star == 3 then  --3星废墟
		Image_buff:show()
		local extra = g_tab('TAB_ExtraAttributes', 3, 'u_AddAtt')
		local attra = g_tab('TAB_Attribute', extra[1][1])
		Text_buff:setString(g_tab('TAB_ExtraAttributes', 3, 's_Describe'))
		g_loadTextureByCode(Image_16, 'res/icon/Skill/skill_9213.png',self)
		local effect = GameEffect.createEffect(self,4, 121, nil, nil, false, true)
		effect:setPosition(cc.p(Panel_break_effect:getContentSize().width / 2, Panel_break_effect:getContentSize().height / 2))
		effect:setAnimation(0,"animation",true)
		effect:addTo(Panel_break_effect)
	end
	local Image_forts = g_seekWidgetByName(Panel_forts, 'Image_forts')
	local Text_serial_num = g_seekWidgetByName(Panel_forts, 'Text_serial_num')
	Text_serial_num:setString(Panel_forts.index)
	local Text_sever_name = g_seekWidgetByName(Panel_forts, 'Text_sever_name')
	local fortsname = Panel_forts.data.name
	if Panel_forts.data.help == 1 then
		fortsname = g_getStrById(2209)..'·'..Panel_forts.data.name
	end
	if self.nodes.Text_switch:getString() == g_getStrById(1197) then ----我方阵地 显示自己
		Text_sever_name:setColor(cc.c3b(49,72,197))
		if Panel_forts.data.star == 3 then
			Image_forts:loadTexture('ui_guildwar_10.png', 1)
		else
			Image_forts:loadTexture('ui_guildwar_8.png', 1)
		end
		Text_sever_name:setString(string.format(g_getStrById(1220), self.openReader.serverid, fortsname))
	else
		Text_sever_name:setColor(cc.c3b(192,25,25))
		if Panel_forts.data.star == 3 then
			Image_forts:loadTexture('ui_guildwar_11.png', 1)
		else
			Image_forts:loadTexture('ui_guildwar_9.png', 1)
		end
		Text_sever_name:setString(string.format(g_getStrById(1220), self.openReader.tserverid, fortsname))
	end
	local Text_fight = g_seekWidgetByName(Panel_forts, 'Text_fight')
	Text_fight:setString(Panel_forts.data.power)
	local starlight = {}
	table.insert(starlight, g_seekWidgetByName(Panel_forts, 'Image_star_light_1'))
	table.insert(starlight, g_seekWidgetByName(Panel_forts, 'Image_star_light_2'))
	table.insert(starlight, g_seekWidgetByName(Panel_forts, 'Image_star_light_3'))
	for k,m in ipairs(starlight) do
		if k <= Panel_forts.data.star then
			m:show()
		else
			m:hide()
		end
	end
end

function UIGuildWar:update()
	if self.endtime and g_server_time < self.endtime then
		self.nodes.Text_countdown:setString(g_getLeaveTimeH(self.endtime - g_server_time))
	elseif self.endTime then
		self.endtime = nil
		self:initUI()
	end
end

function UIGuildWar:openWindow(sender)
	if sender == self.nodes.Button_box_show or sender == self.nodes.Button_box then 			--战果宝箱
		g_openDlgWithName('UIGuildWarBox', nil, {
			eventstate = self.eventstate, 
			endtime = self.endtime,
			canChallenge = self.canChallenge
		})
	elseif sender == self.nodes.Button_achieve_show or sender == self.nodes.Button_achieve then --成就
		g_openDlgWithName('UIGuildWarReward')
	elseif sender == self.nodes.Button_shop_show or sender == self.nodes.Button_shop then 		--商店
		-- self:showReddot()
		PushManager.push()
		g_openDlgWithName('UIGuildWarShop')
	elseif sender == self.nodes.Button_list or sender == self.nodes.Button_faceoff then 		--对阵列表
		g_openDlgWithName('UIGuildWarList')
	elseif sender == self.nodes.Button_logbook then 											--进攻日志
		g_openDlgWithName('UIGuildWarLog')
	elseif sender == self.nodes.Button_reward then 												--战绩奖励
		g_openDlgWithName('UIGuildWarPrizes')
	elseif sender == self.nodes.Button_view_rank then 											--排行榜
		g_openDlgWithName('UIGuildWarRank', nil, self.rankReader.ranklist)
	elseif sender == self.nodes.Button_switch then 												--切换显示
		if self.nodes.Text_switch:getString() == g_getStrById(1196) then
			self.nodes.Text_switch:setString(g_getStrById(1197))
			self:drawMemberList()
		else
			self.nodes.Text_switch:setString(g_getStrById(1196))
			self:drawMemberList()
		end
	elseif string.find(sender:getName(), 'forts') ~= nil	then 		 						--废墟/据点挑战
		if self.nodes.Text_switch:getString() == g_getStrById(1197) then
			g_openDlgWithName('UIGuildWarDef', nil, {
				tserverid = self.openReader.serverid, 
				tfactionid = GuildCache.myGuildData.id, 
				hold = sender.data
			})
		else
			if self.eventstate == 3 then
				g_showTipsById(1291)
			else
				g_openDlgWithName('UIGuildWarChallenge', nil, {
					data = sender.data, 
					index = tonumber(string.split(sender:getName(), '_')[2]),
					bufflevel = self.openReader.bufflevel, 
					fightcount = self.openReader.fightcount,
					tserverid = self.openReader.tserverid,
					tfactionid = self.openReader.tfactionid,
					switchstr = self.nodes.Text_switch:getString(),
					canChallenge = self.canChallenge
				})
			end
		end
	end
end

return UIGuildWar