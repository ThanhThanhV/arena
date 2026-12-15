local UIForceFightFatigue = class("UIForceFightFatigue", UIBase)

function UIForceFightFatigue:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightFatigue.prefab"
    self:createNode()
end

function UIForceFightFatigue:onInit()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Text_fatigue_name = g_seekWidgetByName(self._root, "Text_fatigue_name")
    self.ListView_fatigue = g_seekWidgetByName(self._root, "ListView_fatigue")

    self:drawUI()
end

function UIForceFightFatigue:drawUI()
    self.Text_fatigue_name:setString(g_getStrById(4473) .. ": " .. ForceFightCache.winsInfo.fatigue)

    local fatigueCfg = g_tabSrc("TAB_WinsAttribute")
    local fatigueTab = {}
    for k, v in pairs(fatigueCfg) do
        if v.u_Fatigue[1] > 0 then
            table.insert(fatigueTab, v)
        end
    end
    local content = g_seekWidgetByName(self.ListView_fatigue, "Content")
    for _, v in ipairs(fatigueTab) do
        local item = self.nodes.Panel_fatigue_att:clone()
        local Text_skill_lv = g_seekWidgetByName(item, "Text_skill_lv")
        local Image_select = g_seekWidgetByName(item, "Image_select")
        local ListView_att = g_seekWidgetByName(item, "ListView_att")

        Text_skill_lv:setString(g_getStrById(4473) .. string.format(": %s-%s", v.u_Fatigue[1], v.u_Fatigue[2]))
        if v.u_Fatigue[1] <= ForceFightCache.winsInfo.fatigue and v.u_Fatigue[2] >= ForceFightCache.winsInfo.fatigue then
            Image_select:show()
        else
            Image_select:hide()
        end

        for _, attr in ipairs(v.u_LostAttributes) do
            local attrItem = self.nodes.Panel_property:clone()
            local Image_attribute = g_seekWidgetByName(attrItem, "Image_attribute")
            local Text_valu = g_seekWidgetByName(attrItem, "Text_valu")
            local att = g_tab("TAB_Attribute", attr[1])
            if att.Percent == 2 then
                Text_valu:setString(att.s_Describe .. ":  -" .. attr[2] / 100 .. "%")
            else
                Text_valu:setString(att.s_Describe .. ":  -" .. attr[2])
            end
            self:loadIcon(Image_attribute, "UIAttribute", "attribute_" .. att.Icon)
            ListView_att:addChild(attrItem)
        end

        content:addChild(item)
    end
end

function UIForceFightFatigue:updateItem(item, data, index)
    ExtendGameObject(item)
    item.index = index
    local Text_rank_all = g_seekWidgetByName(item, "Text_rank_all")
    local Image_rank_all = g_seekWidgetByName(item, "Image_rank_all")
    ExtendGameObject(Image_rank_all)
    local Image_rankhead = g_seekWidgetByName(item, "Image_rankhead")
    ExtendGameObject(Image_rankhead)
    local Text_rank_name = g_seekWidgetByName(item, "Text_rank_name")
    local Text_rankpower_num = g_seekWidgetByName(item, "Text_rankpower_num")

    if item.index <= 3 then
        Text_rank_all:hide()
        Image_rank_all:show()
        Image_rank_all:loadTexture(self.RankNum[item.index], 1)
    else
        Text_rank_all:show()
        Image_rank_all:hide()
        Text_rank_all:setString(item.index)
    end
    g_setPlayerIcon(self, Image_rankhead, data.headid, data.headframe, nil, data.lv)
    if data.serverid and data.serverid ~= '' then
        Text_rank_name:setString('[' .. data.serverid .. ']' .. data.name)
    else
        Text_rank_name:setString(data.name)
    end
    Text_rankpower_num:setString(data.power)
    Image_rankhead.data = data
    self:addTouchEventListenerWithType(Image_rankhead, handler(self, self.lookPlayer))
end

function UIForceFightFatigue:lookPlayer(sender)

end

function UIForceFightFatigue:onMessage(msgId, reader)

end

return UIForceFightFatigue
