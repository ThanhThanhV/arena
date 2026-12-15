
local UIThreeWays = class('UIThreeWays', UIBase)

function UIThreeWays:onInit()
	self.csbPath = 'res/ccs/UIThreeWays.csb'
	self:createNode()
	self.diff = ThreeWaysCache.info.difficulty
	self.module = ThreeWaysCache.info.mould
	self.lastLayer = nil
    if ThreeWaysCache.allLevelInfo[self.module] then
        self.lastLayer = ThreeWaysCache.allLevelInfo[self.module][#ThreeWaysCache.allLevelInfo[self.module]]
    end
	if g_manager:find("UIMainHome") then
		g_manager:find("UIMainHome"):hide()
	end	
	self.roadSeq = {2,1,3}
	self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openshop))
	self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.opemReward))
	self.Button_level = g_seekWidgetByName(self._root,"Button_level",handler(self,self.openLevel))
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeLevel))
	self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeLevel))
	self.Button_fund = g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openFund))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Panel_next_effect = g_seekWidgetByName(self._root,"Panel_next_effect",handler(self,self.nextLevel))
    self.nodes.Panel_myself = g_seekWidgetByName(self._root, "Panel_myself")
	self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2")
	self.Text_moon_num = g_seekWidgetByName(self._root,"Text_moon_num")
	self.Text_moon_num:setString(self.diff)
	self.nodes.Image_chair:hide()
	g_seekWidgetByName(self._root,"Panel_boss_effect",handler(self,self.openFight))
	self.nodes.Image_success.iniposx = self.nodes.Image_success:getPositionX() - 5
	self.nodes.BitmapFontLabel_1.iniposx = self.nodes.BitmapFontLabel_1:getPositionX() - 5
	self.leftR = {}
	self.midR = {}
	self.rightR = {}
	self.map = {
		self.leftR,self.midR,self.rightR
	}

	self.boss = self.nodes.Panel_boss
	for i=1,4 do
		local left = g_seekWidgetByName(self._root,"Panel_l_"..i)
		left.index = i
		table.insert(self.leftR,left)
		local mid = g_seekWidgetByName(self._root,"Panel_m_"..i)
		mid.index = i
		table.insert(self.midR,mid)
		local right = g_seekWidgetByName(self._root,"Panel_r_"..i)
		right.index = i
		table.insert(self.rightR,right)
	end
	self.endStrTime = g_server_time
	self.MaxChangeNum = tonumber( g_tab("TAB_GlobleValue",10409,"Value"))
	self:drawStory()
	self:drawTop()
	self:drawMap()
	self:upDataTimes()
	self:setShowStr(1)
	self.nodes.Text_talk:getVirtualRenderer():setMaxLineWidth(self.nodes.Text_talk:getContentSize().width)
    self.nodes.Text_talk:ignoreContentAdaptWithSize(true)
	self:addTouchEventListenerWithType(self.nodes.Image_map_bg,function()
		self:setShowStr(1)
	end)
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, ThreeWaysCache.reddotaShop, 3)
	self:showReddot()
end	

function UIThreeWays:drawStory()
	local showStoryinfo = GameUserDefault.getString("ThreeWays_"..g_player.id)
	local isshow = string.split(showStoryinfo,"~")
	if isshow == "" or (tonumber(isshow[1]) ~= ThreeWaysCache.starTime and tonumber(isshow[2]) ~= 1) then
		g_openDlgWithName('UIGuideFirst', DlgManager._window, {StoryType = 4, StoryGroup = 1})
		GameUserDefault.setString("ThreeWays_"..g_player.id,ThreeWaysCache.starTime.."~"..1)
	end
end

function UIThreeWays:changeBtnState()
	g_disGray(self.Button_left)
	g_disGray(self.Button_right)
	self.Button_left:show()
	self.Button_right:show()
	if self.module == 1 then
		self.Button_left:hide()
		g_gray(self.Button_left)
	end	
	-- if 	not ThreeWaysCache.getMaxLevel() or (math.max(ThreeWaysCache.getMaxLevel().mould , ThreeWaysCache.info.mould)) <= self.module then
	-- 	g_gray(self.Button_right)
	-- end 
	if not ThreeWaysCache.allLevelInfo[self.module] or ThreeWaysCache.getBossMaxStar(self.module) == 0 or ( ThreeWaysCache.getBossMaxStar(self.module).boss_id == 0 and ThreeWaysCache.getMaxModul(self.diff) > self.module) then
		g_gray(self.Button_right)
	end
	if self.module >= ThreeWaysCache.getMaxModul(self.diff).Module then
		self.Button_right:hide()
	end
end

function UIThreeWays:upDataTimes(  )
	self.nodes.Text_tips_3:hide()
	self.maxModul = self.maxModul or ThreeWaysCache.getMaxModul(ThreeWaysCache.info.difficulty).Module
	if  ThreeWaysCache.info.max_mould >= self.maxModul then
		self.nodes.Text_tips_3:show()
		self.nodes.Text_tips_3:setString(g_getStrById(4512))
	end
	local day = tonumber( g_tab("TAB_GlobleValue",10411,"Value"))
	if ThreeWaysCache.endTime - g_server_time - day * 24 * 3600 <= 0  then
		self.Text_tips_2:setString(g_getStrById(4555))
	else
		self.Text_tips_2:setString(ThreeWaysCache.info.challenge_num..'/'..self.MaxChangeNum)
	end

end

function UIThreeWays:getLevelData(level,road,diff,mod)
	print(level,road,diff,mod)
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanCommon")) do
		if v.Difficulty == diff and v.Level == level and v.Road == road and mod == v.Module then
			return v
		end	
	end
end

function UIThreeWays:openRank()
	g_openDlgWithName("UIThreeWaysLevelRank")
end

function UIThreeWays:setLevelData(data)
	self.module = self.data.Level
	self.diff = 1

	self:drawMap()
end

function UIThreeWays:getBossData(mod,diff)
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBoss")) do
		if v.Difficulty == diff and mod == v.Module then
			return v
		end	
	end
end

function UIThreeWays:drawTop()
	
end

function UIThreeWays:update()
	if ThreeWaysCache.endTime then
		local time = g_getTimeLoadString(ThreeWaysCache.endTime,1)
		self.nodes.Text_time_num:setString(time)
	end	
	-- if g_server_time - self.endStrTime >= 3 then
	-- 	self.nodes.Image_talk:hide()
	-- 	if g_server_time - self.endStrTime >= 10 then
	-- 		self:setShowStr(1)
	-- 	end
	-- end
end

function UIThreeWays:setShowStr(type)
	if self.nodes.Panel_boss_effect:isVisible() and ThreeWaysCache.getCurr(self.module,2,4,false) then
		self.nodes.Image_talk:show()
	else
		self.nodes.Image_talk:hide()
	end
	local str = ""
	if type == 1 then
		str = g_getStrById(math.random(4591,4596))
	elseif type == 2 then
		str = g_getStrById(math.random(4591,4592))
	elseif type == 3 then
		str = g_getStrById(math.random(4593,4594))
	end
	dump(self.nodes.Image_talk:isVisible())
	self.endStrTime = g_server_time
	self.nodes.Text_talk:setString(str)
end

function UIThreeWays:drawCurMoudleInfo()
	self.nodes.Panel_myhero_effect:removeAllChildren()
	self.star = 0
	local layData = ThreeWaysCache.allLevelInfo[self.module]
	if layData then
		for i,v in ipairs(layData) do
			if v.boss_id ~= 0 and v.boss_star > self.star then
				self.star = v.boss_star
			end		
		end 
	end
	local boss = self:getBossData(self.module,self.diff)
	local MaxCount = 0
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
		for _i,_v in ipairs(boss.u_AddBuff) do
			if v.AttType == _v and MaxCount < #v.u_StarSkill then
				MaxCount = #v.u_StarSkill
			end
		end
	end
	if self.star and self.star < MaxCount * boss.MaxCount then
		self.nodes.Panel_boss_effect:show()
		self.nodes.Image_card:hide()
	else
		self.nodes.Panel_boss_effect:hide()
		self.nodes.Image_card:show()
		self.nodes.BitmapFontLabel_1:setString(MaxCount * boss.MaxCount)
		local width = self.nodes.BitmapFontLabel_1:getContentSize().width / 2
		if MaxCount * boss.MaxCount <= 9 then
			self.nodes.Image_success:setPositionX(self.nodes.Image_success.iniposx - width)
			self.nodes.BitmapFontLabel_1:setPositionX(self.nodes.BitmapFontLabel_1.iniposx - width)
		else
			self.nodes.Image_success:setPositionX(self.nodes.Image_success.iniposx)
			self.nodes.BitmapFontLabel_1:setPositionX(self.nodes.BitmapFontLabel_1.iniposx)
		end
	end
	if self.nodes.Panel_boss_effect:isVisible() and ThreeWaysCache.getCurr(self.module,2,4,false) then
		self.nodes.Image_talk:show()
	else
		self.nodes.Image_talk:hide()
	end
	self.nodes.Text_num:hide()
	self.rich_Text_num = self.rich_Text_num or g_createRichLabelByCopy(self.nodes.Text_num,"",OUTLINE_FLAG)
	self.rich_Text_num:setString(string.format(g_getStrById(4514),self.star,MaxCount * boss.MaxCount))
	self.MaxStar = MaxCount * boss.MaxCount
end

function UIThreeWays:drawMy()
	self:drawCurMoudleInfo()
	if self.lastLayer and self.lastLayer.is_boss and self.module ~= self.currLast.mould  then
		local Panel_boss_effect = g_seekWidgetByName(self.boss,"Panel_boss_effect")
		Panel_boss_effect:removeAllChildren()
		local hero = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid),nil,nil,false)
        local myself = self.nodes.Panel_myself:clone()
        Panel_boss_effect:addChild(myself)
        -- local posx = Panel_boss_effect:getContentSize().width/2 - myself:getContentSize().width / 2
        -- myself:setPosition(posx, 0)
        -- hero:addTo(Panel_boss_effect)
		-- hero:setScale(0.3)
		-- hero:setPosition(Panel_boss_effect:getContentSize().width/2,0)
		-- hero:setAnimation(0,"holdon",true)
		-- local Image_win = g_seekWidgetByName(self.boss,"Image_win"):hide()
	else
		if self.currLast.level == 0 and self.currLast.road == 0 and self.module == self.currLast.mould  then
			local hero = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid),nil,nil,false)
            local myself = self.nodes.Panel_myself:clone()
            self.nodes.Panel_myhero_effect:addChild(myself)
            local posx = self.nodes.Panel_myhero_effect:getContentSize().width/2 - myself:getContentSize().width / 2
            myself:setPosition(posx,0)
			hero:addTo(self.nodes.Panel_myhero_effect)
			hero:setScale(0.3)
			hero:setPosition(self.nodes.Panel_myhero_effect:getContentSize().width/2,0)
			hero:setAnimation(0,"holdon",true)
			-- if ThreeWaysCache.info.mould ~= self.module then
			-- 	self.nodes.Panel_myhero_effect:hide()
			-- end


			-- local hero = GameEffect.createEffect(self,3,monsterTabData.RoleShapesID,nil,nil,false)
			-- 					hero:addTo(Panel_hero_effect)
			-- 					hero:setScale(0.3)
			-- 					hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
			-- 					hero:setAnimation(0,"black",true)
		else
			for i,v in ipairs(self.map) do
				for round,item in ipairs(v) do
					local Panel_hero_effect = g_seekWidgetByName(item,"Panel_hero_effect")
					if layData and i == layData.road and round == layData.level  then
						Panel_hero_effect:removeAllChildren()
						-- local Image_win = g_seekWidgetByName(item,"Image_win"):hide()
						local hero = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid),nil,nil,false)
                        local myself = self.nodes.Panel_myself:clone()
                        Panel_hero_effect:addChild(myself)
                        local posx = Panel_hero_effect:getContentSize().width/2 - myself:getContentSize().width / 2
                        myself:setPosition(posx, 0)
						hero:addTo(Panel_hero_effect)
						hero:setScale(0.3)
						hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						hero:setAnimation(0,"holdon",true)
					end	
				end
			end
		end	
	end	
	
end

function UIThreeWays:drawMap ()
	-- print(ThreeWaysCache.info.level,"ThreeWaysCache.info.level")
	self.currLast = ThreeWaysCache.getModLast(self.module)
	if self.currLast.level == 0 then
		self.nodes.ListView_map:jumpToPercentVertical(70)
	elseif 	self.currLast.level == 1 then
		self.nodes.ListView_map:jumpToPercentVertical(50)
	elseif 	self.currLast.level == 2 then
		self.nodes.ListView_map:jumpToPercentVertical(40)
	elseif 	self.currLast.level >= 3 then
		self.nodes.ListView_map:jumpToPercentVertical(0)
	end	
	-- if next(ThreeWaysCache.allLevelInfo ) and ThreeWaysCache.allLevelInfo[self.module] and ThreeWaysCache.getBossMaxStar(self.module) ~= 0 and ThreeWaysCache.getBossMaxStar(self.module).is_boss ~= 0 then
	-- 	self.nodes.ListView_map:jumpToPercentVertical(0)
	-- end
	self:changeBtnState()
	-- print(ThreeWaysCache.info.road,ThreeWaysCache.info.level)
	self.drawCanSeleMoster = {}
	for i,v in ipairs(self.map) do
		for level,item in ipairs(v) do
			local data = self:getLevelData(level,i,self.diff,self.module)
			local Panel_hero_effect = g_seekWidgetByName(item,"Panel_hero_effect",handler(self,self.openFight))
			local Image_cell_bg = g_seekWidgetByName(item,"Image_cell_bg")
			if i == 2 then
				Image_cell_bg:loadTexture("ui_threeways_7.png",1)
			else
				Image_cell_bg:loadTexture("ui_threeways_5.png",1)
			end	
			Panel_hero_effect:removeAllChildren()
			Panel_hero_effect.isWin = false
			item.isWin = false
			-- local Image_win = g_seekWidgetByName(item,"Image_win"):hide()
			if i == self.currLast.road and level == self.currLast.level and self.module == self.currLast.mould then
				if ThreeWaysCache.info.mould == self.currLast.mould then
					local hero = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid),nil,nil,false)
	                local myself = self.nodes.Panel_myself:clone()
	                Panel_hero_effect:addChild(myself)
	                local posx = Panel_hero_effect:getContentSize().width/2 - myself:getContentSize().width / 2
	                myself:setPosition(posx, 0)
					hero:addTo(Panel_hero_effect)
					hero:setScale(0.3)
					hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
					hero:setAnimation(0,"holdon",true)
					Panel_hero_effect:show()
				end
				Panel_hero_effect.isWin = true
				item.isWin = true
				if i == 2 then
					Image_cell_bg:loadTexture("ui_threeways_14.png",1)
				else
					Image_cell_bg:loadTexture("ui_threeways_13.png",1)
				end
			else
				if ThreeWaysCache.getCurr(self.module,i,level) then
					-- Image_win:show()
					Panel_hero_effect:hide()
					Panel_hero_effect.isWin = true
					item.isWin = true
					if i == 2 then
						Image_cell_bg:loadTexture("ui_threeways_14.png",1)
					else
						Image_cell_bg:loadTexture("ui_threeways_13.png",1)
					end	
				else	
					Panel_hero_effect:show()
					local monsterId =data.u_Monster[1][1]
					local monsterTabData = g_tab("TAB_MonsterEX",monsterId)
					if i == 2 or ThreeWaysCache.getCurr(self.module, 2, 4, false) then
						local hero = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
						hero:addTo(Panel_hero_effect)
						hero:setScale(0.3)
						hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						hero:setAnimation(0,"holdon",true)
						local func = function()
							-- local canSeleMoster = self.nodes.Panel_moster:clone()
							-- local posx = Panel_hero_effect:getContentSize().width/2 - canSeleMoster:getContentSize().width / 2
							-- canSeleMoster:setPosition(posx,0)
							-- Panel_hero_effect:addChild(canSeleMoster)
							-- local move = cc.MoveTo:create(0.5, cc.p(posx, -10))
							-- local move1 = cc.MoveTo:create(0.5, cc.p(posx, 10))
							-- local sequence = cc.Sequence:create(move, move1)
							-- local repea = cc.RepeatForever:create(sequence)
							-- canSeleMoster:runAction(repea)
							local animation = GameEffect.createEffect(self,4,72,nil,nil,false)
							animation:addTo(Panel_hero_effect)
							animation:setScale(0.7)
							animation:setPosition(Panel_hero_effect:getContentSize().width/2,Panel_hero_effect:getContentSize().height)
							animation:setAnimation(0,"animation",true)
						end
						if not table.indexOf(self.drawCanSeleMoster,i) then
							func()
							table.insert(self.drawCanSeleMoster,i)
						end
					else
						local hero = GameEffect.createEffect(self,3,monsterTabData.RoleShapesID,nil,nil,false)
						hero:addTo(Panel_hero_effect)
						hero:setScale(0.3)
						hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						hero:setAnimation(0,"black",true)

						local animation = GameEffect.createEffect(self,4,257,nil,nil,false)
						animation:addTo(Panel_hero_effect)
						animation:setScale(0.7)
						animation:setPosition(Panel_hero_effect:getContentSize().width/2,Panel_hero_effect:getContentSize().height/2)
						animation:setAnimation(0,"animation",true)
					end
				end
			end	
			
			Panel_hero_effect.data = data
			item.data = data
			
		end
	end

	local boss = self:getBossData(self.module,self.diff)

	local monsterId =boss.u_Monster[1][1]
	local monsterTabData = g_tab("TAB_MonsterEX",monsterId)
	local Panel_hero_effect = g_seekWidgetByName(self.boss,"Panel_boss_effect",handler(self,self.openFight))
	Panel_hero_effect:removeAllChildren()
	Panel_hero_effect.data = boss
	-- local Image_win = g_seekWidgetByName(self.boss,"Image_win"):hide()
	local hero = GameEffect.createEffect(self,4,269,nil,nil,false)
	hero:addTo(Panel_hero_effect)
	hero:setScale(0.5)
	hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
	if ThreeWaysCache.getCurr(self.module,2,4,false) then
		hero:setAnimation(0,"animation",true)
	else
		hero:setAnimation(0,"animation1",true)
	end
	self.nodes.Text_level:setString(boss.s_Name)
		
    self:drawMy()
    dump("=============================")
    -- dump(ThreeWaysCache.getCurr(self.module,nil,nil,true))
	if ThreeWaysCache.getCurr(self.module,nil,nil,true) then
		-- Image_win:show()
        if self.module >= g_tab("TAB_StoneOceanBoss", #g_tabSrc("TAB_StoneOceanBoss"), "Module") then
            self.nextEff = nil
            self.nodes.Panel_next_effect:removeAllChildren()
        else
            if not self.nextEff then
                self.nextEff = GameEffect.createEffect(self, 4, 256, nil, nil, false)
                self.nextEff:addTo(self.nodes.Panel_next_effect)
                -- self.nodes.Panel_next_effect:setZOrder(99)
                self.nextEff:setPosition(self.nodes.Panel_next_effect:getContentSize().width / 2,
                    self.nodes.Panel_next_effect:getContentSize().height / 2 - 50)
                self.nextEff:setAnimation(0, "animation", true)
            end
        end
    else
        self.nextEff = nil
        self.nodes.Panel_next_effect:removeAllChildren()
	end 
	
end

function UIThreeWays:openFight(sender)
	
	print(sender.isWin)
	if sender ~= self.nodes.Panel_boss_effect then
		if ThreeWaysCache.info.challenge_num <= 0 then
			return g_showTipsById(1991)
		end	
        if sender.isWin then
            return
        end
        print(self.currLast.road)
        -- dump(sender.data)
        -- if self.currLast.road == 0 and sender.data.Road ~= 2 then
        --     -- g_openTips("xian 先打中间")
        --     if sender.data.level ~= 1 and sender.data.Road == 2 then
        --         return g_showTipsById(4362)
        --     else
        --         g_showTipsById(4400)
        --         return
        --     end
        -- end
		print(sender.data.Road)
		print(self.currLast.level ,sender.data.Level )
		if 	sender.data.Road == 2  then
			if self.currLast.level + 1 == sender.data.Level then
				g_openDlgWithName("UIThreeWaysFight",nil,{data = sender.data})
				return
			else
				--飘字 1234	
				-- g_openTips("一关一关来  不要急")
				g_showTipsById(  4362)
				return
			end	
		end
        if (sender.data.Road == 1 or sender.data.Road == 3) and ThreeWaysCache.getCurr(self.module, 2, 4, false) then
            if (self.currLast.level + 1 == sender.data.Level and self.currLast.road == sender.data.Road) or (sender.data.Level == 1 and self.currLast.level == 4) or (ThreeWaysCache.getCurr(self.module, sender.data.Road, sender.data.Level - 1, false)) or (sender.data.Level == 1) then
				g_openDlgWithName("UIThreeWaysFight",nil,{data = sender.data})
				return
			else
				--飘字 1234	
				-- g_openTips("一关一关来  不要急")
                g_showTipsById(4362)
				return
			end	
		else
			if ThreeWaysCache.getCurr(self.module,2,4,false) then
				g_showTipsById(4400)
			else
				g_showTipsById(4363)
			end	
			return
		end
		if sender.data.road == 3 and ThreeWaysCache.getCurr(self.module,1,4,false) and ThreeWaysCache.getCurr(self.module,2,4,false) then
			if  self.currLast.level + 1 == sender.data.Level or sender.data.Level == 1 then
				g_openDlgWithName("UIThreeWaysFight",nil,{data = sender.data})
				return
			else
				--飘字 1234	
				-- g_openTips("一关一关来  不要急")
                g_showTipsById(4362)
				return
			end
		else
			--飘字 213	
			-- g_openTips(" 先打中间 再打左边最后打右边")
			-- g_showTipsById( 4400)
			if ThreeWaysCache.getCurr(self.module,1,4,false) then
	            g_showTipsById(4400)
			else
				g_showTipsById(4363)
			end	
			return
		end	
		-- if ThreeWaysCache.getCurr(self.module,nil,nil,true) then
		-- 	if sender.data.Road ~= ThreeWaysCache.info.road and (sender.data.Level == 1 or ThreeWaysCache.getCurr(self.module,sender.data.Road,sender.data.Level -1)) then
		-- 		g_openDlgWithName("UIThreeWaysFight",nil,{data = sender.data})
		-- 		return
		-- 	end	
		-- end	
		-- if sender.data.Road ~= ThreeWaysCache.info.road and ThreeWaysCache.info.road ~= 0 and  self.lastLayer and self.lastLayer.is_boss ~= 1 and ThreeWaysCache.info.level ~= 4  then
		-- 	g_showTipsById(4363)
		-- else
		-- 	if sender.isWin then
		-- 		return
		-- 	end	
		-- 	if sender.data.Road ~=  ThreeWaysCache.info.road  and ThreeWaysCache.info.road ~=0 and ThreeWaysCache.info.level ~= 4  then
		-- 		g_showTipsById(4363)
		-- 		return
		-- 	end	
		-- 	if  ThreeWaysCache.info.level +1 ~= sender.data.Level and ThreeWaysCache.info.level ~= 4 then
		-- 		-- g_gray( self.nodes.Button_fight)
		-- 		g_showTipsById(4362)
		-- 		return
		-- 	end	
		-- 	if sender.data.Level == ThreeWaysCache.info.level then
		-- 		return
		-- 	end	
		-- 	g_openDlgWithName("UIThreeWaysFight",nil,{data = sender.data})
		-- end	
	else
		if ThreeWaysCache.getCurr(self.module,2,4,false) then
			g_openDlgWithName("UIThreeWaysBoss",nil,{data = sender.data})
		else
			g_showTipsById(4362)	
		end	
	end	
end

function UIThreeWays:nextLevel()
	-- body
	if not self.nextEff then
		return
	end
	local maxlevel = ThreeWaysCache.getMaxLevel().mould
	if ThreeWaysCache.info.mould < self.module then
		-- NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_NEXT_MOULD_REQ)
	else
	end
		self:changeLevel(self.Button_right)
end

function UIThreeWays:opemReward()
	g_openDlgWithName("UIThreeWaysReward")
end

function UIThreeWays:openshop()
	-- g_openDlgWithName("UIThreeWaysShop",nil,{shopId = 42})
	g_openDlgWithName("UIIslandShop",nil,{shopId = 42})
	self:showReddot()
end

function UIThreeWays:openLevel()
	g_openDlgWithName("UIThreeWaysStar")
end

function UIThreeWays:openRule()
	 g_openDlgWithName("UIRule",nil,{112})
end

function UIThreeWays:changeLevel(sender)
	local level 
	if sender == self.Button_left then
		level = self.module - 1 <= 0 and 1 or self.module - 1
	else
		local max = g_tab("TAB_StoneOceanCommon",#g_tabSrc("TAB_StoneOceanCommon"),"Module")
		level = self.module + 1 >= max and max or self.module + 1
	end	

	if level ~= self.module then
		self.module = level
		-- self:drawMap()
		-- if not ThreeWaysCache.allLevelInfo[self.module] then
		-- 	local reader = stone_pb.MSG_STONE_OCEAN_CHALLENGE_RECORD_REQ()
		-- 	reader.mould = self.module
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ,reader)
		-- else
		-- 	self:drawMap()
		-- end	
		self:setShowStr(1)
		local road,level =  ThreeWaysCache.getPlayerPos(self.module)
		local reader = stone_pb.MSG_STONE_OCEAN_NEXT_MOULD_REQ()
		reader.road = road
		reader.mould = self.module
		reader.level = level
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_NEXT_MOULD_REQ,reader)
	end	
end 

function UIThreeWays:openFund()
	g_openUIBySouceType(357)
end

function UIThreeWays:changeMoudl( mod )
	self.module = mod
	-- local reader = stone_pb.MSG_STONE_OCEAN_CHALLENGE_RECORD_REQ()
	-- reader.mould = mod
	-- NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ)
	local road,level =  ThreeWaysCache.getPlayerPos(self.module)
	local reader = stone_pb.MSG_STONE_OCEAN_NEXT_MOULD_REQ()
	reader.road = road
	reader.mould = self.module
	reader.level = level
	NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_NEXT_MOULD_REQ,reader)
end

function UIThreeWays:onExit()
    if g_manager:find("UIMainHome") then
        g_manager:find("UIMainHome"):show()
    end
    -- g_openDlgWithName("UIIsland", DlgManager._ui)
end
function UIThreeWays:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_STONE_OCEAN_INFO_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			self.module = ThreeWaysCache.info.mould
			self:upDataTimes()
			self:drawMap()
		end 
	elseif msgid == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_RESP	then
		if reader.returncode == 0 then
			self:drawMap()
		end		
	elseif 	msgid == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RESP and reader.returncode == 0  then

	end		
end		
--0点刷新
function UIThreeWays:midnightRefresh( ... )
	ThreeWaysCache.setEmptyData()
	NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ) -- 石子海
end

return UIThreeWays