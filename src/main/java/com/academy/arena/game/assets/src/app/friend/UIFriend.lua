local UIFriend = class("UIFriend",UIBase)

function UIFriend:onInit()
	self.csbPath = "res/ccs/UIFriend.csb"
	self:createNode()
	self.selectPage =  1
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.isDelete = false
	self.btnsName = {
		
	}
	self.panelName = {
		
	}
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LIST_REQ)
	self.giftData = {}
	for i=1,4 do
        local btn = g_seekWidgetByName(self._root,"Button_myfriend_"..i,handler(self,self.changeType),nil,1.0)
        btn.index = i
		table.insert( self.btnsName, btn)
		
		local panel = g_seekWidgetByName(self._root,"Panel_myfriend_"..i)
		panel.index = i
		table.insert( self.panelName, panel)
    end

	for i,v in ipairs(self.btnsName) do
		g_seekWidgetByName(v,"Text_btn")
	end

	self.isFirstIn = true
	
	
	self.Panel_friend_show = g_seekWidgetByName(self._root,"Panel_friend_show")
	
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Image_no_list:hide()
	self.Text_no_list_des = g_seekWidgetByName(self._root,"Text_no_list_des")

	self.myFriendPanel = self.panelName[1]
	self.ListView_myfriend = g_seekWidgetByName(self.myFriendPanel,"ListView_myfriend")
	self.Button_friend_delete = g_seekWidgetByName(self.myFriendPanel,"Button_friend_delete",handler(self,self.delete))
	self.Button_friend_add = g_seekWidgetByName(self.myFriendPanel,"Button_friend_add",handler(self,self.addFriend))
	self.Button_giveaway = g_seekWidgetByName(self.myFriendPanel,"Button_giveaway",handler(self,self.gievGift))
	self.Text_friend_num = g_seekWidgetByName(self.myFriendPanel,"Text_friend_num")
	self.Text_cost_coin = g_seekWidgetByName(self.myFriendPanel,"Text_cost_coin")
	self.giftPanel = self.panelName[2]
	self.ListView_gift = g_seekWidgetByName(self.giftPanel,"ListView_gift")
	self.Button_getaway = g_seekWidgetByName(self.giftPanel,"Button_getaway",handler(self,self.onekeyGive))
	self.Text_gift_num = g_seekWidgetByName(self.giftPanel,"Text_gift_num")
	self.Text_friendly_coin = g_seekWidgetByName(self.giftPanel,"Text_friendly_coin")

	self.applyFriend = self.panelName[3]
	self.ListView_apply = g_seekWidgetByName(self.applyFriend,"ListView_apply")
	self.Text_apply_num = g_seekWidgetByName(self.applyFriend,"Text_apply_num")

	self.blackFriend = self.panelName[4]
	self.ListView_blacklist = g_seekWidgetByName(self.blackFriend,"ListView_blacklist")
	self.Text_blacklist_num = g_seekWidgetByName(self.blackFriend,"Text_blacklist_num")

	self.listView = {
		self.ListView_myfriend,
		self.ListView_gift,
		self.ListView_apply,
		self.ListView_blacklist
	}

	self.Button_clickaccept = g_seekWidgetByName(self._root,"Button_clickaccept",handler(self,self.clickaccept))
	self.Button_clickaccept.index = 1
	self.Button_clickrejection = g_seekWidgetByName(self._root,"Button_clickrejection",handler(self,self.clickaccept))
	self.Button_clickrejection.index = 0
	self:addReddot(self.__cname, self.nodes.Button_myfriend_2, -10, -6, FriendCache.reddotGiftNum, 5)
	self:addReddot(self.__cname, self.nodes.Button_myfriend_3, -10, -6, FriendCache.reddotApplyNum, 5)
	self:showReddot()
end
 
function UIFriend:delete()
	self.isDelete = not self.isDelete
	if self.isDelete then
		g_seekWidgetByName(self._root,"Text_friend_delete"):setString(g_getStrById(287))
	else
		g_seekWidgetByName(self._root,"Text_friend_delete"):setString(g_getStrById(284))
	end
	self:setData(self.listView[1])
end

function UIFriend:updatePageBtns()
	for i,v in ipairs(self.btnsName) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIFriend:addFriend()
	g_openDlgWithName("UIFriendFind")
end
function UIFriend:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end

    self.isFirstIn = false
	self.selectPage = sender.index 
	
    for i,v in ipairs(self.panelName) do
        v:hide() 
	end
	g_seekWidgetByName(self._root,"Text_friend_delete"):setString(g_getStrById(284))
    self.panelName[sender.index]:show()
	self.isDelete = false	
	self:updatePageBtns()
	self:setData(self.listView[sender.index])
end

function UIFriend:setData(listView)
	for i,v in ipairs(self.listView) do
		v:stopAllActions()
		v:removeAllChildren()
	end
	local data = {}
	if self.selectPage == 1 then
		data = FriendCache.myFriendData
		self.Text_friend_num:setString(g_getStrById(286)..#data.."/"..g_tab("TAB_GlobleValue",116,"Value"))
		self.Text_cost_coin:setString(ItemCache.getItemCount(8027))
	elseif	self.selectPage == 2 then
		data = FriendCache.giftFriend
		self.Text_gift_num:setString(g_getStrById(290)..#data)
		self.Text_friendly_coin:setString(ItemCache.getItemCount(8027))
		local reddot, presentnum = FriendCache.reddotGiftNum()
		if reddot then
			self:addReddot(self.__cname, self.Button_getaway, -5, -5, nil, 1, nil, nil, 'noinsert')
		else
			self:remReddot(self.Button_getaway)
		end
	elseif self.selectPage == 3 then
		data = FriendCache.myApplyList
		if #data == 0 then
			-- g_gray(self.Button_clickrejection)
			-- g_gray(self.Button_clickaccept)
			self.Button_clickrejection:setBright(false)
			self.Button_clickaccept:setBright(false)
		else
			-- g_disGray(self.Button_clickrejection)
			-- g_disGray(self.Button_clickaccept)	
			self.Button_clickrejection:setBright(true)
			self.Button_clickaccept:setBright(true)
		end
		self.Text_apply_num:setString(g_getStrById(292)..#data.."/"..g_tab("TAB_GlobleValue",118,"Value"))
	elseif self.selectPage == 4 then
		data = FriendCache.myBlackList
		dump(data)
		self.Text_blacklist_num:setString(g_getStrById(293)..#data.."/"..g_tab("TAB_GlobleValue",117,"Value"))		
	end
	local txt = {}
	if not data or #data == 0 then
		self.Image_no_list:show()
		self.Text_no_list_des:setString(g_getStrById(293+self.selectPage))
	else
		self.Image_no_list:hide()
	end
	local first = {}
	local second = {}

	for i,v in ipairs(data) do
		if v.offtime == 0 then
			table.insert(first,v)
		end
	end

	for i,v in ipairs(data) do
		if v.offtime ~= 0 then
			table.insert(second,v)
		end
	end

	table.sort( second, function (a,b)
		return a.offtime > b.offtime
	end )
	
	local newDatas = {}
	for i,v in ipairs(first) do
		table.insert(newDatas,v)
	end

	for i,v in ipairs(second) do
		table.insert(newDatas,v)
	end
	if self.isDelete then
		newDatas = {}
		table.sort( second, function (a,b)
			return a.offtime < b.offtime
		end )
		for i,v in ipairs(second) do
			table.insert(newDatas,v)
		end
		for i,v in ipairs(first) do
			table.insert(newDatas,v)
		end
		-- table.sort( newDatas, function (a,b)
		-- 	return a.offtime > b.offtime
		-- end )

	end
	-- for i,v in ipairs(newDatas) do
	-- 	local item = self.Panel_friend_show:clone()
	-- 	item.data = v
	-- 	self:setItem(item)
	-- 	listView:pushBackCustomItem(item)
	-- end
	
	local args = {
	    parentUI = self, -- 父节点
	    listView = listView, -- 列表
	    num = 1, --每行多少列
	    datas = newDatas, --所有数据
	    item = self.Panel_friend_show, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #newDatas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

end

function UIFriend:setItem(node)
	local data = node.data
	local Image_head = g_seekWidgetByName(node,"Image_head")
	local Text_level = g_seekWidgetByName(node,"Text_level")
	local Text_name = g_seekWidgetByName(node,"Text_name")
	local Text_power = g_seekWidgetByName(node,"Text_power")
	local Text_time = g_seekWidgetByName(node,"Text_time")
	self:setTimeString(Text_time,data.offtime)
	-- if data.serverId == 0 then
		Text_name:setString(data.name)
	-- else
		-- Text_name:setString("【"..data.serverId.."】"..data.name)
	-- end
	Text_level:setString(data.lv)
	Text_power:setString(data.power)
	g_setPlayerIcon(self,Image_head,data.configid,data.headframe,nil,data.lv)

	local Button_refuse_apply = g_seekWidgetByName(node,"Button_refuse_apply",handler(self,self.refuseFriend))
	Button_refuse_apply.data = data
	Button_refuse_apply:hide()
	local Button_accept_apply = g_seekWidgetByName(node,"Button_accept_apply",handler(self,self.agreeFriendApply))
	Button_accept_apply.data = data
	Button_accept_apply:hide()
	local Button_heart = g_seekWidgetByName(node,"Button_heart",handler(self,self.heart))
	Button_heart.data = data
	Button_heart:hide()
	local Button_friendly = g_seekWidgetByName(node,"Button_friendly",handler(self,self.friendly))
	Button_friendly.data = data
	Button_friendly:hide()
	local Button_private = g_seekWidgetByName(node,"Button_private",handler(self,self.private))
	Button_private.data = data
	Button_private:hide()
	local Button_favor = g_seekWidgetByName(node,"Button_favor",handler(self,self.friendly))
	Button_favor.data = data
	Button_favor:hide()
	local Button_delete = g_seekWidgetByName(node,"Button_delete",handler(self,self.deleteFriend))
	Button_delete.data = data
	Button_delete:hide()
	local Button_remove = g_seekWidgetByName(node,"Button_remove",handler(self,self.deleteFriend))
	Button_remove.data = data
	Button_remove:hide()
	if data.present == 1 then
		Button_heart:setBright(false)
		-- Button_heart:setEnabled(false)
		-- g_gray(Button_heart)
		-- Button_friendly:setBright(false)
		-- Button_friendly:setEnabled(false)
		g_gray(Button_friendly)
		-- Button_favor:setBright(false)
		-- Button_favor:setEnabled(false)
		g_gray(Button_favor)
		
	end
	if self.selectPage == 1 then
		if self.isDelete then
			Button_delete:show()
		else
			Button_friendly:show()
			Button_private:show()
				
		end
		
	elseif self.selectPage == 2 then
		Button_heart:show()
		Button_favor:show()
		if FriendCache.getpresentnum >=g_tab("TAB_Gift",2,"u_Reward")[1][1]+g_tab("TAB_Gift",2,"u_Reward")[2][1] then
			g_gray(Button_heart)
		end
	elseif self.selectPage == 3 then
		Button_refuse_apply:show()
		Button_accept_apply:show()
		self:addReddot(self.__cname, Button_accept_apply, -5, -5, nil, 1, nil, nil, 'noinsert')
	elseif self.selectPage == 4 then
		Button_remove:show()
	end
	UIBase:addTouchEventListenerWithType(Image_head,function()
		-- g_openDlgWithName("UIChatAdd")
		-- g_openDlgWithName("UIChatAdd",DlgManager._tips,{playerid = data.playerid,serverid = data.serverid,serverinstance = data.serverinstance})
		-- self:openPlayerInfo(data)
		g_look_other_player(data)
		-- g_showFloatText(g_getStrById(161))
	end,nil,0.9)
end

function UIFriend:private(sender)
	local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
	if g_player.lv + GB_VALUE < sender.data.lv then
		return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
	end
	local chat = {}
	dump(sender.data)
	chat.chat = {}
	chat.chat.playerid = sender.data.id	
	chat.chatPlayerId = sender.data.id
	chat.chat.headid = sender.data.configid
	chat.chat.headframe = sender.data.headframe
	chat.chat.name	= sender.data.name
	chat.chat.lv = sender.data.lv				
	chat.chat.channel  = 5
	chat.chat.context = nil
	chat.chat.create_time = os.time()
	chat.chat.targerid =  sender.data.id
	chat.chat.toplayerid = sender.data.id 
	chat.name = sender.data.name
	chat.playerid = sender.data.id
	chat.chat.targername = sender.data.name
	chat.chat.param = sender.data.param 
	chat.chat.targerid =  sender.data.id
	chat.chat.targerlv =  sender.data.lv
	dump(sender.data.lv)
	ChatCahe.addPrivateChatInfo(chat)
	
	g_openDlgWithName("UIChat",nil,{index = 4,id = sender.data})
	self:close()
end

function UIFriend:onExit()
	if not g_manager:find("UIMainHomeChat") then
		g_openDlgWithName("UIMainHomeChat")
	else
		g_manager:find("UIMainHomeChat"):show()
	end
	g_closeWeekGuide()
end

function UIFriend:setTimeString(label,off_time)
	label:setColor(cc.c3b(191,191,191))
	local nowTime = g_server_time
	local passSecond = nowTime - off_time
	-- g_gray(label.Image_dian)
	if off_time == 0 then
		label:setColor(cc.c3b(20,203,93))
		label:setString(g_getStrById(278)) -- "在线")
		-- g_disGray(label.Image_dian)
	elseif passSecond < 5*60 then
		label:setString(g_getStrById(319)) -- "刚刚"
	elseif passSecond < 60*60 then
		local min = math.floor(passSecond/60)
		label:setString(min .. g_getStrById(320)) -- 分钟前
	elseif passSecond < 60*60*24 then
		local hour = math.floor(passSecond/3600)
		label:setString(hour .. g_getStrById(279)) -- 小时前
	elseif passSecond < 60*60*24*3 then
		local day = math.floor(passSecond/(3600*24))
		label:setString(day .. g_getStrById(280)) -- 天前
	elseif passSecond >= 60*60*24*3 then
		local date = os.date("*t",off_time)
		label:setString(date.year.."-"..date.month.."-"..date.day)
	end
	return label
end

function UIFriend:toFindFriend( ... )
	self:changePages(self.btnPages[2])
end

function UIFriend:openPlayerInfo(sender)
	-- local reader = player_pb.MSG_PLAYER_LOOK_REQ()
	-- reader.playerid = sender.id
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)

end


function UIFriend:changeFindFriendList()
	if not self.canUpdate then
		return
	end
	self.lastTime = os.time()
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_RECOMMEND_REQ)
end

function UIFriend:clickaccept(sender)
	if #FriendCache.myApplyList == 0 then
		g_showTipsById(2017)
		return 
	end
	local reader = nfriend_pb.MSG_NFRIEND_AUTODO_APPLY_REQ()
	reader.agree = sender.index
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_AUTODO_APPLY_REQ,reader)
end


function UIFriend:agreeFriendApply(sender)
	-- local maxAppNum = g_tab("TAB_GlobleValue",118,"Value")
	-- if g_player.friend_apply_count > maxAppNum then
	-- 	return 
	-- end	
	local reader = nfriend_pb.MSG_NFRIEND_DO_APPLY_REQ()
	reader.playerid = sender.data.id
	reader.agree = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_DO_APPLY_REQ,reader)
end

function UIFriend:refuseFriend(sender)
	local reader = nfriend_pb.MSG_NFRIEND_DO_APPLY_REQ()
	reader.playerid = sender.data.id
	reader.agree = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_DO_APPLY_REQ,reader)
	-- g_showTipsById(2016)
end

function UIFriend:friendly(sender)
	
	if FriendCache.presentnum >= 10 then
		g_showTipsById(1691)
		return 
	end
	-- sender:setBright(false)
	g_gray(sender)
	sender.data.present = 1
	local reader = nfriend_pb.MSG_NFRIEND_PRESENT_REQ()
	reader.friendid:append(sender.data.id)
	table.insert( self.giftData	,sender.data.id )
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_PRESENT_REQ,reader)
end

function UIFriend:heart(sender)
	if FriendCache.getpresentnum >= g_tab("TAB_Gift",2,"u_Reward")[1][1]+g_tab("TAB_Gift",2,"u_Reward")[2][1] then
		g_showTipsById(1692)
		return 
	end
	g_gray(sender)
	sender:setEnabled(false)
	local reader = nfriend_pb.MSG_NFRIEND_GETPRESENT_REQ()
	reader.friendid:append(sender.data.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_GETPRESENT_REQ,reader)
end

function UIFriend:onekeyGive()
	if #FriendCache.giftFriend == 0 then
		g_showTipsById(306)
		return 
	end
	local isCan = true
	local reader = nfriend_pb.MSG_NFRIEND_GETPRESENT_REQ()
	for i,v in ipairs(FriendCache.giftFriend) do
		reader.friendid:append( v.id)
		table.insert( self.giftData	,v.id )
		if FriendCache.getpresentnum + #self.giftData >= g_tab("TAB_Gift",2,"u_Reward")[1][1]+g_tab("TAB_Gift",2,"u_Reward")[2][1] then
			g_showTipsById(1692)
			isCan = false
			break 
		end
	end
	if not isCan then
		return 
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_GETPRESENT_REQ,reader)
end

function UIFriend:deleteFriend(sender)
	-- dump(sender.data)
	if self.selectPage == 4 then
		local reader = nfriend_pb.MSG_NFRIEND_REMOVE_REQ()
		reader.playerid = sender.data.id
		reader.ftype = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_REMOVE_REQ,reader)
	else
		if g_is_ios_check then
			local reader = nfriend_pb.MSG_NFRIEND_REMOVE_REQ()
			reader.playerid = sender.data.id
			reader.ftype = 0
			self.remedPlayerid = sender.data.id
			NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_REMOVE_REQ,reader)
		else
			g_openDlgWithName("UISureAgain"):setData(g_getStrById(304),function ()
				local reader = nfriend_pb.MSG_NFRIEND_REMOVE_REQ()
				reader.playerid = sender.data.id
				reader.ftype = 0
				self.remedPlayerid = sender.data.id
				NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_REMOVE_REQ,reader)
			end,nil,1)
		end
	end
	
end

function UIFriend:gievGift()
	if FriendCache.presentnum >= 10 then
		g_showTipsById(1691)
		return 
	end
	local data = {}
	local reader = nfriend_pb.MSG_NFRIEND_PRESENT_REQ()
	local frient = table.clone(FriendCache.myFriendData)
	for i,v in ipairs(frient) do
		if g_server_time - v.offtime < 60*60*24 or v.offtime == 0 then	
			v.sortIndex = 2
		elseif g_server_time - v.offtime < 60*60*24*3 then	
			v.sortIndex = 3
		else
			v.sortIndex = 4		
		end
	end
	table.sort( frient, function ( a,b )
		if a.sortIndex ~= b.sortIndex then
			return a.sortIndex <b.sortIndex
		end
		if a.power ~= b.power then
			return a.power >b.power
		end
	end )
	for i,v in ipairs(frient) do
		if v.present ~= 1 then
			reader.friendid:append( v.id)
			table.insert( data, v.id )
			table.insert( self.giftData	,v.id )
			if #self.giftData + FriendCache.presentnum >= 10 then
				break 
			end
		end
		
	end
	if #data == 0 then
		g_showTipsById(1992)
		return 
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_PRESENT_REQ,reader)

end

function UIFriend:allAgree()
	for i,v in ipairs(FriendCache.myApplyList) do
		local reader = nfriend_pb.MSG_NFRIEND_DO_APPLY_REQ()
		reader.playerid = v.id
		reader.agree = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_DO_APPLY_REQ,reader)
	end
end

function UIFriend:deAgree()
	for i,v in ipairs(FriendCache.myApplyList) do
		local reader = nfriend_pb.MSG_NFRIEND_DO_APPLY_REQ()
		reader.playerid = v.id
		reader.agree = 0
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_DO_APPLY_REQ,reader)
	end
end

function UIFriend:drawData()
	local maxFriendNum = g_tab("TAB_GlobleValue",116,"Value") --+ PlayerCache.getMedalVipCount(2)
	self.Text_partner_num:setString(#FriendCache.myFriendData.."/"..maxFriendNum)

	local maxAppNum = g_tab("TAB_GlobleValue",118,"Value")
	print("-------g_player.friend_apply_count-",g_player.friend_apply_count)
	self.Text_limit_num:setString(g_player.friend_apply_count.."/"..maxAppNum)
	if g_player.friend_apply_count >= maxAppNum then
		self.Text_limit_num:setColor(cc.c3b(255,0,0))
	else
		self.Text_limit_num:setColor(cc.c3b(57,206,57))
	end

	self.Text_pending_num:setString(#FriendCache.myApplyList)

	local maxBlack = g_tab("TAB_GlobleValue",117,"Value")
	self.Text_blacklist_num:setString(#FriendCache.myBlackList.."/"..maxBlack)
end


function UIFriend:updateCells()
	for i,v in ipairs(self.cells) do
		self:createItem(v)
	end
end



--		data.id = v.id
-- 		data.lv = v.lv
-- 		data.name = v.name
-- 		data.configid = v.configid
-- 		data.power = v.power
-- 		data.offtime = v.offtime
-- 		data.ftype = v.ftype  --1,好友 2,黑名单 3,申请


function UIFriend:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_NFRIEND_APPLY_RESP then
		if reader.returncode == 0 then
			-- g_showTipsById(808)
			table.insert(FriendCache.myApplyedList,self.myApplyListLastId)
			self:setData(self.listView[self.selectPage])
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_AUTODO_APPLY_RESP then
		if reader.returncode == 0 then
			if reader.agree == 1 then
				g_showTipsById(2019)
			else
				g_showTipsById(2018)
			end
			self:remReddot(self.nodes.Button_myfriend_3)
			self:addReddot(self.__cname, self.nodes.Button_myfriend_3, -10, -6, FriendCache.reddotApplyNum, 5)
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_FIND_PLAYER_RESP then
		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_LIST_RESP then
		-- printLog(reader)
		self:changeType({index = self.selectPage})

		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_RECOMMEND_RESP then
		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_DO_APPLY_RESP then
		-- NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LIST_REQ)
		self:setData(self.listView[self.selectPage])
		if reader.returncode == 0 then
			if reader.agree == 1 then
				g_showTipsById(2015)
			else
				g_showTipsById(2016)
			end
			self:remReddot(self.nodes.Button_myfriend_3)
			self:addReddot(self.__cname, self.nodes.Button_myfriend_3, -10, -6, FriendCache.reddotApplyNum, 5)
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_REMOVE_BLACK_RESP then
		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_REMOVE_RESP then
		if self.remedPlayerid then
			ChatCahe.removePrivatePlayerInfo(self.remedPlayerid)
			self.remedPlayerid = nil
		end
		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_DELETE_RESP then
		self:setData(self.listView[self.selectPage])
		if #FriendCache.myFriendData == 0 then
			self.isDelete = not self.isDelete
			
			g_seekWidgetByName(self._root,"Text_friend_delete"):setString(g_getStrById(284))
		end
	elseif msgId == msg_pb.MSGID_NFRIEND_UPDATE_RESP then
		self:setData(self.listView[self.selectPage])
	elseif msgId == msg_pb.MSGID_NFRIEND_PRESENT_RESP then
		if reader.returncode == 0 then
			-- local award = {}
			-- local str = string.format( g_getStrById(1569),v.configid,v.count )
				-- g_showListTips(str,2)
				-- printLog(reader)

			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid = v.configid
				data.count = v.count
				-- table.insert( award,data )
				local name = ""
				for i,v in ipairs(FriendCache.myFriendData) do
					if v.id == reader.friendid then
						name = v.name
						break
					end
				end
				local str = string.format( g_getStrById(1570),name,v.configid,v.count )
				g_showListTips(str,2)
				g_showTipsById(815)

			end
			for i,v in ipairs(FriendCache.myFriendData) do
				for k,p in ipairs(reader.friendid) do
					if v.id == p then
						local a = p
						print(a)
						v.present = 1
					end
				end
			end
			for i,v in ipairs(FriendCache.giftFriend) do
				for k,p in ipairs(reader.friendid) do
					if v.id == p then
						local a = p
						v.present = 1
					end
				end
			end
			-- g_openDlgWithName("UIReward",nil,award)
			self:upDateFriend()
		end
		
	elseif msgId == msg_pb.MSGID_NFRIEND_GETPRESENT_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(FriendCache.giftFriend) do
				if v.id == reader.friendid then
					v.present = 1
					break
				end
			end
			g_showTipsById(814)
			self:setData(self.listView[self.selectPage])
			-- self:showReddot()
			local award = {}
			printLog(reader)
			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid = v.configid
				data.count = v.count
				table.insert( award,data )
				
			end
			if award[2] then
				local str = string.format( g_getStrById(1569),award[1].configid,award[1].count,award[2].configid,award[2].count )
            	g_showListTips(str,2)
			else
				local str = string.format( g_getStrById(2232),award[1].configid,award[1].count )
            	g_showListTips(str,2)	
			end
			
			-- dump(award)
			-- g_openDlgWithName("UIReward",nil,award)
		end
	end
end

function UIFriend:upDateFriend()
	for i,v in ipairs(FriendCache.myFriendData) do
		for k,p in ipairs(self.giftData) do
			if v.id == p then
			v.present = 1
			end
		end
	end
	self:setData(self.listView[self.selectPage])
end

return UIFriend