local UIActivityFundBuy = class("UIActivityFundBuy",UIBase)

function UIActivityFundBuy:onInit()
	self.csbPath = "ccs/UIActivityFundBuy.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_go",handler(self,self.buy))
	self.paydata = self._args.paydata
	self.imgIndex = self._args.imgIndex
	self.acData = self._args.acData
	self.listdatas = self._args.listdatas
	self.rechargeData = self._args.rechargeData
	printLog(self.rechargeData)
	self.Text_15 = g_seekWidgetByName(self._root,"Text_15")
	self.Image_fund = g_seekWidgetByName(self._root,"Image_fund")
	g_loadTextureByCode(self.Image_fund,"res/icon/UIActivityFund/activityfund_get_"..self.imgIndex .. ".png",self) 
	-- self.Text_15:setString(string.format(g_getStrById(1861),self.paydata.price))
	self.Text_15:setString(g_getChannelPaypriceByPaydata(self.paydata))
	-- self.Text_reward_1 = g_seekWidgetByName(self._root,"Text_reward_1")
	self.Panel_good = g_seekWidgetByName(self._root,"Panel_good")
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
	self.text_num = g_seekWidgetByName(self._root,"text_num")
	self.text_num:setString(self.acData.parameters[1])
	-- self.Text_reward_1:setString(self.acData.des)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_163.png",self)


	local margin = self.ListView_1:getItemsMargin()
	local allMargin = (#self.rechargeData.award - 1)*margin
	local boder = (self.ListView_1:getContentSize().width - allMargin - self.Panel_good:getContentSize().width*#self.rechargeData.award)/2
	local layout = nil

	for i,v in ipairs(self.rechargeData.award) do

		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_1:getContentSize().width,self.Panel_good:getContentSize().height)
			self.ListView_1:addChild(layout)
		end

		local Panel_item = self.Panel_good:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		Panel_item:addChild(nitem)
		local x = (i-1)*(self.Panel_good:getContentSize().width + margin ) + boder
		Panel_item:setPosition(cc.p(x,0))
		layout:addChild(Panel_item)
		-- self.ListView_1:pushBackCustomItem(Panel_item)
	end


	local reward = {}
	for i,v in ipairs(self.listdatas) do
		-- if v.progress >= v.condition[1] then
			for k,m in ipairs(v.cost) do
				table.insert(reward,m)
			end
		-- end
	end
	reward = self:mergeData(reward)

	local margin = self.ListView_2:getItemsMargin()
	local allMargin = (#reward - 1)*margin
	local boder = (self.ListView_2:getContentSize().width - allMargin - self.Panel_good:getContentSize().width*#reward)/2
	local layout = nil
	for i,v in ipairs(reward) do
		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_2:getContentSize().width,self.Panel_good:getContentSize().height)
			self.ListView_2:addChild(layout)
		end
		local Panel_item = self.Panel_good:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		Panel_item:addChild(nitem)

		local x = (i-1)*(self.Panel_good:getContentSize().width + margin ) + boder
		Panel_item:setPosition(cc.p(x,0))
		layout:addChild(Panel_item)
		-- self.ListView_2:pushBackCustomItem(Panel_item)
	end

end

function UIActivityFundBuy:haveData(datas,configid)
	for i,v in ipairs(datas) do
		if v.configid == configid then
			return v
		end
	end
end

function UIActivityFundBuy:mergeData(reward)
	local temp = {}
	for i,v in ipairs(reward) do
		local data = {
			configid = v.configid,
			count = v.count
		}
		table.insert(temp,data)
	end
	local tdatas = {}
	for i,v in ipairs(temp) do
		local hData = self:haveData(tdatas,v.configid)
		if  hData then
			hData.count = hData.count + v.count
		else
			table.insert(tdatas,v)
		end
	end
	return tdatas
end

function UIActivityFundBuy:checkCanBuy()
	local data = ActivityCache.getGmdataByPicidAndActid(self.acData.activityid, self.acData.picture)
	local datas = {}
	for k,gmdata in pairs(ActivityCache.datacaches) do
		if data.activityname == gmdata.activityname then
			table.insert(datas,gmdata)
		end
	end
	table.sort( datas,function (a,b)
		return a.picture < b.picture
	end)

	local index = 0
	for i,v in ipairs(datas) do
		if data.picture == v.picture then
			index = i
		end
	end

	if not datas[index-1] then
		return true
	end

	for i,v in ipairs(datas[index-1].rule) do
		if v.ruletype == 1035 and v.progress > 0 then
			return true
		end
	end
	return false
end

function UIActivityFundBuy:buy( ... )
	if not self:checkCanBuy() then
		g_showTipsById(3113)
		return
	end
	dump(self.paydata)
	local args = {
        recharId = self.paydata.product, --商品id
        productName =self.paydata.title, --商品名
        productDes =self.paydata.describe, --商品描述
        price = self.paydata.price, -- 价格
        currency =self.paydata.currency, --币种 cyn  usd
        rechargeproduct = self.paydata.rechargeproduct,
        commodityid     = self.paydata.commodityid,
    }
    g_payFunc(args)
    g_not_show_act_reawrd = true
    g_isBuyActivityFunc = true
    self:close()
end

return UIActivityFundBuy