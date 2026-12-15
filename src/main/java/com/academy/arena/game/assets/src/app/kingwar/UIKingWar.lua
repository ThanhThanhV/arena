local UIKingWar = class("UIKingWar",UIBase)

function UIKingWar:onInit()
	self.csbPath = "res/ccs/UIKingWar.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))
	self.Text_war_time = g_seekWidgetByName(self.nodes.Image_warking,"Text_war_time")
	self.Text_war_num = g_seekWidgetByName(self.nodes.Image_warking,"Text_war_num")
	self.Panel_three_team = g_seekWidgetByName(self._root,"Panel_three_team")
	self.Button_rank =  g_seekWidgetByName(self.nodes.Panel_main,"Button_rank",handler(self,self.openRank))
	g_seekWidgetByName(self.nodes.Panel_main,"Button_shop",handler(self,self.openShop))
	g_seekWidgetByName(self.nodes.Panel_main,"Button_ques",handler(self,self.openRule))
	self.Panel_infor = g_seekWidgetByName(self.nodes.Panel_main,"Panel_infor")
	self.Text_integral = g_seekWidgetByName(self.Panel_infor,"Text_integral")
	self.Text_myrank = g_seekWidgetByName(self.Panel_infor,"Text_myrank")
	self.Text_times = g_seekWidgetByName(self.Panel_infor,"Text_times"):hide()
	self.Text_next_3 = g_seekWidgetByName(self.Panel_infor,"Text_next_3")
	self.Image_vs = g_seekWidgetByName(self.nodes.Panel_competition,"Image_vs")
	self.Panel_hero_1 = g_seekWidgetByName(self.nodes.Panel_competition,"Panel_hero_1")
	self.Panel_hero_2 = g_seekWidgetByName(self.nodes.Panel_competition,"Panel_hero_2")
	self.Button_team = g_seekWidgetByName(self.nodes.Panel_competition,"Button_team",handler(self,self.openLine))
	self.Text_war_time_com = g_seekWidgetByName(self.nodes.Panel_competition,"Text_war_time")
	self.Text_war_time_0 = g_seekWidgetByName(self.nodes.Panel_competition,"Text_war_time_0")
	self.Text_war_time_1 = g_seekWidgetByName(self.nodes.Panel_competition,"Text_war_time_1"):hide()
	self.Image_flag = g_seekWidgetByName(self.nodes.Panel_competition,"Image_flag")
	self.Image_wait_form = g_seekWidgetByName(self.nodes.Panel_competition,"Image_wait_form"):hide()
	self.Image_competition_bg = g_seekWidgetByName(self.nodes.Panel_competition,"Image_competition_bg")
	self.ListView_three_team = g_seekWidgetByName(self.nodes.Panel_competition,"ListView_three_team")
	self.Text_competition = g_seekWidgetByName(self.nodes.Panel_guess_close,"Text_competition")
	self.Text_competition:setString(g_getStrById(4265))
	g_setLabelScale(self.Text_competition)
	self.Button_competition = g_seekWidgetByName(self.nodes.Panel_guess_close,"Button_competition",handler(self,self.openPvp))
	self.Button_award = g_seekWidgetByName(self.nodes.Panel_guess_close,"Button_award",handler(self,self.openAward)):hide()
	self.Text_time_closeGuess = g_seekWidgetByName(self.nodes.Panel_guess_close,"Text_time")
	self.Image_time = g_seekWidgetByName(self.nodes.Panel_guess_close,"Image_time")
	self.Button_reward = g_seekWidgetByName(self.nodes.Panel_main,"Button_reward",handler(self,self.openAward))
	self.Button_reward_guess = g_seekWidgetByName(self.nodes.Panel_guess,"Button_reward",handler(self,self.openAward)):hide()
	self.Button_my_guess = g_seekWidgetByName(self.nodes.Panel_guess,"Button_my_guess",handler(self,self.openMyGuess))
	self.Button_look = g_seekWidgetByName(self.nodes.Panel_guess,"Button_look",handler(self,self.lookMatch))
	self.ListView_message = g_seekWidgetByName(self.nodes.Panel_guess,"ListView_message")
	self.ListView_three_team_1 = g_seekWidgetByName(self.nodes.Panel_guess,"ListView_three_team_1")
	self.Text_guess_des = g_seekWidgetByName(self.nodes.Panel_guess,"Text_guess_des")
	self.Text_guess_des:setString(g_getStrById(1402))
	self.Button_right = g_seekWidgetByName(self.nodes.Panel_race,"Button_right",handler(self,self.changePageRace))
	self.Button_left = g_seekWidgetByName(self.nodes.Panel_race,"Button_left",handler(self,self.changePageRace))
	self.Image_round_bg = g_seekWidgetByName(self.nodes.Panel_race,"Image_round_bg")
	self.ListView_btns = g_seekWidgetByName(self.nodes.Panel_race,"ListView_btns")
	self.Image_big_bg = g_seekWidgetByName(self._root,"Image_big_bg")
	g_seekWidgetByName(self.nodes.Panel_race,"Panel_match_fight"):hide()
	self.btns = {}
	for i=1,4 do
		local btn = g_seekWidgetByName(self.nodes.Panel_btn,"Button_war_"..i,handler(self,self.changePage))
		btn.index = i
		table.insert(self.btns,btn)
	end
	self.panels = {self.nodes.Panel_main,self.nodes.Panel_competition,self.nodes.Panel_guess,self.nodes.Panel_race}
	for i,v in ipairs(self.panels) do
		v:hide()
	end
	self.guessCoinId = g_tab("TAB_GlobleValue",10423,"Value") or 8046
	self.preparestart = tonumber(g_tab("TAB_GlobleValue",10464,"Value")) + g_getAppointTimestamp(0, 0, 0)
	self.prepareEnd = tonumber(g_tab("TAB_GlobleValue",10399,"Value"))
	self.guessingEnd = tonumber(g_tab("TAB_GlobleValue",10400,"Value")) 
	self.nodes.Panel_guess_close:hide()
	self.rechTime = g_server_time
	self.selectPage = 1
	self.ImageRound = {
		"ui_kingwar_42.png",
		"ui_kingwar_43.png",
		"ui_kingwar_44.png",
		"ui_kingwar_45.png",
		"ui_kingwar_46.png",
		"ui_kingwar_47.png",
		"ui_kingwar_48.png",
	}
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
	self:changePage(self.btns[self.selectPage])
	self:addReddot(self.__cname, self.Button_rank, -6, -6, CrosspvpCache.praiseidsRedpot, 1)
	self:addReddot(self.__cname, self.btns[1], -10, -10, CrosspvpCache.praiseidsRedpot, 1)
	self:addReddot(self.__cname, self.btns[3], -10, -10, CrosspvpCache.guessRedpot, 1)
	self:showReddot()
end

function UIKingWar:changePage(sender)
	for i,v in ipairs(self.panels ) do
		if i == sender.index then
			self.btns[i]:setEnabled(false)
			v:show()
		else
			self.btns[i]:setEnabled(true)
			v:hide()
		end
	end
	self.Image_team_bgs = {}
	self.selectPage = sender.index
	self.nodes.Panel_guess_close:hide()
	self.nodes.Image_warking:show()
	self.Text_war_num:setString(string.format(g_getStrById(4239), CrosspvpCache.round))
	if sender.index == 1 then
		self.nodes.Image_num:hide()
		g_loadTextureByCode(self.Image_big_bg,"res/images/UIKingWar/kingwar_bg_1.png",self)
		self:drawking()
	elseif sender.index == 2 then
		self.nodes.Image_num:hide()
		g_loadTextureByCode(self.Image_big_bg,"res/images/UIKingWar/kingwar_bg_1.png",self)
		self:drawCompete()
	elseif sender.index == 3 then
		-- if CrosspvpCache.round and CrosspvpCache.round == 7 then
		-- 	g_loadTextureByCode(self.Image_big_bg,"res/images/UIKingWar/kingwar_bg_3.png",self)
		-- else
		-- end
		self.nodes.Image_num:show()
		self.nodes.Image_num:loadTexture(self.ImageRound[CrosspvpCache.round],1)
		g_loadTextureByCode(self.Image_big_bg,"res/images/UIKingWar/kingwar_bg_2.png",self)
		self.nodes.Panel_guess_close:hide()
		self.nodes.Panel_guess:hide()
		self:drawGuess()
	elseif sender.index == 4 then
		self.nodes.Image_num:show()
		self.nodes.Image_num:loadTexture(self.ImageRound[CrosspvpCache.round],1)
		g_loadTextureByCode(self.Image_big_bg,"res/images/UIKingWar/kingwar_bg_2.png",self)
		self:drawRace()
	end
	if not CrosspvpCache.open_time then
		self.nodes.Image_warking:hide()
	end
	if self.canInitMessage then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
		self.canInitMessage = false
	end
end

function UIKingWar:drawking()
	self:calTime()
	local str = ""
	if CrosspvpCache.round then
		str = string.format(g_getStrById(2115),CrosspvpCache.round)
		if self.closeCompete then
			str = g_getStrById(1201)
		end
	else
		str = g_getStrById(356)
	end
	self.Text_integral:setString(string.format( g_getStrById(911),str ))
	local rankMax = CrosspvpCache.final_max_rank
	self.supreMacyRank = CrosspvpCache.rank
	self.isjoin = ""
	if rankMax == 0 then
		rankMax = g_getStrById(624)
	end
	if CrosspvpCache.rank == 0 then
		self.supreMacyRank = g_getStrById(624)
	end
	if CrosspvpCache.is_join == 0 then
		self.isjoin = g_getStrById(4492)
	else
		self.isjoin = g_getStrById(4493)
	end
	if CrosspvpCache.finalState == 0 then
		if CrosspvpCache.rank and CrosspvpCache.rank <= 32 then
			self.isjoin = g_getStrById(4492)
		else
			self.isjoin = g_getStrById(4493)
		end
	end
	self.Text_myrank:setString(string.format(g_getStrById(4018), rankMax or g_getStrById(1924)))
	self.Text_next_3:hide()
	self.Text_next_3_rich = self.Text_next_3_rich or g_createRichLabelByCopy(self.Text_next_3,"",OUTLINE_FLAG)
	if CrosspvpCache.finalState == 0 then
		self.Text_next_3_rich:setString(string.format(g_getStrById(4145),self.isjoin,self.supreMacyRank))
	else
		self.Text_next_3_rich:setString(string.format(g_getStrById(4539),self.isjoin))
	end
	self.Text_next_3_rich:setVisible(not self.closeCompete)
	local data = CrosspvpCache.showFinallist
	for i=1,8 do
		local Panel_hero = g_seekWidgetByName(self.nodes.Panel_main,"Panel_hero_"..i)
		local Text_name = g_seekWidgetByName(Panel_hero,"Text_name")
		local Text_server = g_seekWidgetByName(Panel_hero,"Text_server")
		local Text_rank_num = g_seekWidgetByName(Panel_hero,"Text_rank_num")
		local Image_no_men = g_seekWidgetByName(Panel_hero,"Image_no_men")
		local Image_head = g_seekWidgetByName(Panel_hero,"Image_head")
		local Text_level = g_seekWidgetByName(Panel_hero,"Text_level"):hide()
		local Image_head_bg = g_seekWidgetByName(Panel_hero,"Image_head_bg"):hide()
		Text_rank_num:setString(i)
		if data and next(data) and data[i] then
			Text_rank_num:show()
			Image_no_men:hide()
			Image_head:show()
			Text_name:show()
			Text_server:show()
			Image_head_bg:show()
			Text_name:setString(data[i].name)
			Text_server:setString(data[i].server_title)
			g_setPlayerIcon(self,Image_head,data[i].headid,data[i].frameid,nil,data[i].level)
			Panel_hero.isOpen = true
			Panel_hero.data   = data[i]
			UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.lookPlayer))
		else
			Image_head_bg:hide()
			Text_rank_num:hide()
			Image_head:hide()
			Image_no_men:show()
			Text_name:hide()
			Text_server:hide()
		end
	end
	-- if CrosspvpCache.finalState ~= 0 then
			-- end
end

function UIKingWar:lookPlayer(sender)
	if sender.isOpen then
		g_look_other_player({playerid = sender.data.playerid,serverinstance = sender.data.server_instance })
	end
end

function UIKingWar:calTime()
	if not CrosspvpCache.open_time then
		self.Text_times:show()
		local str = g_FormatUnixTime2Date(CrosspvpCache.start_time).month..g_getStrById(1041) .. g_FormatUnixTime2Date(CrosspvpCache.start_time).day .. g_getStrById(1042)
		local Time = CrosspvpCache.start_time + tonumber(g_tab("TAB_GlobleValue",10375,"Value")) + tonumber(g_tab("TAB_GlobleValue",10374,"Value") + 1) * 24 * 3600
		self.Text_times:setString(string.format( g_getStrById(4491),g_FormatUnixTime2Date(Time).month,g_FormatUnixTime2Date(Time).day))
		return
	end

	local str = g_FormatUnixTime2Date(CrosspvpCache.open_time).month..g_getStrById(1041) .. g_FormatUnixTime2Date(CrosspvpCache.open_time).day .. g_getStrById(1042)
	self.endTime = CrosspvpCache.open_time + 7 * 24 * 3600 - 1
	self.nextTime = self.endTime + 7 * 24 * 3600
	local endTime = CrosspvpCache.open_time + 7 * 24 * 3600 - 3600
	self.nextTimeStr = string.format(g_getStrById(4491),g_FormatUnixTime2Date(self.nextTime).month,g_FormatUnixTime2Date(self.nextTime).day)
	local endstr = g_FormatUnixTime2Date(endTime).month..g_getStrById(1041) .. g_FormatUnixTime2Date(endTime).day .. g_getStrById(1042)
	self.CompetTime = str.."-"..endstr
	self.closeCompete = g_server_time > self.endTime or CrosspvpCache.round > 7
	self.week = tonumber( os.date("%w",g_server_time))
end

function UIKingWar:openRank()
	g_openDlgWithName("UIKingWarRank",nil)
end

function UIKingWar:openShop()
	PushManager.push()
	g_openDlgWithName("UIServerShop",nil,{shopId = 41})
end

function UIKingWar:openRule()
	g_openDlgWithName("UIRule",nil,{111})
end

function UIKingWar:changeLine(sender)
	-- if not CrosspvpCache.islinehasHero(32) then
	-- 	g_getStrById(2846)
	-- 	return
	-- end
	-- if self.isRun then
	-- 	return
	-- end
	-- self.isRun = true
	-- local move1 = cc.MoveTo:create(0.5,cc.p(self.Image_team_bgs[sender.index + 1]:getPosition()))
	-- local move2 = cc.MoveTo:create(0.5,cc.p(self.Image_team_bgs[sender.index]:getPosition()))
	-- local func = cc.CallFunc:create(function ( ... )
		-- body
		local tempLines = table.clone(g_player.lineups[34])
		if sender.index == 1 then
			tempLines[1] = g_player.lineups[34][2]
			tempLines[1].index = 0
			tempLines[2] = g_player.lineups[34][1]
			tempLines[2].index = 1
		else
			tempLines[2] = g_player.lineups[34][3]
			tempLines[2].index = 1
			tempLines[3] = g_player.lineups[34][2]
			tempLines[3].index = 2
		end
		local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
		reader.lineuptype = 34
		for i,v in ipairs(tempLines) do
			local lineups = reader.lineups:add()
			lineups.lineuptype = 34
			lineups.index = v.index
			lineups.formationid = v.formationid
			lineups.weaponid = v.weaponid
			lineups.heartenid = v.heartenid
			lineups.relieferid = v.relieferid
			for _i,_v in ipairs(v.heroid) do
				lineups.heroid:append(_v)
			end
			for _i,_v in ipairs(v.cards) do
				lineups.cards:append(_v)
			end
		end
		-- dump(tempLines)
		-- local temp = self.Image_team_bgs[sender.index + 1]
		-- self.Image_team_bgs[sender.index + 1] = self.Image_team_bgs[sender.index]
		-- self.Image_team_bgs[sender.index] = temp
		self.ischangLine = true
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
		-- self.isRun = false
	-- end)
	-- local se = cc.Sequence:create(move1,func)
	-- self.Image_team_bgs[sender.index]:runAction(se)
	-- self.Image_team_bgs[sender.index +1]:runAction(move2)
end

function UIKingWar:drawLines(listView,left,right,isHidLine)
	local rightLine = right.final_lineups
	local leftLine  = left.final_lineups
	local Panel_three_team
	if #listView:getChildren() > 0 then
		Panel_three_team = listView:getChildren()[1]
	else
		listView:removeAllChildren()
		listView:stopAllActions()
		Panel_three_team = self.Panel_three_team:clone()
	end
	local Panel_hero_item = g_seekWidgetByName(Panel_three_team,"Panel_hero_item")
	local Button_change_1 = g_seekWidgetByName(Panel_three_team,"Button_change_1",handler(self,self.changeLine))
	Button_change_1.index = 1
	local Button_change_2 = g_seekWidgetByName(Panel_three_team,"Button_change_2",handler(self,self.changeLine))
	Button_change_2.index = 2
	local Text_left_name = g_seekWidgetByName(Panel_three_team,"Text_left_name")
	local Text_right_name = g_seekWidgetByName(Panel_three_team,"Text_right_name")
	local Button_review = g_seekWidgetByName(Panel_three_team,"Button_review",handler(self,self.lookMatch))
	Button_review.data = {}
	local Image_leftwin = g_seekWidgetByName(Panel_three_team,"Image_leftwin"):hide()
	local Image_rightwin = g_seekWidgetByName(Panel_three_team,"Image_rightwin"):hide()
	local  numStrong,lastRound = CrosspvpCache.getPlayerMaxRound() 
	if listView:getName() == "ListView_three_team_1" then
		Button_change_1:hide()
		Button_change_2:hide()
	else
		if self.Button_team:isVisible() then
			Button_change_1:show()
			Button_change_2:show()
		else
			Button_change_1:hide()
			Button_change_2:hide()
		end
	end
	if CrosspvpCache.state == 3 or (lastRound and lastRound < CrosspvpCache.round and isHidLine ) or self.closeCompete then
		local round = math.min(CrosspvpCache.round,7)
		if isHidLine and lastRound < CrosspvpCache.round and lastRound then
			round = lastRound
		end
		Image_leftwin:show()
		Image_rightwin:show()
		if CrosspvpCache.battle_ids[round] and CrosspvpCache.battle_ids[round][right.playerid] then
			Button_review.data.battle_ids = CrosspvpCache.battle_ids[round][right.playerid]
			Image_leftwin:loadTexture('common_245.png',1)
			Image_rightwin:loadTexture('common_244.png',1)
		elseif CrosspvpCache.battle_ids[round] and CrosspvpCache.battle_ids[round][left.playerid] then
			Button_review.data.battle_ids = CrosspvpCache.battle_ids[round][left.playerid]
			Image_leftwin:loadTexture('common_244.png',1)
			Image_rightwin:loadTexture('common_245.png',1)
		end
		Button_review:show()
	else
		Button_review:hide()
	end
	dump(Button_review.data.battle_ids)
	if not isHidLine then
		Text_left_name:setString(g_getStrById( 4377))
		Text_right_name:setString(g_getStrById( 4378))
	else
		Text_left_name:setString(g_getStrById( 4375))
		Text_right_name:setString(g_getStrById( 4376))
	end
	-- Button_change_1:hide()
	-- Button_change_2:hide()
	self.ListViews = {}
	self.Text_powers = {}
	if not self.Image_team_bgs then
		self.Image_team_bgs = {}
	end
	for i=1,3 do
		local Image_team_bg = g_seekWidgetByName(Panel_three_team,"Image_team_bg_"..i)
		if self.Image_team_bgs[i] then
			Image_team_bg = self.Image_team_bgs[i]
		end
		local ListView_team = g_seekWidgetByName(Image_team_bg,"ListView_team_1")
		local Text_round = g_seekWidgetByName(Image_team_bg,"Text_round")
		local Text_fight_num = g_seekWidgetByName(Image_team_bg,"Text_fight_num_1")
		local Image_fight = g_seekWidgetByName(Image_team_bg,"Image_fight_1")
		local Image_eye_1 = g_seekWidgetByName(Image_team_bg,"Image_eye_1",handler(self,self.hideLines)):hide()
		Image_eye_1.index = i
		Image_eye_1.type = 1
		local Image_eye_2 = g_seekWidgetByName(Image_team_bg,"Image_eye_2"):hide()
		Image_eye_2.index = i
		Image_eye_2.type = 2
		Text_round:setString(g_getStrById(4371 + i))
		if isHidLine then
			Image_eye_1:show()
			Image_eye_2:show()
			self:setHideLine(Image_eye_1)
			self:setHideLine(Image_eye_2)
		end
		Text_fight_num:setPositionX(Image_fight:getPositionX() + (Image_fight:getContentSize().width / 2))
		if next(leftLine) then
			Text_fight_num:setString(leftLine[i].fightpower)
			self:drawHero(ListView_team,Panel_hero_item,self:emptyHeroData(leftLine[i].heroes,i))
			ListView_team.power = leftLine[i].fightpower
			Panel_hero_item.actData = left
			table.insert(self.Text_powers,Text_fight_num)
			table.insert(self.ListViews,ListView_team)
		else
			Text_fight_num:setString(0)
			self:drawHero(ListView_team,Panel_hero_item,self:emptyHeroData())
		end
		local ListView_team_other = g_seekWidgetByName(Image_team_bg,"ListView_team_2")
		local Text_fight_num_other = g_seekWidgetByName(Image_team_bg,"Text_fight_num_2")
		local Image_fight_other = g_seekWidgetByName(Image_team_bg,"Image_fight_2")
		Text_fight_num_other:setPositionX(Image_fight_other:getPositionX() + (Image_fight_other:getContentSize().width / 2))
		if next(rightLine) then
			-- print("=========================>",Image_team_bg:getName(),i,rightLine[i].fightpower)
			Text_fight_num_other:setString(rightLine[i].fightpower)
			if g_isFinishByIndex(right.final_hide,i) and isHidLine then
				Text_fight_num_other:setString(" ??? ")
			end
			Panel_hero_item.actData = right
			self:drawHero(ListView_team_other,Panel_hero_item,self:emptyHeroData(rightLine[i].heroes,i,isHidLine,right))
		else
			Text_fight_num_other:setString(0)
			self:drawHero(ListView_team_other,Panel_hero_item,self:emptyHeroData())
		end
		if #self.Image_team_bgs < 3 then
			table.insert(self.Image_team_bgs,Image_team_bg)
		end
	end
	if #listView:getChildren() > 0 then
	else
		listView:pushBackCustomItem(Panel_three_team)
	end
end

function UIKingWar:emptyHeroData(heroes,index,isHidLine,data)
	local temphero = table.clone(heroes) or {}
	local allhero =  {}
	for i,v in ipairs(temphero) do
		if v.wtype == 5 or v.wtype == 1 then
			table.insert(allhero,v)
		end
	end
	local func1 = function()
		local info = {}
		info.configid = 11202
		info.block = true
		return info
	end
	if isHidLine then
		for i,v in ipairs(allhero) do
			if g_isFinishByIndex(data.final_hide,index) then
				local data = func1()
				data.ishide = true
				allhero[i] = data
			end
		end
	end
	for i=#allhero,5 do
		table.insert(allhero,func1())
	end
	return allhero
end

function UIKingWar:drawHero(listView,item,data)

	if data then
		listView:stopAllActions()
		listView:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = listView, -- 列表
		    num = 3, --每行多少列
		    datas = data, --所有数据
		    item = item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	end
end

function UIKingWar:upDateList(item)
	item:stopAllActions()
	item:removeAllChildren()
	item:setName("Panel_hero_item:clone")
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData =  item.data})
	if item.data.wtype and item.data.wtype == 5 then
		nitem.nodes.Image_help_player:show()
	end
	if item.data.block then
		nitem.Image_race_type:hide()
		nitem.Text_lv:hide()
		nitem.Panel_star:hide()
		nitem.Image_bg:loadTexture("quality_bg_0.png",1)
		-- g_gray(nitem.Image_icon)
		if item.data.ishide then
			nitem.Image_icon:show()
		else
			nitem.Image_icon:hide()
		end
		g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_0.png",self)
	else
		UIBase:addTouchEventListenerWithType(item,function()
	        g_look_all_hero({id = item.data.playerid ,serverinstance = item.data.server_instance ,heroid = item.data.primaryid})
		end)
	end
	item:addChild(nitem)
end
function UIKingWar:setHideLine(node)
	self.kingwarLineHide =  CrosspvpCache.myInfo.final_hide
	local isHidLine = g_isFinishByIndex(self.kingwarLineHide,node.index)
	if node.type == 2 then
		isHidLine = CrosspvpCache.isRivalHideLine(node.index)
	end
	if isHidLine then
		node:loadTexture('ui_kingwar_41.png',1)
	else
		node:loadTexture('ui_kingwar_40.png',1)
	end
end

function UIKingWar:hideLines(sender)
	if self.curStage ~= 1 then
		return
	end
	local num = 0
	for i=1,3 do
		if i == sender.index then
			local temp = 0
			if g_getFinishByIndex(self.kingwarLineHide, i) == 0 then
				temp = 1
			end
			num = num + temp*2^(i-1)
		else
			num = num + g_getFinishByIndex(self.kingwarLineHide, i)*2^(i-1)
		end
	end
	if num > 6 then
		g_showTipsById(4599)
		return
	end
	if not g_isFinishByIndex(self.kingwarLineHide,sender.index) then
		sender:loadTexture(g_getdecode('ui_kingwar_41.png'), 1)
	else
		sender:loadTexture(g_getdecode('ui_kingwar_40.png'), 1)
	end
	self.kingwarLineHide = num
	local reader = crosspvp_pb.MSG_CROSSPVP_FINAL_HIDE_REQ()
	reader.hide = num
	printLog(reader)
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_HIDE_REQ,reader)
end

function UIKingWar:drawCompete()
	self:drawState()
	self.oldStage = self.curStage
end

function UIKingWar:drawState(isGuess)
	local index = 3
	if (CrosspvpCache.finalState == 0)  then
		index = 1
	elseif CrosspvpCache.is_join == 0 then
		index = 2
	end
	-- dump(index)
	if index == 1 then
		--未开启时
		self.Image_vs:hide()
		self.Panel_hero_1:hide()
		self.Panel_hero_2:hide()
		self.Button_team:hide()
		self.Text_war_time_com:hide()
		self.Text_war_time_0:show()
		self.Text_war_time_0:setString(g_getStrById(4147))
		self.Text_war_time_1:hide()
		self.ListView_three_team:hide()
		self.Image_wait_form:show()
		-- self.Image_competition_bg:hide()
	elseif index == 2 then
		--未入围
		self.Image_vs:hide()
		self.Panel_hero_1:hide()
		self.Panel_hero_2:hide()
		self.Button_team:hide()
		self.Text_war_time_com:show()
		self.Text_war_time_0:hide()
		self.Text_war_time_1:hide()
		self.ListView_three_team:hide()
		self.nodes.Panel_competition:hide()
		self.nodes.Panel_guess_close:show()
		self:drawcloseguess()
		if isGuess then
			self.nodes.Panel_guess_close:hide()
			self.Text_war_time_1:show()
			self.Image_vs:hide()
			self.Panel_hero_1:hide()
			self.Panel_hero_2:hide()
			self.Button_team:hide()
			self.ListView_three_team:hide()
			self.nodes.Panel_competition:show()
		end
		-- self.Image_competition_bg:hide()
	else
		--入围
		self.Image_vs:show()
		self.Panel_hero_1:show()
		self.Panel_hero_2:show()
		self.Button_team:show()
		self.Text_war_time_com:hide()
		self.Text_war_time_0:show()
		local isEmpty,round = CrosspvpCache.isHaveMatch()
		if isEmpty then
			self.Text_war_time_0:setString(string.format( g_getStrById(4611),round - 1))
		else
			self.Text_war_time_0:setString(string.format( g_getStrById(4239),CrosspvpCache.round))
		end
		self.Text_war_time_1:show()
		if self.curStage ~= 1 then
			self.Button_team:hide()
		end
		if not CrosspvpCache.rival or CrosspvpCache.rival.playerid == 0 then
			self.Image_vs:hide()
			self.Panel_hero_1:hide()
			self.Panel_hero_2:hide()
			self.Button_team:hide()
			self.Image_wait_form:show()
			self.ListView_three_team:hide()
			self.nodes.Panel_competition:show()
		else
			self:setPlayer(self.Panel_hero_1,CrosspvpCache.myInfo)
			self:setPlayer(self.Panel_hero_2,CrosspvpCache.rival)
			self.ListView_three_team:show()
			if self.closeCompete then
				self:setCompetText()
				self.Button_team:hide()
			end
			local myInfo = CrosspvpCache.myInfo
			if g_server_time <  g_getAppointTimestamp(0, 0, 12) then
				myInfo = CrosspvpCache.getHeroInfoBylines(34)
			end
			self:drawLines(self.ListView_three_team,myInfo ,CrosspvpCache.rival,true)
		end
	end
end

function UIKingWar:setCompetText()
	if self.Text_war_time_1 then
		self.Text_war_time_1:hide()
		self.rich_Text_war_time_1 = self.rich_Text_war_time_1 or g_createRichLabelByCopy(self.Text_war_time_1,"",OUTLINE_FLAG)
		self.rich_Text_war_time_2 = self.rich_Text_war_time_2 or g_createRichLabelByCopy(self.Text_war_time_1,"")
		local str = ""
		if CrosspvpCache.battle_ids[CrosspvpCache.round] and CrosspvpCache.battle_ids[CrosspvpCache.round][g_player.id] then
			--当前轮获得胜利
			if CrosspvpCache.round == 7 then
				str = g_getStrById(4510)
			else
				str = g_getStrById(4508)
			end
			self.rich_Text_war_time_1:hide()
			self.rich_Text_war_time_2:show()
			self.rich_Text_war_time_2:setString(str)
		else
			self.rich_Text_war_time_1:show()
			self.rich_Text_war_time_2:hide()
			local round = CrosspvpCache.getPlayerMaxRound()
			if round == CrosspvpCache.round then
				str = g_getStrById(4509)
				self.rich_Text_war_time_1:setString(str)
			else
				self.Text_war_time_1:hide()
				if not self.lookingself and not self.isCanFight then
					str = string.format( g_getStrById(4497),round)
					if round == 2 then
						str = g_getStrById(4525)
						self.rich_Text_war_time_1:hide()
						self.rich_Text_war_time_2:show()
						self.rich_Text_war_time_2:setString(str)
					else
						self.rich_Text_war_time_1:setString(str)
					end
				else
					self.rich_Text_war_time_1:setString("")
				end
			end
		end
	end
end

function UIKingWar:myPlyerInfo()
	local data = {}
	data.headid = g_player.configid
	data.frameid = g_player.head_frame
	data.server_instance = g_player.instancse
	data.name = g_player.name
	data.level = g_player.lv
	data.playerid = g_player.id
	data.server_title = g_player.server_title
	return data
end

function UIKingWar:setPlayer(node,data)
	local Image_head = g_seekWidgetByName(node,"Image_head")
	local Text_level = g_seekWidgetByName(node,"Text_level"):hide()
	local Text_name = g_seekWidgetByName(node,"Text_name")
	Text_name:setString("["..data.server_title.."]"..data.name)
	g_setPlayerIcon(self,Image_head,data.headid,data.frameid,nil,data.level)
	UIBase:addTouchEventListenerWithType(node,function()
		g_look_other_player({playerid = data.playerid,serverinstance = data.server_instance})
	end)
end

function UIKingWar:openLine()
	g_openDlgWithName("UILine",DlgManager._ui,{
        _type = GameConst.FIGHT_TYPE_5004,
        line_type = 34,
        uifrom = 'UIKingWar',
        page = 1,
        iskingwar = true,
        monsterDatas = CrosspvpCache.rival,
        uifromZOrder = DlgManager._ui,
        rightName = CrosspvpCache.rival.name
    })
end

function UIKingWar:drawGuess()
	self.nodes.Image_warking:hide()
	if CrosspvpCache.finalState == 0 then
		self.nodes.Panel_guess_close:show()
		self.nodes.Panel_guess:hide()
		self:drawcloseguess()
	else
		if CrosspvpCache.getCurseasonfristRound() and CrosspvpCache.getCurseasonfristRound() <= CrosspvpCache.round then
			self.nodes.Panel_guess_close:hide()
			self.nodes.Panel_guess:show()
			self:drawopenguess()
		else
			self.nodes.Panel_guess_close:hide()
			self.nodes.Panel_guess:hide()
			-- self:drawcloseguess()
			self:drawState(true)
		end
	end
end

function UIKingWar:drawcloseguess()
	-- self.nodes.Image_warking:show()
	local Text_guess_eligibility = g_seekWidgetByName(self.nodes.Panel_guess_close,"Text_guess_eligibility")
	self.rich_Text_guess_eligibility = self.rich_Text_guess_eligibility or g_createRichLabelByCopy(Text_guess_eligibility,"")
	self.rich_Text_guess_eligibility:setString(g_getStrById(4148))
	g_setLabelScale(self.rich_Text_guess_eligibility)
	self.rich_Text_guess_eligibility:setContentSize(Text_guess_eligibility:getContentSize().width, 0)
	self.rich_Text_guess_eligibility:ignoreContentAdaptWithSize(false)
	self.rich_Text_guess_eligibility:formatText()
	local Text_guess_person = g_seekWidgetByName(self.nodes.Panel_guess_close,"Text_guess_person"):hide()
	-- self.rich_Text_guess_person = self.rich_Text_guess_person or g_createRichLabelByCopy(Text_guess_person,"")
	-- self.rich_Text_guess_person:setString(string.format(g_getStrById(4150),self.isjoin,self.supreMacyRank))
	if CrosspvpCache.finalState == 0 then
		self.Text_time_closeGuess:show()
		self.Text_time_closeGuess:setString(self.Text_times:getString())
		-- self.nodes.Image_warking:hide()
	else
		self.Text_time_closeGuess:show()
		self.Image_time:show()
		self.Text_time_closeGuess:setString(self.isjoin)
		-- self.richtext_Text_time_closeGuess = self.richtext_Text_time_closeGuess or g_createRichLabelByCopy(self.Text_time_closeGuess,self.isjoin)
	end
end

function UIKingWar:openPvp()
	g_openDlgWithName("UISupremacy",DlgManager._ui)
end

function UIKingWar:openAward()
	g_openDlgWithName("UIKingWarReward",nil)
end

function UIKingWar:drawopenguess()
	self.Button_look.data = CrosspvpCache.GuessInfo.MatchInfo
	self.Image_time:show()
	local Text_war_num = g_seekWidgetByName(self.nodes.Panel_guess,"Text_war_num"):hide()
	Text_war_num:setString(string.format(g_getStrById(4239),CrosspvpCache.GuessInfo.MatchInfo.round))
	if (self.curStage == 1) then
		Text_war_num:setString(g_getStrById(4495))
	end
	self.Text_war_time_guess = g_seekWidgetByName(self.nodes.Panel_guess,"Text_war_time"):hide()
	local Image_guess_icon = g_seekWidgetByName(self.nodes.Panel_guess,"Image_guess_icon")
	local Text_guess_num = g_seekWidgetByName(self.nodes.Panel_guess,"Text_guess_num")
	local Image_title_black = g_seekWidgetByName(self.nodes.Panel_guess,"Image_title_black"):hide()
	local Image_tips = g_seekWidgetByName(self.nodes.Panel_guess,"Image_tips"):hide()
	local Text_tips = g_seekWidgetByName(self.nodes.Panel_guess,"Text_tips")
	g_loadTextureByCode(Image_guess_icon,"res/icon/Item/item_"..self.guessCoinId..".png",self)
	g_showItemTips(Image_guess_icon,{configid = self.guessCoinId})
	Text_guess_num:setString(CrosspvpCache.final_score)
	Text_guess_num:setString(g_getBigNumString(ItemCache.getItemCount(self.guessCoinId)))
	if self.curStage == 1 then
		self:drawPlayer(1,{})
		self:drawPlayer(2,{})
		self:updateinfor({},{})
	else
		self:drawPlayer(1,CrosspvpCache.GuessInfo.MatchInfo.player1)
		self:drawPlayer(2,CrosspvpCache.GuessInfo.MatchInfo.player2)
		self:updateinfor(CrosspvpCache.GuessInfo.MatchInfo.player1,CrosspvpCache.GuessInfo.MatchInfo.player2)
	end
	if next(CrosspvpCache.GuessInfo.MatchInfo.player1.final_lineups) then
		self.ListView_three_team_1:show()
		if self.curStage == 1 then
			self.ListView_three_team_1:hide()
		else
			self:drawLines(self.ListView_three_team_1,CrosspvpCache.GuessInfo.MatchInfo.player1,CrosspvpCache.GuessInfo.MatchInfo.player2)
		end
	else
		self.ListView_three_team_1:hide()
	end
	if not self.ListView_three_team_1:isVisible() then
		Image_tips:show()
		Text_tips:setString(g_getStrById(4495))
	end
	self.oldStage = self.curStage
end

function UIKingWar:drawPlayer(index,player)
	local Panel_hero_effect = g_seekWidgetByName(self.nodes.Panel_guess,"Panel_hero_effect_"..index)
	local Text_player_name = g_seekWidgetByName(self.nodes.Panel_guess,"Text_player_name_"..index)
	local Image_win = g_seekWidgetByName(self._root,"Image_win_"..index):hide()
	Panel_hero_effect:removeAllChildren()
	self.Button_look:hide()
	if next(player) and player.playerid ~= 0 then
		-- :hide()
		Text_player_name:show()
		if CrosspvpCache.GuessInfo.MatchInfo.win_player_id and CrosspvpCache.GuessInfo.MatchInfo.win_player_id ~= 0 then
			self.Button_look:show()
			Image_win:show()
			if player.playerid == CrosspvpCache.GuessInfo.MatchInfo.win_player_id then
				Image_win:loadTexture('common_244.png',1)
			else
				Image_win:loadTexture('common_245.png',1)
			end
		end
		Text_player_name:setString('['..player.server_title..']'..player.name)
		local effect = GameEffect.createEffect(self,0, g_Modelid(player.modelid), nil, nil, false, true)
		effect:setScale(0.5)
		if index == 2 then
			effect:setScaleX(-0.5)
		end
		effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
		effect:setAnimation(0,"holdon",true)
		effect:addTo(Panel_hero_effect)
		self:addTouchEventListenerWithType(Panel_hero_effect, function()
			g_look_other_player({playerid = player.playerid,serverinstance = player.server_instance})
		end)
	else
		Text_player_name:hide()
		local sketch = GameEffect.createEffect(self,3,100000,nil,nil,false,true)
		sketch:setPosition(cc.p(Panel_hero_effect:getContentSize().width/2,0))
		sketch:setAnimation(0,"holdon",true)
		sketch:setScale(0.5)
		if index == 2 then
			sketch:setScaleX(-0.5)
		end
		sketch:addTo(Panel_hero_effect)
	end
end

function UIKingWar:updateinfor(blue,red)
	local Button_vote_blue = g_seekWidgetByName(self.nodes.Panel_guess,"Button_vote_blue",handler(self,self.selectGuess))
	Button_vote_blue.playerdata = blue
	Button_vote_blue.isCanGuess = next(blue) and blue.playerid ~= 0
	local Button_vote_red = g_seekWidgetByName(self.nodes.Panel_guess,"Button_vote_red",handler(self,self.selectGuess))
	Button_vote_red.playerdata = red
	Button_vote_red.isCanGuess = next(red) and red.playerid ~= 0
	local LoadingBar_red = g_seekWidgetByName(self.nodes.Panel_guess,"LoadingBar_red")
	local LoadingBar_blue = g_seekWidgetByName(self.nodes.Panel_guess,"LoadingBar_blue")
	local Text_name_blue = g_seekWidgetByName(self.nodes.Panel_guess,"Text_name_blue")
	local Text_name_red = g_seekWidgetByName(self.nodes.Panel_guess,"Text_name_red")
	local Text_odds_blue = g_seekWidgetByName(self.nodes.Panel_guess,"Text_odds_blue")
	local Text_odds_red = g_seekWidgetByName(self.nodes.Panel_guess,"Text_odds_red")
	local Text_vote_blue = g_seekWidgetByName(self.nodes.Panel_guess,"Text_vote_blue")
	local Text_vote_red = g_seekWidgetByName(self.nodes.Panel_guess,"Text_vote_red")
	dump(CrosspvpCache.round)
	local odd = string.format(string.format(g_getStrById(1054), g_tab("TAB_CrossPvpBet",math.min(CrosspvpCache.round,7),"Odds") / 100))
	Text_odds_blue:setString(odd)
	Text_odds_red:setString(odd)
	Text_name_blue:setString(blue.name)
	Text_name_red:setString(red.name)
	LoadingBar_blue:setPercent(CrosspvpCache.getGuessPlayerNum()*100)
	if CrosspvpCache.GuessInfo.guess_player_id == blue.playerid and blue.playerid ~= 0 then
		Text_vote_blue:setString(g_getStrById(1247))
		Text_vote_red:setString(g_getStrById(866))
	elseif CrosspvpCache.GuessInfo.guess_player_id == red.playerid and red.playerid ~= 0 then
		Text_vote_blue:setString(g_getStrById(866))
		Text_vote_red:setString(g_getStrById(1247))
	else
		Text_vote_blue:setString(g_getStrById(866))
		Text_vote_red:setString(g_getStrById(866))
	end
	if self.curStage ~= 2 then
		g_gray(Button_vote_blue)
		g_gray(Button_vote_red)
	else
		g_disGray(Button_vote_blue)
		g_disGray(Button_vote_red)
	end
end

function UIKingWar:selectGuess(sender)
	if self.curStage ~= 2 then
		 return g_showTipsById(3092)
	end
	if CrosspvpCache.GuessInfo.guess_player_id ~= 0 then
		return g_showTipsById(3093)
	end
	if sender.isCanGuess then
		g_openDlgWithName("UIKingWarGuessCost",nil,{data = sender.playerdata})
	end
end

function UIKingWar:openMyGuess(sender)
	g_openDlgWithName("UIKingWarGuess",nil,{curStage =self.curStage})
end

function UIKingWar:lookMatch(sender)
	if self.islookMatch then
		return
	end
	if sender.data and next(sender.data) and next(sender.data.battle_ids) then
		self.islookMatch = true
	    local reader = player_pb.MSG_PLAYER_WATCH_WORLD_REPLAYS_REQ()
	    for i,v in ipairs(sender.data.battle_ids) do
	        reader.battle_ids:append(v)
	    end
	    printLog(reader)
	    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_WATCH_WORLD_REPLAYS_REQ,reader)
	end
end

function UIKingWar:drawRace()
	self.nodes.Image_warking:hide()
	if CrosspvpCache.finalState == 0 then
		self.nodes.Image_warking:hide()
	end
	self.Panel_match_top = g_seekWidgetByName(self.nodes.Panel_race,"Panel_match_top")
	self.Button_matchs = {}
	local round = CrosspvpCache.getCurseasonPlaynum() or 1
	for i=1,3 do
		local Button_match = g_seekWidgetByName(self.nodes.Panel_race,"Button_match_"..i,handler(self,self.changeMatch))
		Button_match.index = i
		Button_match.round = round or 1
		local Text_match_top = g_seekWidgetByName(Button_match,"Text_match_top")
		Button_match.Text_match_top = Text_match_top
		if i==2 then
			-- Button_match:hide()
			Button_match:setEnabled(false)
			if CrosspvpCache.finalState == 0 then
				Text_match_top:setString(g_getStrById( 356))
			else
				local strRound = CrosspvpCache.round
				if CrosspvpCache.getCurseasonfristRound() > CrosspvpCache.round then
					strRound = CrosspvpCache.getCurseasonfristRound()
				end
				Text_match_top:setString(string.format( g_getStrById(2115),strRound))
				if self.closeCompete then
					Text_match_top:setString(g_getStrById(1201))
				end
			end
		elseif i == 1 then
			if round == 1 then
				Text_match_top:setString(g_getStrById(2953))
			elseif round == 2 then
				Text_match_top:setString(g_getStrById(994))
			else
				Text_match_top:setString(g_getStrById(993))
			end
			if CrosspvpCache.getCurseasonfristRound() == 2 then
				Text_match_top:setString(g_getStrById(994))
			end

		else
			Text_match_top:setString(g_getStrById(991))
		end
		table.insert(self.Button_matchs,Button_match)
	end
	self:changeMatch(self.Button_matchs[1])
end

function UIKingWar:changeMatch(sender)
	if sender.index == 2 then
		return
	end
	for i,v in ipairs(self.Button_matchs) do
		if i ~= sender.index then
			v:setBright(true)
	        v.Text_match_top:setColor(cc.c3b(242,226,176))
	    else
			v:setBright(false)
		    v.Text_match_top:setColor(cc.c3b(113,49,11))
		end
	end
	self.selectMatchIndex = sender.index
	self.Button_1 = self.Button_1 or g_seekWidgetByName(self.nodes.Panel_race,"Button_1")
	self.ListView_btns:removeAllChildren()
	self.ListView_btns:stopAllActions()
	self.selectGoup = nil
	self.gropButton = {}
	self:initMatch()
	if sender.index == 3 then
		self.Button_left:hide()
		self.Button_right:hide()
		self.Image_round_bg:hide()
	else
		self.Button_left:show()
		self.Button_right:show()
		self.Image_round_bg:show()
	end
	local Image_top_bg = g_seekWidgetByName(self.Panel_match_top,"Image_top_bg")
	if sender.index == 3 or CrosspvpCache.getCurseasonfristRound() == 2 then
		Image_top_bg:loadTexture("ui_kingwar_32.png",1)
	else
		Image_top_bg:loadTexture("ui_kingwar_25.png",1)
	end
	local round = sender.round
	if sender.index == 3 and round < 5 then
		self:drawWinPlayer(g_seekWidgetByName(self.Panel_match_top,"Panel_winner"),nil,true)
		return
	elseif sender.index == 1 then
		round = math.min(round,5)
		if CrosspvpCache.getCurseasonfristRound() == 2 then
			round = math.min(round,4)
		end
	end
	if  not next( CrosspvpCache.getMathbyround(round,sender.index)) then
		return
	end
	local roundData = CrosspvpCache.getMathbyround(round,sender.index)
	-- self.Button_left:show()
	-- self.Button_right:show()
	if #roundData < 5 then
		for i=1,5 - #roundData do
			local Button = self.Button_1:clone()
			Button:hide()
			Button:setContentSize(Button:getContentSize().width / 2,Button:getContentSize().height)
			self.ListView_btns:pushBackCustomItem(Button)
		end
	end
	for i,v in ipairs(roundData) do
		local Button = self.Button_1:clone()
		local Text_round = g_seekWidgetByName(Button,"Text_round")
		Text_round:setString(g_getStrById(3132 + i))
		Button.index = i
		Button.round = round
		Button.MatchIndex = sender.index
		Button:getVirtualRenderer():setState(1)
		Button:setEnabled(true)
		if self.selectGoup and self.selectGoup.index == i then
			self.selectGoup:setEnabled(false)
		end
		UIBase:addTouchEventListenerWithType(Button,handler(self,self.changeSelectGoup))
		table.insert(self.gropButton,Button)
		self.ListView_btns:pushBackCustomItem(Button)
	end
	self:changeSelectGoup(self.gropButton[1])
end

function UIKingWar:initMatch()
	-- self.Button_left:hide()
	-- self.Button_right:hide()
	-- self.Image_round_bg:hide()
	local cleanFun = function (node)
		local Image_line_left = g_seekWidgetByName(node,"Image_line_left"):hide()
		local Image_line_right = g_seekWidgetByName(node,"Image_line_right"):hide()
		local Panel_player_1 = g_seekWidgetByName(node,"Panel_player_1")
		local Text_no_1 = g_seekWidgetByName(Panel_player_1,"Text_no")
		local player_1 = g_seekWidgetByName(Panel_player_1,"Panel_player")
		local Panel_player_2 = g_seekWidgetByName(node,"Panel_player_2")
		local Text_no_2 = g_seekWidgetByName(Panel_player_2,"Text_no")
		local player_2 = g_seekWidgetByName(Panel_player_2,"Panel_player")
		Text_no_1:setString(g_getStrById(3027))
		Text_no_2:setString(g_getStrById(3027))
		player_1:removeAllChildren()
		player_2:removeAllChildren()
	end
	for i=1,4 do
		if i <= 2 then
			local Panel_mid_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_mid_fight_"..i)
			cleanFun(Panel_mid_fight)
		end
		local Panel_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_fight_"..i)
		cleanFun(Panel_fight)
	end
	local Panel_last_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_last_fight")
	cleanFun(Panel_last_fight)
end

function UIKingWar:changeSelectGoup(sender)
	if self.selectGoup and self.selectGoup.index ~= sender.index then
		self.selectGoup:setEnabled(true)
	end
	self.selectGoup = sender
	sender:setEnabled(false)
	if CrosspvpCache.finalState == 0 then
		local Panel_winner = g_seekWidgetByName(self.Panel_match_top,"Panel_winner"):hide()
		self:drawWinPlayer(Panel_winner)
		return
	end
	local data = CrosspvpCache.getCurRoundMatch(sender.round,sender.MatchIndex)
	if data and data[1] and next(data[1]) then
		for j,m in ipairs(data[1][sender.index]) do
			local Panel_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_fight_"..j)
			self:drawPlayerRace(Panel_fight,m,1,sender.MatchIndex)
		end
	end
	if data and data[2] and next(data[2]) then
		for j,m in ipairs(data[2][sender.index]) do
			local Panel_mid_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_mid_fight_"..j)
			self:drawPlayerRace(Panel_mid_fight,m,2,sender.MatchIndex)
		end
	end
	if data and data[3] and next(data[3]) then
		for j,m in ipairs(data[3][sender.index]) do
			local Panel_last_fight = g_seekWidgetByName(self.Panel_match_top,"Panel_last_fight")
			self:drawPlayerRace(Panel_last_fight,m,3,sender.MatchIndex)
		end
	end
end

function UIKingWar:changePageRace(sender)
	local index = self.selectGoup.index
	local pageCount = 1
	if sender == self.Button_right then
		index = math.min(index + pageCount,#self.gropButton)
	else
		index = math.max(index - pageCount,1)
	end
	if #self.gropButton >= 5 and #self.gropButton - index >= 4 then
		self.ListView_btns:getInnerContainer():setPositionX(-(index - 1) * self.Button_1:getContentSize().width)
	end
	self:changeSelectGoup(self.gropButton[index])
end

function UIKingWar:createPanelplayer()
	local Panel_player_infor = self.nodes.Panel_player_infor:clone()
	Panel_player_infor.Panel_head = g_seekWidgetByName(Panel_player_infor,"Panel_head")
	Panel_player_infor.Text_name = g_seekWidgetByName(Panel_player_infor,"Text_name")
	Panel_player_infor.Text_fu = g_seekWidgetByName(Panel_player_infor,"Text_fu")
	Panel_player_infor.Image_frame = g_seekWidgetByName(Panel_player_infor,"Image_frame"):hide()
	Panel_player_infor.Image_win = g_seekWidgetByName(Panel_player_infor,"Image_win"):hide()
	Panel_player_infor.Image_condition = g_seekWidgetByName(Panel_player_infor,"Image_condition")
	Panel_player_infor.Button_look = g_seekWidgetByName(Panel_player_infor,"Button_look")
	return Panel_player_infor
end

function UIKingWar:drawPlayerRace(node,data,index,MatchIndex)
	local Image_line_left = g_seekWidgetByName(node,"Image_line_left"):hide()
	local Image_line_right = g_seekWidgetByName(node,"Image_line_right"):hide()
	local Panel_player_1 = g_seekWidgetByName(node,"Panel_player_1")
	local Text_no_1 = g_seekWidgetByName(Panel_player_1,"Text_no")
	local player_1 = g_seekWidgetByName(Panel_player_1,"Panel_player")
	local Panel_player_2 = g_seekWidgetByName(node,"Panel_player_2")
	local Text_no_2 = g_seekWidgetByName(Panel_player_2,"Text_no")
	local player_2 = g_seekWidgetByName(Panel_player_2,"Panel_player")
	Text_no_1:setString(g_getStrById(3027))
	Text_no_2:setString(g_getStrById(3027))
	player_1:removeAllChildren()
	player_1:stopAllActions()
	local Panel_player_infor_1 = self:createPanelplayer()
	g_setPlayerIcon(self,Panel_player_infor_1.Image_condition,data.player1.headid,data.player1.frameid,nil,data.player1.level)
	Panel_player_infor_1.Text_name:setString(data.player1.name)
	Panel_player_infor_1.Text_fu:setString(data.player1.server_title)
	Panel_player_infor_1:setPosition(Panel_player_infor_1:getContentSize().width / 2,Panel_player_infor_1:getContentSize().height / 2)
	UIBase:addTouchEventListenerWithType(Panel_player_infor_1.Panel_head,function()
		g_look_other_player({playerid = data.player1.playerid,serverinstance = data.player1.server_instance })
	end)
	UIBase:addTouchEventListenerWithType(Panel_player_infor_1.Button_look,handler(self,self.lookVideo))
	Panel_player_infor_1.Button_look.data = data
	player_1:addChild(Panel_player_infor_1)
	player_2:removeAllChildren()
	player_2:stopAllActions()
	local Panel_player_infor_2 = self:createPanelplayer()
	g_setPlayerIcon(self,Panel_player_infor_2.Image_condition,data.player2.headid,data.player2.frameid,nil,data.player2.level)
	Panel_player_infor_2.Text_name:setString(data.player2.name)
	Panel_player_infor_2.Text_fu:setString(data.player2.server_title)
	Panel_player_infor_2:setPosition(Panel_player_infor_2:getContentSize().width / 2,Panel_player_infor_2:getContentSize().height / 2)
	UIBase:addTouchEventListenerWithType(Panel_player_infor_2.Panel_head,function()
		g_look_other_player({playerid = data.player2.playerid,serverinstance = data.player2.server_instance })
	end)
	UIBase:addTouchEventListenerWithType(Panel_player_infor_2.Button_look,handler(self,self.lookVideo))
	Panel_player_infor_2.Button_look.data = data
	local Panel_winner = g_seekWidgetByName(self.Panel_match_top,"Panel_winner"):show()
	player_2:addChild(Panel_player_infor_2)
	if index == 1 then
		Panel_player_infor_1.Button_look:hide()
		Panel_player_infor_2.Button_look:hide()
	else
		if CrosspvpCache.battle_ids and CrosspvpCache.battle_ids[data.round - 1] then
			Panel_player_infor_1.Button_look.battle_ids = CrosspvpCache.battle_ids[data.round - 1][data.player1.playerid]
			Panel_player_infor_2.Button_look.battle_ids = CrosspvpCache.battle_ids[data.round - 1][data.player2.playerid]
			Panel_winner.battle_ids = CrosspvpCache.battle_ids[data.round][data.player2.playerid]
		end
		Panel_player_infor_1.Button_look:show()
		Panel_player_infor_2.Button_look:show()
	end
	if data.win_player_id == 0 then
		Image_line_left:hide()
		Image_line_right:hide()
	else
		if data.win_player_id == data.player1.playerid then
			Image_line_left:show()
			Image_line_right:hide()
		else
			Image_line_left:hide()
			Image_line_right:show()
		end
	end
	if CrosspvpCache.getCurseasonfristRound() == 2 then
	else
		if MatchIndex == 1 then
			Panel_winner:hide()
		else
			Panel_winner:show()
		end
		if index == 3 and MatchIndex ~= 3 then
			Image_line_left:hide()
			Image_line_right:hide()
		end
	end
	if node:getName() == "Panel_last_fight" and data.win_player_id ~= 0 and Panel_winner:isVisible() then
		if data.win_player_id == data.player1.playerid then
			self:drawWinPlayer(Panel_winner,data.player1,nil,MatchIndex,data)
		elseif data.win_player_id == data.player2.playerid then
			self:drawWinPlayer(Panel_winner,data.player2,nil,MatchIndex,data)
		else
			self:drawWinPlayer(Panel_winner,nil,self.selectMatchIndex == 3)
		end
	else
		self:drawWinPlayer(Panel_winner,nil,self.selectMatchIndex == 3)
	end
end

function UIKingWar:drawWinPlayer(node,data,isShowWin,index,info)
	local Image_hero_head = g_seekWidgetByName(node,"Image_hero_head"):hide()
	local Panel_bg = g_seekWidgetByName(node,"Panel_bg"):hide()
	Panel_bg:removeAllChildren()
	local Image_frame = g_seekWidgetByName(node,"Image_frame"):hide()
	local Image_win = g_seekWidgetByName(node,"Image_win"):hide()
	local Text_no = g_seekWidgetByName(node,"Text_no"):hide()
	Text_no:setString(g_getStrById(3027))
	local Panel_player_infor = self:createPanelplayer()
	if isShowWin then
		node:show()
		Text_no:show()
		return
	end
	if  CrosspvpCache.getCurseasonfristRound() == 2 then
		node:show()
		Text_no:show()
	end
	if not data then
		Image_frame:hide()
		Image_win:hide()
		Panel_player_infor.Image_frame:hide()
		Panel_player_infor.Image_win:hide()
		return
	end
	if index ~= 1 then
		Panel_player_infor.Image_win:show()
		Panel_player_infor.Image_frame:show()
	else
		Panel_player_infor.Image_frame:hide()
		Panel_player_infor.Image_win:hide()
	end
	Panel_bg:show()
	UIBase:addTouchEventListenerWithType(Panel_player_infor.Button_look,handler(self,self.lookVideo))
	Panel_player_infor.Button_look.battle_ids = node.battle_ids
	g_setPlayerIcon(self,Panel_player_infor.Image_condition,data.headid,data.frameid,nil,data.level)
	Panel_player_infor.Text_name:setString(data.name)
	Panel_player_infor.Text_fu:setString(data.server_title)
	Panel_player_infor:setPosition(Panel_player_infor:getContentSize().width / 2,Panel_player_infor:getContentSize().height / 2)
	UIBase:addTouchEventListenerWithType(Panel_player_infor.Panel_head,function()
		g_look_other_player({playerid = data.playerid,serverinstance = data.server_instance })
	end)
	Panel_bg:addChild(Panel_player_infor)
end

function UIKingWar:lookVideo(sender)
	if self.islookMatch then
		return
	end
	self.islookMatch = true
	if sender.battle_ids then
		local reader = player_pb.MSG_PLAYER_WATCH_WORLD_REPLAYS_REQ()
		for i,v in ipairs(sender.battle_ids) do
		    reader.battle_ids:append(v)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_WATCH_WORLD_REPLAYS_REQ,reader)
	end
end


function UIKingWar:update()
	if CrosspvpCache.finalState ~= 0 then
		--第二轮未开启状态
		if not self.endTime then
			return
		end 
		self.closeCompete = g_server_time > self.endTime or CrosspvpCache.round > 7
		if not self.closeCompete then 
			--比赛开启状态
			if g_server_time <= self.prepareEnd + g_getAppointTimestamp(0, 0, 0) then
				--准备阶段
				CrosspvpCache.state = 0
				self.curStage = 1
				self.Text_war_time:setString(string.format(g_getStrById(1046),g_getTimeLoadString(self.prepareEnd + g_getAppointTimestamp(0, 0, 0))))
			elseif g_server_time <= self.guessingEnd + g_getAppointTimestamp(0, 0, 0) then
				--竞猜阶段
				self.curStage = 2
				self.Text_war_time:setString(string.format(g_getStrById(1047),g_getTimeLoadString(self.guessingEnd + g_getAppointTimestamp(0, 0, 0))))
			-- elseif g_server_time <= g_getAppointTimestamp(0, 30, 20) then
			-- 	--比赛30分钟倒计时
			-- 	self.curStage = 3
			-- 	self.Text_war_time:setString(string.format(g_getStrById(4600),g_getTimeLoadString(g_getAppointTimestamp(0, 30, 20))))
			else
				--比赛阶段
				self.curStage = 4
				if CrosspvpCache.state ~= 3 and g_server_time - self.rechTime >= 15 then
					self.rechTime = g_server_time
					self.isrechState = true
					NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_STATE_REQ)
				end
				self.Text_war_time:setString(string.format(g_getStrById(1048),g_getTimeLoadString(g_getAppointTimestamp(59, 59, 23))))
			end
			if self.oldStage and self.oldStage ~= self.curStage  then
				self.oldStage = self.curStage
				self.canInitMessage = true
				if self.curStage < 4 then
					NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_STATE_REQ)
					NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
				end
			end
			if CrosspvpCache.isHaveMatch() then
				if not self.rich_Text_war_time then
					self.rich_Text_war_time = g_createRichLabelByCopy(self.Text_war_time,g_getStrById(4494))
				else
					self.rich_Text_war_time:show()
				end
			else
				if self.rich_Text_war_time and self.rich_Text_war_time:isVisible() then
					self.rich_Text_war_time:hide()
					self.Text_war_time:show()
				end
			end
			if g_server_time < g_getAppointTimestamp(0, 0, 20) and self.Text_war_time_1 then
				self.Text_war_time_1:hide()
				self.rich_Text_war_time_1 = self.rich_Text_war_time_1 or g_createRichLabelByCopy(self.Text_war_time_1,"",OUTLINE_FLAG)
				self.rich_Text_war_time_2 = self.rich_Text_war_time_2 or g_createRichLabelByCopy(self.Text_war_time_1,"")
				self.rich_Text_war_time_2:hide()
				self.rich_Text_war_time_1:setString(string.format(g_getStrById(4241),g_getTimeLoadString(g_getAppointTimestamp(0, 0, 20))))
				local  numStrong,lastRound = CrosspvpCache.getPlayerMaxRound()
				if self.fightRound and self.fightRound > CrosspvpCache.round then
					self.rich_Text_war_time_1:setString(string.format(g_getStrById(4241),g_getTimeLoadString(g_getAppointTimestamp(0, 0, 20) + 3600*24*(self.fightRound - CrosspvpCache.round))))
					self.rich_Text_war_time_1:show()
				elseif CrosspvpCache.rival and next( CrosspvpCache.rival) and lastRound < CrosspvpCache.round then
					if self.rich_Text_war_time_1 and self.rich_Text_war_time_1:isVisible() then
						self.rich_Text_war_time_1:hide()
					end
					local round = CrosspvpCache.getPlayerMaxRound()
					if round then
						self.Text_war_time_1:hide()
						self.rich_Text_war_time_1:show()
						self.rich_Text_war_time_2:hide()
						local str = string.format( g_getStrById(4497),round)
						if round == 2 then
							str = g_getStrById(4525)
						end
						self.rich_Text_war_time_1:setString(str)
					end
				else
					self.rich_Text_war_time_1:hide()
					self.rich_Text_war_time_2:setVisible(CrosspvpCache.is_join ~= 0)
					if self.curStage == 1 then
						self.rich_Text_war_time_2:setString(g_getStrById(4506))
					elseif self.curStage == 2 then
						self.rich_Text_war_time_2:setString(g_getStrById(4507))
					end
				end
			else
				if CrosspvpCache.getCurseasonfristRound() and CrosspvpCache.getCurseasonfristRound() > CrosspvpCache.round then
					self.Text_war_time_1:hide()
					self.rich_Text_war_time_1 = self.rich_Text_war_time_1 or g_createRichLabelByCopy(self.Text_war_time_1,"",OUTLINE_FLAG)
					self.rich_Text_war_time_1:setString(string.format(g_getStrById(4241),g_getTimeLoadString(g_getAppointTimestamp(0, 0, 20) + 3600*24*(CrosspvpCache.getCurseasonfristRound() - CrosspvpCache.round))))
					self.rich_Text_war_time_1:show()
					if self.rich_Text_war_time_2 then
						self.rich_Text_war_time_2:hide()
					end
				else
					if self.Text_war_time_1 then
						self:setCompetText()
						-- if CrosspvpCache.is_join ~= 0 and not self.rich_Text_war_time_1:isVisible() and not self.Text_war_time_1:isVisible() then
						-- 	self.rich_Text_war_time_1:show()
						-- end
						if CrosspvpCache.is_join == 0 then
							self.Text_war_time_1:hide()
							self.rich_Text_war_time_1:hide()
						end
					end
				end
			end
		else
			--未开启状态
			if self.nextTime and self.Text_war_time then
				self.Text_war_time:setString(string.format(g_getStrById(1819),g_getTimeLoadString(self.nextTime)))
				self.Text_war_num:setString(self.nextTimeStr)
			end
			if self.Text_time_closeGuess then
				self.Text_time_closeGuess:hide()
				self.rich_Text_time_closeGuess = self.rich_Text_time_closeGuess or g_createRichLabelByCopy(self.Text_time_closeGuess,"",OUTLINE_FLAG)
				self.rich_Text_time_closeGuess:setString(string.format(g_getStrById(1819),g_getTimeLoadString(self.nextTime)))
			end
			if self.nextTime and g_server_time >= self.nextTime and not self.isrechRace then
				self.isrechRace = true
				NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
				NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
			end
		end
		if self.CompetTime then
			self.rich_Text_times = self.rich_Text_times or g_createRichLabelByCopy(self.Text_times,"",OUTLINE_FLAG)
			if g_server_time < self.endTime then
				self.rich_Text_times:show()
				self.Text_times:hide()
				self.rich_Text_times:setString(string.format(g_getStrById(865),self.CompetTime,g_getTimeLoadString(self.endTime)))
			else
				self.rich_Text_times:hide()
				self.Text_times:hide()
				-- self.rich_Text_times:setString(string.format(g_getStrById(865),self.CompetTime,g_getTimeLoadString(self.nextTime)))
			end
		end
	else
		--未开赛
		if self.nextTime and self.Text_war_time and self.nextTimeStr then
			self.Text_war_time:setString(string.format(g_getStrById(1819),g_getTimeLoadString(self.nextTime)))
			self.Text_war_num:setString(self.nextTimeStr)
		end
		if self.Text_time_closeGuess and self.nextTime then
			self.Text_time_closeGuess:hide()
			self.rich_Text_time_closeGuess = self.rich_Text_time_closeGuess or g_createRichLabelByCopy(self.Text_time_closeGuess,"",OUTLINE_FLAG)
			self.rich_Text_time_closeGuess:setString(string.format(g_getStrById(1819),g_getTimeLoadString(self.nextTime)))
		end
		if self.nextTime and g_server_time >= self.nextTime and not self.isrechRace then
			self.isrechRace = true
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
		end
	end
end

function UIKingWar:onMessage(msgId,reader) 
	if msgId == msg_pb.MSGID_CROSSPVP_FINAL_INFO_RESP  then
		if reader.returncode ~= 0 then
			g_showTipsById(4490)
		else
			CrosspvpCache.initFinalData(reader)
		end
		if self.selectPage == 1 then
			self:changePage(self.btns[1])
		end
		if self.selectPage == 3 then
			self:drawGuess()
		end
		self.nodes.Image_num:loadTexture(self.ImageRound[CrosspvpCache.round],1)
		self.Text_war_num:setString(string.format(g_getStrById(4239), CrosspvpCache.round))
	elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP and reader.returncode == 0 then

	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_EXTEND_RESP and reader.returncode == 0 then
		
	elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		if self.ischangLine then
			local myInfo = CrosspvpCache.myInfo
			if g_server_time <  g_getAppointTimestamp(0, 0, 12) then
				myInfo = CrosspvpCache.getHeroInfoBylines(34)
			end
			self:drawLines(self.ListView_three_team,myInfo ,CrosspvpCache.rival,true)
			self.ischangLine = nil
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_STATE_RESP and reader.returncode == 0 then
		CrosspvpCache.state = reader.state
		printLog(reader)
		if self.curStage == 4 and reader.state == 3 and self.isrechState then
			self.isCanFight = true
			self.isrechState = false
			local  numStrong,lastRound = CrosspvpCache.getPlayerMaxRound()
			local round = 0
			local reader2 = crosspvp_pb.MSG_CROSSPVP_FINAL_RIVAL_REQ()
			if CrosspvpCache.round and lastRound and lastRound < CrosspvpCache.round then
				round = lastRound
			end
			reader2.round = round
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RIVAL_REQ,reader2)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_RESP  then
		if CrosspvpCache.finalState ~= 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
		end
		if self.isCanFight then
			self.lookingself = true
			-- NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_MATCH_LIST_REQ)
			self.isCanFight = nil
			self.Button_look.data = CrosspvpCache.GuessInfo.MatchInfo
			if self.selectPage == 3 then
				self:lookMatch(self.Button_look)
			end
		else
			if self.selectPage == 2 then
				self:drawCompete()
			end
		end
		if self.selectPage == 3 then
			self:drawGuess()
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_MATCH_LIST_RESP and reader.returncode == 0  then
		if self.selectPage == 2 and self.lookingself then
			if CrosspvpCache.battle_ids[CrosspvpCache.round] and CrosspvpCache.battle_ids[CrosspvpCache.round][g_player.id] then
				self:lookMatch({data = { battle_ids = CrosspvpCache.battle_ids[CrosspvpCache.round][g_player.id] }})
			elseif CrosspvpCache.rival and next(CrosspvpCache.rival) and CrosspvpCache.battle_ids[CrosspvpCache.round] and CrosspvpCache.battle_ids[CrosspvpCache.round][CrosspvpCache.rival.id] then
				self:lookMatch({data = { battle_ids = CrosspvpCache.battle_ids[CrosspvpCache.round][g_player.id] }})
			end
		end
		self.lookingself = false
		if self.selectPage == 4 then
			self:drawRace()
		end

		self.fightRound = CrosspvpCache.getCurseasonPlaynum()
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_RIVAL_RESP and reader.returncode == 0 then
		if self.selectPage == 2 then
			self:drawCompete()
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_LIST_RESP and reader.returncode == 0 then

	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_PET_AWARD_RESP and reader.returncode == 0 then
		g_award(reader)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_BET_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_REQ)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_PRAISE_RESP and reader.returncode == 0 then
		self:addReddot(self.__cname, self.Button_rank, -28,-28, CrosspvpCache.praiseidsRedpot, 1)
		self:addReddot(self.__cname, self.btns[1], -10, -10, CrosspvpCache.praiseidsRedpot, 1)
		self:showReddot()
	elseif msgId == msg_pb.MSGID_PLAYER_WATCH_WORLD_REPLAYS_RESP and reader.returncode == 0 then
		self.otherData = {}
		self.otherData.datalist = {}
		self.otherData.dataIndex = 1
		for i,v in ipairs(reader.data) do
			table.insert(self.otherData.datalist,UILine:getBattleData({data = v}))
		end
		local args = {
			notes = self.otherData.datalist,
			leftName = self.otherData.datalist[self.otherData.dataIndex].def.name,
			rightName = self.rightName,
			battledata = self.otherData.datalist,
			isMangLine = true
		}
		-- g_openDlgWithName("UISupremacyData",DlgManager._tips,args)
		self:delayFunc(function ( ... )
			-- g_isNotOpenFight = false
			FightCache.calFightTimes(
				self.otherData.datalist[self.otherData.dataIndex], 
				GameConst.FIGHT_TYPE_5004, 
				self.otherData.datalist[self.otherData.dataIndex].def.name, 
				self.otherData.datalist[self.otherData.dataIndex].atk.name, 
				self.otherData.datalist[self.otherData.dataIndex].def.name, 
				reader.award,
				{
	                datalist = self.otherData.datalist[self.otherData.dataIndex],
	                dataIndex = 1,
	                award = reader.award,
	                islookVideo = true,

	            },
	            self.otherData.datalist[self.otherData.dataIndex],
	            1
            )
			FightCache.setBattleData(self.otherData.datalist[self.otherData.dataIndex],1,1,self.otherData.datalist,1)
			local args = {
				line_type = 34,
				_type = GameConst.FIGHT_TYPE_5004,
				rightname = self.otherData.datalist[self.otherData.dataIndex].def.name,
				award = reader.award,
				battleData = self.otherData.datalist[self.otherData.dataIndex],
				datalist = self.otherData.datalist,
				dataIndex = self.otherData.dataIndex,
				islookVideo = true
			}
			g_openDlgWithNameMore("UILine",DlgManager._ui,args)
			self.islookMatch = nil
			if g_main_home then
				g_main_home:show()
			end
		end,0.8)
	end
end

return UIKingWar