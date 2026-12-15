local UIMailReward = class("UIMailReward",UIBase)

function UIMailReward:onInit()
    self.csbPath = "res/ccs/UIMailReward.csb"
    self:createNode()
    self.data = self._args[1]
    self.selectMailInfo = self._args[1]
	g_loadTextureByCode(self.nodes.Image_10,"res/icon/UITitle/title_13.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Button_sure_get = g_seekWidgetByName(self._root,"Button_sure_get")
    self.ListView_mail_reward = g_seekWidgetByName(self._root,"ListView_mail_reward")
    self.Text_content = g_seekWidgetByName(self._root,"Text_content")
    self.Text_title_des = g_seekWidgetByName(self._root,"Text_title_des")
    self.Text_sent = g_seekWidgetByName(self._root,"Text_sent")
    self.Text_sent_name = g_seekWidgetByName(self._root,"Text_sent_name")
    self.Image_is_read = g_seekWidgetByName(self._root,"Image_is_read")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Text_reward_des = g_seekWidgetByName(self._root,"Text_reward_des")
	self.Button_back = g_seekWidgetByName(self._root,"Button_back")

    self:DrawUI()
end

function UIMailReward:DrawUI()
    local mailInfo = self.data
	dump(mailInfo)
	local mailText = g_tab("TAB_Mail",mailInfo.configid)
	if mailInfo.configid ~= 0 and mailInfo.configid  then
		if string.find(mailText.s_Title,"s") then
			self.Text_title_des:setString(string.format( mailText.s_Title,g_str_i188n(mailInfo.title )))
		else
			self.Text_title_des:setString(mailText.s_Title)	
		end

		self.Text_sent_name:setString(mailText.s_From)

		local text
		if string.find(mailInfo.context, 'cn') or string.find(mailInfo.context, 'en') then
			text = string.split(g_str_i188n(mailInfo.context),"=")
		else
			text = string.split(mailInfo.context,"=")
		end
		local strs = string.split(mailText.s_Content,"%s")
		local s = ""
		for i,v in ipairs(text) do
			if i > #strs - 1 then
				v = ""
			end
			if mailText.u_Excel and mailText.u_Excel[i] and tonumber(v) and v ~= "" and g_tab(mailText.u_Excel[i],tonumber(v)) then
				-- if "TAB_GuildAuthority" == mailText.u_Excel[i] then
				-- 	s = s..strs[i]..g_tab(mailText.u_Excel[i],tonumber(v)).s_AuthName
				-- else
				-- 	s = s..strs[i]..g_tab(mailText.u_Excel[i],tonumber(v)).s_Name
				-- end
				s = s..strs[i]..g_tab(mailText.u_Excel[i],tonumber(v),mailText.u_Field[i])
			else
				s = s..strs[i]..v
			end
			if i == #text and #strs ~= 1 and i ~= #strs then
				s = s..strs[i+1]
			end
		end
		self.Text_content:setString(s)

	else
		self.Text_title_des:setString(g_str_i188n(mailInfo.title))
		self.Text_content:setString(g_str_i188n(mailInfo.context))
		self.Text_sent_name:setString(g_str_i188n(mailInfo.from))
	end
	
	local create_time = os.date("*t",mailInfo.create_time)
	self.ListView_mail_reward:removeAllItems()
		
	local attachment = {}
	for i,v in ipairs(mailInfo.attachment) do
		if v.itemid == 1999 then
		else
			local r = {}
			r.count = v.count
			r.itemid = v.itemid
			table.insert(attachment, r)
		end
	end
	if #attachment > 0 then
		local layout = nil
		local num = 5
		local boder = 0 

		local rewardDataNum = #attachment
		local needCenter = false
		if rewardDataNum < num then
			needCenter = true
		end
		local margin = self.ListView_mail_reward:getItemsMargin()
		local allMargin = (rewardDataNum - 1)*margin
		boder = (self.ListView_mail_reward:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2

		if needCenter then
			for i,v in ipairs(attachment) do
				local cell = self.Panel_item:clone()
				local itemData = {}
				itemData.count = v.count
				cell.data = v
				
				local nitem = G_ItemAll:icon({configid = v.itemid,netData = v})
				-- local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
				dump(nitem)
				if not layout then
					layout = ccui.Layout:create()
					layout:setContentSize(self.ListView_mail_reward:getContentSize().width,self.Panel_item:getContentSize().height)
					  self.ListView_mail_reward:addChild(layout)
				end
				if self.selectMailInfo.readed then
					g_seekWidgetByName(nitem,"Image_get"):show()
				end
				cell:addChild(nitem)
				g_showItemTips(cell,{configid = v.itemid,netData = v})
				local x = (i-1)*(cell:getContentSize().width + margin) + boder
				cell:setPosition(cc.p(x,0))
				layout:addChild(cell)
				-- self:addItemEff(cell)
			end	
		else

        	g_createListViewItemWidth(self,self.ListView_mail_reward,1,attachment,self.Panel_item,handler(self,self.updateItem),#attachment,nil,nil,nil,nil)
		end	
	else
		self.Text_reward_des:hide()
		if not self.selectMailInfo.readed then
			local reader = mail_pb.MSG_MAIL_READ_REQ()
			reader.id = self.selectMailInfo.id
			NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_READ_REQ,reader)
			MailCache.updateReadByState(self.selectMailInfo.id)
		end
	end
	local addNum = 30
	if GAME_NAME == "xiyou" then
		addNum = 0
	end
	if self.selectMailInfo.readed then
		self.Image_is_read:show()
		g_gray(self.Button_sure_get)
		-- self.Text_reward_des:hide()
		self.Button_sure_get:hide()
		self.Button_back:setPositionX(g_seekWidgetByName(self._root,"Image_mail_bg"):getContentSize().width/2 +addNum )
		self.nodes.Text_sure_get:setString(g_getStrById(846))
		-- for i,v in ipairs(self.ListView_mail_reward.cells) do
		-- 	g_seekWidgetByName(v,"Image_get"):show()
		-- end
	else
		if  #mailInfo.attachment > 0 then
			self.Image_is_read:hide()
			g_disGray(self.Button_sure_get)
			self.Text_reward_des:show()
			self.nodes.Text_sure_get:setString(g_getStrById(126))
			UIBase:addTouchEventListenerWithType(self.Button_sure_get, handler(self,self.getReward))
			self.Button_back:hide()
			self.Button_sure_get:setPositionX(g_seekWidgetByName(self._root,"Image_mail_bg"):getContentSize().width/2 +addNum)
		else
			self.Image_is_read:hide()
			g_disGray(self.Button_sure_get)
			self.Button_sure_get:hide()
			self.Button_back:show()
			self.Text_reward_des:show()
			self.nodes.Text_sure_get:setString(g_getStrById(126))
			self.Button_back:setPositionX(g_seekWidgetByName(self._root,"Image_mail_bg"):getContentSize().width/2 +addNum )

			-- for i,v in ipairs(self.ListView_mail_reward:getItems()) do
			-- 	g_seekWidgetByName(v,"Image_get"):show()
			-- end
			-- UIBase:addTouchEventListenerWithType(self.Button_sure_get, handler(self,self.getReward))
		end
	end

	UIBase:addTouchEventListenerWithType(self.Button_back, handler(self, self.deleteItem))
end

function UIMailReward:deleteItem() 
	if #self.data.attachment > 0 and not self.selectMailInfo.readed then
		g_showTipsById(849)
	else
		local reader = mail_pb.MSG_MAIL_DELETE_REQ()
		reader.mailid:append(self.selectMailInfo.id)
		NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_DELETE_REQ,reader)
		self:hideContent()
	end
end

function UIMailReward:updateItem(item)
    local data = item.data
	local nitem = G_ItemAll:icon({configid = data.itemid,netData = data})
	g_showItemTips(item,{configid = data.itemid,netData = data})
    item:addChild(nitem)
end

function UIMailReward:getReward()
	local mailInfo = self.selectMailInfo
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		for i,v in ipairs(mailInfo.attachment) do
			if v.itemid == 1999 then
				local gmdata = ActivityCache.getGmdataByPicidAndActid(1050, 5)
				if gmdata and gmdata.gmid then
					ActivityCache.datacaches[gmdata.gmid] = nil
			        g_city_activity:drawEventsAct()
			    end
			    GameUserDefault.setString('bind_1050_5_'..g_player.id, 'true')
			end
		end
	end
	if #mailInfo.attachment > 0 then
		local reader = mail_pb.MSG_MAIL_READ_REQ()
		reader.id = self.selectMailInfo.id
		NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_READ_REQ,reader)
		self:hideContent()
	else
		local reader = mail_pb.MSG_MAIL_DELETE_REQ()
		reader.mailid:append(self.selectMailInfo.id)
		NetWorkManager.sendMsg(msg_pb.MSGID_MAIL_DELETE_REQ,reader)
		self:hideContent()
	end
end

function UIMailReward:formatMailDay(Text_mail_time, data)
	local maxDay = g_tab("TAB_GlobleValue",61,"Value")
	local create_time = os.date("*t",data.create_time)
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
				Text_mail_time:setString(leaveDay..g_getStrById(843))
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
			Text_mail_time:setString(passDay..g_getStrById(845))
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

function UIMailReward:hideContent()
    self:close()
end

return UIMailReward