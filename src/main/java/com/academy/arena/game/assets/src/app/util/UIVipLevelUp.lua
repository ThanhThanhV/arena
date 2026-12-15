local UIVipLevelUp = class("UIVipLevelUp",UIBase)

function UIVipLevelUp:onInit()
	self.csbPath = "res/ccs/UIVipLevelUp.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	local Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
	local ArmatureNode_1 = g_playUIeffect(1261,nil,nil,false)
	ArmatureNode_1:setPosition(Panel_effect:getContentSize().width/2, Panel_effect:getContentSize().height/2)
	Panel_effect:addChild(ArmatureNode_1)
	ArmatureNode_1:getAnimation():playWithIndex(0,-1,0)

	g_seekWidgetByName(self._root,"Text_1")
	local AtlasLabel_level = g_seekWidgetByName(self._root,"AtlasLabel_level")
	AtlasLabel_level:setString(g_player.vipLv)
end

return UIVipLevelUp