local UIMail = class("UIMail",UIBase)

function UIMail:onInit()
    self.csbPath = "res/ccs/UIMail.csb"
    self:createNode()
   
    self.data = MailCache.allInfo
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Text_mail_num = g_seekWidgetByName(self._root,"Text_mail_num")
    self.Text_mail_num:setString(#self.data.."/100")
    self.Panel_no_mail = g_seekWidgetByName(self._root,"Panel_no_mail")
    self.Panel_no_mail:hide()
    self.Panel_have_mail = g_seekWidgetByName(self._root,"Panel_have_mail")
    self.ListView_mail = g_seekWidgetByName(self._root,"ListView_mail")
    self.Button_mail_draw = g_seekWidgetByName(self._root,"Button_mail_draw",handler(self,self.mailReceive))
    self.Button_mail_del = g_seekWidgetByName(self._root,"Button_mail_del",handler(self,self.mailDel))
    self.Panel_mail_item = g_seekWidgetByName(self._root,"Panel_mail_item")
    if not self.data or #self.data == 0 then
        self.Panel_no_mail:show()
        self.Panel_have_mail:hide()
    else
        self:DrawUI()    
    end
end

function UIMail:mailReceive()
    NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_ALL_READ_REQ)
end


function UIMail:mailDel()
	local reader = mail_pb.MSG_MAIL_DELETE_REQ()
	
	for i,v in ipairs(MailCache.allInfo) do	
		if v.readed then
			reader.mailid:append(v.id)
		end
	end
	if #reader.mailid == 0 then
		print("没有已读")
		g_showTipsById(1098)
		return
	end
	g_showTipsById(1098)
	NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_DELETE_REQ,reader)
end

function UIMail:removeMails(ids)
	for i,v in ipairs(ids) do
		self:removeMail(v)
	end
end

function UIMail:removeMail(id)
	table.removebyvalue(self.data,MailCache.getInfo(id))
end

function UIMail:DrawUI()
	
    -- g_createListViewItem(self,self.ListView_mail,1,MailCache.allInfo,self.Panel_mail_item,handler(self,self.updateItem),#MailCache.allInfo,nil,nil,nil,nil)

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_mail, -- 列表
	    num = 1, --每行多少列
	    datas = MailCache.allInfo, --所有数据
	    item = self.Panel_mail_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	if g_is_ios_check then
		args.datas = {}
	end
	self:stopAllActions()
	self.ListView_mail:removeAllChildren()
	g_createListViewItemNew(args)

end

function UIMail:updateMailNum()
	local maxMailNum = g_tab("TAB_GlobleValue",60,"Value")
	local mailNum = #MailCache.allInfo
	if mailNum > 0 then
		self.Panel_have_mail:show()
		self.Panel_no_mail:hide()
	else
		self.Panel_have_mail:hide()
		self.Panel_no_mail:show()
	end
	self.Text_mail_num:setString(mailNum.."/"..maxMailNum)

	local haveReward = false
	for i,v in ipairs(MailCache.allInfo) do	
		if not v.readed then--and #v.attachment>0 then
			haveReward = true
		end
	end
end


function UIMail:updateItem(item)
    local _root = item
    local data = item.data
    
    item.id = item.data.id
	local Text_mail_from = g_seekWidgetByName(item,"Text_mail_from") 
    local Text_mail_title = g_seekWidgetByName(item,"Text_mail_title")
    g_seekWidgetByName(item,"Text_read")
	if data.configid ~= 0 and data.configid then
		local mailText = g_tab("TAB_Mail",data.configid)
		dump(mailText)
		dump(data.configid)
		if string.find(mailText.s_Title,"s") then
			Text_mail_title:setString(string.format( mailText.s_Title,g_str_i188n(data.title )))
		else
			Text_mail_title:setString(mailText.s_Title)	
		end
		Text_mail_from:setString(mailText.s_From)
	else
		Text_mail_title:setString(g_str_i188n(data.title))	
		Text_mail_from:setString(g_str_i188n(data.from))	
	end
    local Text_mail_time = g_seekWidgetByName(item,"Text_mail_time")
    local Image_bg = g_seekWidgetByName(item,"Image_bg")
    local Image_mail_read_icon = g_seekWidgetByName(item,"Image_mail_read_icon")
    local Image_mail_have_item = g_seekWidgetByName(item,"Image_mail_have_item")
    if data.readed then
        Image_mail_read_icon:show()
        Image_mail_have_item:hide()
        -- Image_mail_no_item:hide()
        -- Image_bg:loadTexture("UIMail (9).png",1)
        Text_mail_title:setColor(cc.c3b(194,194,194))
        Text_mail_time:setColor(cc.c3b(123,75,33))
        Text_mail_from:setColor(cc.c3b(123,75,33))
    else
        Image_mail_read_icon:hide()
        Text_mail_title:setColor(cc.c3b(255,255,255))
        Text_mail_time:setColor(cc.c3b(162,99,44))
        Text_mail_from:setColor(cc.c3b(162,99,44))
        if #data.attachment > 0 then
            Image_mail_have_item:show()
            -- Image_mail_no_item:hide()ff
        else
            Image_mail_have_item:hide()
            -- Image_mail_no_item:show()
        end
    end

    UIMail:formatMailDay(Text_mail_time, data)
    UIBase:addTouchEventListenerWithType(item,function(sender)
        g_openDlgWithName("UIMailReward",nil,{sender.data})
    end)

    self:addSingleReddot(item,-43,-11,function ( ... )
    	return MailCache.reddotMailReward(nil,item.data.id)
    end)
	self:addReddot(self.__cname, item, -43, -11, MailCache.reddotMailReward, 1, item.data.id)	
  
end

function UIMail:openEmail(sender)
    g_openDlgWithName("UIMailReward",nil,{sender.data})
end

function UIMail:updateListViewByData()
	for i,Panel_mail_item in ipairs(self.ListView_mail.cells) do
		Panel_mail_item.data = MailCache.getInfo(Panel_mail_item.id)
		UIMail:updateItem(Panel_mail_item)
	end
end

function UIMail:formatMailDay(Text_mail_time, data)
	local maxDay = g_tab("TAB_GlobleValue",61,"Value")
	local create_time = os.date("*t",data.create_time + g_init_zone_time)
	local nowTime = os.date("*t",g_server_time)
	if create_time.year == nowTime.year and create_time.month == nowTime.month and create_time.day == nowTime.day
		and create_time.day == nowTime.day then
		Text_mail_time:setString(g_getStrById(842))
	elseif create_time.day > nowTime.day then
		local passDay = nowTime.day
		if passDay > 3 then
			Text_mail_time:setString(create_time.year.."-"..create_time.month.."-"..create_time.day)
		else
			Text_mail_time:setString(passDay..g_getStrById(845))
		end

		if passDay >= maxDay - 3 then
			local leaveDay = maxDay - passDay
			if leaveDay > 0 then
				if (FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya")) and g_language == "fr" then
					Text_mail_time:setString(string.format(g_getStrById(3871),leaveDay))
				else
					Text_mail_time:setString(leaveDay..g_getStrById(843))
				end
			else
				Text_mail_time:setString(g_getStrById(844))
			end
			Text_mail_time:setColor(cc.c3b(216,75,131))
		end
	else
		local passDay = nowTime.day - create_time.day
		if passDay > 3 then
			Text_mail_time:setString(create_time.year.."-"..create_time.month.."-"..create_time.day)
		else
			if (FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya")) and g_language == "fr" then
				Text_mail_time:setString(string.format(g_getStrById(3872),passDay))
			else

				Text_mail_time:setString(passDay..g_getStrById(845))
			end
		end

		if passDay >= maxDay - 3 then
			local leaveDay = maxDay - passDay
			if leaveDay > 0 then
				Text_mail_time:setString(leaveDay..g_getStrById(843))
			else
				Text_mail_time:setString(g_getStrById(844))
			end
			Text_mail_time:setColor(cc.c3b(216,75,131))
		end
    end
end

function UIMail:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAIL_DELETE_RESP then
		if reader.returncode == 0 then
			local ids = {}
			for i,v in ipairs(reader.mailid) do
				ids[i] = v
			end
			
			MailCache.removeInfoByIds(ids)
			self:removeMails(ids)
			self.deleteIds = {}
			self:updateMailNum()
			-- self.data = MailCache.allInfo
			dump(self.data)
			self:DrawUI()
			
		end
	elseif msgId == msg_pb.MSGID_MAIL_NEW_RESP then
		if reader.returncode == 0  then
			self:updateMailNum()
			-- self:showReddot()
			self:DrawUI()
		end
		
	elseif msgId == msg_pb.MSGID_MAIL_ALL_READ_RESP then
		if reader.returncode == 0 then
			MailCache.updateReadState()
			-- self:updateListViewByData()
			self:updateMailNum()
			-- self:showReddot()
			self:DrawUI()
			printLog(reader)
			local award = {}
			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid = v.configid
				data.count =  v.count
				table.insert( award,data )
			end
			if  #award == 0 then
				g_showTipsById(1099)
			end
			g_award(reader)
		end
	elseif msgId == msg_pb.MSGID_MAIL_READ_RESP then
		if reader.returncode == 0 then
			-- self:updateListViewByData()
			self:updateMailNum()
			-- self:showReddot()
			self:DrawUI()
			local award = {}
			printLog(reader)
			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid  = v.configid
				data.count = v.count
				table.insert( award,data )
			end
			-- dump(award)
			g_award(reader)
			if #award ~= 0 then
				for i,v in ipairs(award) do
					local item = g_tab("TAB_Item",v.configid)
					if item.ButtonType == 5 and item.Quality >=4 then
						if GAME_NAME == "xiyou" then
							g_openDlgWithName("UICallShow",nil,{heroconfigIds = {v.configid},callType = 3})
						elseif item.ItemType == 12001 then
							
						else
							g_openDlgWithName("UICallNew",nil,v.configid)
						end
					end
				end
			end
			
		end
	end		
end

return UIMail