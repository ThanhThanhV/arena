local UIMyHeroFollowerUp = class("UIMyHeroFollowerUp", UIBase)

function UIMyHeroFollowerUp:onInit()
    self.csbPath = "res/ccs/UIMyHeroFollowerUp.csb"
    self:createNode()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.heroData = self._args.heroData
    local Text_name = g_seekWidgetByName(self._root, "Text_name")
    local Text_fight_next = g_seekWidgetByName(self._root, "Text_fight_next")
    local Text_fight_now = g_seekWidgetByName(self._root, "Text_fight_now")
    self.Panel_starup_effect = g_seekWidgetByName(self._root, "Panel_starup_effect")
    Text_name:setString(g_tab("TAB_Hero", self.heroData.configid, "s_Name"))
    
    self.Panel_att = g_seekWidgetByName(self._root, "Panel_att")
    self.ListView_att = g_seekWidgetByName(self._root, "ListView_att")

    Text_fight_now:setString(self:getFollowerData(self.heroData.attendant.grade, "s_Name"))
    Text_fight_next:setString(self:getFollowerData(self.heroData.attendant.grade + 1, "s_Name"))
    self:updateAtt()
end

function UIMyHeroFollowerUp:updateAtt()
    self.Panel_starup_effect:removeAllChildren()
    self.Panel_starup_effect:stopAllActions()
    
    self.Image_follow_now = g_seekWidgetByName(self._root, "Image_follow_now")
    self.Image_follow_after = g_seekWidgetByName(self._root, "Image_follow_after")

    if self.heroData.attendant.grade == 1 then
        local effect  = GameEffect.createEffect(self,4,183,nil,nil,false,false)
        effect:addTo(self.Panel_starup_effect)
        effect:setPosition(self.Panel_starup_effect:getContentSize().width / 2, self.Panel_starup_effect:getContentSize().height / 2)
        effect.effect:setAnimation(0, "animation_1", false)
    else
        local effect = GameEffect.createEffect(self, 4, 255, nil, nil, false, false)
        effect:addTo(self.Panel_starup_effect)
        effect:setPosition(self.Panel_starup_effect:getContentSize().width / 2, self.Panel_starup_effect:getContentSize().height / 2)
        effect.effect:setAnimation(0, "animation", false)
    end
    -- 新增属性
    local curAtt = self:getFollowerData(self.heroData.attendant.grade + 1, "u_Pvpbasic")
    -- 原有属性
    local oldAtt = self:getFollowerData(self.heroData.attendant.grade, "u_Pvpbasic")
    -- 新增随机属性
    local curRandom = self:getFollowerData(self.heroData.attendant.grade + 1, "u_PvpRandom")
    -- 原有随机属性
    local oldRandom = self:getFollowerData(self.heroData.attendant.grade, "u_PvpRandom")

    local data = self:getPvPbasic()
    dump(data)
    for i, v in ipairs(curAtt) do 
        local item = self.Panel_att:clone()
        local Image_att_icon = g_seekWidgetByName(item, "Image_att_icon")
        local Text_att = g_seekWidgetByName(item, "Text_att")
        local Text_att_now = g_seekWidgetByName(item, "Text_att_now")
        local Text_att_next = g_seekWidgetByName(item, "Text_att_next")

        g_loadTextureByCode(Image_att_icon,
            "res/icon/UIAttribute/attribute_" ..
            g_tab('TAB_Attribute', curAtt[i][1]).Icon .. ".png", self)
        Text_att:setString(g_tab('TAB_Attribute', curAtt[i][1]).s_Describe)

        local str = ""
        dump(oldAtt)
        if oldAtt[i] and next(oldAtt[i]) then
            local att = g_tab("TAB_Attribute", oldAtt[i][1])
            if att.Percent == 1 then
                str = data[1].pvp1
            else
                str = (data[1].pvp1 / 100) .. "%"
            end
        end
        dump(str)
        local att2 = g_tab("TAB_Attribute", curAtt[i][1])
        local str2 = ""
        if att2.Percent == 1 then
            str2 = data[2].pvp2
        else
            str2 = (data[2].pvp2 / 100) .. "%"
        end
        dump(str2)

        if self.heroData.attendant.grade == 1 then
            Text_att_now:setString(0)
        else
            Text_att_now:setString(str)
        end
        Text_att_next:setString(str2)
        self.ListView_att:pushBackCustomItem(item)
    end

    local old_num = self:getFollowerData(self.heroData.attendant.grade, "u_PvpRandom")
    local next_num = self:getFollowerData(self.heroData.attendant.grade + 1, "u_PvpRandom")
    g_loadTextureByCode(self.Image_follow_now,
        "res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade) .. ".png",
        self)
    g_loadTextureByCode(self.Image_follow_after,
        "res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade + 1) .. ".png",
        self)

    if next(next_num) then
        local item = self.Panel_att:clone()
        local Image_att_icon = g_seekWidgetByName(item, "Image_att_icon"):hide()
        local Text_att = g_seekWidgetByName(item, "Text_att"):setString(g_getStrById(4127))
        local Text_old_num = g_seekWidgetByName(item, "Text_att_now")
        local Text_next_num = g_seekWidgetByName(item, "Text_att_next")
        Text_old_num:setString(#old_num)
        Text_next_num:setString(#next_num)
        g_setLabelScale(Text_att)
        self.ListView_att:pushBackCustomItem(item)
    end

end

function UIMyHeroFollowerUp:getPvPbasic()
    local curData = { pvp1 = 0, pvp2 = 0 }
    local nextData = { pvp1 = 0, pvp2 = 0 }
    for i, v in ipairs(g_tabSrc("TAB_Follower")) do
        if v.Lv <= (self.heroData.attendant.grade - 1) and next(v.u_Pvpbasic[1]) then
            curData.pvp1 = v.u_Pvpbasic[1][2] + curData.pvp1
            curData.pvp2 = v.u_Pvpbasic[2][2] + curData.pvp2
        end
        if v.Lv == self.heroData.attendant.grade + 1 then
            nextData.pvp1 = curData.pvp1 + v.u_Pvpbasic[1][2]
            nextData.pvp2 = curData.pvp2 + v.u_Pvpbasic[2][2]
        end
        
        if self.heroData.attendant.grade == v.Lv then
            nextData.pvp1 = curData.pvp1 + v.u_Pvpbasic[1][2]
            nextData.pvp2 = curData.pvp2 + v.u_Pvpbasic[1][2]
        end
    end
    return { curData, nextData }
end

function UIMyHeroFollowerUp:getFollowerData(grade,des)
    return g_tab("TAB_Follower", grade, des)
end

return UIMyHeroFollowerUp
