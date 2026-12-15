
local UIForceTips = class("UIForceTips",UIBase)

function UIForceTips:initUI()
    self.csbPath = "UI/Prefabs/UIForceTips.prefab"
	self:createNode()
end

function UIForceTips:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    local orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
    self.stardata = orbmentCache.getForceAtt(self.data.StarID)
    self.orbmentData = orbmentData
    self.Content = self.nodes.ListView_att_gm
    self.Content:setItemsMargin(10)
    if self.orbmentData then
        self.nodes.Text_des:setString(string.format(g_getStrById(14162),self.orbmentData.level))
        if self.orbmentData.level == 0 then
            self.nodes.Image_no_list:show()
            self.nodes.Panel_att_cys:hide()
        else
            self.nodes.Image_no_list:hide()
            self.nodes.Panel_att_cys:show()
            local att = {}
            for i, v in ipairs(self.orbmentData.grid) do
                if v.value ~= 0 then
                    local gmData = orbmentCache.getOrbData(v.value)
                    local item = self.nodes.Panel_att:clone()
                    local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
                    local Image_item_bg = g_seekWidgetByName(item,"Image_item_bg")
                    local Image_crystal_item = g_seekWidgetByName(item,"Image_crystal_item")
                    local ListView_att = g_seekWidgetByName(item,"ListView_att")
                    Text_skill_lv:setString(gmData.s_Name)
                    self:loadIcon(Image_crystal_item,"Item","item_"..gmData.info.Icon)
                    local color = g_tab("TAB_Color",gmData.info.Quality+1,"s_Color")
                    -- self:loadSprite(Image_item_bg, "Assets/Builds/UI/IconAtlas/HeroQuality/quality_equip_" .. gmData.info.Quality)
                    Image_item_bg:loadTexture('quality_bg_'..gmData.info.Quality..'.png',1)
                    Text_skill_lv:setColor(g_convertColor(color))
                    for i_, v_ in ipairs(gmData.u_Attributes) do
                        table.insert(att,v_)
                    end
                    ListView_att:stopAllActions()
                    ListView_att:removeAllChildren()
                    local args = {
                        parentUI = self, -- 父节点
                        listView = ListView_att, -- 列表
                        num = 2, --每行多少列
                        datas = gmData.u_Attributes, --所有数据
                        item = self.nodes.Panel_property, -- 需要多次创建的控件
                        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
                        maxNum = #gmData.u_Attributes, --最大数据  应该跟datas 长度 一样
                        itemAction = nil, -- 控件效果 有默认的
                        parentLayer = nil, -- 默认参数 可以不传
                        boder = nil, -- 默认参数 可以不传 会自动计算
                        index = nil, -- 默认参数 可以不传 默认从1 开始
                        haveAction = nil, -- 是否要动画
                        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
                    }
                    g_createListViewItemNew(args)
                    self.Content:addChild(item)
                end    
            end
            att = self:merge(att)
            self.nodes.ListView_att_all:stopAllActions()
            self.nodes.ListView_att_all:removeAllChildren()
            local args = {
                parentUI = self, -- 父节点
                listView = self.nodes.ListView_att_all, -- 列表
                num = 2, --每行多少列
                datas = att, --所有数据
                item = self.nodes.Panel_property, -- 需要多次创建的控件
                updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
                maxNum = #att, --最大数据  应该跟datas 长度 一样
                itemAction = nil, -- 控件效果 有默认的
                parentLayer = nil, -- 默认参数 可以不传
                boder = nil, -- 默认参数 可以不传 会自动计算
                index = nil, -- 默认参数 可以不传 默认从1 开始
                haveAction = nil, -- 是否要动画
                showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
            }
            g_createListViewItemNew(args)
        end
    else
        self.nodes.Image_no_list:show()
        self.nodes.Panel_att_cys:hide()
        self.nodes.Text_des:setString(string.format(g_getStrById(4531),0))     
    end
    local panel_force
    local Image_force
    for i = 1, 3 do
        if i+1 == self.data.Group then
            panel_force = self.nodes["panel_force_"..i]:show()
            Image_force = self.nodes["Image_force_"..i]
        else
            self.nodes["panel_force_"..i]:hide()    
        end
    end
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    local str = string.format( g_getStrById(4730),#self.Content:getChildren(),self.data.GemLimit)
    self.nodes.Text_own:setString(str)
    for i = 1, self.data.GemLimit do
        
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        -- panel_crystal.index = index
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        ExtendGameObject(Image_crystal_item)
        -- Image_crystal_item.index = index
        Image_crystal_item.pos = i
        -- local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add")
        ExtendGameObject(Button_add)
        -- Button_add.index = index
        Button_add.pos = i
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
       
        local holes = self.stardata[self.orbmentData.star].u_Holes
        if holes[i] then
            local grid = orbmentData.grid[i]
            Image_lock:hide()
            if tonumber(grid.value) == 0 then
                Button_add:show()
                Image_crystal_item:hide()
                -- Image_lv:hide()
            else
                Button_add:hide()  
                Image_crystal_item:show()
                -- Image_lv:show()
                local gridData = orbmentCache.getOrbData(grid.value)
                self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                -- Text_crystal_lv:setString(gridData.Level)
            end
        else
            Image_lock:show()
            Image_crystal_item:hide()
            -- Image_lv:hide()
            Button_add:hide()    
        end   
    end   
    self.nodes.Text_name:setString(self.data.s_Name)
    self:drawUI()
end

function UIForceTips:updateItem(item)
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_attribute")
    -- local Text_basic_name = g_seekWidgetByName(item,"Text_attribute")
    -- local Text_basic_num = g_seekWidgetByName(item,"Text_attribute_num")
    local att = g_tab("TAB_Attribute",v[1])
    local Text_valu = g_seekWidgetByName(item,"Text_valu")
            -- local Text_basic_num = g_seekWidgetByName(item,"Text_attribute_num")
    local att = g_tab("TAB_Attribute",v[1])
    local str = att.s_Describe
    if att.Percent == 1 then
        Text_valu:setString(str.." "..v[2])
    else
        Text_valu:setString(str.." "..v[2]/100 .."%")    
    end
    g_setLabelScale(Text_valu)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForceTips:drawUI()
   
end

function UIForceTips:merge(data)
    local function generateIndex(ty)
        assert(type(ty) == "number")
        return ty * 1000000
    end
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

return UIForceTips