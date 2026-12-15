local UITowerPurVideo = class("UITowerPurVideo",UIBase)

function UITowerPurVideo:onInit()
    self.csbPath = "res/ccs/UITowerPurVideo.csb"
    self:createNode()
    self.loglist = self._args.loglist
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	if self.loglist and #self.loglist > 0 then
		print("----self.loglist---",#self.loglist) --1最低 2最近 3 自己
		self.Text_no_list_des = g_seekWidgetByName(self._root,"Text_no_list_des"):hide()
		self.Panel_video_near = g_seekWidgetByName(self._root,"Panel_video_near")
        self.Panel_video_lov = g_seekWidgetByName(self._root,"Panel_video_lov")
        self.Panel_video_my = g_seekWidgetByName(self._root,"Panel_video_my")
		self:drawVideoData(self.Panel_video_near,self.loglist[2],1)
        self:drawVideoData(self.Panel_video_lov,self.loglist[1],2)
        self:drawVideoData(self.Panel_video_my,self.loglist[3],3)
	else
		self.nodes.Text_no_list_des:show()
		self.nodes.Panel_video_near:hide()
		self.nodes.Panel_video_lov:hide()
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITowerPur/title_34.png",self)

    -- for i,v in ipairs(self.data) do
    --     local item = self.nodes.Panel_video_lov:clone()
    --     local Image_head = g_seekWidgetByName(item,"Image_head")
    --     local Text_level = g_seekWidgetByName(item,"Text_level")
    --     local Text_name = g_seekWidgetByName(item,"Text_name")
    --     local Text_str = g_seekWidgetByName(item,"Text_str")

    -- end
end

function UITowerPurVideo:getFightMinData( ... )
	local fightData = nil
	local fight = 0
	for i,v in ipairs(self.loglist) do
		if fight == 0 then
			fightData = v
			fight = v.fightpower
		else
			if v.fightpower<fight then
				fightData = v
				fight = v.fightpower
			end
		end 
	end
	return fightData
end

function UITowerPurVideo:getNearData( ... )
	table.sort( self.loglist, function (a,b)
		return a.create_time > b.create_time
	end )

	return self.loglist[1]
end

function UITowerPurVideo:drawVideoData(panel,data,_type)
	if data then
		printLog(data)
		local Text_name = g_seekWidgetByName(panel,"Text_name")
		local Text_level = g_seekWidgetByName(panel,"Text_level")
		local Image_head = g_seekWidgetByName(panel,"Image_head")
		local Text_str = g_seekWidgetByName(panel,"Text_str")
		local Text_look = g_seekWidgetByName(panel,"Text_look")
		local Button_look = g_seekWidgetByName(panel,"Button_look",handler(self,self.lookVideo))
		Button_look.data = data
		if _type == 1 then
			local date = os.date("*t",data.create_time)
			local time = string.format("%02d:%02d:%02d",date.hour,date.min,date.sec)
			Text_str:setString(g_getStrById(367)..date.year.."-"..date.month.."-"..date.day.." "..time)
        elseif _type == 2 then
            Text_str:setString(g_getStrById(366)..data.fightpower)
        elseif _type == 3 then
            local shareBtn = g_seekWidgetByName(panel,"Button_share")
            shareBtn.data = data
            local date = os.date("*t",data.create_time)
            UIBase:addTouchEventListenerWithType(shareBtn, handler(self, self.share))    
            local time = string.format("%02d:%02d:%02d",date.hour,date.min,date.sec)
			Text_str:setString(g_getStrById(367)..date.year.."-"..date.month.."-"..date.day.." "..time)
		end
		Text_level:setString(data.lv):setZOrder(2)
		g_setPlayerIcon(self,Image_head,data.headid,data.headframe)

		Image_head.playerid = data.playerid
		UIBase:addTouchEventListenerWithType(Image_head, handler(self, self.chatAdd))

		Text_name:setString(data.name)
	else
		panel:hide()		
	end
end

function UITowerPurVideo:share(sender)
    local data = sender.data
    local str = string.format( g_tab("TAB_PurgatoryTower",self._args.layer,"s_Video"),self._args.layer )
    local context = {
        str = str,
        battleid = data.battleid,
		instance = g_player.instance,
        server_type = 2
    }
    local pos = sender:getWorldPosition()
    self.index = sender.index
    g_openDlgWithName("UIVideoShareTips",nil,{data = context,_type = 3,pos = pos })
end

function UITowerPurVideo:chatAdd(sender)
	 g_look_other_player({playerid = sender.playerid})
end

function UITowerPurVideo:lookVideo(sender)
	g_fightVideo(sender.data.battleid)
end

function UITowerPurVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_PLAY_BACK_RESP then
		if reader.returncode == 0 then
			self.battleData = reader.data
			g_openDlgWithNameMore("UIFight",DlgManager._ui,{battleData = reader.data})
		end
	elseif   msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then

	end
end

return UITowerPurVideo