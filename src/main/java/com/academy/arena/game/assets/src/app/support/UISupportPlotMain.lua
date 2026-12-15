local UISupportPlotMain = class('UISupportPlotMain', UIBase)

function UISupportPlotMain:onInit()
	self.csbPath = 'res/ccs/UISupportPlotMain.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.tabsrc = g_tabSrc('TAB_HeartenOpen')
	self.titlelist = {}
	for i,open in ipairs(self.tabsrc) do
		local Panel_title = self.nodes.Panel_title:clone()
		local Image_lock = g_seekWidgetByName(Panel_title, 'Image_lock')
		local Text_script = g_seekWidgetByName(Panel_title, 'Text_script')
		local Text_catalog = g_seekWidgetByName(Panel_title, 'Text_catalog')
		local Text_open = g_seekWidgetByName(Panel_title, 'Text_open')
		if HeartenCache.favor >= open.Favor then
			Text_catalog:setString(i)
			Text_open:setString('')
			Image_lock:hide()
			self:addReddot(self.__cname, Panel_title, -359, -16, HeartenCache.redddotSupImportOpra, 1, i)
		else
			Text_catalog:setString('')
			Text_open:setString(string.format(g_getStrById(3595), open.Favor))
			Image_lock:show()
		end
		Text_script:setString(open.s_StoryName)
		Panel_title.data = open
		Panel_title.index = i
		self.nodes.ListView_list:pushBackCustomItem(Panel_title)
		self:addTouchEventListenerWithType(Panel_title, handler(self, self.titleTouch))
		table.insert(self.titlelist, Panel_title)
		if HeartenCache.favor >= open.Favor then
			GameUserDefault.setString('redddot_hearten_level_'..open.Favor..'_'..g_player.id, 'true')
		end
	end

	self:openDefault()
	-- dump(HeartenCache.rewarded)
end

function UISupportPlotMain:openDefault()
	local tabIndex = 0
	if self._args.heartennum then
		tabIndex = self._args.heartennum
	else
		for i=1,#self.tabsrc do
			local Progress = HeartenCache.operaProgress[i]
			local Rewarded = HeartenCache.rewarded[i]
			if Progress and Progress == 1 and not Rewarded then
				tabIndex = i
				break
			end
			if Progress and Progress == 0 then
				tabIndex = i
				break
			end
		end
		if tabIndex == 0 then --都已领取
			tabIndex = #self.tabsrc
		end
	end

	local selectindex = nil
	if tabIndex < #self.tabsrc then
		if HeartenCache.favor >= g_tab('TAB_HeartenOpen', tabIndex, 'Favor') then
			selectindex = tabIndex
		elseif tabIndex > 1 then
			selectindex = tabIndex - 1
		end
	else
		selectindex = #self.tabsrc
	end
	dump(selectindex)
	if selectindex and selectindex > 0 and selectindex <= #self.tabsrc then
		self:titleTouch(self.titlelist[selectindex])
	end
	self:showReddot()
end

function UISupportPlotMain:titleTouch(sender)
	if HeartenCache.favor < sender.data.Favor then
		return g_openTips(string.format(g_getStrById(3595), sender.data.Favor))
	end
	-- print('=========sender.data.id:'..sender.data.id)
	if self.removeindex then
		self.nodes.ListView_list:removeItem(self.removeindex)
	end
	local Panel_script = self.nodes.Panel_script:clone()
	self.Panel_script = Panel_script
	self.removeindex = sender.data.id
	self.nodes.ListView_list:insertCustomItem(Panel_script, sender.data.id)
	self.nodes.ListView_list:refreshView()
	local Text_profile = g_seekWidgetByName(Panel_script, 'Text_profile')
	Text_profile:setString(sender.data.s_StorySummary)
	local ListView_prop = g_seekWidgetByName(Panel_script, 'ListView_prop')
	ListView_prop:removeAllChildren()
	local Rewarded = HeartenCache.rewarded[sender.data.id]
	local Drop = g_getRewardByDropId(sender.data.FirstCLear)
	for i,v in ipairs(Drop) do
		local Panel_item = self.nodes.Panel_item:clone()
		local Panel_item_show = g_seekWidgetByName(Panel_item, 'Panel_item_show')
		local Image_get = g_seekWidgetByName(Panel_item, 'Image_get')
		Panel_item_show:addChild(G_ItemAll:icon({configid = v.configid, netData = v.netData}))
		g_showItemTips(Panel_item_show, {configid = v.configid, netData = v.netData})
		ListView_prop:pushBackCustomItem(Panel_item)
		if Rewarded and Rewarded >= 1 then
			Image_get:show()
		else
			Image_get:hide()
		end
	end
	local Button_review = g_seekWidgetByName(Panel_script, 'Button_review')
	local Button_receive = g_seekWidgetByName(Panel_script, 'Button_receive')
	local Button_go = g_seekWidgetByName(Panel_script, 'Button_go')
	Button_go:setName("Button_go")
	Button_review:hide()
	Button_receive:hide()
	Button_go:hide()
	-- dump(HeartenCache.rewarded)
	if Rewarded and Rewarded >= 1 then
		Button_review.id = sender.data.id
		Button_review:show()
		self:addTouchEventListenerWithType(Button_review, handler(self, self.playOpera))
		-- print('===========:Button_review')
	else
		local Progress = HeartenCache.operaProgress[sender.data.id]
		if Progress and Progress == 1 then
			Button_receive:show()
			Button_receive.id = sender.data.id
			Button_receive.sender = sender
			-- print('===========:Button_receive')
			self:addTouchEventListenerWithType(Button_receive, handler(self, self.getReward))
			self:addReddot(self.__cname, Button_receive, -3, -3, HeartenCache.redddotSupImportOpraReward, 1, sender.data.id)
		else
			Button_go.id = sender.data.id
			Button_go:show()
			-- print('===========:Button_go')
			self:addTouchEventListenerWithType(Button_go, handler(self, self.playOpera))
			-- self:addReddot(self.__cname, Button_go, -3, -3, HeartenCache.redddotSupImportOpraLevel, 1, sender.data.id)
		end
	end
	self:showReddot()
end

function UISupportPlotMain:playOpera(sender)
	g_openDlgWithName('UISupportFinish', nil, {StoryGroup = sender.id, heartennum = sender.id})
	self:close()
end

function UISupportPlotMain:getReward(sender)
	self.configid = sender.id
	self.sender = sender.sender
	local reader = hearten_pb.MSG_HEARTEN_REWARD_REQ()
	reader.configid = sender.id
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_REWARD_REQ, reader)
	dump(reader.configid)
end

function UISupportPlotMain:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_REWARD_RESP and reader.returncode == 0 then
		HeartenCache.rewarded[self.configid] = 1
		if self.Panel_script then
			g_seekWidgetByName(self.Panel_script, 'Button_review'):show()
			g_seekWidgetByName(self.Panel_script, 'Button_receive'):hide()
			g_seekWidgetByName(self.Panel_script, 'Button_go'):hide()
		end
		g_award(reader)
		self._args.heartennum = nil
		self:openDefault()
	end
end

return UISupportPlotMain