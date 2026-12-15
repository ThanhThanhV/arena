local UIForceUp = class("UIForceUp",UIBase)

function UIForceUp:initUI()
    self.csbPath = "UI/Prefabs/UIForceUp.prefab"
	self:createNode()
end

function UIForceUp:onInit()
    self:initUI()
    self.data = self._args.data
    local data = orbmentCache.getForceAtt(self.data.StarID)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
    local panel_force
    local Image_force
    for i = 1, 3 do
        if i == self.data.Group-1 then
            panel_force = g_seekWidgetByName(self._root,"panel_force_"..i):show()
            Image_force = g_seekWidgetByName(self._root,"Image_force_"..i)
        else
            g_seekWidgetByName(self._root,"panel_force_"..i):hide()    
        end
    end
    self.nodes.Panel_advup_effect:removeAllChildren()
    local gameEffect = GameEffect.createEffect(self,4,231,nil,nil,false,false)
    gameEffect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2, self.nodes.Panel_advup_effect:getContentSize().height/2)
    gameEffect:addTo(self.nodes.Panel_advup_effect)
    gameEffect:setAnimation(0,"animation",false)
    -- dump(self.nodes)
    dump(self.data)
    -- self:loadIcon(self.Image_force,"Force",'force_'..(self.data.Icon));
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    -- g_add_UITitleAnimation(self,self.nodes.Panel_advup_effect,9)
    for i = 1, self.data.GemLimit do
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        panel_crystal.index = self.data.id
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item"):hide()
        -- ExtendGameObject(Image_crystal_item)
        -- Image_crystal_item.index = self.data.id
        -- Image_crystal_item.pos = i
        -- local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add"):hide()
        -- ExtendGameObject(Button_add)
        -- Button_add.index = self.data.id
        -- Button_add.pos = i
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
        

  
        local grid = orbmentData.grid[i]
        if grid then
            Image_lock:hide()
            if grid.value == 0 then
                -- Button_add:show()
                -- Image_crystal_item:hide()
                -- Image_lv:hide()
            else
                -- Button_add:hide()  
                -- Image_crystal_item:show()
                -- Image_lv:show()
                local gridData = orbmentCache.getOrbData(grid.value)
                -- self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                -- Text_crystal_lv:setString(0)

            end
        else
            -- Image_lock:show()
            -- Image_crystal_item:hide()
            -- Image_lv:hide()
            -- Button_add:hide()    
        end   
    end
    for i = 1 ,7 do
        local star = g_seekWidgetByName(self.nodes.Panel_star,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        if i > #orbmentCache.getForceAtt(self.data.StarID) then
            star:hide()
            star_light:hide()
        end
        if i == #orbmentCache.getForceAtt(self.data.StarID) then
            self.nodes.Panel_star:setPositionX(self.nodes.Panel_star:getPositionX() + (star:getContentSize().width / 2 * ( 7 - i )))
        end
        if i> orbmentData.star-1 then
            star_light:hide()
        end 
        local star = g_seekWidgetByName(self.nodes.Panel_star_next,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        if i > #orbmentCache.getForceAtt(self.data.StarID) then
            star:hide()
            star_light:hide()
        end
        if i == #orbmentCache.getForceAtt(self.data.StarID) then
            self.nodes.Panel_star_next:setPositionX(self.nodes.Panel_star_next:getPositionX() + (star:getContentSize().width / 2 * ( 7 - i )))
        end
        if i> orbmentData.star then
            star_light:hide()
        end 
    end
    local curData = data[orbmentData.star]
    local lastData = data[orbmentData.star-1]
    self.nodes.Text_holes:setString(string.format(g_getStrById(14372),#lastData.u_Holes))
    self.nodes.Text_holes_next:setString(string.format(g_getStrById(14372),#curData.u_Holes))
    if #lastData.u_Holes ~= #curData.u_Holes then
        self.nodes.Text_holes_next:setColor(g_getColorOfRGB("00D300"))
    end
    for i, v in ipairs(curData.u_Attributes) do
        local item = self.nodes.Panel_att:clone()
        local Image_att_icon = g_seekWidgetByName(item,"Image_att_icon")
        local Text_att = g_seekWidgetByName(item,"Text_att")
        local Text_att_next = g_seekWidgetByName(item,"Text_att_next")
        local Text_att_now = g_seekWidgetByName(item,"Text_att_now")
        local lastAtt = lastData.u_Attributes[i]
        local att = g_tab("TAB_Attribute",v[1])
        if att.Percent == 1 then
            Text_att_next:setString(v[2])
            Text_att_now:setString(lastAtt[2])
        else
            Text_att_next:setString(v[2]/100 .."%")  
            Text_att_now:setString(lastAtt[2]/100 .."%")  
        end
        Text_att:setString(att.s_Describe)
        self:loadIcon(Image_att_icon,"UIAttribute","attribute_"..att.Icon)
        self.nodes.ListView_att:addChild(item)
    end
end    
return UIForceUp    
