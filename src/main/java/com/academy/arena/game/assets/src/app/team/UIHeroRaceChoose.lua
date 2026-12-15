local UIHeroRaceChoose = class("UIHeroRaceChoose",UIBase)

function UIHeroRaceChoose:onInit()
	self.csbPath = "res/ccs/UIHeroRaceChoose.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_126.png",self)
	self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")
	self.Text_integral = g_seekWidgetByName(self._root,"Text_integral")

	local rankd = TeamCache.rank
	if TeamCache.rank == 0 then
		rankd = g_getStrById(660)
	end
	
	self.Text_rank:setString(string.format(g_getStrById(640),rankd))
	self.Text_integral:setString(string.format(g_getStrById(863),TeamCache.myTeamInfo.score))
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.reUpdate))
	self.Panel_team = g_seekWidgetByName(self._root,"Panel_team")
	self.Text_refresh = g_seekWidgetByName(self._root,"Text_refresh")

	self.lastUpdateTime = 0
	local reader = team_pb.MSG_TEAM_MATCHING_REQ()
	reader.refresh = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_MATCHING_REQ,reader)
end


function UIHeroRaceChoose:lookPlayer(sender)
	g_look_other_player({playerid = sender.playerid, serverinstance = sender.instance,linetype = 15})
end


function UIHeroRaceChoose:drawList( ... )
	self.ListView_list:removeAllChildren()
	for i,v in ipairs(self.rivallist) do
		local data = v
		local item = self.Panel_team:clone()
		-- local Text_team_server = g_seekWidgetByName(item,"Text_team_server")
		local Text_team_name = g_seekWidgetByName(item,"Text_team_name")
		local Text_integral_num = g_seekWidgetByName(item,"Text_integral_num")
		local Text_team_power = g_seekWidgetByName(item,"Text_team_power")
		-- local Text_rank = g_seekWidgetByName(item,"Text_rank")
		-- local Image_rank = g_seekWidgetByName(item,"Image_rank")
		-- Text_team_power:setString(data.power)
		Text_integral_num:setString(data.score)
		-- Text_team_server:setString("("..data.serverid..g_getStrById(58)..")")
		if data.servernick and data.servernick ~= '' then
			Text_team_name:setString('['..data.servernick..']'..data.teamname)
		else
			Text_team_name:setString(data.teamname)
		end
		local Button_challenge = g_seekWidgetByName(item,"Button_challenge",handler(self,self.openChanllge))
		Button_challenge.teamid = data.teamid
		Button_challenge.data = data
		-- optional uint32	score		= 2;

		-- optional uint32	serverid	= 3;

		-- optional string	servername  = 4;

		-- optional string teamname    = 5;

		-- optional uint64	power       = 6;

		-- optional uint32	captainid   = 7;

		local ppp = 0
		for i=1,3 do
		-- 		optional Actor     actor    = 1;

		-- optional uint32    linepos  = 2;

		-- repeated hero.Hero	hero	= 3;

		-- repeated item.Item	item	= 4;

			local Image_hero = g_seekWidgetByName(item,"Image_player_"..i)
			local Image_hero_head = g_seekWidgetByName(Image_hero,"Image_player_head",handler(self,self.lookPlayer))
			local Text_lv = g_seekWidgetByName(Image_hero,"Text_player_lv")
			local teamData = data.teamlist[i]
			Image_hero_head.playerid = teamData.actor.playerid
			Image_hero_head.instance = data.instance
			g_setPlayerIcon(self,Image_hero_head, teamData.actor.headid, teamData.actor.frameid)
			Text_lv:setString(teamData.actor.lv)
			Text_lv:setLocalZOrder(2)
			ppp = ppp + teamData.actor.power
		end
		Text_team_power:setString(ppp)
		-- if data.rank then
		-- 	if data.rank <= 3 then
		-- 		Text_rank:setString('')
		-- 		Image_rank:loadTexture('number_'..data.rank..'.png', 1)
		-- 		Image_rank:show()
		-- 	else
		-- 		Image_rank:hide()
		-- 		Text_rank:setString(data.rank)
		-- 	end
		-- else
		-- 	Image_rank:hide()
		-- 	Text_rank:setString(g_getStrById(624))
		-- end
		self.ListView_list:pushBackCustomItem(item)
	end
end

function UIHeroRaceChoose:update( ... )
	if self.lastUpdateTime ~= 0 then
		self.Text_refresh:setString(string.format(g_getStrById(4244),(self.lastUpdateTime + 3  - g_now_time())) )
		if self.lastUpdateTime + 3 < g_now_time() then
			g_disGray(self.Button_refresh)
			self.lastUpdateTime = 0
			self.Text_refresh:setString(g_getStrById(247))
		end
	end
end

function UIHeroRaceChoose:reUpdate()
	local reader = team_pb.MSG_TEAM_MATCHING_REQ()
	reader.refresh = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_MATCHING_REQ,reader)
	self.lastUpdateTime = g_now_time()
	g_gray(self.Button_refresh)
	self.Text_refresh:setString("00:00:03")
end

function UIHeroRaceChoose:openChanllge(sender)
	local leavecount = g_tab("TAB_GlobleValue",10190,"Value") - TeamCache.myTeamInfo.fightcount	
	if leavecount == 0 then
		g_showTipsById(1991)
		return
	end
	g_openDlgWithName("UIHeroRaceFight",nil,{sender.data})
end

function UIHeroRaceChoose:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_MATCHING_RESP then
		self.rivallist = reader.rivallist
		printLog(reader)
		self:drawList()
	end
end

return UIHeroRaceChoose