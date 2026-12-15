-- 占卜
local UIActivityDivine = class('UIActivityDivine', ActBase)

function UIActivityDivine:uiInit()
	self.csbPath = 'res/ccs/UIActivityDivine.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_question, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_refresh, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_reward, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_one, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_ten, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_propadd, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_probability,handler(self,self.openProbability))
	self.plates = {4, 3, 2, 2, 2, 1, 1, 1}
	self.status = {}
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_DIVINATIONINFO_REQ)
end

function UIActivityDivine:openProbability()
	g_openDlgWithName("UIProbability",nil,{chooseType = 6003})
end

function UIActivityDivine:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_DIVINATIONINFO_RESP and reader.returncode == 0 then
		self.reader = ActivityCache.str_i188n(reader)
		self:DrawUI(true, self.reader.rewardlist)
	elseif msgid == msg_pb.MSGID_ACTIVITY_DIVINATION_RESP and reader.returncode == 0 then
		table.sort(reader.award, function(a, b)
			local qa = g_tab("TAB_Item", a.configid, 'Quality')
			local qb = g_tab("TAB_Item", b.configid, 'Quality')
			if qa ~= qb then
				return qa > qb
			end
		end)
		self.reader.guaranteenum = reader.guaranteenum
		self.reader.guaranteetotal = reader.guaranteetotal
		self:DrawUI(nil, reader.rewardlist, reader)
	elseif msgid == msg_pb.MSGID_ACTIVITY_DIVINATIONREFRESH_RESP and reader.returncode == 0 then
		self.reader.refreshnum = reader.refreshnum
		self:DrawUI(true, reader.rewardlist)
		self._actions:play("move",false)
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		if self.reader then
			self.nodes.Text_propnum:setString(g_getBigNumString(ItemCache.getItemCount(self.reader.costitemid)))
		end
	end
end

function UIActivityDivine:DrawUI(all, rewardlist, award)
	local showAward = true
	for i,v in ipairs(rewardlist) do
		local Panel_plate = self.nodes['Panel_plate_'..i]
		local Image_plate = g_seekWidgetByName(Panel_plate, 'Image_plate')
		Image_plate:loadTexture("ui_activitydivine_"..self.plates[i]..".png",1)
		local Image_done = g_seekWidgetByName(Panel_plate, 'Image_done')
		local Panel_effect_get = g_seekWidgetByName(Panel_plate, 'Panel_effect_get')
		if not self.status[i] then
			self.status[i] = v.status
			if v.status == 1 then
				Image_done:show()
			else
				Image_done:hide()
			end
		else
			if v.status > self.status[i] then
				self.status[i] = v.status
				showAward = false
				-- local effect = GameEffect.createEffect(self,4, 124, nil, function()
				-- 	if v.status == 1 then
				-- 		Image_done:show()
				-- 	else
				-- 		Image_done:hide()
				-- 	end
					if award then
						g_award(award) --奖励获得
					end
				-- end, true, false)
				-- effect:setPosition(cc.p(Panel_effect_get:getContentSize().width / 2, 0))
				-- effect:setAnimation(0,"animation_"..self.plates[i])
				-- effect:addTo(Panel_effect_get)
			else
				if v.status == 1 then
					Image_done:show()
				else
					Image_done:hide()
				end
			end
		end
		local Panel_item_show = g_seekWidgetByName(Panel_plate, 'Panel_item_show')
		Panel_item_show:removeAllChildren()
		Panel_item_show:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.num}}))
		g_showItemTips(Panel_item_show, {configid = v.configid, netData = {count = v.num}})
		local Text_plate_name = g_seekWidgetByName(Panel_plate, 'Text_plate_name')
		Text_plate_name:setString(g_getStrById(2135 + self.plates[i]))
		local Image_high_plate = g_seekWidgetByName(Panel_plate, 'Image_high_plate')
		if self.plates[i] == 4 then
			Image_high_plate:show()
		else
			Image_high_plate:hide()
		end
	end
	if showAward and award then
		g_award(award)
	end
	if all then
		self.nodes.Text_title_show:setString(self.reader.des)
		self.nodes.Text_propnum:setString(g_getBigNumString(ItemCache.getItemCount(self.reader.costitemid)))
		self.nodes.Text_refresh_times:setString(string.format(g_getStrById(2133), self.reader.maxrefreshnum - self.reader.refreshnum, self.reader.maxrefreshnum))
		self.nodes.Text_one_coin_cost:setString(self.reader.costitemnum)
		g_loadTextureByCode(self.nodes.Image_one_coin, 'res/icon/Item/item_'..self.reader.costitemid..'.png',self)
		g_showItemTips(self.nodes.Image_one_coin, {configid = self.reader.costitemid})
		self.nodes.Text_ten_coin_cost:setString(self.reader.costitemnumten)
		g_loadTextureByCode(self.nodes.Image_ten_coin, 'res/icon/Item/item_'..self.reader.costitemid..'.png',self)
		g_showItemTips(self.nodes.Image_ten_coin, {configid = self.reader.costitemid})
		g_loadTextureByCode(self.nodes.Image_prop, 'res/icon/Item/item_'..self.reader.costitemid..'.png',self)
		g_showItemTips(self.nodes.Image_prop, {configid = self.reader.costitemid})
	end
	print('self.reader.guaranteenum', self.reader.guaranteenum)
	print('self.reader.guaranteetotal', self.reader.guaranteetotal)
	if not self.copy_Text_must_out_0 then
		self.copy_Text_must_out_0 = g_createRichLabelByCopy(self.nodes.Text_must_out_0, '', OUTLINE_FLAG, '#400500')
	end
	self.copy_Text_must_out_0:setString(string.format(g_getStrById(3158), math.max(0, self.reader.guaranteetotal - self.reader.guaranteenum)))
end

function UIActivityDivine:update()
	if self.reader then
		if g_server_time > self.reader.sinfo.endimte then
			self.nodes.Text_times:setString(g_getStrById(1097))
		else
			self.nodes.Text_times:setString(string.format(g_getStrById(1405), g_getTimeLoadString(self.reader.sinfo.endimte, nil, true)))
		end
	end
end

function UIActivityDivine:touchHandler(sender)
	if not self.reader then
		return
	end
	if sender == self.nodes.Button_question then
		g_openDlgWithName("UIRule",nil,{67, self.reader.sinfo.des})

	elseif sender == self.nodes.Button_refresh then
		if self.reader.refreshnum >= self.reader.maxrefreshnum then
			return g_showTipsById(2146)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_DIVINATIONREFRESH_REQ)

	elseif sender == self.nodes.Button_reward then
		g_openDlgWithName("UIActivityDivineReward",nil,{rewardpool = self.reader.rewardpool})

	elseif sender == self.nodes.Button_one then
		if ItemCache.getItemCount(self.reader.costitemid) < 1 then
			return g_openDlgWithName("UIGetAway", nil, {self.reader.costitemid})
		end
		local reader = activity_pb.MSG_ACTIVITY_DIVINATION_REQ()
		reader.costnum = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_DIVINATION_REQ, reader)

	elseif sender == self.nodes.Button_ten then
		if ItemCache.getItemCount(self.reader.costitemid) < 10 then
			return g_openDlgWithName("UIGetAway", nil, {self.reader.costitemid})
		end
		local reader = activity_pb.MSG_ACTIVITY_DIVINATION_REQ()
		reader.costnum = 10
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_DIVINATION_REQ, reader)

	elseif sender == self.nodes.Button_propadd then
		g_openDlgWithName("UIGetAway", nil, {self.reader.costitemid})
	end
end

return UIActivityDivine