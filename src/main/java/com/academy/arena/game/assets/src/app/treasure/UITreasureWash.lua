local UITreasureWash = class('UITreasureWash', UIBase)

function UITreasureWash:onInit()
	self.csbPath = 'res/ccs/UITreasureWash.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_148.png",self)

	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_wash, handler(self, self.washFunc))
	self:addTouchEventListenerWithType(self.nodes.Button_save, handler(self, self.saveFunc))
	self:addTouchEventListenerWithType(self.nodes.Button_wash_tips, handler(self, self.showtips))
	self.tredata = ItemCache.getItemInfo(self._args.tredata.id)
	dump(self.tredata)
	self.choosedata = {}
	self:drawView()
end

function UITreasureWash:drawView()
	self.nodes.Panel_tre:removeAllChildren()
	self.nodes.Panel_tre:addChild(G_ItemAll:icon({configid = self.tredata.configid}))
	-- self.nodes.Text_tre_name:setString(g_tab("TAB_Item", self.tredata.configid, 's_Name'))
	g_setBaoWuName(self.nodes.Text_tre_name, self.tredata.configid)
	self.nodes.Text_tre_name:setColor(g_convertColor('#'..g_tab("TAB_Color", g_tab("TAB_Item", self.tredata.configid, 'Quality') + 1, 's_Color')))
	local tre = g_tab("TAB_Treasure", self.tredata.configid)
	local attr = g_tab("TAB_Attribute",tre.u_BaseAtt[1])
	g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_base_attr, 'Image_attribute'), "res/icon/UIAttribute/attribute_"..attr.Icon..".png",self)
	g_seekWidgetByName(self.nodes.Panel_base_attr, 'Text_data_head'):setString(attr.s_Describe)
	if attr.Percent == 2 then
		g_seekWidgetByName(self.nodes.Panel_base_attr, 'Text_data'):setString((tre.u_BaseAtt[2]/100).."%"..g_getStrById(2287))
	else
		g_seekWidgetByName(self.nodes.Panel_base_attr, 'Text_data'):setString(tre.u_BaseAtt[2]..g_getStrById(2287))
	end
	g_createClickIcon(self.nodes.Image_item_1, tre.u_Wash[1][1],self)
	self.nodes.Text_num_1:setString(g_getBigNumString(ItemCache.getItemCount(tre.u_Wash[1][1]))..'/'..g_getBigNumString(tre.u_Wash[1][2]))
	self.nodes.Text_num_1:setColor(cc.c3b(0,255,5))
	if ItemCache.getItemCount(g_getBigNumString(tre.u_Wash[1][1])) < tre.u_Wash[1][2] then
		self.nodes.Text_num_1:setColor(g_convertColor('#FF221D'))
	end
	g_createClickIcon(self.nodes.Image_item_2, tre.u_Wash[2][1],self)
	self.nodes.Text_num_2:setString(ItemCache.getItemCount(tre.u_Wash[2][1])..'/'..g_getBigNumString(tre.u_Wash[2][2]))
	self.nodes.Text_num_2:setColor(cc.c3b(0,255,5))
	if ItemCache.getItemCount(tre.u_Wash[2][1]) < tre.u_Wash[2][2] then
		self.nodes.Text_num_2:setColor(g_convertColor('#FF221D'))
	end
	if not self.nodes.Button_wash.initx then
		self.nodes.Button_wash.initx = self.nodes.Button_wash:getPositionX()
	end
	if #self.tredata.ready_prop > 0 then
		self.nodes.Button_save:show()
		self.nodes.Button_wash:setPositionX(self.nodes.Button_wash.initx)
	else
		self.nodes.Button_save:hide()
		self.nodes.Button_wash:setPositionX(self.nodes.Image_show_bg:getPositionX())
	end
	self.nodes.Text_tips_1:setString(string.format(g_getStrById(2581), self.tredata.washcount))
	print('基础')
	dump(tre.u_BaseAtt)
	print('随机')
	dump(self.tredata.prop)
	print('洗练')
	dump(self.tredata.ready_prop)
	self.nodes.ListView_now_data:removeAllChildren()
	for i,v in ipairs(self.tredata.prop) do
		if v.id then
			local Panel_skill = self.nodes.Panel_skill:clone()
			local Image_attribute = g_seekWidgetByName(Panel_skill, 'Image_attribute')
			local Text_data_head = g_seekWidgetByName(Panel_skill, 'Text_data_head')
			local Text_data = g_seekWidgetByName(Panel_skill, 'Text_data')
			local LoadingBar_data_1 = g_seekWidgetByName(Panel_skill, 'LoadingBar_data_1'):hide()
			local LoadingBar_data_2 = g_seekWidgetByName(Panel_skill, 'LoadingBar_data_2'):hide()
			local LoadingBar_data_3 = g_seekWidgetByName(Panel_skill, 'LoadingBar_data_3'):show()
			local Text_max = g_seekWidgetByName(Panel_skill, 'Text_max'):hide()
			local RandomAtt = g_tab("TAB_TreasureRandomAtt", v.id)
			local u_AttColor = g_tab("TAB_TreasureRandomAtt", v.id, 'u_AttColor')
			local percent = (v.value - RandomAtt.AttMin) / (RandomAtt.AttMax - RandomAtt.AttMin)
			LoadingBar_data_1:setPercent(percent * 95 + 5)
			LoadingBar_data_2:setPercent(percent * 95 + 5)
			LoadingBar_data_3:setPercent(percent * 95 + 5)
			if v.value == RandomAtt.AttMax then
				Text_max:show()
			end
			local u_att = percent * 10000
			for i,v in ipairs(u_AttColor) do
				if u_att <= v then
					if i == 1 then
						LoadingBar_data_1:show()
					elseif i == 2 then
						LoadingBar_data_2:show()
					end
					LoadingBar_data_3:hide()
					break
				end
			end
			local CheckBox_lock = g_seekWidgetByName(Panel_skill, 'CheckBox_lock', handler(self, self.chooseattr))
			CheckBox_lock.data = v
			CheckBox_lock:setSelected(false)
			g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",RandomAtt.AttType,"Icon")..".png",self)
			Text_data_head:setString(g_tab("TAB_Attribute",RandomAtt.AttType,"s_Describe"))
			if g_tab("TAB_Attribute",RandomAtt.AttType,"Percent") == 2 then
				Text_data:setString((v.value/100).."%")
			else
				Text_data:setString(v.value)
			end
			self.nodes.ListView_now_data:pushBackCustomItem(Panel_skill)
		end
	end
	self.nodes.ListView_9:removeAllChildren()
	if #self.tredata.ready_prop > 0 then
		self.nodes.Text_nothing_1:hide()
		self.nodes.ListView_9:show()
		self.nodes.ListView_9:removeAllChildren()
		for i,v in ipairs(self.tredata.ready_prop) do
			local Panel_random_skill = self.nodes.Panel_random_skill:clone()
			local Image_attribute = g_seekWidgetByName(Panel_random_skill, 'Image_attribute')
			local Text_data_head = g_seekWidgetByName(Panel_random_skill, 'Text_data_head')
			local Text_random_data = g_seekWidgetByName(Panel_random_skill, 'Text_random_data')
			local LoadingBar_data_1 = g_seekWidgetByName(Panel_random_skill, 'LoadingBar_data_1'):hide()
			local LoadingBar_data_2 = g_seekWidgetByName(Panel_random_skill, 'LoadingBar_data_2'):hide()
			local LoadingBar_data_3 = g_seekWidgetByName(Panel_random_skill, 'LoadingBar_data_3'):show()
			local Text_max = g_seekWidgetByName(Panel_random_skill, 'Text_max'):hide()
			local RandomAtt = g_tab("TAB_TreasureRandomAtt", v.id)
			local u_AttColor = g_tab("TAB_TreasureRandomAtt", v.id, 'u_AttColor')
			local percent = (v.value - RandomAtt.AttMin) / (RandomAtt.AttMax - RandomAtt.AttMin)
			LoadingBar_data_1:setPercent(percent * 95 + 5)
			LoadingBar_data_2:setPercent(percent * 95 + 5)
			LoadingBar_data_3:setPercent(percent * 95 + 5)
			if v.value == RandomAtt.AttMax then
				Text_max:show()
			end
			local u_att = percent * 10000
			for i,v in ipairs(u_AttColor) do
				if u_att <= v then
					if i == 1 then
						LoadingBar_data_1:show()
					elseif i == 2 then
						LoadingBar_data_2:show()
					end
					LoadingBar_data_3:hide()
					break
				end
			end
			local atttype = g_tab("TAB_TreasureRandomAtt", v.id, 'AttType')
			g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",atttype,"Icon")..".png",self)
			Text_data_head:setString(g_tab("TAB_Attribute",atttype,"s_Describe"))
			if g_tab("TAB_Attribute",atttype,"Percent") == 2 then
				Text_random_data:setString((v.value/100).."%")
			else
				Text_random_data:setString(v.value)
			end
			self.nodes.ListView_9:pushBackCustomItem(Panel_random_skill)
		end
	else
		self.nodes.Text_nothing_1:show()
		if #self.tredata.prop == 1 then
			self.nodes.Panel_non_arrt:hide()
		else
			self.nodes.Panel_non_arrt:show()
		end
		self.nodes.ListView_9:hide()
	end
	self:updateChooseState()
end

function UITreasureWash:chooseattr(sender)
	if not self.choosedata[sender.data.id] then
		self.choosedata[sender.data.id] = sender.data
	else
		self.choosedata[sender.data.id] = nil
	end
	self:delayFunc(function ()
		self:updateChooseState()
	end)
end

function UITreasureWash:showtips()
	g_openDlgWithName("UIRule", nil, {74})
end

function UITreasureWash:updateChooseState()
	local locknum = 0
	self.locknum = locknum
	for i,v in ipairs(self.nodes.ListView_now_data:getItems()) do
		local CheckBox_lock = g_seekWidgetByName(v, 'CheckBox_lock')
		if self.choosedata[CheckBox_lock.data.id] then
			CheckBox_lock:setSelected(true)
			locknum = locknum + 1
			self.locknum = locknum
		else
			CheckBox_lock:setSelected(false)
		end
	end
	local u_WashCost = g_tab('TAB_TreasureRule', 1, 'u_WashCost')
	if not self.lockcopy then
		self.lockcopy = g_createRichLabelByCopy(self.nodes.Text_lock_cost, '')
	end
	if locknum > 0 then
		self.lockcopy:setString(string.format(g_getStrById(2784), u_WashCost[locknum][2], u_WashCost[locknum][3]))
	else
		self.lockcopy:setString('')
	end
	print('锁定')
	dump(self.choosedata)
end

function UITreasureWash:washFunc()
	local reader = treasure_pb.MSG_TREASURE_WASH_REQ()
	reader.itemid = self.tredata.id
	for i,v in ipairs(self.tredata.prop) do
		if v.id then
			if self.choosedata[v.id] then
				reader.lock:append(1)
			else
				reader.lock:append(0)
			end
		end
	end
	dump(self.tredata.id)
	local tre = g_tab("TAB_Treasure", self.tredata.configid)
	if ItemCache.getItemCount(tre.u_Wash[1][1]) < tre.u_Wash[1][2] then
		return g_showItemNotEnough(tre.u_Wash[1][1])
	end
	if ItemCache.getItemCount(tre.u_Wash[2][1]) < tre.u_Wash[2][2] then
		return g_showItemNotEnough(tre.u_Wash[2][1])
	end
	local maxnum = 0
	for i,v in ipairs(self.nodes.ListView_now_data:getItems()) do
		local Text_max = g_seekWidgetByName(v, 'Text_max')
		if Text_max:isVisible() then
			maxnum = maxnum + 1
		end
	end
	if maxnum ~= #self.tredata.prop then
		maxnum = 0
		for i,v in ipairs(self.tredata.ready_prop) do
			local RandomAtt = g_tab("TAB_TreasureRandomAtt", v.id)
			if v.value == RandomAtt.AttMax then
				maxnum = maxnum + 1
			end
		end
	end
	if self.locknum and self.locknum > 0 then
		local u_WashCost = g_tab('TAB_TreasureRule', 1, 'u_WashCost')
		if ItemCache.getItemCount(u_WashCost[self.locknum][2]) < u_WashCost[self.locknum][3] then
			return g_showItemNotEnough(u_WashCost[self.locknum][2])
		end
	end
	if maxnum == #self.tredata.prop and self.locknum and self.locknum == maxnum then
		return g_showTipsById(2809)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_WASH_REQ, reader)
end

function UITreasureWash:saveFunc()
	local reader = treasure_pb.MSG_TREASURE_REPLACE_REQ()
	reader.itemid = self.tredata.id
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_REPLACE_REQ, reader)
end

function UITreasureWash:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_WASH_RESP and reader.returncode == 0 then
		self.tredata = ItemCache.getItemInfo(self.tredata.id)
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_REPLACE_RESP and reader.returncode == 0 then
		self.tredata = ItemCache.getItemInfo(self.tredata.id)
		self:drawView()
	end
end

return UITreasureWash