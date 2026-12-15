local UISupportGood = class('UISupportGood', UIBase)

function UISupportGood:onInit()
	self.csbPath = 'res/ccs/UISupportGood.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.srcRefine = {}
	self.totalAttr = {}
	local attrtotl  = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenRefine')) do
		if v.HeartenID == self._args.support.configid then
			self.srcRefine[v.HeartenID] = self.srcRefine[v.HeartenID] or {}
			self.srcRefine[v.HeartenID][v.Lv] = v
			if #v.u_Attribute > 0 then
				attrtotl[v.u_Attribute[1]] = attrtotl[v.u_Attribute[1]] or 0
				attrtotl[v.u_Attribute[1]] = attrtotl[v.u_Attribute[1]] + v.u_Attribute[2]
			end
		end
	end
	for k,v in pairs(attrtotl) do
		table.insert(self.totalAttr, {k,v})
	end
	self:drawUI(self._args.support)
	if self._args.look or self._args.maxsup.refinelv == self._args.support.refinelv then
	else
		g_showItemTips(self.nodes.Image_flower, {configid = self.heartRefine.u_Material[1]})
		g_showItemTips(self.nodes.Image_coin, {configid = self.heartRefine.u_Consume[1][1]})
	end
	self.voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 4 and v.HeartenID == self._args.support.configid then
			table.insert(self.voiceGroup, v)
		end
	end
end

function UISupportGood:drawUI(heartten)
	-- printLog(heartten)
	self.heartCfg = nil
	self.heartRefine = self.srcRefine[heartten.configid][heartten.refinelv]
	for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == heartten.configid then
			if v.Lv == heartten.lv then 
				self.heartCfg = v
			end
		end
	end
	self.nodes.Text_lv:setString(string.format(g_getStrById(1450), heartten.refinelv))
	self.nodes.Text_lv_max:setString(string.format(g_getStrById(1450), heartten.refinelv))
	self:stopAllActions()
	if self._args.look or self._args.maxsup.refinelv == heartten.refinelv then
		self.nodes.Panel_go:hide()
		self.nodes.Text_max:show()
		self.nodes.Panel_lvup_max:show()
		self.nodes.Panel_lvup:hide()
		self.nodes.Text_des:hide()
		self.nodes.ListView_att_max:removeAllChildren()
		g_createListViewItem(self, self.nodes.ListView_att_max, 2, self.totalAttr, self.nodes.Panel_attribute, handler(self, self.drawattr), #self.totalAttr)
	else
		self.nodes.Panel_go:show()
		self.nodes.Text_max:hide()
		self.nodes.Panel_lvup_max:hide()
		self.nodes.Panel_lvup:show()
		self.nodes.Text_lv_next:setString(string.format(g_getStrById(1450), heartten.refinelv + 1))
		self:addTouchEventListenerWithType(self.nodes.Button_onekey , handler(self, self.handlerGoodsUp))
		if self.heartCfg.MaxRefineLv == self._args.support.refinelv then
			self.nodes.Text_des:show()
			g_gray(self.nodes.Button_onekey)
		else
			self.nodes.Text_des:hide()
			g_disGray(self.nodes.Button_onekey)
		end

		-- dump(ItemCache.getItemInfoByConfigid(self.heartRefine.u_Material[1]))
		-- dump(ItemCache.getItemInfoByConfigid(self.heartRefine.u_Consume[1][1]))

		g_loadTextureByCode(self.nodes.Image_flower, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartRefine.u_Material[1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), ItemCache.getItemCount(self.heartRefine.u_Material[1]), self.heartRefine.u_Material[2]))
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartRefine.u_Material[1]) < self.heartRefine.u_Material[2] then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		g_loadTextureByCode(self.nodes.Image_coin, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartRefine.u_Consume[1][1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), ItemCache.getItemCount(self.heartRefine.u_Consume[1][1]), self.heartRefine.u_Consume[1][2]))
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartRefine.u_Consume[1][1]) < self.heartRefine.u_Consume[1][2] then
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end

		local curattr = {}
		local curtemp = {}
		for i=1,heartten.refinelv do
			local v = self.srcRefine[heartten.configid][i]
			if v then
				if #v.u_Attribute > 0 then
					if not curtemp[v.u_Attribute[1]] then
						curtemp[v.u_Attribute[1]] = 0
					end
					curtemp[v.u_Attribute[1]] = curtemp[v.u_Attribute[1]] + v.u_Attribute[2]
				end
			end
		end
		for k,v in pairs(curtemp) do
			table.insert(curattr, {k, v})
		end
		self.nodes.ListView_att:removeAllChildren()
		if #curattr > 0 then
			g_createListViewItem(self, self.nodes.ListView_att, 2, curattr, self.nodes.Panel_attribute, handler(self, self.drawattr), #curattr)
		end

		local nxtattr = {}
		local nxttemp = {}
		for i=1,heartten.refinelv + 1 do
			local v = self.srcRefine[heartten.configid][i]
			if v then
				if #v.u_Attribute > 0 then
					if not nxttemp[v.u_Attribute[1]] then
						nxttemp[v.u_Attribute[1]] = 0
					end
					nxttemp[v.u_Attribute[1]] = nxttemp[v.u_Attribute[1]] + v.u_Attribute[2]
				end
			end
		end
		for k,v in pairs(nxttemp) do
			table.insert(nxtattr, {k, v})
		end
		self.nodes.ListView_att_next:removeAllChildren()
		if #nxtattr > 0 then
			g_createListViewItem(self, self.nodes.ListView_att_next, 2, nxtattr, self.nodes.Panel_attribute, handler(self, self.drawattr), #nxtattr)
		end
	end
end

function UISupportGood:drawattr(item)
	local v = item.data
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
	local Text_attribute = g_seekWidgetByName(item, 'Text_attribute')
	local Text_attribute_num = g_seekWidgetByName(item, 'Text_attribute_num')
	Text_attribute:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
    if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
        Text_attribute_num:setString("+"..v[2]/100 .."%")
    else
        Text_attribute_num:setString("+"..v[2])    
    end
end

function UISupportGood:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		if self._args.support.refinelv ~= reader.hearten.refinelv then
			AudioUtils.stopEffect()
			AudioUtils.playEffect(self.voiceGroup[math.random(#self.voiceGroup)].s_VoiceId, nil, true)
			self._args.support = reader.hearten
			self:drawUI(self._args.support)
			self:refItemNum()
			-- self:showReddot()
		end
	elseif msgid == msg_pb.MSGID_HEARTEN_REFINE_RESP and reader.returncode == 0 then
		-- self:showReddot()
		g_showTipsById(1727)
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		self:refItemNum()
	end
end

function UISupportGood:refItemNum()
	if self.nodes.Panel_go:isVisible() then
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), ItemCache.getItemCount(self.heartRefine.u_Material[1]), self.heartRefine.u_Material[2]))
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartRefine.u_Material[1]) < self.heartRefine.u_Material[2] then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), ItemCache.getItemCount(self.heartRefine.u_Consume[1][1]), self.heartRefine.u_Consume[1][2]))
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartRefine.u_Consume[1][1]) < self.heartRefine.u_Consume[1][2] then
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
	end
end

function UISupportGood:handlerGoodsUp()
	if self.heartCfg.MaxRefineLv == self._args.support.refinelv then
		return g_showTipsById(1734)
	end
	if ItemCache.getItemCount(self.heartRefine.u_Material[1]) < self.heartRefine.u_Material[2] then
		return g_openDlgWithName('UIGetAway', nil, {self.heartRefine.u_Material[1]})
	end
	if ItemCache.getItemCount(self.heartRefine.u_Consume[1][1]) < self.heartRefine.u_Consume[1][2] then
		return g_openDlgWithName('UIGetAway', nil, {self.heartRefine.u_Consume[1][1]})
	end

	local reader = hearten_pb.MSG_HEARTEN_REFINE_REQ()
	reader.configid = self._args.support.configid
	reader.heroid = 0
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_REFINE_REQ, reader)
end

return UISupportGood