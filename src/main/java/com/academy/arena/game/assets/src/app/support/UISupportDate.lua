 local UISupportDate = class('UISupportDate', UIBase)

function UISupportDate:onInit()
	self.csbPath = 'res/ccs/UISupportDate.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:drawUI(self._args.support)
	if self._args.look or self._args.maxsup.lv == self._args.support.lv then
		for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
			if v.HeartenID == self._args.support.configid then
				if v.Lv == self._args.support.lv - 1 then 
					g_showItemTips(self.nodes.Image_flower, {configid = v.u_Material[1]})
					g_showItemTips(self.nodes.Image_coin, {configid = v.u_Consume[1][1]})
					break
				end
			end
		end
	else
		g_showItemTips(self.nodes.Image_flower, {configid = self.heartCfg.u_Material[1]})
		g_showItemTips(self.nodes.Image_coin, {configid = self.heartCfg.u_Consume[1][1]})
	end 
	self.voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 2 and v.HeartenID == self._args.support.configid then
			table.insert(self.voiceGroup, v)
		end
	end
end

function UISupportDate:drawUI(heartten)
	-- printLog(heartten)
	self.maxlv = 0
	self.heartCfg = nil
	for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == heartten.configid then
			self.maxlv = v.Lv
			if v.Lv == heartten.lv then 
				self.heartCfg = v
			end
		end
	end
	if self._args.look or self._args.maxsup.lv == heartten.lv then
		self.nodes.Panel_go:hide()
		self.nodes.Text_max:show()
		self.nodes.Text_exp:setString(g_getStrById(1454))
		self.nodes.LoadingBar_lv:setPercent(100)
		self:stopAllActions()
		g_createListViewItem(self, self.nodes.ListView_att, 2, self.heartCfg.u_Attribute, self.nodes.Panel_attribute, handler(self, self.drawattr), #self.heartCfg.u_Attribute)
	else
		self.nodes.Panel_go:show()
		self.nodes.Text_max:hide()
		self.nodes.Text_exp:setString(string.format(g_getStrById(1264), heartten.exp, self.heartCfg.Exp))
		self.nodes.LoadingBar_lv:setPercent(100 * heartten.exp / self.heartCfg.Exp)
		g_loadTextureByCode(self.nodes.Image_flower, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartCfg.u_Material[1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(self.heartCfg.u_Material[1])), g_getBigNumString(self.heartCfg.u_Material[2])))
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartCfg.u_Material[1]) < self.heartCfg.u_Material[2] then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		g_loadTextureByCode(self.nodes.Image_coin, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartCfg.u_Consume[1][1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.gold), g_getBigNumString(self.heartCfg.u_Consume[1][2])))
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if g_player.gold < self.heartCfg.u_Consume[1][2] then
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		self:addTouchEventListenerWithType(self.nodes.Button_date, handler(self, self.gotoDate))
		self:addTouchEventListenerWithType(self.nodes.Button_onekey, handler(self, self.onekeyDate))
		self:stopAllActions()
		self.nodes.ListView_att:removeAllChildren()

		local attribute = table.clone(self.heartCfg.u_Attribute)
		for i,v in ipairs(attribute) do 
			for j,k in ipairs(self.heartCfg.u_GrowUpAttribute) do
				if v[1] == k[1] then
					v[2] = v[2] + math.floor(heartten.exp / self.heartCfg.Exp * k[2]) --当前幸运值/下级总值*本级总属性+除本级总属性
					break
				end
			end
		end
		g_createListViewItem(self, self.nodes.ListView_att, 2, attribute, self.nodes.Panel_attribute, handler(self, self.drawattr), #attribute, nil, nil, nil, nil, nil, false)
	end
	self.nodes.Text_lv:setString(string.format(g_getStrById(361), heartten.lv)) 
end

function UISupportDate:drawattr(item)
	local v = item.data
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
	local Text_attribute = g_seekWidgetByName(item, 'Text_attribute')
	local Text_attribute_num = g_seekWidgetByName(item, 'Text_attribute_num')
	local equipSuit
	local calequipSuit = 1
	dump( HeartenCache.calsuit)
	if HeartenCache.calsuit() and HeartenCache.calsuit() ~= 0 then
		equipSuit = g_tab("TAB_HeartenEquipSuite",HeartenCache.calsuit(),"u_Appointment")[1]
		calequipSuit = (tonumber(equipSuit) / 10000) + 1
	end
	Text_attribute:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
    if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
        Text_attribute_num:setString("+"..(v[2]/100) * calequipSuit .."%")
    else
        Text_attribute_num:setString("+"..v[2] * calequipSuit)
    end
end

function UISupportDate:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		if reader.hearten.lv ~= self._args.support.lv then
			self._onekeyin = nil
			self.nodes.Text_onekey:setString(g_getStrById(1435))
			-- AudioUtils.stopEffect()
			-- AudioUtils.playEffect(self.voiceGroup[math.random(#self.voiceGroup)].s_VoiceId, nil, true)
		end
		if reader.hearten.lv ~= self._args.support.lv or reader.hearten.exp ~= self._args.support.exp then
			self._args.support = reader.hearten
			self:drawUI(self._args.support)
		end
		if self.bfosupportexp and self.bfosupportlv == reader.hearten.lv and reader.hearten.exp ~= self.bfosupportexp then
			self:showUpAttr(self.bfosupportexp, reader.hearten.exp)
		end
		self.bfosupportexp = nil
		-- self:showReddot()
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		if self.nodes.Panel_go:isVisible() then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(self.heartCfg.u_Material[1])), g_getBigNumString(self.heartCfg.u_Material[2])))
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
			if ItemCache.getItemCount(self.heartCfg.u_Material[1]) < self.heartCfg.u_Material[2] then
				g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
			end
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.gold), g_getBigNumString(self.heartCfg.u_Consume[1][2])))
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
			if ItemCache.getItemCount(self.heartCfg.u_Consume[1][1]) < self.heartCfg.u_Consume[1][2] then
				g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
			end
		end
	end
end

function UISupportDate:showUpAttr(bfoexp, curexp)
	-- print('curexp , bfoexp , self.heartCfg.Exp', curexp , bfoexp , self.heartCfg.Exp)
	local u_GrowUpAttribute = {}
	for j,k in ipairs(self.heartCfg.u_GrowUpAttribute) do
		table.insert(u_GrowUpAttribute, {k[1], math.floor((curexp - bfoexp) / self.heartCfg.Exp * k[2])})
	end

	-- local str = ''
	-- for m,n in ipairs(u_GrowUpAttribute) do
	-- 	if g_tab("TAB_Attribute",n[1],"Percent") == 2 then
	--         str = str..g_tab("TAB_Attribute",n[1],"s_Describe").."+"..n[2]/100 .."%"..' '
	--     else
	--         str = str..g_tab("TAB_Attribute",n[1],"s_Describe").."+"..n[2]..' '
	--     end
	-- end
	-- g_showListTips('#C(#00FF00)'..str, 2)
	g_closeDlgWithName("UIFightUpNum")
	g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = u_GrowUpAttribute})
end

function UISupportDate:gotoDate()
	if self._onekeyin then
		self._onekeyin = nil
		self.nodes.Text_onekey:setString(g_getStrById(1435))
	end
	if ItemCache.getItemCount(self.heartCfg.u_Material[1]) < self.heartCfg.u_Material[2] then
		return g_openDlgWithName('UIGetAway',nil, {self.heartCfg.u_Material[1]})
	end
	if ItemCache.getItemCount(self.heartCfg.u_Consume[1][1]) < self.heartCfg.u_Consume[1][2] then
		return g_openDlgWithName('UIGetAway',nil, {self.heartCfg.u_Consume[1][1]})
	end
	self.bfosupportexp = self._args.support.exp
	self.bfosupportlv = self._args.support.lv
	local reader = hearten_pb.MSG_HEARTEN_UPLV_REQ()
	reader.configid = self._args.support.configid
	reader.is_auto = 0
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_UPLV_REQ, reader)
end

function UISupportDate:update()
	if self._onekeyin == true and g_now_time() - self.onekeytime >= 0.4 then
		self:onekeyDate()
	end
end

function UISupportDate:onekeyDate(sender)
	if sender and self._onekeyin == true then
		-- self._onekeyin = nil
		-- self.nodes.Text_onekey:setString(g_getStrById(1435))
	else
		if ItemCache.getItemCount(self.heartCfg.u_Material[1]) < self.heartCfg.u_Material[2] then
			self._onekeyin = nil
			self.nodes.Text_onekey:setString(g_getStrById(1435))
			return g_openDlgWithName('UIGetAway', nil, {self.heartCfg.u_Material[1]})
		end
		if ItemCache.getItemCount(self.heartCfg.u_Consume[1][1]) < self.heartCfg.u_Consume[1][2] then
			self._onekeyin = nil
			self.nodes.Text_onekey:setString(g_getStrById(1435))
			return g_openDlgWithName('UIGetAway', nil, {self.heartCfg.u_Consume[1][1]})
		end
		-- self._onekeyin = true
		-- self.nodes.Text_onekey:setString(g_getStrById(896))
		self.onekeytime = g_now_time()
		self.bfosupportexp = self._args.support.exp
		self.bfosupportlv = self._args.support.lv
		local reader = hearten_pb.MSG_HEARTEN_UPLV_REQ()
		reader.configid = self._args.support.configid
		reader.is_auto = 1
		g_need_sync_heroinfo = true
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_UPLV_REQ, reader)
	end
end

return UISupportDate