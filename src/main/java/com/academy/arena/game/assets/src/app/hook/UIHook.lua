local UIHook = class("UIHook",UIBase)

function UIHook:onInit()
	self.csbPath = "res/ccs/UIHook.csb"
	local plistPath = g_getdecode("res/plist/".. self.__cname .. ".plist")
	local plistPng = g_getdecode("res/plist/".. self.__cname .. ".png")
	display.removeSpriteFrames(plistPath, plistPng)
	self:createNode()
	self.Image_fight_front = g_seekWidgetByName(self._root,"Image_fight_front")

	self.Image_fight_up_1 = g_seekWidgetByName(self._root,"Image_fight_up_1")
	self.Image_fight_up_2 = g_seekWidgetByName(self._root,"Image_fight_up_2")
	
	self.Image_fight_down_1 = g_seekWidgetByName(self._root,"Image_fight_down_1")
	self.Image_fight_down_2 = g_seekWidgetByName(self._root,"Image_fight_down_2")

    self:drawMap()
	self.Button_fast = g_seekWidgetByName(self._root,"Button_fast",handler(self,self.fastFight))
	self.Panel_offline_effect = g_seekWidgetByName(self._root,"Panel_offline_effect",handler(self,self.receiveBox))
	
	-- self.Button_lineup = g_seekWidgetByName(self._root,"Button_lineup",handler(self,self.openStrong))
	self.offline_effect = GameEffect.createEffect(self,4,8,nil,nil,false,false)
    self.offline_effect:addTo(self.Panel_offline_effect)
    self.offline_effect:setPosition(self.Panel_offline_effect:getContentSize().width/2,self.Panel_offline_effect:getContentSize().height/2)
    self.Panel_run = g_seekWidgetByName(self._root,"Panel_run")
	self:updateCatAction()
	self.vipHookTimeData = {}
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == 30000 then
			table.insert( self.vipHookTimeData,v )
		end
	end
	self.vipHookTime = self.vipHookTimeData[g_player.vipLv+1].u_Configure[1]*60*60
	self.LoadingBar_offline = g_seekWidgetByName(self._root,"LoadingBar_offline")
	self.Text_offline_time = g_seekWidgetByName(self._root,"Text_offline_time")
	self.Image_fight_down_1:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
	-- self.Image_fight_down_1:setContentSize(self.Image_fight_down_1:getContentSize().width,self.Image_fight_down_1:getContentSize().height)
	self.Image_fight_down_2:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
	-- self.Image_fight_down_2:setContentSize(self.Image_fight_down_2:getContentSize().width,self.Image_fight_down_2:getContentSize().height)
	self.Panel_enemy_fronts = {
		g_seekWidgetByName(self._root,"Panel_enemy_front_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_front_2"),
	}
	self.Panel_enemy_centers = {
		g_seekWidgetByName(self._root,"Panel_enemy_center_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_center_2")
	}
	self.Panel_center = g_seekWidgetByName(self._root,"Panel_center")
	self.Panel_fight_begin = g_seekWidgetByName(self._root,"Panel_fight_begin")
	if GAME_NAME == "xiyou" then
    	self.Panel_fight_begin:setLocalZOrder(10)
    end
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
	self.Image_bubbles = {}
	for i =1,3 do
		self.Image_bubbles[i] = g_seekWidgetByName(self._root,"Image_bubble_"..i):hide()
		self.Image_bubbles[i].Text_bubble = g_seekWidgetByName(self._root,"Text_bubble_"..i)
		self.Image_bubbles[i]:setLocalZOrder(210)
	end
	self.Image_item_action = g_seekWidgetByName(self._root,"Image_item_action")
	self.Button_lineup = g_seekWidgetByName(self._root,"Button_lineup",handler(self,self.openLineup))
	if g_is_ios_check then
		self.Button_lineup:hide()
	end 
	self.Button_challenge_next = g_seekWidgetByName(self._root,"Button_challenge_next",handler(self,self.chanllengeNext)):hide()
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.lookDrop))
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.chanllengeNext))
	self.monsterShowTime = 1.8
	self.lastBubbleShowTime = 0
	self.alongTime = g_tab("TAB_GlobleValue",10003,"Value")
	self.bubbleShowTime = g_tab("TAB_GlobleValue",10002,"Value")
	self.lastMonsterShow = socket:gettime() - 2.8
	self.isInFight = false
	self:bgActions()
	self:bgupActions()
	self:drawHeros()
	self:drawBar()
 	self:addReddot(self.__cname, self.nodes.Button_fast, -16, -24, PlayerCache.reddotFastfree, 1)
 	self:addReddot(self.__cname, self.nodes.Button_lineup, -16, -24, HeroCache.reddotStrongerRefer, 1)
 	self:showReddot()
    -- self:showReddot()
    g_scheduleNodeAction( g_manager,function ( ... )
    	AudioUtils.playMusic('afk')
    end,0.1,nil,666)

    self:checkCanIFight()
	self:checkOpen()
	self:addGuideEffect()
	
	self:drawDropInfo()
end

function UIHook:drawDropInfo( ... )
	if GAME_NAME ~= "xiyou" then
		return
	end
	self.dropId = g_tab("TAB_Level",g_player.levelid,"HangUpReward")
    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.receiveReward))
    self.Button_drop_show = g_seekWidgetByName(self._root,"Button_drop_show",handler(self,self.dropShow))
    self.Panel_effect_action = g_seekWidgetByName(self._root,"Panel_effect_action")
    self.drop = {}
    self.dropid = {}
    self.box = {}
    self.boxId = {}
    self.item = {
        8001,8003,8004,8005
    }
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if self.dropId == v.DropID and table.indexOf(self.item,v.DropItemID) then
            self.drop[v.DropItemID] = v
        end
    end
    for i= 1,4 do
        local icon = g_seekWidgetByName(self._root,"Image_icon_"..i)
        
        g_loadTextureByCode(icon,"res/icon/Item/item_"..self.item[i]..".png")     
        local num = g_seekWidgetByName(self._root,"Text_drop_"..i)
        if  self.drop[self.item[i]]   then
            num:setString(self.drop[self.item[i]].MinDropNum.."/m")
        else
            num:setString(0 .."/m") 
        end
    end
end

function UIHook:lookDrop( ... )
	g_openDlgWithName("UIHookDropShow")
end

function UIHook:drawMap( ... )
	if not g_tab("TAB_Level",g_player.levelid + 1,"ChapterId") then
		self.currMap = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid,"ChapterId"), 'MapID')
	else
		self.currMap = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid + 1,"ChapterId"), 'MapID')
	end
	-- print("============",g_tab("TAB_Level",g_player.levelid,"ChapterId"),g_player.levelid)
	g_loadTextureByCode(self.Image_fight_front,"res/map/map_front_" .. self.currMap ..".png",self)

	g_loadTextureByCode(self.Image_fight_up_1,"res/map/map_up_" .. self.currMap ..".png",self)
	g_loadTextureByCode(self.Image_fight_up_2,"res/map/map_up_" .. self.currMap ..".png",self)
	
	g_loadTextureByCode(self.Image_fight_down_1,"res/map/map_down_" .. self.currMap ..".png",self)
	g_loadTextureByCode(self.Image_fight_down_2,"res/map/map_down_" .. self.currMap ..".png",self)
end

function UIHook:checkCanIFight( ... )
	local OpenLevel = g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel")
	if not g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
		self.nodes.Button_challenge_lv:hide()
		self.nodes.Button_challenge:hide()
		self.nodes.Button_challenge_next:hide()
		self.nodes.Button_wait:show()
		g_gray(self.nodes.Button_wait)
	else
	    if g_player.lv < OpenLevel then
	    	self.nodes.Text_can_fight_lv:setString(OpenLevel)
	    	self.nodes.Button_challenge_lv:show()
	    	self.nodes.Button_challenge:hide()
	    	self:addTouchEventListenerWithType(self.nodes.Button_challenge_lv, function()
	    		if  g_player.fast_count > 0 then
	    			g_openDlgWithName("UIFastFighting",DlgManager._ui)
	    			return
	    		end
	    		g_openTips(string.format(g_getStrById(1681), OpenLevel))
	   		end)
	    	self.nodes.Button_challenge:setTouchEnabled(false)
	    	self.nodes.Button_challenge_next:setTouchEnabled(false)
	    else
	    	self.nodes.Button_challenge:show()
	    	self.nodes.Panel_fist_effect:removeAllChildren()
	    	local effect = GameEffect.createEffect(self,4, 131, nil, nil, false, true)
			effect:setPosition(cc.p(self.nodes.Panel_fist_effect:getContentSize().width / 2, self.nodes.Panel_fist_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation",true)
			effect:addTo(self.nodes.Panel_fist_effect)
	    	self.nodes.Button_challenge:setTouchEnabled(true)
	    	self.nodes.Button_challenge_next:setTouchEnabled(true)
	    	self.nodes.Button_challenge_lv:hide()
		end
		self.nodes.Button_wait:hide()
	end
end

function UIHook:addGuideEffect()
	self:remGuideEffect()
	if self.nodes.Button_challenge:isVisible() then
		if g_player.lv >= g_tab("TAB_GlobleValue", 10151, 'Value') and g_player.lv <= g_tab("TAB_GlobleValue", 10152, 'Value') then --出现等级
			local de = cc.DelayTime:create(g_tab("TAB_GlobleValue", 10153, 'Value'))
			local ca = cc.CallFunc:create(function ()
				if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
				else
					if g_manager:find('UIHook') then
						self.time = g_server_time
						self.guideEffect = GameEffect.createEffect(self,4,61,nil,function()
							if self.time + g_tab("TAB_GlobleValue", 10154, 'Value') < g_server_time then
								if self.guideEffect then
									local effect = self.guideEffect.effect
									if effect then
										effect:runAction(cc.Sequence:create(cc.DelayTime:create(0.01),cc.RemoveSelf:create()))
									end
									self.guideEffect = nil
								end
							end
						end,false,true)
						self.guideEffect:setAnimation(0,"animation",true)
						self.guideEffect:addTo(self.nodes.Panel_guide_effect)
						self.guideEffect:setPosition(self.nodes.Panel_guide_effect:getContentSize().width/2,self.nodes.Panel_guide_effect:getContentSize().height/2)
						-- print('创建特效')
					end
				end
			end)
			local se = cc.Sequence:create(de,ca)
			self.nodes.Panel_guide_effect:stopAllActions()
			self.nodes.Panel_guide_effect:runAction(se)
		end
	end
end

function UIHook:remGuideEffect()
	if self.guideEffect then
		local effect = self.guideEffect.effect
		if effect then
			effect:removeFromParent()
		end
		self.guideEffect = nil
		-- print('移除特效')
	end
end

function UIHook:checkOpen()
    if g_tab("TAB_Source",15,"NeedPlayerLv") > g_player.lv then
        -- g_gray(self.Button_fast)
    else
		-- self.Button_rewards:show()  
		-- g_disGray(self.Button_fast)  
    end
    if g_tab("TAB_Source",70,"NeedPlayerLv") > g_player.lv then
        g_gray(self.Button_lineup)
    else
        g_disGray(self.Button_lineup)  
	end
	
	if g_tab("TAB_Source",76,"NeedPlayerLv") > g_player.lv then
		-- g_gray(self.Button_lineup)
		-- self.Panel_offline_effect:hide()
		-- self.nodes.Image_offline_bg:hide()
		-- self.nodes.LoadingBar_offline:hide()
		-- self.nodes.Text_offline_time:hide()
    else
		-- g_disGray(self.Button_lineup)  
		-- self.Panel_offline_effect:show()
		-- self.nodes.Image_offline_bg:show()
		-- self.nodes.LoadingBar_offline:show()
		-- self.nodes.Text_offline_time:show()
	end
end

function UIHook:onEnter( ... )
	g_openDlgWithName("UIHookFunction",DlgManager._ui )
end

function UIHook:drawBar()
	--g_player.hanguprestime = g_now_time()
	local time = g_now_time() - g_player.boxaward_time
	if time >=self.vipHookTime then
		time = self.vipHookTime
	end
	self.LoadingBar_offline:setPercent(100*time/self.vipHookTime)
	self.Text_offline_time:setString(g_getLeaveTimeH(time))
end

function UIHook:playItemGetAction(monster)
	local monsterPos = cc.p(monster:getPosition())
	local worldPos = self.Panel_run:convertToWorldSpace(monsterPos)
	local pos = self.Panel_fight_begin:convertToNodeSpace(worldPos)

    local endPos = cc.p(self.Panel_offline_effect:getPositionX(),self.Panel_offline_effect:getPositionY())
    local datas = g_tab("TAB_Level",g_player.levelid + 1,"u_ShowDrop")
    if not g_tab("TAB_Level",g_player.levelid + 1,"u_ShowDrop") then
    	datas = g_tab("TAB_Level",g_player.levelid,"u_ShowDrop")
    end
    local Panel_items = {}
    local strs = {}
    datas = {8001,8003,8004,8005,8001,8003,8004,8005}
    -- print("-",#datas)
    for i,data in ipairs(datas) do
    	if i > 8  then
    		break
    	end
	    local Panel_item = self.Image_item_action:clone()
	    Panel_item:setPosition(pos)
	    Panel_item:setScale(0.9)
	    self.Panel_fight_begin:addChild(Panel_item,10)
	    local Icon = g_tab("TAB_Item",data,"Icon")
	    g_loadTextureByCode(Panel_item,"res/icon/Item/item_"..Icon..".png",self)
	    Panel_items[i] = Panel_item
    end


    for i,Panel_item in ipairs(Panel_items) do
    	local movex = math.random(-50,50)
    	local movey = math.random(-50,50)
    	local move = cc.MoveBy:create(0.2,cc.p(movex,movey))
    	local delay = cc.DelayTime:create(0)
    	local px1 = movex*2
    	local py1 = movey*2
    	local besizer = cc.BezierTo:create(1,{cc.p(pos.x + px1,pos.y + py1),cc.p(pos.x + px1 / 2,pos.y + py1/2),endPos})
    	local scale = cc.ScaleTo:create(1,0.1)
    	local spa = cc.Spawn:create(besizer,scale)
    	local seq = nil
    	if i == #Panel_items then
    		local cal = cc.CallFunc:create(function ()
    			for k,v in ipairs(Panel_items) do
					v:removeFromParent()
    			end

    			if GAME_NAME == "xiyou" then
					local effect = GameEffect.createEffect(self,4,38)
					effect:setAnimation(0,"animation_4",false)
					effect:setPosition(endPos)
					effect:addTo(self.Panel_fight_begin,11)
				end

    		end)
    		seq = cc.Sequence:create(move,delay,spa,cal)
    	else
    		seq = cc.Sequence:create(move,delay,spa)
    	end
		Panel_item:runAction(seq)
    end

end

function UIHook:chanllengeNext()
	if not g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
	else
		if g_player.lv >= g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
			if g_manager:find("UIHookFunction") then
				g_manager:find("UIHookFunction"):fightBtnHide()
				-- g_manager:find("UIHookFunction"):artifactShow()
				g_manager:find("UIHookFunction"):hide()
				self:delayFunc(function ( ... )
					g_closeDlgWithName("UIHookFunction")
				end,0.2)
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1})
		else
			g_openTips(string.format(g_getStrById(1681), g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel")))
		end
	end
end

function UIHook:fastFight()
	if g_player.lv < g_tab("TAB_Source",15,"NeedPlayerLv") then
		g_openTips(string.format( g_getStrById(7), g_tab("TAB_Source",15,"NeedPlayerLv")))
		return 
	end
	g_openDlgWithName("UIFastFighting",DlgManager._ui)
end

function UIHook:openLineup( ... )
	-- g_openDlgWithName("UILine",DlgManager._view,{_type = 0,line_type = 1})
	g_openDlgWithName("UIStrongerRefer",DlgManager._ui)
end

function UIHook:removeMonster(position)
	for i=1,#self.monsters do
		if self.monsters[i] and self.monsters[i].position == position then
			table.remove(self.monsters,i)
			self.Panel_heros[position].hero = nil
		end
	end
end

function UIHook:getThreeMonster(u_MonsterShow,monsterDatas)
	local data = table.clone(u_MonsterShow)
	local index = math.random(1,#data)
	table.insert(monsterDatas,data[index])
	if GAME_NAME == "xiyou" then
		return monsterDatas
	end
	table.remove(data,index)
	if #monsterDatas == 3 then
		return monsterDatas
	else
		return self:getThreeMonster(data,monsterDatas)
	end
end

function UIHook:drawHerosIndex(i,heroids)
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

function UIHook:drawHeros()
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
		-- local index = 1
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
		-- for i,v in ipairs(poses) do
			-- if heroids[i] then
			-- 	local index = v
			-- 	local heroData = HeroCache.getHeroInfo(heroids[i])
			-- 	local hero = HookHero:create({heroData = heroData,isFlipX = 1,parentPos = self.Panel_heros[index].initPos,initOrder = 2*10,fightUI = self,position = index})
			-- 	hero:setPositionX(self.Panel_heros[index]:getContentSize().width/2)
			-- 	self.Panel_heros[index]:addChild(hero)
			-- 	self.Panel_heros[index].hero = hero
			-- 	self.heros[i] = hero
			-- end
		-- end
		-- for i=1,5 do	
		-- 	local line = g_tab("TAB_Arrangment",1)
		-- 	local pos = line.u_Point[i]
		-- 	local heroid = lineHero.heroid[pos]
		-- 	if heroid ~= 0 then
		-- 		local herodata = HeroCache.getHeroInfo(heroid)
		-- 		local hero = HookHero:create({heroData = herodata,isFlipX = 1,parentPos = self.Panel_heros[pos].initPos,initOrder = pos*10,fightUI = self,position = pos})
		-- 		hero:setPositionX(self.Panel_heros[pos]:getContentSize().width/2)
		-- 		self.Panel_heros[pos]:addChild(hero)
		-- 		self.Panel_heros[pos].hero = hero
		-- 		self.heros[index] = hero
		-- 		index = index + 1
		-- 	end
		-- end
	end
end

function UIHook:monsterShow( ... )
	self.monsters = {}
	local levelData = g_tab("TAB_Level",g_player.levelid + 1)
	if not g_tab("TAB_Level",g_player.levelid + 1) then
		levelData = g_tab("TAB_Level",g_player.levelid)
	end
	local chapterData = g_tab("TAB_Chapter",levelData.ChapterId)
	-- chapterData.MapID

	local u_MonsterShow = chapterData.u_MonsterShow
	local monsterDatas = {}
	monsterDatas = self:getThreeMonster(u_MonsterShow,monsterDatas)
	local pos = nil
	if GAME_NAME == "xiyou" then
		pos = {14,13,15}
	else
		pos = {11,13,15}
	end


	local myposes = nil
	if GAME_NAME == "xiyou" then
		local xiyouPos = {}
		myposes = {2,4,6}
		for i,v in ipairs(myposes) do
			if self.Panel_heros[v].hero then
				table.insert(xiyouPos,v)
			end
		end

		local randomPos = math.random(1,#xiyouPos)
		myposes = xiyouPos[randomPos]
		pos = pos[randomPos]
	end

	if GAME_NAME == "xiyou" then
		if self.Panel_heros[myposes].hero then
			local hero = HookHero:create({heroData = {configid = monsterDatas[1],lv = 1},isFlipX = -1,parentPos = self.Panel_heros[pos].initPos,initOrder = pos*10,fightUI = self,position = pos})
			hero:setPositionX(self.Panel_heros[pos]:getContentSize().width/2)
			self.Panel_heros[pos]:removeAllChildren()
			self.Panel_heros[pos]:addChild(hero)
			self.Panel_heros[pos].hero = hero
			hero:moveToFight(handler(self,self.fightBegin))
			self.monsters[1] = hero
		end
	else
		for i,v in ipairs(monsterDatas) do
			-- print("self.Panel_heros[pos[i]]",self.Panel_heros[myposes[i]].hero)
			local hero = HookHero:create({heroData = {configid = v,lv = 1},isFlipX = -1,parentPos = self.Panel_heros[pos[i]].initPos,initOrder = pos[i]*10,fightUI = self,position = pos[i]})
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

	-- dump(self.heros)
end

function UIHook:getDamage( ... )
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

function UIHook:fightBegin(behitpos)
	self.fightIndex = 1
	self:paseBgAciton()
	for i,v in ipairs(self.Panel_heros) do
		if v.hero and v.hero.holdon then
			v.hero:holdon()
		end
	end
	self:checkNextFight(behitpos)
end

function UIHook:checkNextFight(behitpos)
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

function UIHook:heroAttack(behitpos)
	if self.lastMonser then
		self:removeMonster(self.lastMonser.position)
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

function UIHook:update()
	if g_is_game_back_in then
		return
	end
	if GAME_NAME == "xiyou" then
		if not self.heros or #self.heros == 0 then
			return
		end
	end
	if not self.isInFight and g_now_time() - self.lastMonsterShow >= self.monsterShowTime then
		-- print("出怪")
		self.isInFight = true
		self:monsterShow()
		
		for i,v in ipairs(self.Image_bubbles) do
			v:hide()
		end
	end

	if not self.isInFight and g_now_time() - self.lastBubbleShowTime >= self.bubbleShowTime then
		self.lastBubbleShowTime = g_now_time()
		self:showBubble()
	end
	if g_player.boxaward_time then
		if g_now_time()-g_player.boxaward_time  == 60 then
			self:updateCatAction()
		elseif  g_now_time()-g_player.boxaward_time  == 600  then
			self:updateCatAction()
		-- elseif g_manager:find("UIGuildTask") and g_learn_id == 1055  then
		-- 	self.offline_effect:setAnimation(0,"animation_3",true)
		end
	end
	self:drawBar()
end

function UIHook:showBubble()
	if self.heros and #self.heros > 0 then
		self.alongTime = g_tab("TAB_GlobleValue",10003,"Value")
		local maxNum = math.min(3,#self.heros)
		local index = math.random(1,maxNum)
		local formationid = g_player.lineups[1][1].formationid
		local u_Point = g_tab("TAB_Arrangment",formationid,"u_Point")
		for i ,v in ipairs(u_Point) do 
			if v == self.heros[index].position then
				index = i
				break
			end
		end
		index =  math.min(3,index)
		local index2 = math.random(1,#g_tabSrc("TAB_PaoPao"))
		local str = g_tab("TAB_PaoPao",index2,"s_Descrip")
		self.Image_bubbles[index]:show()
		self.Image_bubbles[index].Text_bubble:setString(str)

		local delay = cc.DelayTime:create(self.alongTime)
		local seq = cc.Sequence:create(delay,cc.FadeOut:create(2),cc.CallFunc:create(function ( ... )
			self.Image_bubbles[index]:hide()
			self.Image_bubbles[index]:setOpacity(255)
		end))
		self.Image_bubbles[index]:runAction(seq)
	end
end

function UIHook:bgupActions()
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

function UIHook:bgActions()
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

function UIHook:paseBgAciton( ... )
	if GAME_NAME == "xiyou" then
	else
		self.Image_fight_down_2:pause()
		self.Image_fight_down_1:pause()
		self.Image_fight_up_1:pause()
		self.Image_fight_up_2:pause()
	end
end

function UIHook:continueBgAciton( ... )
	self.Image_fight_down_2:resume()
	self.Image_fight_down_1:resume()
	self.Image_fight_up_1:resume()
	self.Image_fight_up_2:resume()
end

function UIHook:gameBackIn( ... )
	if #self.monsters == 0 then
		self:continueBgAciton()
		self:drawMap()
	end
end

function UIHook:updateCatAction(index)
	if index or g_manager:find("UIGuildTask") and g_learn_id == 1055  then
		self.offline_effect:setAnimation(0,"animation_3",true)
	else
		if g_now_time()-g_player.boxaward_time  <= 60 then
			self.offline_effect:setAnimation(0,"animation_1",true)
		elseif g_now_time()-g_player.boxaward_time  > 60 and  g_now_time()-g_player.boxaward_time  <= 600  then
			self.offline_effect:setAnimation(0,"animation_2",true)
		elseif g_now_time()-g_player.boxaward_time  > 600  then	
			self.offline_effect:setAnimation(0,"animation_3",true)
		end
	end
	
end

function UIHook:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LINEUP_LIST_RESP then
		if g_need_change_hook_formation then
			self:drawHeros()
			g_need_change_hook_formation = false
		end
	elseif msgId == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP then
		if reader.returncode == 0 then
			self:checkCanIFight()
			self:drawMap()
			self:drawDropInfo()
		end
	end
end

function UIHook:receiveBox()
	-- print("+++++++++++++++")
	if g_tab("TAB_Source",76,"NeedPlayerLv") > g_player.lv then
		g_openTips(string.format( g_getStrById(7), g_tab("TAB_Source",76,"NeedPlayerLv")))
		return 
	end
	if g_now_time()-g_player.boxaward_time >= 60  then
		g_openDlgWithName("UIHookReward")
	else
		if not g_manager:find("UIGuildTask") then
			g_showTipsById(241)	
		else
			g_openDlgWithName("UIHookReward")
		end
	end
end

function UIHook:onExit()
	AudioUtils.playMusic('pick')
	g_closeDlgWithName("UIHookFunction")
	-- if g_manager:find("UIWeakGuide") then
	-- 	g_closeDlgWithName("UIWeakGuide")
	-- end
end

return UIHook