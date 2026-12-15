--公会拍卖行
local UIGuildAuction = class("UIGuildAuction", UIBase)

function UIGuildAuction:onInit()
	self.csbPath = 'res/ccs/UIGuildAuction.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_history, handler(self, self.showRecords))
	self:addTouchEventListenerWithType(self.nodes.Button_ques, function()
		g_openDlgWithName("UIRule",nil,{99})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_mail, function()
		g_openDlgWithName('UIMail',DlgManager._ui)
	end)
	self.nodes.ListView_page_2:hide()
	self.btns = {self.nodes.Button_page_1, self.nodes.Button_page_2}
	for i,v in ipairs(self.btns) do
		v.index = i
		self:addTouchEventListenerWithType(v, handler(self, self.updatePageBtns))
		g_seekWidgetByName(v,"Text_btn"):setString(g_getStrById(3720+i-1))
	end
	self:updatePageBtns(self.btns[1])
end

function UIGuildAuction:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
	self.schedulertime = nil
	self.pageindex = sender.index
	self.starttime = g_tab('TAB_GlobleValue', 10324, 'Value')
	self.timezero = g_getAppointTimestamp(0, 0, 0)
	if self.pageindex == 2 then
		self.starttime = g_tab('TAB_GlobleValue', 10325, 'Value')
	end
	if g_server_time >= self.timezero + self.starttime then
		self:auctioOpened()
		local reader = auction_pb.MSG_AUCTION_LIST_REQ()
		reader.action_type = self.pageindex
		NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_LIST_REQ, reader)
		if self.pageindex == 1 then
			local reader = auction_pb.MSG_AUCTION_LIST_REQ()
			reader.action_type = self.pageindex + 1
			NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_LIST_REQ, reader)
		end
	else
		self.nodes.ListView_page_1:stopAllActions()
		self.nodes.ListView_page_1:removeAllItems()
		self.nodes.ListView_page_1.cells = {}
		self:auctioNoOpen()
	end
end

function UIGuildAuction:auctioOpened()
	self.nodes.ListView_page_1:stopAllActions()
	self.nodes.ListView_page_1:removeAllItems()
	self.nodes.ListView_page_1.cells = {}
	self.schedulertime = g_server_time
	self.nodes.Text_tips_time:hide()
	self.nodes.Image_none:hide()
	self.nodes.Text_mail:hide()
	self.nodes.Text_reward:show()
end

function UIGuildAuction:auctioNoOpen()
	local temp = g_tab('TAB_GlobleValue', 10324, 'Value')
	if self.pageindex == 2 then
		temp = g_tab('TAB_GlobleValue', 10325, 'Value')
	end
	local h = math.floor(temp/3600)
	local m = (temp - h*3600)/60
	if m < 10 then
		m = '0'..m
	end
	self.nodes.Text_tips:setString(g_getStrById(3726))
	self.nodes.Text_tips_time:setString(string.format(g_getStrById(3725), h..':'..m))
	if self.pageindex == 2 then
		self.nodes.Text_tips:setString(g_getStrById(3730))
		self.nodes.Text_tips_time:setString(string.format(g_getStrById(3729), h..':'..m))
	end
	self.nodes.Image_none:show()
	self.nodes.Text_tips_time:show()
	self.nodes.Text_mail:show()
	self.nodes.Text_reward:hide()
end


function UIGuildAuction:update()
	if self.starttime and self.nodes.ListView_page_1.cells then
		for i,v in ipairs(self.nodes.ListView_page_1.cells) do
			if v and v ~= 'nil' and v.data and v.data.done_time == 0 then
				if self.timezero + self.starttime + v.ShowTime >= g_server_time then
					v.Text_time:setString(string.format(g_getStrById(3743), g_getTimeLoadString(self.timezero + self.starttime + v.ShowTime, nil, true)))
				elseif g_server_time <= v.data.end_time then
					v.Text_time:setString(string.format(g_getStrById(2096), g_getTimeLoadString(v.data.end_time, nil, true)))
				end
			end
		end
	end
	if g_server_time >= self.timezero + self.starttime then
		if not self.schedulertime then
			self.schedulertime = g_server_time
			local reader = auction_pb.MSG_AUCTION_LIST_REQ()
			reader.action_type = self.pageindex
			NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_LIST_REQ, reader)
		elseif g_server_time - self.schedulertime > g_tab("TAB_GlobleValue", 10340, 'Value') then
			self.schedulertime = g_server_time
			local reader = auction_pb.MSG_AUCTION_LIST_REQ()
			reader.action_type = self.pageindex
			NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_LIST_REQ, reader)
		end
	end
end

function UIGuildAuction:getsort(configid)
	for ii,vv in ipairs(g_tabSrc('TAB_Auction')) do
		if vv.ItemID == configid then
			return vv.Sort
		end
	end
end

function UIGuildAuction:drawUI(reader)
	self:auctioOpened()
	self.nodes.ListView_page_1:stopAllActions()
	self.nodes.ListView_page_1:removeAllItems()
	local auction = reader.items
	--（当前成功被卖出的物品价格总和+有玩家竞拍的物品的出价总和）×（1-系统抽成百分比）% 参与当天公会BOSS活动（个人积分＞0）的公会成员总数
	local total = 0
	for i,v in ipairs(auction) do
		if v.auction_type == 1 or (v.auction_type == 2 and v.guildid == GuildCache.myGuildData.id) then
			local d
			for ii,vv in ipairs(g_tabSrc('TAB_Auction')) do
				if vv.ItemID == v.configid then
					d = vv
					break
				end
			end
			if v.is_maxprice == 1 then
				total = total + d.MaxPrice
			elseif v.bidplayer > 0 then
				total = total + d.MinimumPrice + d.AddPrice * v.bidding_count
			end
		end
	end
	total = math.floor(total * (1 - g_tab("TAB_GlobleValue", 10326, 'Value') / 100) / math.max(1,reader.guild_playernum))
	if self.pageindex == 1 then
		self.nodes.Text_reward_num:setString(total)
		self.nodes.Text_reward:show()
	else
		self.nodes.Text_reward:hide()
		self.nodes.Text_mail:show()
		self.nodes.Text_mail:setString(g_getStrById(3885))
	end
	table.sort(auction, function(a, b)
		local sa = self:getsort(a.configid)
		local sb = self:getsort(b.configid)
		if sa ~= sb then
			return sa < sb
		end
	end)
	local showitems = {}
	local shownum = 0
	for i,v in ipairs(auction) do
		local canex = false
		if self.pageindex == 1 then
			for ii,vv in ipairs(g_tabSrc('TAB_Auction')) do
				if vv.ItemID == v.configid then
					if vv.ToWorld == 1 then
						canex = true
					end
					break
				end
			end
		else
			canex = true
		end
		if v.done_time == 0 then
			if g_server_time > v.end_time + g_init_zone_time then
				print('流拍',v.id)
			elseif canex then
				shownum = shownum + 1
				table.insert(showitems, v)
			elseif g_server_time < v.end_time + g_init_zone_time  then
				shownum = shownum + 1
				table.insert(showitems, v)
				print(g_server_time, v.end_time)
				print('止拍+',v.id,g_tab("TAB_Item", v.configid, 's_Name'))
			end
		elseif canex then
			table.insert(showitems, v)
		elseif g_server_time < v.end_time + g_init_zone_time then
			shownum = shownum + 1
			table.insert(showitems, v)
			print(g_server_time, v.end_time)
			print('止拍-',v.id,g_tab("TAB_Item", v.configid, 's_Name'))
		end
	end
	self.showitems = showitems
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_page_1, -- 列表
	    num = 1, --每行多少列
	    datas = showitems, --所有数据
	    item = self.nodes.Panel_goods, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #showitems, --最大数据  应该跟auction 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #showitems -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	if shownum > 0 then
		g_createListViewItemNew(args)
	else
		self:auctioNoOpen()
	end
end

function UIGuildAuction:updateItem(item)
	local localdata
	for ii,vv in ipairs(g_tabSrc('TAB_Auction')) do
		if vv.ItemID == item.data.configid then
			localdata = vv
			break
		end
	end
	print('item.data.configid', item.data.id, item.data.guildid)
	item.ShowTime = localdata.ShowTime
	local Text_item_name = g_seekWidgetByName(item, 'Text_item_name')
	Text_item_name:setString(g_tab("TAB_Item", localdata.ItemID, 's_Name'))
	g_setLabelScale(Text_item_name)
	Text_item_name:setColor(g_convertColor(g_tab("TAB_Color",g_tab("TAB_Item", localdata.ItemID, 'Quality')+1,"s_Color")))
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	Panel_item:addChild(G_ItemAll:icon({configid = localdata.ItemID, netData = {configid = localdata.ItemID, count = localdata.Amount}}))
	g_showItemTips(Panel_item, {configid = localdata.ItemID, netData = {configid = localdata.ItemID, count = localdata.Amount}})
	local Text_state = g_seekWidgetByName(item, 'Text_state')
	local Image_mine_bg = g_seekWidgetByName(item, 'Image_mine_bg'):hide()
	if item.data.bidplayer == g_player.id then
		Text_state:setString(g_getStrById(3731))
		Text_state:setColor(g_convertColor('#008000'))
		Image_mine_bg:show()
	elseif item.data.bidplayer > 0 then
		Text_state:setString(g_getStrById(3732))
		Text_state:setColor(g_convertColor('#2D2D2B'))
	else
		Text_state:setString('')
	end
	Text_state:setVisible(item.data.done_time == 0)
	local Text_sell_out = g_seekWidgetByName(item, 'Text_sell_out')
	Text_sell_out:setString(g_getStrById(3733))
	Text_sell_out:setVisible(item.data.done_time > 0)
	local Text_time = g_seekWidgetByName(item, 'Text_time')
	item.Text_time = Text_time
	Text_time:setString('')
	local Text_once_num = g_seekWidgetByName(item, 'Text_once_num')
	Text_once_num:setString(localdata.MaxPrice)
	local Text_add_num = g_seekWidgetByName(item, 'Text_add_num')
	if item.data.bidplayer > 0 then
		Text_add_num:setString(localdata.MinimumPrice + localdata.AddPrice * (item.data.bidding_count + 1))
	else
		Text_add_num:setString(localdata.MinimumPrice)
	end
	local Button_once = g_seekWidgetByName(item, 'Button_once')
	Button_once.data = item.data
	Button_once.localdata = localdata
	Button_once.item = item
	Button_once.type = 1
	self:addTouchEventListenerWithType(Button_once, handler(self, self.getItemDataNow))
	local Button_add = g_seekWidgetByName(item, 'Button_add')
	local Text_add = g_seekWidgetByName(item, 'Text_add')
	if item.data.bidplayer > 0 then
		Text_add:setString(g_getStrById(3827))
	else
		Text_add:setString(g_getStrById(3724))
	end
	Button_add.data = item.data
	Button_add.localdata = localdata
	Button_add.item = item
	Button_add.type = 2
	self:addTouchEventListenerWithType(Button_add, handler(self, self.getItemDataNow))
	local Image_sell = g_seekWidgetByName(item, 'Image_sell')
	Image_sell:setVisible(item.data.done_time > 0)
	Image_sell:setTouchEnabled(true)
end

function UIGuildAuction:getItemDataNow(sender)
	self.nowsender = sender
	self.nowitem = sender.item
	local reader = auction_pb.MSG_AUCTION_GET_AUCTIN_ITEM_REQ()
	reader.id = sender.data.id
	NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_GET_AUCTIN_ITEM_REQ, reader)
end

function UIGuildAuction:biditem(sender)
	if self.timezero + sender.localdata.ShowTime + self.starttime > g_server_time then
		g_showTipsById(3737)
	elseif sender.localdata.MinimumPrice + sender.localdata.AddPrice * sender.data.bidding_count > g_player.diamond then
		g_showItemNotEnough(8002)
	else
		local price
		if sender.data.bidplayer == 0 then
			price = sender.localdata.MinimumPrice
		else
			price = sender.localdata.MinimumPrice + sender.localdata.AddPrice * (sender.data.bidding_count + 1)
		end
		self.bidsender = sender
		self.sureaggin = g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3742), price, g_tab("TAB_Item", sender.localdata.ItemID, 's_Name') .."*".. sender.localdata.Amount), function()
			if sender.data.bidplayer == 0 then
				local reader = auction_pb.MSG_AUCTION_REQ()
				reader.id = sender.data.id
				NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_REQ, reader)
			else
				local reader = auction_pb.MSG_AUCTION_ADDPRICE_REQ()
				reader.id = sender.data.id
				reader.bidding_count = sender.data.bidding_count
				NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_ADDPRICE_REQ, reader)
			end
		end,nil,nil,nil,nil,nil,nil,nil,nil,nil, true)
	end
end

function UIGuildAuction:onbiditem(sender)
	if self.timezero + sender.localdata.ShowTime + self.starttime > g_server_time then
		g_showTipsById(3737)
	elseif sender.localdata.MaxPrice > g_player.diamond then
		g_showItemNotEnough(8002)
	elseif sender.data.done_time > 0 then
	else
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3741), sender.localdata.MaxPrice, g_tab("TAB_Item", sender.localdata.ItemID, 's_Name') .."*".. sender.localdata.Amount), function()
			local reader = auction_pb.MSG_AUCTION_MAXPRICE_REQ()
			reader.id = sender.data.id
			NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_MAXPRICE_REQ, reader)
		end)
	end
end

function UIGuildAuction:showRecords()
	dump(self.dcauclist)
	g_openDlgWithName('UIGuildAuctionList', nil, {pageindex = self.pageindex, dcauclist = self.dcauclist})
end

function UIGuildAuction:updateallitems()
	if not self.nodes.ListView_page_1.cells then
		return
	end
	for i,v in ipairs( self.nodes.ListView_page_1.cells) do
		if v and v ~= 'nil' and v.data then
			v.data = self.showitems[i]
			self:updateItem(v)
		end
	end
end

function UIGuildAuction:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_AUCTION_GET_AUCTIN_ITEM_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.showitems) do
			if v.id == reader.item.id then
				v.bidding_count = reader.item.bidding_count
				v.done_time = reader.item.done_time
				v.player_name = reader.item.player_name
				v.is_maxprice = reader.item.is_maxprice
				v.bidplayer = reader.item.bidplayer
				v.end_time = reader.item.end_time
				self.nowitem.data = v
				self:updateItem(self.nowitem)
				if self.nowsender.type == 1 then
					self:onbiditem(self.nowsender)
				elseif self.nowsender.type == 2 then
					self:biditem(self.nowsender)
				end
				break
			end
		end

	elseif msgid == msg_pb.MSGID_AUCTION_LIST_RESP and reader.returncode == 0 then
		self.auctionreader = reader
		print('reader.action_type', reader.action_type)
		if reader.action_type == 2 then
			self.dcauclist = {}
			local allend = true
			dump(#reader.items)
			for i_,v_ in ipairs(reader.items) do
				if v_.guildid == GuildCache.myGuildData.id then
					local d = {}
					d.fgdcauc = true
					d.done_time = 0
					d.end_time = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10325, 'Value')
					d.configid = v_.configid
					table.insert(self.dcauclist, d)
					print('g_server_time', g_server_time, v_.end_time)
					if g_server_time < v_.end_time then
						allend = false
					end
				end
			end
			dump(allend)
			if allend then
				self.dcauclist = {}
			end
			dump(self.dcauclist)
		end
		if self.pageindex == 1 and reader.action_type == 2 then 
			-- 。。仅仅获取拍卖信息
		else
			if self.nodes.ListView_page_1.cells and #self.nodes.ListView_page_1.cells > 0 then
				for i,v in ipairs(self.showitems) do
					for i_,v_ in ipairs(self.auctionreader.items) do
						if v.id == v_.id then
							v.bidding_count = v_.bidding_count
							v.done_time = v_.done_time
							v.player_name = v_.player_name
							v.is_maxprice = v_.is_maxprice
							v.bidplayer = v_.bidplayer
							v.end_time = v_.end_time
							break
						end
					end
				end
				self:updateallitems()
			else
				self:drawUI(reader)
			end
		end

	elseif msgid == msg_pb.MSGID_AUCTION_RESP or msgid == msg_pb.MSGID_AUCTION_ADDPRICE_RESP then
		for i,v in ipairs(self.showitems) do
			if v.id == reader.item.id then
				v.bidding_count = reader.item.bidding_count
				v.done_time = reader.item.done_time
				v.player_name = reader.item.player_name
				v.is_maxprice = reader.item.is_maxprice
				v.bidplayer = reader.item.bidplayer
				v.end_time = reader.item.end_time
				if self.bidsender then
					self.bidsender.data = v
				end
				break
			end
		end
		self:updateallitems()
		if reader.returncode == 0 then
			if reader.item.bidplayer == g_player.id then
				g_showTipsById(3739)
			end
			if self.sureaggin then
				self.sureaggin:closeUI()
			end
		else
			local price
			if self.bidsender.data.bidplayer == 0 then
				price = self.bidsender.localdata.MinimumPrice
			else
				price = self.bidsender.localdata.MinimumPrice + self.bidsender.localdata.AddPrice * (self.bidsender.data.bidding_count + 1)
			end
			local funcDes = string.format(g_getStrById(3742), price, g_tab("TAB_Item", self.bidsender.localdata.ItemID, 's_Name') .."*".. self.bidsender.localdata.Amount)
			if self.sureaggin then
				self.sureaggin.Text_tips:setString(funcDes)
			end
			g_showTipsById(3740)
		end

	elseif msgid == msg_pb.MSGID_AUCTION_MAXPRICE_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(self.showitems) do
				if v.id == reader.item.id then
					v.bidding_count = reader.item.bidding_count
					v.done_time = reader.item.done_time
					v.player_name = reader.item.player_name
					v.is_maxprice = reader.item.is_maxprice
					v.bidplayer = reader.item.bidplayer
					v.end_time = reader.item.end_time
					break
				end
			end
			self:updateallitems()
			g_showTipsById(3738)
		else
			g_showTipsById(3744)
		end
	end
end

return UIGuildAuction