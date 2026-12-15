
local UIActivityEggReward = class("UIActivityEggReward", UIBase)

function UIActivityEggReward:onInit()
	self.csbPath = "res/ccs/UIActivityEggReward.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.chooseitem = ActivityCache.EggData.chooseitem
	self.EggData = ActivityCache.EggData
	self.bigRounds = 0
	dump(self.EggData.rounds)
	self.ListView_choose = g_seekWidgetByName(self._root,"ListView_choose")
	self.Panel_rebate_item_0 = g_seekWidgetByName(self._root,"Panel_rebate_item_0")
	self.ListView_choose_item = g_seekWidgetByName(self._root,"ListView_choose_item")
	self.Button_confirm = g_seekWidgetByName(self._root,"Button_confirm",handler(self,self.setBigReward))
	self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_44.png",self)
	dump(self.EggData.bigreward)
	local Quality = {6,5,4,3,2,1}
	for i,v in ipairs(self.EggData.bigreward) do
		v.Quality = g_tab("TAB_Item",v.itemid,"Quality")
	end
	table.sort( self.EggData.bigreward,function(a,b)
		-- return g_sort_table_min(a,b,{"rounds","Quality","id"})
		if a.rounds ~= b.rounds then
			return a.rounds <b.rounds
		end
		if a.Quality ~= b.Quality then
			return a.Quality >b.Quality
		end
		if a.id ~= b.id then
			return a.id <b.id
		end
	end )
	self.data = {}
	for i,v in ipairs(self.EggData.bigreward) do
		self.data[v.rounds] = self.data[v.rounds] or {}
		table.insert( self.data[v.rounds],v )
	end
	self.round = {1,2,3}
	self:choose_BigReward()

end

function UIActivityEggReward:choose_BigReward( sender_choose )
	
	local num = 4
	local boder = 0 
	local layout = nil
	local margin = self.ListView_choose:getItemsMargin()
	local allMargin = (#self.EggData.bigreward - 1)*margin
	self.ListView_choose:removeAllItems()
	local _size = self.Panel_rebate_item_0:getContentSize()
	local itemWidth = self.Panel_rebate_item_0:getContentSize().width
	local itemHeight = self.Panel_rebate_item_0:getContentSize().height
	local listViewWidth = self.ListView_choose:getContentSize().width
	for i,v in ipairs(self.EggData.bigreward) do
		-- if i%3 == 1 then
			-- local list = self.nodes.Panel_item_all:clone()
			
			-- list:setContentSize(list:getContentSize().width,list:getContentSize().height*math.ceil( #v/num ))
			-- local margin = list:getItemsMargin()
		-- end
			-- for i_,v_ in ipairs(v) do
				if v.rounds > self.bigRounds then
					self.bigRounds = v.rounds
				end
				local item = self.Panel_rebate_item_0:clone()

				if boder == 0 then
					boder = (listViewWidth - num*itemWidth) / (num )
				end

				if i % num  == 1 then
					layout = ccui.Layout:create()
					layout:setContentSize(listViewWidth,itemHeight)
				end

				local index = i%num
				if i % num == 0 then
					index = num
				end

				local addX = (itemWidth - item:getContentSize().width)/2 - 1
				local addY = (itemHeight - item:getContentSize().height)/2 + 1
				item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)

				local Image_lockback = g_seekWidgetByName(item,"Image_lockback")
				local Image_now_select = g_seekWidgetByName(item,"Image_now_select")
				local Image_4 = g_seekWidgetByName(item,"Image_4")
				local Panel_item = g_seekWidgetByName(item,"Panel_item")
				local Text_itemname = g_seekWidgetByName(item,"Text_itemname"):setString(string.format(g_getStrById(2115),v.rounds))
				item.lock = false
				if (self.EggData.getbigreward ~= 1 and v.rounds > self.EggData.rounds) or (self.EggData.getbigreward == 1 and v.rounds > self.EggData.rounds + 1) then
					Image_lockback:show()
					item.lock = true
					Image_4:hide()
					Image_now_select:hide()
				else
					Image_lockback:hide()
					if v.id == self.chooseitem then
						Image_4:show()
					else
						Image_4:hide()
					end
		
					if v.id == ActivityCache.EggData.chooseitem then
						Image_now_select:show()
						self.item = item
					else
						Image_now_select:hide()
					end
				end
		
				for k,m in pairs(self.EggData.getbigrewardid) do
					if m == v.id then
						Image_lockback:show()
						item.lock = true
					end
				end
				
				local nitem = G_ItemAll:icon({configid = v.itemid,netData = {count = v.itemnum}})
				Panel_item:addChild(nitem)
				item.chooseid = v.id
				layout:addChild(item)
				-- g_showItemTips(Panel_item,{configid = v.itemid})
				-- local x = (i-1)*(item:getContentSize().width)
				-- local x = (i-1)*(item:getContentSize().width + margin +20) + boder
				-- item:setAnchorPoint(0, 0)
				-- item:setPosition(cc.p(x,0))
				
				if not layout:getParent() then
					self.ListView_choose:pushBackCustomItem(layout)
				end
				
				item:onTouch(function(event)
					if event.name == "began" then
						AudioUtils.playButtonEffect()
						self.itemPanel = item
						self.itemPanel.configid = v.itemid
						self.up_touch = true
						self.up_time = os.time() + 1
						
					elseif event.name == "ended" then
							self.up_touch = false
						if  self.up_time -os.time() >0.1  then
							-- self:heroLvUp()
							self:choose(item)
						end
					elseif event.name == "cancelled" then
						self.up_touch = false
					end
				end)
			-- end
			-- self.ListView_choose:pushBackCustomItem(list)
		
	end

end

function UIActivityEggReward:update()
	if self.up_touch and os.time() - self.up_time >0  then
		local itemData = g_tab("TAB_Item",self.itemPanel.configid)  
    
		local d = table.clone( itemData)
		d.configid = self.itemPanel.configid
		g_openDlgWithName("UITipsItem",DlgManager._border,d)
		self.up_touch = false
		self.up_time = os.time() + 0.1
	end
	
end

function UIActivityEggReward:choose( sender )
	if sender.lock then
		return
	end
	self.chooseitem = sender.chooseid
	
	print("===",sender.chooseid)
	self.Button_confirm.chooseitem = sender.chooseid
	-- self:choose_BigReward({_type = 1})
	if self.item then
		g_seekWidgetByName(self.item,"Image_4"):hide()
	end
	g_seekWidgetByName(sender,"Image_4"):show()
	-- g_seekWidgetByName(sender,"Image_2"):hide()
	self.item = sender
end

function UIActivityEggReward:selectItem()
	if self.item then
		-- body
	end
end

function UIActivityEggReward:setBigReward( sender )
	if not sender.chooseitem then
		self:close()
		return
	end
	-- if self.EggData.getbigreward == 1 and self.bigRounds == self.EggData.rounds then
	-- 	self:close()
	-- 	return
	-- end
	local reader = activity_pb.MSG_ACTIVITY_TWISTEDEGGCHOOSE_REQ()
	reader.chooseitem = sender.chooseitem
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TWISTEDEGGCHOOSE_REQ, reader)
end

function UIActivityEggReward:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TWISTEDEGGCHOOSE_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TWISTEDEGGINFO_REQ)
			self:close()
		end
	end
end

return UIActivityEggReward