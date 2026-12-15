local UISpaceCommunity = class('UISpaceCommunity', UIBase)

function UISpaceCommunity:onInit()
	self.csbPath = 'res/ccs/UISpaceCommunity.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local qNumData = self._args.qNumData
	self.nodes.Text_title:setString(qNumData.title)
	for i,v in ipairs(qNumData.qq) do
		local Panel_qq = self.nodes.Panel_qq:clone()
		local Text_qq = g_seekWidgetByName(Panel_qq, 'Text_qq')
		Text_qq:setString(v)
		local Button_copy = g_seekWidgetByName(Panel_qq, 'Button_copy', handler(self, self.copyClip))
		Button_copy.qnum = v
		self.nodes.ListView_explain:pushBackCustomItem(Panel_qq)
	end
end

function UISpaceCommunity:copyClip(sender)
	if device.platform == "android" or device.platform == "ios" then
		sdk_copy(sender.qnum)
	end
	g_showTipsById(1963)
	print('复制成功', sender.qnum)
end

return UISpaceCommunity