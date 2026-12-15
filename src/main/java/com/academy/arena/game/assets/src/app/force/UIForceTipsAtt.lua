local UIForceTipsAtt = class("UIForceTipsAtt",UIBase)

function UIForceTipsAtt:initUI()
    self.csbPath = "UI/Prefabs/UIForceTipsAtt.prefab"
	self:createNode()
    
end
function UIForceTipsAtt:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local content = self.nodes.ListView_crystal
    local txt = {4164,4165,4166}
    local allAtt = {{},{}}
    local all  = {}
    for i, v in ipairs(g_tabSrc("TAB_OrbmentStarAttribute")) do
        local data = table.clone(v)
        local star = self:getStar(data.u_Orbment)
        if v.u_AllStar[1] > star then
            data.sort = 3
        else   
            if v.u_AllStar[1] <= star and v.u_AllStar[2] >= star then
                data.sort = 2

            elseif v.u_AllStar[1] < star then
                data.sort = 1 
            end
        end   
        table.insert(all,data) 
    end
    table.sort(all,function (a,b)
        -- if a.sort ~= b.sort then
        --     return a.sort <b.sort
        -- end    
        if a.id ~= b.id then
            return a.id < b.id
        end
    end)
    for i, v in ipairs(all) do
        local Panel_crystal_att = self.nodes.Panel_crystal_att:clone()
        local Image_select = g_seekWidgetByName(Panel_crystal_att,"Image_select"):hide()
        local ListView_att = g_seekWidgetByName(Panel_crystal_att,"ListView_att")
        local Text_lock = g_seekWidgetByName(Panel_crystal_att,"Text_lock")
        local star = self:getStar(v.u_Orbment)
        Text_lock:setString(v.s_Desc..string.format(g_getStrById(1108),star,v.Stars))
        for i_, v_ in ipairs(v.u_Attributes) do
            local item = self.nodes.Panel_property:clone()
            local Image_att_type = g_seekWidgetByName(item,"Image_attribute")
            local Text_basic_name = g_seekWidgetByName(item,"Text_valu")
            local att = g_tab("TAB_Attribute",v_[1])
            local str = att.s_Describe
            if att.Percent == 1 then
                str = str.."  "..v_[2]
            else
                str = str.."  "..v_[2]/100 .."%"
            end
            Text_basic_name:setString(str)
            self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
            ListView_att:addChild(item)
        end
        
        if v.u_AllStar[1] > star then
            Text_lock:setColor(cc.c3b(255,68,68))  
        else   
            if v.u_Orbment[1] == 1 then
                allAtt[1] = v.u_Attributes 
            else
                allAtt[2] = v.u_Attributes      
            end
            if v.u_AllStar[1] <= star and v.u_AllStar[2] >= star then
                Text_lock:setColor(cc.c3b(20,150,32))

            elseif v.u_AllStar[1] < star then
                Text_lock:setColor(cc.c3b(37,37,37))    
            end
            
        end

        content:addChild(Panel_crystal_att)
    end

    local att = {}
    for i, v in ipairs(allAtt) do
        for i_, v_ in ipairs(v) do
            table.insert(att,v_)
        end
    end
    att = self:merge(att)
    local content = self.nodes.ListView_att_all
    self.nodes.Text_noatt:hide()
    if not next(att) then
        self.nodes.Text_noatt:show()
    end
    g_createListViewItem(content,content,2,att,self.nodes.Panel_property,handler(self,self.updateItem),#att)
end    

function UIForceTipsAtt:updateItem(item) 
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_attribute")
    local Text_basic_name = g_seekWidgetByName(item,"Text_valu")
    local att = g_tab("TAB_Attribute",v[1])
    local str = att.s_Describe
    if att.Percent == 1 then
        str = str.."  "..v[2]
    else
        str = str.."  "..v[2]/100 .."%"
    end
    Text_basic_name:setString(str)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForceTipsAtt:merge(data)
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = v[1]
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx, {v[1], v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end
function UIForceTipsAtt:getAllOrbAtt()
    local att = {}
    for i, v in ipairs(g_tabSrc("TAB_Orbment")) do
        local orb = orbmentCache.info[i]
        if orb then
            local data = orbmentCache.getForceAtt(v.StarID)[orb.star]
            for i_, v_ in ipairs(data.u_Attributes) do
                table.insert(att,v_)
            end
        end
    end

    return att
end

function UIForceTipsAtt:getStar(data)
    local star = 0 
    for i, v in ipairs(data) do
        if orbmentCache.info[v] then
            star = star + orbmentCache.info[v].star
        end    
    end

    return star
end

return UIForceTipsAtt    