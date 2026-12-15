local UIMagicLevelUp = class("UIMagicLevelUp",UIBase)

function UIMagicLevelUp:onInit()
    self.csbPath = "res/ccs/UIMagicLevelUp.csb"
	self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.currData = self._args[1]
    self.nextData = self._args[2]
    g_manager:find("UIMagic"):setOneKeyStop()
    self.Text_lvup = g_seekWidgetByName(self._root,"Text_lvup")
    self.Text_lvup_now = g_seekWidgetByName(self._root,"Text_lvup_now")
    self.Text_lvup_next = g_seekWidgetByName(self._root,"Text_lvup_next")
    self.Panel_lvup_effect = g_seekWidgetByName(self._root,"Panel_lvup_effect")
    self.effect  = GameEffect.createEffect(self,4,9,nil,nil,false,false)
    self.effect:addTo(self.Panel_lvup_effect)
    self.effect:setPosition(self.Panel_lvup_effect:getContentSize().width/2,self.Panel_lvup_effect:getContentSize().height/2)
    self.effect:setAnimation(0,"animation_1",false)
    self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
    self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
    local data1 = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
        if v.Lv == self.currData.lv then
            data1 = v
        end
    end
    local data2 = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
        if v.Lv == self.nextData.lv then
            data2 = v
        end
    end
    -- dump(data2)
    -- dump(data1)
    self.Text_lvup_now:setString(self.currData.lv)
    self.Text_lvup_next:setString(self.nextData.lv)
    local str1 = g_tab("TAB_Artifact",self.currData.configid,"s_Name")
	local str2 = ""
	if self.currData.lv >1 then
		str2 = "+"..self.currData.lv
	end
	local str3 = ""
	if self.currData.refinelv > 0 then
		str3 = "【"..g_getStrById(562).."+"..self.currData.refinelv.."】"
	end
	self.Text_lvup:setString(str1)
    for i,v in ipairs(data1.u_Attribute) do
        local item = self.Panel_att:clone()
        local Image_magic_att_icon = g_seekWidgetByName(item,"Image_icon")
        local Text_magic_att = g_seekWidgetByName(item,"Text_att_now")
        g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        Text_magic_att:setString(v[2])
        local Text_att = g_seekWidgetByName(item,"Text_att")
        Text_att:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
        local Text_att_next = g_seekWidgetByName(item,"Text_att_next")
        Text_att_next:setString(data2.u_Attribute[i][2])
        self.ListView_att:pushBackCustomItem(item)
    end
end

function UIMagicLevelUp:closeUI()
    self:releaseChildren()
    self:close()
end

function UIMagicLevelUp:releaseChildren()
    if self.effect then
        self.effect:destroy()
        self.effect = nil
    end
    g_realease_heroup_uieffect()
end

return UIMagicLevelUp