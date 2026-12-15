--每日首充
local UIActivityFirst = class('UIActivityFirst', ActBase)

function UIActivityFirst:uiInit()
	self.csbPath = 'res/ccs/UIActivityFirst.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_twelve, handler(self, self.touchHandler),nil,1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_sixty_eight, handler(self, self.touchHandler),nil,1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_charge, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self._type = 1
	self.btns = {self.nodes.Button_twelve, self.nodes.Button_sixty_eight}
	self:setBtnState(self.btns[self._type])
	self:showReddot() ---入口红点
end

function UIActivityFirst:drawUI()
	local rule = self.reader.rule[self._type]
	self.nodes.BitmapFontLabel_1:setString(math.max(0, rule.condition[1] - rule.progress))
	self:stopAllActions()
	self.nodes.ListView_raword:removeAllChildren()
	for i,v in ipairs(rule.award) do
		local Panel_itme = self.nodes.Panel_itme:clone()
		local Panel_item_icon = g_seekWidgetByName(Panel_itme, 'Panel_item_icon')
		local Image_reward_good = g_seekWidgetByName(Panel_itme, 'Image_reward_good')
		Panel_item_icon:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		g_showItemTips(Panel_item_icon, {configid = v.configid, netData = v})
		self.nodes.ListView_raword:pushBackCustomItem(Panel_itme)
		if rule.rewardstatus > 0 then
			Image_reward_good:show()
			Image_reward_good:setTouchEnabled(false)
		else
			Image_reward_good:hide()
		end
	end
	self.nodes.Image_overget:hide()
	if rule.rewardstatus > 0 then
		self.nodes.Text_get:setString(g_getStrById(846))
		self.nodes.Button_get:hide()
		self.nodes.Button_charge:hide()
		g_gray(self.nodes.Button_get)
		self.nodes.Image_overget:show()
		self.nodes.Text_overget:setString(g_getStrById(846))
	else
		if rule.progress >= rule.condition[1] then
			self.nodes.Text_get:setString(g_getStrById(126))
			self.nodes.Button_get:show()
			self.nodes.Button_charge:hide()
			g_disGray(self.nodes.Button_get)
		else
			self.nodes.Button_get:hide()
			self.nodes.Button_charge:show()
		end
	end
	self.rule = rule
	-- for i,v in ipairs(self.reader.rule) do
	-- 	self:remReddot(self.btns[i])
	-- 	-- if v.rewardstatus == 0 and v.progress >= v.condition[1] then
	-- 		self:addReddot(self.__cname, self.btns[i], -6, -6, nil, 1, nil, nil, 'noinsert')
	-- 	-- end
	-- end
	-- self:showReddot()
	-- printLog(rule)


	self:drawReddot()
end

function UIActivityFirst:drawReddot( ... )
	for i,v in ipairs(self.reader.rule) do
		self:remReddot(self.btns[i])
		if v.rewardstatus == 0 and v.progress >= v.condition[1] then
			if self.btns[i]:isBright() then
				if i == 1 then
					self:addReddot(self.__cname, self.btns[i], -40, -16, nil, 1, nil, nil, 'noinsert')
				else
					self:addReddot(self.__cname, self.btns[i], -80, -16, nil, 1, nil, nil, 'noinsert')
				end
			else
				if i == 1 then
					self:addReddot(self.__cname, self.btns[i], -6, -16, nil, 1, nil, nil, 'noinsert')
				else
					self:addReddot(self.__cname, self.btns[i], -50, -16, nil, 1, nil, nil, 'noinsert')
				end
			end
		end
	end
	self:showReddot()
end

function UIActivityFirst:updateItem()
	self:drawUI()
end

function UIActivityFirst:setBtnState(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIActivityFirst:touchHandler(sender)
	if sender == self.nodes.Button_twelve then 
		self._type = 1
		self:setBtnState(sender)
		self:drawUI()
		self:drawReddot()
	elseif sender == self.nodes.Button_sixty_eight then 
		self._type = 2
		self:setBtnState(sender)
		self:drawUI()
		self:drawReddot()
	elseif sender == self.nodes.Button_charge then 
		-- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
		if string.find(FAXINGNAME,"obt") then
			g_openDlgWithName('UIRechargeTitle',DlgManager._ui,{selectPage = 1},9999)
			self:close()
		else
			g_checkActivityOpenJump(ActBase.RULE_1033)
		end
		
	elseif sender == self.nodes.Button_get then 
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.gmid
		reader.index = self.rule.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	end
end

return UIActivityFirst