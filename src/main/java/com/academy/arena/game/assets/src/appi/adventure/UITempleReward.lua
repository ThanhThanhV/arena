local UITempleReward = class('UITempleReward', UIBase)

function UITempleReward:onInit()
	self.csbPath = 'res/ccs/UITempleReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.btnGoto))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_data, handler(self, self.btnData))
	if not self._args.notes then
		self.nodes.Button_data:hide()
	end
	if self._args.data.appearancetype == 3 then --称号
		local title = g_tab('TAB_RoleTitle', self._args.data.configid)
		g_loadTextureByCode(self.nodes.Image_titles,"res/icon/Honor/honor_".. g_tab('TAB_RoleTitle', self._args.data.configid, 'TitlesIcon') ..".png",self)
		for i,v in ipairs(title.u_AddAttribute) do
			local Panel_att = self.nodes.Panel_att:clone()
			local icon = g_seekWidgetByName(Panel_att, 'Image_att_icon')
			local attr = g_seekWidgetByName(Panel_att, 'Text_att')
			local anum = g_seekWidgetByName(Panel_att, 'Text_att_next')
			g_loadTextureByCode(icon,"res/icon/UIAttribute/attribute_".. g_tab("TAB_Attribute",v[1],"Icon") ..".png",self)
			attr:setString(g_tab('TAB_Attribute', v[1], 's_Describe'))
			if g_tab('TAB_Attribute', v[1], 'Percent') == 1 then
				anum:setString(v[2])
			else
				anum:setString((v[2] / 100)..'%')
			end
			self.nodes.ListView_att:addChild(Panel_att)
		end
	end

	self.nodes.Panel_starup_effect:removeAllChildren()
    local effect = GameEffect.createEffect(self,4,6, nil, nil, false, false)
    effect:setPosition(cc.p(self.nodes.Panel_starup_effect:getContentSize().width / 2,self.nodes.Panel_starup_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_starup_effect)
end

function UITempleReward:btnGoto()
	g_openDlgWithName('UISpaceFigure', DlgManager._ui, {selectPage = 4,configid = self._args.data.configid})
	self:close()
end

function UITempleReward:btnData()
	g_openDlgWithName("UIFightData",nil,{notes = self._args.notes,leftName = self._args.leftName,rightName = self._args.rightName})
end

return UITempleReward