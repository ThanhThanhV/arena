
local UIBag = class("UIBag",UIBase)

function UIBag:onInit()
	self.csbPath = "res/ccs/UIBag.csb"
	self:createNode()

	self.selectPage = self._args.selectPage or 1
	self.ListView_wide = g_seekWidgetByName(self._root,"ListView_wide")

	self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip")
	self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Button_open = g_seekWidgetByName(self._root,"Button_open",handler(self,self.oneKeyOpen))
	self.btns = {}
	if g_is_ios_check then
		g_seekWidgetByName(self._root,"Button_1",handler(self,self.close))
		self.btnEquip = g_seekWidgetByName(self._root,"Button_type_1",handler(self,self.iosPageFuc))
		self.btnEquip.buttontype = 1
		self.btnItem = g_seekWidgetByName(self._root,"Button_type_2",handler(self,self.iosPageFuc))
		self.btnItem.buttontype = 2
		self.selectPage = 0
		self.btns = {self.btnEquip,self.btnItem}
		self:iosPageFuc(self.btnEquip)
		return
	end
	local pageindex = {1,2,3,4,6,5,7}

	for i=1,7 do
		local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectPageFunc))
		if i <= 4 then
			if g_is_ios_check then
				if i <= 2 then
					btn.index = i
					table.insert( self.btns, btn)
				else
					btn:setTag(8888 * i)
					self.nodes.ListView_wide:removeChildByTag(8888 * i)
				end
			else
				btn.index = i
				table.insert( self.btns, btn)
			end
		elseif i == 5 then
			local tre = g_tab('TAB_TreasureRule', 1)
			local trenum = function()
				for i,v in ipairs(ItemCache.itemInfo) do
					if g_tab("TAB_Item", v.configid, 'ButtonType') == 6 then
						return true
					end
				end
			end
			if (g_player.lv >= tre.OpenLv and g_player.worldLv >= tre.OpenWorldLv) or trenum() then
				btn.index = i
				table.insert( self.btns, btn)
			else
				btn:setTag(9999)
				self.nodes.ListView_wide:removeChildByTag(9999)
			end
		elseif i == 6 then
			if g_tab("TAB_GlobleValue", 10292, 'Value') and g_player.lv >= g_tab("TAB_GlobleValue", 10292, 'Value') then
				btn.index = i
				table.insert( self.btns, btn)
			else
				btn:setTag(8888)
				self.nodes.ListView_wide:removeChildByTag(8888)
			end
		elseif i == 7 then
			local exclnum = function()
				for i,v in ipairs(ItemCache.itemInfo) do
					if g_tab("TAB_Item", v.configid, 'ButtonType') == 7 then
						return true
					end
				end
			end
			if exclnum() or (g_tab("TAB_GlobleValue", 10441, 'Value') and g_player.lv >= g_tab("TAB_GlobleValue", 10441, 'Value')) then
				btn.index = i
				table.insert( self.btns, btn)
			else
				btn:setTag(10441)
				self.nodes.ListView_wide:removeChildByTag(10441)
			end
			-- if g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') or exclnum() then
			-- 	btn.index = i
			-- 	table.insert( self.btns, btn)
			-- else
				
			-- end
		end
		if btn then
			btn.index = i
			btn.buttontype = pageindex[i]
		end
	end
	if #self.btns > 4 then
		-- self.nodes.ListView_wide:setTouchEnabled(true)
		self.nodes.Image_arrows_1:show()
		self.nodes.Image_arrows_2:show()
		self:addTouchEventListenerWithType(self.nodes.Image_arrows_1, handler(self, self.changeArrow))
		self:addTouchEventListenerWithType(self.nodes.Image_arrows_2, handler(self, self.changeArrow))
	else
		-- self.nodes.ListView_wide:setTouchEnabled(false)
		self.nodes.Image_arrows_1:hide()
		self.nodes.Image_arrows_2:hide()
	end
	self.nodes.ListView_wide:refreshView()
	self.isFirstIn = true

	
	self.Button_sell = g_seekWidgetByName(self._root,"Button_sell",handler(self,self.sell))
	self.Button_piece = g_seekWidgetByName(self._root,"Button_piece",handler(self,self.heCheng))
	self.Button_piece:hide()
	self.Button_sell:hide()
	self.Button_tre_get = g_seekWidgetByName(self._root,"Button_tre_get",handler(self,self.treGet))
	self.Button_tre_get:hide()
	self.Text_sell = g_seekWidgetByName(self._root,"Text_sell")
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_BAG_REQ)

	self:addReddot(self.__cname, self.nodes.Button_type_3, -12, -14, ItemCache.reddotPieceMain, 1)
	-- self:addReddot(self.__cname, self.nodes.Button_type_2, -12, -14, ItemCache.reddotSkinPieceMain, 1)
	-- 
	self:selectPageFunc(g_seekWidgetByName(self._root,"Button_type_"..self.selectPage))

	if self.selectIndex > 4 then
		local innerx = math.floor(self.nodes.ListView_wide:getInnerContainer():getPositionX())
		local padwid = self.nodes.ListView_wide:getInnerContainer():getContentSize().width - self.nodes.ListView_wide:getContentSize().width
		local eachwidth = padwid / (#self.btns - 4)
		self.nodes.ListView_wide:getInnerContainer():setPositionX(innerx - math.min(eachwidth, padwid + innerx) * (self.selectIndex - 4))
	end
	self:showReddot()
end

function UIBag:iosPageFuc(sender)
	if sender.buttontype == self.selectPage then
		return
	end
	self.selectPage = sender.buttontype
	self:updatePageBtns()
	if sender == self.btnEquip then

	else

	end
	self:drawListIosCheke()

end

function UIBag:oneKeyOpen()
	g_openDlgWithName("UISureAgain"):setData( g_getStrById(4777) , function( ... )
		if not next(self.dataType3001) then
			return
		end
		local reader = item_pb.MSG_ITEM_OPEN_BACKPACK_REQ()
		for i,v in ipairs(self.dataType3001) do
			local Item = reader.id:add()
			Item.itemid = v.id
			Item.count = v.count
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_OPEN_BACKPACK_REQ,reader)
	end)
end

function UIBag:onMessage(msgId,reader)
	if  msgId == msg_pb.MSGID_ITEM_BAG_RESP  then
		if reader.returncode == 0 then
			self.data = {}
			for i,v in ipairs(reader.item) do
				if v.configid then
					local data = g_tab("TAB_Item",v.configid)
					local heroid = ItemCache.getItemInfo(v.id).heroid
					if data.ButtonType == 5 then
						if v.count == 1 and heroid ~= 0 then
						else
							self.data[i] = {Sequence = data.Sequence,score = v.score, refinelv = v.refinelv, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
						end
					elseif heroid ~= 0 then
					elseif data.ItemType ==  10000 then  --活动隐藏道具
					elseif data.ButtonType ~= 0  then
						self.data[i] = {Sequence = data.Sequence,score = v.score, refinelv = v.refinelv, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
					end
				end
			end
		end
	elseif  msgId == msg_pb.MSGID_ITEM_SINGLE_SELL_RESP  then
		if reader.returncode == 0 then
            self:drawListView()
            -- self:showReddot()
		end	
	elseif msgId == msg_pb.MSGID_ITEM_COMPOSE_RESP then
		if reader.returncode == 0 then
			local rward = {}
			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid = v.configid
				data.count = v.count
				table.insert( rward,data )
			end
			g_openDlgWithName("UIReward",nil,rward)
			self:drawListView()
			-- self:showReddot()
		end	
	elseif msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_RESP and reader.returncode == 0 then
		self:drawListView()
	elseif msgId == msg_pb.MSGID_ITEM_COMPOSE_RUNE_RESP then
		if reader.returncode == 0 then
            self:drawListView()
            -- self:showReddot()
		end	
		
	elseif msgId == msg_pb.MSGID_ITEM_SELL_RESP then
		-- printLog(reader)	
		local rward = {}
		-- for i,v in ipairs(reader.award) do
			local data = {}
			data.configid = 8001
			data.count = reader.gold
			table.insert( rward,data )
		-- end
		g_openDlgWithName("UIReward",nil,rward)
		self:drawListView()
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
		if reader.returncode == 0 then
			self:drawListView()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_HERO_BEREBORN_PREVIEW_RESP then
		if reader.returncode == 0 then
			self:drawListView()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_HERO_CHANGE_RESP then
		if reader.returncode == 0 then
			self:drawListView()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_HERO_BEREBORN_RESP then
		if reader.returncode == 0 then
			self:drawListView()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UNLOCK_FRAME_RESP then
        if reader.returncode ==  0 then
			self:drawListView()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_ITEM_USE_RESP	then
		if reader.returncode ==  0 then
			self:drawListView()
			-- self:showReddot()
			if self.isOneKey3001 then

			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UNLOCK_TITLE_RESP then
        if reader.returncode == 0 then
			self:drawListView()
			-- self:showReddot()
        end	
    elseif msgId == msg_pb.MSGID_ITEM_OPEN_BACKPACK_RESP then
    	g_award(reader)
    	self:drawListView()
    elseif msgId == msg_pb.MSGID_ITEM_SKIN_RESP then
    	if reader.returncode == 0 then
	    	self:drawListView()
			-- self:showReddot()
		end
	-- elseif msgId == msg_pb.MSGID_ITEM_UPDATE_RESP and reader.returncode == 0 then
	-- 	self:drawListView()
	-- 	self:showReddot()
	-- elseif msgId == msg_pb.MSGID_ITEM_DELETE_RESP and reader.returncode == 0 then
	-- 	self:drawListView()
	-- 	self:showReddot()
	-- elseif msgId == msg_pb.MSGID_ITEM_CREATE_RESP and reader.returncode == 0 then
	-- 	self:showReddot()
	-- 	self:drawListView()
	elseif msgId == msg_pb.MSGID_SKIN_RESOLVE_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_SKIN_UPLV_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_TREASURE_SELL_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot() 
	elseif msgId == msg_pb.MSGID_TREASURE_EXCHANGE_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot() 
	elseif msgId == msg_pb.MSGID_TREASURE_SYNTHESIS_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot() 
	elseif msgId == msg_pb.MSGID_TREASURE_REPLACE_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot() 
	elseif msgId == msg_pb.MSGID_TREASURE_WASH_RESP and reader.returncode == 0 then
		self:drawListView()
		-- self:showReddot() 
	elseif msgId == msg_pb.MSGID_ITEM_REFINE_RESP then	
		self:drawListView()
	elseif msgId == msg_pb.MSGID_CARD_UP_STAR_RESP and reader.returncode == 0 then
		self:drawListView()
	elseif msgId == msg_pb.MSGID_CARD_DELETE_RESP and reader.returncode == 0 then
		self:drawListView()
	elseif msgId == msg_pb.MSGID_ORBMENT_GEMCOMPOSE_RESP and reader.returncode == 0  then
		self:drawListView()
	end
end

function UIBag:treGet()
	local jump, open = g_checkCanJump(124)
	if jump then
		g_openDlgWithName('UIWar', DlgManager._ui)
	end
end

function UIBag:changeArrow(sender)
	local innerx = math.floor(self.nodes.ListView_wide:getInnerContainer():getPositionX())
	local padwid = self.nodes.ListView_wide:getInnerContainer():getContentSize().width - self.nodes.ListView_wide:getContentSize().width
	local eachwidth = padwid / (#self.btns - 4)
	print('innerx, padwid, eachwidth')
	print(innerx, padwid, eachwidth)
	local minpageindex = 1
	local maxpageindex = 1
	for i,v in ipairs(self.btns) do
		if v.index < minpageindex then
			minpageindex = v.index
		end
		if v.index > maxpageindex then
			maxpageindex = v.index
		end
	end
	if sender == self.nodes.Image_arrows_1 then -->
		if innerx > -padwid then
			self.nodes.ListView_wide:getInnerContainer():setPositionX(innerx - math.min(eachwidth, padwid + innerx))
		end
		if self.selectIndex < maxpageindex then
			for i,btn in ipairs(self.btns) do
				if btn.index > self.selectIndex then
					self:selectPageFunc(btn)
					break
				end
			end
		end
	else
		if innerx < 0 then
			self.nodes.ListView_wide:getInnerContainer():setPositionX(innerx + math.min(eachwidth, -innerx))
		end
		if self.selectIndex > minpageindex then
			for i,btn in ipairs(self.btns) do
				local btn = self.btns[#self.btns + 1 - i]
				if btn.index < self.selectIndex then
					self:selectPageFunc(btn)
					break
				end
			end
		end
	end
	-- local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectPageFunc))
	-- if self.selectPage == sender.index then
	-- 		return
	-- 	end
	-- end
	-- self.isFirstIn = false
	-- self.selectPage = sender.index 
end

function UIBag:getItemNode()
	local guildData = g_tab("TAB_Guide",g_learn_id)
		local  heroId = guildData.u_ExecuteScript[1] 
		for i,v in ipairs(self.ListView_equip.cells) do
			print("v.data.configid ,heroId",v.data.configid ,heroId)
			if v.data.configid == heroId then
				return v
			end
		end
			
end

function UIBag:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if v.buttontype == self.selectPage then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(255,232,115))
		else
			-- self.selectPage = v.index
			v:setBright(true)
			g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(255,255,255))
		end
	end
end

function UIBag:selectPageFunc(sender)
	if sender.index  == 3 then
		g_checkLearnTaskEnd(true)
	end
	if sender.buttontype == 6 then
		self.nodes.Button_tre_get:show()
	else
		self.nodes.Button_tre_get:hide()
	end
	if self.isFirstIn then
	else
		if self.selectPage == sender.buttontype then
			return
		end
	end
	self.isFirstIn = false
	self.selectPage = sender.buttontype 
	self.selectIndex = sender.index 
	-- self:updatePage()
	
	self:updatePageBtns()
	self:drawListView()
end

function UIBag:drawListIosCheke()
	print("1111111111111111111111111111111111")
	self.ListView_equip:stopAllActions()
	self.ListView_equip:removeAllItems()
	self.data = table.clone(ItemCache.itemInfo)
	for i,v in ipairs(self.data) do
		local data = g_tab("TAB_Item",v.configid)
		if ItemCache.getItemInfo(v.id).heroid ~= 0  then
		elseif data.ItemType ==  10000 then  --活动隐藏道具
		else	
			if data.ButtonType ~= 0  then
				self.data[i] = {Sequence = data.Sequence,score = v.score, refinelv = v.refinelv, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
				
			end
		end
	end
	
	if #self.data == 0 then
		return 
	end
	local datas = {}
	for i,v in ipairs(self.data) do
		if v.type == self.selectPage then
			
			table.insert( datas, v )
		end
	end
	self.typeData = datas
	if #datas == 0  then
		return 
	end
	print('self.selectPage', self.selectPage)
	if self.selectPage ~= 3  then
		table.sort( datas,function(a,b)
			return g_sort_table_max(a,b,{"Quality","Sequence","count","id"})
		end)
	end
	local maxNum = #datas
	local num = 5
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_equip, -- 列表
	    num = 5, --每行多少列
	    datas = datas, --所有数据
	    item = self.Panel_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIBag:drawListView(  )
	print("1111111111111111111111111111111111")
	self.ListView_equip:stopAllActions()
	self.ListView_equip:removeAllItems()
	self.Button_sell:hide()
	self.Button_piece:hide()
	if self.selectPage == 3 or self.selectPage == 6 or self.selectPage == 1 or self.selectPage == 5 then
		self.Button_sell:show()
		if self.selectPage == 3 then
			self.Button_piece:show()
			self.Text_sell:setString(g_getStrById(94))
		elseif self.selectPage == 5 then
			self.Text_sell:setString(g_getStrById(3370))
		else
			self.Text_sell:setString(g_getStrById(60))	
		end
	end
	dump(self.selectPage)
	self.Button_open:setVisible(self.selectPage == 2)

	
	self.data = table.clone(ItemCache.itemInfo)
	self.dataType3001 = {}
	for i,v in ipairs(self.data) do
		local data = g_tab("TAB_Item",v.configid)
		local heroid = ItemCache.getItemInfo(v.id).heroid
		if data.ButtonType == 5 then
			if v.count == 1 and heroid ~= 0 then
			else
				self.data[i] = {Sequence = data.Sequence,score = v.score, refinelv = v.refinelv, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
			end
		elseif heroid ~= 0 then
		elseif data.ItemType ==  10000 then  --活动隐藏道具
		elseif data.ButtonType ~= 0  then
			self.data[i] = {Sequence = data.Sequence,score = v.score, refinelv = v.refinelv, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
		end
		if data.ItemType == 3001 then
			table.insert(self.dataType3001,v)
		end

	end
	if #self.dataType3001 <= 0 then
		g_gray(self.Button_open)
	else
		g_disGray(self.Button_open)
	end

	if #self.data == 0 then
		return 
	end
	local datas = {}
	for i,v in ipairs(self.data) do
		if v.type == self.selectPage then
			
			table.insert( datas, v )
		end
	end
	self.typeData = datas
	if self.selectPage == 3 then
		print(self.selectPage,"______page_____")
		-- dump(datas)
	end
	if #datas == 0  then
		return 
	end
	print('self.selectPage', self.selectPage)
	if self.selectPage ~= 3  then
		if self.selectPage == 4 then
			table.sort( datas,function(a,b)
				return g_sort_table_max(a,b,{"Quality","refinelv","score"})
			end )
		elseif self.selectPage == 5 then
			table.sort( datas,function(a,b)
				return g_sort_table_max(a,b,{"Quality","star","configid"})
			end )
		else
			table.sort( datas,function(a,b)
				return g_sort_table_max(a,b,{"Quality","Sequence","count","id"})
				-- if a.Sequence ~= b.Sequence then
					-- return a.Sequence > b.Sequence
				-- end
			end )
		end
	elseif self.selectPage == 3 then
		-- table.sort( datas,function(a,b)
		-- 	-- return g_sort_table_max(a,b,{"Quality",})
		-- 	-- if a[v] ~= b[v] then
		-- 	-- 	return a[v] > b[v]
		-- 	-- end
			
		-- end )
	end
	local maxNum = #datas
	local num = 5
	-- local boder = 0
	-- local layout = nil
	-- local drawNum = math.max(maxNum,#datas)
	-- if drawNum%num ~= 0 then
	-- 	drawNum = drawNum + (num - drawNum%num)
	-- end
	-- if #datas >maxNum then
		-- maxNum = #datas
	-- end
	print(self.selectPage,"______page_____")
	if  self.selectPage == 3 then
		-- dump(datas)
		print("_____________")
		for i,v in ipairs(datas) do
			local heroData = g_tab("TAB_Item",v.configid)
			if #heroData.u_ComposeID > 0 and v.count>=heroData.u_ComposeID[2] then
				v.sort = 100
			else
				v.sort = 0	
			end
			v.Sequence = heroData.Sequence
			
		end
		table.sort( datas,function(a,b)
			return g_sort_table_max(a,b,{"sort","Sequence"})
		end )

		local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_equip, -- 列表
		    num = 5, --每行多少列
		    datas = datas, --所有数据
		    item = self.Panel_shards, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #datas, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
		-- g_createListViewItem(self.ListView_equip,self.ListView_equip,num,datas,self.Panel_shards,handler(self,self.updateItem),maxNum,nil,nil,nil,nil,nil,nil, nil, true)
	else
			local args = {
			    parentUI = self, -- 父节点
			    listView = self.ListView_equip, -- 列表
			    num = 5, --每行多少列
			    datas = datas, --所有数据
			    item = self.Panel_item, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #datas, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
		-- g_createListViewItem(self.ListView_equip,self.ListView_equip,num,datas,self.Panel_item,handler(self,self.updateItem),maxNum,nil,nil,nil,nil,nil,nil, nil, true)
	end	

end


function UIBag:updateItem(item)
	local _root = item
	local data = item.data
	local allDatas = item.allDatas
	if not _root or not data then
		if self.selectPage == 3 then
			g_seekWidgetByName(item,"Panel_shards_num"):hide()
		end
		return
	end
	if not allDatas then
		return
	end
	if self.selectPage == 3 then
		-- dump(data)
		local Text_heroshards_num = g_seekWidgetByName(_root,"Text_heroshards_num"):show()
		local LoadingBar_num = g_seekWidgetByName(_root,"LoadingBar_num"):show()
		local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		local Panel_heroitem = g_seekWidgetByName(_root,"Panel_heroitem")
		Panel_heroitem:addChild(nitem)
		local heroData = g_tab("TAB_Item",data.configid)
				-- g_seekWidgetByName(item,"Panel_shards_num"):hide()

		-- if not data then
		-- 	Text_heroshards_num:hide()
		-- 	LoadingBar_num:hide()
		-- end
		Text_heroshards_num:setString(data.count.."/"..heroData.u_ComposeID[2])
		LoadingBar_num:setPercent(100*data.count/heroData.u_ComposeID[2])	
	else
		local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		local itemData = g_tab("TAB_Item",data.configid)
		if math.floor(itemData.ItemType/1000) == 3   then
			nitem:showUse()
		elseif itemData.ItemType == 4052 or itemData.ItemType == 10000 then
			nitem:showUse()
        end
		_root:addChild(nitem)
		-- nitem:setPositionY(20)
	end
	_root.allDatas = allDatas
	_root.data = data
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.touchItemFunc))

	if self.selectPage == 3 then
		self:addSingleReddot(_root,-6,-13,function ()
			return ItemCache.reddotPieceCompose(nil,data.data.id)
		end)
	elseif self.selectPage == 2 then
		-- self:addSingleReddot(_root,-6,-13,function ()
		-- 	return ItemCache.reddotPieceCompose(nil,data.data.id)
		-- end)
	end


end

function UIBag:sell()
	if self.selectPage == 3 then
		-- g_showTipsById(161)
		g_openDlgWithName("UIBagSellHero",nil,self.typeData)
	elseif self.selectPage == 6 then
		local jump, open = g_checkCanJump(155)
		if jump then
			g_openDlgWithName("UIBagSellGod",nil,self.selectPage)
		end
	elseif self.selectPage == 1 then
		g_openDlgWithName("UIBagSellEquip",nil,self.selectPage)	
	elseif self.selectPage == 5 then
		g_openDlgWithName("UIBagSellDuelCard",nil,self.selectPage)	
	end
end

function UIBag:heCheng()
	local tData = os.date("*t",g_server_time)
	local set = GameUserDefault.getString(g_player.id..tData.yday)
	if set and set == 'true' then
		if not self.nodes.Button_type_3.imagePush:isVisible() then
			g_showTipsById(3878)
		else
			NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_REQ)
		end
	else
		g_openDlgWithName("UIBagHeroPiece")
	end
end

function UIBag:touchItemFunc(sender)
	local data = table.clone(sender.data)
	data.showUse = true
	if data.type == 1 then
		g_openDlgWithName("UITipsEquip",nil,data)
	elseif data.type == 2 or data.type == 3 then
		if math.floor(g_tab("TAB_Item",data.configid).ItemType/1000) == 2 then
			dump(data)
			if #g_tab("TAB_Item",data.configid).u_ComposeID > 0 then --指定皮肤碎片
				g_openDlgWithName("UITipsItem",nil,data)
			elseif #g_tab("TAB_Item",data.configid).u_SkinID == 0 then --通用皮肤碎片
				g_openDlgWithName("UITipsItem",nil,data)
			else
				g_openDlgWithName('UIMyHeroSkinMax', nil, {configid = g_tab("TAB_Item",data.configid, 'u_SkinID')[1], id = data.data.id, itemid = data.configid})
			end
		elseif g_tab("TAB_Item",data.configid).ItemType == 3004 then
			g_openDlgWithName("UISupoortOpenSure",nil,data)
		else
			g_openDlgWithName("UITipsItem",nil,data)
		end
	elseif data.type == 4 then
		-- dump(data)
		g_openDlgWithName("UITipsRunes",nil,data)	
	elseif data.type == 5 then
		-- dump(data)
		g_openDlgWithName("UITipsDuelCard",nil,data)	
	elseif data.type == 6 then
			
		g_openDlgWithName("UITipsTreasure",nil,data)	
	elseif data.type == 7 then
		-- local d = orbmentCache.getForceData(data.configid)
		-- dump(d)
        g_openDlgWithName("UITipsGems", nil, {grid = orbmentCache.getOrbData(data.configid)})
		-- for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
		-- 	if v.u_ActivateCost[1] == data.configid then
		-- 		local excldata = ExclusiveCache.getExclusive(0, v.id)
		-- 		g_openDlgWithName("UITipsHeroUnique",nil, {item = excldata, inpak = true, data = data})
		-- 		break
		-- 	end
		-- end
	end
end

function UIBag:releaseChildren()
	self.ListView_equip:stopAllActions()
	self.ListView_equip:removeAllItems()
end

return UIBag