local UIActivityCardFund = class("UIActivityCardFund",ActBase)

function UIActivityCardFund:uiInit()
	self.csbPath = 'res/ccs/UIActivityCardFund.csb'
    self:createNode()
	self.panels = {}
	for i=1,12 do
		local panel = g_seekWidgetByName(self._root,"Panel_reward_"..i)
		table.insert(self.panels,panel)
	end
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openTips))
	self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.showItem))
	self.Panel_day_reward = g_seekWidgetByName(self._root,"Panel_day_reward")
	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.buyItem))
	self.nodes.Image_card_got:hide()
	self.nodes.Text_1:hide()
	self.isFirst = true
	

	-- 
end

function UIActivityCardFund:drawUI(isDraw)
	if self.data then
		self:week()
	else
		if self.isFirst then
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ)
		end	
	end	
end	

function UIActivityCardFund:week(isDraw)
	if self.isFirst or isDraw then
	else
		return
	end	
	print(debug.traceback())
	self.isFirst = false
	self.rule1035s = false
	self.rule1035Data = {}
	self.gmid = self.data.gmid
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1035 then
			self.rule1035Data = v
			local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])

			if v.rewardstatus ~= 0 then
				-- self.nodes.Text_tips:hide()
				-- self.nodes.Button_buy:hide()
				self.rule1035s = true
				self.nodes.Text_buy:setString(g_getStrById(126))
			else
				self.nodes.Button_buy:show()
				self.nodes.Text_buy:setString(g_getChannelPaypriceByPaydata(payData))
				self.nodes.Button_buy.status = v.rewardstatus
				self.nodes.Button_buy.payData = payData
			end
		   
			-- self.nodes.Text_tips:setString(string.format(g_getStrById(3266), v.award[1].count))
		    break
		end
	end
	local awardData = {}
	self.totemData = {}
	self.isTom = true
	-- dump(awardData)
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1002 and v.condition[5] == 0 then
			local canreward = false
			if v.rewardstatus ~= 0 then
				v.sort = 20
			else
				v.sort = 10	
			end	
			table.insert(awardData,v)
		end
		if v.ruletype == 1002 and v.condition[5] == 1 then
			self.totemData = v			
		end

		if v.ruletype == 1002 and  self.rule1035s and  v.progress >= v.condition[1]  and v.rewardstatus == 0 then
			self.isTom = false
		end	
	end
	if self.rule1035s then
		self.nodes.Image_pointer:show()
	else
		self.nodes.Image_pointer:hide()
	end	
	if self.totemData.rewardstatus == 0 then
		self.isTom = false
	end	
	if self.isTom and self.rule1035s then
		self.nodes.Text_1:show()
		g_gray(self.Button_buy)
	else
		self.nodes.Text_1:hide()
		g_disGray(self.Button_buy)	
	end	
	if not isDraw then
		table.sort(awardData,function ( a,b )
			if a.sort ~= b.sort then
				return a.sort <b.sort
			end	
			if a.index ~= b.index then
				return a.condition[1] <b.condition[1]
			end	
		end)
	end	
	-- dump(awardData)
	self.awardData = awardData
	for i,v in ipairs(awardData) do
		local item = self.nodes.Panel_day_reward:clone()
		local panel = self.panels[i]
		local Image_black = g_seekWidgetByName(item,"Image_black"):hide()
		local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
		local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
		local Image_item = g_seekWidgetByName(item,"Image_item")
		local Image_reward_bg = g_seekWidgetByName(item,"Image_reward_bg")
		if v.rewardstatus > 0 then
			g_gray(Image_black)
			g_gray(Panel_item_effect)
			g_gray(Image_item)
			g_gray(Image_reward_bg)
		else
			g_disGray(Image_black)
			g_disGray(Panel_item_effect)
			g_disGray(Image_item)
			g_disGray(Image_reward_bg)
		end	
		local data = v 
		panel:removeAllChildren()
		if data.rewardstatus > 0 then
			Image_black:show()
		end	 
		if data.progress >= data.condition[1]  and data.rewardstatus == 0  then
			local effect = GameEffect.createEffect(self,4,198,nil,nil,false)
			effect:setPosition(item:getContentSize().width/2,item:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
			effect:addTo(Panel_item_effect)
			effect:setScale(0.8)
		end	
		local itemData = g_tab("TAB_Item",data.award[1].configid)
		-- if self.rule1035s and data.rewardstatus == 0 and data.progress >= data.condition[1]  then
		-- 	UIBase:addTouchEventListenerWithType(item,handler(self,self.getReward))
		-- else	
			g_showItemTips(item,{configid = data.award[1].configid})
		-- end	
		g_loadTextureByCode(Image_item,"res/icon/Item/item_"..itemData.Icon..".png",self)
		Text_item_num:setString(data.award[1].count)
		panel:addChild(item)
		panel.index = data.index
		item.index = data.index
		panel.progress = data.progress
		item:setPosition(0,0)
	end
	dump(self.totemData.award[1].configid)
	 g_loadTextureByCode(self.nodes.Image_card,"res/icon/UICard/card_"..g_tab("TAB_Totem",g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID'),"Icon")..".png",self)
	 dump(CardCache.getCard(g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID')))
	 if self:ishasCard(g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID')) then
	 	self.nodes.Image_own:show()
	 else
	 	self.nodes.Image_own:hide()
	 end
	UIBase:addTouchEventListenerWithType(self.nodes.Image_card,function (  )
		-- if self.rule1035s and self.totemData.rewardstatus == 0 and self.totemData.progress >= self.totemData.condition[1]  then

		-- 	self:getReward(self.totemData)
		-- else	
			g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID'), grade = 1, lv = 1}})
		-- end	
	end)

	self.nodes.Panel_card_effect:removeAllChildren()
	if self.rule1035s and self.totemData.rewardstatus == 0 and self.totemData.progress >= self.totemData.condition[1]  then
		local effect = GameEffect.createEffect(self,4,13,nil,nil,false)
		effect:setPosition(self.nodes.Panel_card_effect:getContentSize().width/2,self.nodes.Panel_card_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(self.nodes.Panel_card_effect)	
	end	
	if self.totemData.rewardstatus > 0 then
		self.nodes.Image_card_got:show()
	end	

end

function UIActivityCardFund:ishasCard(id)
	for i,v in ipairs(CardCache.info) do
        if id == v.configid then
            return v
        end
    end
end


function UIActivityCardFund:getReward(sender)
	
	if sender ~= self.totemData then
		self.isShowAction = true
	end	
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.data.gmid
	dump(sender)
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end


function UIActivityCardFund:drawAcUI(isDraw)
	if self.isFirst or isDraw then
	else
		return
	end	
	self.buyData = {}
	-- self.buy = self.fundData.rule[1]
	self.awardData = self.awardData or {}
	self.isGetDayAward = false
	-- self.nodes.Panel_round:setRotation(0)
	self.buyData = RechargeCache.getRechargeDataByChargeid(self.fundData.rechargeid)
	if #self.awardData == 0 then
		for i,v in ipairs(self.fundData.rule) do
			if v.day > 1 then
				table.insert(self.awardData,v)
			end	
		end
	end	
	self.nodes.Text_num:setString(g_tab("TAB_local",2013,"s_Describe_cn",true))
	
	if self.fundData.rule[1].status > 0 then
		self.nodes.Image_card_got:show()
	else
		
	end	
	

 	self.totemData = self.fundData.rule[1]
 	if (self.fundData.activation > 0 and self.totemData.status == 0) or self.fundData.activation == 0 then
		self.nodes.Image_pointer:hide()
	else
		self.nodes.Image_pointer:show()
	end	
	self.nodes.Panel_card_effect:removeAllChildren()
	if self.fundData.activation >0 and self.totemData.status == 0 then
		local effect = GameEffect.createEffect(self,4,13,nil,nil,false)
		effect:setPosition(self.nodes.Panel_card_effect:getContentSize().width/2,self.nodes.Panel_card_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(self.nodes.Panel_card_effect)	
	end	
    g_loadTextureByCode(self.nodes.Image_card,"res/icon/UICard/card_"..g_tab("TAB_Totem",g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID'),"Icon")..".png",self)
	UIBase:addTouchEventListenerWithType(self.nodes.Image_card,function (  )
		g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID'), grade = 1, lv = 1}})
	end)
	g_disGray(self.Button_buy)
    self.nodes.Text_buy:setString(string.format(g_getStrById(2256),  self.buyData.price) )
    self.day = self.fundData.day
    if self.fundData.activation > 0  then
    	self.nodes.Text_buy:setString(g_getStrById(126))
    	if self.totemData.status > 0 then
			self.firstAwardIsGet = true
		else
			self.firstAwardIsGet = false
		end	
    end	
  
		

	if self.totemData.status > 0 then
		-- if (self.day == self.awardData[1].day  and self.awardData[1].status > 0 ) or self.day ~= self.awardData[1].day  then
	 --    	if self.fundData.activation > 0  then
		-- 		g_gray(self.Button_buy)
		-- 	end
		
		-- end	.
		if self.fundData.rule[self.day].status > 0 and self.fundData.activation > 0 then
			g_gray(self.Button_buy)
		end	
	else
		if self.fundData.activation > 0  then
			g_disGray(self.Button_buy)
		end
	end	
   
	if self.fundData.activation> 0  then
		
		if self.totemData.status > 0 then
			self.nodes.Text_1:show()
		end	
		if self.fundData.rule[self.day].status > 0  then
			self.nodes.Text_1:setString(g_getStrById(3446)) -- ming tian ke ling qu 
			self.nodes.Text_1:setColor(g_convertColor("FFFFFF"))
		else
			self.nodes.Text_1:setString(g_getStrById(138)) -- ke lingqu
			self.nodes.Text_1:setColor(g_convertColor("008000"))
		end	

	end
	if self.isFirst then
	    table.sort(self.awardData,function ( a,b )
			if a.status ~= b.status then
				return	a.status < b.status
			end
			if a.day ~= b.day then
				return a.day < b.day 
			end		
		end)
	end	
	self.isFirst = false
	for i,v in ipairs(self.panels) do
		local item = self.Panel_day_reward:clone()
		local Image_black = g_seekWidgetByName(item,"Image_black"):hide()
		local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
		local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
		local Image_item = g_seekWidgetByName(item,"Image_item")
		local Image_reward_bg = g_seekWidgetByName(item,"Image_reward_bg")
		if self.totemData.status == 0 then
			g_gray(Image_black)
			g_gray(Panel_item_effect)
			g_gray(Image_item)
			g_gray(Image_reward_bg)
		else
			g_disGray(Image_black)
			g_disGray(Panel_item_effect)
			g_disGray(Image_item)
			g_disGray(Image_reward_bg)
		end	
		local data = self.awardData[i] 
		
		v:removeAllChildren()
		if data.status > 0 then
			Image_black:show()
		end	 
		if data.day <= self.day and data.status == 0 and self.firstAwardIsGet then
			local effect = GameEffect.createEffect(self,4,198,nil,nil,false)
			effect:setPosition(item:getContentSize().width/2,item:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
			effect:addTo(Panel_item_effect)
			effect:setScale(0.8)
		end	
		local itemData = g_tab("TAB_Item",data.award[1].configid)
		g_showItemTips(item,{configid = data.award[1].configid})

		g_loadTextureByCode(Image_item,"res/icon/Item/item_"..itemData.Icon..".png",self)
		Text_item_num:setString(data.award[1].count)
		v:addChild(item)
		v.day = data.day
		item:setPosition(0,0)
	end	
end

function UIActivityCardFund:buyItem(sender)
	if sender.payData or self.rule1035s then
		if self.rule1035s then
			if self.totemData.rewardstatus == 0 then
				self.getAwardData = self.totemData
				self:getReward(self.totemData)
			else	
				if self.getIndex then
					self.getIndex = self.getIndex + 1
				else	
					self.getIndex = 1
				end	
				self.getAwardData = self.awardData[self.getIndex]
				self:getReward(self.awardData[self.getIndex])
			end	
			g_gray(sender)
			return
		end	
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
	    return
	end
	if self.fundData.activation >0  then
		if self.totemData.status > 0 then
			local tab = table.clone(self.awardData)
			table.sort(tab,function ( a,b )
				if a.status ~= b.status then
					return	a.status < b.status
				end
				if a.day ~= b.day then
					return a.day < b.day 
				end		
			end)
			local reader = activity_pb.MSG_ACTIVITY_GETBARGAINFUND_REQ()
			reader.index = tab[1].day
			reader.gmid = self.fundData.gmid
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_REQ,reader)
		
		else
			print(self.totemData.day)
			local reader = activity_pb.MSG_ACTIVITY_GETBARGAINFUND_REQ()
			reader.index = self.totemData.day
			reader.gmid = self.fundData.gmid
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_REQ,reader)
		
	    end    
        
    else
        local info = self.buyData
        local args = {
                recharId = info.product, --商品id
                productName =info.title, --商品名
                productDes =info.describe, --商品描述
                price = info.price, -- 价格
                currency =info.currency, --币种 cyn  usd
                rechargeproduct = info.rechargeproduct,
                commodityid     = info.commodityid,
            }
        g_payFunc(args)
    end
end

function UIActivityCardFund:showItem()
	g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", self.totemData.award[1].configid, 'TotemID'), grade = 3, lv = 50}})
end

function UIActivityCardFund:openTips( ... )
	printLog(self.reader)
	if self.data then
		if self.data.des == "" then
		    g_openDlgWithName("UIRule",DlgManager._border,{90})
		else
			g_openDlgWithName("UIRule",DlgManager._border,{nil,self.data.des})
		end	 
	else	
		if self.reader.sinfo.des == "" then
		    g_openDlgWithName("UIRule",DlgManager._border,{90})
		else
			g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.sinfo.des})
		end	 
	end	  
end

function UIActivityCardFund:update()
	if self.data then
		local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.nodes.Text_buy_num_5:setString(str)
	    self.nodes.Text_buy_des:hide()
	end	
	if self.fundData and self.fundData.day then
		if self.fundData.activation == 0 then
		 	local str,senconds = g_getTimeLoadString(self.fundData.endtime)
		    self.nodes.Text_buy_num_5:setString(str)
		    self.nodes.Text_buy_des:hide()
		else
			self.nodes.Text_buy_des:setString(g_getStrById(2160)) 
			self.nodes.Text_buy_des:show()
			self.nodes.Text_buy_num_5:setString(self.fundData.day.."/"..#self.fundData.rule)
		end    
	end
end

function UIActivityCardFund:textFunc( func )
	self:delayFunc(function ( ... )
		local rot = cc.RotateBy:create(0.5, -360/12)
	    local call = cc.CallFunc:create(function (  )
	    	if func then
	    		func()
	    	end	
	    end)
	    local action_ = cc.Sequence:create(rot,call)
	    self.nodes.Panel_round:runAction(action_)

	    for i,v in ipairs(self.panels) do
			local rot = cc.RotateBy:create(0.5, 360/12)
			v:runAction(rot)
		end
	end,1)
	
end

function UIActivityCardFund:onMessage(msgId,reader)	
    if msgId == msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_RESP then
        if reader.returncode == 0 then
        	g_award(reader)
        	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ,reader)
        	if reader.gmid == self.fundData.gmid then
        		for i,v in ipairs(self.fundData.rule) do
        			if v.day == reader.index then
        				v.status = 1
        				break
        			end	
        		end
        		for i,v in ipairs(self.awardData) do
        			if v.day == reader.index then
        				v.status = 1
        				break
        			end	
        		end
        		for i,v in ipairs(self.panels) do
        			if v.day == reader.index then
	        			g_seekWidgetByName(v,"Image_black"):show()
	        			break
	        		end
        		end
	        	if self.totemData.status > 0 and self.totemData.day ~= reader.index then
					self:textFunc()
				else
					self:drawAcUI(true)
				end		
        	end	
        end
    elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
        if reader.returncode == 0 then
            -- self:drawAcUI(true)
            g_award(reader)
            printLog(reader)
            if self.data then
            	self.rule1035Data.rewardstatus = 100
            	self:drawUI(true)
            else	
	            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ,reader)
        	end
        end   
    elseif msgId == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then
        if reader.returncode == 0 then
            for i,v in ipairs(reader.list) do
                if v.activityid == 1035 then
                    self:drawAcUI(true)
                end
            end
        end
    elseif msgId == msg_pb.MSGID_ACTIVITY_BARGAINFUND_RESP then
		if reader.returncode == 0 then
			-- self.fundData = {}
			-- printLog(reader)
			-- if self.isFirst then
				self:initActData(reader)
				if g_manager:find('UIActivityCardFund') then
					self:drawAcUI(true)
				end
			-- end	
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			printLog(reader)
			if self.getAwardData then
				dump(self.getAwardData )
				for i,v in ipairs(self.data.rule) do
					if v.index == self.getAwardData.index then
						v.rewardstatus = 100 
						break
					end	
				end
				for i,v in ipairs(self.panels) do
        			if v.index == self.getAwardData.index then
	        			g_seekWidgetByName(v,"Image_black"):show()
	        			g_seekWidgetByName(v,"Panel_item_effect"):removeAllChildren()
	        			break
	        		end
        		end
				self.getAwardData.rewardstatus = 100
			end	
			self.totemData.progress = 1
			self.rule1035Data.rewardstatus = 100
			if 	self.isShowAction  then
				self.isShowAction = false
				self:textFunc(function (  )
					self.isTom = true
					for i,v in ipairs(self.data.rule) do
						if v.ruletype == 1002 and v.condition[5] == 0 then
							local canreward = false
							if v.rewardstatus ~= 0 then
								v.sort = 20
							else
								v.sort = 10	
							end	
						end
						if v.ruletype == 1002 and v.condition[5] == 1 then
							self.totemData = v			
						end

						if v.ruletype == 1002 and  self.rule1035s and  v.progress >= v.condition[1]  and v.rewardstatus == 0 then
							self.isTom = false
						end	
					end
					if self.rule1035s then
						self.nodes.Image_pointer:show()
					else
						self.nodes.Image_pointer:hide()
					end	
					if self.totemData.rewardstatus == 0 then
						self.isTom = false
					end	
					if self.isTom and self.rule1035s then
						self.nodes.Text_1:show()
						g_gray(self.Button_buy)
					else
						self.nodes.Text_1:hide()
						g_disGray(self.Button_buy)	
					end	
				end)
				-- self:week(true)
			else
				self:week(true)	
			end
		end
    end
end

function UIActivityCardFund:initActData(reader)
	if reader.sinfo.gmid == 0 then
		ActivityCache.datacaches[self.reader.gmid] = nil
		g_city_activity:drawEventsAct()
		g_closeActivityView()
		return
	end
	self.fundData = {}
	self.fundData.rule = {}
	self.fundData.gmid = reader.sinfo.gmid
	self.fundData.activityname = reader.sinfo.activityname
	self.fundData.status = reader.sinfo.status
	self.fundData.effectid = reader.sinfo.effectid
	self.fundData.des = reader.sinfo.des
    self.fundData.outside = reader.sinfo.outside
    self.fundData.inside = reader.sinfo.inside
    self.fundData.picture = reader.sinfo.picture
    self.fundData.delayday = reader.sinfo.delayday
    self.fundData.activityid = reader.sinfo.activityid
    self.fundData.starttime = reader.sinfo.starttime
    self.fundData.endtime = reader.sinfo.endimte
	for i,v in ipairs(reader.list) do
		local data = {}
		self.fundData.period = v.period
		self.fundData.rechargeid = v.rechargeid
		self.fundData.activation = v.activation
		self.fundData.day = v.day
		data.award = {}
		for k,p in ipairs(v.reward) do
			local award = {}
			award.day = p.day
			award.status = p.status
			award.award = {}
			for _i,_v in ipairs(p.award) do
				local data = {}
				data.configid = _v.configid
				data.count = _v.count
				data.rewardtype = _v.rewardtype
				table.insert(award.award,data)
			end
			table.insert(data.award,award)
		end
		-- table.insert(self.fundData.rule,data)
		self.fundData.rule = data.award
	end

	-- dump(self.fundData)
end

return UIActivityCardFund