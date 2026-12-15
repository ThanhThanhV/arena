local UISupportGift = class('UISupportGift', UIBase)

function UISupportGift:onInit()
	self.csbPath = 'res/ccs/UISupportGift.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_onekey, handler(self, self.onekeyGift))
	self:addTouchEventListenerWithType(self.nodes.Button_minus, handler(self, self.handlerNum))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.handlerNum))
	self:addTouchEventListenerWithType(self.nodes.Button_max, handler(self, self.handlerNum))
	self.nodes.Button_slippage:addTouchEventListener(handler(self, self.handlerSlip))
	self.nodes.Panel_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX())) 
	self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX()) --保证滑动精准
	self:drawUI(self._args.support)
	self.voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 5 and v.HeartenID == self._args.support.configid then
			table.insert(self.voiceGroup, v)
		end
	end
end

function UISupportGift:drawUI(heartten)
	self.heartCfg = nil
	for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == heartten.configid then
			if v.Lv == heartten.lv then 
				self.heartCfg = v
			end
		end
	end
	self.itemall = nil
	self.nodes.Panel_gift:removeAllChildren()
	local Item = G_ItemAll:icon({configid = g_tab("TAB_Hearten", heartten.configid, 'HolySeal')})
	self.itemall = Item
	self.nodes.Panel_gift:addChild(Item)
	g_showItemTips(self.nodes.Panel_gift, {configid = g_tab("TAB_Hearten", heartten.configid, 'HolySeal')})
	if self._args.look or self._args.maxsup.sealcount == heartten.sealcount then
		self.nodes.Text_max:show()
		self.nodes.Button_onekey:hide()
		g_gray(self.nodes.Button_minus)
		g_gray(self.nodes.Panel_slippage)
		g_gray(self.nodes.Button_add)
		g_gray(self.nodes.Button_max)
	else
		self.nodes.Text_max:hide()
		self.nodes.Button_onekey:show()
	end
	self.nodes.Text_awarded:setString(string.format(g_getStrById(1452), heartten.sealcount, self.heartCfg.MaxSealNumber))
	self.nodes.ListView_att:removeAllChildren()
	local attrs = g_tab("TAB_Item", g_tab("TAB_Hearten", heartten.configid, 'HolySeal'), 'u_AttributeID')
	g_createListViewItem(self, self.nodes.ListView_att, 2, attrs, self.nodes.Panel_attribute, handler(self, self.drawattr), #attrs)
	self.slippage = {}
	self.slippage.max = math.min(self.heartCfg.MaxSealNumber - self._args.support.sealcount, ItemCache.getItemCount(g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')))
	self.slippage.cur = math.max(0, self.slippage.max)
	self:showPercent('touch')
end

function UISupportGift:drawattr(item)
	local v = item.data
	if #v == 0 then
		print('道具属性为空')
	else
		local equipSuit
		local calequipSuit = 1
		if HeartenCache.calsuit() and HeartenCache.calsuit() ~= 0 then
			equipSuit = g_tab("TAB_HeartenEquipSuite",HeartenCache.calsuit(),"u_Gift")[1]
			calequipSuit = (tonumber(equipSuit) / 10000) + 1
		end
		local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
		g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
		local Text_attribute = g_seekWidgetByName(item, 'Text_attribute')
		local Text_attribute_num = g_seekWidgetByName(item, 'Text_attribute_num')
		Text_attribute:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
	    if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
	        Text_attribute_num:setString("+"..v[2]/100  * self._args.support.sealcount * calequipSuit .."%")
	    else
	        Text_attribute_num:setString("+"..v[2]  * self._args.support.sealcount * calequipSuit)    
	    end
	end
end

function UISupportGift:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		AudioUtils.stopEffect()
		AudioUtils.playEffect(self.voiceGroup[math.random(#self.voiceGroup)].s_VoiceId, nil, true)
		self:showUpAttr(self._args.support.sealcount, reader.hearten.sealcount)
		self._args.support = reader.hearten
		self:drawUI(self._args.support)
		-- self:showReddot()

	elseif msgid == msg_pb.MSGID_HEARTEN_SEAL_RESP and reader.returncode == 0 then
		g_showTipsById(1758)

	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		self.slippage = {}
		self.slippage.max = math.min(self.heartCfg.MaxSealNumber - self._args.support.sealcount, ItemCache.getItemCount(g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')))
		self.slippage.cur = math.min(1, self.slippage.max)
		self:showPercent('touch')
	end
end

function UISupportGift:showUpAttr(bfocount, curcount)
	-- print('curexp , bfoexp , self.heartCfg.Exp', curexp , bfoexp , self.heartCfg.Exp)
	local attrs = g_tab("TAB_Item", g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal'), 'u_AttributeID')
	local str = ''
	local add = {}
	for m,n in ipairs(attrs) do
		-- if g_tab("TAB_Attribute",n[1],"Percent") == 2 then
	 --        str = str..g_tab("TAB_Attribute",n[1],"s_Describe").."+"..n[2]/100*(curcount - bfocount) .."%"..' '
	 --    else
	 --        str = str..g_tab("TAB_Attribute",n[1],"s_Describe").."+"..n[2]*(curcount - bfocount)..' '
	 --    end
	 table.insert(add, {n[1], n[2]*(curcount - bfocount)})
	end
	-- g_showListTips('#C(#00FF00)'..str, 2)
	g_closeDlgWithName("UIFightUpNum")
	g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = add})
end

function UISupportGift:onekeyGift()
	if self.heartCfg.MaxSealNumber == self._args.support.sealcount then
		return g_showTipsById(1733)
	end
	if self.slippage.cur == 0 then
		if ItemCache.getItemCount(g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')) == 0 then
			return g_openDlgWithName("UIGetAway", nil, {g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')})
		end
		return g_showTipsById(1760)
	end
	if ItemCache.getItemCount(g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')) >= self.slippage.cur then
		local reader = hearten_pb.MSG_HEARTEN_SEAL_REQ()
		reader.configid = self._args.support.configid
		reader.num = self.slippage.cur
		g_need_sync_heroinfo = true
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_SEAL_REQ, reader)
	else
		g_openDlgWithName("UIGetAway", nil, {g_tab("TAB_Hearten", self._args.support.configid, 'HolySeal')})
	end
end

function UISupportGift:handlerSlip(sender, _type)
	if _type == TOUCH_EVENT_BEGAN then
		self._slippage = true
	elseif _type == TOUCH_EVENT_MOVED then
		if self._slippage == true then
			local worldTouchX = sender:getTouchMovePosition().x
			local worldPanelX = self.nodes.Panel_slippage:convertToWorldSpace(cc.p(0, 0)).x
			local minOneWeiht = self.nodes.Panel_slippage:getContentSize().width / self.slippage.max
			minOneWeiht = 0
			if worldTouchX <= worldPanelX + minOneWeiht then
				worldTouchX = worldPanelX + minOneWeiht
			end
			if worldTouchX >= worldPanelX + self.nodes.Panel_slippage:getContentSize().width then
				worldTouchX = worldPanelX + self.nodes.Panel_slippage:getContentSize().width
			end
			self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX() + (worldTouchX - worldPanelX))
			self.slippage.cur = math.floor((self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max)
			self:showPercent('touch')
		end
	elseif _type == TOUCH_EVENT_ENDED then
		self._slippage = nil
	elseif _type == TOUCH_EVENT_CANCELED then
		self._slippage = nil
	end
	-- self:showPercent('drag')
	if _type == TOUCH_EVENT_ENDED or _type == TOUCH_EVENT_CANCELED then
		self:showPercent('touch')
	end
end

function UISupportGift:handlerNum(sender)
	if sender == self.nodes.Button_minus then
		if self.slippage.cur > 0 then
			self.slippage.cur = self.slippage.cur - 1
		end
	elseif sender == self.nodes.Button_add then
		if self.slippage.cur < self.slippage.max then
			self.slippage.cur = self.slippage.cur + 1
		end
	elseif sender == self.nodes.Button_max then
		self.slippage.cur = self.slippage.max
	end
	self:showPercent('touch')
end

function UISupportGift:showPercent(_type)
	if _type == 'drag' then
		self.slippage.cur = math.floor((self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max)
		if self.slippage.max > 0 and self.slippage.cur == 0 then
			-- self.slippage.cur = 1
		end
	elseif _type == 'touch' then
		if self.slippage.max == 0 then
			self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX())
			self.nodes.Button_slippage:setTouchEnabled(false)
		else
			self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))
		end
	end
	-- print(self.slippage.cur , self.slippage.max)
	if self._args.look or self.slippage.max == 0 then
		self.nodes.LoadingBar_slippage:setPercent(0)
	else
		self.nodes.LoadingBar_slippage:setPercent(self.slippage.cur / self.slippage.max * 100)
	end
	if not self._args.look  then
		if self.slippage.cur <= 0 then
			g_gray(self.nodes.Button_minus)
		else
			g_disGray(self.nodes.Button_minus)
		end
		if self.slippage.cur == self.slippage.max then
			g_gray(self.nodes.Button_add)
			g_gray(self.nodes.Button_max)
		else
			g_disGray(self.nodes.Button_add)
			g_disGray(self.nodes.Button_max)
		end
	end
	if self.itemall then
		self.itemall:setCount(self.slippage.cur, self.slippage.max)
	end
end

return UISupportGift