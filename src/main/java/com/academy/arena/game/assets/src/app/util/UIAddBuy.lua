local UIAddBuy = class("UIAddBuy",UIBase)

function UIAddBuy:onInit()
	self.csbPath = "res/ccs/UIAddBuy.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_des2")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_cancle")
	g_seekWidgetByName(self._root,"Text_sure")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_buy")

	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureOk))
	g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
	self.Text_func_des = g_seekWidgetByName(self._root,"Text_func_des")
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_buy_num = g_seekWidgetByName(self._root,"Text_buy_num")

	self.needMoney = self._args.needMoney
	self.funcDes = self._args.funcDes
	self.buyNum = self._args.buyMaxNum - self._args.buyNum
	self.buyMaxNum = self._args.buyMaxNum
	self.call = self._args.call
	self:updateDraw()
end

function UIAddBuy:sureOk()
	if self.buyNum <= 0 then
		g_showTipsById(1251)
		return
	end
	if self.call then
		self.call()
	end
	self:close()
end

function UIAddBuy:updateDraw()
	self.Text_num:setString(self.needMoney)
	self.Text_func_des:setString(self.funcDes)
	self.Text_buy_num:setString(self.buyNum.."/"..self.buyMaxNum)
end



return UIAddBuy