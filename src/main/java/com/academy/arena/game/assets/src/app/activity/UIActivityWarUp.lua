local UIActivityWarUp = class('UIActivityWarUp', UIBase)

function UIActivityWarUp:onInit()
	self.csbPath = 'res/ccs/UIActivityWarUp.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_lv_up,"res/icon/UIActivity/activity_war_get_2.png",self)
	if #self._args.award >3 then
		g_createListViewItem(self, self.nodes.ListView_goods, 3, self._args.award, self.nodes.Panel_goods, handler(self, self.drawItem), #self._args.award)
	else
		local rewardDataNum = #self._args.award
		local boder = 0
		local margin = self.nodes.ListView_goods:getItemsMargin()
		local allMargin = (rewardDataNum - 1)*margin
		local layout = nil
		boder = (self.nodes.ListView_goods:getContentSize().width - allMargin - self.nodes.Panel_goods:getContentSize().width*rewardDataNum)/2	
		for i,v in ipairs(self._args.award) do
			local cell = self.nodes.Panel_goods:clone()
			local Text_name = g_seekWidgetByName(cell, 'Text_name')
			Text_name:setString(g_tab("TAB_Item", v.configid, 's_Name'))
			Text_name:setColor(g_getColor(g_tab("TAB_Item", v.configid, 'Quality')+1))
			local Panel_item = g_seekWidgetByName(cell, 'Panel_item')
			Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
			g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})

			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.nodes.ListView_goods:getContentSize().width,self.nodes.Panel_goods:getContentSize().height)
  				self.nodes.ListView_goods:addChild(layout)
			end
			local x = (i-1)*(Panel_item:getContentSize().width + margin +10) + boder
  			cell:setPosition(cc.p(x,-40))
			layout:addChild(cell)
		end
	end
	self.nodes.BitmapFontLabel_lv:setString(self._args.level)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self,self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self,self.close))
	if self._args.unlocked then --王者
		g_loadTextureByCode(self.nodes.Image_cap, 'res/icon/UIActivity/activity_war_up_2.png',self)
		self.nodes.BitmapFontLabel_lv:setFntFile(g_getdecode("res/fnt/activitywargold.fnt"))
		self.nodes.Text_des_1:hide()
	else
		g_loadTextureByCode(self.nodes.Image_cap, 'res/icon/UIActivity/activity_war_up_1.png',self)
		self.nodes.BitmapFontLabel_lv:setFntFile(g_getdecode("res/fnt/activitywarblue.fnt"))
	end

end

function UIActivityWarUp:drawItem(Panel_goods)
	local v = Panel_goods.data
	local Text_name = g_seekWidgetByName(Panel_goods, 'Text_name')
	Text_name:setString(g_tab("TAB_Item", v.configid, 's_Name'))
	Text_name:setColor(g_getColor(g_tab("TAB_Item", v.configid, 'Quality')+1))
	local Panel_item = g_seekWidgetByName(Panel_goods, 'Panel_item')
	Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
	g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
end

return UIActivityWarUp