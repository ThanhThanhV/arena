local UIResonanceSuccess = class('UIResonanceSuccess', UIBase)

function UIResonanceSuccess:onInit()
	self.csbPath = 'res/ccs/UIResonanceSuccess.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.nodes.Text_fight_now:setString(string.format(g_getStrById(361), self._args.baseherolv))
	self.nodes.Text_fight_next:setString(string.format(g_getStrById(361), math.min(self._args.rsMaxLv, g_tab("TAB_Hero", self._args.hero.configid, "Maxlv"))))
	self.nodes.Text_nowlv_up:setString(string.format(g_getStrById(1481), g_tab("TAB_Hero", self._args.hero.configid, "Maxlv")))
	self.nodes.Text_share:setString(string.format(g_getStrById(1482), self._args.rsMaxLv))
	self.nodes.Panel_hero:addChild(G_ItemAll:icon({configid = self._args.hero.configid, netData = self._args.hero}))

	if self._args.rsMaxLv <= g_tab("TAB_Hero", self._args.hero.configid, "Maxlv") then
		self.nodes.Text_nowlv_up:hide()
	else
		self.nodes.Text_nowlv_up:show()
	end

	local effect = GameEffect.createEffect(self,4,79,nil,nil,false)
    effect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_advup_effect)
end

return UIResonanceSuccess