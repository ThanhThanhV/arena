local UIDuelCardUpSuc = class('UIDuelCardUpSuc', UIBase)

function UIDuelCardUpSuc:onInit()
	self.csbPath = "res/ccs/UIDuelCardUpSuc.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local effectid = 0
	self.nodes.Text_evo:setString('')
	self.nodes.Panel_item:addChild(G_ItemAll:icon({configid = self._args.itemid}))
	local localcard = g_tab('TAB_DuelCard', g_tab('TAB_Item', self._args.itemid, 'CardId'))
	self.nodes.Text_up_skill:setContentSize(self.nodes.Text_up_skill:getContentSize().width, 100)
	for i,v in ipairs(localcard.u_Skill) do
		if v[1] == 1 then
			self.nodes.Panel_skill:addChild(Skill:create({skillId = g_tab("TAB_Skill",v[2],"GroupID"),lv = 1,isHide = true,isLock = 0}))
			self.nodes.Text_des:setString(g_tab("TAB_Skill",v[2],"s_Describe"))
			if self._args.uplv then
				self.copytext, self.calWidth = g_createRichLabelByCopy(self.nodes.Text_up_skill, string.format(g_getStrById(3413), g_tab('TAB_Item', self._args.itemid, 's_Name'), localcard.Star))
			else
				self.copytext, self.calWidth = g_createRichLabelByCopy(self.nodes.Text_up_skill, string.format(g_getStrById(3414), g_tab('TAB_Item', self._args.itemid, 's_Name'), localcard.EvoLevel))
			end
		end
	end
	self.nodes.Text_des:getVirtualRenderer():setMaxLineWidth(self.nodes.Text_des:getContentSize().width)
	self.nodes.Text_des:ignoreContentAdaptWithSize(true)
	if self._args.uplv then
		effectid = 10
	elseif self._args.breaklv then
		effectid = 191
	end
	local effect = GameEffect.createEffect(self,4,effectid,nil,nil,false)
    effect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_advup_effect)
end

return UIDuelCardUpSuc