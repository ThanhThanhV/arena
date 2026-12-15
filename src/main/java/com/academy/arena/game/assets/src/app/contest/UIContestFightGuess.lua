local UIContestFightGuess = class("UIContestFightGuess",UIBase)

function UIContestFightGuess:onInit()
	self.csbPath = "res/ccs/UIContestFightGuess.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.Button_preview = g_seekWidgetByName(self._root,"Button_preview",handler(self,self.showGuessInfo))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.showFightInfo))
	self.Button_my_guess = g_seekWidgetByName(self._root,"Button_my_guess",handler(self,self.myGuess))
	self.Button_round = g_seekWidgetByName(self._root,"Button_round",handler(self,self.lookfight)):hide()
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.lookfight)):hide()
	self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
	self.Text_preview = g_seekWidgetByName(self._root,"Text_preview")
	self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")

	self.Panel_fight_now = g_seekWidgetByName(self._root,"Panel_fight_now")
	self.Panel_guess = g_seekWidgetByName(self._root,"Panel_guess")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")

	self.Panel_state_1 = g_seekWidgetByName(self._root,"Panel_state_1")
	self.Panel_state_2 = g_seekWidgetByName(self._root,"Panel_state_2")
	self.Text_gusee = g_seekWidgetByName(self._root,"Text_gusee")
	self.Panel_line_show = g_seekWidgetByName(self._root,"Panel_line_show")
	self.Panel_other_show = g_seekWidgetByName(self._root,"Panel_other_show")
	self.Text_fight = g_seekWidgetByName(self._root,"Text_fight")
	self.Text_my_name = g_seekWidgetByName(self._root,"Text_my_name")
	self.Text_other_name = g_seekWidgetByName(self._root,"Text_other_name")
	self.Text_odds_blue = g_seekWidgetByName(self._root,"Text_odds_blue")
	self.Text_odds_red = g_seekWidgetByName(self._root,"Text_odds_red")
	self.Image_left = g_seekWidgetByName(self._root,"Image_left"):hide()
	self.Image_right = g_seekWidgetByName(self._root,"Image_right"):hide()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_140.png",self)
	if ContestCache.info.enrolled == 1 then
		self.Panel_state_1:show()
		self.Panel_state_2:hide()
	else
		self.Panel_state_1:hide()
		self.Panel_state_2:show()
	end
	self.Panel_reward_item = g_seekWidgetByName(self._root,"Panel_reward_item")
	self.Text_clear = g_seekWidgetByName(self.Panel_state_1,"Text_clear")
	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	self.Text_name = g_seekWidgetByName(self.Panel_state_1,"Text_name")
	self.Text_server = g_seekWidgetByName(self.Panel_state_1,"Text_server")
	self.Image_head = g_seekWidgetByName(self.Panel_state_1,"Image_head")
	self.Text_kill_num = g_seekWidgetByName(self.Panel_state_1,"Text_kill_num")
	self.Image_item  = g_seekWidgetByName(self._root,"Image_item")
	g_loadTextureByCode(self.Image_item,"res/icon/Item/item_8041.png",self)
	self.Text_item_num = g_seekWidgetByName(self._root,"Text_item_num")
	self.Button_dice_blue = g_seekWidgetByName(self._root,"Button_dice_blue",handler(self,self.blueGuess))
	self.Button_dice_red = g_seekWidgetByName(self._root,"Button_dice_red",handler(self,self.redGuess))
	self.Text_blue = g_seekWidgetByName(self.Button_dice_blue,"Text_blue")
	self.Text_red = g_seekWidgetByName(self.Button_dice_red,"Text_blue")

	self.LoadingBar_blue = g_seekWidgetByName(self._root,"LoadingBar_blue")
	self.LoadingBar_red = g_seekWidgetByName(self._root,"LoadingBar_red")

    self:updateResouce()
    if ContestCache.info.section == 1  then 
        self:showGuessInfo()
    else
        self:showFightInfo()
    end
end

function UIContestFightGuess:lookfight()
	g_fightVideo(self.guessInfo.battleid)
    self:close()
end

function UIContestFightGuess:blueGuess( ... )
	if not self.guessInfo then
		return
	end
	if self.guessInfo.guessed == 1  then
		g_showTipsById(1247)
		return
	end

	if ContestCache.info.section ~= 1 then
		g_showTipsById(1771)
		return
	end
	print("self.guessInfo.atk.actor.playerid",self.guessInfo.atk.actor.playerid,self.guessInfo.atk.actor.playername)
	
	g_openDlgWithName("UIContestGuessCost",nil,{playerid = self.guessInfo.atk.actor.playerid,playername = self.guessInfo.atk.actor.name,odds=self.guessInfo.atk_odds})
end

function UIContestFightGuess:redGuess( ... )
	if not self.guessInfo then
		return
	end
	if self.guessInfo.guessed == 1  then
		g_showTipsById(1247)
		return
	end

	if ContestCache.info.section ~= 1 then
		g_showTipsById(1771)
		return
	end

	

	g_openDlgWithName("UIContestGuessCost",nil,{playerid = self.guessInfo.def.actor.playerid,playername = self.guessInfo.def.actor.name,odds=self.guessInfo.def_odds})
end

function UIContestFightGuess:updateResouce( ... )
	self.Text_item_num:setString(ContestCache.info.guessmoney)
end

function UIContestFightGuess:myGuess( ... )
	g_openDlgWithName("UIContestGuess")
end

function UIContestFightGuess:showFightInfo( ... )
	self.Button_rank:setBright(false)
	self.Button_preview:setBright(true)



	self.Text_rank:setColor(cc.c3b(113,49,11))
	self.Text_rank:disableEffect()

	self.Text_preview:setColor(cc.c3b(242,226,176))
	self.Text_preview:disableEffect()	

	self.Panel_fight_now:show()
	self.Panel_guess:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_KILL_LIST_REQ)
end


function UIContestFightGuess:showGuessInfo( ... )
	self.Button_preview:setBright(false)
	self.Button_rank:setBright(true)

	self.Text_preview:setColor(cc.c3b(113,49,11))
	self.Text_preview:disableEffect()

	self.Text_rank:setColor(cc.c3b(242,226,176))
	self.Text_rank:disableEffect()	

	self.Panel_fight_now:hide()
	self.Panel_guess:show()
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_GUESS_INFO_REQ)

end

function UIContestFightGuess:getReward(num)
	for i,v in ipairs(g_tabSrc("TAB_UnrealPrice")) do
		if v.PriceNum == num and v.PriceType == 2 then
			return v.u_Reward
		end
	end
	return {}
end

function UIContestFightGuess:updatePlayer(item)
	local Text_name = g_seekWidgetByName(item,"Text_name")
	local Text_server = g_seekWidgetByName(item,"Text_server")
	local ListView_2 = g_seekWidgetByName(item,"ListView_2")
	local Text_kill = g_seekWidgetByName(item,"Text_kill")
	local Image_head = g_seekWidgetByName(item,"Image_head")	
	g_setPlayerIcon(self,Image_head,item.data.headid,item.data.frameid,nil,item.data.lv)
	local award = self:getReward(item.data.killnum)
	for i,v in ipairs(award) do
		local Panel_reward_item = self.Panel_reward_item:clone()
		Panel_reward_item:addChild(G_ItemAll:icon({configid = v[1],netData = {count = v[2]}}))
		g_showItemTips(Panel_reward_item, {configid = v[1]})

		ListView_2:pushBackCustomItem(Panel_reward_item)
	end

	Text_name:setString(item.data.name)
	Text_server:setString("["..item.data.serverid..g_getStrById(58).."]")
	Text_kill:setString(item.data.killnum)
end

function UIContestFightGuess:drawFightInfo( ... )

	table.sort( self.fightInfo, function (a,b)
		return a.killnum > b.killnum
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = self.fightInfo, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updatePlayer), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.fightInfo, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	local killnum = 0
	for i,v in ipairs(self.fightInfo) do
		if v.playerid == g_player.id then
			killnum = v.killnum
		end
	end
	if killnum == 0 then
		self.Text_clear:show()
	else
		self.Text_clear:hide()
		local award = self:getReward(killnum)
		self.ListView_item:removeAllChildren()
		for i,v in ipairs(award) do
			local Panel_reward_item = self.Panel_reward_item:clone()
			Panel_reward_item:addChild(G_ItemAll:icon({configid = v[1],netData = {count = v[2]}}))
			g_showItemTips(Panel_reward_item, {configid = v[1]})
			self.ListView_item:pushBackCustomItem(Panel_reward_item)
		end
	end
	self.Text_server:setString("["..g_serverid..g_getStrById(58).."]")
	self.Text_name:setString(g_player.name)
	g_setPlayerIcon(self,self.Image_head,g_player.configid,g_player.head_frame,nil,g_player.lv)
	self.Text_kill_num:setString(killnum)

end

function UIContestFightGuess:getLeaveTimeH(leaveSecond)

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

function UIContestFightGuess:update( ... )

-- 	TAB_GlobleValue[10210] = {90, '崩玉争夺战每轮竞猜阶段时长'}
-- TAB_GlobleValue[10211] = {180, '崩玉争夺战每轮战斗阶段时长'}
-- TAB_GlobleValue[10212] = {30, '崩玉争夺战每轮战斗准备阶段时长'}
	if ContestCache.info.state == 1 then		
		self.Text_fight:setString(g_getStrById(2549))
	elseif ContestCache.info.section == 1 then
		self.Text_fight:setString(g_getStrById(2621).. self:getLeaveTimeH(ContestCache.info.sectiontime + g_tab("TAB_GlobleValue",10210,"Value") - g_server_time))
	elseif ContestCache.info.section == 2 then
		self.Text_fight:setString(g_getStrById(2594).. self:getLeaveTimeH(ContestCache.info.sectiontime + g_tab("TAB_GlobleValue",10211,"Value") - g_server_time))
	elseif ContestCache.info.section == 3 then
		self.Text_fight:setString(g_getStrById(2622).. self:getLeaveTimeH(ContestCache.info.sectiontime + g_tab("TAB_GlobleValue",10212,"Value") - g_server_time))
	else 
		self.Text_fight:hide()
	end

end

function UIContestFightGuess:drawGuessInfo( ... )
	if not self.guessInfo then
		return
	end

-- 	num BattleSection
-- {
-- 	bs_guess = 1; // 竞猜阶段
-- 	bs_battle = 2;// 战斗阶段
-- 	bs_award = 3; // 结算阶段	
-- }


	self.Image_left:hide()
	self.Image_right:hide()
	if ContestCache.info.section == 1 then
		self.Image_vs:show()
		self.Button_look:hide()
		self.Button_round:hide()
	elseif ContestCache.info.section == 2 then
		self.Image_vs:hide()
		self.Button_look:show()
		self.Button_round:hide()

		-- self.Image_left:show()
		-- self.Image_right:show()
		-- if self.guessInfo.resultcode == 1 then
		-- 	self.Image_left:loadTexture("common_244.png",1)
		-- 	self.Image_right:loadTexture("common_245.png",1)
		-- elseif self.guessInfo.resultcode == 2 then
		-- 	self.Image_right:loadTexture("common_244.png",1)
		-- 	self.Image_left:loadTexture("common_245.png",1)
		-- end
	elseif ContestCache.info.section == 3 then
		self.Image_vs:hide()
		self.Button_look:hide()
		self.Button_round:show()

		if self.guessInfo.resultcode == 1 then
			self.Image_left:loadTexture("common_244.png",1)
			self.Image_right:loadTexture("common_245.png",1)
		elseif self.guessInfo.resultcode == 2 then
			self.Image_right:loadTexture("common_244.png",1)
			self.Image_left:loadTexture("common_245.png",1)
		end

	end

	self.Text_gusee:setString(string.format(g_getStrById(2593),ContestCache.info.round))
	self.Text_my_name:setString(self.guessInfo.atk.name)
	self.Text_other_name:setString(self.guessInfo.def.name)
	self:drawLine(self.Panel_line_show,self.guessInfo.atk)
	self:drawLine(self.Panel_other_show,self.guessInfo.def)

	print("self.guessInfo.guessed",self.guessInfo.guessed,self.guessInfo.guessid , self.guessInfo.atk.actor.playerid)
	if self.guessInfo.guessed then
		if self.guessInfo.guessid == self.guessInfo.atk.actor.playerid then
			self.Text_blue:setString(g_getStrById(1247))
		else
			self.Text_blue:setString(g_getStrById(866))
		end

		if self.guessInfo.guessid == self.guessInfo.def.actor.playerid then
			self.Text_red:setString(g_getStrById(1247))
		else
			self.Text_red:setString(g_getStrById(866))
		end
			
	else
		self.Text_blue:setString(g_getStrById(866))
		self.Text_red:setString(g_getStrById(866))
	end

		
	
	self:updateParms()
end

function UIContestFightGuess:updateParms( ... )
	self.Text_odds_blue:setString(string.format(g_getStrById(1054),self.guessInfo.atk_odds/10000))
	self.Text_odds_red:setString(string.format(g_getStrById(1054),self.guessInfo.def_odds/10000))


	self.LoadingBar_red:setPercent(100*self.guessInfo.atk_odds/(self.guessInfo.atk_odds + self.guessInfo.def_odds))
	self.LoadingBar_blue:setPercent(100*self.guessInfo.def_odds/(self.guessInfo.atk_odds + self.guessInfo.def_odds))

end

function UIContestFightGuess:getHero(heros,id)
	for i,v in ipairs(heros) do
		if v.hero.id == id then
			return v
		end
	end
end

function UIContestFightGuess:drawLine(panel,data,isWin)
	print("绘制阵容")
	local Text_power_num = g_seekWidgetByName(panel,"Text_power_num")
	local Text_player_lv = g_seekWidgetByName(panel,"Text_player_lv")
	local Text_player_name = g_seekWidgetByName(panel,"Text_player_name")
	local Panel_help = g_seekWidgetByName(panel,"Panel_help")
	Panel_help:removeAllChildren()

	Text_player_name:setString(g_name_decode( data.actor.name))
	Text_player_lv:setString(data.actor.lv..g_getStrById(53))
	if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
	-- Text_power_num:setString(data.actor.power)
		Text_player_lv:setString(g_getStrById(53) .. data.actor.lv)
	end
	

	for k,m in ipairs(data.lineup.heroid) do
		local Panel_n = g_seekWidgetByName(panel,"Panel_"..k)
		local LoadingBar_blood = g_seekWidgetByName(Panel_n,"LoadingBar_blood")
		local Image_blood = g_seekWidgetByName(Panel_n,"Image_blood")
		local Panel_hero_line = g_seekWidgetByName(panel,"Panel_hero_line_"..k)
		Panel_hero_line:removeAllChildren()
		LoadingBar_blood:hide()
		Image_blood:hide()
		if m ~= 0 then
			LoadingBar_blood:show()
			Image_blood:show()
			local Panel_hero_show = self.Panel_reward_item:clone()
			Panel_hero_show:setPosition(0,0)
			local hero = self:getHero(data.hero,m)
			print("============hero.start_hpper",hero.start_hpper)
			LoadingBar_blood:setPercent(hero.start_hpper/100)
			local nitem = G_ItemAll:icon({configid = hero.hero.configid,netData = hero.hero})
		  	Panel_hero_show:addChild(nitem)
		  	if nitem.piece then
		  		nitem.piece:removeFromParent()
		  	end
			if ContestCache.info.section == 3 then
				if hero.end_hpper == 0 then
					local piece = ccui.ImageView:create("common_203.png",1)
					piece:setPosition(20,20)
					nitem:addChild(piece)
					nitem.piece = piece
				end
				print("============hero.end_hpper",hero.end_hpper)
				LoadingBar_blood:setPercent(hero.end_hpper/100)
			else
				if hero.start_hpper == 0 then
					local piece = ccui.ImageView:create("common_203.png",1)
					piece:setPosition(20,20)
					nitem:addChild(piece)
					nitem.piece = piece
				end
			end
	        UIBase:addTouchEventListenerWithType(Panel_hero_show,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero.hero,item = data.item,totem = data.totem})
	        end)
			Panel_hero_line:addChild(Panel_hero_show)
		end
	end
	local Panel_help_line = g_seekWidgetByName(panel,"Panel_help_line")
	local LoadingBar_blood = g_seekWidgetByName(Panel_help_line,"LoadingBar_blood")
	local Image_blood = g_seekWidgetByName(Panel_help_line,"Image_blood")
	LoadingBar_blood:hide()
	Image_blood:hide()
	if data.lineup.relieferid > 0 then
		local Panel_hero_show = self.Panel_reward_item:clone()
		Panel_hero_show:setPosition(0,0)
		local hero = self:getHero(data.hero,data.lineup.relieferid)
		LoadingBar_blood:setPercent(hero.start_hpper/100)


		print("==========援军==hero.start_hpper",hero.start_hpper)
		local nitem = G_ItemAll:icon({configid = hero.hero.configid,netData = hero.hero,reliefer = true})
	  	Panel_hero_show:addChild(nitem)
	  	if nitem.piece then
	  		nitem.piece:removeFromParent()
	  	end
	  	if ContestCache.info.section == 3  then
	  		if hero.end_hpper == 0 then
				local piece = ccui.ImageView:create("common_203.png",1)
				piece:setPosition(20,20)
				nitem:addChild(piece)
				nitem.piece = piece
			end
			print("======援军======hero.end_hpper",hero.end_hpper)
			LoadingBar_blood:setPercent(hero.end_hpper/100)
		else
			if hero.start_hpper == 0 then
				local piece = ccui.ImageView:create("common_203.png",1)
				piece:setPosition(20,20)
				nitem:addChild(piece)
				nitem.piece = piece
			end
		end
		
        UIBase:addTouchEventListenerWithType(Panel_hero_show,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero.hero,item = data.item,totem = data.totem})
        end)
		Panel_help:addChild(Panel_hero_show)

		LoadingBar_blood:show()
		Image_blood:show()
	end

-- 	message VersusHero
-- {
-- 	optional hero.Hero	hero	= 1;
-- 	optional uint32		start_hpper	= 2;
-- 	optional uint32		end_hpper	= 3;
-- }

-- message VersusActor
-- {
-- 	optional uint32	id					= 1;

-- 	optional Actor	actor				= 2;

-- 	optional lineup.Lineup lineup		= 3;

-- 	optional artifact.Artifact artifact = 4;

-- 	optional hearten.Hearten hearten 	= 5;

-- 	repeated VersusHero	hero			= 6;

-- 	repeated item.Item	item			= 7;
-- }

end


	-- required int32 returncode 	 = 1;

	-- optional CompetVersus vs	 = 2;

	-- optional uint32	guessed		 = 3;

	-- optional uint32 atk_odds	 = 4;

	-- optional uint32 def_odds	 = 5;

	-- optional uint32 guessid		 = 6;
function UIContestFightGuess:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_GUESS_INFO_RESP then
		printLog(reader)
		self.guessInfo = reader
		self:drawGuessInfo()
	elseif msgId == msg_pb.MSGID_COMPET_KILL_LIST_RESP then
		self.fightInfo = reader.actor
		self:drawFightInfo()
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_LIST_RESP then
		-- printLog(reader)
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_UPDATE_RESP then
		self.guessInfo = self.guessInfo or {}
		self.guessInfo.atk_odds = reader.atk_odds
		self.guessInfo.def_odds = reader.def_odds
		self:updateParms()
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_RESP then
		if reader.returncode == 0 then
			self.guessInfo.guessed = 1
			self.guessInfo.guessid = reader.playerid
			g_need_guess_push = false
			self:drawGuessInfo()
			self:updateResouce()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_AWARD_RESP then
		self:updateResouce()
	elseif msgId == msg_pb.MSGID_COMPET_UPDATE_SECTION_RESP then
		printLog(reader)
		if ContestCache.info.section == 1 then
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_GUESS_INFO_REQ)
			-- self.guessInfo.atk_odds = 17500
			-- self.guessInfo.def_odds = 17500
			-- self:updateParms()
		end
		self:drawGuessInfo()
	end
end

return UIContestFightGuess