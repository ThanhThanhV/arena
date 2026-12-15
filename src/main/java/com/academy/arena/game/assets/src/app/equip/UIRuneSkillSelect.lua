local UIRuneSkillSelect = class("UIRuneSkillSelect",UIBase)

function UIRuneSkillSelect:onInit()
    self.csbPath = "res/ccs/UIRuneSkillSelect.csb"
    self:createNode()
    self.data = self._args
    dump(self.data)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_21.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")

    self.ListView_skill = g_seekWidgetByName(self._root,"ListView_skill")
    g_createRichLabelByCopy(self.nodes.Text_des, g_getStrById(self.nodes.Text_des:getTag()))

    self:drawUI()
end

function UIRuneSkillSelect:drawUI()
    for i,v in ipairs(self.data.u_Chose1) do
        local item = self.Panel_skill:clone()
        local skillData = g_tab("TAB_Skill",v)
        local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon")
        local Image_rare_tips = g_seekWidgetByName(item,"Image_rare_tips")
        local Text_skill_name = g_seekWidgetByName(item,"Text_skill_name")
        local Text_skill_att_des = g_seekWidgetByName(item,"Text_skill_att_des")
        local Button_Sure = g_seekWidgetByName(item,"Button_Sure",handler(self,self.sure))
        Button_Sure.index = i
        g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
        Text_skill_name:setString(skillData.s_Name)
        Text_skill_name:setColor(g_getColor(skillData.Quality))
        Text_skill_att_des:setString(skillData.s_Describe)
        self.ListView_skill:pushBackCustomItem(item)
    end

    self.item4 = self.Panel_skill:clone()
    local Button_Sure = g_seekWidgetByName(self.item4,"Button_Sure",handler(self,self.sure))
    Button_Sure.index = 4
    g_seekWidgetByName(self.item4,"Text_skill_name"):hide()
    if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
        g_seekWidgetByName(self.item4,"Text_skill_att_des"):setString(g_getStrById(3847))
    end
    self.ListView_skill:pushBackCustomItem(self.item4 )
end

function UIRuneSkillSelect:sure(sender)
    local index = sender.index
    self:close()
    g_manager:find("UIRuneRecast"):upData(index)
end

return UIRuneSkillSelect