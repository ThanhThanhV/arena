local UITowerVideo = class("UITowerVideo",UIBase)

function UITowerVideo:onInit()
	self.csbPath = "res/ccs/UITowerVideo.csb"
	self:createNode()
	self.loglist = self._args.loglist
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_34.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	if self.loglist and #self.loglist > 0 then
		print("----self.loglist---",#self.loglist) --1最低 2最近
		self.Text_no_list_des = g_seekWidgetByName(self._root,"Text_no_list_des"):hide()
		self.Panel_video_near = g_seekWidgetByName(self._root,"Panel_video_near")
		self.Panel_video_lov = g_seekWidgetByName(self._root,"Panel_video_lov")
		self:drawVideoData(self.Panel_video_near,self.loglist[2],1)
		self:drawVideoData(self.Panel_video_lov,self.loglist[1],2)
	else
		self.nodes.Text_no_list_des:show()
		self.nodes.Panel_video_near:hide()
		self.nodes.Panel_video_lov:hide()
	end
	-- if not self:getNearData() and not self:getFightMinData() then
	-- 	self.Text_no_list_des:show()
	-- end
end

function UITowerVideo:getFightMinData( ... )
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


function UITowerVideo:getNearData( ... )
	table.sort( self.loglist, function (a,b)
		return a.create_time > b.create_time
	end )

	return self.loglist[1]
end

function UITowerVideo:drawVideoData(panel,data,_type)
	if data then
		printLog(data)
		local Text_name = g_seekWidgetByName(panel,"Text_name")
		local Text_level = g_seekWidgetByName(panel,"Text_level")
		local Image_head = g_seekWidgetByName(panel,"Image_head")
		local Text_str = g_seekWidgetByName(panel,"Text_str")
		local Text_look = g_seekWidgetByName(panel,"Text_look")
		local Button_look = g_seekWidgetByName(panel,"Button_look",handler(self,self.lookVideo))
		local Text_4 = g_seekWidgetByName(panel,"Text_4")
		Button_look.data = data
		if _type == 1 then
			local date = os.date("*t",data.create_time)
			local time = string.format("%02d:%02d:%02d",date.hour,date.min,date.sec)
			Text_str:setString(g_getStrById(367)..date.year.."-"..date.month.."-"..date.day.." "..time)
		else
			if GAME_NAME == "xiyou" then
				Text_str:setString(g_getStrById(366))
				Text_4:setString(data.fightpower)
			else
				Text_str:setString(g_getStrById(366)..data.fightpower)
			end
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

function UITowerVideo:chatAdd(sender)
	 g_look_other_player({playerid = sender.playerid})
end

function UITowerVideo:lookVideo(sender)
	printLog(sender.data)
	-- if true then
	-- 	-- body
	-- 	g_showFloatText(161)
	-- 	return 
	-- end	
	-- local reader = tower_pb.MSG_TOWER_PLAY_BACK_REQ()
	-- reader.battleid = sender.data.battleid
	-- NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PLAY_BACK_REQ, reader)
	g_fightVideo(sender.data.battleid)
end

function UITowerVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_PLAY_BACK_RESP then
		if reader.returncode == 0 then
			self.battleData = reader.data
			g_openDlgWithNameMore("UIFight",DlgManager._ui,{battleData = reader.data})
		end
	elseif   msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
  --       if   reader.returncode == 0 then
  --           g_openDlgWithName("UIFight",DlgManager._border,{battleData = reader.data})
  --           self:close()
		-- end
	end
end

return UITowerVideo