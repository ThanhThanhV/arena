local UIEquipSoulUp = class("UIEquipSoulUp",UIBase)

function UIEquipSoulUp:onInit()
    self.csbPath = "res/ccs/UIEquipSoulUp.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = self._args.data
    self.index = self._args.index
    self.Panel_skill_effect = g_seekWidgetByName(self._root,"Panel_skill_effect")
    -- if self._args._type then
		self.effect = GameEffect.createEffect(self,4,80,nil,nil,false)
	-- else
	-- 	self.effect = GameEffect.createEffect(self,4,12,nil,nil,false)	
    -- end
    self.effect:setPosition(self.Panel_skill_effect:getContentSize().width/2,self.Panel_skill_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation_1",false)
	self.effect:addTo(self.Panel_skill_effect)
    self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip")
    self.Panel_skill_icon = g_seekWidgetByName(self._root,"Panel_skill_icon")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Text_skill_des = g_seekWidgetByName(self._root,"Text_skill_des")
    self.Text_no_skill = g_seekWidgetByName(self._root,"Text_no_skill"):hide()
    self.list = g_seekWidgetByName(self._root,"ListView_1")
    -- equip.equip = self.data.equip_hole[i]
    -- self.Panel_skill_icon = g_seekWidgetByName(self._root,"Panel_skill_icon")
    local nitem = G_ItemAll:icon({configid = self.data.equip_hole[self.index],netData = {star = g_tab("TAB_Item",self.data.equip_hole[self.index],"Star")}})
    self.Panel_equip:addChild(nitem)
    local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
    local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg")
    Image_soul_bg:show()
    Text_soul_lv:setString(string.format( g_getStrById(1319),self.data.soul_hole[self.index]  ))
    self.skill = g_tab("TAB_Hero",self.data.configid,"u_SkillID")
    dump(self.skill)
    local skill = {}
    for i,v in ipairs(g_tabSrc("TAB_Skill")) do
        if v.GroupID == self.skill[self.index]  then
            table.insert( skill,v )
        end
    end

    local lv =  self.data.fixed_skill[self.index].lv
    local nSkill = Skill:create({skillId = self.skill[self.index],lv = lv})
    self.Panel_skill_icon:addChild(nSkill)

    -- self.Text_skill_name:setString(skill[lv].s_Name)
    g_createRichLabelByCopy(self.Text_skill_name,string.format(g_getStrById(1559),skill[lv].s_Name,lv))
    local text = self.Text_skill_des:clone()
    text:setString(skill[lv].s_Describe)
    text:getVirtualRenderer():setMaxLineWidth(text:getContentSize().width)
	text:ignoreContentAdaptWithSize(true)

    self.list:pushBackCustomItem(text)
    local height = text:getContentSize().height
    if height < self.list:getContentSize().height then
        self.list:setEnabled(false)
    end
    -- self.Text_skill_des:setString(skill[lv].s_Describe)
end

return UIEquipSoulUp