local UIContest = class("UIContest",UIBase)

function UIContest:onInit()
	self.csbPath = "res/ccs/UIContest.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Panel_truce = g_seekWidgetByName(self._root,"Panel_truce")
	self.Panel_enroll = g_seekWidgetByName(self._root,"Panel_enroll")
	self.Panel_ready = g_seekWidgetByName(self._root,"Panel_ready")
	self.Panel_attack = g_seekWidgetByName(self._root,"Panel_attack")
	self.Panel_fight = g_seekWidgetByName(self._root,"Panel_fight")
	self.Panel_end = g_seekWidgetByName(self._root,"Panel_end")

	self.Image_matching_bg = g_seekWidgetByName(self._root,"Image_matching_bg")
	self.Text_time_state = g_seekWidgetByName(self._root,"Text_time_state")
	self.Button_enroll = g_seekWidgetByName(self._root,"Button_enroll",handler(self,self.joinContest))
	self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, ContestCache.shopReddot, 3)
	self.Button_strategy = g_seekWidgetByName(self._root,"Button_strategy",handler(self,self.showHelp))
	self.Button_geuss = g_seekWidgetByName(self._root,"Button_geuss",handler(self,self.openGuess))
	self.Button_race = g_seekWidgetByName(self._root,"Button_race",handler(self,self.openRace))
	self.Button_meet = g_seekWidgetByName(self._root,"Button_meet",handler(self,self.openMeet))
	self.Button_achieve = g_seekWidgetByName(self._root,"Button_achieve",handler(self,self.openAche))
	self.Text_match = g_seekWidgetByName(self._root,"Text_match")
	self.Text_ready = g_seekWidgetByName(self._root,"Text_ready")
	self.Text_fight = g_seekWidgetByName(self._root,"Text_fight")
	self.Text_attack = g_seekWidgetByName(self._root,"Text_attack")
	self.Text_enroll = g_seekWidgetByName(self._root,"Text_enroll")
	self.Text_truce_2 = g_seekWidgetByName(self._root,"Text_truce_2")
	self.Text_match_2 = g_seekWidgetByName(self._root,"Text_match_2")
	self.Text_ready_2 = g_seekWidgetByName(self._root,"Text_ready_2")
	self.Text_attack_2 = g_seekWidgetByName(self._root,"Text_attack_2")
	self.Text_fight_2 = g_seekWidgetByName(self._root,"Text_fight_2")
	self.Text_end_2 = g_seekWidgetByName(self._root,"Text_end_2")
	self.statesDownStr = {
		self.Text_truce_2,
		self.Text_match_2,
		self.Text_ready_2,
		self.Text_attack_2,
		self.Text_fight_2,
		self.Text_end_2,
	}
	self.Panel_effect_cloud = g_seekWidgetByName(self._root,"Panel_effect_cloud")
	self.Panel_effect_cloud:setLocalZOrder(5)
	self.Panel_effect_cloud_1 = g_seekWidgetByName(self._root,"Panel_effect_cloud_1")
	-- self.Panel_effect_cloud_1:setLocalZOrder(5)
	-- local effect = GameEffect.createEffect(self,4,168,nil,nil,false)
	-- effect:setAnimation(0,"animation_12",true)
	-- effect:setPosition(self.Panel_effect_cloud_1:getContentSize().width/2,self.Panel_effect_cloud_1:getContentSize().height/2)
	-- effect:addTo(self.Panel_effect_cloud_1)

	self.Panel_effect_cloud_2 = g_seekWidgetByName(self._root,"Panel_effect_cloud_2")
	self.Text_truce_2 = g_seekWidgetByName(self._root,"Text_truce_2")
	-- self.Panel_effect_cloud_2:setLocalZOrder(5)

	-- local effect = GameEffect.createEffect(self,4,168,nil,nil,false)
	-- effect:setAnimation(0,"animation_12",true)
	-- effect:setPosition(self.Panel_effect_cloud_2:getContentSize().width/2,self.Panel_effect_cloud_2:getContentSize().height/2)
	-- effect:addTo(self.Panel_effect_cloud_2)
	self:addReddot(self.__cname,self.Button_meet,-8,-8,ContestCache.haveReward,1)
	self:addReddot(self.__cname,self.Button_achieve,-28,-28,ContestCache.achievePush)
	self:addReddot(self.__cname,self.Button_enroll,-8,-8,ContestCache.signPush)
	self:addReddot(self.__cname,self.Button_geuss,-8,-8,ContestCache.guessPush)

	local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
	effect:setAnimation(0,"animation_21",true)
	effect:setPosition(self.Panel_effect_cloud:getContentSize().width/2,self.Panel_effect_cloud:getContentSize().height/2)
	effect:addTo(self.Panel_effect_cloud)
	self.Panel_states = {}
	for i,v in ipairs(g_tabSrc("TAB_UnrealDistance")) do
		self.Panel_states[i] = g_seekWidgetByName(self._root,"Panel_state_"..i)
	end
	self.Panel_fight_poses = {}
	self.percentFightnum = {19,39,59,79,100}
	for i=1,3 do
		for k,v in ipairs(self.percentFightnum) do
			self.Panel_fight_poses[i] = self.Panel_fight_poses[i] or {}
			self.Panel_fight_poses[i][v] = g_seekWidgetByName(self._root,"Panel_fight_pos"..i.."_"..v)
			self.Panel_fight_poses[i][v].percent = v
		end
	end

	self.Image_blues = {}
	self.Image_rads = {}
	self.Image_win_rad = g_seekWidgetByName(self._root,"Image_win_rad")
	self.Image_win_blue = g_seekWidgetByName(self._root,"Image_win_blue")
	
	self.Button_details = g_seekWidgetByName(self._root,"Button_details",handler(self,self.openHelp))
	self.Button_array = g_seekWidgetByName(self._root,"Button_array",handler(self,self.openArray))
	
	self.Panel_red = g_seekWidgetByName(self._root,"Panel_red")
	self.Panel_blue = g_seekWidgetByName(self._root,"Panel_blue")
	self.ScrollView_1 = g_seekWidgetByName(self._root,"ScrollView_1")
	self.Text_names_1 = {}
	self.Text_names_2 = {}
	self.Panel_head = {}
	self.Image_fight = {}
	self.Panel_effect = {}
	self.Panel_effect[1] = {}
	self.Panel_effect[2] = {}

	self.Image_castles 	  = {}
	self.Image_castles[1] = {}
	self.Image_castles[2] = {}
	for i=1,3 do
		self.Image_blues[i] = g_seekWidgetByName(self._root,"Image_blue_"..i)
		self.Image_rads[i] = g_seekWidgetByName(self._root,"Image_rad_"..i)
		self.Text_names_1[i] = g_seekWidgetByName(self.Panel_blue,"Text_name_"..i)
		self.Text_names_2[i] = g_seekWidgetByName(self.Panel_red,"Text_name_"..i)

		self.Panel_head[i] = g_seekWidgetByName(self._root,"Panel_head_"..i)
		self.Panel_head[i]:setLocalZOrder(30)
		self.Image_fight[i] = g_seekWidgetByName(self._root,"Image_fight_"..i)
		self.Image_fight[i].effectP = g_seekWidgetByName(self.Image_fight[i],"Panel_fight_effect")

		self.Image_fight[i].effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		self.Image_fight[i].effect:setAnimation(0,"animation_20",true)
		self.Image_fight[i].effect:addTo(self.Image_fight[i].effectP,3)



		self.Panel_effect[1][i] = g_seekWidgetByName(self.Panel_blue,"Panel_effect_"..i)
		self.Panel_effect[1][i].loseEffect = GameEffect.createEffect(self,4,121,nil,nil,false)
		self.Panel_effect[1][i].loseEffect:setPosition(self.Panel_effect[1][i].loseEffect:getContentSize().width/2,self.Panel_effect[1][i].loseEffect:getContentSize().height/2)
		self.Panel_effect[1][i].loseEffect:setAnimation(0,"animation",true)
		self.Panel_effect[1][i].loseEffect:addTo(self.Panel_effect[1][i])
		self.Panel_effect[1][i].loseEffect:hide()
		self.Panel_effect[1][i].index = i



		self.Panel_effect[2][i] = g_seekWidgetByName(self.Panel_red,"Panel_effect_"..i)
		self.Panel_effect[2][i].loseEffect = GameEffect.createEffect(self,4,121,nil,nil,false)
		self.Panel_effect[2][i].loseEffect:setPosition(self.Panel_effect[2][i].loseEffect:getContentSize().width/2,self.Panel_effect[2][i].loseEffect:getContentSize().height/2)
		self.Panel_effect[2][i].loseEffect:addTo(self.Panel_effect[2][i])
		self.Panel_effect[2][i].loseEffect:setAnimation(0,"animation",true)
		self.Panel_effect[2][i].loseEffect:hide()


		self.Image_castles[1][i] = g_seekWidgetByName(self.Panel_blue,"Image_castle_"..i,handler(self,self.openCamp))
		self.Image_castles[1][i].index = i
		self.Image_castles[1][i].camp = 1
		self:addReddot(self.__cname,self.Image_castles[1][i],-8,-8,ContestCache.setTeamPush)
		self.Image_castles[2][i] = g_seekWidgetByName(self.Panel_red,"Image_castle_"..i,handler(self,self.openCamp))
		self.Image_castles[2][i].index = i
		self.Image_castles[2][i].camp = 2

	end
	self:showReddot()
	self.Panel_character = g_seekWidgetByName(self._root,"Panel_character")
	self.nowStateData = {}
	self:initRoadNode()
	self:updateState()
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_INIT_REQ)	
	if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
		g_openDlgWithName("UISureAgain",DlgManager._tips):setData(g_getStrById(2917))
	end

end

function UIContest:initRoadNode( ... )
	self.Panel_roads = {}
	self.length_road = {}
	for i=1,3 do
		self.Panel_roads[i] = self.Panel_roads[i] or {}
		for j=1,3 do
			local Panel_road = g_seekWidgetByName(self._root,"Panel_road_"..i.."_"..j)
			if Panel_road then
				table.insert(self.Panel_roads[i],Panel_road)
			end
		end
	end	
end

function UIContest:drawRoadPos( ... )
	self.ScrollView_1.Panel_characters = self.ScrollView_1.Panel_characters or {}
	for i,v in ipairs(self.ScrollView_1.Panel_characters) do
		v:removeFromParent()
	end
	self.ScrollView_1.Panel_characters = {}

	if self.nowStateData.id == 5 and ContestCache.info.opp_serverid ~= 0 then
	-- if false then
	-- if 1 == 2 then
		if not self.allTime5 then
			return
		end

		print("画鱼拉")
		
		local myper = self.leaveTime5/self.allTime5
		local other = self.leaveTime5/self.allTime5

		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[1][3]:getPositionX() - self.Panel_roads[1][2]:getPositionX()) *(1-other) + self.Panel_roads[1][2]:getPositionX() +22
		local y = (self.Panel_roads[1][3]:getPositionY() - self.Panel_roads[1][2]:getPositionY()) *(1-other) + self.Panel_roads[1][2]:getPositionY()
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setAnimation(0,"animation_12",true)
		effect:setSkin("red")
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 2
		Panel_character.index = 1
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))

		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[2][3]:getPositionX() - self.Panel_roads[2][2]:getPositionX()) *(1-other) + self.Panel_roads[2][2]:getPositionX() + 22
		local y = (self.Panel_roads[2][3]:getPositionY() - self.Panel_roads[2][2]:getPositionY()) *(1-other) + self.Panel_roads[2][2]:getPositionY() + 22
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:setAnimation(0,"animation_11",true)
		effect:setSkin("red")
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 2
		Panel_character.index = 2
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))

		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[3][3]:getPositionX() - self.Panel_roads[3][2]:getPositionX()) *(1-other) + self.Panel_roads[3][2]:getPositionX() 
		local y = (self.Panel_roads[3][3]:getPositionY() - self.Panel_roads[3][2]:getPositionY()) *(1-other) + self.Panel_roads[3][2]:getPositionY() + 35
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:setAnimation(0,"animation_13",true)
		effect:setSkin("red")
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 2
		Panel_character.index = 3
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))



		
		print("----------",myper,other)
		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[1][2]:getPositionX() - self.Panel_roads[1][1]:getPositionX()) *myper + self.Panel_roads[1][1]:getPositionX() 
		local y = (self.Panel_roads[1][2]:getPositionY() - self.Panel_roads[1][1]:getPositionY()) *myper + self.Panel_roads[1][1]:getPositionY() -22
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setAnimation(0,"animation_2",true)
		effect:setSkin("blue")
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 1
		Panel_character.index = 1
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))


		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[2][2]:getPositionX() - self.Panel_roads[2][1]:getPositionX()) *myper + self.Panel_roads[2][1]:getPositionX() - 22
		local y = (self.Panel_roads[2][2]:getPositionY() - self.Panel_roads[2][1]:getPositionY()) *myper + self.Panel_roads[2][1]:getPositionY() - 22
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setAnimation(0,"animation_1",true)
		effect:setSkin("blue")
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 1
		Panel_character.index = 2
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))

		local Panel_character = self.Panel_character:clone()
		local x = (self.Panel_roads[3][2]:getPositionX() - self.Panel_roads[3][1]:getPositionX()) *myper + self.Panel_roads[3][1]:getPositionX() - 22
		local y = (self.Panel_roads[3][2]:getPositionY() - self.Panel_roads[3][1]:getPositionY()) *myper + self.Panel_roads[3][1]:getPositionY() - 35
		Panel_character:setPosition(x,y)
		local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
		effect:setAnimation(0,"animation_3",true)
		effect:setSkin("blue")
		effect:setPosition(Panel_character:getContentSize().width/2,Panel_character:getContentSize().height/2)
		effect:addTo(Panel_character)
		self.ScrollView_1:addChild(Panel_character)
		table.insert(self.ScrollView_1.Panel_characters,Panel_character)
		Panel_character.camp = 1
		Panel_character.index = 3
		UIBase:addTouchEventListenerWithType(Panel_character,handler(self,self.openCamp))

	elseif self.nowStateData.id == 6 and ContestCache.info.state == 0 and ContestCache.info.opp_serverid ~= 0 then
	-- else
		print("画鱼多多多多多")
		-- {19,39,59,79,100}
		-- ContestCache.info.opp_way_num = {70,70,70}
		-- ContestCache.info.self_way_num = {10,10,10}
		local percents = {}
		for i=1,3 do
			local my = ContestCache.info.self_way_num[i] or 0
			local def = ContestCache.info.opp_way_num[i] or 0
			local all =  my + def
			percents[i] = 100*my/all
		end
		local panel = {}
		for k,p in ipairs(percents) do
			for i,v in ipairs(self.percentFightnum) do
				if p <= v then
					table.insert(panel,self.Panel_fight_poses[k][v])
					break
				end
			end
		end

		for i,v in pairs(self.Panel_fight_poses) do
			for k,m in pairs(v) do
				m:hide()
			end
		end

		for i,v in ipairs(panel) do
			local Panel_my_pos = g_seekWidgetByName(v,"Panel_my_pos",handler(self,self.openCamp))
			local Panel_other_pos = g_seekWidgetByName(v,"Panel_other_pos",handler(self,self.openCamp))
			Panel_other_pos:removeAllChildren()
			Panel_my_pos:removeAllChildren()
			v:show()
			Panel_my_pos.camp = 1 
			Panel_other_pos.camp = 2
			Panel_my_pos.index = i
			Panel_other_pos.index =i
			local my = ContestCache.info.self_way_num[i] or 0
			local def = ContestCache.info.opp_way_num[i] or 0
			if my == 0 or def == 0 then
			else
				local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
				effect:setPosition(Panel_my_pos:getContentSize().width/2,Panel_my_pos:getContentSize().height/2)
				if i == 1 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_2",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_3",true)
					else
						effect:setAnimation(0,"animation_1",true)
					end
				elseif i == 2 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_1",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_1",true)
					else
						effect:setAnimation(0,"animation_1",true)
					end
				elseif i == 3 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_3",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_2",true)
					else
						effect:setAnimation(0,"animation_1",true)
					end
				end
				effect:setSkin("blue")
				effect:addTo(Panel_my_pos)
				self.Image_fight[i]:setPosition(v:getPositionX(),v:getPositionY() + v:getContentSize().height/2)
				self.Image_fight[i]:setLocalZOrder(2)
				-- self.Image_fight[i]:show()	

				local effect = GameEffect.createEffect(self,4,167,nil,nil,false)
				effect:setPosition(Panel_other_pos:getContentSize().width/2,Panel_other_pos:getContentSize().height/2)
				
				if i == 1 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_13",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_12",true)
					else
						effect:setAnimation(0,"animation_11",true)
					end
				elseif i == 2 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_11",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_11",true)
					else
						effect:setAnimation(0,"animation_11",true)
					end
				elseif i == 3 then
					if v.percent <= 39 then
						effect:setAnimation(0,"animation_11",true)
					elseif v.percent >= 79 then
						effect:setAnimation(0,"animation_13",true)
					else
						effect:setAnimation(0,"animation_12",true)
					end
				end

				effect:setSkin("red")
				effect:addTo(Panel_other_pos)
			end

		end
	else

		local panel = {}
		for k = 1,3 do
			for i,v in ipairs(self.percentFightnum) do
				if self.Panel_fight_poses[k][v] then
					self.Panel_fight_poses[k][v]:hide()
				end
			end
		end

	end
end

function UIContest:openCamp(sender)
	if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
		return
	end
	if sender.camp == 1 then
		if self.nowStateData.id == 1 then
			if ContestCache.info.opp_serverid == 0 and tonumber(os.date("%w",g_server_time)) >= 5 then
				g_showTipsById(4590)
			else
				g_showTipsById(2490)
			end
		elseif self.nowStateData.id == 4 then
			g_openDlgWithName("UIContestCamp",nil,{road = sender.index})
		elseif self.nowStateData.id == 5 then
			g_openDlgWithName("UIContestCamp",nil,{road = sender.index,state = 5})
		elseif self.nowStateData.id == 6 then
			g_openDlgWithName("UIContestFight",nil,{road = sender.index})
		else
			g_showTipsById(2540)
		end
	elseif sender.camp == 2 then
		if self.nowStateData.id == 6 then
			g_openDlgWithName("UIContestFight",nil,{road = sender.index})
		elseif self.nowStateData.id == 5 then
			g_showTipsById(2541)
		end
	end
end

function UIContest:openAche( ... )
	g_openDlgWithName("UIContestAchieve")
end

function UIContest:openMeet( ... )
	g_openDlgWithName("UIContestAdventure")
end

function UIContest:openRace( ... )
	g_openDlgWithName("UIContestSchedule",nil,{nowStateData = self.nowStateData})
end

function UIContest:openGuess( ... )
	g_openDlgWithName("UIContestFightGuess")
end

function UIContest:showHelp( ... )
	g_openDlgWithName("UIContestStrategy")
end

function UIContest:openArray( ... )
	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 17,uifrom = 'UIContest'})
end

function UIContest:openShop( ... )
	-- g_openDlgWithName("UIContestShop")
	-- self:showReddot()
	PushManager.push()
	g_openDlgWithName("UIServerShop",nil,{shopId = 25})
end

function UIContest:joinContest( ... )
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(2539), function()
		NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ENROLL_REQ)
	end,nil,1)
end

function UIContest:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{71})
end

function UIContest:update( ... )
	if not self.Text_time_state then
		return
	end
	self:updateState()
end

function UIContest:updateState()
	local time = g_server_time 
	local week = tonumber(os.date("%w",time))
	if week == 0 then
		week = 7
	end

	local nowStateData = {}
	local second = tonumber(os.date("%S",time))
    local hour = tonumber(os.date("%H",time))
    local minute = tonumber(os.date("%M",time))

    local nowSecond = second + hour*60*60 + minute*60 + (week-1)*24*60*60

    local datas = g_tabSrc("TAB_UnrealDistance")
    table.sort( datas, function (a,b)
    	return a.id < b.id
    end)
    local leaves = 0
	for i,v in ipairs(datas) do
		local StartTime = v.StartTime
		local week = math.floor(StartTime/10000) - 1
		local h = math.floor(StartTime/100) %100
		local m = StartTime%100
		local nowStartS = week*24*60*60 + h*60*60 + m*60
		local nextStartS = 0
		if datas[i+1] then
			local sweek = math.floor(datas[i+1].StartTime/10000) - 1
			local sh = math.floor(datas[i+1].StartTime/100) %100
			local sm = datas[i+1].StartTime%100
			nextStartS = sweek*24*60*60 + sh*60*60 + sm*60
		else
			nextStartS = 7*24*60*60
		end
		if nowSecond >= nowStartS and nowSecond <= nextStartS then
			nowStateData = v
			if nowStateData.id == 6 then
				leaves = nowSecond - nowStartS
			else
				leaves = nextStartS - nowSecond
			end

			if nowStateData.id == 5 then
				self.allTime5 = nextStartS - nowStartS
				self.leaveTime5 = self.allTime5 - leaves
			end
		end

	end
	if nowStateData.id == 1 then
		self.Text_time_state:setString(g_getStrById(2490))
	elseif nowStateData.id == 2 then
		self.Text_time_state:setString(string.format(g_getStrById(2493),self:getLeaveTimeH(leaves)))
	elseif nowStateData.id == 3 then
		self.Text_time_state:setString(string.format(g_getStrById(2495),self:getLeaveTimeH(leaves)))
	elseif nowStateData.id == 4 then
		self.Text_time_state:setString(string.format(g_getStrById(2498),self:getLeaveTimeH(leaves)))
	elseif nowStateData.id == 5 then
		self.Text_time_state:setString(string.format(g_getStrById(2500),self:getLeaveTimeH(leaves)))
	elseif nowStateData.id == 6 then
		self.Text_time_state:setString(string.format(g_getStrById(2503),self:getLeaveTimeH(leaves)))
		if self:getFightIsEnd() then
			self.Text_time_state:setString("")
		end
	end		
	if ContestCache.info.opp_serverid == 0 and nowStateData.id >= 4 then
		self.Text_time_state:setString(g_getStrById(4589))
	end

	if self.nowStateData.id == nowStateData.id then
		return
	end
	dump(os.date("*t",g_server_time))
	self.nowStateData = nowStateData
	print("nowStateData.id->>>>>>>>",nowStateData.id,week)
	self:drawState()
	self:drawRoadPos()
end

-- 倒计时
function UIContest:getLeaveTimeH(leaveSecond)

	local newHour = math.floor(leaveSecond/3600)
	local day = math.floor(newHour/24)
	newHour = newHour - day*24
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	-- if day > 0 then
	-- 	return string.format("%d"..g_getStrById(403).."%02d:%02d:%02d",day,newHour,newMin,newSecond)
	-- end
	-- if newHour > 0 then
	-- 	return string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
	-- end

	-- if newMin > 0 then
	-- 	return string.format("%02d:%02d",newMin,newSecond)
	-- end

	-- if newSecond > 0 then
	-- 	return string.format("%02d",newSecond)
	-- end

	if leaveSecond < 0 then
		newHour = 0
		newMin = 0
		newSecond = 0
	end

	return string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
end


function UIContest:drawState()
	for i,v in ipairs(self.Panel_states) do
		if i == self.nowStateData.id then
			v:show()
		else
			v:hide()
		end
	end
	
	local opp_servernick = ContestCache.info.opp_servernick or ''
	local opp_serverid = ContestCache.info.opp_serverid or 0
-- 	TAB_Describe[2507] = {'%s左路番队'}
-- TAB_Describe[2508] = {'%s中路番队'}
-- TAB_Describe[2509] = {'%s右路番队'}
	local des = {g_getStrById(2507),g_getStrById(2508),g_getStrById(2509)}
	for i=1,3 do
		self.Image_blues[i]:hide()
		self.Image_rads[i]:hide()
		if opp_servernick and opp_servernick ~= '' then
			self.Text_names_1[i]:setString(string.format(des[i],"["..g_player.servername.."]"))
			self.Text_names_2[i]:setString(string.format(des[i],"["..opp_servernick.."]")):show()
		else
			self.Text_names_1[i]:setString(string.format(des[i],"["..g_serverid..g_getStrById(58).."]"))
			self.Text_names_2[i]:setString(string.format(des[i],"["..opp_serverid..g_getStrById(58).."]")):show()
		end
		self.Panel_head[i]:hide()
		self.Image_fight[i]:hide()
		self.Image_win_rad:hide()
		self.Image_win_blue:hide()
	end

	self.Image_matching_bg:hide()
	self.Button_meet:hide()
	self.Button_geuss:hide()
	if self.nowStateData.id == 6 and self:getFightIsEnd() then
		self.Panel_end:show()
		for i,v in ipairs(self.Panel_states) do
			v:hide()
		end
	end
	self.Panel_effect_cloud:hide()
	self.Panel_effect_cloud_1:hide()
	self.Panel_effect_cloud_2:hide()
	if self.nowStateData.id == 1 or ContestCache.info.opp_serverid == 0 then
		self.Panel_effect_cloud:show()
		self.Panel_effect_cloud_1:show()
		self.Panel_effect_cloud_2:show()

		for i=1,3 do
			self.Text_names_2[i]:hide()
		end
	elseif self.nowStateData.id == 2 then
		self.Panel_effect_cloud:show()
		self.Panel_effect_cloud_1:show()
		self.Panel_effect_cloud_2:show()
		for i=1,3 do
			self.Text_names_2[i]:hide()
		end
	elseif self.nowStateData.id == 3 then
		self.Image_matching_bg:show()
		self.Panel_effect_cloud:show()
		self.Panel_effect_cloud_1:show()
		self.Panel_effect_cloud_2:show()
		for i=1,3 do
			self.Text_names_2[i]:hide()
		end
	elseif self.nowStateData.id == 4 then
		self.Panel_effect_cloud:show()
		self.Panel_effect_cloud_1:show()
		self.Panel_effect_cloud_2:show()
		for i=1,3 do
			self.Text_names_2[i]:hide()
		end
	elseif self.nowStateData.id == 5 then --  行军
		-- for i=1,3 do
		-- 	self.Image_fight[i]:show()
		-- end
		if ContestCache.info.enrolled == 1 then
			self.Button_meet:show()
		end
	elseif self.nowStateData.id == 6 then
		if self:getFightIsEnd() then
		else
			for i=1,3 do
				if ContestCache.info.self_way_num[i] ~= 0 and ContestCache.info.opp_way_num[i] ~= 0 then
					self.Image_fight[i]:show()
					local Text_blue_num = g_seekWidgetByName(self.Image_fight[i],"Text_blue_num")
					local Text_red_num = g_seekWidgetByName(self.Image_fight[i],"Text_red_num")
					Text_blue_num:setString(ContestCache.info.self_way_num[i] or 0)
					Text_red_num:setString(ContestCache.info.opp_way_num[i] or 0)
					UIBase:addTouchEventListenerWithType(self.Image_fight[i],handler(self,self.openCamp))
					self.Image_fight[i].camp = 1 
					self.Image_fight[i].index = i
				end
			end
		end

		if ContestCache.haveReward() and ContestCache.info.enrolled == 1 then
			self.Button_meet:show()
		else
			self.Button_meet:hide()
		end


		if self:canGuess() then
			self.Button_geuss:show()
		end

		local myLoseCamp = 0
		for i=1,3 do
			self.Image_castles[1][i]:loadTexture("ui_contest_11.png",1)
			if  not ContestCache.info.self_way_num[i] or ContestCache.info.self_way_num[i] == 0 then
				self.Image_castles[1][i]:loadTexture("ui_contest_12.png",1)
				myLoseCamp = myLoseCamp + 1
				self.Panel_effect[1][i].loseEffect:show()
			end
		end
		
		local defLoseCamp = 0
		for i=1,3 do
			self.Image_castles[2][i]:loadTexture("ui_contest_14.png",1)
			if not ContestCache.info.opp_way_num[i] or ContestCache.info.opp_way_num[i] == 0 then
				self.Image_castles[2][i]:loadTexture("ui_contest_15.png",1)
				defLoseCamp = defLoseCamp + 1
				self.Panel_effect[2][i].loseEffect:show()
			end
		end

		for i,v in ipairs(self.Image_blues) do
			if i <= defLoseCamp then
				v:show()
			else
				v:hide()
			end
		end
		for i,v in ipairs(self.Image_rads) do
			if i <= myLoseCamp then
				v:show()
			else
				v:hide()
			end
		end

		if ContestCache.info.state == 1 then
			if myLoseCamp > defLoseCamp then
				self.Image_win_blue:hide()
				self.Image_win_rad:show()
			elseif myLoseCamp == defLoseCamp then
			else
				self.Image_win_blue:show()
				self.Image_win_rad:hide()
			end
		end

	end
	for i=1,3 do 
		if (ContestCache.info.stage== 4 or ContestCache.info.stage == 5 or ContestCache.info.stage == 6) and i == ContestCache.info.self_way and not self:getFightIsEnd() then
			self.Panel_head[i]:show()
			local Image_head = g_seekWidgetByName(self.Panel_head[i],"Image_head")
			local headInfo = g_tab("TAB_RoleHead", g_player.configid)
			g_loadTextureByCode(Image_head,"res/icon/HeroHead/herohead_".. headInfo.s_HeadIcon ..".png",self)
		else
			self.Panel_head[i]:hide()
		end
	end

	self:drawEnrollState()

-- TAB_UnrealDistance = TAB_UnrealDistance or {}
-- TAB_UnrealDistance[-1] = {'StartTime', 's_StartTText', 's_ProgressText1', 's_ProgressText2', 's_ProgressText3', 's_EndText1', 's_EndText2'}
-- TAB_UnrealDistance[1] = {10000, '休战阶段', '休战中', '下周五开启活动报名', '0', '0', '0'}
-- TAB_UnrealDistance[2] = {50000, '报名阶段', '正在报名中', '剩余:%s', '未报名玩家无法参加战斗和获得奖励', '%s报名', '0'}
-- TAB_UnrealDistance[3] = {60000, '匹配阶段', '正在匹配对手', '剩余:%s', '0', '已匹配对手', '[%s服]'}
-- TAB_UnrealDistance[4] = {60600, '准备阶段', '正在准备中', '剩余:%s', '请配置您的出战队伍，并选择出征路线', '准备完毕', '本服共派出%s支队伍'}
-- TAB_UnrealDistance[5] = {70000, '行军阶段', '正在行军中', '剩余:%s', '0', '行军完毕', '0'}
-- TAB_UnrealDistance[6] = {72000, '战斗阶段', '战斗已进行', '%s', '0', '战斗结束', '[%s服]胜利'}
end

function UIContest:canGuess( ... )
	if ContestCache.info.stage == 6 and ContestCache.info.opp_serverid ~= 0 then
		return true
	end
	return false
end

function UIContest:drawEnrollState( ... )
	if ContestCache.info.enrolled == 1 then
		g_gray(self.Button_enroll)
		self.Text_enroll:setString(g_getStrById(2330))
		self.Text_match:hide()
		self.Text_ready:hide()
		self.Text_fight:hide()
		self.Text_attack:hide()
	else
		g_disGray(self.Button_enroll)
		self.Text_enroll:setString(g_getStrById(2492))
		self.Text_match:show()
		self.Text_ready:show()
		self.Text_fight:show()
		self.Text_attack:show()
		if ContestCache.info.opp_serverid == 0 and self.nowStateData.id >= 4 then
			local str = g_getStrById(4590)
			for i,v in ipairs(self.statesDownStr) do
				v:setString(str)
			end
			self.Text_match:hide()
			self.Text_ready:hide()
			self.Text_fight:hide()
			self.Text_attack:hide()
		else
			for i,v in ipairs(self.statesDownStr) do
				v:setString(g_getStrById(v:getTag()))
			end
		end
	end
end

function UIContest:getFightIsEnd( ... )
	if ContestCache.info.state and ContestCache.info.state == 1 then
		return true
	end
end

function UIContest:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_INIT_RESP then
		dump(ContestCache.info)
		self:updateState()
		self:drawState()
		self:drawRoadPos()
	elseif msgId == msg_pb.MSGID_COMPET_ENROLL_RESP then
		if reader.returncode ~= 0 then
			g_openTips(g_getStrById(4606))
			return
		else
			ContestCache.info.enrolled = 1
		end
		self:drawEnrollState()
		-- self:showReddot()
	elseif msgId == msg_pb.MSG_COMPET_UPDATE_STAGE_RESP then
		dump(ContestCache.info)
		self:drawState()
		self:drawRoadPos()
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_AWARD_RESP then
		if reader.returncode == 0 then
			g_award(reader)
		end	
	elseif msgId == msg_pb.MSGID_COMPET_CLOSED_RESP then
		self:drawState()
		g_closeDlgWithName("UIContestFightGuess")
	elseif msgId == msg_pb.MSGID_COMPET_UPDATE_SECTION_RESP then
		self:drawState()
		self:drawRoadPos()
	elseif msgId == msg_pb.MSGID_COMPET_ADVENTURE_AWARD_RESP then
		if reader.returncode == 0 and ContestCache.info.stage == 6 then
			self:drawState()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_COMPET_SELECT_ROUND_RESP then
		if reader.returncode == 0 then
			self:drawState()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_MISSION_GET_REWARD_RESP then
		if reader.returncode == 0 then
			-- self:showReddot()
		end
	end
end

return UIContest


