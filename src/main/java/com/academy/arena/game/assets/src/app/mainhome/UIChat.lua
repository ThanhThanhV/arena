local UIChat = class("UIChat",UIBase)

function UIChat:onInit()
	self.csbPath = "res/ccs/UIChat.csb"
	self:createNode()
	self.Panel_touth = g_seekWidgetByName(self._root,"Panel_touth",handler(self,self.closeUI))
	self:initData()
	self.selectPage = self._args.index or 2
	self.heroData = self._args.id
	
	self.isFirstIn = true
	self.crossmsg = {}
	self.Button_crossing = g_seekWidgetByName(self._root,"Button_crossing",handler(self,self.changeType),nil,1.0)
	if g_is_ios_check then
		g_gray(self.Button_crossing)
		UIBase:addTouchEventListenerWithType(self.Button_crossing,function ()
			g_showTipsById(518)
		end,nil,1)
	end
	self.genderImage = {
		"ui_chat_25.png","ui_chat_26.png"
	}
	self.itemInfos = ItemCache.getItemAllInfo()
	self.Button_world = g_seekWidgetByName(self._root,"Button_world",handler(self,self.changeType),nil,1.0)
	self.Button_private = g_seekWidgetByName(self._root,"Button_private",handler(self,self.changeType),nil,1.0)
	self.Button_sociaty = g_seekWidgetByName(self._root,"Button_sociaty",handler(self,self.changeType),nil,1.0)
	self.Button_province = g_seekWidgetByName(self._root,"Button_province",handler(self,self.changeType),nil,1.0)
	if GuildCache.myGuildData.id == 0 then
		-- self.Button_sociaty:setBright(false)
		-- g_gray(self.Button_sociaty)
	end


	self.Text_send_chat = g_seekWidgetByName(self._root,"Text_send_chat")
	
	self.Button_system = g_seekWidgetByName(self._root,"Button_system",handler(self,self.changeType),nil,1.0)
	self.Button_changes = {
		self.Button_crossing,
		self.Button_world,
		self.Button_sociaty, 
		self.Button_private,
		self.Button_system,
		self.Button_province
	}
	if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "xmt5" then
		self.Button_province:hide()
		for i,v in ipairs(self.Button_changes) do
			v:setPositionX(v:getPositionX() - 100* 0.25 * (#self.Button_changes - i - 1))

		end
		
	end
	local strId = {316,317,5,281,318,1856}
	self.channelId = {{2}, {1}, {3}, {5}, {4,6},{7}}
	local unreadChal
	for i,v in ipairs(self.Button_changes) do
		v.index = i
		g_seekWidgetByName(v,"Text_btn"):setString(g_getStrById(strId[i]))
		local unlock = true
		for j,k in ipairs(self.channelId[i]) do
			if g_player.lv >= g_tab("TAB_Chat",k,"Level") then
			else
				unlock = false
			end
		end
		if unlock then
			self:addReddot(self.__cname, v, -10, -6, ChatCahe.reddotUnreadChalNum, 5, self.channelId[i])
			if (not unreadChal or i == 6) and ChatCahe.reddotUnreadChalNum(1, self.channelId[i]) then
				unreadChal = i
			end
		end
	end
	self:showReddot()
	dump( self._args.index )
	dump( unreadChal )
	if not self._args.index and unreadChal then
		self.selectPage = unreadChal
	end

	self.Panel_chat_private_item = g_seekWidgetByName(self._root,"Panel_chat_private_item"):hide()
	self.ListView_system = g_seekWidgetByName(self._root,"ListView_system")
	self.ListView_private_list = g_seekWidgetByName(self._root,"ListView_private_list")
	self.ListView_world = g_seekWidgetByName(self._root,"ListView_world")
	self.ListView_crossing = g_seekWidgetByName(self._root,"ListView_crossing")
	self.ListView_private = g_seekWidgetByName(self._root,"ListView_private")
	self.ListView_sociaty = g_seekWidgetByName(self._root,"ListView_sociaty")
	self.ListView_province = g_seekWidgetByName(self._root,"ListView_province")

	--self.Panel_guild_notice = g_seekWidgetByName(self._root,"Panel_guild_notice")
	self.Text_guild_name = g_seekWidgetByName(self._root,"Text_guild_name")
	self.Text_guild_notice_info = g_seekWidgetByName(self._root,"Text_guild_notice_info")

	self.Panel_private = g_seekWidgetByName(self._root,"Panel_private")
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

	self.Button_sociaty.Text_des = g_seekWidgetByName(self.Button_sociaty,"Text_btn")
	self.Button_sociaty.Text_des:setString(g_getStrById(281))

	self.Panel_guild_log = g_seekWidgetByName(self._root,"Panel_guild_log")
	-- PushManager.addPush(self.Button_crossing,ChatCahe.checkCrossPush,2)
	-- PushManager.addPush(self.Button_system,ChatCahe.checkSystemPush,2)
	-- PushManager.addPush(self.Button_world,ChatCahe.checkWorldPush,2)
	-- PushManager.addPush(self.Button_private,ChatCahe.checkPrivatePush,2)
	-- PushManager.addPush(self.Button_sociaty,ChatCahe.checkGuildPush,2)
	self.Text_can_say = g_seekWidgetByName(self._root,"Text_can_say")
	self.Panel_chat_info = g_seekWidgetByName(self._root,"Panel_chat_info")
	self.Panel_chat_info_self = g_seekWidgetByName(self._root,"Panel_chat_info_self")
	self.Panel_invite_info = g_seekWidgetByName(self._root,"Panel_chat_info")
	self.Panel_invite_info_self = g_seekWidgetByName(self._root,"Panel_chat_info_self")
	local TextField_content = g_seekWidgetByName(self._root,"TextField_content")
	self.TextField_content = g_replaceInputFiled(TextField_content, "",TextField_content:getColor(), 22,nil,nil,nil,1,g_getStrById(323))
	g_seekWidgetByName(self._root,"Text_send_chat"):setString(g_getStrById(314))
	self.Button_send_chat = g_seekWidgetByName(self._root,"Button_send_chat",handler(self,self.sendChatMsg))
	self.Panel_input = g_seekWidgetByName(self._root,"Panel_input")
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.showChatImgs))
	if g_is_ios_check then
		self.Button_look:hide()
	end

	self.Panel_system_info = g_seekWidgetByName(self._root,"Panel_system_info"):hide()
	self.lastCrossingTime = tonumber(GameUserDefault.getString(g_player.id.."lastCrossingTime"))  or 0
	self.lastWordTime = tonumber(GameUserDefault.getString(g_player.id.."lastWordTime"))  or 0
	
	self.lastSociatyTime = tonumber(GameUserDefault.getString(g_player.id.."lastSociatyTime"))   or 0
	self.lastPrivateTime = tonumber(GameUserDefault.getString(g_player.id.."lastPrivateTime"))   or 0
	self.lastSystemTime = tonumber(GameUserDefault.getString(g_player.id.."lastSystemTime"))  or 0
	self.lastProvinceTime = tonumber(GameUserDefault.getString(g_player.id.."lastProvinceTime"))   or 0 

	self.crossingExtrTime = g_getChatExtTime(1)
	self.WordExtrTime = g_getChatExtTime(2)
	self.SociatyExtrTime = g_getChatExtTime(3)
	self.PrivateExtrTime = g_getChatExtTime(6)
	self.SystemExtrTime = g_getChatExtTime(5)
	self.ProvinceExtrTime = g_getChatExtTime(4)

	self.Panel_share_info_self = g_seekWidgetByName(self._root,"Panel_share_info_self"):hide()
	self.Panel_share_info = g_seekWidgetByName(self._root,"Panel_share_info"):hide()
	self.Panel_guild_pack = g_seekWidgetByName(self._root,"Panel_guild_pack")
	self.Panel_images = g_seekWidgetByName(self._root,"Panel_images"):hide()
	self.Image_can_not_say = g_seekWidgetByName(self._root,"Image_can_not_say")
	self.Text_no_list_des = g_seekWidgetByName(self._root,"Text_no_list_des")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Panel_face_img = g_seekWidgetByName(self._root,"Panel_face_img")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item"):hide()
	self.ListView_face = g_seekWidgetByName(self._root,"ListView_face")
	self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip"):hide()
	self.ListView_other= g_seekWidgetByName(self._root,"ListView_other"):hide()
	self.Button_retracted = g_seekWidgetByName(self._root,"Button_retracted",handler(self,self.retracted))
	self.Button_face = g_seekWidgetByName(self._root,"Button_face",handler(self,self.changePageType),nil,1.0)
	self.Button_other = g_seekWidgetByName(self._root,"Button_other",handler(self,self.changePageType),nil,1.0)
	self.Button_equip = g_seekWidgetByName(self._root,"Button_equip",handler(self,self.changePageType),nil,1.0)
	self.Button_item = g_seekWidgetByName(self._root,"Button_item",handler(self,self.changePageType),nil,1.0)
	self.imageBtn = {
		self.Button_face,
		self.Button_equip,
		self.Button_item,
		self.Button_other
	}
	for i,v in ipairs(self.imageBtn) do
		v.index = i
	end
	-- self:initImages(1)

	g_seekWidgetByName(self._root,"Text_close")

	-- self:showWorld(self.Button_world)
	self.selectPageType = 1
	self.isShowImage = true
	self:changeType({index = self.selectPage})
	self:changePageType({index = self.selectPageType})
	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- else
	-- NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_INIT_REQ)
	-- end
	self.Panel_images:hide()
	g_main_chat:hide()
	
end

function UIChat:chatToSomebody(index, id)
	self.selectPage = index
	self.heroData = id
	self:changeType({index = self.selectPage})
	self:changePageType({index = self.selectPageType})
end

function UIChat:getChannelId()
	return self.channelId
end


function UIChat:retracted(  )
	local action1 = cc.MoveTo:create(0.2,cc.p(self.Panel_images:getPositionX(),self.Panel_images:getPositionX() - self.Panel_images:getContentSize().height))
	local cal = cc.CallFunc:create(function ( ... )
        self.Panel_images:hide()
        self.isShowImage = true
	end)
	local seq = cc.Sequence:create(action1,cal)
	self.Panel_images:runAction(seq)
end

function UIChat:changeType(sender)
	
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end

 --    if g_player.lv < g_tab("TAB_Chat",sender.index,"Level") then
	-- 	g_openTips(string.format(g_getStrById(1621),g_tab("TAB_Chat",sender.index,"Level")))
	-- 	return
	-- end
   
    self.Text_no_list_des:setString(g_getStrById(313))
    -- self.Text_can_say:setString(g_getStrById(328))
    self.isFirstIn = false
	self.selectPage = sender.index 
   
	if sender.index == 1 then
		self:showCrossing(sender)
	elseif sender.index == 2 then
		self:showWorld(sender)	
	elseif sender.index == 3 then
		if not GuildCache or not GuildCache.myGuildData or GuildCache.myGuildData.id == 0 then
			g_showTipsById(324)
			return
		end
		self:showSociaty(sender)
	elseif sender.index == 4 then
		self:showPrivate(sender)
	elseif sender.index == 5 then
		self.Text_can_say:setString(g_getStrById(328))
		self:showSystem(sender)
	elseif sender.index == 6 then
		self:showProvince(sender)
	end
	
	for i,v in ipairs(self.channelId[sender.index]) do
		ChatCahe.chatUnreadNum[v] = {}
	end
	self:showReddot()
	PushManager.push('UIMainHomeChat')
	
    self:updatePageBtns()
end

function UIChat:changePageType(sender)
	if self.isShowImage then
	else
		if self.selectPageType == sender.index then
			-- return
		end	
	end
    self.goodsData = ShopCache.getShopData(sender.index +4)
	self.selectPageType = sender.index 
	self.isShowImage = false
    self:updatePageTypeBtns()
	self:initImages(sender.index)
end

function UIChat:updatePageTypeBtns()
    for i,v in ipairs(self.imageBtn) do
		if i == self.selectPageType then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_item"):setColor(cc.c3b(113,49,11 ))
			if GAME_NAME == "xiyou" then
				g_seekWidgetByName(v,"Text_item"):setColor(cc.c3b(255,255,255 ))
			end
			g_seekWidgetByName(v,"Image_btn"):loadTexture("ui_chat_"..(16+i*2)..".png",1)
		else
			v:setBright(true)
			g_seekWidgetByName(v,"Text_item"):setColor(cc.c3b(242,226,176 ))
			g_seekWidgetByName(v,"Image_btn"):loadTexture("ui_chat_"..(15+i*2)..".png",1)
			if GAME_NAME == "xiyou" then
				g_seekWidgetByName(v,"Text_item"):setColor(cc.c3b(98,105,124 ))
			end
		end
	end
end

function UIChat:updatePageBtns()
	for i,v in ipairs(self.Button_changes) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            if GAME_NAME == "xiyou" then
				g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(255,255,255 ))
			end
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
            if GAME_NAME == "xiyou" then
				g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(98,105,124 ))
			end
		end
		-- if g_player.lv < g_tab("TAB_Chat",i,"Level") then
		-- 	g_seekWidgetByName(v,"Image_lock"):show()
		-- else
			g_seekWidgetByName(v,"Image_lock"):hide()
		-- end
	end
end

function UIChat:initImages(index)
	self:stopAllActions()
	self.ListView_face:removeAllChildren()
	local nowNum 
	local num = 15
	local col = 5
	local row = 3
	local data = {}
	if index == 1 then
		data = {}
		nowNum = 24
	elseif index == 2 then
		for i,v in ipairs(self.itemInfos) do
			local _type = g_tab("TAB_Item",v.configid,"ButtonType")
			if _type == 1 then
				local itemdata = g_tab("TAB_Item",v.configid)
				v.star = itemdata.Star
				v.Sequence = itemdata.Sequence
				v.Quality =  itemdata.Quality
				table.insert( data, v )
			end
		end	
		dump(data)
		-- for i,v in ipairs(HeroCache.heroInfo) do
		-- 	for i_,v_ in ipairs(v.equip_hole) do
		-- 		if v_ ~= 0 and not table.indexOf(data,v_) then
		-- 			local equip = g_tab("TAB_Item",v_)
		-- 			equip.star = equip.Star
		-- 			equip.configid = v_
		-- 			equip.Sequence = equip.Sequence
		-- 			equip.Quality = equip.Quality
		-- 			table.insert( data,equip )
		-- 		end
		-- 	end
		-- end
		table.sort( data,function(a,b)
			return a.Sequence>b.Sequence
		end )
		nowNum = #data
		-- dump(data)
	elseif index == 3 then	
		for i,v in ipairs(self.itemInfos) do
			local itemData = g_tab("TAB_Item",v.configid)
			local _type = itemData.ButtonType
			local Sequence = itemData.Sequence
			if ItemCache.getItemInfo(v.id).heroid ~= 0  then
			elseif itemData.ItemType ==  10000 then  --活动隐藏道具
			elseif _type == 2 then
				v.Sequence = Sequence
				v.Quality = itemData.Quality
				table.insert( data, v )
			end
		end	
		nowNum = #data
	elseif index == 4 then
		for i,v in ipairs(self.itemInfos) do
			local itemData = g_tab("TAB_Item",v.configid)
			local _type = itemData.ButtonType
			local Sequence = itemData.Sequence
			if _type == 4 then
				v._type = _type
				v.Sequence = Sequence
				v.Quality = itemData.Quality
				table.insert( data, v )
			end
		end	
		nowNum = #data
	end
	local pageNum = math.floor((nowNum-1)/num) + 1
	if #data == 0 then
		g_createListViewItem(self,self.ListView_face,6,data,self.Panel_face_img,handler(self,self.updateFaceImage),nowNum)
	else
		table.sort( data,function(a,b)
			return g_sort_table_max(a,b,{"Quality","Sequence"})
		end )
		g_createListViewItem(self,self.ListView_face,5,data,self.Panel_item,handler(self,self.updateFaceImage),nowNum)
	end
end

function UIChat:updateFaceImage(item)
	local cell
	if not  item.data then
		cell = g_createImage("res/icon/UIChat/chat_img_"..item.index ..".png")
		cell:setAnchorPoint(0.5,0.5)
		cell:setPosition(item:getContentSize().width/2,item:getContentSize().height/2)
		item:addChild(cell)
		item.name = string.format("#%02d#",item.index)
		UIBase:addTouchEventListenerWithType(item,handler(self,self.selectImages))
	else
		cell= G_ItemAll:icon({configid = item.data.configid,netData = item.data,needCallBack = false, nogetway = true})
		g_seekWidgetByName(cell,"Text_num"):hide()
		item:addChild(cell)
		if item.data._type == 4 then
			item.name = string.format("#%02d#",item.data.configid)
			
		else
			item.name = string.format("#%02d#",item.data.configid)
		end
		item.type = 3
		UIBase:addTouchEventListenerWithType(item,handler(self,self.selectImages))
	end
	-- cell:setScale(0.8)
	
	
end

function UIChat:selectImages(sender)
	local str = self.TextField_content:getString()
	str = sender.name
	self.TextField_content:setString(str)
	-- self.Panel_images:hide()
	
	-- 
	if sender.data then
		local data = table.clone(sender.data)
		data.nogetway = true
		if sender.data._type == 4 then
			local dataItem = g_tab("TAB_Item",data.configid)
			
			dump(dataItem)
			data = {Sequence = dataItem.Sequence,score = data.score, configid = data.configid,Quality = dataItem.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = data.count,data = data}
			dump(ItemCache.getItemInfo(sender.data.id))
			self.runsStr = json.encode(ItemCache.getItemInfo(sender.data.id))
			g_openDlgWithName("UITipsRunes",DlgManager._border,data)
		else
			self.runsStr = json.encode(ItemCache.getItemInfo(sender.data.id))
			g_openDlgWithName("UITipsItem",DlgManager._border,data)
		end
	end
end

function UIChat:initData()
	table.sort( ChatCahe.chatAllInfo,function (a,b)
		return a.create_time < b.create_time or a.create_time == b.create_time and a.index < b.index
	end)
	-- dump(ChatCahe.chatAllInfo)
end

function UIChat:shareMsg(data,channel,playerid)
	dump(data)
	local str = json.encode(data)
	dump(str)
	local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
	reader.channel = channel
	reader.context = ""
	reader.param = str
	reader.playerid = playerid or 0
	reader.context = ""
	reader.appplatform = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
end

function UIChat:update()

	if self.selectPage == 1  then
		if g_server_time - self.lastCrossingTime < g_tab("TAB_GlobleValue",62,"Value") + self.crossingExtrTime  and self.lastCrossingTime ~= 0 then
			local time = g_tab("TAB_GlobleValue",62,"Value")+ self.crossingExtrTime -(g_server_time - self.lastCrossingTime)
			self.Text_send_chat:setString(time.."s")
			self.Button_send_chat:setBright(false)
			self.Button_send_chat:setEnabled(false)
		else
			self.Button_send_chat:setBright(true)
			self.Button_send_chat:setEnabled(true)
			self.Text_send_chat:setString(g_getStrById(314))
			self.lastCrossingTime = 0
		end
	end
	if self.selectPage == 2  then
		if g_server_time - self.lastWordTime < g_tab("TAB_GlobleValue",63,"Value")+ self.WordExtrTime and self.lastWordTime ~= 0 then
			local time = g_tab("TAB_GlobleValue",63,"Value")+ self.WordExtrTime-(g_server_time - self.lastWordTime)
			self.Text_send_chat:setString(time.."s")
			self.Button_send_chat:setBright(false)
			self.Button_send_chat:setEnabled(false)
		else
			self.Button_send_chat:setBright(true)
			self.Button_send_chat:setEnabled(true)
			self.Text_send_chat:setString(g_getStrById(314))
			self.lastWordTime = 0
		end
	end
	if self.selectPage == 3  then
		if g_server_time - self.lastSociatyTime < g_tab("TAB_GlobleValue",64,"Value")+ self.SociatyExtrTime then
			local time = (g_tab("TAB_GlobleValue",64,"Value") + self.SociatyExtrTime-(g_server_time - self.lastSociatyTime))
			self.Text_send_chat:setString(time.."s")
			self.Button_send_chat:setBright(false)
			self.Button_send_chat:setEnabled(false)
		else
			self.Button_send_chat:setBright(true)
			self.Button_send_chat:setEnabled(true)
			self.Text_send_chat:setString(g_getStrById(314))
		end
	end
	if self.selectPage == 4  then
		if g_server_time - self.lastPrivateTime < g_tab("TAB_GlobleValue",64,"Value")+self.ProvinceExtrTime then
			local time = (g_tab("TAB_GlobleValue",64,"Value")+ self.ProvinceExtrTime-(g_server_time - self.lastPrivateTime))
			self.Text_send_chat:setString(time.."s")
			self.Button_send_chat:setBright(false)
			self.Button_send_chat:setEnabled(false)
		else
			self.Button_send_chat:setBright(true)
			self.Button_send_chat:setEnabled(true)
			self.Text_send_chat:setString(g_getStrById(314))
		end
	end
	if self.selectPage == 6  then
		if g_server_time - self.lastProvinceTime < g_tab("TAB_GlobleValue",10143,"Value")+self.PrivateExtrTime  and self.lastProvinceTime ~= 0 then
			local time =(g_tab("TAB_GlobleValue",10143,"Value")+ self.PrivateExtrTime-(g_server_time - self.lastProvinceTime))
			self.Text_send_chat:setString(time.."s")
			self.Button_send_chat:setBright(false)
			self.Button_send_chat:setEnabled(false)
		else
			self.Button_send_chat:setBright(true)
			self.Button_send_chat:setEnabled(true)
			self.Text_send_chat:setString(g_getStrById(314))
			self.lastProvinceTime = 0
		end
	end
	if self.ListView_world:isVisible() and ChatCahe.readworldTotal then
		if self.ListView_world:getInnerContainer():getPositionY() < self.ListView_world:getContentSize().height - self.ListView_world:getInnerContainer():getContentSize().height then
			if not self.fliptime then
				self.fliptime = g_server_time
				self:drawWorldFlipTop()
			else
				if g_server_time > self.fliptime + 2 then
					self.fliptime = g_server_time
					self:drawWorldFlipTop()
				end
			end
		end
	end
	if self.ListView_crossing:getInnerContainer():getPositionY() >= 0 and self.selectPage == 1 and #self.crossmsg > 0 then
		for i,chat in ipairs(self.crossmsg) do
			local itemNew = self:createChatInfo(chat)
			if itemNew then
				self.ListView_crossing:pushBackCustomItem(itemNew)
			end
		end
		self.ListView_crossing:jumpToBottom()
		self.crossmsg = {}
	end
end

function UIChat:sendChatMsg()
	local nowTime = g_server_time
	self.Panel_images:hide()

	if self.selectPage == 1  then
		if nowTime - self.lastCrossingTime < g_tab("TAB_GlobleValue",62,"Value") then
			g_showTipsById(325)
			return
		end
		GameUserDefault.setString(g_player.id.."lastCrossingTime",nowTime)

	end
	if self.selectPage == 2  then
		if nowTime - self.lastWordTime < g_tab("TAB_GlobleValue",63,"Value") then
			g_showTipsById(325)
			return
		end
		GameUserDefault.setString(g_player.id.."lastWordTime",nowTime)
	end
	if self.selectPage == 3  then
		if nowTime - self.lastSociatyTime < g_tab("TAB_GlobleValue",64,"Value") then
			g_showTipsById(325)
			return
		end
		GameUserDefault.setString(g_player.id.."lastSociatyTime",nowTime)
	end
	if self.selectPage == 4  then
		if nowTime - self.lastPrivateTime < g_tab("TAB_GlobleValue",64,"Value") then
			g_showTipsById(325)
			return
		end
		GameUserDefault.setString(g_player.id.."lastPrivateTime",nowTime)
	end

	if self.selectPage == 7  then
		if nowTime - self.lastPrivateTime < g_tab("TAB_GlobleValue",64,"Value") then
			g_showTipsById(325)
			return
		end
		GameUserDefault.setString(g_player.id.."lastProvinceTime",nowTime)
	end
	-- if nowTime - self.lastSendTime < g_tab("TAB_GlobleValue",175,"Value") then
	-- 	g_showTipsById(325)
	-- 	return
	-- end

	local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
	reader.channel = self.pageIndex
	reader.playerid = self.chatPlayerId or 0
	if self.TextField_content:getString() == "" then
		g_showTipsById(323)
		return
	end

	if reader.playerid ~= 0 then
		if FriendCache.isInBlackList(reader.playerid) then
			g_showTipsById(1971)
			return
		end
	end
	local newStr = g_checkDesIsOk(self.TextField_content:getString(),true)
	-- local start = 0
	-- while true do
	-- 	local _ = 0
	-- 	_,start = string.find(str,"#%d%d#",start)
	-- 	if not start then
	-- 		break
	-- 	end
	-- 	local imgId = string.sub(str,_+1,start-1)
	-- 	if imgId and tonumber(imgId) then
	-- 		str = string.gsub(str,"#%d%d#","#I(T0 U1)icon/UIChat/chat_img_"..tonumber(imgId)..".png#C(#335778)",1)
	-- 		start = 0
	-- 	end
	-- end
	if self.runsStr then
		reader.context = ""
		reader.param = newStr .. "±"..self.runsStr
	else
		reader.context = newStr	
	end
	local str = reader.context
	local start = 0
	if str then
		while true do
			local _ = 0
			_,start = string.find(str,"#%d+#",start)
			if not start then
				break
			end
			local imgId = string.sub(str,_+1,start-1)
			if tonumber(imgId) > 100 then
				if g_tab('TAB_Item', tonumber(imgId)) then
					if ItemCache.getItemCount(tonumber(imgId)) <= 0 then
						g_showTipsById(4383)
						return
					end
				end
			end
		end
	end

	if self.pageIndex == 5 then
		if g_player.id == self.chatPlayerId then
			g_showTipsById(230)
			return
		end
	end
	if self.selectPage == 6  then
		self.lastProvinceTime = nowTime
	end
	if self.selectPage == 5  then
		self.lastSystemTime = nowTime
	end
	if self.selectPage == 4  then
		self.lastPrivateTime = nowTime
	end
	if self.selectPage == 3  then
		self.lastSociatyTime = nowTime
	end
	if self.selectPage == 2  then
		self.lastWordTime = nowTime
	end
	if self.selectPage == 1  then
		self.lastCrossingTime = nowTime
	end
	-- self.lastSendTime = nowTime
	
	dump(self.runsStr)

	
	reader.appplatform = 1
	if FAXINGNAME == "jxbh" then
	-- if g_player.id == reader.chat.playerid then
			local str = ""
			if self.runsStr then
				str =  newStr .. "@"..self.runsStr
			else
				str = newStr
			end
			g_skyEye_system(1,self.chatPlayerId,self.pageIndex,str,function ()
				NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
		end)
	else
		printLog(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
	end
	self.Image_no_list:hide()
	self.runsStr = nil
	self.TextField_content:setString("")
end

function UIChat:showChatImgs()
	if self.Panel_images:isVisible() then
		 self:changePageType(self.Button_face)
	else
		self:changePageType(self.Button_face)
		self.Panel_images:show()

		local action1 = cc.MoveTo:create(0.2,cc.p(self.Panel_images:getPositionX(),self.Panel_images:getPositionX() + self.Panel_images:getContentSize().height/30))

		local seq = cc.Sequence:create(action1)
		self.Panel_images:runAction(seq)
	end
end

function UIChat:returnFunc()
	self.chatPlayerId = 0
	if self.ListView_private_list:isVisible() then
		for i,v in ipairs(self.ListView_private_list:getItems()) do
			v.Button_del:hide()
		end
		-- self.Button_back:show()
	else
		self.Panel_input:hide()
		self.ListView_private_list:show()
		self.ListView_private:hide()
		-- self.Button_back:show()
		self:drawPrivateList()
	end
end

	-- CHANNEL_WORLD = 1; // 世界频道
	-- CHANNEL_SERVER = 2;// 跨服频道
	-- CHANNEL_FACTION = 3;// 帮会频道
	-- CHANNEL_SYSTEM = 4; // 系统频道
	-- CHANNEL_PRIVATE = 5;// 私聊频道

function UIChat:unsetBright(sender)
	-- for i,v in ipairs(self.Button_changes) do
	-- 	v:setBright(true)
	-- 	v.Text_des:setFontSize(24)
	-- 	self:setBtnState1(v)
	-- end
	-- sender.Text_des:setFontSize(24)
	-- sender:setBright(false)
	-- self:setBtnState2(sender)
end

function UIChat:showCrossing(sender)

	self.pageIndex = 2
	self:unsetBright(sender)
	self.ListView_system:hide()
	self.Panel_private:hide()
	self.ListView_world:hide()
	self.ListView_crossing:show()
	self.ListView_sociaty:hide()
	self.ListView_province:hide()
	self.Image_can_not_say:hide()
	-- self.Button_back:show()
	--self.Panel_guild_notice:hide()
	
	for i,v in ipairs(self.channelId[sender.index]) do
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			self.Image_can_not_say:show()
			return
		end
	end

	self.Panel_input:show()
	ChatCahe.setChatInfoRead(self.pageIndex)
	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- end
	self.Panel_images:hide()

	if g_player.levelid < g_tab("TAB_GlobleValue",10171,"Value") and g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.nodes.Text_can_say:setString(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10171,"Value"),g_tab("TAB_GlobleValue",10170,"Value") ))
		-- return
	end
	if #self.ListView_crossing:getItems() == 0 then
		for i,v in ipairs(ChatCahe.chatAllInfo) do
			if v.channel == 2 then
				local itemNew = self:createChatInfo(v)
				if itemNew then
					self.ListView_crossing:pushBackCustomItem(itemNew)
					self.ListView_crossing:jumpToBottom()
				end
			end
		end
	end

	if #self.ListView_crossing:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
	ChatCahe.setChatInfoRead(self.pageIndex)
end

function UIChat:showWorld(sender)
	self.pageIndex = 1
	self:unsetBright(sender)
	self.ListView_system:hide()
	self.Panel_private:hide()
	self.ListView_world:show()
	self.ListView_crossing:hide()
	self.ListView_sociaty:hide()
	self.ListView_province:hide()
	self.Image_can_not_say:hide()
	-- self.Button_back:show()
	--self.Panel_guild_notice:hide()
	for i,v in ipairs(self.channelId[sender.index]) do
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			self.Image_no_list:show()
			self.Text_no_list_des:setString(string.format(g_getStrById(1889),g_tab("TAB_Chat",v,"Level")))
			self.Text_can_say:setString(string.format(g_getStrById(1890),g_tab("TAB_Chat",v,"Level")))
			self.ListView_world:removeAllItems()
			self.Image_can_not_say:show()
			self.Panel_input:hide()
			return
		end
	end
	self.Panel_input:show()
	if g_player.levelid < g_tab("TAB_GlobleValue",10173,"Value") and g_player.vipLv < g_tab("TAB_GlobleValue",10172,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.nodes.Text_can_say:setString(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10173,"Value"),g_tab("TAB_GlobleValue",10172,"Value") ))
		-- return
	end
	--insertCustomItem 
	local EACH_SHOW = 30
	if #self.ListView_world:getItems() == 0 then
		self.worldTotal = {}
		for i,v in ipairs(ChatCahe.chatAllInfo) do
			if v.channel == 1 or v.channel == 6 then
				v.localread = nil
				table.insert(self.worldTotal, v)
			end
		end
		-- dump(self.worldTotal)
		if #self.worldTotal > EACH_SHOW then
			for i=#self.worldTotal-EACH_SHOW,#self.worldTotal do
				local v = self.worldTotal[i]
				if v.channel == 1 then
					local itemNew = self:createChatInfo(v)
					if itemNew then
						self.ListView_world:pushBackCustomItem(itemNew)
					end
				elseif v.channel == 6 then
					local itemNew = self:createInviteInfo(v)
					if itemNew then
						self.ListView_world:pushBackCustomItem(itemNew)
					end
				end
				v.localread = true
			end
			self.ListView_world:jumpToBottom()
		else
			for i,v in ipairs(self.worldTotal) do
				if v.channel == 1 then
					local itemNew = self:createChatInfo(v)
					if itemNew then
						self.ListView_world:pushBackCustomItem(itemNew)
					end
				elseif v.channel == 6 then
					local itemNew = self:createInviteInfo(v)
					if itemNew then
						self.ListView_world:pushBackCustomItem(itemNew)
					end
				end
				v.localread = true
			end
			self.ListView_world:jumpToBottom()
		end
		ChatCahe.readworldTotal = self.worldTotal
	end

	ChatCahe.setChatInfoRead(self.pageIndex)

	if #self.ListView_world:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end

	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- end
	self.Panel_images:hide()
end

function UIChat:drawWorldFlipTop()
	local localread = {}
	for i,v in ipairs(ChatCahe.readworldTotal) do
		if not v.localread then
			table.insert(localread, v)
		end
	end
	if #localread > 0 then
		local EACH_SHOW = 30
		if #localread > EACH_SHOW then
			local index = 0
			for i=#localread-EACH_SHOW,#localread do
				local v = localread[#localread - index]
				index = index + 1
				if v.channel == 1 then
					local itemNew = self:createChatInfo(v)
					if itemNew then
						self.ListView_world:insertCustomItem(itemNew, 0)
					end
				elseif v.channel == 6 then
					local itemNew = self:createInviteInfo(v)
					if itemNew then
						self.ListView_world:insertCustomItem(itemNew, 0)
					end
				end
				v.localread = true
			end
		else
			for i,j in ipairs(localread) do
				local data = localread[#localread + 1 - i]
				if data.channel == 1 then
					local itemNew = self:createChatInfo(data)
					if itemNew then
						self.ListView_world:insertCustomItem(itemNew, 0)
					end
				elseif data.channel == 6 then
					local itemNew = self:createInviteInfo(data)
					if itemNew then
						self.ListView_world:insertCustomItem(itemNew, 0)
					end
				end
				data.localread = true
			end
		end
	end
end

function UIChat:drawPrivateList()
	dump("私聊")
	if  g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.Text_can_say:setString(string.format(g_getStrById(3205),g_tab("TAB_GlobleValue",10170,"Value")))
	end
	if g_player.lv < g_tab("TAB_Chat",5,"Level") then
		self.Image_no_list:show()
		self.Panel_private:hide()
		self.Text_no_list_des:setString(string.format(g_getStrById(1889),g_tab("TAB_Chat",5,"Level")))
		self.Text_can_say:setString(string.format(g_getStrById(1890),g_tab("TAB_Chat",5,"Level")))
		self.ListView_private:removeAllItems()
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		return
	end
	self.ListView_private_list:removeAllItems()
	-- self.Image_no_list:hide()
	
	if next(ChatCahe.chatPrivateAllInfo) then
		
		-- self.Panel_input:show()
		
		for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
			-- dump(v)
			local Panel_chat_private_item = self.Panel_chat_private_item:clone():show()
			-- local Text_no_readnum = g_seekWidgetByName(Panel_chat_private_item,"Text_no_readnum")
			local Text_chat_form = g_seekWidgetByName(Panel_chat_private_item,"Text_chat_form")
			-- local Text_chat_content = g_seekWidgetByName(Panel_chat_private_item,"Text_chat_content")
			local Button_del = g_seekWidgetByName(Panel_chat_private_item,"Button_del",handler(self,self.deletePrivateChat))
			Button_del.data = v
			Button_del:setZOrder(102)
			local Image_head = g_seekWidgetByName(Panel_chat_private_item,"Image_head")
			local Text_friend_lv = g_seekWidgetByName(Panel_chat_private_item,"Text_friend_lv")
			local Image_mask = g_seekWidgetByName(Panel_chat_private_item,"Image_mask")
			Image_mask:setZOrder(101)
			local Button_add_chat = g_seekWidgetByName(Panel_chat_private_item,"Button_add_chat"):hide()
			Button_del.chatPlayerId = v.chatPlayerId
			Panel_chat_private_item.Button_del = Button_del
			Panel_chat_private_item.chatPlayerId = v.chatPlayerId
			Panel_chat_private_item.data = v
			local num = 0
			local otherName = self.chatPlayerName
			if self.chatPlayerId == v.chatPlayerId then
				Image_mask:hide()
				self.selectItem = Panel_chat_private_item
			end
			local playerlv = 0 
			for k,info in ipairs(v.info) do
				-- dump(info)
				if info.isnew then
					num = num + 1
				end
				if tonumber(info.targerid) ~= tonumber( g_player.id) then
					-- if info.otherPlayName then
						Text_chat_form:setString(info.targername)
					else
						Text_chat_form:setString(info.name)	
				end
				if info.playerid == g_player.id then
					g_setPlayerIcon(self,Image_head,info.targerheadid or 1, info.targerheadframe)
					Text_friend_lv:setString(info.targerlv)
				else
					Text_friend_lv:setString(info.lv)
					g_setPlayerIcon(self,Image_head,info.headid or 1, info.headframe)
				end
				Image_head.playerid = info.targerid
				Text_friend_lv:setZOrder(100)
				playerlv = info.lv
				-- end
			end
	
	
			otherName = otherName or self.chatPlayerName
			local name = v.info[#v.info].name 
			local str = v.info[#v.info].context
			if str then
				str = string.gsub(str,"#335778","")
				str = string.gsub(str,"#C","")
				local len = string.utf8len(str)
				if len > 12 then
					str = SubStringUTF8(str, 3, 12).."..."
				end
			end
			-- Text_no_readnum:setString("["..num.."]")
			
			-- Text_chat_form:setString(otherName)
			self.ListView_private_list:addChild(Panel_chat_private_item)
	
			if g_player.lv < g_tab("TAB_Chat",5,"Level") then
			else
				Panel_chat_private_item:addTouchEventListener(function(sender,_type)
					if _type == TOUCH_EVENT_BEGAN then
						AudioUtils.playButtonEffect()
						sender.isLongTouch = false
						local delay = cc.DelayTime:create(0.4)
						local call = cc.CallFunc:create(function ()
							sender.isLongTouch = true
							Button_del:show()
							-- self.Button_back:hide()
						end)
						local seq = cc.Sequence:create(delay,call)
						sender:runAction(seq)
					elseif _type == TOUCH_EVENT_MOVED then
			
					elseif _type == TOUCH_EVENT_ENDED then
						if sender.isLongTouch then
						else
							if self.selectItem and self.selectItem ~= sender then
	                            g_seekWidgetByName(self.selectItem,"Image_mask"):show()
	                        end
							self.selectItem = sender
							Image_mask:hide()
							sender:stopAllActions()
							self.chatPlayerId = sender.chatPlayerId
							-- dump(self.chatPlayerId)
							-- local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
							-- if g_player.lv + GB_VALUE < playerlv then
							-- 	return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
							-- end
							self:selectPrivatePlayer()


						end
					elseif _type == TOUCH_EVENT_CANCELED then
			
					end
		
				end)
			end
		end
	else
		local Panel_chat_private_item = self.Panel_chat_private_item:clone():show()
		self.ListView_private_list:addChild(Panel_chat_private_item)
		-- local Text_no_readnum = g_seekWidgetByName(Panel_chat_private_item,"Text_no_readnum")
		local Text_chat_form = g_seekWidgetByName(Panel_chat_private_item,"Text_chat_form")
		-- local Text_chat_content = g_seekWidgetByName(Panel_chat_private_item,"Text_chat_content")
		local Button_del = g_seekWidgetByName(Panel_chat_private_item,"Button_del",handler(self,self.deletePrivateChat)):hide()
		local Image_head = g_seekWidgetByName(Panel_chat_private_item,"Image_head")
		local Image_mask = g_seekWidgetByName(Panel_chat_private_item,"Image_mask")
		local Text_friend_lv = g_seekWidgetByName(Panel_chat_private_item,"Text_friend_lv")
		local Button_add_chat = g_seekWidgetByName(Panel_chat_private_item,"Button_add_chat",handler(self,self.openFriend))
		-- if not self.heroData then
			Image_head:hide()
			Text_chat_form:hide()
			Button_del:hide()
			Image_mask:hide()
			Text_friend_lv:hide()
			self.Panel_input:hide()
			self.Image_no_list:show()
			self.ListView_private:removeAllChildren()
			self.ListView_private:hide()
		-- else
		-- 	Text_chat_form:setString(self.heroData.name)
		-- 	g_setPlayerIcon(self,Image_head,self.heroData.configid,self.heroData.headframe)
		-- 	Text_friend_lv:setString(self.heroData.lv)
		-- 	Text_friend_lv:setZOrder(100)
		-- 	Image_mask:hide()
		-- 	Button_del:show()
		-- 	self.Panel_input:show()
		-- 	Button_del.chatPlayerId = self.heroData.id
		-- 	self.chatPlayerId = self.heroData.id
		-- end
	end
	if #self.ListView_private:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
end

function UIChat:openFriend( )
	g_openDlgWithName("UIFriend")
	self:close()
end

function UIChat:selectPrivatePlayer()
	ChatCahe.setInfoRead(self.chatPlayerId)
	-- self.Button_back:hide()
	-- self.ListView_private_list:hide()
	self.ListView_private:show()
	self:drawPrivateInfo()
	-- 
	if  g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
			self.Image_can_not_say:show()
			self.Panel_input:hide()
			self.nodes.Text_can_say:setString(string.format(g_getStrById(3205),g_tab("TAB_GlobleValue",10170,"Value")))
								-- return
							-- end
	else
		if next(ChatCahe.chatPrivateAllInfo) then
			self.Panel_input:show()	
		end
	end
	-- PushManager.checkPushs()
end

function UIChat:showPrivate(sender)
	self.pageIndex = 5
	self:unsetBright(sender)
	self.ListView_system:hide()
	self.Panel_private:show()
	self.ListView_world:hide()
	self.ListView_crossing:hide()
	self.ListView_sociaty:hide()
	self.ListView_province:hide()
	-- self.Button_back:show()
	--self.Panel_guild_notice:hide()
	for i,v in ipairs(self.channelId[sender.index]) do
	
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			self:drawPrivateList()
			-- self.Panel_private:hide()
			-- self.Image_no_list:show()
			-- self.Text_no_list_des:setString(string.format(g_getStrById(1889),g_tab("TAB_Chat",sender.index,"Level")))
			-- self.Text_can_say:setString(string.format(g_getStrById(1890),g_tab("TAB_Chat",sender.index,"Level")))
			-- -- self.ListView_private:removeAllItems()
			-- self.Image_can_not_say:show()
			-- self.Panel_input:hide()
			return
		end
	end
	self.Image_can_not_say:hide()
	self.Panel_input:hide()
	-- dump(ChatCahe.chatPrivateSortInfo)
	
	if self.heroData then
		self.chatPlayerId = self.heroData.id
		self:selectPrivatePlayer()
	elseif next(ChatCahe.chatPrivateSortInfo)  then
		self.chatPlayerId = ChatCahe.chatPrivateSortInfo[1].chatPlayerId
		self:selectPrivatePlayer()
	end

	self:drawPrivateList()

	self.ListView_private_list:show()
	-- self.ListView_private:hide()

	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- end
	self.Panel_images:hide()
	if g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.nodes.Text_can_say:setString(string.format( g_getStrById(3205),g_tab("TAB_GlobleValue",10170,"Value") ))
		-- return
	end
end

function UIChat:drawPrivateInfo()
	local info = ChatCahe.getPrivateInfo(self.chatPlayerId)
	
	self.ListView_private:removeAllItems()
	if not info then
		local name = self.chatPlayerName or ""
		
		return
	end
	
	-- local context = nil
	-- for i,v in ipairs(info) do
	-- 	context = v.context
	-- end
	-- if not context then
	-- 	self.Image_no_list:show()
	-- end
	for i,v in ipairs(info.info) do
		local itemNew = self:createChatInfo(v)
		if itemNew then
			self.ListView_private:pushBackCustomItem(itemNew)

			self.ListView_private:jumpToBottom()
		end
	end

	local name = ""
	for i,v in ipairs(info.info) do
		if v.playerid == g_player.id then
			name = v.otherPlayName
			break
		else 
			name = v.name
			break
		end
	end
	if name == "" then
		name = self.chatPlayerName or ""
	end
	
	self.items = self.ListView_private:getChildren()
	if #self.items == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
	if  g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.Text_can_say:setString(string.format(g_getStrById(3205),g_tab("TAB_GlobleValue",10170,"Value")))
		-- return
	end
end

function UIChat:openPlayerInfo(sender)
	dump(sender.playerid)
	-- if sender.playerid == g_player.id then
	-- 	return
	-- end
	-- if sender.serverid and sender.serverid ~= 0 and sender.serverid ~= g_serverid then
	-- 	local reader = player_pb.MSG_PLAYER_LOOK_REQ()
	-- 	reader.playerid = sender.playerid
	-- 	reader.instance = sender.serverinstance
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
	-- else
	-- 	print("===22222")
	-- 	local reader = player_pb.MSG_PLAYER_LOOK_REQ()
	-- 	reader.playerid = sender.playerid
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
	-- end
	-- Image_head.playerid = v.playerid
	-- Image_head.serverid = v.serverid
	-- Image_head.serverinstance = v.serverinstance
	-- g_openDlgWithName("UIChatAdd",DlgManager._tips,{data = sender.data})
	-- g_player.toWord = true
	if self.selectPage == 1 then
		g_player.toWord = true
	else
		g_player.toWord = false
	end
	g_look_other_player( sender.data)
end

function UIChat:joinGuild(sender)
	if not sender.factionid then
		return
	end
	if sender.factionid == GuildCache.myGuildData.id then
		g_showTipsById(1369)
		return
	end
	if GuildCache.myGuildData.id ~= 0 then
		g_showTipsById(1370)
		return
	end

	if g_server_time < g_player.exit_faction_time + g_tab("TAB_GlobleValue",42,"Value") then
		g_showTipsById(942)
		return
	end


	local reader = faction_pb.MSG_FACTION_REQUEST_REQ()
	reader.factionid = sender.factionid
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REQUEST_REQ,reader)

	if not table.indexof(GuildCache.myRequestId,reader.factionid) then
		table.insert(GuildCache.myRequestId,reader.factionid)
	end	
end

function UIChat:createInviteInfo(v)
	local context = v.context
	local item = nil
	if v.playerid == g_player.id then
		item = self.Panel_invite_info_self:clone():show()
	else
		item = self.Panel_invite_info:clone():show()
	end
	
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Image_head = g_seekWidgetByName(item,"Image_head")
	
	local Text_apply = g_seekWidgetByName(item,"Text_apply")
	local Button_apply = g_seekWidgetByName(item,"Button_apply",handler(self,self.joinGuild))
	Button_apply.factionid = v.factionid
	g_setPlayerIcon(self,Image_head,v.configid, v.headframe)
	Image_head.playerid = v.playerid
	Image_head.data = v
	local layout = ccui.Layout:create()
	layout:setContentSize(Image_head:getContentSize().width,Image_head:getContentSize().height)
	layout:addTo(Image_head)
	UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	layout.playerid = v.playerid
	layout.data = v
	local create_time = os.date("*t",v.create_time)
	local Text_chat_info_time = g_seekWidgetByName(item,"Text_chat_info_time")
	local Text_family_pos = g_seekWidgetByName(item,"Text_family_pos")
	local Text_chat_info_name = g_seekWidgetByName(item,"Text_chat_info_name")
	--local Image_vip = g_seekWidgetByName(item,"Image_vip")
	local BitmapFontLabel_vip = g_seekWidgetByName(item,"BitmapFontLabel_vip")
	local Image_sex = g_seekWidgetByName(item,"Image_sex")
	Image_sex:setLocalZOrder(10)
	dump(v)
	if v.gender then
		Image_sex:loadTexture(self.genderImage[v.gender],1)
	end
	if FAXINGNAME == 'moya' or FAXINGNAME == "moya2" then
		Image_sex:hide()
	end
	local viplv = v.viplv or  0
	if viplv > 0 then
		--Image_vip:show()
		-- BitmapFontLabel_vip:setString(viplv)
		local vip = g_checkShowSvip(viplv,1)

		BitmapFontLabel_vip:setString(vip)
	else
		BitmapFontLabel_vip:setString("V")
	end
	if viplv == 0 then
		BitmapFontLabel_vip:hide()
	end
	Text_family_pos:setString("")
	Text_chat_info_name:setString(g_name_decode(v.name))
	if v.playerid == g_player.id then
		Image_vip:setPositionX(Text_chat_info_name:getPositionX() - Text_chat_info_name:getContentSize().width - BitmapFontLabel_vip:getContentSize().width)
	else
		Image_vip:setPositionX(Text_chat_info_name:getPositionX() + Text_chat_info_name:getContentSize().width )
	end	
	local timeStr = string.format("[%02d-%02d %02d:%02d]",create_time.month,create_time.day,create_time.hour,create_time.min)
	Text_chat_info_time:setString(timeStr)

	local calWidth = 0

	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(346,calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width+20,Text_chat_info_content:getContentSize().height + 20))

	if v.playerid == g_player.id then
		Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX() + 20)
		-- Image_head:setScaleX(-0.9)
		-- Image_head:setScale(0.9)
		-- Image_head:setTouchEnabled(false)
	end

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end

	return item
end

function UIChat:openShare(sender)
	local data = sender.data
	-- if data._type == 1 then
		-- g_openDlgWithName("UIPlayerSpriteInfo",nil,{data.heroInfo,data.items,1})
	-- end
	dump(sender.heroData)
	-- if sender.AdvAchievementId then
	-- 	g_openDlgWithName("UITipsDaily",DlgManager._tips,{data = sender.data,configid =sender.AdvAchievementId })
	-- 	return 
	-- end
	dump(sender.serverid)
	dump(g_player.instance)
	if sender._type ~= 3 then

	end
	if sender._type == 3 then
		-- local battle = string.split(sender.battleid)
		-- if #battle == 1 then
		-- 	if  sender.serverid == g_player.instance then
		-- 		g_fightVideo(sender.battleid)
		-- 	else
		-- 		local reader = zone_pb.MSG_ZONE_BATTLE_PLAY_BACK_REQ()
		-- 		dump(battle[1])
		-- 		reader.battleid = tonumber(battle[1])
		-- 		NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_BATTLE_PLAY_BACK_REQ,reader)		
		-- 	end
			
		-- else
			dump(sender.heroData.data.instance)
				local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
				reader.instance = sender.heroData.data.instance or g_player.instance
				reader.battleid = tonumber(sender.battleid)
				NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)	
			-- local reader = zone_pb.MSG_ZONE_BATTLE_PLAY_BACK_REQ()
			-- reader.battleid = tonumber(battle[1])
			-- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_BATTLE_PLAY_BACK_REQ,reader)	
		-- end
		
	elseif sender._type == 6 then
		g_openDlgWithName('UIMyHeroSkinMax', DlgManager._border, {Max = true, skinid = sender.skinid,heroid = g_tab("TAB_Skin", sender.skinid, 'HeroId')})
	elseif sender._type == 9 then
		g_openDlgWithName('UISupremeFightLevel', DlgManager._border, {data = sender.zhanji })
	else
		if sender.heroData then
			if sender.heroData.data.context then
				g_openDlgWithName('UIGuildCopies', DlgManager._ui)
				self:close()
			else
				dump(sender.heroData.totem)
				g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = sender.heroData.data,totem = sender.heroData.data.totem})
			end
			return 
		end
		-- if sender.runeData then
		-- 	return 
		-- end
		if data.ButtonType == 1 then
			data.configid = tonumber(sender.configid)
			g_openDlgWithName("UITipsEquip",DlgManager._border,data)
		elseif 	data.ButtonType == 4 then
			local dataStr 
			if sender.context == "" then
				dataStr = string.split(sender.param,"±")
			else
				dataStr = string.split(sender.context,"±")
			end
			dump(dataStr)
			if #dataStr == 1 then
				data.configid = tonumber(sender.configid)
				g_openDlgWithName("UITipsItem",DlgManager._border,data)
			elseif #dataStr == 2 then
				local data = nil


				if sender.platform == 2 then
					data = json.decode(dataStr[2])
				elseif sender.platform == 1 then
					if loadstring("return " .. dataStr[2] )  then
						data = strToTable(dataStr[2])
					else
						data = json.decode(dataStr[2])
					end
				else
					if loadstring("return " .. dataStr[2] )  then
						data = strToTable(dataStr[2])
					else
						data = json.decode(dataStr[2])
					end
				end
				data.configid = tonumber(sender.configid)
				local dataItem = g_tab("TAB_Item",data.configid)
			
				dump(dataItem)
				data = {Sequence = dataItem.Sequence,score = data.score, configid = data.configid,Quality = dataItem.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = data.count,data = data}
					
				g_openDlgWithName("UITipsRunes",DlgManager._border,data)
			end
		else
			-- local dataStr = string.split(sender.context,"±")
			-- dump(dataStr)
			-- if #dataStr == 1 then
				data.configid = tonumber(sender.configid)
				g_openDlgWithName("UITipsItem",DlgManager._border,data)
			-- elseif #dataStr == 2 then
			-- 	local data = strToTable(dataStr[2])
			-- 	data.configid = tonumber(sender.configid)
			-- 	local dataItem = g_tab("TAB_Item",data.configid)
			
			-- 	dump(dataItem)
			-- 	data = {Sequence = dataItem.Sequence,score = data.score, configid = data.configid,Quality = dataItem.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = data.count,data = data}
					
			-- 	g_openDlgWithName("UITipsRunes",DlgManager._border,data)
			-- end
			
		end
	end
	
	
end

function UIChat:getlineResult(battleid)
	for i,v in pairs(VideoCache.info) do
		if battleid == v.battleid then
			return v.result
		end
	end
end

function UIChat:createShareInfo(v,configid)
	local itemData
	local battleid = 0
	local data
	local shareName
	local skinid = 0
	local str
	local dataStr
	local zhanji
	if configid then
		 itemData = g_tab('TAB_Item', tonumber(configid))
		 
		 if v.platform == 2 then
				data = json.decode(v.param)
		elseif v.platform == 1 then
			if loadstring("return " .. v.param )  then
				data = strToTable(v.param)
			else
				data = json.decode(v.param)
			end
		else
			data = strToTable(v.param)
		end
		 shareName = itemData.s_Name
		 str = string.format(g_getStrById(1032),"#C(#335778)"..v.name,"#C(#"..g_tab("TAB_Color",itemData.Quality + 1,"s_Color")..")"..shareName)
	else

        dataStr = self:spileAdd(v.param)
		if #dataStr == 2 then
			if v.platform == 2 then
				data = json.decode(dataStr[2])
			elseif v.platform == 1 then
				if loadstring("return " .. dataStr[2] )  then
					data = strToTable(dataStr[2])
				else
					data = json.decode(dataStr[2])
				end
			else
				data = strToTable(dataStr[2])
			end
		else
			 if v.platform == 2 then
				data = json.decode(v.param)
			elseif v.platform == 1 then
				if loadstring("return " .. v.param ) then
					data = strToTable(v.param)
				else
					data = json.decode(v.param)
				end
			else
				data = strToTable(v.param)
			end

		end
		if #dataStr == 2 then
			itemData = g_tab('TAB_Item', tonumber(data.configid))
			shareName = itemData.s_Name
			configid = data.configid
			str = string.format(g_getStrById(1032),"#C(#335778)"..v.name,"#C(#"..g_tab("TAB_Color",itemData.Quality + 1,"s_Color")..")"..shareName)
		elseif data.data and  data.data.configid ~= nil then
			itemData = g_tab("TAB_Item",data.data.configid)
			shareName = g_tab("TAB_Hero",data.data.configid,"s_Name")
			str = string.format(g_getStrById(1032),"#C(#335778)"..v.name,"#C(#"..g_tab("TAB_Color",itemData.Quality + 1,"s_Color")..")"..shareName)	
		elseif 	 data._type == 3 then
			battleid = data.data.battleid
			if data.data.server_type == 1 then
				local winName = data.data.def_name
				if data.data.result == 0 then
					winName = data.data.atk_name
				end
				str = string.format(g_getStrById(1295), data.sharename or data.data.def_name, data.data.def_name,data.data.atk_name,winName)
			elseif data.data.server_type == 2 then
				str = data.data.str
			end
		
		elseif 	data._type == 6 then
			skinid = data.data.skinid
			str = string.format(g_getStrById(1985), g_tab('TAB_Skin', data.data.skinid, 's_Name'))	
		elseif 	data._type == 9 then
			zhanji = data.data
			str = string.format(g_getStrById(3026))	
		else
			str = data.data.context
			if string.find(str,":") and tonumber(string.split(str,":")[1]) then
				local info = string.split(str,":")
				str = string.format(g_getStrById(tonumber(info[1])),info[2])
			end
		end
	end
	
	local item = nil
	-- dump(v.playerid,g_player.id)
	if v.playerid == g_player.id then
		item = self.Panel_share_info_self:clone():show()
	else
		item = self.Panel_share_info:clone():show()
	end
	local context = str
	-- dump()
	
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg",handler(self,self.openShare))
	local Image_head = g_seekWidgetByName(item,"Image_head")
	g_setPlayerIcon(self,Image_head,v.configid, v.headframe)
	Image_head.playerid = v.playerid
	Image_head.data = v
	
	local layout = ccui.Layout:create()
	layout:setContentSize(Image_head:getContentSize().width,Image_head:getContentSize().height)
	UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	layout:addTo(Image_head)
	layout.playerid = v.playerid
	layout.data = v
	local create_time = os.date("*t",v.create_time)
	local Text_chat_info_time = g_seekWidgetByName(item,"Text_chat_info_time")
	local Text_chat_info_name = g_seekWidgetByName(item,"Text_chat_info_name")
	local Text_look = g_seekWidgetByName(item,"Text_look",handler(self,self.openShare))
	local Text_look_0 = g_seekWidgetByName(item,"Text_look_0")
	local BitmapFontLabel_vip = g_seekWidgetByName(item,"BitmapFontLabel_vip")
	if itemData ~= nil then
		Text_look_0:setColor(g_getColor(itemData.Quality+1))
	end
	--local Image_vip = g_seekWidgetByName(item,"Image_vip")
	local Image_sex = g_seekWidgetByName(item,"Image_sex")
	Image_sex:setLocalZOrder(10)
	-- dump(v)
	if v.gender then
		Image_sex:loadTexture(self.genderImage[v.gender],1)
	end
	local viplv = v.viplv or  0
	if viplv > 0 then
		--Image_vip:show()
		-- BitmapFontLabel_vip:setString(viplv)
		local vip = g_checkShowSvip(viplv,1)
		BitmapFontLabel_vip:setString(vip)
	else
		BitmapFontLabel_vip:setString("V")
	end
	if viplv == 0 then
		BitmapFontLabel_vip:hide()
	end
	-- Text_look.data = itemData
	-- Text_look.configid = configid
	if string.find(str,"|") then
		local strtab = string.split(str,"|")
		if tonumber(strtab[2]) then
			Image_bg.AdvAchievementId = strtab[2]
			Text_look.AdvAchievementId = strtab[2]
		end
	end
	if data then
		Image_bg._type = data._type
	end
	
	Image_bg.data = itemData
	Image_bg.battleid = battleid
	Image_bg.skinid = skinid
	Image_bg.context = v.context
	Image_bg.param = v.param
	Image_bg.zhanji = zhanji
	-- if itemData.ButtonType == 5 then
	-- 	-- body
	-- end
	Image_bg.serverid = v.serverinstance
	if dataStr and #dataStr == 2 then
		Image_bg.runeData = data
	else
		Image_bg.heroData = data
	end
	Image_bg.configid = configid
	Text_chat_info_name:setString( g_name_decode(v.name))
	if v.channel == 7 then
		local city = ""
		city = LocalData.areaData[v.province][v.city].s_CityName
		Text_chat_info_name:setString(g_name_decode(v.name).."("..city..")")
	elseif v.channel == 2 then
		Text_chat_info_name:setString(g_name_decode(v.name).."【"..v.servername.."】")
	end
	if v.playerid == g_player.id then
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() - Text_chat_info_name:getContentSize().width - BitmapFontLabel_vip:getContentSize().width)
	else
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() + Text_chat_info_name:getContentSize().width +10)
	end	
	local timeStr = string.format("[%02d-%02d %02d:%02d]",create_time.month,create_time.day,create_time.hour,create_time.min)
	Text_chat_info_time:setString("["..create_time.month.."-"..create_time.day .. " " .. create_time.hour..":".. create_time.min .."]")
	Text_chat_info_time:setString(timeStr)

	local calWidth = 0
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(346,calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg:setContentSize(cc.size(width + 20,Text_chat_info_content:getContentSize().height + 20))

	-- if v.playerid == g_player.id then
	-- 	Text_chat_info_content:setPositionX(Text_chat_info_content)
	-- else
		
	-- end

	if v.playerid == g_player.id then
		Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX())
		-- Image_head:setScaleX(-0.9)
		-- Image_head:setScale(0.9)
		-- Image_head:setTouchEnabled(false)
	end

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)
	
	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end	
	return item
end

function UIChat:gotoAdventure(sender)
	if not g_checkFuncOpen(33) then
		return
	end
	if g_isInFighting then
		g_showTipsById(1210)
		return
	end
	local id = sender.id 

	local reader = adventure_pb.MSG_ADVENTURE_INFO_REQ()
	reader.adventureid = id
	NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_INFO_REQ, reader)
	
	-- self:closeUI()
end

function UIChat:createAdvenInviteInfo(v)
	local info = nil
	if v.platform == 2 then
			info = json.decode(v.param)
	elseif v.platform == 1 then
		if loadstring("return " .. v.param )  then
			info = strToTable(v.param)
		else
			info = json.decode(v.param)
		end
	else
		info = strToTable(v.param)
	end
	local context = info.data.context
	local id = info.data.id

	local item = nil
	if v.playerid == g_player.id then
		item = self.Panel_invite_info_self:clone():show()
	else
		item = self.Panel_invite_info:clone():show()
	end
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Image_head = g_seekWidgetByName(item,"Image_head")
	local Text_apply = g_seekWidgetByName(item,"Text_apply"):setString(g_getStrById(915))
	local Button_apply = g_seekWidgetByName(item,"Button_apply",handler(self,self.gotoAdventure))
	Button_apply.id = id

	Image_head.playerid = v.playerid
	Image_head.data = v
	local layout = ccui.Layout:create()
	layout:setContentSize(Image_head:getContentSize().width,Image_head:getContentSize().height)
	UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	layout:addTo(Image_head)
	layout.playerid = v.playerid
	layout.data = v
	g_setPlayerIcon(self,Image_head,v.configid, v.headframe)
	local create_time = os.date("*t",v.create_time)
	local Text_chat_info_time = g_seekWidgetByName(item,"Text_chat_info_time")
	local Text_family_pos = g_seekWidgetByName(item,"Text_family_pos")
	local Text_chat_info_name = g_seekWidgetByName(item,"Text_chat_info_name")
	
	Text_family_pos:setString("")
	Text_chat_info_name:setString(g_name_decode(v.name))
	local timeStr = string.format("[%02d-%02d %02d:%02d]",create_time.month,create_time.day,create_time.hour,create_time.min)
	Text_chat_info_time:setString(timeStr)

	local calWidth = 0
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(346,calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width+20,Text_chat_info_content:getContentSize().height + 20))

	if v.playerid == g_player.id then
		Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX() + 20)
		-- Image_head:setScaleX(-0.9)
		-- Image_head:setScale(0.9)
		-- Image_head:setTouchEnabled(false)
	end

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end

	return item
end

function UIChat:createGuildInviteInfo(v)
	local info = nil
	if v.platform and v.platform == 2 then
		info = json.decode(v.param)
	elseif v.platform and v.platform == 1 then
		if loadstring("return " .. v.param )  then
			info = strToTable(v.param)
		else
			info = json.decode(v.param)
		end
	else
		info = strToTable(v.param)
	end
	
	local context = info.context
	local id = info.id

	local item = nil
	if v.playerid == g_player.id then
		item = self.Panel_chat_info_self:clone():show()
	else
		item = self.Panel_chat_info:clone():show()
	end
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Image_head = g_seekWidgetByName(item,"Image_head")
	Image_head.playerid = v.playerid
	Image_head.data = v
	local layout = ccui.Layout:create()
	layout:setContentSize(Image_head:getContentSize().width,Image_head:getContentSize().height)
	UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	layout:addTo(Image_head)
	layout.playerid = v.playerid
	layout.data = v
	g_setPlayerIcon(self,Image_head,v.configid, v.headframe)
	local create_time = os.date("*t",v.create_time)
	local Text_chat_info_time = g_seekWidgetByName(item,"Text_chat_info_time")
	local Text_family_pos = g_seekWidgetByName(item,"Text_family_pos")
	local Text_chat_info_name = g_seekWidgetByName(item,"Text_chat_info_name")
	--local Image_vip = g_seekWidgetByName(item,"Image_vip"):hide()
	local BitmapFontLabel_vip = g_seekWidgetByName(item,"BitmapFontLabel_vip")
	local Image_sex = g_seekWidgetByName(item,"Image_sex")
	Image_sex:setLocalZOrder(10)
	-- dump(v)
	if v.gender then
		Image_sex:loadTexture(self.genderImage[v.gender],1)
	end
	local viplv = v.viplv or  0
	if viplv > 0 then
		--Image_vip:show()
		local vip = g_checkShowSvip(viplv,1)
		BitmapFontLabel_vip:setString(vip)
	else
		BitmapFontLabel_vip:setString("V")
	end
	if viplv == 0 then
		BitmapFontLabel_vip:hide()
	end
	Text_family_pos:setString("")
	Text_chat_info_name:setString(v.name)
	if v.playerid == g_player.id then
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() - Text_chat_info_name:getContentSize().width- BitmapFontLabel_vip:getContentSize().width)
	else
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() + Text_chat_info_name:getContentSize().width + 10 )
	end	
	local timeStr = string.format("[%02d-%02d %02d:%02d]",create_time.month,create_time.day,create_time.hour,create_time.min)
	Text_chat_info_time:setString(timeStr)

	local calWidth = 0
	local str = ''
	if loadstring("return " .. context )  then
		context = strToTable(context)
	elseif tonumber( string.split(context,"$")[1]) and string.find(context,"$") then
		local txt = string.split(context,"$")
		str = string.format(g_getStrById(tonumber(txt[1])),txt[2],txt[3],txt[4],txt[5])
		
		context = "#C(#5F4A2F)" .. str
	end
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(360, calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg.data = info
	self:addTouchEventListenerWithType(Image_bg, handler(self, self.enterGuild))
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width + 20,Text_chat_info_content:getContentSize().height + 20))

	-- if v.playerid == g_player.id then
	-- 	print("+++++++++++++++++++++++++++++")
	-- 	Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX() + 20)
	-- 	Image_head:setScaleX(-0.9)
	-- 	-- Image_head:setScale(0.9)
	-- 	-- Image_head:setTouchEnabled(false)
	-- end

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end

	return item
end

function UIChat:enterGuild(sender)
	if GuildCache.myGuildData.id and GuildCache.myGuildData.id > 0 then
		return g_showTipsById(2190)
	end
	g_openDlgWithName('UIGuildCreate', DlgManager._ui)
	self:delayFunc(function ()
		self:close()
	end)
end


function UIChat:spileAdd(sender)
		if string.find(sender,"±{") then 
            sender = string.gsub(sender,"±{","$龍爹${")
		end 
		return string.split(sender,"$龍爹$")
end

function UIChat:createChatInfo(v)
	-- dump(v)
	local context = v.context
	if context == "" and v.param and v.param ~= "" then
	
		local dataStr = self:spileAdd(v.param)
		local info
		if #dataStr == 2 then
			if v.platform and v.platform == 2 then
				info = json.decode(dataStr[2])
			elseif v.platform and v.platform == 1 then
				if loadstring("return " .. dataStr[2] )  then
					info = strToTable(dataStr[2])
				else
					dataStr[2] =string.gsub(dataStr[2],"\r","")
					info = json.decode(dataStr[2])
				end
			else
				info = strToTable(dataStr[2])
			end
		else
			if v.platform and v.platform == 2 then
				info = json.decode(v.param)
			elseif v.platform and v.platform == 1 then
				if loadstring("return " .. v.param ) then
					info = strToTable(v.param)
				else
					v.param =string.gsub(v.param,"\r","")
					-- if string.find(v.param,"@") then
					-- 	info = json.decode(string.split(v.param,"@")[2])
					-- else
					info = json.decode(v.param)
				-- end
				end
			else
				info = strToTable(v.param)
			end
		end
		if type(info) == "table" then
			if info._type == 1 or info._type == 3 or info._type == 6 or info._type == 9 or #dataStr == 2 then
				return self:createShareInfo(v)
			elseif info._type == 2 then
				return self:createAdvenInviteInfo(v)
			elseif info._type == 4 then
				return self:createGuildInviteInfo(v)
			end
		end
		return nil
	end
	local item = nil
	
	if v.playerid == g_player.id then
		item = self.Panel_chat_info_self:clone():show()
	else
		item = self.Panel_chat_info:clone():show()
	end

	local start = 0
	local str = context
	local haveImg = false
	if g_is_ios_check then
	else
		if str then
			while true do
				local _ = 0
				_,start = string.find(str,"#%d+#",start)
				if not start then
					break
				end
				local imgId = string.sub(str,_+1,start-1)
				
				-- if #imgId >7 then
				-- 	return 
				-- end
				local imgPath
				if tonumber(imgId) > 100 then
					-- imgPath  = g_getdecode("res/icon/Item/item_"..g_tab('TAB_Item', tonumber(imgId), 'Icon')..".png")
					if g_tab('TAB_Item', tonumber(imgId)) then
						return self:createShareInfo(v,imgId)
					end
				else
					imgPath =  g_getdecode("res/icon/UIChat/chat_img_"..tonumber(imgId)..".png")
					
				end
				if imgPath and g_isFileExist(imgPath) then
					if imgId and tonumber(imgId) then
						str = string.gsub(str,"#%d+#","#I(T0 U1)"..imgPath.."#C(#335778)",1)
						start = 0
						haveImg = true
						str = "#I(T0 U1)".. imgPath .. "#C(#335778)"
					end
				end
				
			end
		end
		
	end
	--成就分享 带成就id过来  这里通过制定的格式分开的 判断是否符合成就分享
	local strtab = nil
	if v.channel ~= 5 then
		if string.find(str,"|") then
			strtab = string.split(str,"|")
			if tonumber(strtab[2]) then
				context = strtab[1]
				
			end
		else
			context = str
		end
	else
		context = str	
	end
	if context then
		context = string.gsub(context,"@","")
		-- context = string.gsub(context,"#","")
		context = string.gsub(context,"￥","")
		context = string.gsub(context,"%%","")
		context = string.gsub(context,"&","")
		context = string.gsub(context,"\"","”")
	end
	-- dump(context)
	-- context = "#C(#5F4A2F)大佬们有哪个ssr**?怪厉害的"
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	if strtab and tonumber(strtab[2])  then
		UIBase:addTouchEventListenerWithType(item,function()
			g_openDlgWithName("UITipsDaily",DlgManager._border,{data = v,configid =strtab[2] })
		end)
	end
	local Image_head = g_seekWidgetByName(item,"Image_head")
	if v.headid then
		g_setPlayerIcon(self,Image_head,v.headid, v.headframe)
	end
	Image_head.playerid = v.playerid
	Image_head.serverid = v.serverid
	Image_head.serverinstance = v.serverinstance
	-- dump(v)
	Image_head.data = v
	local layout = ccui.Layout:create()
	layout:setContentSize(Image_head:getContentSize().width,Image_head:getContentSize().height)
	UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	layout:addTo(Image_head)
	layout.playerid = v.playerid
	layout.data = v
	layout.serverid = v.serverid
	layout.serverinstance = v.serverinstance
	local create_time = os.date("*t",v.create_time)
	local Text_chat_info_time = g_seekWidgetByName(item,"Text_chat_info_time")
	local Text_family_pos = g_seekWidgetByName(item,"Text_family_pos")
	local Text_chat_info_name = g_seekWidgetByName(item,"Text_chat_info_name")
	--local Image_vip = g_seekWidgetByName(item,"Image_vip")
	local BitmapFontLabel_vip = g_seekWidgetByName(item,"BitmapFontLabel_vip")
	local Image_sex = g_seekWidgetByName(item,"Image_sex")
	Image_sex:setLocalZOrder(10)
	if v.gender then
		Image_sex:loadTexture(self.genderImage[v.gender],1)
	end
	
	local viplv = v.viplv or  0
	if viplv > 0 then
		--Image_vip:show()
		-- BitmapFontLabel_vip:setString(viplv)
		local vip = g_checkShowSvip(viplv,1)
		BitmapFontLabel_vip:setString(vip)
	else
		BitmapFontLabel_vip:setString("V")
	end
	if viplv == 0 then
		BitmapFontLabel_vip:hide()
	end
	Text_family_pos:setString("")
	Text_chat_info_name:setString(g_name_decode(v.name))
	
	if v.channel == 2 then
		Text_chat_info_name:setString(g_name_decode(v.name).."【"..v.servername.."】")
	end
	
	if v.channel == 7 then
		local city = ""
		city = LocalData.areaData[v.province][v.city].s_CityName
		if v.playerid == g_player.id then
			Text_chat_info_name:setString(city.."   "..v.name)
		else
			Text_chat_info_name:setString(g_name_decode(v.name).."("..city..")")
		end
	end
	if v.playerid == g_player.id then
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() - Text_chat_info_name:getContentSize().width - BitmapFontLabel_vip:getContentSize().width )
	else
		BitmapFontLabel_vip:setPositionX(Text_chat_info_name:getPositionX() + Text_chat_info_name:getContentSize().width +10)
	end	
	local timeStr = string.format("[%02d-%02d %02d:%02d]",create_time.month,create_time.day,create_time.hour,create_time.min)
	-- Text_chat_info_time:setString("["..create_time.month.."-"..create_time.day .. " " .. create_time.hour..":".. create_time.min .."]")
	Text_chat_info_time:setString(timeStr)

	local calWidth = 0
	if context then
		context = "#C(#5F4A2F)" .. context
		Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
		local width = math.min(346,calWidth + 20)
		Text_chat_info_content:setContentSize(width,0)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()
		Image_bg:setContentSize(cc.size(calWidth + 20,math.max(Text_chat_info_content:getContentSize().height + 20,50)))
	end
	

	if haveImg then
		Image_bg:hide()
	end
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width + 20,Text_chat_info_content:getContentSize().height + 20))

	if v.playerid == g_player.id then
		-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX() + 10)
		-- Image_head:setScaleX(-0.9)


		local textw = Text_chat_info_content:getContentSize().width
		local Image_bgw = Image_bg:getContentSize().width
		Text_chat_info_content:setPositionX(Image_bg:getPositionX()  - (Image_bgw - textw)/2 )


	else


		local textw = Text_chat_info_content:getContentSize().width
		local Image_bgw = Image_bg:getContentSize().width
		Text_chat_info_content:setPositionX((Image_bgw - textw)/2 + Image_bg:getPositionX())

	end

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	--
	local texth = Text_chat_info_content:getContentSize().height
	local Image_bgH = Image_bg:getContentSize().height
	Text_chat_info_content:setPositionY((Image_bgH - texth)/2+ texth + Image_bg:getPositionY() - Image_bgH)
	--
	item:setContentSize(item:getContentSize().width,math.max(item:getContentSize().height + addHeight,50))

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end
	if context then
		return item
	end
	
end

function UIChat:deletePrivateChat(sender)
	-- dump(sender.chatPlayerId)
	g_openDlgWithName("UISureAgain",DlgManager._border):setData(g_getStrById(329),function ()
		local reader = chat_pb.MSG_CHAT_DELETE_REQ()
		reader.playerid = sender.chatPlayerId
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_DELETE_REQ,reader)
		self.chatPlayerId = sender.chatPlayerId
	end,nil,1)
	
end

function UIChat:showSociaty(sender)
	
	self.pageIndex = 3
	self:unsetBright(sender)
	self.ListView_system:hide()
	self.Panel_private:hide()
	self.ListView_world:hide()
	self.ListView_crossing:hide()
	self.ListView_sociaty:show()
	self.ListView_province:hide()
	--self.Panel_guild_notice:show()
	-- self.Button_back:show()
	for i,v in ipairs(self.channelId[sender.index]) do
	
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			
			return
		end
	end
	self.Panel_input:show()
	self.Image_can_not_say:hide()
	if g_player.levelid < g_tab("TAB_GlobleValue",10173,"Value") and g_player.vipLv < g_tab("TAB_GlobleValue",10172,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		self.nodes.Text_can_say:setString(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10173,"Value"),g_tab("TAB_GlobleValue",10172,"Value") ))
		-- return
	end
	-- GuildCache.myGuildData.log
	local newDatas = {}
	-- for k,v in pairs(GuildCache.myGuildData.log) do
	-- 	if v.type == 1 then  
	-- 		v.showType = 2
	-- 		table.insert(newDatas, v)
	-- 	end
	-- end
	for i,v in ipairs(ChatCahe.chatAllInfo) do
		if v.channel == 3 then
			v.showType = 1
			table.insert(newDatas, v)
		end
	end

	for i,v in ipairs(GuildCache.redPackData) do
		v.showType = 3
		table.insert(newDatas, v)
	end

	table.sort( newDatas,function (a,b)
		return a.create_time < b.create_time
	end)

	if #self.ListView_sociaty:getItems() == 0 then
		for i,v in ipairs(newDatas) do
			if v.showType == 1 then
				local itemNew = self:createChatInfo(v)
				if itemNew then
					self.ListView_sociaty:pushBackCustomItem(itemNew)
					self.ListView_sociaty:jumpToBottom()
				end
			elseif v.showType == 2 then
				local item = self:createGuildLog(v)
				self.ListView_sociaty:pushBackCustomItem(item)
				self.ListView_sociaty:jumpToBottom()
			elseif v.showType == 3 then
				local item = self:createGuildPack(v)
				self.ListView_sociaty:pushBackCustomItem(item)
				self.ListView_sociaty:jumpToBottom()
			end
		end
	end
	self.Panel_images:hide()

	if #self.ListView_sociaty:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
end

function UIChat:getRechargeDataByType(_type)
	for i,v in ipairs(RechargeCache.getGuildRedPack()) do
		if v.rechargetype == _type then
			return v.title
		end
	end
end

function UIChat:createGuildPack(v)
	local packName = self:getRechargeDataByType(g_tab("TAB_GuildRedEnvelope",v.configid,"TypeId"))
	local context = "#C(#335778)" ..string.format(g_getStrById(1114),v.playername,packName)
	local item = self.Panel_guild_pack:clone()
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Text_goto_red_pack = g_seekWidgetByName(item,"Text_goto_red_pack")
	local Text_goto_red_line = g_seekWidgetByName(item,"Text_goto_red_line")
	local create_time = os.date("*t",v.create_time)
	local calWidth = 0
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(400,calWidth + 60)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width+120,Text_chat_info_content:getContentSize().height + 20))
	Text_goto_red_pack:setPositionX(Image_bg:getContentSize().width - 70)
	Text_goto_red_line:setPositionX(Image_bg:getContentSize().width - 70)

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end

	UIBase:addTouchEventListenerWithType(g_seekWidgetByName(item,"Text_goto_red_pack"),handler(self,self.gotoRedPack))
	return item
end

function UIChat:gotoRedPack()
	self:close()
	g_openDlgWithName("UIGuildRed"):selectRob()
end

function UIChat:createGuildLog(v)
	local context = "#C(#335778)" ..v.log
	local item = self.Panel_guild_log:clone()
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")

	local create_time = os.date("*t",v.create_time)
	


	local calWidth = 0
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(460,calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	Image_bg:setContentSize(cc.size(Text_chat_info_content:getContentSize().width+20,Text_chat_info_content:getContentSize().height + 20))

	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)

	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end


	return item
end

function UIChat:showSystem(sender)
	self.pageIndex = 4
	self:unsetBright(sender)
	self.ListView_system:show()
	self.Panel_private:hide()
	self.ListView_world:hide()
	self.ListView_crossing:hide()
	self.ListView_sociaty:hide()
	self.ListView_province:hide()
	--self.Panel_guild_notice:hide()
	for i,v in ipairs(self.channelId[sender.index]) do
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			self.Image_can_not_say:show()
			return
		end
	end
	self.Image_can_not_say:show()

	-- self.Button_back:show()
	self.Panel_input:hide()

	if #self.ListView_system:getItems() == 0 then
		PlayerCache.consolePushInfoNoRemove = PlayerCache.consolePushInfoNoRemove or {}
		for i,v in ipairs(PlayerCache.consolePushInfoNoRemove) do
			local data = {
				id = v.id ,
				starttime = v.starttime,
				expiretime = v.expiretime,
				interval = v.interval,
				context = v.content
			}
			local itemNew = self:createSysTemInfo(data)
			self.ListView_system:pushBackCustomItem(itemNew)
			self.ListView_system:jumpToBottom()
		end

		for i,v in ipairs(ChatCahe.chatAllInfo) do
			if v.channel == 4 then
				local itemNew = self:createSysTemInfo(v)
				self.ListView_system:pushBackCustomItem(itemNew)
				self.ListView_system:jumpToBottom()
			end
		end
	end
	ChatCahe.setChatInfoRead(self.pageIndex)
	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- end

	if #self.ListView_system:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end

	self.Panel_images:hide()
end

function UIChat:showProvince( sender )
	
	self.pageIndex = 7
	self:unsetBright(sender)
	self.ListView_system:hide()
	self.Panel_private:hide()
	self.ListView_world:hide()
	self.ListView_crossing:hide()
	self.ListView_sociaty:hide()
	self.ListView_province:show()
	for i,v in ipairs(self.channelId[sender.index]) do
		if g_player.lv < g_tab("TAB_Chat",v,"Level") then
			self.Image_no_list:show()
			self.Text_no_list_des:setString(string.format(g_getStrById(1889),g_tab("TAB_Chat",v,"Level")))
			self.Text_can_say:setString(string.format(g_getStrById(1890),g_tab("TAB_Chat",v,"Level")))
			self.ListView_province:removeAllItems()
			self.Image_can_not_say:show()
			self.Panel_input:hide()
			return
		end
	end
	self.Image_can_not_say:hide()
	-- self.Button_back:show()
	--self.Panel_guild_notice:hide()
	self.Panel_input:show()
	ChatCahe.setChatInfoRead(self.pageIndex)
	-- if GuildCache.myGuildData.id == 0 then
	-- 	-- g_gray(self.Button_sociaty)
	-- end
	self.Panel_images:hide()

	if g_player.levelid < g_tab("TAB_GlobleValue",10171,"Value") and g_player.vipLv < g_tab("TAB_GlobleValue",10170,"Value") then
		self.Image_can_not_say:show()
		self.Panel_input:hide()
		
		self.nodes.Text_can_say:setString(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10171,"Value"),g_tab("TAB_GlobleValue",10170,"Value") ))
		-- return
	end
	if #self.ListView_province:getItems() == 0 then
		for i,v in ipairs(ChatCahe.chatAllInfo) do
			if v.channel == 7 and v.province == g_player.province then
			dump(v)
				local itemNew = self:createChatInfo(v)
				if itemNew then
					self.ListView_province:pushBackCustomItem(itemNew)
					self.ListView_province:jumpToBottom()
				end
			end
		end
	end

	if #self.ListView_province:getItems() == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
	ChatCahe.setChatInfoRead(self.pageIndex)
end

function UIChat:createSysTemInfo(v)
	local context = v.context
	local item = self.Panel_system_info:clone():show()
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Text_chat_info_content = g_seekWidgetByName(item,"Text_chat_info_content")
	
	local calWidth = 0
	dump(v)
	if v.textCOnfigid and v.textCOnfigid ~= 0 then
		local str = g_tab("TAB_WorldBulletin",v.textCOnfigid,"s_PublicNotice")
		local text = string.split(v.context,"=")
		local strs = string.split(str,"%s")
		local s = ""
		dump(strs)
		dump(text)
		for i,p in ipairs(text) do
			p = g_name_decode(p)
			if (v.textCOnfigid == 1 or v.textCOnfigid == 2 or v.textCOnfigid == 8 or v.textCOnfigid == 9 or v.textCOnfigid == 11) and i == #text and tonumber(p) then
				if v.textCOnfigid == 1 or v.textCOnfigid == 2 then
					local heroData = g_tab("TAB_Item",tonumber(p))
					s = s..strs[i]..g_tab("TAB_Color",heroData.Quality+1,"s_Color")..strs[i+1]..heroData.s_Name
				elseif v.textCOnfigid == 8 or v.textCOnfigid == 9 then
					s = s..strs[i]..g_tab('TAB_RoleTitle', tonumber(p), 's_Name')..strs[i+1]
				elseif v.textCOnfigid == 11 then
					s = s..strs[i]..g_tab('TAB_NationalArena', tonumber(p), 's_Name')..strs[i+1]
				end
			else
				s = s..strs[i]..p
				if i == #text then
					s = s..strs[i+1]
				end
			end
			
		end
		print(s)
		context = "#C(#604C31)"..s
		context = string.gsub(context,"\\n","\n")
		context = string.gsub(context,"ffffff","474746")
	else
		context = "#C(#604C31)" .. context
		context = string.gsub(context,"\\n","\n")
		context = string.gsub(context,"ffffff","474746")
	end	
	
	Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat_info_content,context)
	local width = math.min(460,calWidth + 20)

	Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
	Text_chat_info_content:formatText()
	
	local addHeight = Text_chat_info_content:getContentSize().height + 20 - 37

	item:setContentSize(item:getContentSize().width,item:getContentSize().height + addHeight)
	Image_bg:setContentSize(calWidth + 110,Text_chat_info_content:getContentSize().height + 20)
	for i,v in ipairs(item:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end

	return item
end

function UIChat:addChat(chat)
	if chat.channel == 5 then
		self:drawPrivateList()
		if chat.toplayerid == g_player.id then
			if self.selectItem and chat.playerid == self.selectItem.data.chatPlayerId   then
				local itemNew = self:createChatInfo(chat)
				if itemNew then
					self.ListView_private:pushBackCustomItem(itemNew)
					self.ListView_private:jumpToBottom()
				end
			end
		else
			if self.selectItem and chat.targerid == self.selectItem.data.chatPlayerId   then
				local itemNew = self:createChatInfo(chat)
				if itemNew then
					self.ListView_private:pushBackCustomItem(itemNew)
					self.ListView_private:jumpToBottom()
					-- self:drawPrivateList()
				end
			end
		end
		
		if #self.ListView_private:getItems() == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end
	elseif chat.channel == 1 then
		if #self.ListView_world:getItems() >= 0 then
			local itemNew = self:createChatInfo(chat)
			if itemNew then
				self.ListView_world:pushBackCustomItem(itemNew)
				self.ListView_world:jumpToBottom()
			end
		end
	elseif chat.channel == 2 then
		-- dump(chat)
		if #self.ListView_crossing:getItems() >= 0 then
			if self.ListView_crossing:getInnerContainer():getPositionY() < 0 and self.selectPage == 1 then
				table.insert(self.crossmsg, chat)
			else
				local itemNew = self:createChatInfo(chat)
				if itemNew then
					self.ListView_crossing:pushBackCustomItem(itemNew)
					self.ListView_crossing:jumpToBottom()
				end
			end
		end
	elseif chat.channel == 4 then
		if #self.ListView_system:getItems() >= 0 then
			local itemNew = self:createSysTemInfo(chat)
			if itemNew then
				self.ListView_system:pushBackCustomItem(itemNew)
				self.ListView_system:jumpToBottom()
			end
		end
	elseif chat.channel == 6 then
		if #self.ListView_world:getItems() >= 0 then
			local itemNew = self:createInviteInfo(chat)
			if itemNew then
				self.ListView_world:pushBackCustomItem(itemNew)
				self.ListView_world:jumpToBottom()
			end
		end
	elseif chat.channel == 3 then
		if #self.ListView_sociaty:getItems() >= 0 then
			local itemNew = self:createChatInfo(chat)
			if itemNew then
				self.ListView_sociaty:pushBackCustomItem(itemNew)
				self.ListView_sociaty:jumpToBottom()
			end
		end
	elseif chat.channel == 7 then
		if #self.ListView_province:getItems() >= 0 then
			local itemNew = self:createChatInfo(chat)
			if itemNew then
				self.ListView_province:pushBackCustomItem(itemNew)
				self.ListView_province:jumpToBottom()
			end
		end
	end
	if chat.channel ~= 5 and self.pageIndex ~= 5 then
		ChatCahe.setChatInfoRead(self.pageIndex)
	end

	if self.pageIndex == 5 and chat.channel == 5 and self.Panel_private:isVisible() then
		if not self.chatPlayerId or self.chatPlayerId == 0 then
		else
			if self.chatPlayerId == chat.chatPlayerId then
				ChatCahe.setInfoRead(chat.chatPlayerId)
			end
		end
	end
	for i,v in ipairs(self.channelId[self.selectPage]) do
		ChatCahe.chatUnreadNum[v] = {}
	end
	self:showReddot()
end

function UIChat:closeUI()
	g_main_chat:show()
	self:close()
end

function UIChat:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHAT_CHANNEL_RESP then
		if reader.returncode ~= 0 then
			return
		end
		
		local chat = {}
		chat.playerid	= reader.chat.playerid	
		if FriendCache.isInBlackList(chat.playerid) then
			return
		end	
				
		chat.configid	= reader.chat.configid
		chat.name		= reader.chat.name	
		chat.headframe  = reader.chat.headframe	
		chat.lv			= reader.chat.lv			
		chat.channel 	= reader.chat.channel 
		chat.context	= reader.chat.context
		chat.create_time= reader.chat.create_time
		chat.toplayerid = reader.playerid
		chat.otherName  = reader.name
		chat.param = reader.chat.param
		chat.serverid = reader.chat.serverid
		chat.servername = reader.chat.servername
		chat.serverinstance = reader.chat.serverinstance

		chat.headid	= reader.chat.headid
		chat.province       = reader.chat.province
		chat.city       	= reader.chat.city 
		chat.viplv			= reader.chat.viplv
		chat.headframe = reader.chat.headframe
		chat.targerid = reader.chat.targerid
		chat.targerlv = reader.chat.targerlv
		chat.targername = reader.chat.targername
		chat.targerconfigid = reader.chat.targerconfigid
		chat.targerheadid = reader.chat.targerheadid
		chat.targerheadframe = reader.chat.targerheadframe
		chat.platform = reader.chat.platform
		chat.textCOnfigid = reader.chat.chatconfigid
		self:addChat(chat)
		self.runsStr = nil
		
	elseif msgId == msg_pb.MSGID_CHAT_INIT_RESP then
		if reader.returncode == 0 then
			-- printLog(reader)
		end
	elseif msgId == msg_pb.MSGID_CHAT_DELETE_RESP then
		if reader.returncode == 0 then
			ChatCahe.removePrivatePlayerInfo(self.chatPlayerId)
			self.selectItem = nil
			-- self.chatPlayerId = nil
			for i,v in pairs(ChatCahe.chatPrivateAllInfo) do
				self.chatPlayerId = i
			end
			dump(self.chatPlayerId)
			self:drawPrivateList()
			self:selectPrivatePlayer()
		end
	end
end

function UIChat:onExit()
	ChatCahe.saveLocalChatInfo()
end
return UIChat