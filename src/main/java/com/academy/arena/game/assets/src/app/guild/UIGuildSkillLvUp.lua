local UIGuildSkillLvUp = class("UIGuildSkillLvUp",UIBase)

function UIGuildSkillLvUp:onInit()
    self.csbPath = "res/ccs/UIGuildSkillLvUp.csb"
    self:createNode()
    self.data = self._args
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close)) 

    self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Text_now_lv = g_seekWidgetByName(self._root,"Text_now_lv")
    self.Text_next_lv = g_seekWidgetByName(self._root,"Text_next_lv")


    g_loadTextureByCode(self.Image_icon,"res/icon/Skill/skill_"..self.data.Icon..".png",self)
    self.Text_skill_name:setString(g_tab("TAB_Skill",self.data.Skillid,"s_Name"))
    self.Text_now_lv:setString(self.data.Lv - 1)
    self.Text_next_lv:setString(self.data.Lv)

    self.nodes.Panel_skill_effect:removeAllChildren()
    local effect = GameEffect.createEffect(self,4,46, nil, nil, false, false)
    effect:setPosition(cc.p(self.nodes.Panel_skill_effect:getContentSize().width / 2,self.nodes.Panel_skill_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_skill_effect)
end

return UIGuildSkillLvUp