local UISvip = class('UISvip', ActBase)

function UISvip:uiInit()
	self.csbPath = 'res/ccs/UISvip.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.togo))
	self:addTouchEventListenerWithType(self.nodes.Button_copy, handler(self, self.copy))
	self.nodes.Button_go:hide()
	self.nodes.CheckBox_1:setSelected(false)
	self.nodes.CheckBox_1.isselect = false
	self:addTouchEventListenerWithType(self.nodes.CheckBox_1, function()
		self:delayFunc(function ()
			if self.nodes.CheckBox_1.isselect then
				self.nodes.CheckBox_1:setSelected(false)
				self.nodes.CheckBox_1.isselect = false
				GameUserDefault.setString("svip_notshow_"..g_player.id, 'false')
			else
				self.nodes.CheckBox_1:setSelected(true)
				self.nodes.CheckBox_1.isselect = true
				GameUserDefault.setString("svip_notshow_"..g_player.id, 'true')
			end
		end)
	end)
end

function UISvip:onExit()
	if self.nodes.CheckBox_1.isselect then
		g_manager:find("UICityActivity"):drawEventsAct()
	end
end

function UISvip:drawUI()
	self.nodes.Text_qq:setString(self.reader.rule[1].describe)
end

function UISvip:togo()
	if device.platform ~= "windows" then
		local url = string.format("%s/master/GM/api/get_qcustomer?serverid=%s&channel=%s",sdk_ip_address,g_serverid,g_sdkChannelId)
		g_requestHttpServer(url,function (id,response)
			response = string.gsub(response, "\\", "")
			local versionData = json.decode(response)
			dump(versionData)
			sdk_show_service(versionData)
		end, false)
	end
end

function UISvip:copy()
	if device.platform == "android" or device.platform == "ios" then
		sdk_copy(self.reader.rule[1].describe)
	end
	g_showTipsById(1963)
	print('复制成功', self.reader.rule[1].describe)
end

return UISvip