local UISupportImport = class('UISupportImport', UIBase)

function UISupportImport:onInit()
	self.csbPath = 'res/ccs/UISupportImport.csb'
	self:createNode()
	self.tabsrc = g_tabSrc('TAB_HeartenOpen')
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_reword, handler(self, self.dailyReward))
	self.operaProgress = HeartenCache.operaProgress
	self.heartennum = 0
	for i,v in ipairs(self.operaProgress) do
		if v > 0 then
			self.heartennum = self.heartennum + 1
		end
	end
	self.rewardcount = 0
	for k,v in pairs(HeartenCache.rewarded) do
		self.rewardcount = self.rewardcount + 1
	end
	if self.heartennum < self.rewardcount then --删了缓存或者换设备登录的
		for k,v in pairs(HeartenCache.rewarded) do
			HeartenCache.operaProgress[v] = 1
		end
		GameUserDefault.setString('supportprogress_'..g_player.id, tableToStr(HeartenCache.operaProgress))
	end
	self.heartennum = math.max(self.heartennum, self.rewardcount)
	self.nodes.Text_frequency:setString(string.format(g_getStrById(1264), self.heartennum, #self.tabsrc))
	self.nodes.LoadingBar_favor:setPercent(self.heartennum / #self.tabsrc * 100)
	if self.heartennum == #self.tabsrc then
		self.nodes.Button_get:show()
		self.nodes.Panel_schedule:hide()
		if self.rewardcount < 5 then
			self.nodes.Button_get:hide()
		end
	else
		self.nodes.Button_get:hide()
		self.nodes.Panel_schedule:show()
	end
	self.nodes.Text_profile:setString(g_getStrById(1526))
	if self.heartennum == #self.tabsrc then
		self.nodes.Text_plot_now:setString(string.format(g_getStrById(1514), self.tabsrc[self.heartennum].s_StoryName))
	else
		self.nodes.Text_plot_now:setString(string.format(g_getStrById(1514), self.tabsrc[self.heartennum + 1].s_StoryName))
	end
	if self.heartennum + 1 < #self.tabsrc then
		self.nodes.Text_plot_next:setString(string.format(g_getStrById(1515), self.tabsrc[self.heartennum + 2].s_StoryName))
	else
		self.nodes.Text_plot_next:setString(string.format(g_getStrById(1515), g_getStrById(517)))
	end
	self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.btnGoto))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.btnUnlock))
	if HeartenCache.daily_awarded == 1 then
		self.nodes.Image_gift_get:show()
	else
		self.nodes.Image_gift_get:hide()
	end
	self:addReddot(self.__cname, self.nodes.Button_reword, -3, -3, HeartenCache.reddotDailyReward, 1)
	self:addReddot(self.__cname, self.nodes.Button_get, -3, -3, HeartenCache.reddotSupImportActivate, 1)
	self:addReddot(self.__cname, self.nodes.Button_go, -6, -6, HeartenCache.reddotHeartenOpen, 1)
	self:showReddot()
end 

function UISupportImport:btnUnlock()
	local count = 0
	for i,v in pairs(HeartenCache.rewarded) do
		count = count + 1
	end
	if count < 5 then
		return g_showTipsById(849)
	end
	g_openDlgWithName('UISupportFinish', nil, {StoryGroup = 0})
	self:close()
end

function UISupportImport:btnGoto()
	g_openDlgWithName('UISupportPlotMain')
	PushManager.push()
	self:close()
end

function UISupportImport:dailyReward()
	if HeartenCache.daily_awarded == 1 then
		return g_showTipsById(1528)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_DAILY_REQ)
end

function UISupportImport:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_DAILY_RESP and reader.returncode == 0 then
		HeartenCache.daily_awarded = 1
		self.nodes.Image_gift_get:show()
		-- self:showReddot()
		g_award(reader)
	end
end

return UISupportImport