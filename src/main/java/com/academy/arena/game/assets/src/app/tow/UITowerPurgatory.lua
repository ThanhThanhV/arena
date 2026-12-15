local UITowerPurgatory = class("UITowerPurgatory",UIBase)

function UITowerPurgatory:onInit()
    self.csbPath = "res/ccs/UITowerPurgatory.csb"
	self:createNode()
	
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    
    self.ListView_tower = g_seekWidgetByName(self._root,"ListView_tower")
    self.Panel_tower = g_seekWidgetByName(self._root,"Panel_tower")
    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addCount))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.showRank))
	self.Button_rewards = g_seekWidgetByName(self._root,"Button_rewards",handler(self,self.showReward))
	self.Button_instr = g_seekWidgetByName(self._root,"Button_instr",handler(self,self.openHelp))
	self.Button_road = g_seekWidgetByName(self._root,"Button_road",handler(self,self.openRoad))
	self.Button_star = g_seekWidgetByName(self._root,"Button_star",handler(self,self.openStar))
	g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openFund))
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}
    -- self:drawBaseInfo()
    local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 8)
	if data then
		self.nodes.Button_fund:hide()
		for k,m in ipairs(data.rule) do
			if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
				self.nodes.Button_fund:show()
				break
			end
		end
	end
	self:addReddot(self.__cname, self.nodes.Button_fund, -16, -24, ActivityCache.reddotTowerPurgatoryFund, 1)
	self:addReddot(self.__cname, self.Button_rewards, -16, -24, TowerPurgatoryCache.reddotTowerPurShop, 1)
	self:showReddot()
    
    -- self:drawUI()
	if TowerPurgatoryCache.curlayer+1 <= 3 then
		self.ListView_tower:jumpToBottom()
	else	
		self.ListView_tower:jumpToTop()
	end

	NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_OPEN_REQ)
end

function UITowerPurgatory:openFund()
	g_openUIBySouceType(274)
end

function UITowerPurgatory:closeUI()
	self:showReddot()
	self:close()
	if g_manager:find('UITowerChoice') then
		g_manager:find('UITowerChoice'):updateListView()
	end
end

function UITowerPurgatory:updateRed()
   self:addReddot(self.__cname, self.Button_rewards, -16, -24, TowerPurgatoryCache.reddotTowerPurShop, 1)
end
function UITowerPurgatory:drawBaseInfo()
	local Text_settle = g_seekWidgetByName(self._root,"Text_settle")
	local Text_settle_num = g_seekWidgetByName(self._root,"Text_settle_num")
	local Text_surplus_num = g_seekWidgetByName(self._root,"Text_surplus_num")
	local Text_surplus = g_seekWidgetByName(self._root,"Text_surplus")
	-- if  TowerPurgatoryCache.count > 0 then
		local count = g_getVipCount(90011)
		Text_settle:setString(g_getStrById(1947))
		Text_settle_num:setString( TowerPurgatoryCache.count.."/"..  g_getVipCount(90011))
	-- else
		-- local count = g_getVipCount(90012) --self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1]
		Text_surplus:setString(g_getStrById(526))
		Text_surplus_num:setString(TowerPurgatoryCache.buycount)
	-- end
	
end

function UITowerPurgatory:openStar( ... )
	g_openDlgWithName("UITowerPurStar",DlgManager._ui)
end
function UITowerPurgatory:openRoad( ... )
	g_openDlgWithName("UITowerPurTarget",DlgManager._ui)
end
function UITowerPurgatory:drawUI()
    local minNum = math.max(TowerPurgatoryCache.curlayer+2,3)
	print('minNum',minNum)
	local datas = {}
	local avileng = #g_tabSrc("TAB_PurgatoryTower") - 1
	for i,v in ipairs(g_tabSrc("TAB_PurgatoryTower")) do
		if i <= minNum and i <= avileng then
			local star 
			if i <TowerPurgatoryCache.curlayer+1 then
				if table.indexOf(TowerPurgatoryCache.star1,i) then
					star = 1
				elseif 	table.indexOf(TowerPurgatoryCache.star2,i) then
					star = 2
				else
					star = 3	
				end
			else
				star = 0	
			end
			v.star = star
			table.insert(datas,v)
		end
	end
	
	table.sort( datas,function (a,b)
		return a.id > b.id
    end)
    -- dump(datas)
	self.ListView_tower:stopAllActions()
	self.ListView_tower:removeAllChildren()
	self.ListView_tower.posY = self.ListView_tower:getInnerContainer():getPositionY() + 1

	self:addReddot(self.__cname, self.Button_road, -15, -15, TowerPurgatoryCache.checkReddot, 1)

	for i,v in ipairs(datas) do
                        
		local item = ListCell:create(self.Panel_tower, v, i, 4, handler(self,self.drawFloor))
		self.ListView_tower:pushBackCustomItem(item)
	end
end

function UITowerPurgatory:openHelp( ... )
    g_openDlgWithName("UIRule",nil,{54})
end
function UITowerPurgatory:showRank( ... )
    g_openDlgWithName("UITowerRank",nil,21)
end
function UITowerPurgatory:showReward( ... )
    g_openDlgWithName("UITowerPurShop")
end
function UITowerPurgatory:addCount( ... )
	g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(543), 8002, self.price, 1),function ()
		if TowerPurgatoryCache.buycount <=0 then
			g_showTipsById(887)
			return 
		end
		local reader = tower_pb.MSG_TOWER_PURGATORY_BUY_REQ()
		reader.layer = 0
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_BUY_REQ,reader)	
	end,nil,1)
end
function UITowerPurgatory:update(  )
	if self.ListView_tower then
		local innerSize = self.ListView_tower:getInnerContainerSize()
        local listviewSize = self.ListView_tower:getContentSize()
        local direct = self.ListView_tower:getDirection()
        local posY = self.ListView_tower:getInnerContainer():getPositionY()
        if posY ~= self.ListView_tower.posY then
	        for i,item in ipairs(self.ListView_tower:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.ListView_tower.posY = self.ListView_tower:getInnerContainer():getPositionY()
        end
    end
end



function UITowerPurgatory:lookPlayer(sender)
	g_look_other_player(sender.data)
end
function UITowerPurgatory:fight(sender)
dump(sender.data)
	if TowerPurgatoryCache.curlayer < sender.data.layer then
		g_showTipsById(1973)
		return 
	end
	if sender.data.playerid == g_player.id then
		-- g_showTipsById()
		return 
	end
	local reader = tower_pb.MSG_TOWER_PURGATORY_OCC_REQ()
	reader.playerid = sender.data.playerid
	reader.layer = sender.data.layer
	NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_OCC_REQ,reader)
end

function UITowerPurgatory:drawFloor(item)
	-- if not item or not item.root then
	-- 	return 
	-- end
	local ListView_heros = g_seekWidgetByName(item,"ListView_heros")
	local data = item.data
	
	
	local star = data.star
	print(star,"--=-=-=-=-=-=-=-=-=-=-=-")
	-- dump(data)
	local Text_layers = g_seekWidgetByName(item,"Text_layers")
	Text_layers:setString(data.s_Name)
	local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()

	local Button_challenge = g_seekWidgetByName(item,"Button_challenge")
	if not Button_challenge then
		Button_challenge = g_seekWidgetByName(item,"Button_challenge_"..item.index)
	end
	Button_challenge:hide()
	self:addTouchEventListenerWithType(Button_challenge, handler(self,self.openLine))
	local Panel_lord = g_seekWidgetByName(item,"Panel_lord")
    if data.IsMaster == 0 then
		Panel_lord:hide()
	else
		Panel_lord:hide()
		local Image_head = g_seekWidgetByName(item,"Image_head",handler(self,self.lookPlayer))
		local Text_name = g_seekWidgetByName(item,"Text_name")
		local Button_message = g_seekWidgetByName(item,"Button_message",handler(self,self.fight))
		local Text_lord = g_seekWidgetByName(item,"Text_lord")
		for i,v in ipairs(TowerPurgatoryCache.occlist) do
			if v.layer == data.id then
				Panel_lord:show()
				print(v.headframe,v.headid,v.layer,v.lv)
				g_setPlayerIcon(self,Image_head,v.headid,v.headframe,nil,v.lv)
				Text_name:setString(v.name)
				if TowerPurgatoryCache.curlayer < v.layer then
					Button_message:setBright(true)
				end
				if v.playerid == g_player.id then
					Button_message:hide()
				end
				Button_message.data = v
				Image_head.data = v
				break
			end
		end
    end
	Button_challenge:setName("Button_challenge_"..item.index)
	Button_challenge.data = data
	local Button_raiding = g_seekWidgetByName(item,"Button_raiding",handler(self,self.raidingFunc)):hide()
	Button_raiding.layer = item.data.id
	Button_raiding.index = 1
	Button_raiding.data = data
	local Button_raiding_cost = g_seekWidgetByName(item,"Button_raiding_cost",handler(self,self.raidingFunc)):hide()
	Button_raiding_cost.layer = item.data.id
	Button_raiding_cost.index = 2
	Button_raiding_cost.data = data
	g_seekWidgetByName(item,"Text_challenge")
	g_seekWidgetByName(item,"Text_raiding")
	g_seekWidgetByName(item,"Text_raiding_cost_num")
	local Text_raiding_cost = g_seekWidgetByName(item,"Text_raiding_cost")
	local Image_celebrity_bg = g_seekWidgetByName(item,"Image_celebrity_bg")
	g_seekWidgetByName(item,"Text_message")
	-- local Button_message = g_seekWidgetByName(item,"Button_message",handler(self,self.lookLayerInfo))
	-- Button_message.layer = item.data.id

	local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	local price = u_Price[TowerPurgatoryCache.curlayer+1] or u_Price[#u_Price]
	self.price = price                                           
    Text_raiding_cost:setString(price)
    for i=1,3 do
        local grayStar = g_seekWidgetByName(item,"Image_star_dark_"..i):hide()
        local lightStar = g_seekWidgetByName(item,"Image_star_light_"..i):hide()
        if i<= star  then
            grayStar:hide()
            lightStar:show()
        else
			grayStar:show()
            lightStar:hide()
        end
    end
	if item.data.id == TowerPurgatoryCache.curlayer+1 then -- 当前
		Button_challenge:show()
	elseif item.data.id > TowerPurgatoryCache.curlayer+1 then -- 下一关 锁住
		Image_mask:show()
	else
		if item.data.id == TowerPurgatoryCache.curlayer and TowerPurgatoryCache.count > 0 then
			self:addReddot(self.__cname, Button_raiding, -10, -6, PlayerCache.reddotTowerSweep, 1)
			self:showReddot()
        end
        if star == 3 then
            if TowerPurgatoryCache.count <= 0  then
                Button_raiding_cost:show()
            else 
                Button_raiding:show()
                if TowerPurgatoryCache.count > 0 then
            		self:addReddot(self.__cname, Button_raiding, -10, -6, nil, 1, nil, nil, 'noinsert')
                end	
			end
			
        else
			Button_challenge:show() 
			

			
        end
		
		g_loadTextureByCode(Image_celebrity_bg,"res/icon/UITower/tower_2.png",self)
    end
   
	ListView_heros:removeAllChildren()
	ListView_heros:hide()
	if not Image_mask:isVisible() and star < 3 then
		for i,v in ipairs(data.u_Monster) do
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero.data = v
			self:drawHero(Panel_hero)
			ListView_heros:pushBackCustomItem(Panel_hero)
		end
		ListView_heros:show()
	end

    
end
function UITowerPurgatory:drawHero(item)
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Panel_hero_hold = g_seekWidgetByName(item,"Panel_hero_hold")
	local Image_type = g_seekWidgetByName(item,"Image_type")
	local Text_hero_lv = g_seekWidgetByName(item,"Text_hero_lv")
	local monsterData = item.data
	local monsterId = item.data[1]
	local monsterTabData = g_tab("TAB_Monster",monsterId)
	local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	animation:addTo(Panel_hero_hold)
	animation:setScale(0.3)
	animation:setPosition(Panel_hero_hold:getContentSize().width/2,0)
	animation:setAnimation(0,"holdon",true)
	Text_hero_lv:setString("Lv "..monsterTabData.Level)
	Image_type:loadTexture(self.raceImgs[monsterTabData.HeroRace],1)
end

function UITowerPurgatory:openLine(sender)
    g_openDlgWithName("UITowerPurMass",DlgManager._ui,{data = sender.data})
end
function UITowerPurgatory:raidingFunc(sender)
	-- if TowerPurgatoryCache.buycount <=0 then
	-- 	g_showTipsById(887)
	-- 	return 
	-- end
	-- if TowerPurgatoryCache.buycount  > 0 then
	-- 	if self.price and 	ItemCache.getItemCount(8002)<self.price	then
	-- 		g_showItemNotEnough(8002)
	-- 		return 
	-- 	end
	-- end
	-- local fuc = function()
		
        
        
	-- end
	-- self.index = sender.index
	-- if sender.index == 2 then
		
	-- g_openDlgWithName("UISureAgain"):setData( string.format( g_getStrById(908),8002,self.price,TowerPurgatoryCache.buycount),function ()
    --     local reader = tower_pb.MSG_TOWER_PURGATORY_BUY_REQ()
	-- 	reader.layer = sender.layer
	-- 	self.layer = sender.layer
    --     NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_BUY_REQ,reader)	
    -- end,nil,1)
    -- else
    --     local reader = tower_pb.MSG_TOWER_PURGATORY_AUTO_REQ()
    --     reader.layer = sender.layer
    --     NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_AUTO_REQ,reader)	
	-- end
		local fuc = function()
			local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	        local price = u_Price[TowerPurgatoryCache.curlayer+1] or u_Price[#u_Price]
	        self.price = price   
	        if TowerPurgatoryCache.buycount  > 0 then
	            if self.price and   ItemCache.getItemCount(8002) < self.price   then
	                g_showItemNotEnough(8002)
	                return 
	            end
	        else
	            g_showTipsById(887)
	            return 
	        end
	        g_openDlgWithName("UISureAgain"):setData( string.format( g_getStrById(908),8002,self.price,TowerPurgatoryCache.buycount),function ()
	            local reader = tower_pb.MSG_TOWER_PURGATORY_BUY_REQ()
	            reader.layer = sender.data.id
	            self.layer = sender.data.id
		            NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_BUY_REQ,reader) 
	        end,nil,1)
		end
	    if TowerPurgatoryCache.count <= 0 then
	        fuc()
	        return
	    end
		if sender.index == 2 or sender.index == 1 then
	        local reader = tower_pb.MSG_TOWER_PURGATORY_AUTO_REQ()
	        reader.layer = sender.data.id
	        NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_AUTO_REQ,reader)
	        return
	    else
			g_openDlgWithName("UITowerPurMass",DlgManager._ui,{data = sender.data})
		end
end

function UITowerPurgatory:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_PURGATORY_OPEN_RESP and reader.returncode == 0 then
		self:drawBaseInfo()
		self:drawUI()
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_AUTO_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			TowerPurgatoryCache.count = reader.count
			TowerPurgatoryCache.buycount = reader.buycount
			self:drawBaseInfo()
			self:drawUI()
			g_award(reader)
			-- self:showReddot()
        end
    elseif   msgId == msg_pb.MSGID_TOWER_PURGATORY_BUY_RESP then  
        if reader.returncode == 0 then
			TowerPurgatoryCache.count = reader.count
			TowerPurgatoryCache.buycount = reader.buycount
			self:drawBaseInfo()
			self:drawUI()
			-- self:showReddot()
		end
		if self.layer then
	        local reader = tower_pb.MSG_TOWER_PURGATORY_AUTO_REQ()
	        reader.layer = self.layer
	        NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_AUTO_REQ,reader)	
	        self.layer = nil
	    end
	elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_RESP then
		if reader.returncode == 0 then

			local battleData = UILine:getBattleData(reader)
            -- FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_100, battleData.def.name, g_player.name, battleData.def.name, reader.award, {})
            -- FightCache.setBattleData(battleData,1,1)
			if battleData.returncode == 1  then
				TowerPurgatoryCache.curlayer = TowerPurgatoryCache.curlayer + 1
				-- self:drawBaseInfo()
				-- self:drawUI()
				-- self:showReddot()
				NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_STAR_REQ)
			end
            -- g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_100,line_type = 1,reader = reader, battleData = battleData ,layer = self.data.id})
		end
	elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_STAR_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawUI()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_OCC_RESP then
		if reader.returncode == 0 then
			local battleData = UILine:getBattleData(reader)
			FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_2002, g_player.name, battleData.def.name, battleData.def.name, reader.award, {})
			FightCache.setBattleData(battleData,1,1)
			local data = {}
			data.playerid = reader.occ.playerid
			data.name = reader.occ.name
			data.lv = reader.occ.lv
			data.headframe = reader.occ.headframe
			data.headid = reader.occ.headid
			data.modelid = reader.occ.modelid
			data.fightpower = reader.occ.fightpower
			data.layer = reader.occ.layer
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2002,line_type = 1,reader = reader, battleData = battleData ,layer =  reader.occ.layer})
			
			if battleData.returncode==1 then
				for i,v in ipairs(TowerPurgatoryCache.occlist) do
					print(data.layer,v.layer)
					if v.layer == data.layer then
						TowerPurgatoryCache.occlist[i] = data
						break
					end
				end
				for i,v in ipairs(self.ListView_tower:getItems()) do
					if v.data.id == data.layer then
						v.root.data = v.data
						v.root.index = v.index
						self:drawFloor(v.root)
						break
					end
				end
			end

		end
		self:showReddot()
    end    
end
function UITowerPurgatory:onExit( ... )
	if g_manager:find("UITowerChoice") then
		g_manager:find("UITowerChoice"):setList()
	end
end
return UITowerPurgatory