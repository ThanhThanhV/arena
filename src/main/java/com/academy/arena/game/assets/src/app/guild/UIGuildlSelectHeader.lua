local UIGuildlSelectHeader = class("UIGuildlSelectHeader",UIBase)

function UIGuildlSelectHeader:onInit()
	self.csbPath = "res/ccs/UIGuildlSelectHeader.csb"
	self:createNode()
	self.openType = self._args[1] --1 退出2 禅让

	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))


	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_des")
	self.ListView_man = g_seekWidgetByName(self._root,"ListView_man")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item"):hide()
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_func = g_seekWidgetByName(self._root,"Text_func")
	self.Button_func = g_seekWidgetByName(self._root,"Button_func",handler(self,self.sure))

	
	if self.openType == 1 then
		self.Text_func:setString(g_getStrById(417))
		self.Text_title:setString(g_getStrById(396))
	else 
		self.Text_func:setString(g_getStrById(418))
		self.Text_title:setString(g_getStrById(415))
	end
	self.selectPlayerId = 0
	self:drawMember()
end

function UIGuildlSelectHeader:drawMember()
	local members = {}
	for i,v in ipairs(GuildCache.myGuildData.member) do
		if v.playerid ~= g_player.id then
			table.insert(members,v)
		end
	end
	
	table.sort( members, function (a,b)
		return a.enliven > b.enliven
	end )

	self.items = {}
	for i,v in ipairs(members) do
		local Panel_item = self.Panel_item:clone():show()
		Panel_item.Image_bg_up = g_seekWidgetByName(Panel_item,"Image_bg_up")
		Panel_item.Text_name = g_seekWidgetByName(Panel_item,"Text_name")
		Panel_item.Text_lv = g_seekWidgetByName(Panel_item,"Text_lv")
		Panel_item.Text_pos_name = g_seekWidgetByName(Panel_item,"Text_pos_name")
		Panel_item.Text_active = g_seekWidgetByName(Panel_item,"Text_active")
		Panel_item.Image_selected = g_seekWidgetByName(Panel_item,"Image_selected"):hide()
		Panel_item.Text_name:setString(v.name)
		Panel_item.Text_lv:setString(v.lv)
		Panel_item.Text_pos_name:setString(g_tab("TAB_GuildAuthority",v.authority,"s_AuthName"))
		Panel_item.Text_active:setString(g_getStrById(395)..v.enliven)	
		Panel_item.Image_head = g_seekWidgetByName(Panel_item,"Image_head")	
		Panel_item.Text_leaveTime = g_seekWidgetByName(Panel_item,"Text_leaveTime")	
		g_setPlayerIcon(self,Panel_item.Image_head,v.configid,v.headframe)
		self.ListView_man:addChild(Panel_item)
		self:drawTime(Panel_item.Text_leaveTime,v.off_time)
		Panel_item.Text_rank_num = g_seekWidgetByName(Panel_item,"Text_rank_num")
		Panel_item.Image_rank = g_seekWidgetByName(Panel_item,"Image_rank")
		if i < 4 then
			Panel_item.Image_rank:loadTexture("number_".. i .. ".png",1)
			Panel_item.Image_rank:ignoreContentAdaptWithSize(true)
			Panel_item.Text_rank_num:setString("")
		else
			Panel_item.Text_rank_num:setString(i)
			Panel_item.Image_rank:hide()
		end
		Panel_item.data = v
		self.items[i] = Panel_item
		UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.touchItem))
	end
	self:unSelectListview()
	self:touchItem(self.items[1])
end

function UIGuildlSelectHeader:drawTime(label,time)
	local off_time = time 
	if off_time == 0 then
		label:setString(g_getStrById(432)) -- "在线")
		label:setColor(cc.c3b(20,203,93))
	else
		label:setColor(cc.c3b(191,191,191))
		local nowTime = g_server_time
		local passSecond = nowTime - off_time
		if passSecond < 5*60 then
			label:setString(g_getStrById(433)) -- "刚刚"
		elseif passSecond < 60*60 then
			local min = math.floor(passSecond/60)
			label:setString(min .. g_getStrById(434)) -- 分钟前
		elseif passSecond < 60*60*24 then
			local hour = math.floor(passSecond/3600)
			label:setString(hour .. g_getStrById(435)) -- 小时前
		-- elseif passSecond < 60*60*24*2 then
		-- 	local day = math.floor(passSecond/(3600*24))
		-- 	label:setString(day .. g_getStrById(166)) -- 天前
		elseif passSecond < 60*60*24*3 then
			local day = math.floor(passSecond/(3600*24))
			label:setString(day .. g_getStrById(166)) -- 天前
		elseif passSecond >= 60*60*24*3 then
			local date = os.date("*t",off_time)
			label:setString(date.year.."-"..date.month.."-"..date.day)
		end

	end
end

function UIGuildlSelectHeader:unSelectListview()
	for i,Panel_item in ipairs(self.ListView_man:getItems()) do
		Panel_item.Image_selected:hide()
	end
end

function UIGuildlSelectHeader:touchItem(sender)
	if not sender then
		return
	end
	local playerid = sender.data.playerid
	self:unSelectListview()
	self.selectPlayerId = playerid
	sender.Image_selected:show()
end


function UIGuildlSelectHeader:sure()
	if self.selectPlayerId == 0 then
		print("请选择")
		g_showTipsById(208)
		return
	end
	if self.openType == 1 then
		local reader = faction_pb.MSG_FACTION_AUTHORITY_REQ()
		reader.playerid  = self.selectPlayerId
		reader.authority = 4
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_AUTHORITY_REQ,reader)
	else
		local reader = faction_pb.MSG_FACTION_AUTHORITY_REQ()
		reader.playerid  = self.selectPlayerId
		reader.authority = 4
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_AUTHORITY_REQ,reader)
		g_showTipsById(1088)
		self:close()
	end
end

function UIGuildlSelectHeader:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_AUTHORITY_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_EXIT_REQ)
		self:close()
	end
end

return UIGuildlSelectHeader