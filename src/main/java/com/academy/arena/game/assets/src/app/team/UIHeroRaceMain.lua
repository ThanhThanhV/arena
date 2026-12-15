local UIHeroRaceMain = class("UIHeroRaceMain",UIBase)

function UIHeroRaceMain:onInit()
	self.csbPath = "res/ccs/UIHeroRaceMain.csb"
	self:createNode()
	g_team_can_ready = false

	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

	g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
		
	g_seekWidgetByName(self._root,"Button_rank_reward",handler(self,self.showReward))
	
	g_seekWidgetByName(self._root,"Button_details",handler(self,self.openHelp))

	local Button_report = g_seekWidgetByName(self._root,"Button_report",handler(self,self.openReport))

	self.Button_reword = g_seekWidgetByName(self._root,"Button_reword",handler(self,self.changeReward)):hide()

	self.Button_support = g_seekWidgetByName(self._root,"Button_support",handler(self,self.getCheerAward)):hide()

	self.Text_time_support = g_seekWidgetByName(self.Button_support,"Text_time")

	g_seekWidgetByName(self._root,"Button_array",handler(self,self.setLine))
	
	-- self.closeTimeDay = g_tab("TAB_GlobleValue",10192,"Value")
	self.closeTimeSec = g_tab("TAB_GlobleValue",10193,"Value")*60

	-- self.openTimeDay = g_tab("TAB_GlobleValue",10194,"Value")
	self.openTimeSec = g_tab("TAB_GlobleValue",10195,"Value")*60*60 + (g_tab("TAB_GlobleValue",10194,"Value") - 1)*24*60*60

	-- self.fightTimeDay = g_tab("TAB_GlobleValue",10196,"Value")
	self.fightTimeSec = g_tab("TAB_GlobleValue",10197,"Value")*60*60 + (g_tab("TAB_GlobleValue",10196,"Value") -1)*24*60*60

	-- self.rewardTimeDay = g_tab("TAB_GlobleValue",10198,"Value")
	self.rewardTimeSec = g_tab("TAB_GlobleValue",10199,"Value")*60*60 + (g_tab("TAB_GlobleValue",10198,"Value")-1)*24*60*60

	self.Text_1 = g_seekWidgetByName(self._root,"Text_1"):setString("")

	self.Text_no_list_des = g_seekWidgetByName(self._root,"Text_no_list_des")
	self.Text_recovery_time =g_seekWidgetByName(self._root,"Text_recovery_time")
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	self.Text_challenge_num = g_seekWidgetByName(self._root,"Text_challenge_num")
	self.Text_challenge_num.initpos = cc.p(self.Text_challenge_num:getPosition())
	self.Image_close_bg = g_seekWidgetByName(self._root,"Image_close_bg")
	-- TAB_GlobleValue[10192] = {1, '诸侯联盟赛休战期周几开启'}
	-- TAB_GlobleValue[10193] = {0, '诸侯联盟赛休战期几点开启'}
	-- TAB_GlobleValue[10194] = {5, '诸侯联盟赛组队期周几开启'}
	-- TAB_GlobleValue[10195] = {0, '诸侯联盟赛组队期几点开启'}
	-- TAB_GlobleValue[10196] = {6, '诸侯联盟赛挑战期周几开启'}
	-- TAB_GlobleValue[10197] = {0, '诸侯联盟赛挑战期几点开启'}
	-- TAB_GlobleValue[10198] = {7, '诸侯联盟赛结算期周几开启'}
	-- TAB_GlobleValue[10199] = {23, '诸侯联盟赛结算期几点开启'}	

	self.Text_recovery_time =g_seekWidgetByName(self._root,"Text_recovery_time")
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")


	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Image_close = g_seekWidgetByName(self._root,"Image_close")
	self.Text_reword_num = g_seekWidgetByName(self._root,"Text_reword_num")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
	self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team"):hide()

	self.Panel_state_array = g_seekWidgetByName(self._root,"Panel_state_array"):hide() -- 组队状态
	self.Panel_state_fight = g_seekWidgetByName(self._root,"Panel_state_fight"):hide() -- 战斗状态
	self.Panel_team = g_seekWidgetByName(self._root,"Panel_team")
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.openChallenge))

	self.Panel_check_box = g_seekWidgetByName(self._root,"Panel_check_box",handler(self,self.setAuto))
	self.CheckBox_warrant = g_seekWidgetByName(self._root,"CheckBox_warrant"):hide()
	self.Text_state = g_seekWidgetByName(self._root,"Text_state")
	self.Text_func_time = g_seekWidgetByName(self._root,"Text_func_time")
	self.state = 1
	self.lastState = 1
	self:updateState()
	self.Button_hall = g_seekWidgetByName(self._root,"Button_hall",handler(self,self.openHall))
	
	-- self:updateDraw()


	self:addReddot(self.__cname, self.Button_reword, -17, -30, TeamCache.haveRewardPush, 1)
	self:addReddot(self.__cname, self.Button_hall,  -10, -10, TeamCache.teamDatingPush, 1)
	self:addReddot(self.__cname, self.Button_challenge,  -10, -10, TeamCache.canFightPush, 1)
	self:addReddot(self.__cname, Button_report,-15,-25,TeamCache.reportPush,1)
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, TeamCache.shopReddot, 3)

	self:showReddot()


	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_OPEN_REQ)

-- 	TAB_GlobleValue[10190] = {6, '诸侯联盟赛挑战次数上限'}
--  TAB_GlobleValue[10191] = {2, '诸侯联盟赛挑战次数几小时回复1次'}
end

function UIHeroRaceMain:setAuto()
	if TeamCache.myTeamInfo.championid ~= g_player.id then
		g_showTipsById(2317)
		return
	end

	if TeamCache.myTeamInfo.trusteeship == 1 then
		TeamCache.myTeamInfo.trusteeship = 0
	else
		TeamCache.myTeamInfo.trusteeship = 1
	end
	local reader = team_pb.MSG_TEAM_TRUSTEESHIP_REQ()
	reader.status = TeamCache.myTeamInfo.trusteeship
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_TRUSTEESHIP_REQ,reader)
end

-- 倒计时
function UIHeroRaceMain:getLeaveTimeH(leaveSecond)

	local newHour = math.floor(leaveSecond/3600)
	local day = math.floor(newHour/24)
	newHour = newHour - day*24
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	if day > 0 then
		return string.format("%d"..g_getStrById(403).."%02d:%02d:%02d",day,newHour,newMin,newSecond)
	end
	if newHour > 0 then
		return string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
	end

	if newMin > 0 then
		return string.format("%02d:%02d",newMin,newSecond)
	end

	if newSecond > 0 then
		return string.format("%02d",newSecond)
	end


	if leaveSecond < 0 then
		newHour = 0
		newMin = 0
		newSecond = 0
	end

	return string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
end

function UIHeroRaceMain:updateState( ... )
	local week = tonumber(os.date("%w",g_server_time))
	if week == 0 then
		week = 7
	end

	local second = tonumber(os.date("%S",g_server_time))
    local hour = tonumber(os.date("%H",g_server_time))
    local minute = tonumber(os.date("%M",g_server_time))
    
	local s = second + hour*60*60 + minute*60 + (week-1)*24*60*60


 	local state = 0
	if s >= self.closeTimeSec and s < self.openTimeSec then -- 休战期
		state = 1
		local str = self:getLeaveTimeH(self.openTimeSec - s)
		self.Text_func_time:setString(str)
	elseif s >= self.openTimeSec and s < self.fightTimeSec then -- 组队
		state = 2
		local str = self:getLeaveTimeH(self.fightTimeSec - s)
		self.Text_func_time:setString(str)
	elseif s >= self.fightTimeSec and s < self.rewardTimeSec then -- 战斗
		state = 3
		local str = self:getLeaveTimeH(self.rewardTimeSec - s)
		self.Text_func_time:setString(str)
		if TeamCache.lastCheerBoxReceive and TeamCache.lastCheerBoxReceive + g_tab("TAB_GlobleValue",10392,"Value") - g_server_time > 0 then
			self:addSingleReddot(self.Button_support,-10,-15,function ()
				return false
			end)
			g_gray(self.Button_support)
			self.nodes.Image_list_bg:getVirtualRenderer():setState(1)
			self.nodes.Image_ring:getVirtualRenderer():setState(1)
			if self.Text_time_support then
				self.Text_time_support:show()
				self.Text_time_support:setString(g_getLeaveTimeH(TeamCache.lastCheerBoxReceive + g_tab("TAB_GlobleValue",10392,"Value") - g_server_time))
			end
		else
			self.nodes.Image_list_bg:getVirtualRenderer():setState(0)
			self.nodes.Image_ring:getVirtualRenderer():setState(0)
			if self.Text_time_support then
				self.Text_time_support:hide()
			end
			g_disGray(self.Button_support)
			self:addSingleReddot(self.Button_support,-10,-15,function ()
				return true
			end)
		end
	else -- 结算
		state = 4 
		local str = self:getLeaveTimeH(self.rewardTimeSec + 60*60 - s)
		self.Text_func_time:setString(str)
	end

	if state == self.lastState then
		return
	end

	self.state = state
	self.lastState = state
	self:updateDraw()
end

function UIHeroRaceMain:update()
	self:updateState()
	self:updateFightCount()
end

function UIHeroRaceMain:updateFightCount( ... )
	if not TeamCache.myTeamInfo.restoretime then
		return
	end
	if TeamCache.myTeamInfo.fightcount == 0 then
		self.Text_recovery_time:hide()
		self.Text_time:hide()
		self.Text_challenge_num:setPositionX(display.width/2 - self.Text_challenge_num:getContentSize().width/2)
	else
		local leaveTime = TeamCache.myTeamInfo.restoretime + g_tab("TAB_GlobleValue",10191,"Value")*60*60 - g_server_time

		if leaveTime >= 0 then
			local str = g_getLeaveTimeH(leaveTime)
			self.Text_recovery_time:show()
			self.Text_time:show()
			self.Text_time:setString(str)
		end
		self.Text_challenge_num:setPosition(self.Text_challenge_num.initpos)
		-- if leaveTime < 0 then
		-- 	-- TeamCache.myTeamInfo.fightcount = TeamCache.myTeamInfo.fightcount - 1
		-- 	TeamCache.myTeamInfo.fightcount = math.max(TeamCache.myTeamInfo.fightcount,0)
		-- 	if TeamCache.myTeamInfo.fightcount == 0 then
		-- 		TeamCache.myTeamInfo.restoretime = 0
		-- 	else
		-- 		TeamCache.myTeamInfo.restoretime = g_server_time
		-- 	end
		-- 	self:updateDraw()
		-- end
	end
end

function UIHeroRaceMain:updateShipState( ... )
	self.CheckBox_warrant:show()
	self.CheckBox_warrant:setSelected(TeamCache.myTeamInfo.trusteeship == 1)
end

function UIHeroRaceMain:drawList( ... )
	if self.state == 2 then
		return
	end
	if not TeamCache.ranklist or  #TeamCache.ranklist == 0 then
		self.ListView_list:hide()
		self.Image_close:show()
	else
		self.ListView_list:show()
		self.Image_close:hide()

		-- for test
	
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_list, -- 列表
		    num = 1, --每行多少列
		    datas = TeamCache.ranklist, --所有数据
		    item = self.Panel_team, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #TeamCache.ranklist, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)

	end
end


function UIHeroRaceMain:updateDraw( ... )
	  	-- self.state = 2
	   --  self.lastState = 2
	print("self.state",self.state)
	if TeamCache.myTeamInfo and TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
		self.Image_no_list:hide()
		self.Panel_my_team:show()
	else
		self.Image_no_list:show()
		self.Panel_my_team:hide()
	end 
	if self.state == 1 then
		self.Image_no_list:show()
		self.Panel_my_team:hide()
	end
	self.Image_close_bg:loadTexture(g_getdecode("res/icon/UIHeroRaceMain/ui_heroracemain_1.png"))
	if self.state == 1 then
		self.Panel_state_array:hide()
		self.Panel_state_fight:hide()
		self.Image_no_list:show()
		self.Text_state:setString(g_getStrById(2311))
		self.Text_no_list_des:setString(g_getStrById(2315))
		self.Button_support:hide()
		self.Button_reword:show()
	elseif self.state == 2 then
		self.Panel_state_array:show()
		self.Panel_state_fight:hide()
		self.Text_state:setString(g_getStrById(2312))
		self.Text_no_list_des:setString(g_getStrById(2307))
		self.Button_support:hide()
		self.Button_reword:show()
		self.Image_close_bg:loadTexture(g_getdecode("res/icon/UIHeroRaceMain/ui_heroracemain_2.png"))
	elseif self.state == 3 then
		self.Button_support:hide()
		self.Button_reword:show()
		if TeamCache.myTeamInfo.id == 0 then
			self.Panel_state_array:show()
			self.Panel_state_fight:hide()
			self.Text_state:setString(g_getStrById(2313))
			self.Text_no_list_des:setString(g_getStrById(2307))
			self.Button_support:show()
			self.Button_reword:hide()
		elseif TeamCache.myTeamInfo.signup == 0 then
			self.Panel_state_array:show()
			self.Button_support:show()
			self.Button_reword:hide()
			self.Panel_state_fight:hide()
			self.Text_state:setString(g_getStrById(2313))
			self.Text_no_list_des:setString(g_getStrById(2307))
		else

			self.Panel_state_array:hide()
			self.Panel_state_fight:show()
			self.Text_state:setString(g_getStrById(2313))
			self.Text_no_list_des:setString(g_getStrById(2316))
		end
	else
		self.Button_reword:show()
		self.Button_support:hide()
		self.Panel_state_array:hide()
		self.Panel_state_fight:show()
		g_gray(self.Button_challenge)
		self.Text_state:setString(g_getStrById(2344))
		self.Text_no_list_des:setString(g_getStrById(2315))
	end

	self:updateShipState()

	local maxCount = 0
	for i,v in ipairs(g_tabSrc("TAB_GroupReward")) do
		if v.Type == 1 then
			maxCount = math.max(maxCount,v.u_Param[1])
		end	
	end
	self.Text_reword_num:setString(TeamCache.myTeamInfo.ackcount.."/"..maxCount)
	local leavecount = g_tab("TAB_GlobleValue",10190,"Value") - TeamCache.myTeamInfo.fightcount
	self.Text_challenge_num:setString(string.format(g_getStrById(1198),leavecount,g_tab("TAB_GlobleValue",10190,"Value")))
	

	local Text_rank = g_seekWidgetByName(self.Panel_my_team,"Text_rank")
	local Image_my_rank = g_seekWidgetByName(self._root,"Image_my_rank")
	self.Text_1:setColor(cc.c3b(255,255,255))
	if TeamCache.rank == 0 then
		-- Text_rank:setString(g_getStrById(660))
		self.Text_1:setString(g_getStrById(660))
		Text_rank:setString("")
		Image_my_rank:hide()

	elseif TeamCache.rank <= 3 then
		Image_my_rank:loadTexture('number_'..TeamCache.rank..'.png', 1)
		Image_my_rank:show()
		self.Text_1:setString("")
		Text_rank:setString("")
	else
		Image_my_rank:hide()
		Text_rank:setString(TeamCache.rank)
		self.Text_1:setString("")
	end

	if self.state == 2 then
		if TeamCache.myTeamInfo.signup == 1 then
			self.Text_1:setString(g_getStrById(2330))
			self.Text_1:setColor(cc.c3b(0,128,0))
			-- self.Text_1:enableOutline(cc.c3b(0,128,0),1)
		else
			self.Text_1:setColor(cc.c3b(221,41,41))
			self.Text_1:setString(g_getStrById(2421))
			-- self.Text_1:enableOutline(cc.c3b(165,42,42),1)
		end
		Image_my_rank:hide()
		Text_rank:setString("")
	end

	local fightp = 0
	for i=1,3 do
		local Image_hero = g_seekWidgetByName(self.Panel_my_team,"Image_hero_"..i)
		local Text_lv = g_seekWidgetByName(Image_hero,"Text_lv")
		local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_hero_head",handler(self,self.lookPlayer))
		Image_hero_head.playerid = g_player.id
		Image_hero_head.instance = g_player.instance
		local Image_leader = g_seekWidgetByName(self.Panel_my_team,"Image_leader")
		local Text_leader= g_seekWidgetByName(self.Panel_my_team,"Text_leader")
		local member = TeamCache.myTeamInfo.member[i]
		local panret = Image_hero_head:getParent()
	    if panret.headLine then
	        panret.headLine:removeFromParent()
	        panret.headLine = nil
	    end
	    if panret.headBg then
	        panret.headBg:removeFromParent()
	        panret.headBg = nil
	    end

	    if panret.lvlabel then
	        panret.lvlabel:removeFromParent()
	        panret.lvlabel = nil
	    end
		if member then
			Image_hero_head:show()
			Text_lv:setString(member.actor.lv)
			g_setPlayerIcon(self,Image_hero_head,member.actor.headid,member.actor.frameid)
			local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_hero_head",handler(self,self.lookPlayer))
			Image_hero_head.playerid = member.actor.playerid
			Image_hero_head.instance = g_player.instance
			Text_lv:setLocalZOrder(4)
			fightp = fightp + member.actor.power
		else
			Text_lv:setString("")
			Image_hero_head:hide()
		end

		if Image_leader then
			Image_leader:setLocalZOrder(2)
			Text_leader:setLocalZOrder(2)
		end

	end

	local Text_team_name = g_seekWidgetByName(self.Panel_my_team,"Text_team_name")
	local Text_integral_num = g_seekWidgetByName(self.Panel_my_team,"Text_integral_num")
	local Text_team_fight = g_seekWidgetByName(self.Panel_my_team,"Text_team_fight")

	if TeamCache.myTeamInfo.signup == 0 then
		Text_integral_num:setString(g_tab("TAB_GlobleValue",10200,"Value"))
	else
		if TeamCache.myTeamInfo.score == 0 and #TeamCache.ranklist == 0 then
			Text_integral_num:setString(g_tab("TAB_GlobleValue",10200,"Value"))
		else
			Text_integral_num:setString(TeamCache.myTeamInfo.score)
		end
	end
	Text_team_fight:setString(fightp)
	Text_team_name:setString("("..g_serverid..g_getStrById(58)..")"..TeamCache.myTeamInfo.name)

end

function UIHeroRaceMain:updateTeam(item)
	local data = item.data
	if not item then
		return
	end
	local Text_team_server = g_seekWidgetByName(item,"Text_team_server")
	local Text_team_name = g_seekWidgetByName(item,"Text_team_name")
	local Text_integral_num = g_seekWidgetByName(item,"Text_integral_num")
	local Text_team_fight = g_seekWidgetByName(item,"Text_team_fight")
	local Text_rank = g_seekWidgetByName(item,"Text_rank")
	local Image_rank = g_seekWidgetByName(item,"Image_rank")
	
	Text_team_fight:setString(data.power)
	Text_integral_num:setString(data.score)
	if data.servernick and data.servernick ~= '' then
		Text_team_server:setString("["..data.servernick.."]")
	else
		Text_team_server:setString("")
	end
	Text_team_name:setString(data.teamname)
	Text_team_name:setPositionX(Text_team_server:getPositionX() + Text_team_server:getContentSize().width)
	-- optional uint32	score		= 2;

	-- optional uint32	serverid	= 3;

	-- optional string	servername  = 4;

	-- optional string teamname    = 5;

	-- optional uint64	power       = 6;

	-- optional uint32	captainid   = 7;


	for i=1,3 do
	-- 		optional Actor     actor    = 1;

	-- optional uint32    linepos  = 2;

	-- repeated hero.Hero	hero	= 3;

	-- repeated item.Item	item	= 4;

		local Image_hero = g_seekWidgetByName(item,"Image_hero_"..i)
		local Image_leader = g_seekWidgetByName(item,"Image_leader")
		dump(data)
		local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_hero_head",handler(self,self.lookPlayer))
		local Text_lv = g_seekWidgetByName(Image_hero,"Text_lv")
		local teamData = data.teamlist[i]
		Image_hero_head.playerid = teamData.actor.playerid
		Image_hero_head.instance = data.instance
		g_setPlayerIcon(self,Image_hero_head, teamData.actor.headid, teamData.actor.frameid)
		Text_lv:setString(teamData.actor.lv)
		Text_lv:setLocalZOrder(2)
		if Image_leader then
			Image_leader:setLocalZOrder(2)
		end
	end
	if data.rank then
		if data.rank <= 3 then
			Text_rank:setString('')
			Image_rank:loadTexture('number_'..data.rank..'.png', 1)
			Image_rank:show()
		else
			Image_rank:hide()
			Text_rank:setString(data.rank)
		end
	else
		Image_rank:hide()
		Text_rank:setString(g_getStrById(624))
	end

end
--领取助阵宝箱
function UIHeroRaceMain:getCheerAward()
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CHEER_BOX_RECEIVE_REQ)
end

function UIHeroRaceMain:lookPlayer(sender)
	dump(sender.playerid)
	dump(sender.instance)
	g_look_other_player({playerid = sender.playerid, serverinstance = sender.instance,linetype = 15})
end

function UIHeroRaceMain:openChallenge( ... )
	local leavecount = g_tab("TAB_GlobleValue",10190,"Value") - TeamCache.myTeamInfo.fightcount	
	if leavecount == 0 then
		g_showTipsById(1991)
		return
	end
	g_openDlgWithName("UIHeroRaceChoose")
end

function UIHeroRaceMain:openHall( ... )
	g_openDlgWithName("UIHeroRaceHall")
end

function UIHeroRaceMain:setLine( ... )
	if TeamCache.myTeamInfo.id == 0 then
		g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 15,uifrom = 'UIHeroRaceMain'})
	else
		g_openDlgWithName("UIHeroRaceArray",DlgManager._ui)
	end
	-- if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	-- else
	-- 	-- g_openTips("只有队长才能操作")
	-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 15,uifrom = 'UIHeroRaceMain'})
	-- end
end

function UIHeroRaceMain:changeReward( ... )
	-- body
	g_openDlgWithName("UIHeroRaceFightReward")
end

function UIHeroRaceMain:openShop()
	-- g_openDlgWithName("UIHeroRaceShop")
	-- self:showReddot()
	PushManager.push()
	g_openDlgWithName("UIServerShop",nil,{shopId = 24})
end

function UIHeroRaceMain:showReward( ... )
	g_openDlgWithName("UIHeroRaceRankReward")
end

function UIHeroRaceMain:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{69})
end

function UIHeroRaceMain:openReport()
	g_openDlgWithName("UIHeroRaceVideo")
end

function UIHeroRaceMain:onMessage(msgId,reader)
	print("接收到消息")
	if msgId == msg_pb.MSGID_TEAM_OPEN_RESP then
		self:updateDraw()
		self:drawList()
	elseif msgId == msg_pb.MSGID_TEAM_QUIT_RESP then
		self:updateDraw()
	elseif msgId == msg_pb.MSGID_TEAM_UPDATE_RESP then
		self:updateDraw()
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_TEAM_CREATE_RESP then
		self:updateDraw()
	elseif msgId == msg_pb.MSGID_TEAM_SCOREUPDATE_RESP then
		self:updateDraw()
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_OPEN_REQ)
	elseif msgId == msg_pb.MSGID_TEAM_REQUEST_LIST_RESP then
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_TEAM_EXIT_RESP then
		self:updateDraw()
	elseif msgId == msg_pb.MSGID_TEAM_CHEER_BOX_RECEIVE_RESP and reader.returncode == 0 then
		print("<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<")
		printLog(reader.award)
		g_award(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_OPEN_REQ)
	end
end

return UIHeroRaceMain