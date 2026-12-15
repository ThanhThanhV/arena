local UIFriendFind = class("UIFriendFind",UIBase)

function UIFriendFind:onInit()
    self.csbPath = "res/ccs/UIFriendFind.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.TextField_find = g_seekWidgetByName(self._root,"TextField_find")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_11.png",self)
    self.Button_find = g_seekWidgetByName(self._root,"Button_find")
    self.ListView_friend = g_seekWidgetByName(self._root,"ListView_friend")
    self.Panel_friend_show = g_seekWidgetByName(self._root,"Panel_friend_show")
    self.Button_find = g_seekWidgetByName(self._root,"Button_find",handler(self,self.findPlayer))
    self.TextField_2 = g_replaceInputFiled(self.TextField_find, "", self.TextField_find:getColor(), self.TextField_find:getFontSize(),nil,nil,nil,0,g_getStrById(298))
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
    self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.refresh))
    self.Text_friend_num = g_seekWidgetByName(self._root,"Text_friend_num")
    self.Text_friend_num:setString(g_getStrById(286)..#FriendCache.myFriendData.."/"..g_tab("TAB_GlobleValue",116,"Value"))
    self:refresh()
end

function UIFriendFind:refresh()
    -- body
    NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_RECOMMEND_REQ)

end

function UIFriendFind:findPlayer()
	if self.TextField_2:getString() == "" then
		g_showTipsById(298)
		return
	end
	local reader = nfriend_pb.MSG_NFRIEND_FIND_PLAYER_REQ()
	-- if tonumber(self.TextField_des:getString()) then
	-- 	reader.playerid = tonumber(self.TextField_des:getString())
	-- end
	reader.playername = self.TextField_2:getString()
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_FIND_PLAYER_REQ,reader)
end

function UIFriendFind:onMessage(msgId,reader)
    -- printInfo(reader)
	if msgId == msg_pb.MSGID_NFRIEND_FIND_PLAYER_RESP then
        self:drawFindListView(reader,2)
    elseif msgId == msg_pb.MSGID_NFRIEND_APPLY_RESP then
        -- self:drawFindListView(reader,1)
    elseif  msgId == msg_pb.MSGID_NFRIEND_RECOMMEND_RESP then  
        self:drawFindListView(reader,2)  
    elseif msgId == msg_pb.MSGID_NFRIEND_FIND_PLAYER_RESP then
        if reader.appearancetype == 0 then
            self:drawFindListView(reader,2)
        end
	end
end

function UIFriendFind:drawFindListView(reader,index)
	self.ListView_friend:removeAllItems()
    self.cells = {}
    -- if index == 1 then
        if reader.player and #reader.player ~= 0 then
            self.Image_no_list:hide()
        else
            self.Image_no_list:show()
            return 
        end
        for i,v in ipairs(reader.player) do
            -- local Panel_player_item = ListCell:create(self.Panel_friend_show, v, i, 6, handler(self, self.createItem))
            local Panel_player_item = self.Panel_friend_show:clone()
            Panel_player_item.data = v
            self:createItem(Panel_player_item)
            --self.Panel_player_item:clone():show()
            
            -- self:createItem(Panel_player_item)
            self.ListView_friend:pushBackCustomItem(Panel_player_item)
        end
    -- else
    --     -- printLog(reader)

       
    --     dump(reader.player)
    --     for i,v in ipairs(reader.player) do
    --         dump(v)
    --         -- local Panel_player_item = ListCell:create(self.Panel_friend_show, v, i, 6, handler(self, self.createItem))
    --         local Panel_player_item = self.Panel_friend_show:clone()
    --         Panel_player_item.data = v
    --         self:createItem(Panel_player_item)
    --         --self.Panel_player_item:clone():show()
            
    --         -- self:createItem(Panel_player_item)
    --         self.ListView_friend:pushBackCustomItem(Panel_player_item)
    --     end
    -- end
end

function UIFriendFind:createItem(node)
    local data = node.data
    local Image_head = g_seekWidgetByName(node,"Image_head",handler(self,self.lookPlayer))
    Image_head.data = data
    local Text_level = g_seekWidgetByName(node,"Text_level")
    local Text_name = g_seekWidgetByName(node,"Text_name")
    local Text_power = g_seekWidgetByName(node,"Text_power")
    local Text_time = g_seekWidgetByName(node,"Text_time")
    
    self:setTimeString(Text_time,data.offtime)
	Text_name:setString(data.name)
	Text_level:setString(data.lv)
	Text_power:setString(data.power)
    g_setPlayerIcon(self,Image_head,data.configid,data.headframe,nil,data.lv)
    local Button_add_friend = g_seekWidgetByName(node,"Button_add_friend",handler(self,self.addFriend))
    Button_add_friend.data = data
end

function UIFriendFind:lookPlayer( sender )
    if g_is_ios_check then
        return 
    end
    local data = sender.data
    local playerid = data.id
    local instance = data.instance
    -- g_openDlgWithName("UIChatAdd",DlgManager._tips,{playerid = data.playerid,serverid = data.serverid,serverinstance = data.serverinstance})
    -- g_look_other_player(data)
    -- dump(playerid)
    -- dump(serverinstance)
    local reader = player_pb.MSG_PLAYER_LOOK_REQ()
    
    reader.playerid = playerid
    reader.instance = instance
    reader.linetype = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
end

function UIFriendFind:setTimeString(label,off_time)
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

function UIFriendFind:addFriend(sender)
    
    if FriendCache.isInAppList(sender.data.id) then
        return
    end
    local maxFriendNum = g_tab("TAB_GlobleValue",116,"Value") 

    if #FriendCache.myFriendData >= maxFriendNum then
        g_showTipsById(1886)
        return 
    end
    local maxAppNum = g_tab("TAB_GlobleValue",118,"Value")
    if g_player.friend_apply_count >= maxAppNum then
        g_showTipsById(1885)
        return
    end
    dump(sender.data)
    sender:setBright(false)
    sender:setEnabled(false)
    g_seekWidgetByName(sender,"Text_add_friend"):setString(g_getStrById(917))
    g_player.friend_apply_count = g_player.friend_apply_count + 1
    local reader = nfriend_pb.MSG_NFRIEND_APPLY_REQ()
    reader.playerid = sender.data.id
    reader.instance = sender.data.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_APPLY_REQ,reader)
end

return UIFriendFind