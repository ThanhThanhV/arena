local UIChaos = class("UIChaos",UIBase)

function UIChaos:onInit()
	self.csbPath = "res/ccs/UIChaos.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_explain,handler(self,self.rule))

	self.btns = {self.nodes.Button_science,self.nodes.Button_ice,self.nodes.Button_combat,self.nodes.Button_god,self.nodes.Button_devil}
	self.panels = {self.nodes.Panel_science_touch,self.nodes.Panel_ice_touch,self.nodes.Panel_combat_touch,self.nodes.Panel_god_touch,self.nodes.Panel_devil_touch}
	self.poss = {
		{self.nodes.Button_science:getPositionX(),self.nodes.Button_science:getPositionY()},
		{self.nodes.Button_ice:getPositionX(),self.nodes.Button_ice:getPositionY()},
		{self.nodes.Button_combat:getPositionX(),self.nodes.Button_combat:getPositionY()},
		{self.nodes.Button_god:getPositionX(),self.nodes.Button_god:getPositionY()},
		{self.nodes.Button_devil:getPositionX(),self.nodes.Button_devil:getPositionY()}
	}
	dump(self.poss )
	self:drawChaosType()

	self.nodes.Text_science:setString(self.chaosType[1].s_Name)
	self.nodes.Text_ice:setString(self.chaosType[2].s_Name)
	self.nodes.Text_combat:setString(self.chaosType[3].s_Name)
	self.nodes.Text_god:setString(self.chaosType[4].s_Name)
	self.nodes.Text_devil:setString(self.chaosType[5].s_Name)


	self.chaosData = {}

	NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_INIT_REQ)

	self:addTouchEventListenerWithType(self.nodes.Button_rank,handler(self, self.rank))
	self:addTouchEventListenerWithType(self.nodes.Button_buy,handler(self, self.buycount))

	self:updateNum()

end

function UIChaos:drawChaosType()
	self.day = self:FormatUnixTime2Date(g_server_time)
    self.week = self:getWeek_comm(self.day["year"],self.day["month"],self.day["day"])
	self.chaosType = g_tabSrc("TAB_ChaosType")
    print("week===",self.week,self.day["year"],self.day["month"],self.day["day"],os.date(g_server_time))

	for i,v in ipairs(self.btns) do
		self:addTouchEventListenerWithType(v,handler(self, self.enter))
		self:addTouchEventListenerWithType(self.panels[i],handler(self, self.enter))
		self.panels[i].index = i
		v.index = i
		v.Time = g_seekWidgetByName(v,"Text_time")
		v.head = g_seekWidgetByName(v,"Image_head")
		local headIcon = g_tab("TAB_Hero",self.chaosType[i].Heroid,"HeroRace")
		-- local headimg = g_createMaskLayout('res/icon/UIMain/chaos_race.png', "res/icon/Race/race_".. headIcon ..".png")
		-- headimg:setPosition(cc.p(v.head:getPosition()))
		-- v.head:getParent():addChild(headimg)
		g_loadTextureByCode(v.head, "res/icon/Race/race_".. headIcon ..'.png',self)
		v.open = false
		self.panels[i].open = false
		local str
		for k,m in ipairs(self.chaosType[i].u_Day) do
			if m == self.week then
				v.open = true
				self.panels[i].open = true
			end
			if m == 1 then
				str = g_getStrById(1267)
			elseif m == 2 then
				str = g_getStrById(1268)
			elseif m == 3 then
				str = g_getStrById(1269)
			elseif m == 4 then
				str = g_getStrById(1270)
			elseif m == 5 then
				str = g_getStrById(1271)
			end
		end
		v.str = str
		self.panels[i].str = str
		if v.open then
			-- v:setTouchEnabled(true)
			v.Time:setColor(cc.c3b(0,228,0))
			-- self.Time = v.Time
			v.head:getVirtualRenderer():setState(0)
			self:moveAction(v,i)
		else
			-- v:setTouchEnabled(false)
			v.Time:setString(str)
			v.Time:setColor(cc.c3b(255,0,0))
			v.head:getVirtualRenderer():setState(1)
		end

		g_setLabelScale(v.Time)

	end
end

function UIChaos:midnightRefresh()
	self:drawChaosType()
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_INIT_REQ)
	self:updateNum()
end

function UIChaos:rule( ... )
	g_openDlgWithName("UIRule",nil,{32})
end

function UIChaos:update( ... )
	local time = g_getLeaveTimeH(os.time({year =self.day["year"], month = self.day["month"], day =self.day["day"]+1,hour = 0}) - g_server_time)
	for i,v in ipairs(self.btns) do
		if v.open then
			v.Time:setString(string.format(g_getStrById(2096),time))
		end
	end
end

function UIChaos:getVipData( vipType )
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == vipType and v.param == g_player.vipLv then
			return v
		end
	end
end

function UIChaos:updateNum( ... )
	print("================",g_getStrById(1264),g_player.chaos_free_count,g_player.vipLv)
	dump(g_getVipCount(10071))
	local free_count =  g_getVipCount(10071)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		free_count = g_getVipData(10071,4).u_Configure[1] + free_count
	end
	self.nodes.Text_frequency:setString(string.format(g_getStrById(1264),g_player.chaos_free_count,free_count))

	local buy_count =  g_getVipCount(10072)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		buy_count = g_getVipData(10072,4).u_Configure[1] + buy_count
	end
	local str = string.format(g_getStrById(1540),buy_count - g_player.chaos_buy_count)
	if self.Text_buycount then
		self.Text_buycount:removeFromParent()
	end
	self.Text_buycount = g_createRichLabelByCopy(self.nodes.Text_cost,str)
end

function UIChaos:FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end

function UIChaos:getWeek_comm(y,m,d)
    if m == 1 or m == 2 then
        m = m + 12
        y = y - 1  
    end
    local m1,_ = math.modf(3 * (m + 1) / 5)
    local m2,_ = math.modf(y / 4)
    local m3,_ = math.modf(y / 100)
    local m4,_ = math.modf(y / 400)
 
    local iWeek = (d + 2 * m + m1 + y + m2 - m3  + m4 ) % 7
    local weekTab = {
        ["0"] = 1,
        ["1"] = 2,
        ["2"] = 3,
        ["3"] = 4,
        ["4"] = 5,
        ["5"] = 6,
        ["6"] = 7,
    }
    return weekTab[tostring(iWeek)] 
end

function UIChaos:enter( sender )
	if not sender.open then
		g_openTips(sender.str)
		return
	end
	local raceData = {}
	for i,v in ipairs(self.chaosData) do
		if sender.index == v.race then
			raceData = v
		end
	end
	self.nowraceData = raceData
	g_openDlgWithName("UIChaosMain",DlgManager._ui,{_type = sender.index,typeData = self.chaosType[sender.index],data = raceData})
end

function UIChaos:rank( sender )
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_RANK_REQ)
end

function UIChaos:buycount( sender )
	local buy_count =  g_getVipCount(10072)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		buy_count = g_getVipData(10072,4).u_Configure[1] + buy_count
	end

	local free_count =  g_getVipCount(10071)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		free_count = g_getVipData(10071,4).u_Configure[1] + free_count
	end

	if buy_count - g_player.chaos_buy_count <= 0 then
		g_showTipsById(1731)
		return
	end

	if g_player.chaos_free_count >= free_count then
		g_showTipsById(1739)
		return
	end

	-- g_openDlgWithName("UIShopBuy", nil, {
 --    	max_buy = buy_count,
 --    	price = g_tab("TAB_PurchaseTimes",13,"u_Price")[1],
 --    	itemId = 2,
 --    	costid = 8002,
 --    	buy_count = g_player.chaos_buy_count,
 --    	-- s_Name = "挑战次数",
 --    	num = 1,
 --    	from = 'UIChaos'
    --    })
    g_openDlgWithName("UIChaosTips", nil, {
        cost = g_tab("TAB_PurchaseTimes", 13, "u_Price"),
        num_free = g_getVipData(10071, 4).u_Configure[1],
        num_extral = g_getVipData(10072, 4).u_Configure[1],
        maxNum = math.min(free_count - g_player.chaos_free_count, buy_count - g_player.chaos_buy_count),
        lastNum = buy_count - g_player.chaos_buy_count,
        hasbuyNum = g_player.chaos_buy_count,
        callBack = function (buycount)
            if buy_count - g_player.chaos_buy_count <= 0 then
				g_showTipsById(1731)
				return
			end

			if g_player.chaos_free_count >= free_count then
				g_showTipsById(1739)
				return
			end
			local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
	        reader.num = buycount
	        NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)
        end,
        from = 'UIChaos'
    })


--  g_openDlgWithName("UIChaosTips"):setData(g_tab("TAB_PurchaseTimes",13,"u_Price")[g_player.chaos_buy_count + 1],g_getVipData(10071,4).u_Configure[1],g_getVipData(10072,4).u_Configure[1],function ()
-- 	       	-- g_openDlgWithNameMore("UILine", DlgManager._view,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})
-- 	       	if buy_count - g_player.chaos_buy_count <= 0 then
-- 				g_showTipsById(1731)
-- 				return
-- 			end

-- 			if g_player.chaos_free_count >= free_count then
-- 				g_showTipsById(1739)
-- 				return
-- 			end
-- 			local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
-- 	        reader.num = 1
-- 	        NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)
-- 			-- g_openDlgWithName("UIShopBuy", nil, {
-- 		 --    	max_buy = buy_count,
-- 		 --    	price = g_tab("TAB_PurchaseTimes",13,"u_Price")[1],
-- 		 --    	itemId = 2,
-- 		 --    	costid = 8002,
-- 		 --    	buy_count = g_player.chaos_buy_count,
-- 		 --    	-- s_Name = "挑战次数",
-- 		 --    	num = 1,
-- 		 --    	from = 'UIChaos'
-- 		 --    })
-- 	    end)

end

function UIChaos:moveAction(node,i)
	local x = self.poss[i][1]
	local y = self.poss[i][2]
    local action1 = cc.MoveTo:create(1.2,cc.p(x,y+6))
    local action2 = cc.MoveTo:create(1.2,cc.p(x,y))
    local callfunc = cc.CallFunc:create(function (  )
    	-- self:moveAction(node,i)
    end)
    local seq = cc.Sequence:create(action1,action2,callfunc)
    local RepeatForever = cc.RepeatForever:create(seq)
	
	node:stopAllActions()
    node:runAction(RepeatForever)
	-- node:setPosition()
end

function UIChaos:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHAOS_RANK_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			-- if #reader.actor > 0 then
				print("===",#reader.actor)
				g_openDlgWithName('UIChaosRank', nil, {loglist = reader.actor})
			-- else
			-- 	-- g_openDlgWithName('UIChaosRank', nil, {loglist = nil})
			-- 	g_openTips("没有")
			-- end
		end
	elseif msgId == msg_pb.MSGID_CHAOS_INIT_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(reader.race) do
				local data = {}
				data.race = v.race
				data.level = v.level
				data.maxlevel = v.maxlevel
				table.insert(self.chaosData,data)
			end
		end
		self:updateNum()
	elseif msgId == msg_pb.MSGID_CHAOS_AUTO_RESP and reader.returncode == 0 then
		if self.nowraceData then
			for i,v in ipairs(self.chaosData) do
				if v.race == self.nowraceData.race then
					v.level = reader.curr_layer
					-- v.maxlevel = reader.max_layer
				end
			end
		end
		self:updateNum()
	elseif msgId == msg_pb.MSGID_CHAOS_BUY_COUNT_RESP or msgId == msg_pb.MSGID_CHAOS_AUTO_RESP or msgId == msg_pb.MSGID_CHAOS_BATTLE_RESP or msgId == msg_pb.MSGID_RECHARGE_GETRECHARGELIST_RESP  then
		-- if reader.returncode == 0 then
			self:updateNum()
		-- end
	elseif msgId == msg_pb.MSGID_CHAOS_LEVEL_AUTO_RESP and reader.returncode == 0 then
		self:updateNum()	
	end
end

return UIChaos