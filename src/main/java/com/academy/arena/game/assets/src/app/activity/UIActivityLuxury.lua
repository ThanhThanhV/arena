--超值周卡

local UIActivityLuxury = class("UIActivityLuxury",ActBase)

function UIActivityLuxury:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityLuxury.csb'
    self:createNode()

    self:addTouchEventListenerWithType(self.nodes.Button_buy,handler(self, self.buyCard))
print("=====================gmid",self.gmid)
    self.data = ActivityCache.datacaches[self.gmid]
    -- printLog(ActivityCache.datacaches[self.gmid])
end

function UIActivityLuxury:update( ... )
	self.nodes.Text_time:setString(string.format(g_getStrById(1405), g_getTimeLoadString(self.data.endtime) ))
	if self.Text__times_last then 
		if g_getAppointTimestamp(59, 59, 23) > g_server_time then
			self.Text__times_last:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) - g_server_time))
		else
			if not self._nextday then
				self._nextday = true
				for i,v in ipairs(self.data.rule) do
					v.progress = v.progress + 1
				end
				self.Text__times_last = nil
				self:drawUI()
			end
		end
	end
end

function UIActivityLuxury:drawUI( ... )
	local firstZero = nil
	self.Text__times_last = nil
	self.rule1035s = false
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1035 then
			local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])

			if v.rewardstatus ~= 0 then
				self.nodes.Text_tips:hide()
				self.nodes.Button_buy:hide()
				self.rule1035s = true
			else
				self.nodes.Button_buy:show()
			end
		    self.nodes.Text_buy:setString(g_getChannelPaypriceByPaydata(payData))
			self.nodes.Button_buy.status = v.rewardstatus
			self.nodes.Button_buy.payData = payData
			self.nodes.Text_tips:setString(string.format(g_getStrById(3266), v.award[1].count))
		    break
		end
	end
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1002 then
			local canreward = false
			local index = v.index - 1
			local item = self.nodes.Panel_item:clone()
			local Panel_day = g_seekWidgetByName(self._root,"Panel_day_"..index)
			local Image_get = g_seekWidgetByName(Panel_day,"Image_get_"..index)
			local Text_day = g_seekWidgetByName(Panel_day,"Text_day_"..index)
			local Text_name = g_seekWidgetByName(Panel_day,"Text_name_"..index)
			local ListView_next = g_seekWidgetByName(Panel_day,"ListView_next_"..index)
			local Text_name = g_seekWidgetByName(Panel_day,"Text_name_"..index)
			local Panel_effect_1 = g_seekWidgetByName(Panel_day,"Panel_effect_"..index)
			local Image_mask_1 = g_seekWidgetByName(Panel_day,"Image_mask_"..index):hide()
			Panel_effect_1:removeAllChildren()
			if v.rewardstatus ~= 0 then
				Image_get:show()
				Image_mask_1:show()
			else
				if v.progress >= v.condition[1] then
					local effect = GameEffect.createEffect(self,4,26,nil,nil,false, true)
				    effect:setPosition(Panel_effect_1:getContentSize().width/2,Panel_effect_1:getContentSize().height/2)
				    effect:setAnimation(0,"animation",true)
				    effect:addTo(Panel_effect_1)
				end
				Image_get:hide()
			end
			if firstZero == nil and v.rewardstatus == 0 and v.progress < v.condition[1] then
				firstZero = index --最近一天未达成，显示倒计时
			end
			if self.rule1035s and index == firstZero then
				self.Text__times_last = Text_day
			end
			Text_day:setString(v.describe)

			local nitem = G_ItemAll:icon({configid = v.award[1].configid, netData = {count = v.award[1].count}})
			item:addChild(nitem)
			ListView_next:removeAllItems()
			ListView_next:pushBackCustomItem(item)

			Text_name:setString(g_tab("TAB_Item",v.award[1].configid,"s_Name"))

			if v.progress >= v.condition[1] and v.rewardstatus == 0 then
				Text_day:setString(g_getStrById(333))
				self:addTouchEventListenerWithType(item,handler(self, self.getReward))
				item.index = v.index
				canreward = true
			else
				g_showItemTips(item,{configid = v.award[1].configid, netData = {count = v.award[1].count}})
			end

			if canreward then
				Text_day:setColor(g_convertColor('41FF5B'))
				-- Text__times_last:setColor(g_convertColor('4C3D25'))
			else
				Text_day:setColor(g_convertColor('FFFFFF'))
				-- Text__times_last:setColor(g_convertColor('817F7E'))
			end
		end
	end
end

function UIActivityLuxury:getReward(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityLuxury:buyCard(sender)
	if sender.status == 1 then
		return
	end
	local info = sender.payData
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
        -- dump(args)
    g_payFunc(args)
end

function UIActivityLuxury:updateItem()
	self:backendUpdate()
end

function UIActivityLuxury:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			print("=================购买")
			self:drawUI()
			self.nodes.Button_buy:hide()
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			-- g_award(reader)
		end
	end
end

return UIActivityLuxury