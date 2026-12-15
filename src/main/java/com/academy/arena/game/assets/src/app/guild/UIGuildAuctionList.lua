--公会拍卖行
local UIGuildAuctionList = class("UIGuildAuctionList", UIBase)

function UIGuildAuctionList:onInit()
	self.csbPath = 'res/ccs/UIGuildAuctionList.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	dump(self._args.dcauclist)
	self._args.dcauclist = self._args.dcauclist or {}
	local reader = auction_pb.MSG_AUCTION_RECORD_REQ()
	reader.action_type = self._args.pageindex
	NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_RECORD_REQ, reader)
	if self._args.pageindex == 1 then
		if #self._args.dcauclist > 0 then
		else
			local reader = auction_pb.MSG_AUCTION_RECORD_REQ()
			reader.action_type = self._args.pageindex + 1
			NetWorkManager.sendMsg(msg_pb.MSGID_AUCTION_RECORD_REQ, reader)
		end
	end
end

function UIGuildAuctionList:updateItem(item)
	local localdata
	for i,v in ipairs(g_tabSrc('TAB_Auction')) do
		if v.ItemID == item.data.configid then
			localdata = v
		end
	end
	print('item.data.done_time', item.data.done_time, item.data.guildid)
	local Image_back1 = g_seekWidgetByName(item, 'Image_back_1')
	Image_back1:setVisible(item.index%2 == 0)
	local Image_back2 = g_seekWidgetByName(item, 'Image_back_2')
	Image_back2:setVisible(item.index%2 == 1)
	local Text_time_1 = g_seekWidgetByName(item, 'Text_time')
	if item.data.done_time > 0 then
		Text_time_1:setString(os.date("%m-%d %H:%M", item.data.done_time))
	else
		Text_time_1:setString(os.date("%m-%d %H:%M", item.data.end_time))
	end
	local Text_goods_1 = g_seekWidgetByName(item, 'Text_goods')
	Text_goods_1:setString(g_tab("TAB_Item", localdata.ItemID, 's_Name')..'*'..localdata.Amount)
	Text_goods_1:setColor(g_convertColor(g_tab("TAB_Color",g_tab("TAB_Item", localdata.ItemID, 'Quality')+1,"s_Color")))
	local Text_name_1 = g_seekWidgetByName(item, 'Text_name')
	if item.data.maucitem then
		Text_name_1:setString(g_getStrById(517))
	elseif item.data.fgdcauc then
		Text_name_1:setString(g_getStrById(517))
	elseif item.data.player_name ~= "" then
		Text_name_1:setString(item.data.player_name)
	else
		Text_name_1:setString(g_getStrById(517))
	end
	local Text_auction_1 = g_seekWidgetByName(item, 'Text_auction')
	Text_auction_1:setVisible(item.data.player_name == '')
	local Text_num_1 = g_seekWidgetByName(item, 'Text_num')
	Text_num_1:setString(item.data.done_price)
	local Text_price_1 = g_seekWidgetByName(item, 'Text_price')
	local Image_currency = g_seekWidgetByName(item, 'Image_currency')
	if item.data.fgdcauc then
		Image_currency:hide()
		Text_num_1:setString('')
		Text_price_1:setString('')
		Text_auction_1:setString(g_getStrById(3655))
		Text_auction_1:setVisible(true)
	elseif item.data.is_maxprice > 0 then
		Text_price_1:setString(g_getStrById(3654))
	elseif item.data.player_name ~= "" then
		Text_price_1:setString(g_getStrById(3653))
	else
		if self._args.pageindex == 1 then
			if item.data.maucitem then
				Text_auction_1:setString(g_getStrById(3655))
			else
				if localdata.ToWorld == 1 then
					Text_auction_1:setString(g_getStrById(3655))
				else
					Text_auction_1:setString(g_getStrById(3828))
				end
			end
		else
			Text_auction_1:setString(g_getStrById(3828))
		end
		Image_currency:hide()
		Text_num_1:setString('')
		Text_price_1:setString('')
	end
end

function UIGuildAuctionList:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_AUCTION_RECORD_RESP and reader.returncode == 0 then
		print('reader.action_type', reader.action_type)
		local records = {}
		if self._args.pageindex == 1 then
			if self.records then
				for i,v in ipairs(reader.records) do
					if GuildCache.myGuildData.id == v.guildid then
						local r = {}
						r.maucitem = true
						r.done_time = v.done_time
						r.auction_type = v.auction_type
						r.configid = v.configid
						r.count = v.count
						r.done_price = v.done_price
						r.player_name = v.player_name
						r.is_maxprice = v.is_maxprice
						r.guildid = v.guildid
						r.end_time = v.end_time
						table.insert(self.records, r)
					end
				end
				records = self.records
			else
				self.records = {}
				for i,v in ipairs(reader.records) do
					table.insert(self.records, v)
				end
				if #self._args.dcauclist > 0 then
					for i,v in ipairs(self._args.dcauclist) do
						table.insert(self.records, v)
					end
					records = self.records
				else
					return
				end
			end
		else
			for i,v in ipairs(reader.records) do
				table.insert(records, v)
			end
		end
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_list, -- 列表
		    num = 1, --每行多少列
		    datas = records, --所有数据
		    item = self.nodes.Panel_record, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #records, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #records -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		table.sort(records, function(a, b)
			local timea = a.done_time
			if timea == 0 then
				timea = a.end_time
			end
			local timeb = b.done_time
			if timeb == 0 then
				timeb = b.end_time
			end
			if timeb ~= timea then
				return timea > timeb
			end
		end)
		g_createListViewItemNew(args)
	end
end

return UIGuildAuctionList