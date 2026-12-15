local UIEquipSoulTip = class("UIEquipSoulTip",UIBase)

function UIEquipSoulTip:onInit()
    self.csbPath = "res/ccs/UIEquipSoulTip.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = self._args.data 
    dump(self.data)
    self.lv = self._args.lv
    dump(self.lv)

    self.ListView_skill = g_seekWidgetByName(self._root,"ListView_skill")
    self.Panel_skill_att = g_seekWidgetByName(self._root,"Panel_skill_att")
    self.Panel_skill_des = g_seekWidgetByName(self._root,"Panel_skill_des")
    for i,v in ipairs(self.data) do
        if v.Level <=3 then
        else
            local item = self.Panel_skill_att:clone()
            local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
            local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
            local Panel_skill = g_seekWidgetByName(item,"Panel_skill")
            local Text_skill_name = g_seekWidgetByName(item,"Text_skill_name")
            local Panel_skill_des = self.Panel_skill_des:clone()

            local Text_skill_des = g_seekWidgetByName(Panel_skill_des,"Text_skill_des")  
            local ListView_1 = g_seekWidgetByName(item,"ListView_1")

            Text_skill_lv:setString(string.format( g_getStrById(1319),v.Level-3))
            if self.lv == v.Level -3 then
                Image_select:show()
            end
            local skill = Skill:create({skillId = v.GroupID,lv = v.Level})
            Panel_skill:addChild(skill)
            Text_skill_name:setString(v.s_Name)
            Text_skill_des:setString(v.s_Describe)
            Text_skill_des:getVirtualRenderer():setMaxLineWidth(Text_skill_des:getContentSize().width)
            Text_skill_des:ignoreContentAdaptWithSize(true)
            Text_skill_des:setString(v.s_Describe)
            Panel_skill_des:setContentSize(Panel_skill_des:getContentSize().width,Text_skill_des:getContentSize().height+5   ) 
            dump(Panel_skill_des:getContentSize())
            -- Text_skill_des:setPositionY(Text_skill_des:getContentSize().height + (Panel_skill_des:getContentSize().height - Text_skill_des:getContentSize().height)/2)
            local widthNum = math.ceil( g_getWigthForFont(v.s_Describe,18)/Text_skill_des:getContentSize().width )
            local hight = widthNum*20 - Text_skill_des:getContentSize().height
            -- print(hight)
            if hight > 0 then
                print(hight)
            end
            ListView_1:pushBackCustomItem(Panel_skill_des)

            self.ListView_skill:pushBackCustomItem(item)
        end

         
    end


end

return UIEquipSoulTip