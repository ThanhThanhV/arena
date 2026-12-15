local UISupportFavorGift = class('UISupportFavorGift', UIBase)

function UISupportFavorGift:onInit()
	self.csbPath = 'res/ccs/UISupportFavorGift.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	local data = RechargeCache.giftlist
	self.nodes.Text_time:setString(g_getStrById(527)..'1')
    for i,v in ipairs(data) do
        if v.giftid == 22008 then
        	dump(v)
        	self.data = v
        	if v.buycount >= v.buymax and v.buymax > 0 then
        		g_gray(self.nodes.Text_buy)
        		self.nodes.Text_buy:setString(g_getStrById(3633))
        		self.nodes.Text_time:setString(g_getStrById(527)..'0')
        	else
	            self.nodes.Text_buy:setString(g_getChannelPaypriceByPaydata(v) )
	            self:addTouchEventListenerWithType(self.nodes.Button_buy, function()
		    	 	local info = v
			        local args = {
			                recharId = v.product, --商品id
			                productName =v.title, --商品名
			                productDes =v.describe, --商品描述
			                price = v.costnum, -- 价格
			                currency =info.currency, --币种 cyn  usd
			                rechargeproduct = info.rechargeproduct,
			                commodityid     = info.commodityid,
			            }
			        g_payFunc(args)
				end)
			end
        end
    end

end

function UISupportFavorGift:actionsCallBackEventBase(frame)
	self:delayFunc(function ()
		self.nodes.ListView_reward:removeAllChildren()
		for i,v in ipairs(self.data.award) do
			local Panel_item = self.nodes.Panel_item:clone()
			Panel_item:addChild(G_ItemAll:icon({configid = v.objid, netData = {count = v.num, configid = v.objid}}))
			g_showItemTips(Panel_item, {configid = v.objid, netData = {count = v.num, configid = v.objid}})
			self.nodes.ListView_reward:pushBackCustomItem(Panel_item)
		end
		local scalex = self.nodes.ListView_reward:getScaleX()
		self.nodes.ListView_reward:setPositionX(self.nodes.ListView_reward:getPositionX() + scalex*self.nodes.ListView_reward:getContentSize().width/2-scalex*(self.nodes.Panel_item:getContentSize().width)*#self.data.award / 2 - scalex *self.nodes.ListView_reward:getItemsMargin()*((#self.data.award - 1) / 2))
	end)
end

function UISupportFavorGift:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_NOTICECNANGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
		self:close()
	end
end

return UISupportFavorGift