local UIMyHeroSkinGet = class('UIMyHeroSkinGet', UIBase)

function UIMyHeroSkinGet:onInit()
	self.csbPath = 'res/ccs/UIMyHeroSkinGet.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_share, handler(self, self.share))
	self.effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	self.effect:setPosition(self.nodes.Panel_title_effect:getContentSize().width/2,self.nodes.Panel_title_effect:getContentSize().height/2)
	self.effect.effect:setAnimation(0,"animation_1",false)
	self.effect:addTo(self.nodes.Panel_title_effect)
	self.Skin = g_tab('TAB_Skin', self._args.configid)
	self.nodes.Text_name:setString(self.Skin.s_Name)
	self.nodes.Text_hero:setString(string.format(g_getStrById(1972), g_tab("TAB_Hero", self.Skin.HeroId, 's_Name')))
	local InitStar = g_tab("TAB_Hero", self.Skin.HeroId, 'InitialStar')
	local modelId = LocalData.getHeroBaseInfo(self.Skin.HeroId, InitStar).RoleShapesID..self.Skin.s_ModelId
	self.skin = GameEffect.createEffect(self,3, modelId, nil, nil, false, true)
   	self.skin:setScale(0.8)
   	self.skin:setPosition(self.nodes.Panel_item_effect:getContentSize().width / 2, 0)
   	self.skin:addTo(self.nodes.Panel_item_effect)
   	self.skin:setAnimation(1, 'holdon', true)
   	self.nodes.Panel_share:hide()
end

function UIMyHeroSkinGet:share(sender)
    g_openDlgWithName("UIVideoShareTips",DlgManager._tips,{data = {skinid = self._args.configid},_type = 6,pos = sender:getWorldPosition()})
end

function UIMyHeroSkinGet:closeUI()
	self.effect:destroy()
	self.skin:destroy()
	self:close()
end

return UIMyHeroSkinGet