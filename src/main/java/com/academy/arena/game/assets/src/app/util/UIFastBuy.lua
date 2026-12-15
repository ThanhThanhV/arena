local UIFastBuy = class("UIFastBuy",UIBase)

function UIFastBuy:onInit()
	self.csbPath = "res/ccs/UIFastBuy.csb"
	self:createNode()

	self.itemId = self._args[1]
	self.maxNeed = self._args[2] or 99
	self.need =  self._args[3]
	self.goodData = ShopCache.getFastByGoodData(self.itemId)

	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_have_num = g_seekWidgetByName(self._root,"Text_have_num")--g_getStrById(361)
	self.Text_goods_des = g_seekWidgetByName(self._root,"Text_goods_des")
	self.Text_buy_num = g_seekWidgetByName(self._root,"Text_buy_num")
	self.Text_goods_num = g_seekWidgetByName(self._root,"Text_goods_num")
	self.Text_goods_name = g_seekWidgetByName(self._root,"Text_goods_name")
	self.Image_bg_select_num = g_seekWidgetByName(self._root,"Image_bg_select_num")
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addNum))
	self.Button_sub = g_seekWidgetByName(self._root,"Button_sub",handler(self,self.subNum))
	self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.addMax))
	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.buyItem))
	self.Image_money = g_seekWidgetByName(self._root,"Image_money")
	self.Panel_buy = g_seekWidgetByName(self._root,"Panel_buy")
	g_seekWidgetByName(self._root,"Text_sell")
	g_seekWidgetByName(self._root,"Text_buy")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_have")

	local itemData = g_tab("TAB_Item",self.itemId)
	g_creatItem(nil,self.Panel_buy,self.itemId)
	self.Text_goods_name:setString(itemData.s_Name)
	self.Text_goods_name:setColor(g_getColor(itemData.Quality))
	self.Text_have_num:setString(string.format(g_getStrById(361),ItemCache.getItemCount(self.itemId)))
	self.Text_goods_des:setString(itemData.s_Describe)

	local Icon = g_tab("TAB_Item",self.goodData.costid,"Icon")
	self.Image_money:loadTexture("item_".. Icon .. ".png",1)
	self.selectNum = 1
	print("-0-------------",self.need)
	if self.need then
		self.selectNum = self.need - ItemCache.getItemCount(self.itemId)
	end
	self:drawPrice()
	self:checkBtnState()
end	

function UIFastBuy:buyItem()
	local buyPrice = math.ceil(self.goodData.price * self.goodData.num*self.goodData.discount/10000)
	if ItemCache.getItemCount(self.goodData.costid) < buyPrice * self.selectNum then
		g_showItemNotEnough(self.goodData.costid)
		return
	end

	local reader = shop_pb.MSG_SHOP_BUY_GOODS_REQ()
	reader.configid = 7
	reader.position = self.goodData.position
	reader.count = self.selectNum
	if g_IsInGuide() then
		reader.guidid,reader.guidid2 = g_getGuideNextId(G_BEGINNER_GUIDE_ID)
	else
		reader.guidid = 0
		reader.guidid2 = 0
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUY_GOODS_REQ,reader)
	self:close()
end

function UIFastBuy:drawPrice()
	local buyPrice = self.goodData.price
	self.Text_goods_num:setString(self.selectNum)
	g_setString(self.Text_buy_num,buyPrice * self.selectNum)
	if ItemCache.getItemCount(self.goodData.costid) < buyPrice * self.selectNum then
		self.Text_buy_num:setColor(cc.c3b(255,0,0))
	else
		self.Text_buy_num:setColor(cc.c3b(41,190,101))
	end
end

function UIFastBuy:addMax()
	local canBuyMax = math.floor(ItemCache.getItemCount(self.goodData.costid)/self.goodData.price)
	local max = math.min(self.maxNeed,canBuyMax)
	self.selectNum = max
	self:drawPrice()
	self:checkBtnState()
end

function UIFastBuy:addNum()
	self.selectNum = self.selectNum + 1
	self:drawPrice()
	self:checkBtnState()
end


function UIFastBuy:checkBtnState()
	if self.selectNum == 1 or self.selectNum == 0 then
		g_gray(self.Button_sub)
	else
		g_disGray(self.Button_sub)
	end
	if self.selectNum >= self.maxNeed then
		g_gray(self.Button_add)
	else
		g_disGray(self.Button_add)
	end
end

function UIFastBuy:subNum()
	if self.selectNum == 1 then
		return
	end

	self.selectNum = self.selectNum - 1
	self:drawPrice()
	self:checkBtnState()
end

return UIFastBuy