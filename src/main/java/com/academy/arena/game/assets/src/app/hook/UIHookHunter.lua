
local UIHookHunter = class("UIHookHunter",UIBase)

function UIHookHunter:onInit()
	self.csbPath = "res/ccs/UIHookHunter.csb"
	self:createNode()
	self.Image_fight_front = g_seekWidgetByName(self._root,"Image_fight_front")
	self.Image_fight_up_1 = g_seekWidgetByName(self._root,"Image_fight_up_1")
	self.Image_fight_up_2 = g_seekWidgetByName(self._root,"Image_fight_up_2")
	self.Image_fight_down_1 = g_seekWidgetByName(self._root,"Image_fight_down_1")
	self.Image_fight_down_2 = g_seekWidgetByName(self._root,"Image_fight_down_2")

    self.Panel_run = g_seekWidgetByName(self._root,"Panel_run")
	self.Image_fight_down_1:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
	self.Image_fight_down_2:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
	self.Panel_enemy_fronts = {
		g_seekWidgetByName(self._root,"Panel_enemy_front_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_front_2"),
	}
	self.Panel_enemy_centers = {
		g_seekWidgetByName(self._root,"Panel_enemy_center_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_center_2")
	}
	self.Panel_center = g_seekWidgetByName(self._root,"Panel_center")
	self.bgWidth = 2180
	self.Panel_heros = {}
	for i=1,18 do
		self.Panel_heros[i] = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		self.Panel_heros[i].initPos = cc.p(self.Panel_heros[i]:getPosition())
		local order = (i%3)
		if order == 0 then
			order = 3
		end
		order = order*10
		self.Panel_heros[i].initLocalZOrder = order
		self.Panel_heros[i]:setLocalZOrder(order)
	end

	local effect  = GameEffect.createEffect(self,4,228,nil,nil,false,true)
    effect:addTo(self.nodes.Panel_stop_effect)
	effect:setPosition(self.nodes.Panel_stop_effect:getContentSize().width/2,0)
	effect:setAnimation(0,"animation",true)

	local effectOpen = GameEffect.createEffect(self,4,235,nil,nil,false,true)
	 effectOpen:addTo(self.nodes.Panel_open_effect)
	effectOpen:setPosition(self.nodes.Panel_open_effect:getContentSize().width/2,self.nodes.Panel_open_effect:getContentSize().height/2)
	effectOpen:setAnimation(0,"animation",false)
	effectOpen:setScale(2.7)


	self:addTouchEventListenerWithType(self.nodes.Text_look_hurt, handler(self, self.onBtnClickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.onBtnClickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_sweep, handler(self, self.onBtnClickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_fund, handler(self, self.onBtnClickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.onBtnClickHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.onBtnClickHandler))

	local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 31)
	if data then
		self.nodes.Button_fund:hide()
		for k,m in ipairs(data.rule) do
			if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
				self.nodes.Button_fund:show()
				break
			end
		end
	end
	
	self.monsterShowTime = 1.8
	self.alongTime = g_tab("TAB_GlobleValue",10003,"Value")
	self.bubbleShowTime = g_tab("TAB_GlobleValue",10002,"Value")
	self.lastMonsterShow = g_server_time - 2.8
	self.isInFight = false
	NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_LIST_REQ)
	self._floor = math.min(PlayerCache.htrialRecord.floor, #g_tabSrc('TAB_HunterTrial'))

	self:addReddot(self.__cname, self.nodes.Button_sweep, -16, -24, function()
		return PlayerCache.htrialRecord.auto_challenge < g_tab("TAB_GlobleValue", 10337, 'Value')
	end, 1)
	self:addReddot(self.__cname, self.nodes.Button_fund, -16, -24, ActivityCache.reddotHookhunterFund, 1)
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -24, ActivityCache.reddotHookhunterGift, 1)
	self:showReddot()

	self:drawMap()
	self:drawUI()
	self:bgActions()
	self:bgupActions()
	self:drawHeros()
	self:noCounts()
end

function UIHookHunter:noCounts()
	if PlayerCache.htrialRecord.challenge_count >= g_tab("TAB_GlobleValue", 10334, 'Value') then
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
			-- self.nodes.Image_stop:hide()
			self.nodes.Panel_stop_effect:hide()
		else
			-- self.nodes.Image_stop:show()
			self.nodes.Panel_stop_effect:show()
			self:paseBgAciton()
			for i,v in ipairs(self.Panel_heros) do
				v:stopAllActions()
				v:removeAllChildren()
				v:setPosition(v.initPos)
			end
		end
	else
		self.nodes.Panel_stop_effect:hide()
		-- self.nodes.Image_stop:hide()
	end
end

function UIHookHunter:drawUI()
	local u_Price = g_tab("TAB_PurchaseTimes",21,"u_Price")
	local price = u_Price[PlayerCache.htrialRecord.buy_auto_challenge+1] or u_Price[#u_Price]
	if self._floor > 1 then
		self.nodes.Panel_sweep:show()
	else
		self.nodes.Panel_sweep:hide()
	end
	if PlayerCache.htrialRecord.auto_challenge >= g_tab("TAB_GlobleValue", 10337, 'Value') then
		-- self.nodes.Image_cost_item:show()
		-- self.nodes.Text_cost_num:setString(price)
		-- self.nodes.Text_buy_num:setColor(cc.c3b(0,255,5))
		-- self.nodes.Text_buy_num:setString((#u_Price - PlayerCache.htrialRecord.buy_auto_challenge)..'/'..#u_Price)
		-- if #u_Price <= PlayerCache.htrialRecord.buy_auto_challenge then
		-- 	self.nodes.Text_buy_num:setColor(g_convertColor('#FF221D'))
		-- end
		self.nodes.Panel_sweep:hide()
	else
		self.nodes.Image_cost_item:hide()
		self.nodes.Text_buy_num:setString((g_tab("TAB_GlobleValue", 10337, 'Value') - PlayerCache.htrialRecord.auto_challenge) ..'/'.. g_tab("TAB_GlobleValue", 10337, 'Value'))
		self.nodes.Text_buy_num:setColor(cc.c3b(0,255,5))
		if g_tab("TAB_GlobleValue", 10337, 'Value') <= PlayerCache.htrialRecord.auto_challenge then
			self.nodes.Text_buy_num:setColor(g_convertColor('#FF221D'))
		end
	end
	self.nodes.Text_title:setString(string.format(g_getStrById( 614), self._floor))
	self.nodes.Text_time_num:setColor(cc.c3b(0,255,5))
	self.nodes.Text_time_num:setString((g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count)..'/'..g_tab("TAB_GlobleValue", 10334, 'Value'))
	if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
		self.nodes.Text_time_num:setColor(g_convertColor('#FF221D'))
	end
	self.nodes.Text_time_tips:setString(string.format(g_getStrById(3774), g_tab("TAB_GlobleValue", 10335, 'Value')))
	if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
		self.nodes.Text_time_tips:setString('')
		self.nodes.Text_time:setString('')
		self.nodes.Text_time_num:setString('')
	end
	if PlayerCache.htrialRecord.floor > #g_tabSrc('TAB_HunterTrial') then
		self.nodes.Text_challenge:setString(g_getStrById(1677))
		self.nodes.Image_level_bg:hide()
		self.nodes.Text_title:setString('')
		g_gray(self.nodes.Button_challenge)
	end
end

function UIHookHunter:drawRank()  				
	self.nodes.ListView_hurt_rank:removeAllChildren()	
	table.sort(self.rankdata.list, function(a, b)	
		if a.floor ~= b.floor then
			return a.floor > b.floor
		end
	end)
	local list = {}
	for i,v in ipairs(self.rankdata.list) do
		if v.floor > 0 then
			table.insert(list, v)
		end
	end
	for i,ranker in ipairs(list) do
		if i < 4 then
			local Panel_player_level = self.nodes.Panel_player_hurt:clone()
			local Image_rank_num = g_seekWidgetByName(Panel_player_level, 'Image_rank_num')
			Image_rank_num:loadTexture('number_'..i..'.png', 1)
			local Text_player_name = g_seekWidgetByName(Panel_player_level, 'Text_player_name')
			Text_player_name:setString(g_name_decode( ranker.name))
			local Text_level_num = g_seekWidgetByName(Panel_player_level, 'Text_hurt_num')
			Text_level_num:setString(string.format(g_getStrById(614), ranker.floor))
			Panel_player_level:setPositionY(Panel_player_level:getContentSize().height * (i-1))
			self.nodes.ListView_hurt_rank:addChild(Panel_player_level)
		else
			break
		end
	end
	if #list > 0 then
		self.nodes.ListView_hurt_rank:show()
		self.nodes.Text_no:hide()
	else
		self.nodes.ListView_hurt_rank:hide()
		self.nodes.Text_no:show()
	end
end

function UIHookHunter:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		g_award(reader)
		self:drawUI()
	elseif msgid == msg_pb.MSGID_HUNTERTRIAL_BUY_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		self:drawUI()
	elseif msgid == msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_RESP and reader.returncode == 0 then
		self._floor = math.min(PlayerCache.htrialRecord.floor, #g_tabSrc('TAB_HunterTrial'))
		if self.rankdata and self.rankdata.list then
			for i,v in ipairs(self.rankdata.list) do
				if v.playerid == g_player.id then
					v.floor = self._floor - 1
					break
				end
			end
		end
		self:drawRank() 
		self:drawUI()
		self:noCounts()

	elseif msgid == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then
		local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 31)
		if data then
			self.nodes.Button_fund:hide()
			for k,m in ipairs(data.rule) do
				if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
					self.nodes.Button_fund:show()
					break
				end
			end
		end

	elseif msgid == msg_pb.MSGID_HUNTERTRIAL_LIST_RESP and reader.returncode == 0 then
		self.rankdata = reader
		self:drawRank()
	end
end

function UIHookHunter:onBtnClickHandler(sender)
	if sender == self.nodes.Text_look_hurt then
		g_openDlgWithName('UIHookHunterRank', nil, {rankdata = self.rankdata})

	elseif sender == self.nodes.Button_shop then
		g_openDlgWithName('UIHookHunterShop')

	elseif sender == self.nodes.Button_sweep then
		if PlayerCache.htrialRecord.auto_challenge >= g_tab("TAB_GlobleValue", 10337, 'Value') then
			local u_Price = g_tab("TAB_PurchaseTimes",21,"u_Price")
			local price = u_Price[PlayerCache.htrialRecord.buy_auto_challenge+1] or u_Price[#u_Price]
			if PlayerCache.htrialRecord.buy_auto_challenge >= #u_Price then
				return g_showTipsById(887)
			end
			if g_player.diamond < price then
				return g_showItemNotEnough(8002)
			end
			-- g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(2112), 8002, price), function()
			-- 	NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_BUY_AUTO_CHALLENGE_REQ)
			-- 	-- g_openDlgWithName('UIHookHunterSweep')
			-- end, nil, 1)
            NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_REQ)
		else
			-- g_openDlgWithName('UIHookHunterSweep')
			NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_REQ)
		end

	elseif sender == self.nodes.Button_fund then
		g_openUIBySouceType(256)

	elseif sender == self.nodes.Button_challenge then
		if g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count > 0 then
			g_openDlgWithName('UIHookHunterFight')
		elseif self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
			g_openDlgWithName('UIHookHunterFight')
		else
			g_showTipsById(3789)
		end

	elseif sender == self.nodes.Button_back then
		g_jump_UIHook_check_cache()
		self:close()
	end	
end	

function UIHookHunter:drawHeros()
	if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
		else
			return
		end
	end
	for i,v in ipairs(self.Panel_heros) do
		v:removeAllChildren()
		v:setPosition(v.initPos)
		v:stopAllActions()
	end
	self.isInFight = false
	self.fightIndex = 1
	self:continueBgAciton()
	self.lastMonser = nil
	self.monsters = {}
	self.heros = {}
	local lineHero = g_player.lineups[1][1]
	local haveFormation = false
	for i,v in ipairs(lineHero.heroid) do
		if v ~= 0 then
			haveFormation = true
		end
	end
	if not haveFormation then
		local heroData = HeroCache.getFightMaxHero()
		local hero = HookHero:create({heroData = heroData,isFlipX = 1,parentPos = self.Panel_heros[2].initPos,initOrder = 2*10,fightUI = self,position = 2})
		hero:setPositionX(self.Panel_heros[2]:getContentSize().width/2)
		self.Panel_heros[2]:addChild(hero)
		self.Panel_heros[2].hero = hero
		self.heros[1] = hero
	else
		local poses = {2,4,6}

		local heroids = {}
		for i,v in ipairs(lineHero.heroid) do
			if v ~=0 and HeroCache.getHeroInfo(v) then
				table.insert(heroids,v)
			end
		end
		self:delayFunc(function ( ... )
			self:drawHerosIndex(1,heroids)
		end)
	end
end

function UIHookHunter:drawHerosIndex(i,heroids)
	local poses = {2,4,6}
	local index = poses[i]
	if not index then
		return
	end
	if heroids[i] then
		local heroData = HeroCache.getHeroInfo(heroids[i])
		local hero = HookHero:create({heroData = heroData,isFlipX = 1,parentPos = self.Panel_heros[index].initPos,initOrder = 2*10,fightUI = self,position = index})
		hero:setPositionX(self.Panel_heros[index]:getContentSize().width/2)
		self.Panel_heros[index]:addChild(hero)
		self.Panel_heros[index].hero = hero
		self.heros[i] = hero
	end
	self:delayFunc(function ( ... )
		self:drawHerosIndex(i+1,heroids)
	end)
end

function UIHookHunter:paseBgAciton( ... )
	self.Image_fight_down_2:pause()
	self.Image_fight_down_1:pause()
	self.Image_fight_up_1:pause()
	self.Image_fight_up_2:pause()
end

function UIHookHunter:continueBgAciton( ... )
	self.Image_fight_down_2:resume()
	self.Image_fight_down_1:resume()
	self.Image_fight_up_1:resume()
	self.Image_fight_up_2:resume()
end

function UIHookHunter:getThreeMonster(u_MonsterShow,monsterDatas)
	local data = table.clone(u_MonsterShow)
	local index = math.random(1,#data)
	table.insert(monsterDatas,data[index])
	table.remove(data,index)
	if #monsterDatas == 3 then
		return monsterDatas
	else
		return self:getThreeMonster(data,monsterDatas)
	end
end

function UIHookHunter:playItemGetAction(empty)

end

function UIHookHunter:monsterShow( ... )
	if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
		else
			return
		end
	end
	self.monsters = {}
	local u_MonsterShow = g_tab('TAB_HunterTrial', self._floor, 'u_Monster')
	dump(u_MonsterShow)
	local monsterDatas = {}
	monsterDatas = self:getThreeMonster(u_MonsterShow,monsterDatas)
	local pos = nil
	if GAME_NAME == "xiyou" then
		pos = {14,13,15}
	else
		pos = {11,13,15}
	end
	dump(monsterDatas)
	for i,v in ipairs(monsterDatas) do
		local hero = HookHero:create({heroData = {configid = v[1],lv = 1},isFlipX = -1,parentPos = self.Panel_heros[pos[i]].initPos,initOrder = pos[i]*10,fightUI = self,position = pos[i]})
		hero:setPositionX(self.Panel_heros[pos[i]]:getContentSize().width/2)
		self.Panel_heros[pos[i]]:removeAllChildren()
		self.Panel_heros[pos[i]]:addChild(hero)
		self.Panel_heros[pos[i]].hero = hero
		local call = nil
		if i == #monsterDatas then
			call = cc.CallFunc:create(function ( ... )
				self:fightBegin()
			end)
		end
		hero:moveToFight(call)
		self.monsters[i] = hero
	end
end

function UIHookHunter:getDamage( ... )
	local attack = 0
	for i,v in ipairs(self.heros) do
		local nattack = HeroCache.getHeroAttValue(v.heroData,18) 
		if nattack >= attack then
			attack = nattack
		end
	end

	local minAtt = attack*0.15
	local maxAtt = attack*0.25
	local newAtt = math.random(minAtt,maxAtt)
	newAtt = math.floor(newAtt)
	return -newAtt
end

function UIHookHunter:fightBegin(behitpos)
	self.fightIndex = 1
	self:paseBgAciton()
	for i,v in ipairs(self.Panel_heros) do
		if v.hero and v.hero.holdon then
			v.hero:holdon()
		end
	end
	self:checkNextFight(behitpos)
end

function UIHookHunter:checkNextFight(behitpos)
	if not self.heros[self.fightIndex] then
		self.fightIndex = self.fightIndex -1
	end
	if #self.monsters == 0 then
		-- self:continueBgAciton()
		self.isInFight = false
		self.lastMonsterShow = g_now_time()
		for i,v in ipairs(self.heros) do
			if i == 1 then
				v.hookcontinue = handler(self, self.continueBgAciton)
			end
			v:linkb()
		end
		return
	end
	self:heroAttack(behitpos)
end

function UIHookHunter:heroAttack(behitpos)
	if self.lastMonser then
		self:removeMonster(self.lastMonser.position)
	end
	if #self.monsters == 0 then
		-- self:continueBgAciton()
		self.isInFight = false
		self.lastMonsterShow = g_server_time
		for i,v in ipairs(self.heros) do
			if i == 1 then
				v.hookcontinue = handler(self, self.continueBgAciton)
			end
			v:linkb()
		end
		return
	end
	local index = math.random(1,#self.monsters)
	local monster = self.monsters[index]
	if GAME_NAME == "xiyou" then
		monster = self.Panel_heros[behitpos].hero
		local myPos = {2,4,6}
		local pos = {14,13,15}
		local attackPos = 0
		for i,v in ipairs(pos) do
			if v == behitpos then
				attackPos = myPos[i]
			end
		end
		local attackHero = self.Panel_heros[attackPos].hero
		attackHero.attackMonster = {monster}
		attackHero:playAttack()
		self.fightIndex = self.fightIndex + 1
		self.lastMonser = monster
	else
		if self.heros[self.fightIndex] then
			self.heros[self.fightIndex].attackMonster = {monster}
			self.heros[self.fightIndex]:playAttack()
			self.fightIndex = self.fightIndex + 1
			self.lastMonser = monster
		end
	end
end

function UIHookHunter:removeMonster(position)
	for i=1,#self.monsters do
		if self.monsters[i] and self.monsters[i].position == position then
			table.remove(self.monsters,i)
			self.Panel_heros[position].hero = nil
		end
	end
end

function UIHookHunter:update()
	if g_manager:find("UIHookFunction") then
		g_manager:find("UIHookFunction"):hide()
	end
	if g_is_game_back_in then
		return
	end
	
	if not self.isInFight and g_server_time - self.lastMonsterShow >= self.monsterShowTime then
		self.isInFight = true
		self:monsterShow()
	end
end

function UIHookHunter:onExit()
	if g_manager:find("UIHook") then
		g_openDlgWithName("UIHookFunction",DlgManager._ui )
	end
end

function UIHookHunter:drawMap( ... )
	
	self.currMap = g_tab('TAB_HunterTrial', self._floor, 'MapID')
	g_loadTextureByCode(self.Image_fight_front,"res/map/map_front_" .. self.currMap ..".png",self)

	g_loadTextureByCode(self.Image_fight_up_1,"res/map/map_up_" .. self.currMap ..".png",self)
	g_loadTextureByCode(self.Image_fight_up_2,"res/map/map_up_" .. self.currMap ..".png",self)
	
	g_loadTextureByCode(self.Image_fight_down_1,"res/map/map_down_" .. self.currMap ..".png",self)
	g_loadTextureByCode(self.Image_fight_down_2,"res/map/map_down_" .. self.currMap ..".png",self)
end

function UIHookHunter:bgActions()
	if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
		else
			return
		end
	end
	local move0 = cc.MoveTo:create(12,cc.p(-2180,self.Image_fight_down_1:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_down_1:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_1:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_down_1:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_down_1:runAction(seq)


	local move0 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_2:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_down_2:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_2:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_down_2:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_down_2:runAction(seq)
end

function UIHookHunter:bgupActions()
	if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
		else
			return
		end
	end
	local move0 = cc.MoveTo:create(60,cc.p(-2180,self.Image_fight_up_1:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_up_1:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_1:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_up_1:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_up_1:runAction(seq)


	local move0 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_2:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_up_2:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_2:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_up_2:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_up_2:runAction(seq)

end

return UIHookHunter
