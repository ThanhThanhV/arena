local UIContestAdventure = class("UIContestAdventure",UIBase)

function UIContestAdventure:onInit()
	self.csbPath = "res/ccs/UIContestAdventure.csb"
	self:createNode()
	self.needPlayUIAction =false
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Image_no_reward = g_seekWidgetByName(self._root,"Image_no_reward")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
	self.ListView_team = g_seekWidgetByName(self._root,"ListView_team")
	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getReward))
	self.Text_get = g_seekWidgetByName(self._root,"Text_get")
	self.Text_go_time = g_seekWidgetByName(self._root,"Text_go_time")
	self.Text_content = g_seekWidgetByName(self._root,"Text_content")
	self.Panel_action = g_seekWidgetByName(self._root,"Panel_action")
	self.Text_go_time:setString("")
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_139.png",self)

	for i,v in ipairs(g_player.lineups[17][1].heroid) do
		if v ~= 0 then
			local Panel_hero_line = g_seekWidgetByName(self._root,"Panel_hero_line_"..i)
			local hero = HeroCache.getHeroInfo(v)
			local heroLocalData = LocalData.getHeroBaseInfo(hero.configid,hero.star)
			local RoleShapesID = heroLocalData.RoleShapesID
			local hero = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false)
			hero:setScale(0.5)
			hero:setAnimation(0,"move",true)
			hero:setPositionX(Panel_hero_line:getContentSize().width/2)
			hero:addTo(Panel_hero_line)
		end

	end

	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ADVENTURE_LIST_REQ)
	self._actions:play("run",true)
end


function UIContestAdventure:update( ... )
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
			if nowStateData.id == 5 then
				leaves = nowSecond - nowStartS
			else
				leaves = nextStartS - nowSecond
			end
		end
	end
	if nowStateData.id == 1 then
		
	elseif nowStateData.id == 2 then
		
	elseif nowStateData.id == 3 then
		
	elseif nowStateData.id == 4 then
		
	elseif nowStateData.id == 5 then
		self.Text_go_time:setString(self:getLeaveTimeH(leaves))
	elseif nowStateData.id == 6 then
		self.Text_content:setString(g_getStrById(2548))
		self.Text_go_time:setString("")
		self.Text_content:setPositionX(self.Panel_action:getContentSize().width/2 - self.Text_content:getContentSize().width/2)
	end	
end

function UIContestAdventure:getLeaveTimeH(leaveSecond)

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


function UIContestAdventure:getReward( ... )
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ADVENTURE_AWARD_REQ)

end

function UIContestAdventure:drawList( ... )
	local canReward = false
	table.sort( ContestCache.meetings, function (a,b)
		return a.happentime < b.happentime
	end )

	local datas = ContestCache.meetings
	self.ListView_team:removeAllChildren()
	for i,v in ipairs(datas) do
		if v.awardedtime == 0 and datas[i-1] and datas[i-1].awardedtime ~= 0 then
			local Panel_list = self.Panel_list:clone()
			local Text_time = g_seekWidgetByName(Panel_list,"Text_time")
			local Text_fight = g_seekWidgetByName(Panel_list,"Text_fight")
			Text_time:setString(os.date("%H:%M", datas[i-1].awardedtime))
			Text_fight,width = g_createRichLabelByCopy(Text_fight,"")
			Text_fight:setString("#C(#2B2B34)"..g_getStrById(2547))
			self.ListView_team:pushBackCustomItem(Panel_list)
		end


		local data = g_tab("TAB_UnrealAdventure",v.adventureid)
		local Panel_list = self.Panel_list:clone()
		local Text_time = g_seekWidgetByName(Panel_list,"Text_time")
		local Text_fight = g_seekWidgetByName(Panel_list,"Text_fight")
		local width = 0
		local str = string.format(data.s_DesId,g_tab("TAB_Item",data.u_Drop[1],"s_Name"),data.u_Drop[2])
		Text_fight,width = g_createRichLabelByCopy(Text_fight,str)
		Text_time:setString(os.date("%H:%M", v.happentime))
		Text_fight:setString(str)
		self.ListView_team:pushBackCustomItem(Panel_list) 
		Text_fight:setContentSize(430,0)
		Text_fight:ignoreContentAdaptWithSize(false)
		Text_fight:formatText()

		if v.awarded == 0 then
			canReward = true
		end

		if v.awardedtime ~= 0 and i == #datas then
			local Panel_list = self.Panel_list:clone()
			local Text_time = g_seekWidgetByName(Panel_list,"Text_time")
			local Text_fight = g_seekWidgetByName(Panel_list,"Text_fight")
			Text_time:setString(os.date("%H:%M", v.awardedtime))
			Text_fight,width = g_createRichLabelByCopy(Text_fight,"")
			Text_fight:setString(g_getStrById(2547))
			self.ListView_team:pushBackCustomItem(Panel_list)
		end

	end

	self.ListView_team:jumpToBottom()


	if canReward then
	else
		g_gray(self.Button_get)
		-- self.Text_get:setString(g_getStrById(846))
	end
	if #ContestCache.meetings == 0 then
		self.Image_no_reward:show()
		g_gray(self.Button_get)
	else
		self.Image_no_reward:hide()
	end

end

function UIContestAdventure:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_ADVENTURE_LIST_RESP then
		self:drawList()
	elseif msgId == msg_pb.MSGID_COMPET_ADVENTURE_AWARD_RESP then
		if reader.returncode == 0 then
			g_gray(self.Button_get)
			self:drawList()
			-- self.Text_get:setString(g_getStrById(846))
		end
	end
end



-- message MSG_COMPET_ADVENTURE_LIST_RESP
-- {
-- 	required int32 returncode 		= 1;
	
-- 	repeated uint32 adventureid 	= 2;
-- }

-- message MSG_COMPET_ADVENTURE_AWARD_RESP
-- {
-- 	required int32 returncode 	= 1;
	
-- 	repeated item.Award award	= 2;
-- }


return UIContestAdventure