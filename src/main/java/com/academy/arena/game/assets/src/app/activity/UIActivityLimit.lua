local UIActivityLimit = class('UIActivityLimit', UIBase)

function UIActivityLimit:onInit()
	self.csbPath = 'res/ccs/UIActivityLimit.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self,self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_cost, handler(self,self.buyFunc))
	-- self:addTouchEventListenerWithType(self.nodes.Button_right, handler(self,self.changeFunc))
	-- self:addTouchEventListenerWithType(self.nodes.Button_left, handler(self,self.changeFunc))
	self.nodes.ListView_goods.inity = self.nodes.ListView_goods:getPositionY()
	self.nodes.Image_bg.inity = self.nodes.Image_bg:getPositionY()
	-- self.nodes.Text_describe.inity = self.nodes.Text_describe:getPositionY()
	-- -- self:updateMainList()
	RechargeCache.RECHANGE_6_NEW = {} --新礼包红点，清除
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_LIMITGIFTPACK_REQ) 
	-- self._actions:play("move_action",false)
	-- self.isFrist = true
	self:showReddot()
	self:hide()
end
function UIActivityLimit:moveAction()
	-- if self.isFrist then
	-- 	self.isFrist = false
	-- else
		if not self.isAnition then
			local x = -318
			local y = 307
			-- self.nodes.Image_hero:setPosition(-318,321)
			local x2 = 318
			local y2 = 307
			local moveTo = cc.MoveTo:create(0.2,cc.p(x2 ,y2))
			local callFunc = cc.CallFunc:create(function ()
				self.isAnition = false
			end)
			local seq = cc.Sequence:create(moveTo,callFunc)
			-- self.nodes.Image_hero:runAction(seq)
			self.isAnition = true
		end
		
	-- end
	
	
end
function UIActivityLimit:updateMainList()
	self.giftdata = RechargeCache.openGiftList[RechargeCache.RECHANGE_6]
	if self.giftdata and #self.giftdata > 0 then
		table.sort(self.giftdata, function(a, b)
			if g_tab('TAB_GiftPop', a.popid, 'ShowPosition') ~= g_tab('TAB_GiftPop', b.popid, 'ShowPosition') then
				return g_tab('TAB_GiftPop', a.popid, 'ShowPosition') < g_tab('TAB_GiftPop', b.popid, 'ShowPosition')
			end
		end)
		self.nodes.ListView_4:removeAllChildren()
		for i,v in ipairs(self.giftdata) do
			if g_server_time < v.surplustime + g_init_zone_time then
				local Panel_type
				if g_tab('TAB_GiftPop', v.popid, 'GiftBg') == 1 then
				 	Panel_type					= self.nodes.Button_btn_0:clone()
				else
					Panel_type					= self.nodes.Button_btn:clone()
				end
				local Text_1 					= g_seekWidgetByName(Panel_type, 'Text_1')
				local Panel_slide = g_seekWidgetByName(Panel_type,"Panel_slide")
				-- local Image_type 					= g_seekWidgetByName(Panel_type, 'Image_type')
				-- local Button_crossing 				= g_seekWidgetByName(Panel_type, 'Button_crossing', handler(self, self.tabbuttonSelected))
				self:addTouchEventListenerWithType(Panel_type, handler(self, self.tabbuttonSelected))
				-- Panel_type.Panel_select_effect		= g_seekWidgetByName(Panel_type, 'Panel_select_effect')
				-- Panel_type.Image_select 			= g_seekWidgetByName(Panel_type, 'Image_select')
				Panel_type.data 					= v
				Panel_type.index                    = i
				Panel_type.popid                    = v.popid
				-- Button_crossing.index 				= i
				-- Panel_type.Button_crossing 			= Button_crossing
				-- Text_1:getVirtualRenderer():setMaxLineWidth(Text_1:getContentSize().width)
				-- Text_1:ignoreContentAdaptWithSize(true)
				Text_1:setString(g_tab('TAB_GiftPop', v.popid, 's_Title'))
				g_setLabelScale(Text_1)
				dump(v)
				-- Text_1:setContentSize(Text_1:getContentSize().width,Text_1:getContentSize().height + 10   ) 

				-- g_setLabelScale(Text_1)
				-- Panel_slide:setContentSize(Panel_slide:getContentSize().width,Text_1:getContentSize().height   ) 
				-- Text_1:setPositionY(Text_1:getContentSize().height/2 )
				-- Panel_slide:setPositionY(Panel_slide:getPositionY() - 5)
				-- g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..g_tab('TAB_GiftPop', v.popid, 'ActivityBtn')..".png",self)
				self.nodes.ListView_4:pushBackCustomItem(Panel_type)
			end
		end
		if self._args.popid then
			local initindex = 1
			for i,v in ipairs(self.nodes.ListView_4:getItems()) do
				if v.popid == self._args.popid then
					initindex = i
					break
				end
			end
			self:tabbuttonSelected(self.nodes.ListView_4:getItems()[initindex])
		else
			self:tabbuttonSelected(self.nodes.ListView_4:getItems()[1])
		end
		self:changeFunc()
	else
		if g_manager:find('UICityActivity') then
			g_manager:find('UICityActivity'):drawEventsAct()
		end
		self:close()
	end
end

function UIActivityLimit:tabbuttonSelected(sender)
	-- self._actions:play("move_action",false)
	self:moveAction()
	self.changeindex = sender.index
	for i,v in ipairs(self.nodes.ListView_4:getItems()) do
		if v.index == sender.index then
			-- v.Image_select:show()
			-- v.Panel_select_effect:removeAllChildren()
			 v:setBright(false)
            -- g_seekWidgetByName(v, 'Text_1'):setColor(cc.c3b(113,49,11))
		 	self:drawTypeView(v.data)
		else
			v:setBright(true)
            -- g_seekWidgetByName(v, 'Text_1'):setColor(cc.c3b(242,226,176))
			-- v.Image_select:hide()
			-- v.Panel_select_effect:removeAllChildren()
		end
	end
	self:changeFunc()
end

function UIActivityLimit:changeFunc(sender)
	if sender then
		if sender == self.nodes.Button_right then
			self.changeindex = self.changeindex + 1
		elseif sender == self.nodes.Button_left then
			self.changeindex = self.changeindex - 1
		end
		self:tabbuttonSelected(self.nodes.ListView_4:getItems()[self.changeindex])
	end
	-- self.nodes.Button_left:show()
	-- self.nodes.Button_right:show()
	if self.changeindex == 1 then
		-- self.nodes.Button_left:hide()
	end
	if self.changeindex == #self.nodes.ListView_4:getItems() then
		-- self.nodes.Button_right:hide()
	end
	if sender then
		if sender == self.nodes.Button_right then
			if self.nodes.ListView_4:getInnerContainer():getPositionX() > self.nodes.ListView_4:getContentSize().width - self.nodes.ListView_4:getInnerContainer():getContentSize().width then
				self.nodes.ListView_4:getInnerContainer():setPositionX(-(self.changeindex - 1) * self.nodes.Button_btn:getContentSize().width - (self.changeindex - 1) * self.nodes.ListView_4:getItemsMargin())
			end
		else
			self.nodes.ListView_4:getInnerContainer():setPositionX(-(self.changeindex - 1) * self.nodes.Button_btn:getContentSize().width - (self.changeindex - 1) * self.nodes.ListView_4:getItemsMargin())
		end
	end
end

function UIActivityLimit:drawTypeView(data)
	self.data = data
	self.nodes.Text_number:setString(g_getStrById(527)..(math.max( self.data.buymax - self.data.buycount,0 )))
	self.nodes.Text_cost:setString(g_getChannelPaypriceByPaydata(self.data))
	dump(self.data)
	if g_tab('TAB_GiftPop', data.popid, 'ShowNum') == 1 then
		self.nodes.Image_level_bg:show()
		self.nodes.Image_nomel_bg:hide()
		self.nodes.Image_level_bg:loadTexture('ui_activitylimit_12.png',1)
		if g_tab('TAB_GiftPop', data.popid, 'GiftBg') == 1 then
			self.nodes.Image_level_bg:loadTexture('ui_activitylimit_10.png',1)
		else
			self.nodes.Image_level_bg:loadTexture('ui_activitylimit_12.png',1)
		end
		self.nodes.BitmapFontLabel_level:setString(g_tab('TAB_GiftPop', data.popid, 'u_Parameter')[1])
		g_loadTextureByCode(self.nodes.Image_level, 'res/icon/UIActivity/activity_limit_'..self.data.icon..'.png',self)
	else
		self.nodes.Image_level_bg:hide()
		self.nodes.Image_nomel_bg:show()
		if g_tab('TAB_GiftPop', data.popid, 'GiftBg') == 1 then
			self.nodes.Image_nomel_bg:loadTexture('ui_activitylimit_9.png',1)
		else
			self.nodes.Image_nomel_bg:loadTexture('ui_activitylimit_11.png',1)
		end
		-- self.nodes.Image_nomel_bg:loadTexture('ui_activitylimit_11.png',1)
		g_loadTextureByCode(self.nodes.Image_nomel, 'res/icon/UIActivity/activity_limit_'..self.data.icon..'.png',self)
	end
	if g_tab('TAB_GiftPop', data.popid, 'GiftBg') == 1 then
		self.nodes.Image_1:loadTexture('ui_activitylimit_1.png', 1)
		self.nodes.Image_bg:loadTexture('ui_activitylimit_3.png', 1)
	else
		self.nodes.Image_1:loadTexture('ui_activitylimit_2.png', 1)
		self.nodes.Image_bg:loadTexture('ui_activitylimit_4.png', 1)
	end
	print('res/icon/UIActivityLimit/activiitylimit_'..self.data.icon..'.png')
	-- self.nodes.Text_describe:setString(g_tab('TAB_GiftPop', data.popid, 's_Describe'))
	-- g_loadTextureByCode(self.nodes.Image_hero, 'res/icon/UIActivityLimit/activiitylimit_'..self.data.icon..'.png', self)
	self:stopAllActions()
	self.nodes.ListView_goods:removeAllChildren()
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_goods, -- 列表
		    num = 4, --每行多少列
		    datas = self.data.award, --所有数据
		    item = self.nodes.Panel_item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    -- maxNum = #self._args.rewardpool, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
	self.nodes.ListView_goods:setTouchEnabled(false)
	-- g_createListViewItem(self, self.nodes.ListView_rally, 4, self.data.award, self.nodes.Panel_item, handler(self, self.drawItem), #self.data.award)
	if #self.data.award > 4 then
		-- self.nodes.ListView_goods:setContentSize(self.nodes.ListView_goods:getContentSize().width, 240)
		self.nodes.ListView_goods:setPositionY(self.nodes.ListView_goods.inity)
		
		self.nodes.Image_bg:setContentSize(self.nodes.Image_bg:getContentSize().width, 274)
		self.nodes.Image_bg:setPositionY(self.nodes.Image_bg.inity)
		-- self.nodes.Text_describe:setPositionY(self.nodes.Text_describe.inity)
		-- self.nodes.Panel_cost:setPositionY(self.nodes.Image_1:getPositionY() - 140)
	else
		self.nodes.ListView_goods:setPositionY(self.nodes.ListView_goods.inity - 48)
		self.nodes.Image_bg:setContentSize(self.nodes.Image_bg:getContentSize().width, 161)
		self.nodes.Image_bg:setPositionY(self.nodes.Image_bg.inity + 15)
		-- self.nodes.Text_describe:setPositionY(self.nodes.Text_describe.inity - 114)
		-- self.nodes.ListView_goods:setContentSize(self.nodes.ListView_goods:getContentSize().width, 110)
		
		-- self.nodes.Panel_cost:setPositionY(self.nodes.Image_1:getPositionY() - 90)
	end
	self:show()
end

function UIActivityLimit:drawItem(item)
	local Panel_item = item
	Panel_item:addChild(G_ItemAll:icon({configid = item.data.objid, netData = {count = item.data.num}}))
	g_showItemTips(Panel_item, {configid = item.data.objid, netData = {count = item.data.num}})
end

function UIActivityLimit:update()
	if self.data then
		if g_server_time >= self.data.surplustime + g_init_zone_time then
			self.nodes.Text_times:setString(g_getStrById(1841))
		else
			local str,senconds = g_getTimeLoadString(self.data.surplustime)
			self.nodes.Text_times:setString(string.format(g_getStrById(1405), str))
		end
	end
end

function UIActivityLimit:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RECHARGE_UPDATE_LIMITGIFTPACK_RESP then
		self:updateMainList()
	elseif 	msgid == msg_pb.MSGID_RECHARGE_LIMITGIFTPACK_RESP then
		self.giftdata = RechargeCache.openGiftList[RechargeCache.RECHANGE_6]
		
		self:updateMainList()
	end
end

function UIActivityLimit:getActExitTimes(reader)
	local giftdata = RechargeCache.openGiftList[RechargeCache.RECHANGE_6]
	if giftdata and #giftdata > 0 then
		local surplustime = 0
		for i,v in ipairs(giftdata) do
			if v.surplustime + g_init_zone_time > g_server_time and v.surplustime + g_init_zone_time > surplustime then
				surplustime = v.surplustime + g_init_zone_time
			end
		end
		return surplustime - g_init_zone_time
	else
		return 0
	end
end

function UIActivityLimit:buyFunc()
	dump(self.data)
	if self.data.buymax - self.data.buycount <= 0 then
		self:updateMainList()
		return 
	end
	if self.data.costtype == 1 then
		local args = {
	        recharId = self.data.product, --商品id
	        productName =self.data.title, --商品名
	        productDes =self.data.describe, --商品描述
	        price = self.data.costnum, -- 价格
	        currency =self.data.currency, --币种 cyn  usd
	        rechargeproduct = self.data.rechargeproduct,
			commodityid     = self.data.commodityid,
	    }
		g_payFunc(args)
	else
		local reader = recharge_pb.MSG_RECHARGE_BUY_REQ()
		reader.giftid = self.data.giftid
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_BUY_REQ, reader)
	end
end

return UIActivityLimit