local UIMyHeroAttribute = class("UIMyHeroAttribute",UIBase)

function UIMyHeroAttribute:onInit()
    self.csbPath = "res/ccs/UIMyHeroAttribute.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_explain",function ()
        g_openDlgWithName("UIRule",DlgManager._tips,{52})
    end)
    if self._args.tricklist then
        self.tricklist = self._args.tricklist
        self.hallows = self._args.hallows
        self._args = self._args.data
    elseif self._args.data then
        self._args = self._args.data
    end
    self.data = self._args.attribute
    -- dump(self._args)
    self.ishandbook = self._args.ishandbook
    self.hero = g_tab("TAB_Hero",self._args.configid)
    -- dump(self.hero)
    self.att = g_tabSrc("TAB_Attribute")
    dump(self.data)
    self.viceAtt = {
        102,106,107,108,103,105,111,104,110,112,109,14,15,16,17,120,121,122,123,124,125,126,127
    }
    self.panel = {}
    self.str = {
        g_getStrById(164),
        g_getStrById(165)
    }

    for i=1,5 do
        local panel = g_seekWidgetByName(self._root,"Panel_addon_"..i)
        local btn = g_seekWidgetByName(panel,"Button_go",handler(self,self.openUI))
        local Text_addon_name = g_seekWidgetByName(panel,"Text_addon_name")
        local Text_addon_num = g_seekWidgetByName(panel,"Text_addon_num")
        if i == 1 then 
            Text_addon_name:setString(string.format(g_getStrById(164), g_getStrById(501 + self.hero.HeroType)))
            local Skill, Empy = self:guildSkill(self.hero.HeroType)
            if Skill then
                if not self._args.item then
                    Text_addon_num:setString(string.format(g_getStrById(1218), Skill , Empy))
                else
                    Text_addon_num:setString(string.format(g_getStrById(1218), self._args.item.facSkillLv or 0, Empy))    
                end
            else
                Text_addon_num:setString(string.format(g_getStrById(1218), 0, 0))
            end
        elseif i == 2 then
            local Sacristy = self:getSacristy(self.hero.HeroRace)
            if self.hero.HeroRace == 1 then
                Text_addon_name:setString(g_getStrById(166))
            elseif self.hero.HeroRace == 7 then
                Text_addon_name:setString(g_getStrById(3483))
            else
                Text_addon_name:setString(g_getStrById(1628 + self.hero.HeroRace))
            end
            if Sacristy then
                dump(self.hallows)
                Text_addon_num:setString(string.format(g_getStrById(1676).."/%s", Sacristy.lv, Sacristy.advlv,g_getStrById(4030).."+"..Sacristy.strenglv))
            else
                Text_addon_num:setString(string.format(g_getStrById(1676).."/%s", 0, 0,g_getStrById(4030).."+"..(0)))
            end
        end
        panel.index = i
        btn.index = i
        table.insert( self.panel,panel )
    end

    -- dump(GuildCache.myGuildData.skill)

    self:DrawUI()
end

function UIMyHeroAttribute:getSacristy(race)
    if self.hallows then
        for i,v in ipairs(self.hallows) do
           if v.configid == race then
                return v
            end
       end
    else
       for i,v in ipairs(SacristyCache.info) do
           if v.configid == race then
                return v
            end
       end
   end
end

function UIMyHeroAttribute:guildSkill(herotype)
    if self.tricklist then
        for i,v in ipairs(self.tricklist) do
            -- dump(v)
            if i == herotype then
                local Empy
                for i_,v_ in ipairs(g_tabSrc("TAB_GuildSkill")) do
                    if v_.Profession == herotype then
                        Empy = v_.Empyrean
                    elseif Empy ~= nil then
                        break
                    end
                end
                return v[#v].lv, Empy
            end
        end
    elseif GuildCache.myGuildData.id ~= 0 then
        for i,v in ipairs(GuildCache.myGuildData.skill) do
            -- dump(v)
            if i == herotype then
                local Empy
                for i_,v_ in ipairs(g_tabSrc("TAB_GuildSkill")) do
                    if v_.Profession == herotype then
                        Empy = v_.Empyrean
                    elseif Empy ~= nil then
                        break
                    end
                end
                return v[#v].lv, Empy
            end
        end
    else
        local max = 0
        local temp = 0
        for i_,v_ in ipairs(g_tabSrc("TAB_GuildSkill")) do
            if max < v_.Lv then
                max = v_.Lv
                temp = v_
            end
        end
        if temp.Profession == herotype then
            return 0, max
         end
    end
    
end

function UIMyHeroAttribute:DrawUI()
    for i=18,21 do
        local panel = g_seekWidgetByName(self._root,"Panel_att_"..i)
        local Image_att_icon = g_seekWidgetByName(panel,"Image_att_icon")
        local Text_att_name = g_seekWidgetByName(panel,"Text_att_name")
        local Text_att_num = g_seekWidgetByName(panel,"Text_att_num")
        local att = g_tab("TAB_Attribute",i)
        local match = false
        for k,p in ipairs(self.data) do
            if p.id == i then
                match = true   
                Text_att_num:setString(p.value)
            end    
        end    
        if(not match) then --图鉴查看
            Text_att_num:setString(0)
        end
        Text_att_name:setString(att.s_Describe)
        g_setLabelScale( Text_att_name)
        g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
    end
    for i,v in ipairs(self.viceAtt) do
        -- dump(v)
        local panel = g_seekWidgetByName(self._root,"Panel_att_"..v):show()
        local Image_att_icon = g_seekWidgetByName(panel,"Image_att_icon")
        local Text_att_name = g_seekWidgetByName(panel,"Text_att_name")
        local Text_att_num = g_seekWidgetByName(panel,"Text_att_num")
        -- dump(v)
        local att = g_tab("TAB_Attribute",v)
        -- dump(att)
        local match = false
        for k,p in ipairs(self.data) do
            if p.id == v then
                match = true
                local value_ = p.value
                if g_tab("TAB_Attribute",p.id, 'Percent') == 2 then --百分比
                    value_ = value_ / 100
                    Text_att_num:setString(value_ .. '%') 
                else
                    Text_att_num:setString(value_) 
                end
            end    
        end    
        if(not match) then --图鉴查看
            Text_att_num:setString('0%')
        end
        Text_att_name:setString(att.s_Describe)
        g_setLabelScale( Text_att_name)
        g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
    end

    if self.ishandbook then
        for i=1,5 do
            local Panel_addon = g_seekWidgetByName(self._root, 'Panel_addon_'..i)
            local Text_addon_num = g_seekWidgetByName(Panel_addon, 'Text_addon_num')
            if i == 1 then
                Text_addon_num:setString('lv.0')
            elseif i == 2 then
                Text_addon_num:setString('lv.0('..g_getStrById(250)..'lv.0)')
            else
                Text_addon_num:setString(g_getStrById(169))
            end
        end
    end
end

function UIMyHeroAttribute:openUI(sender)
    if sender.index == 1  then --or sender.index == 2
        if GuildCache.myGuildData.id >0 then
            g_openDlgWithName("UIGuildSkill",DlgManager._tips,{selectPage = self.hero.HeroType})
            self:close()
        else
            g_showTipsById(324)
        end
    else
        -- g_showTipsById(161)
        g_openUIBySouceType(56)
    end

end

return UIMyHeroAttribute