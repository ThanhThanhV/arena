local UIHeroUniqueBili = class("UIHeroUniqueBili",UIBase)

function UIHeroUniqueBili:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueBili.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_root, handler(self, self.closeUI))
	for i,v in ipairs(g_tabSrc('TAB_HeroUniqueBili')) do
		self.nodes['Text_'..i]:setString(v.s_Describe_cn)
	end
	self.needPlayUIAction = false
	self._actions:play("bilibili_action",false)
end

function UIHeroUniqueBili:actionsCallBackEventBase()
	self:closeUI()
end

function UIHeroUniqueBili:closeUI()
	self:close()
	if g_manager:find('UIMyHero') then
		g_manager:find('UIMyHero'):activeEeleExclusive()
	end
end

return UIHeroUniqueBili