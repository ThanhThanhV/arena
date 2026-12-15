local UIRemSkin = class("UIRemSkin",ActBase)

function UIRemSkin:uiInit()
	self.csbPath = "res/ccs/UIRemSkin.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
	self.Image_rem = g_seekWidgetByName(self._root,"Image_rem")
	self.nodes.CheckBox_1:setSelected(false)
	self.nodes.CheckBox_1.select = false
	GameUserDefault.setString('remskin_notice_'..g_player.id, 'false~'..os.date("%j",g_server_time))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_1, function()
		self:delayFunc(function ()
			if self.nodes.CheckBox_1.select then
				self.nodes.CheckBox_1:setSelected(false)
				self.nodes.CheckBox_1.select = false
				GameUserDefault.setString('remskin_notice_'..g_player.id, 'false~'..os.date("%j",g_server_time))
			else
				self.nodes.CheckBox_1:setSelected(true)
				self.nodes.CheckBox_1.select = true
				GameUserDefault.setString('remskin_notice_'..g_player.id, 'true~'..os.date("%j",g_server_time))
			end
		end)
	end)
end

function UIRemSkin:drawUI()
	-- dump(self.data)
	self.heroId = self.data.rule[1].condition[1]
	local baseInfo = LocalData.getHeroBaseInfo(self.heroId, g_tab("TAB_Hero",self.heroId,'InitialStar'))
	-- dump(baseInfo)
	if self.data.rule[1].condition[4] == 0 then
		g_loadTextureByCode(self.Image_rem,"res/images/UIRemSkin/remskin_"..baseInfo.RoleShapesID..".png",self)
		self.Button_go:loadTextureNormal(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..'.png'),0)
		self.Button_go:loadTexturePressed(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..'.png'),0)
	else
		local skindid =  g_tab('TAB_Item', self.data.rule[1].condition[4], 'u_SkinID')[1]
		if g_tab('TAB_Skin', skindid, 's_ModelId') then
			g_loadTextureByCode(self.Image_rem,"res/images/UIRemSkin/remskin_"..baseInfo.RoleShapesID..g_tab('TAB_Skin', skindid, 's_ModelId')..".png",self)
			self.Button_go:loadTextureNormal(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..g_tab('TAB_Skin', skindid, 's_ModelId') ..'.png'),0)
			self.Button_go:loadTexturePressed(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..g_tab('TAB_Skin', skindid, 's_ModelId')..'.png'),0)
		else
			g_loadTextureByCode(self.Image_rem,"res/images/UIRemSkin/remskin_"..baseInfo.RoleShapesID..".png",self)
			self.Button_go:loadTextureNormal(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..'.png'),0)
			self.Button_go:loadTexturePressed(g_getdecode('res/images/UIRemSkin/remskin_btn_'..baseInfo.RoleShapesID..'.png'),0)
		end
	end
end

function UIRemSkin:goTo()
	g_openUIBySouceType(self.data.rule[1].condition[3])
end

return UIRemSkin