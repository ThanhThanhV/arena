local UIComment = class("UIComment" ,UIBase)

function UIComment:onInit( )
	self.csbPath = "res/ccs/UIComment.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_send_chat,handler(self, self.sender))
	-- dump(self._args.heroData)
	self.heroData = self._args.heroData

	self.nodes.Text_comment_num:setString(string.format(g_getStrById(1017),0))

	local reader = comment_pb.MSG_COMMENT_LIST_REQ()
	reader.configid = self.heroData.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_COMMENT_LIST_REQ,reader)

	self.nodes.Button_like:hide()
	self.nodes.Text_like_num:hide()
	self.nodes.Image_like_icon:hide()

	local nitem = G_ItemAll:icon({configid = self.heroData.configid,netData = self.heroData})
	nitem:hideLv()
	self.nodes.Panel_hero:addChild(nitem)
	self.nodes.Text_hero_name:setString(g_tab("TAB_Item",self.heroData.configid,"s_Name"))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_105.png",self)

	local TextField_content = g_seekWidgetByName(self._root,"TextField_content")
	self.TextField_content = g_replaceInputFiled(TextField_content, "",TextField_content:getColor(), 22,nil,nil,nil,1,g_getStrById(1018))
end

function UIComment:sender( ... )
	if g_player.vipLv < g_tab("TAB_GlobleValue",10281,"Value") then
		g_openTips(string.format( g_getStrById(3215), g_tab("TAB_GlobleValue",10281,"Value")))
		return 
	end
	local str = g_checkDesIsOk(self.TextField_content:getString(),true)
	local reader = comment_pb.MSG_COMMENT_CREATE_REQ()
	if string.find(FAXINGNAME,"obt") or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
		reader.content = g_encodeURI(str)
	else
		reader.content = str
	end
	reader.configid = self.heroData.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_COMMENT_CREATE_REQ,reader)
end

function UIComment:praise( sender )
	if sender.state == 0 then
		local reader = comment_pb.MSG_COMMENT_DO_REQ()
		reader.commentid = sender.commentid
		reader.praise = sender.praise
		NetWorkManager.sendMsg(msg_pb.MSGID_COMMENT_DO_REQ,reader)
	else
		g_showTipsById(1891)
	end
end

function UIComment:initListData(data)
	local list = {}
	for i,v in ipairs(data) do
	print("+++++++++++++++state",v.state,v.id)
		table.insert(list, {
			id			= v.id,
			playerid	= v.playerid,
			playerlv	= v.playerlv,
			playername	= g_decodeURI( v.playername),
			context		= g_decodeURI( v.context),
			praise		= v.praise,
			tread		= v.tread,
			create_time = v.create_time,
			state       = v.state,
			hot         = v.praise + v.tread
			})
	end
	
	return list
end

function UIComment:initData( data )
	local tbPraise = table.clone(data)
	table.sort(tbPraise, function(a, b)
		return a.hot > b.hot
	end)

	local tbTime = table.clone(tbPraise)
	table.remove(tbTime,1)
	table.remove(tbTime,1)
	table.remove(tbTime,1)
	table.sort(tbTime, function(a, b)
		return a.create_time > b.create_time
	end)

	return tbPraise, tbTime
end

function UIComment:updateList( list )
	self.nodes.Text_comment_num:setString(string.format(g_getStrById(1017),#list))
	if #list <= 0 then
		self.nodes.Image_no_list:show()
		return
	end

	self.nodes.Image_no_list:hide()

	if list and #list>=3 then
		local tbPraise, tbTime = self:initData(list)
		self.nodes.ListView_comment:removeAllItems()
		for i=1,3 do
			local firstData = tbPraise[i]
			local item = self:updateComment(firstData, true)
			self.nodes.ListView_comment:pushBackCustomItem(item)
		end

		if #list > 3 then
			local Panel_more = self.nodes.Panel_more:clone()
			self.nodes.ListView_comment:pushBackCustomItem(Panel_more)
		end
		
		for i,v in pairs(tbTime) do
			local item = self:updateComment(v, false)
			self.nodes.ListView_comment:pushBackCustomItem(item)
		end

	else
		self.nodes.ListView_comment:removeAllItems()
		for i,v in ipairs(list) do
			local item = self:updateComment(v, false)
			self.nodes.ListView_comment:pushBackCustomItem(item)
		end
	end


	-- self.nodes.ListView_comment:removeAllItems()
	-- for i,v in ipairs(list) do
 --        local Panel_comment = ListCell:create(self.nodes.Panel_comment, v, i, 4, handler(self,self.updateComment))
 --        self.nodes.ListView_comment:pushBackCustomItem(Panel_comment)
 --    end
 --    self.nodes.ListView_comment.posY = self.nodes.ListView_comment:getInnerContainer():getPositionY() 
end

function UIComment:updateComment( data,hot )
	print("+++++++++++++",hot)
	local item = self.nodes.Panel_comment:clone()
	item.data = data
	local Image_hot = g_seekWidgetByName(item,"Image_hot")
	if hot then
		Image_hot:show()
	else
		Image_hot:hide()
	end

	local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
	local Button_yes = g_seekWidgetByName(item,"Button_yes",handler(self,self.praise))
	Button_yes.commentid = item.data.id
	Button_yes.praise = 1
	Button_yes.state = item.data.state
	local Text_yes = g_seekWidgetByName(item,"Text_yes")
	local Button_no = g_seekWidgetByName(item,"Button_no",handler(self,self.praise))
	Button_no.commentid = item.data.id
	Button_no.praise = 0
	Button_no.state = item.data.state
	local Text_no = g_seekWidgetByName(item,"Text_no")
	local Text_comment_show = g_seekWidgetByName(item,"Text_comment_show")

	Text_player_name:setString(item.data.playername .. " Lv" .. item.data.playerlv)
	Text_yes:setString(item.data.praise)
	Text_no:setString(item.data.tread)
	Text_comment_show:setString(item.data.context)

	if item.data.state == 0 then
		Button_yes:setBright(true)
		Button_no:setBright(true)
	else
		Button_yes:setBright(false)
		Button_no:setBright(false)
	end

	dump(item.data)
return item
end

function UIComment:update( ... )
    -- if self.nodes.ListView_comment then
    --     local innerSize = self.nodes.ListView_comment:getInnerContainerSize()
    --     local listviewSize = self.nodes.ListView_comment:getContentSize()
    --     local posY = self.nodes.ListView_comment:getInnerContainer():getPositionY()
    --     if posY ~= self.nodes.ListView_comment.posY then
    --         for i,item in ipairs(self.nodes.ListView_comment:getItems()) do
    --             local itemSize = item:getContentSize()
    --             local itemPosY = item:getPositionY()
    --             -- aa = bb +cc 
    --             if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
    --                 item:reload()
    --             else
    --                 item:unload()
    --             end
    --         end
    --         self.nodes.ListView_comment.posY = self.nodes.ListView_comment:getInnerContainer():getPositionY()
    --     end
    -- end
end

function UIComment:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_COMMENT_LIST_RESP then
		if reader.returncode == 0 then
			self.list = self:initListData(reader.comment)
			self:updateList(self.list)
		end
	elseif msgid == msg_pb.MSGID_COMMENT_CREATE_RESP then
		if reader.returncode == 0 then
			printLog(reader.comment)
			self.list = self:initListData(reader.comment)
			self:updateList(self.list)		
		end
	elseif msgid == msg_pb.MSGID_COMMENT_DO_RESP then
		if reader.returncode == 0 then
			printLog(reader.comment)
			for i,v in ipairs(self.list) do
				if v.id == reader.comment.id then
					v.playerid	= reader.comment.playerid
					v.playerlv	= reader.comment.playerlv
					v.playername	= reader.comment.playername
					v.context		= reader.comment.context
					v.praise		= reader.comment.praise
					v.tread			= reader.comment.tread
					v.create_time = reader.comment.create_time
					v.state       = reader.comment.state
					v.hot         = reader.comment.praise + reader.comment.tread
				end
			end
			self:updateList(self.list)
			-- local reader = comment_pb.MSG_COMMENT_LIST_REQ()
			-- reader.configid = self.heroData.configid
			-- NetWorkManager.sendMsg(msg_pb.MSGID_COMMENT_LIST_REQ,reader)
		end
	end
end

return UIComment