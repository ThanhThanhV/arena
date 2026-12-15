local UIChaosMain = class("UIChaosMain",UIBase)

function UIChaosMain:onInit()
	self.csbPath = "res/ccs/UIChaosMain.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_buy,handler(self, self.buycount))

	self:addTouchEventListenerWithType(self.nodes.Button_fast,handler(self,self.fast))

	self.raceData = self._args.data
	dump(self.raceData)
	self.level = {}
	for i,v in ipairs(g_tabSrc("TAB_ChaosLevel")) do
		if v.Race == self._args._type then
			table.insert(self.level,v)
		end
	end

	g_loadTextureByCode(self.nodes.Image_combatbg, "res/images/UIChaosMain/chaosmain_bg_".. self._args._type ..'.png',self)
	self.nodes.Image_combat:loadTexture("ui_chaosmain_".. self._args._type ..'.png',1)

	self.nodes.Text_combat:setString(g_tab("TAB_Hero",self._args.typeData.Heroid,"s_Name").. "       "..self._args.typeData.s_Name)
	self.nodes.Text_injury:setString(self._args.typeData.s_Describe)
	for i,v in ipairs(self._args.typeData.u_ShowSkillid) do
		local skillData = g_tab("TAB_Skill",v)
		local skill = Skill:create({skillId = skillData.GroupID,lv = skillData.Level,isHide = true,isLock = 0})
		skill:setScale(1)
         self.nodes["Panel_skill_"..i]:addChild(skill)
	end

	self:updateCount()
	-- self.nodes.ListView_list:addEventListenerScrollView(function ( sender,type )
	-- 	dump(type)
	-- 	if type == 0 then
	-- 		dump(sender:getItems()[1]:getWorldPosition().y)
	-- 	end
	-- end)
	-- self.nodes.ListView_list:addEventListener(self,handler(self,self.selectedItemEvent))
	self.nodes.ListView_list:addScrollViewEventListener(handler(self,self.selectedItemEventScrollView))
	-- g_createListViewItem(self,self.nodes.ListView_list,1,self.level,self.nodes.Panel_list,handler(self,self.drawList))
	local jumpindex = 1
	for i,v in ipairs(self.level) do
		local Panel_list = self.nodes.Panel_list:clone()
		Panel_list.data = v
		if v.Level == self.raceData.level + 1 then
			jumpindex = i
		end
		self:drawList(Panel_list)
		self.nodes.ListView_list:pushBackCustomItem(Panel_list)
	end
	self.nodes.ListView_list:jumpToItem(jumpindex-1,cc.p(0.5,0.55),cc.p(self.nodes.Panel_list:getAnchorPoint()))
end
function UIChaosMain:midnightRefresh()
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_INIT_REQ)
	self:updateCount()
end

function UIChaosMain:selectedItemEvent( ref,eventType  )
	-- body
end

function UIChaosMain:selectedItemEventScrollView( sender,eventType )
	-- body
	-- dump(eventType)
	if eventType == 9  then
		
		local y = sender:getItems()[1]:getWorldPosition().y
		-- dump(y)

		if y > 100 then
			self.nodes.Image_down:hide()
		else
			self.nodes.Image_down:show()	
		end
	elseif eventType == 0 then
	
		
	end
end

function UIChaosMain:getVipData( vipType )
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == vipType and v.param == g_player.vipLv then
			return v
		end
	end
end

function UIChaosMain:updateCount( ... )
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
	self.nodes.Text_frequency:setString(string.format(g_getStrById(1264),g_player.chaos_free_count,free_count))
	print("==============",buy_count,g_player.chaos_buy_count)
	local str = string.format(g_getStrById(1540),buy_count - g_player.chaos_buy_count)
	if self.Text_buycount then
		self.Text_buycount:removeFromParent()
	end
	self.Text_buycount = g_createRichLabelByCopy(self.nodes.Text_cost,str)
	dump(self.raceData)
	if self.raceData.maxlevel == #self.level then
		-- g_disGray(self.nodes.Button_fast)
		self.nodes.Button_fast:show()
	else
		-- g_gray(self.nodes.Button_fast)
		self.nodes.Button_fast:hide()
	end

	if g_player.chaos_free_count > 0 then
		self.nodes.Button_fast:setBright(true)
	else
		self.nodes.Button_fast:setBright(false)
	end
end

function UIChaosMain:buycount( sender )
	local buy_count =  g_getVipCount(10072)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		buy_count = g_getVipData(10072,4).u_Configure[1] + buy_count
	end
	if buy_count - g_player.chaos_buy_count <= 0  then
		g_showTipsById(1731)
		return
	end

	local free_count =  g_getVipCount(10071)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		free_count = g_getVipData(10071,4).u_Configure[1] + free_count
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
        from = 'UIChaosMain'
    })
		-- g_openDlgWithName("UIChaosTips"):setData(g_tab("TAB_PurchaseTimes",13,"u_Price")[g_player.chaos_buy_count + 1],g_getVipData(10071,4).u_Configure[1],g_getVipData(10072,4).u_Configure[1],function ()
	       	-- g_openDlgWithNameMore("UILine", DlgManager._view,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})
	       	-- if buy_count - g_player.chaos_buy_count <= 0 then
				-- g_showTipsById(1731)
				-- return
			-- end

			-- if g_player.chaos_free_count >= free_count then
				-- g_showTipsById(1739)
				-- return
			-- end
			-- local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
	        -- reader.num = 1
	        -- NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)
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
	    -- end)
end

function UIChaosMain:openTips(sender)
    g_openDlgWithName("UITipsSkill",DlgManager._border,{sender.data.GroupID,sender.data.Level})
end

-- function UIChaosMain:buycount( sender )
-- 	g_openDlgWithName("UIChaosTips")
-- end

function UIChaosMain:drawList( item )
	-- dump(item.data)
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
	local Image_red = g_seekWidgetByName(item,"Image_red")
	local Text_difficulty = g_seekWidgetByName(item,"Text_difficulty"):setString(g_getStrById(1738))
	local Text_power = g_seekWidgetByName(item,"Text_power"):setString(item.data.ShowCombat)
	local BitmapFontLabel_num = g_seekWidgetByName(item,"BitmapFontLabel_num"):setString(item.data.Level)
	local Text_require = g_seekWidgetByName(item,"Text_require"):hide()--:setString()
	local Button_mop = g_seekWidgetByName(item,"Button_mop",handler(self,self.mop))
	Button_mop.race = item.data.Race
	Button_mop.level = item.data.Level
	local Button_open = g_seekWidgetByName(item,"Button_open",handler(self,self.open))
	Button_open.FightGround = item.data.FightGround
	Button_open.race = item.data.Race
	Button_open.level = item.data.Level


	if item.data.Level <= self.raceData.level then
		Button_open:hide()
		Button_mop:show()
		Image_red:hide()
	elseif item.data.Level == self.raceData.level + 1 then
		Button_open:show()
		Button_mop:hide()
		Image_red:show()
	else
		Image_red:show()
		Button_open:hide()
		Button_mop:hide()
		Image_lock:show()
	end

		ListView_reward:removeAllChildren()
	local rewardDrop = item.data.DropId
	if item.data.Level <= self.raceData.level then
		rewardDrop = item.data.DropId2
	end
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if v.DropID == rewardDrop then
			local goods = self.nodes.Panel_orange:clone()
			local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			goods:addChild(Item)
			g_showItemTips(goods, {configid = v.DropItemID})
			ListView_reward:addChild(goods)
		end
	end

end

function UIChaosMain:update( ... )
	-- if #self.nodes.ListView_list.cells > 0 then
	-- 	for i,v in ipairs(self.nodes.ListView_list.cells) do
	-- 		if v.index == 3 then
	-- 			-- print("_+_++_+_+++++++++_______________",self.nodes.ListView_list.parentLayer:getPosition())
	-- 		end
	-- 	end
	-- end
end

function UIChaosMain:mop( sender )
	if g_player.chaos_free_count > 0 then
		g_openDlgWithName("UIMartialArtsBuy",nil,{from = "UIChaosMain",race = sender.race, levelid = sender.level})
	else
		local free_count =  g_getVipCount(10071)
		-- dump(g_getVipData(10072,4))
		if RechargeCache.chaosVip then
			free_count = g_getVipData(10071,4).u_Configure[1] + free_count
		end
		local buy_count =  g_getVipCount(10072)
		-- dump(g_getVipData(10072,4))
		if RechargeCache.chaosVip then
			buy_count = g_getVipData(10072,4).u_Configure[1] + buy_count
		end

		if buy_count - g_player.chaos_buy_count <= 0 then
			g_showTipsById(1731)
			return
        end
        
        g_openDlgWithName("UIChaosTips", nil, {
            cost = g_tab("TAB_PurchaseTimes", 13, "u_Price"),
            num_free = g_getVipData(10071, 4).u_Configure[1],
            num_extral = g_getVipData(10072, 4).u_Configure[1],
            maxNum =math.min(free_count - g_player.chaos_free_count,buy_count - g_player.chaos_buy_count) ,
            lastNum = buy_count - g_player.chaos_buy_count,
            hasbuyNum = g_player.chaos_buy_count,
            callBack = function(buycount)
                if g_player.chaos_free_count >= free_count then
                    g_showTipsById(1739)
                    return
                end

                self.mopCount = true
                local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
                reader.num = buycount
                NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)

                -- self:delayFunc(function ( ... )
                -- self.mopCount = false
                local reader = chaos_pb.MSG_CHAOS_LEVEL_AUTO_REQ()
                reader.race = sender.race
                reader.levelid = sender.level
                reader.num = buycount
                NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_LEVEL_AUTO_REQ, reader)
            end,
            from = 'UIChaosMain'
        })

		-- g_openDlgWithName("UIChaosTips"):setData(g_tab("TAB_PurchaseTimes",13,"u_Price")[g_player.chaos_buy_count + 1],g_getVipData(10071,4).u_Configure[1],g_getVipData(10072,4).u_Configure[1],function ()
	    --    	-- g_openDlgWithNameMore("UILine", DlgManager._view,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})

		-- 	if g_player.chaos_free_count >= free_count then
		-- 		g_showTipsById(1739)
		-- 		return
		-- 	end
		-- 	-- g_openDlgWithName("UIShopBuy", nil, {
		--  --    	max_buy = buy_count,
		--  --    	price = g_tab("TAB_PurchaseTimes",13,"u_Price")[1],
		--  --    	itemId = 2,
		--  --    	costid = 8002,
		--  --    	buy_count = g_player.chaos_buy_count,
		--  --    	-- s_Name = "挑战次数",
		--  --    	num = 1,
		--  --    	from = 'UIChaos'
		--  --    })
		--  	self.mopCount = true
		--  	local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
	    --     reader.num = 1
	    --     NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)

	    --     	-- self:delayFunc(function ( ... )
		-- 			-- self.mopCount = false
		-- 			local reader = chaos_pb.MSG_CHAOS_LEVEL_AUTO_REQ()
		-- 	        reader.race = sender.race
		-- 	        reader.levelid = sender.level
		-- 	        reader.num = 1
		-- 	        NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_LEVEL_AUTO_REQ,reader)
		-- 		-- end,0.5)
	    -- end,2)
	end
end

function UIChaosMain:fast( sender )
	if g_player.chaos_free_count <= 0 then
		g_showTipsById(1991)
		return
	end
	local str
	print("==================g_player.chaos_free_count + g_player.chaos_buy_count",g_player.chaos_free_count,g_player.chaos_buy_count)
	
	local first = 0
	if g_player.chaos_free_count >= #self.level - self.raceData.level then
		first = #self.level - self.raceData.level
	else
		first = g_player.chaos_free_count
	end
	str = string.format(g_getStrById(1288),g_player.chaos_free_count,math.min(g_player.chaos_free_count,#self.level - self.raceData.level),g_player.chaos_free_count - first)
	
	g_openDlgWithName("UISureAgain"):setData(str,function ()
       	local reader = chaos_pb.MSG_CHAOS_AUTO_REQ()
		reader.race = self.raceData.race
		reader.num = g_player.chaos_free_count
		-- print("=",reader.race,reader.num)
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_AUTO_REQ,reader)
    end,nil,1)
end

function UIChaosMain:open( sender )
	local free_count =  g_getVipCount(10071)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		free_count = g_getVipData(10071,4).u_Configure[1] + free_count
	end
	local buy_count =  g_getVipCount(10072)
	-- dump(g_getVipData(10072,4))
	if RechargeCache.chaosVip then
		buy_count = g_getVipData(10072,4).u_Configure[1] + buy_count
	end

	if buy_count - g_player.chaos_buy_count <= 0 and  g_player.chaos_free_count == 0 then
		g_showTipsById(1731)
		return
	end
    if g_player.chaos_free_count <= 0 then
        g_openDlgWithName("UIChaosTips", nil, {
            cost = g_tab("TAB_PurchaseTimes", 13, "u_Price"),
            num_free = g_getVipData(10071, 4).u_Configure[1],
            num_extral = g_getVipData(10072, 4).u_Configure[1],
            lastNum = buy_count - g_player.chaos_buy_count,
            maxNum = math.min(free_count - g_player.chaos_free_count, buy_count - g_player.chaos_buy_count),
            hasbuyNum = g_player.chaos_buy_count,
            callBack = function(buycount)
                if g_player.chaos_free_count >= free_count then
                    g_showTipsById(1739)
                    return
                end
                local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
                reader.num = buycount
                NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)

                self:delayFunc(function ( ... )
					g_openDlgWithNameMore("UILine", DlgManager._ui,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})
				end,0.5)
            end,
            from = 'UIChaosMain'
        })
		-- g_openDlgWithName("UIChaosTips"):setData(g_tab("TAB_PurchaseTimes",13,"u_Price")[g_player.chaos_buy_count + 1],g_getVipData(10071,4).u_Configure[1],g_getVipData(10072,4).u_Configure[1],function ()
	    --    	-- g_openDlgWithNameMore("UILine", DlgManager._view,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})

		-- 	if g_player.chaos_free_count >= free_count then
		-- 		g_showTipsById(1739)
		-- 		return
		-- 	end
		-- 	-- g_openDlgWithName("UIShopBuy", nil, {
		--  --    	max_buy = buy_count,
		--  --    	price = g_tab("TAB_PurchaseTimes",13,"u_Price")[1],
		--  --    	itemId = 2,
		--  --    	costid = 8002,
		--  --    	buy_count = g_player.chaos_buy_count,
		--  --    	-- s_Name = "挑战次数",
		--  --    	num = 1,
		--  --    	from = 'UIChaos'
		--  --    })
		--  	local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
	    --     reader.num = 1
	    --     NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)
		--         self:delayFunc(function ( ... )
		-- 			g_openDlgWithNameMore("UILine", DlgManager._ui,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})
		-- 		end,0.5)
	    -- end,1)
	else
		g_openDlgWithNameMore("UILine", DlgManager._ui,{_type = sender.FightGround,line_type = 13, race = sender.race,level = sender.level})
	end
end

function UIChaosMain:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHAOS_AUTO_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			printLog(reader)
			-- self:updateCount()
			g_openDlgWithName("UIReward",nil,reader.award)
		
			if self.raceData then
				self.raceData.level = reader.curr_layer
			end
			self:stopAllActions()
			self.nodes.ListView_list:removeAllChildren()
			-- g_createListViewItem(self,self.nodes.ListView_list,1,self.level,self.nodes.Panel_list,handler(self,self.drawList))
			local jumpindex = 1
			for i,v in ipairs(self.level) do
				local Panel_list = self.nodes.Panel_list:clone()
				Panel_list.data = v
				if v.Level == self.raceData.level + 1 then
					jumpindex = i
				end
				self:drawList(Panel_list)
				self.nodes.ListView_list:pushBackCustomItem(Panel_list)
			end
			self.nodes.ListView_list:jumpToItem(jumpindex-1,cc.p(0.5,0.55),cc.p(self.nodes.Panel_list:getAnchorPoint()))
			self:updateCount()
		end
	elseif msgId == msg_pb.MSGID_CHAOS_LEVEL_AUTO_RESP and reader.returncode == 0 then
		g_award(reader)
		self:updateCount()

	elseif msgId == msg_pb.MSGID_CHAOS_BATTLE_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_INIT_REQ)
	elseif msgId == msg_pb.MSGID_CHAOS_INIT_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(reader.race) do
				if v.race == self.raceData.race then
					self.raceData.level = v.level
					if v.level > self.raceData.maxlevel then
						self.raceData.maxlevel = v.level
					end
				end
			end
			self:stopAllActions()
			self.nodes.ListView_list:removeAllChildren()
			-- g_createListViewItem(self,self.nodes.ListView_list,1,self.level,self.nodes.Panel_list,handler(self,self.drawList))
			local jumpindex = 1
			for i,v in ipairs(self.level) do
				local Panel_list = self.nodes.Panel_list:clone()
				Panel_list.data = v
				if v.Level == self.raceData.level + 1 then
					jumpindex = i
				end
				self:drawList(Panel_list)
				self.nodes.ListView_list:pushBackCustomItem(Panel_list)
			end
			self.nodes.ListView_list:jumpToItem(jumpindex-1,cc.p(0.5,0.55),cc.p(self.nodes.Panel_list:getAnchorPoint()))
			self:updateCount()
		end
	elseif msgId == msg_pb.MSGID_CHAOS_BUY_COUNT_RESP then
		if reader.returncode == 0 then
			-- if self.mopCount then
				-- local reader = chaos_pb.MSG_CHAOS_AUTO_REQ()
		  --       reader.race = self.level[1].Race
		  --       reader.num = 1
		  --       NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_AUTO_REQ,reader)
			-- else
				self:updateCount()
			-- end
		end
	elseif msgId == msg_pb.MSGID_RECHARGE_GETRECHARGELIST_RESP then 
		self:updateCount()
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP and reader.returncode == 0 then 
		self:updateCount()
	elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
	end
end

return UIChaosMain