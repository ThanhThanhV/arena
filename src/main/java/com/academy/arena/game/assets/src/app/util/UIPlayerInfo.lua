local UIPlayerInfo = class("UIPlayerInfo",UIBase)

function UIPlayerInfo:onInit()
	self.csbPath = "res/ccs/UIPlayerInfo.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touth",handler(self,self.closeUI))

	local strs = {"Image_head","Text_lv","Text_name","Text_guild","Text_guild_name","Text_chat_friend","Text_chat_blacklist","Text_private","Text_job","Text_job_name","Text_title"}
	for i,v in ipairs(strs) do
		self[v] = g_seekWidgetByName(self._root,v)
	end
	local info = self._args
	self.Text_name:setString(info.name)

	self.AtlasLabel_vip = g_seekWidgetByName(self._root,"AtlasLabel_vip"):setString(info.viplv)
	print("-------info.lv---",info.lv)
	self.Text_lv:setString(info.lv):setLocalZOrder(10)
	if info.factionname == nil or info.factionname == "" then
		self.Text_guild_name:setString(g_getStrById(231))
	else
		self.Text_guild_name:setString(info.factionname)
	end
	self.Button_private = g_seekWidgetByName(self._root,"Button_private",handler(self,self.toSendPrivate))
	if device.platform == "windows" then
	elseif FAXINGNAME == "legu" then
		self.Button_private:hide()
	end
	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	self.Panel_hero_item = g_seekWidgetByName(self._root,"Panel_hero_item"):hide()
	-- printLog(info)
	self.name = info.name
	self.player_id = info.playerid
	self.hero = info.hero
	self.item = info.item
	print("------------item-------",#self.item,info.headframe)
	
	g_setPlayerIcon(self,self.Image_head,info.configid,info.headframe)

	g_seekWidgetByName(self._root,"Text_lineup")
	g_seekWidgetByName(self._root,"Text_id")
	self.Text_id_num = g_seekWidgetByName(self._root,"Text_id_num"):setString(info.playerid)
	g_seekWidgetByName(self._root,"Text_lineup")
	g_seekWidgetByName(self._root,"Text_fight_num"):setString(info.fightpower)

	self.Button_blacklist = g_seekWidgetByName(self._root,"Button_blacklist",handler(self,self.addBlackList))
	self.Text_blacklist = g_seekWidgetByName(self._root,"Text_blacklist")
	self.Text_blacklist_end = g_seekWidgetByName(self._root,"Text_blacklist_end")


	if info.factionid ~= 0 and GuildCache.myGuildData.id == info.factionid then
		self.Text_job:show()
		self.Text_job_name:show()
		self.Text_guild_name:hide()
		self.Text_guild:hide()

		local authority = GuildCache.getMemberPos(self.player_id) or 1
		if authority then
			self.Text_job_name:setString(g_tab("TAB_GuildAuthority",authority,"s_AuthName"))
		end
	else
		self.Text_job:hide()
		self.Text_job_name:hide()
		self.Text_guild_name:show()
		self.Text_guild:show()
	end

	self.Button_add_friend = g_seekWidgetByName(self._root,"Button_add_friend",handler(self,self.addFriendInfo))
	self.Button_delete_friend = g_seekWidgetByName(self._root,"Button_delete_friend",handler(self,self.deleteFriend))

	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self:drawInfo()
	self:drawHeros()


	-- printLog(info)
	print("=====",info.servername)
	print("==========",info.serverid,(info.serverid ~= g_serverid and info.serverid ~= 0))
	if g_player.id == self.player_id or (info.serverid ~= g_serverid and info.serverid ~= 0) then
		g_gray(self.Button_add_friend)
		g_gray(self.Button_delete_friend)

		g_gray(self.Button_blacklist)
		g_gray(self.Button_private)

		self.Button_private:setBright(false)
		self.Button_blacklist:setBright(false)

	end
end

function UIPlayerInfo:drawInfo()
	if FriendCache.isFriendList(self.player_id) then
		self.Button_add_friend:hide()
		self.Button_delete_friend:show()
	else
		self.Button_add_friend:show()
		self.Button_delete_friend:hide()
	end

	if FriendCache.isInBlackList(self.player_id) then
		self.Button_blacklist:setBright(false)
		self.Button_blacklist:setTouchEnabled(false)
		self.Text_blacklist:hide()
		self.Text_blacklist_end:show()
		self.Button_private:setTouchEnabled(false)
		self.Button_private:setBright(false)
		-- self.Text_private:enableOutline(cc.c3b(77,77,77),1)
	else
		self.Button_blacklist:setBright(true)
		self.Button_blacklist:setTouchEnabled(true)
		self.Text_blacklist:show()
		self.Text_blacklist_end:hide()
		self.Button_private:setTouchEnabled(true)
		self.Button_private:setBright(true)
		-- self.Text_private:enableOutline(cc.c3b(107,84,29),1)
	end


end

function UIPlayerInfo:sureDeleteFriend( ... )
	local reader = nfriend_pb.MSG_NFRIEND_REMOVE_REQ()
	reader.playerid = self.player_id
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_REMOVE_REQ,reader)
end

function UIPlayerInfo:deleteFriend( ... )
	g_openDlgWithName("UISureAgainCommon"):setData(g_getStrById(654),handler(self,self.sureDeleteFriend))
end

function UIPlayerInfo:addFriendInfo()
	if FriendCache.isInBlackList(self.player_id) then
		g_showTipsById(653)
		return
	end

	local reader = nfriend_pb.MSG_NFRIEND_APPLY_REQ()
	reader.playerid = self.player_id
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_APPLY_REQ,reader)
	
end

function UIPlayerInfo:sureBlackList()
	local reader = nfriend_pb.MSG_NFRIEND_ADD_BLACK_REQ()
	reader.playerid = self.player_id
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_ADD_BLACK_REQ,reader)
end

function UIPlayerInfo:addBlackList()
	if FriendCache.isInBlackList(self.player_id) then
		return
	end

	if FriendCache.isFriendList(self.player_id) then
		g_openDlgWithName("UISureAgainCommon"):setData(g_getStrById(655),handler(self,self.sureBlackList))
		return
	end
	local reader = nfriend_pb.MSG_NFRIEND_ADD_BLACK_REQ()
	reader.playerid = self.player_id
	
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_ADD_BLACK_REQ,reader)
end


function UIPlayerInfo:drawHeros()

	for i,v in ipairs(self.hero) do
		local data = {}
		data.id 		=v.id 	
		data.configid 	=v.configid
		data.lv 		=v.lv 	
		data.exp 		=v.exp 	
		data.fight 		=v.fight 	
		data.star 		=v.star 	
		data.lot		=v.lot	
		data.advancelv  = v.advancelv
		data.Icon = g_tab("TAB_Hero",data.configid,"Icon")
		data.Quality = g_tab("TAB_Hero",data.configid,"Quality")
		local Panel_hero_item = self.Panel_hero_item:clone():show()

		g_creatItem(false,Panel_hero_item,data.configid)
		Panel_hero_item:setPosition(cc.p(0,0))

		local Panel_star = g_seekWidgetByName(Panel_hero_item,"Panel_star")
		local Text_level = g_seekWidgetByName(Panel_hero_item,"Text_level")
		Text_level:setString(data.lv)
		local itemSizew = 0 
		local sizeW = Panel_star:getContentSize().width
		-- g_setStar(Panel_star,data.star,nil,data.advancelv)
		self.ListView_item:addChild(Panel_hero_item)
		Panel_hero_item.data = v
		UIBase:addTouchEventListenerWithType(Panel_hero_item,handler(self,self.lookHero))
	end
	self.ListView_item:setItemsMargin(15)
end

function UIPlayerInfo:setPosUp()
	if self.isUpPostion then
		return
	end
	self.isUpPostion = true
	self.Text_close:hide()
	self._actions:play("move_up",false)
end

function UIPlayerInfo:lookHero(sender)
	self:setPosUp()
	local data = sender.data
	if self.uiSprite then
		self.uiSprite:setDatas({data,self.item})
	else
		self.uiSprite = g_openDlgWithName("UIPlayerSpriteInfo",nil,{data,self.item})
	end
end

function UIPlayerInfo:toSendPrivate()
	if FriendCache.isInBlackList(self.player_id) then
		g_showTipsById(1971)
		return
	end
	local chatUI = g_manager:find("UIChat")
	if chatUI then

	else
		chatUI = g_openDlgWithName("UIChat")
	end

	chatUI:showPrivate(chatUI.Button_private)
	chatUI.chatPlayerId = self.player_id
	chatUI.chatPlayerName = self.name
	chatUI:selectPrivatePlayer()
	self:close()
	g_closeDlgWithName("UIPlayerSpriteInfo")
end


function UIPlayerInfo:closeUI()
	self:close()
	g_closeDlgWithName("UIPlayerSpriteInfo")
end

function UIPlayerInfo:onMessage(msgId,reader)
	-- printLog(reader)
	if msgId == msg_pb.MSGID_NFRIEND_REMOVE_RESP then
		self:drawInfo()
	elseif msgId == msg_pb.MSGID_NFRIEND_REMOVE_BLACK_RESP then
		self:drawInfo()
	elseif msgId == msg_pb.MSGID_NFRIEND_UPDATE_RESP then
		self:drawInfo()
	elseif msgId == msg_pb.MSGID_NFRIEND_DELETE_RESP then
		self:drawInfo()
	elseif msgId == msg_pb.MSGID_NFRIEND_APPLY_RESP then
		if reader.returncode == 0 then
			-- table.insert(FriendCache.myApplyedList,self.player_id)
			-- g_showTipsById(623)
		end
	end
end

return UIPlayerInfo