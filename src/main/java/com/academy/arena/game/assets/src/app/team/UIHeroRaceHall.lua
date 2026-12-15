local UIHeroRaceHall = class("UIHeroRaceHall",UIBase)

function UIHeroRaceHall:onInit()
	self.csbPath = "res/ccs/UIHeroRaceHall.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_117.png",self)
	self.Button_alliance = g_seekWidgetByName(self._root,"Button_alliance",handler(self,self.arrayList))
	self.Button_invitation = g_seekWidgetByName(self._root,"Button_invitation",handler(self,self.invitePage))
	self.Button_my_team = g_seekWidgetByName(self._root,"Button_my_team",handler(self,self.myTeam))

	self.Panel_alliance = g_seekWidgetByName(self._root,"Panel_alliance")
	self.Panel_invitation = g_seekWidgetByName(self._root,"Panel_invitation")
	self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team")

	self.Button_create = g_seekWidgetByName(self._root,"Button_create",handler(self,self.createteam))
	self.Button_exit = g_seekWidgetByName(self._root,"Button_exit",handler(self,self.exitTeam))
	self.Button_exit.initPos = cc.p(self.Button_exit:getPosition())
	self.Panel_team = g_seekWidgetByName(self._root,"Panel_team")
	self.ListView_level_rank = g_seekWidgetByName(self._root,"ListView_level_rank")
	self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.refresh))
	self.Button_search =  g_seekWidgetByName(self._root,"Button_search",handler(self,self.seachTeam))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")

	self.TextField_3 = g_seekWidgetByName(self._root,"TextField_3")
	self.TextteamName = g_replaceInputFiled(self.TextField_3, nil, self.TextField_3:getColor(), self.TextField_3:getFontSize(),nil,nil,nil,1,"")
	self.Text_my_team = g_seekWidgetByName(self._root,"Text_my_team")
	self.Text_invitation = g_seekWidgetByName(self._root,"Text_invitation")
	self.Text_aliance = g_seekWidgetByName(self._root,"Text_aliance")
	g_seekWidgetByName(self.Panel_my_team,"Button_adjust",handler(self,self.editJoinParm))
	self.Button_modify = g_seekWidgetByName(self._root,"Button_modify",handler(self,self.changeName))
	self.Button_clean = g_seekWidgetByName(self._root,"Button_clean",handler(self,self.cleanInviteInfo))
	self.Button_sign = g_seekWidgetByName(self._root,"Button_sign",handler(self,self.readyTeam))
	self.Text_sign = g_seekWidgetByName(self._root,"Text_sign")
	self.Panel_no_team = g_seekWidgetByName(self._root,"Panel_no_team")
	self:arrayList()


	self:addReddot(self.__cname, self.Button_invitation, -5, -5,TeamCache.invitePush, 1)
	self:addReddot(self.__cname, self.Button_my_team, -5, -5,TeamCache.requestPush, 1)
	
	local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
	reader.teamid = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

	local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
	reader.teamid = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_LIST_REQ)

	if TeamCache.myTeamInfo.id ~=0 then
		self:myTeam()
	else
		self:showReddot()
	end
end

function UIHeroRaceHall:changeName(sender)
	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end
	g_openDlgWithName("UIHeroRaceNameChange")
end

function UIHeroRaceHall:seachTeam()
	if self.TextteamName:getString() == "" then
		-- g_showTipsById(1380)
		return
	end
		
	local data = {}
	for i,v in ipairs(TeamCache.TeamList) do
		if string.find(v.name,self.TextteamName:getString()) and TeamCache.myTeamInfo.id ~= v.id  then
			table.insert(data,v)
		end
	end
	if #data >0 then
		g_showTipsById(2429)
	else
		g_showTipsById(2427)
	end
	self:drawList(data)
end

function UIHeroRaceHall:refresh( ... )
	
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_LIST_REQ)
end

function UIHeroRaceHall:createteam( ... )
	if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
		-- g_openTips("已经有队伍")
		g_showTipsById(2395)
		return
	end
	g_openDlgWithName("UIHeroRaceCreate")
	
end
	
function UIHeroRaceHall:exitTeam( ... )
	if not TeamCache.myTeamInfo.id  or TeamCache.myTeamInfo.id == 0 then
		-- g_openTips("没有队伍")
		g_showTipsById(2396)
		return
	end

	if TeamCache.myTeamInfo.signup == 1 then
		-- g_openTips("报名状态下,不允许退出队伍")
		g_showTipsById(2397)
		return
	end

	if #TeamCache.myTeamInfo.member > 1 and TeamCache.myTeamInfo.championid == g_player.id then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2329), function()
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_QUIT_REQ)
		end)
	elseif TeamCache.myTeamInfo.championid == g_player.id then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2467), function()
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_QUIT_REQ)
		end)
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2468), function()
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_QUIT_REQ)
		end)
	end
end	

function UIHeroRaceHall:arrayList( ... )
	self.Panel_alliance:show()	
	self.Panel_invitation:hide()	
	self.Panel_my_team:hide()
	self.Panel_no_team:hide()

	self.Button_alliance:setBright(false)
	self.Button_invitation:setBright(true)
	self.Button_my_team:setBright(true)


	self.Text_aliance:setColor(cc.c3b(113,49,11))
	-- self.Text_aliance:enableOutline(cc.c3b(255,165,0),1)

	self.Text_invitation:setColor(cc.c3b(242,226,176))
	self.Text_my_team:setColor(cc.c3b(242,226,176))
	self.Text_invitation:disableEffect()
	self.Text_my_team:disableEffect()
end

function UIHeroRaceHall:invitePage( ... )
	self.Panel_alliance:hide()	
	self.Panel_invitation:show()	
	self.Panel_my_team:hide()	
	self.Panel_no_team:hide()

	self.Button_alliance:setBright(true)
	self.Button_invitation:setBright(false)
	self.Button_my_team:setBright(true)

	self.Text_invitation:setColor(cc.c3b(113,49,11))
	-- self.Text_invitation:enableOutline(cc.c3b(255,165,0),1)

	self.Text_my_team:setColor(cc.c3b(242,226,176))
	self.Text_aliance:setColor(cc.c3b(242,226,176))
	self.Text_aliance:disableEffect()
	self.Text_my_team:disableEffect()

	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_INVITE_LIST_REQ)
end

function UIHeroRaceHall:myTeam()
	self.Panel_alliance:hide()	
	self.Panel_invitation:hide()	
	self.Panel_my_team:show()	

	self.Button_alliance:setBright(true)
	self.Button_invitation:setBright(true)
	self.Button_my_team:setBright(false)

	self.Text_my_team:setColor(cc.c3b(113,49,11))
	-- self.Text_my_team:enableOutline(cc.c3b(255,165,0),1)

	self.Text_invitation:setColor(cc.c3b(242,226,176))
	self.Text_aliance:setColor(cc.c3b(242,226,176))
	self.Text_invitation:disableEffect()
	self.Text_aliance:disableEffect()

	self:drawMyTeam()
end

function UIHeroRaceHall:lookPlayer(sender)
	if sender.playerid == 0 then
		return
	end
	g_look_other_player({id = sender.playerid,linetype = 15})
end

function UIHeroRaceHall:updateTeam(item)
	
	local Text_team_power = g_seekWidgetByName(item,"Text_team_power")
	local Text_team_name = g_seekWidgetByName(item,"Text_team_name")
	Text_team_name:setString(item.data.name)
	local fightp = 0
	for i=1,3 do
		local Image_hero = g_seekWidgetByName(item,"Image_hero_"..i)
		local Image_leader = g_seekWidgetByName(item,"Image_leader")
		local Text_lv = g_seekWidgetByName(Image_hero,"Text_lv")
		local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_hero_head",handler(self,self.lookPlayer))
		local Text_stay = g_seekWidgetByName(Image_hero,"Text_stay")
		local member = item.data.member[i]
		if Image_leader then
			Image_leader:setLocalZOrder(2)
		end
		if member then
			Text_lv:setString(member.actor.lv)
			g_setPlayerIcon(self,Image_hero_head,member.actor.headid,member.actor.frameid)
			Text_lv:setLocalZOrder(4)
			Text_stay:hide()
			fightp = fightp + member.actor.power
			Image_hero_head.playerid = member.actor.playerid
			Image_hero_head:show()
		else
			Text_lv:setString("")
			Image_hero_head:hide()
			Text_stay:show()
		end
	end
	Text_team_power:setString(fightp)
	local Text_lv_limit = g_seekWidgetByName(item,"Text_lv_limit")
	local Text_fight_limit = g_seekWidgetByName(item,"Text_fight_limit")
	if item.data.needlv == 0 then
		Text_lv_limit:setString(g_getStrById(2409))
	else
		Text_lv_limit:setString(g_getBigNumString(item.data.needlv))
	end

	if item.data.needpower == 0 then
		Text_fight_limit:setString(g_getStrById(2409))
	else
		Text_fight_limit:setString(g_getBigNumString(item.data.needpower))
	end
	
	local Text_lv = g_seekWidgetByName(item,"Text_lv")
	local Text_fight = g_seekWidgetByName(item,"Text_fight")
	local Text_apply = g_seekWidgetByName(item,"Text_apply")

	local Button_apply = g_seekWidgetByName(item,"Button_apply",handler(self,self.joinTeam))
	if #item.data.member >= 3 then
		Text_apply:setString(g_getStrById(2321))
		g_gray(Button_apply)
	else
		Text_apply:setString(g_getStrById(420))
		Button_apply.teamID = item.data.id
		Button_apply.needlv = item.data.needlv
		Button_apply.needpower = item.data.needpower
	end

	if g_player.lv >= item.data.needlv then
		Text_lv_limit:setColor(cc.c3b(0,128,0))
		Text_lv:setColor(cc.c3b(0,128,0))
	else
		Text_lv_limit:setColor(cc.c3b(165,42,42))
		Text_lv:setColor(cc.c3b(165,42,42))
	end 

	print("==========",g_player.fightpower, item.data.needpower)
	if g_player.fightpower >= item.data.needpower then
		Text_fight_limit:setColor(cc.c3b(0,128,0))
		Text_fight:setColor(cc.c3b(0,128,0))
	else
		Text_fight:setColor(cc.c3b(165,42,42))
		Text_fight_limit:setColor(cc.c3b(165,42,42))
	end 
	g_team_my_requst = g_team_my_requst or {}
	if self:isInRequst(item.data.id) then
		g_gray(Button_apply)
		Text_apply:setString(g_getStrById(2320))
	end
	
end

function UIHeroRaceHall:joinTeam(sender)
	if not sender.teamID then
		return
	end
	if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
		-- g_openTips("已经有队伍")
		g_showTipsById(2395)
		return
	end

	if g_player.lv >= sender.needlv and g_player.fightpower >= sender.needpower then
	else
		g_showTipsById(2322)
		return
	end

	-- g_team_my_requst = g_team_my_requst or {}
	-- table.insert(g_team_my_requst,sender.teamID)
	local reader = team_pb.MSG_TEAM_REQUEST_REQ()
	print(sender.teamID,"dd")
	reader.teamid = sender.teamID
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_REQ,reader)


	local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
	reader.teamid = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

	g_showTipsById(2320)
end

function UIHeroRaceHall:drawList(data)
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_level_rank, -- 列表
		    num = 1, --每行多少列
		    datas = data, --所有数据
		    item = self.Panel_team, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)

end

function UIHeroRaceHall:getListRandom()
	local data = {}
	for i,v in ipairs(TeamCache.TeamList) do
		if g_player.fightpower >= v.needpower and g_player.lv >= v.needlv and #v.member < 3 and TeamCache.myTeamInfo and TeamCache.myTeamInfo.id ~= v.id then
			table.insert(data,v)
			if #data >= 4 then
				return data
			end
		end
	end

	for i,v in ipairs(TeamCache.TeamList) do
		if g_player.fightpower >= v.needpower and g_player.lv >= v.needlv and #v.member < 3 and TeamCache.myTeamInfo and TeamCache.myTeamInfo.id ~= v.id then
		else
			if TeamCache.myTeamInfo.id ~= v.id then
				table.insert(data,v)
				if #data >= 4 then
					return data
				end
			end
		end
	end
	return data
end

function UIHeroRaceHall:showManager(sender)
	if sender.Panel_admini then
		if sender.Panel_admini:isVisible() then
			sender.Panel_admini:hide()
			sender.Text_admini:setString(g_getStrById(2412))
		else
			sender.Panel_admini:show()
			sender.Text_admini:setString(g_getStrById(2420))
		end
	end
end

function UIHeroRaceHall:drawMyTeam( ... )
	local Panel_no_team = g_seekWidgetByName(self._root,"Panel_no_team")
	if not TeamCache.myTeamInfo.id  or TeamCache.myTeamInfo.id == 0 then
		Panel_no_team:show()
		self.Panel_my_team:hide()
		return
	end
	Panel_no_team:hide()
	self.Panel_my_team:show()
	local Text_team_name = g_seekWidgetByName(self.Panel_my_team,"Text_team_name")
	if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
		Text_team_name:setString(TeamCache.myTeamInfo.name)
	else
		Text_team_name:setString(g_getStrById(2398))
	end

	if TeamCache.myTeamInfo.championid == g_player.id then
		self.Button_exit:setPosition(self.Button_exit.initPos)
		self.Button_sign:show()
	else
		self.Button_exit:setPositionX(self.Panel_my_team:getContentSize().width/2 )
		self.Button_sign:hide()
	end

	local Text_fight_team = g_seekWidgetByName(self.Panel_my_team,"Text_fight_team")

	local fightp = 0

	for i,v in ipairs(TeamCache.myTeamInfo.member) do
		fightp = fightp + v.actor.power
	end

	Text_fight_team:setString(fightp)

	local Text_fight = g_seekWidgetByName(self.Panel_my_team,"Text_fight")
	local Text_lv = g_seekWidgetByName(self.Panel_my_team,"Text_lv")
	local powid = 277
	local lvid = 20
	if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")) and g_language == 'fr' then
		powid = 3657
		lvid = 3656
	end
	if TeamCache.myTeamInfo.needpower == 0 then
		Text_fight:setString(g_getStrById(powid) .. g_getStrById(2409))
	else
		Text_fight:setString(g_getStrById(powid) .. g_getBigNumString(TeamCache.myTeamInfo.needpower))
	end
	if TeamCache.myTeamInfo.needlv == 0 then
		Text_lv:setString(g_getStrById(lvid) .. g_getStrById(2409))
	else
		TeamCache.myTeamInfo.needlv = TeamCache.myTeamInfo.needlv or 0
		Text_lv:setString(g_getStrById(lvid) .. TeamCache.myTeamInfo.needlv)
	end

	self.ListView_my_team_list = self.ListView_my_team_list or g_seekWidgetByName(self._root,"ListView_my_team_list")
	self.Panel_teammate = self.Panel_teammate or g_seekWidgetByName(self._root,"Panel_teammate")
	self.ListView_my_team_list:removeAllChildren()
	for i,v in ipairs(TeamCache.myTeamInfo.member) do

		local Panel_teammate = self.Panel_teammate:clone()
		local Image_head = g_seekWidgetByName(Panel_teammate,"Image_head")
		local Text_name = g_seekWidgetByName(Panel_teammate,"Text_name")
		local Text_captain = g_seekWidgetByName(Panel_teammate,"Text_captain") -- 队长标记
		local Panel_add_member = g_seekWidgetByName(Panel_teammate,"Panel_add_member")
		g_setPlayerIcon(self,Image_head,v.actor.headid,v.actor.frameid)
		Text_name:setString(v.actor.name)
		local ListView_hero = g_seekWidgetByName(Panel_teammate,"ListView_hero") -- 绘制英雄
		local Text_mylevel = g_seekWidgetByName(Panel_teammate,"Text_mylevel")
		local Button_manage = g_seekWidgetByName(Panel_teammate,"Button_manage",handler(self,self.giveTeamLeader))
		local Button_click = g_seekWidgetByName(Panel_teammate,"Button_click",handler(self,self.outMember))
		Button_click.playerid = v.actor.playerid
		Button_manage.playerid = v.actor.playerid
		Text_mylevel:setString(v.actor.power)
		local Text_lv = g_seekWidgetByName(Panel_teammate,"Text_lv")
		Text_lv:setString(v.actor.lv)
		local Panel_admini = g_seekWidgetByName(Panel_teammate,"Panel_admini"):hide()
		local Button_admini = g_seekWidgetByName(Panel_teammate,"Button_admini",handler(self,self.showManager))
		local Text_admini = g_seekWidgetByName(Panel_teammate,"Text_admini")
		Text_admini:setString(g_getStrById(2412))
		Button_admini.Panel_admini = Panel_admini
		Button_admini.Text_admini = Text_admini

		local Image_no_list = g_seekWidgetByName(Panel_teammate,"Image_no_list")
		Image_no_list:hide()
		self.ListView_my_team_list:pushBackCustomItem(Panel_teammate)
		Panel_add_member:hide()
		if TeamCache.myTeamInfo.championid == g_player.id then
			-- Button_manage:show()
			-- Button_click:show()
			Button_admini:show()
			Text_captain:hide()
			if g_player.id == v.actor.playerid then
				-- Button_manage:hide()
				-- Button_click:hide()
				Button_admini:hide()
				Text_captain:show()
			end
		else
			-- Button_manage:hide()
			-- Button_click:hide()
			Button_admini:hide()
			Text_captain:hide()
			if TeamCache.myTeamInfo.championid == v.actor.playerid then
				Text_captain:show()
			end
		end

		for k,m in ipairs(v.hero) do
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end
		if v.reliefer then
			local m = v.reliefer
			local Panel_hero = self.Panel_hero:clone()
		  	local nitem = G_ItemAll:icon({configid = m.configid,netData = m, reliefer = true})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            if v.playerid == 0 then
	                g_showTipsById(1784)
	                return 
	            end
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = m,item = v.item,totem = v.totem})
	        end)
			ListView_hero:pushBackCustomItem(Panel_hero)
		end

	end
	for i=1,3 do
		if TeamCache.myTeamInfo.member[i] then
		else
			local Panel_teammate = self.Panel_teammate:clone()
			local Panel_add_member = g_seekWidgetByName(Panel_teammate,"Panel_add_member")
			local Panel_member_info = g_seekWidgetByName(Panel_teammate,"Panel_member_info")
			local Image_head = g_seekWidgetByName(Panel_teammate,"Image_head")
			local Text_name = g_seekWidgetByName(Panel_teammate,"Text_name")
			local Text_captain = g_seekWidgetByName(Panel_teammate,"Text_captain") -- 队长标记
			-- g_setPlayerIcon(self,Image_head,v.headid,v.frameid)
			Text_name:setString("")
			local ListView_hero = g_seekWidgetByName(Panel_teammate,"Panel_teammate") -- 绘制英雄
			local Text_mylevel = g_seekWidgetByName(Panel_teammate,"Text_mylevel")
			Text_mylevel:setString("")
			local Text_lv = g_seekWidgetByName(Panel_teammate,"Text_lv")
			Text_lv:setString("")

			local Image_no_list = g_seekWidgetByName(Panel_teammate,"Image_no_list")
			Image_no_list:show()
			Panel_member_info:hide()
			local Button_add = g_seekWidgetByName(Panel_teammate,"Button_add",handler(self,self.toInviteUI))
			self:addReddot(self.__cname, Button_add, -5, -5,TeamCache.requestPush, 1)
			self.ListView_my_team_list:pushBackCustomItem(Panel_teammate)
			local Image_add_bg = g_seekWidgetByName(Panel_teammate,"Image_add_bg")
			local Text_tip = g_seekWidgetByName(Panel_teammate,"Text_tip")
			if TeamCache.myTeamInfo.championid == g_player.id then
				Panel_add_member:show()
				Image_no_list:hide()
			else
				Panel_add_member:hide()
				Image_add_bg:hide()
				Text_tip:hide()
			end
		end
	end
	-- self.nodes.Button_sign:getVirtualRenderer():setState(0)
	g_disGray(self.nodes.Button_sign)
	if TeamCache.myTeamInfo.signup == 1 then
		self.nodes.Button_exit:hide()
		self.nodes.Button_sign:getVirtualRenderer():setState(1)
		self.nodes.Button_sign:setPositionX(317) 
		self.Text_sign:setString(g_getStrById(4395))
		g_gray(self.nodes.Button_sign)
	else
		-- g_disGray(self.Button_sign)
		self.Text_sign:setString(g_getStrById(2305))
	end
	self:showReddot()
end

function UIHeroRaceHall:outMember(sender)
	if TeamCache.myTeamInfo.signup == 1 then
		-- g_openTips("报名状态下,不允许踢人")
		g_showTipsById(2399)
		return
	end


	g_openDlgWithName("UISureAgain"):setData(g_getStrById(2419), function()
		local reader = team_pb.MSG_TEAM_CLICK_REQ()
		reader.playerid = sender.playerid
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CLICK_REQ,reader)
	end)
end


function UIHeroRaceHall:giveTeamLeader(sender)
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(2332), function()
		local reader = team_pb.MSG_TEAM_TRANSFER_REQ()
		reader.playerid = sender.playerid
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_TRANSFER_REQ,reader)
	end)
end

function UIHeroRaceHall:toInviteUI( ... )
	g_openDlgWithName("UIHeroRaceAdd")
end

function UIHeroRaceHall:readyTeam( ... )
	-- if TeamCache.myTeamInfo.signup == 1 then
	-- 	self.nodes.Button_sign:getVirtualRenderer():setState(1)
	-- 	return g_showTipsById(4394)
	-- end	
	if TeamCache.myTeamInfo.id == 0 then
		g_showTipsById(2396)
		return
	end
	if #TeamCache.myTeamInfo.member < 3 then
		-- g_openTips("队伍不足三人")
		g_showTipsById(2394)
		return
	end
	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end
	if TeamCache.myTeamInfo.signup == 1 then
		if g_manager:find("UIHeroRaceMain").state == 3 then
			g_showTipsById(2461)
			return
		end
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2331), function()
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CANCELSIGNUP_REQ)
		end)
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(4394), function()
			-- NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CANCELSIGNUP_REQ)
			g_showTipsById(2330)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_SIGNUP_REQ)
		end)
		
	end
	
end

function UIHeroRaceHall:drawInviteList()
	print("drdddd")
	self.ListView_invite_list = self.ListView_invite_list or g_seekWidgetByName(self._root,"ListView_invite_list")
	self.Image_no_list = self.Image_no_list or g_seekWidgetByName(self._root,"Image_no_list")
	if #TeamCache.InviteList > 0 then
		self.Image_no_list:hide()
	else
		self.Image_no_list:show()
	end

	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_invite_list, -- 列表
		    num = 1, --每行多少列
		    datas = TeamCache.InviteList, --所有数据
		    item = self.Panel_team, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateInviteTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #TeamCache.InviteList, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)

end

function UIHeroRaceHall:updateInviteTeam(item)
	local Text_team_power = g_seekWidgetByName(item,"Text_team_power")
	local Text_team_name = g_seekWidgetByName(item,"Text_team_name")
	Text_team_name:setString(item.data.team.name)
	local fightp = 0
	for i=1,3 do
		local Image_hero = g_seekWidgetByName(item,"Image_hero_"..i)
		local Text_lv = g_seekWidgetByName(Image_hero,"Text_lv")
		local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_hero_head",handler(self,self.lookPlayer))
		local Text_stay = g_seekWidgetByName(Image_hero,"Text_stay")
		local member = item.data.team.member[i]
		if member then
			Image_hero_head.playerid = member.actor.playerid
			Text_lv:setString(member.actor.lv)
			g_setPlayerIcon(self,Image_hero_head,member.actor.headid,member.actor.frameid)
			Text_lv:setLocalZOrder(4)
			Text_stay:hide()
			fightp = fightp + member.actor.power
		else
			Image_hero_head.playerid = 0
			Text_lv:setString("")
			Image_hero_head:hide()
			Text_stay:show()
		end
	end
	Text_team_power:setString(fightp)
	local Text_lv_limit = g_seekWidgetByName(item,"Text_lv_limit")
	local Text_fight_limit = g_seekWidgetByName(item,"Text_fight_limit")
	if item.data.team.needlv == 0 then
		Text_lv_limit:setString(g_getStrById(2409))
	else
		Text_lv_limit:setString(item.data.team.needlv)
	end
	if item.data.team.needpower == 0 then
		Text_fight_limit:setString(g_getStrById(2409))
	else
		Text_fight_limit:setString(g_getBigNumString(item.data.team.needpower))
	end
	local Text_lv = g_seekWidgetByName(item,"Text_lv")
	local Text_fight = g_seekWidgetByName(item,"Text_fight")
	local Text_apply = g_seekWidgetByName(item,"Text_apply")

	local Button_apply = g_seekWidgetByName(item,"Button_apply",handler(self,self.doIniViteFunc))
	if #item.data.team.member >= 3 then
		Text_apply:setString(g_getStrById(2321))
		g_gray(Button_apply)
	else
		Text_apply:setString(g_getStrById(906))
		Button_apply.invitid = item.data.id
		Button_apply.needlv = item.data.team.needlv
		Button_apply.needpower = item.data.team.needpower
	end

	if g_player.lv >= item.data.team.needlv then
		Text_lv_limit:setColor(cc.c3b(0,128,0))
		Text_lv:setColor(cc.c3b(0,128,0))
	else
		Text_lv_limit:setColor(cc.c3b(255,0,0))
		Text_lv:setColor(cc.c3b(255,0,0))
	end 

	if g_player.fightpower >= item.data.team.needpower then
		Text_fight_limit:setColor(cc.c3b(0,128,0))
		Text_fight:setColor(cc.c3b(0,128,0))
	else
		Text_fight:setColor(cc.c3b(255,0,0))
		Text_fight_limit:setColor(cc.c3b(255,0,0))
	end 

end

function UIHeroRaceHall:doIniViteFunc(sender)
	if not sender.invitid then
		return
	end

	if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
		-- g_openTips("已经有队伍")
		g_showTipsById(2395)
		return
	end
	self.doIniVite = true
	local reader = team_pb.MSG_TEAM_DO_INVITE_REQ()
	reader.invitid = sender.invitid
	reader.agree = 1 
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_INVITE_REQ,reader)
end

function UIHeroRaceHall:editJoinParm(sender)
	if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
	else
		-- g_openTips("没有队伍")
		g_showTipsById(2396)
		return
	end

	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		-- g_openTips("只有队长才能操作")
		g_showTipsById(2317)
		return
	end

	g_openDlgWithName("UIHeroRaceTerm")
end

function UIHeroRaceHall:cleanInviteInfo()
	for i,v in ipairs(TeamCache.InviteList) do
		local reader = team_pb.MSG_TEAM_DO_INVITE_REQ()
		reader.invitid = v.id
		reader.agree = 0
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_DO_INVITE_REQ,reader)
	end
end

function UIHeroRaceHall:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_CREATE_RESP then
		if reader.returncode == 0 then
			local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
			reader.teamid = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_LIST_REQ)
			self:myTeam()
		end
	elseif msgId == msg_pb.MSGID_TEAM_SIGNUP_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_OPEN_REQ)
	elseif msgId == msg_pb.MSGID_TEAM_LIST_RESP then
		if reader.returncode == 0 then
			local data = self:getListRandom()
			self:drawList(data)
		end
	elseif msgId == msg_pb.MSGID_TEAM_QUIT_RESP then
		if reader.returncode == 0 then
			local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
			reader.teamid = 0
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_LIST_REQ)
			self:drawMyTeam()
		end
	elseif msgId == msg_pb.MSGID_TEAM_REQUEST_RESP then
		if reader.returncode == 0 then
			if TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 then
				self:myTeam()
			-- else
			-- 	for i,v in ipairs(self.ListView_level_rank.cells) do
			-- 		if table.indexof(g_team_my_requst,v.data.id) then
			-- 			local Text_apply = g_seekWidgetByName(v,"Text_apply")
			-- 			local Button_apply = g_seekWidgetByName(v,"Button_apply")
			-- 			g_gray(Button_apply)
			-- 			Text_apply:setString(g_getStrById(2320))
			-- 		end
			-- 	end
			end
		-- elseif msgId == msg_pb.MSGID_TEAM_CHANGE_NAME_RESP then
		-- 	self:drawMyTeam()
		end
	elseif msgId == msg_pb.MSGID_TEAM_INVITE_LIST_RESP then
		if reader.returncode == 0 then
			self:drawInviteList()
		end
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_TEAM_DO_INVITE_RESP then
		if reader.returncode == 0 then
			if self.doIniVite and TeamCache.myTeamInfo.id and TeamCache.myTeamInfo.id ~= 0 and TeamCache.myTeamInfo.championid ~= g_player.id then
				self:myTeam()
			end
			self.doIniVite = false
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_INVITE_LIST_REQ)
		end
	-- elseif msgId == msg_pb.MSGID_TEAM_CLICK_RESP then
	-- 	self:drawMyTeam()
	-- elseif msgId == msg_pb.MSGID_TEAM_TRANSFER_RESP then
	-- 	self:drawMyTeam()
	elseif msgId == msg_pb.MSGID_TEAM_EXIT_RESP then
		if reader.returncode == 0 then
			self:drawMyTeam()
		end
	elseif msgId == msg_pb.MSGID_TEAM_UPDATE_RESP then
		if reader.returncode == 0 then
			self:drawMyTeam()
		end
	elseif msgId == msg_pb.MSGID_TEAM_REQUEST_LIST_RESP then
		if reader.returncode == 0 then
			if reader.teamid == 0 then
				self.readerRequst = reader.request
				if self.ListView_level_rank.cells then
					for i,v in ipairs(self.ListView_level_rank.cells) do
						if v.data and self:isInRequst(v.data.id) then
							local Text_apply = g_seekWidgetByName(v,"Text_apply")
							local Button_apply = g_seekWidgetByName(v,"Button_apply")
							g_gray(Button_apply)
							Text_apply:setString(g_getStrById(2320))
						end
					end
				end
			end
		end
		print("reader.teamid",reader.teamid)
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_TEAM_DELETE_REQUEST_RESP then
		if reader.returncode == 0 then
			local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
			reader.teamid = 0
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_LIST_REQ)
		end
	elseif msgId == msg_pb.MSGID_TEAM_ENTER_RESP then
		if reader.returncode == 0 then
			self:myTeam()
		end
	end
end

function UIHeroRaceHall:isInRequst(teamid)
	for i,v in ipairs(self.readerRequst) do
		if v.teamid == teamid then
			return true
		end
	end
end

return UIHeroRaceHall