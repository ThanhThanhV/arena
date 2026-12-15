local UIMyHeroSacristyTips = class("UIMyHeroSacristyTips",UIBase)

function UIMyHeroSacristyTips:onInit()
    self.csbPath = "res/ccs/UIMyHeroSacristyTips.csb"
	self:createNode()
    self._race = self._args.race
    dump(self._race)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.currData = {}
    self.nameData = g_tabSrc("TAB_HallowsRule")
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == self._race then
            self.currData = v
        end
    end
    self.advData = {}
    for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
        if v.Race == self._race and #v.u_Attribute ~= 0 and v.IsShow ~= 0  then
            self.advData[v.IsShow] = self.advData[v.IsShow] or {}
            self.advData[v.IsShow].adv = v.IsShow
            self.advData[v.IsShow].attribute = self.advData[v.IsShow].attribute or {}
            for k,p in ipairs(v.u_Attribute) do
                table.insert( self.advData[v.IsShow].attribute, p)
            end
        end
        
    end


    -- dump(self.advData)
    self.ListView_skill = g_seekWidgetByName(self._root,"ListView_skill")
    self.Panel_property = g_seekWidgetByName(self._root,"Panel_property")
    self.Panel_skill_att = g_seekWidgetByName(self._root,"Panel_skill_att")
    g_createListViewItem(self,self.ListView_skill,1,self.advData,self.Panel_skill_att,handler(self,self.updateItem),#self.advData)
end

function UIMyHeroSacristyTips:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

function UIMyHeroSacristyTips:updateItem(item)
    local data = item.data
    local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
    local ListView_att = g_seekWidgetByName(item,"ListView_att")
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    local Text_select = g_seekWidgetByName(item,"Text_select")
    -- Text_skill_lv:setString(g_getStrById(1365)..data.adv)
    Text_skill_lv:setString(self.nameData[self._race].s_Name..g_getStrById(2061) ..data.adv)
    if data.adv == self.currData.advlv  then
        Image_select:show()
    end
    local num = 2
    local layout = nil
    local boder = 0
    local itemWidth = self.Panel_property:getContentSize().width
    local itemHeight = self.Panel_property:getContentSize().height
    local listViewWidth = ListView_att:getContentSize().width
    -- dump(data.attribute)
    local att = {}
    for i,v in ipairs(self.advData) do
        if i<= item.index   then
            for _i,_v in ipairs(v.attribute) do
                table.insert( att,_v )
            end
        end
    end
    for i,v in ipairs(self:merge(att)) do
        local item = self.Panel_property:clone()
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Image_attribute = g_seekWidgetByName(item,"Image_attribute")
        g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        local Text_war_num = g_seekWidgetByName(item,"Text_valu")
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
            Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+".. v[2]/100 .."%")
        else
            Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2])    
        end
        layout:addChild(item)
        if not layout:getParent() then
            ListView_att:pushBackCustomItem(layout)
        end
    end
end

return UIMyHeroSacristyTips