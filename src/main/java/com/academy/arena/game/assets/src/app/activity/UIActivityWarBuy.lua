local UIActivityWarBuy = class('UIActivityWarBuy', UIBase)

function UIActivityWarBuy:onInit()
	self.csbPath = 'res/ccs/UIActivityWarBuy.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	for i,v in ipairs(self._args.rule.award) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		Panel_goods:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		self.nodes.ListView_reward:pushBackCustomItem(Panel_goods)
	end
	for i,v in ipairs(self._args.cost) do
		local Panel_goods0 = self.nodes.Panel_goods:clone()
		Panel_goods0:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods0, {configid = v.configid, netData = {count = v.count}})
		self.nodes.ListView_reward_0:pushBackCustomItem(Panel_goods0)
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_108.png",self)
	--print('self._args.rule.condition[2] = ', self._args.rule.condition[2])
	local info = RechargeCache.getRechargeDataByChargeid(self._args.rule.condition[2])
    self.info = info
    --dump(info)
    -- self.nodes.Text_buy:setString(string.format(g_getStrById(2091), self.info.price))
    local str = "%s".. "%s"
    self.nodes.Text_buy:setString(g_getChannelPaypriceByPaydata(self.info)  )
	self:addTouchEventListenerWithType(self.nodes.Button_buy, handler(self, self.buy))
end

function UIActivityWarBuy:buy()
	local info = self.info
    if info.product then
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

function UIActivityWarBuy:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            -- g_openDlgWithName('UIActivityWarUp',nil, {award = reader.award, level = self._args.level, unlocked = true}, 9999)
            self:close()
        end
	end
end

return UIActivityWarBuy