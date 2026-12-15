local UISupportLvUp = class('UISupportLvUp', UIBase)

function UISupportLvUp:onInit()
	self.csbPath = 'res/ccs/UISupportLvUp.csb'
	self:createNode()
	self.nodes.Text_name:setString(g_tab('TAB_Hearten', self._args.hearten.configid, 's_Name'))
	self.nodes.Text_nature:setString(LocalData.skillModel[g_tab('TAB_Hearten', self._args.hearten.configid, 'Skill')][self._args.hearten.skilllv].s_Name)
	self.nodes.Text_date_lv:setString(string.format(g_getStrById(361), self._args.hearten.lv))
	self.nodes.Text_gift_lv:setString(string.format(g_getStrById(361), self._args.hearten.sealcount))
	self.nodes.Text_skill_lv:setString(string.format(g_getStrById(361), self._args.hearten.skilllv))
	self.nodes.Text_favour_lv:setString(string.format(g_getStrById(361), self._args.hearten.refinelv))
	g_loadTextureByCode(self.nodes.Image_nature, 'res/icon/Support/support_type_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	g_loadTextureByCode(self.nodes.Image_character, 'res/icon/Support/support_light_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	g_loadTextureByCode(self.nodes.Image_beauty_name, 'res/icon/Support/support_nameshow_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	g_loadTextureByCode(self.nodes.Image_stay, 'res/icon/Support/support_residual_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	local effect = GameEffect.createEffect(self,4, 109, nil, function()
		self:delayFunc(function ()
			-- g_openDlgWithName('UISupportUp', nil, {hearten = self._args.hearten, curlv = self._args.curlv, nxtlv = self._args.nxtlv, activate = self._args.activate})
			self:close()
		end)
	end)
	-- effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_heart_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"meihuo",true)
	effect:addTo(self.nodes.Panel_heart_effect)
end

return UISupportLvUp