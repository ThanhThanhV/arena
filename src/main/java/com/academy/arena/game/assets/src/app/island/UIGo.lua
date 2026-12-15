local UIGo = class("UIGo",UIBase)

function UIGo:onInit()
	self.csbPath = "res/ccs/UIGo.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
	self.Image_rem = g_seekWidgetByName(self._root,"Image_rem")
	self.nodes.CheckBox_1:setSelected(false)
	self.nodes.CheckBox_1.select = false
	GameUserDefault.setString('UIGo_notice_'..g_player.id, 'false~'..os.date("%j",g_server_time))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_1, function()
		self:delayFunc(function ()
			if self.nodes.CheckBox_1.select then
				self.nodes.CheckBox_1:setSelected(false)
				self.nodes.CheckBox_1.select = false
				GameUserDefault.setString('UIGo_notice_'..g_player.id, 'false~'..os.date("%j",g_server_time))
			else
				self.nodes.CheckBox_1:setSelected(true)
				self.nodes.CheckBox_1.select = true
				GameUserDefault.setString('UIGo_notice_'..g_player.id, 'true~'..os.date("%j",g_server_time))
			end
		end)
	end)
end

function UIGo:goTo()
	g_openUIBySouceType(358)
end

return UIGo