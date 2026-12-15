--英雄豪礼
local UIActivityWishGift = class('UIActivityWishGift', ActBase)

function UIActivityWishGift:uiInit()
	self.csbPath = 'res/ccs/UIActivityWishGift.csb'
	self:createNode()
	local Text_tips = g_createRichLabelByCopy(self.nodes.Text_tips, g_getStrById(2811))
	self:addTouchEventListenerWithType(self.nodes.Button_question, handler(self, self.showrule))
	if (FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya")) and Text_tips then
        Text_tips:setContentSize(550,0)
        Text_tips:ignoreContentAdaptWithSize(false)
        Text_tips:formatText()
    end
end

function UIActivityWishGift:showrule()
	if self.data then
		g_openDlgWithName("UIRule",nil,{nil, self.data.des})
	end
end

function UIActivityWishGift:drawUI()
	if self.notdraw then
		return
	end
	self.notdraw = nil
	self.rules1035 = {}
	self.rules1061 = {}
	self.extgmdata = ActivityCache.getGmdataByAnyActid(ActBase.ACTID1040)
	if not self.extgmdata then
		self.extgmdata = ActivityCache.getGmdataByAnyActid(ActBase.ACTID1071)
	end
	-- g_loadTextureByCode(self.nodes.Image_heros, 'res/icon/UIWishHeros/wishhero_'..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Photoid..'.png', self)
	
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == ActBase.RULE_1061 then
			table.insert(self.rules1061, v)
		elseif v.ruletype == ActBase.RULE_1035 then
			table.insert(self.rules1035, v)
		end
	end

	table.sort(self.rules1061, function(a, b)
		if a.index ~= b.index then
			return a.index < b.index
		end
	end) 
	-- local args = {
	--     parentUI = self, -- 父节点
	--     listView = self.nodes.ListView_gifts, -- 列表
	--     num = 1, --每行多少列
	--     datas = self.rules1061, --所有数据
	--     item = self.nodes.Panel_gifts, -- 需要多次创建的控件
	--     updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	--     maxNum = #self.rules1061, --最大数据  应该跟datas 长度 一样
	--     itemAction = nil, -- 控件效果 有默认的
	--     parentLayer = nil, -- 默认参数 可以不传
	--     boder = nil, -- 默认参数 可以不传 会自动计算
	--     index = nil, -- 默认参数 可以不传 默认从1 开始
	--     haveAction = nil, -- 是否要动画
	--     showNum = #self.rules1061 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	-- }
	-- g_createListViewItemNew(args)
	self:stopAllActions()
	self.nodes.ListView_gifts:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_gifts, 1, self.rules1061, self.nodes.Panel_gifts, handler(self, self.drawItem), #self.rules1061)

	if self.extgmdata then
		self.data9003 = {}
		for i,v in ipairs(self.extgmdata.rule) do
			if v.ruletype == 9003 then
				table.insert(self.data9003,v)
			end
		end
		for k,j in ipairs(self.data9003) do 
			local Panel_hero = g_seekWidgetByName(self.nodes.Panel_root1, 'Panel_hero_'..k)
			if Panel_hero then
				local heroid = self.data9003[k].condition[3]
				local RoleShapesID = LocalData.getHeroBaseInfo(heroid, g_tab("TAB_Hero", heroid, 'InitialStar')).RoleShapesID
				local effect = GameEffect.createEffect(self,0,RoleShapesID, nil, nil, false, true)
			    effect:setScale(0.5)
			    effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
			    effect:setAnimation(0,"holdon",true)
			    effect:addTo(Panel_hero)
			end
		end
	end
end

function UIActivityWishGift:update()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_time:setString(str)
end

function UIActivityWishGift:updateItem(reader)
	for i,v in ipairs(self.data.rule) do
		if v.index == reader.index then
			v.rewardstatus = reader.rewardstatus
			self.data.rule[i].rewardstatus = reader.rewardstatus
			if v.ruletype == ActBase.RULE_1035 then
				v.progress = v.condition[1]
				self.data.rule[i].progress = v.condition[1]
				for j,k in ipairs(self.rules1035) do
					if k.index == reader.index then
						k.progress = k.condition[1]
						self.rules1035[j].progress = k.condition[1]
						break
					end
				end
				for j,k in ipairs(self.nodes.ListView_gifts.cells) do
					if k and k ~= 'nil' then
						if v.index == k.index  then
							self:drawItem(k)
							break
						end
					end
				end
			else
				for j,k in ipairs(self.nodes.ListView_gifts.cells) do
					if k and k ~= 'nil' then
						if v.condition[3] == k.index  then
							k.data = v
							self:drawItem(k)
							break
						end
					end
				end
			end
			break
		end
	end
end

function UIActivityWishGift:drawItem(item)
	local data = item.data
	local Panel_gift_icon = g_seekWidgetByName(item, 'Panel_gift_icon')
	local Image_lock = g_seekWidgetByName(item, 'Image_lockSS') 
	local Image_get = g_seekWidgetByName(item, 'Image_getSS') 
	local Text_buy = g_seekWidgetByName(item, 'Text_buy')
	local Text_buy_1 = g_seekWidgetByName(item, 'Text_buy_1')
	local Text_buy_3 = g_seekWidgetByName(item, 'Text_buy_3')
	local Button_buy = g_seekWidgetByName(item, 'Button_buy',handler(self,self.buy))
	local Text_qian = g_seekWidgetByName(item, 'Text_qian')
	local Panel_effect = g_seekWidgetByName(item, 'Panel_effect')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	
	item.index = item.data.condition[3]
	Text_buy:setString(data.describe)
	
	
	local reaward = {}
	local payId = 0
	local data1035 = {}
	for i,v in ipairs(self.rules1035) do
		if data.condition[3] == v.index then
			reaward = v.award
			payId = v.condition[2]
			data1035 = v
			break
		end
	end
	local payData = RechargeCache.getRechargeDataByChargeid(payId)
	Button_buy.data = payData
	ListView_reward:removeAllChildren()
	for i,v in ipairs(reaward) do
		local awardItem = Panel_gift_icon:clone()
		awardItem:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
		awardItem:addChild(nitem)
		g_showItemTips(awardItem,{configid = v.configid})
		ListView_reward:pushBackCustomItem(awardItem)
	end
	g_gray(Button_buy)
	Panel_gift_icon:removeChildByTag(99999)
	local giftItem = G_ItemAll:icon({configid = data.award[1].configid,netData = data.award[1]})
	giftItem:setTag(99999)
	Panel_gift_icon:addChild(giftItem)
	-- giftItem:show_Image_lock()
	Image_get:hide()
	if data.rewardstatus ~= 0 then
		-- giftItem:setGray()?
		Image_get:show()
	end
	Panel_effect:removeAllChildren()
	if data.progress >= data.condition[1] then
		Image_lock:hide()
		g_disGray(Button_buy)
		-- giftItem:hide_Image_lock()
		if data.rewardstatus ~= 0 then
			g_showItemTips(Panel_gift_icon,{configid = data.award[1].configid})	
		else
			UIBase:addTouchEventListenerWithType(Panel_gift_icon,function (  )
				self.notdraw = true
				local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
				reader.gmid = self.reader.gmid
				reader.index = data.index
				reader.count = 1
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
			end)
			local gameEffect = GameEffect.createEffect(self,4, 39, nil, nil, false, true)	
			gameEffect:setPosition(cc.p(Panel_effect:getContentSize().width / 2, Panel_effect:getContentSize().height / 2))
			gameEffect:addTo(Panel_effect)
			gameEffect:setScale(0.83)
			gameEffect:setAnimation(0,"animation",true)
		end
		
	else
		Image_lock:show()
		g_showItemTips(Panel_gift_icon,{configid = data.award[1].configid})	
	end
	if data1035.progress >= data1035.condition[1] then
		g_gray(Button_buy)
	end
	Text_buy_1:setString("("..data.progress .."/".. data.condition[1]..")")
	Text_buy_3:setString(string.format( g_getStrById(1213),"("..data1035.progress .."/".. data1035.condition[1]..")" ) )
    Text_qian:setString(g_getChannelPaypriceByPaydata(payData) )

	
end

function UIActivityWishGift:buy(sender)
	local info = sender.data
	self.index = sender.index
	local args = {
			recharId = info.product, --商品id
			productName =info.title, --商品名
			productDes =info.describe, --商品描述
			price = info.price, -- 价格
			currency =info.currency, --币种 cyn  usd
			rechargeproduct = info.rechargeproduct,
			commodityid     = info.commodityid,
		}
	self.notdraw = true
	g_payFunc(args)
end

return UIActivityWishGift