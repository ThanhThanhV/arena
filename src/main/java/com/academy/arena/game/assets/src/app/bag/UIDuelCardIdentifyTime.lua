local UIDuelCardIdentifyTime = class('UIDuelCardIdentifyTime', UIBase)

function UIDuelCardIdentifyTime:onInit()
	self.csbPath = "res/ccs/UIDuelCardIdentifyTime.csb"
	self:createNode()
	self.nodes.Panel_open:hide()
	self.nodes.Panel_time_pay:hide()
	if self._args.open then
		self:showopen()
	elseif self._args.quick then
		self:showquick()
	end
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
end

function UIDuelCardIdentifyTime:showopen()
	self.nodes.Panel_open:show()
	self.nodes.Text_open_tips:setString(string.format(g_getStrById(3358), g_tab('TAB_DuelcardEntrustRule', self._args.index, 'NeedGrade'), DueldiskCache.dueldisk.breaklv, g_tab('TAB_DuelcardEntrustRule', self._args.index, 'NeedGrade')))
	if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DuelcardEntrustRule', self._args.index, 'NeedGrade') then
		self.nodes.Text_open:setString(g_getStrById(692))
		self.nodes.Text_open:show()
		self.nodes.Text_no_open:hide()
		g_seekWidgetByName(self.nodes.Panel_open, 'Image_1'):loadTexture('common_264.png', 1)
	else
		self.nodes.Text_open:hide()
		self.nodes.Text_no_open:show()
		g_seekWidgetByName(self.nodes.Panel_open, 'Image_1'):loadTexture('common_265.png', 1)
	end
	g_seekWidgetByName(self.nodes.Panel_pay, 'Text_num'):setString(g_tab('TAB_DuelcardEntrustRule', self._args.index, 'u_ClearCost')[1][2])
	self:addTouchEventListenerWithType(self.nodes.Button_open, function()
		if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DuelcardEntrustRule', self._args.index, 'NeedGrade') then
			local reader = card_pb.MSG_CARD_LOCK_REQ()
			reader.index = self._args.index
			print('self._args.index', self._args.index)
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_LOCK_REQ, reader)
			self:close()
		else
			g_openTips(g_getStrById(3419))
		end
	end)
end

function UIDuelCardIdentifyTime:update()
	if self.nodes.copy_Text_now then
		local colorlist = {'1E33AA', '641497', '964B12'}
		local itemcolot = colorlist[self._args.data.itemid - 3500]
		self.nodes.copy_Text_now:setString(string.format(g_getStrById(3361), itemcolot, g_tab('TAB_Item', self._args.data.itemid, 's_Name'), g_getLeaveTimeH(self.lefttime - g_server_time)))
	end
end

function UIDuelCardIdentifyTime:showquick()
	self.nodes.Panel_time_pay:show()
	local gettime = function(itemtype)
		for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
			if v.Item == itemtype then
				return v.Time
			end
		end
	end
	local lefttime = self._args.data.startime + g_init_zone_time + gettime(self._args.data.itemid) - g_server_time
	local u_AccCost = g_tab('TAB_DuelcardEntrustRule', self._args.index, 'u_AccCost')
	self.quickcost = 0
	for i,v in ipairs(u_AccCost) do
		if lefttime >= v[1] and lefttime <= v[2] then
			self.quickcost = v[3]
			break
		end
	end
	local colorlist = {'1E33AA', '641497', '964B12'}
	local itemcolot = colorlist[self._args.data.itemid - 3500]
	g_seekWidgetByName(self.nodes.Panel_time_pay, 'Text_num'):setString(self.quickcost)
	self.lefttime = self._args.data.startime + g_init_zone_time + gettime(self._args.data.itemid)
	local color = g_tab("TAB_Color",g_tab('TAB_Item', self._args.data.itemid, 'Quality'),"s_Color")
	self.nodes.copy_Text_now = g_createRichLabelByCopy(self.nodes.Text_now, string.format(g_getStrById(3361), itemcolot, g_tab('TAB_Item', self._args.data.itemid, 's_Name'), g_getLeaveTimeH(lefttime)))
	self:addTouchEventListenerWithType(self.nodes.Button_buy, function()
		local reader = card_pb.MSG_CARD_IDENTIFY_CARD_SPEED_REQ()
		reader.index = self._args.index
		print('self._args.index', self._args.index)
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_SPEED_REQ, reader)
		self:close()
	end)
end

return UIDuelCardIdentifyTime