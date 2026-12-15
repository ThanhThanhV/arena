local UIForceTipsCrystal = class("UIForceTipsCrystal",UIBase)

function UIForceTipsCrystal:initUI()
    self.csbPath = "UI/Prefabs/UIForceTipsCrystal.prefab"
	self:createNode()
    
end
function UIForceTipsCrystal:onInit()
    self:initUI()
    self.data = self._args.data
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.starData = orbmentCache.getForceAtt(self.data.StarID)
    if self._args.islook then
        self.orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id,self.data.StarID)
    else
        self.orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
    end
    self.Text_crystal_name = g_seekWidgetByName(self._root,"Text_crystal_name")
    self.Text_crystal_name:setString(self.data.s_Name)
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
    -- self:loadIcon(Image_force,"Force",'force_'..(self.data.Icon));
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    for i = 1, self.data.GemLimit do
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        panel_crystal.index = index
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        ExtendGameObject(Image_crystal_item)
        Image_crystal_item.index = index
        Image_crystal_item.pos = i
        -- local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add")
        ExtendGameObject(Button_add)
        Button_add.index = index
        Button_add.pos = i
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock")
        local Text_lock_star = g_seekWidgetByName(panel_crystal,"Text_lock_star")
        
        if self.orbmentData then
            local grid = self.orbmentData.grid[i]
            Image_lock:hide()
            if not grid then
                Image_lock:show()
                Image_crystal_item:hide()
                -- Image_lv:hide()
                Button_add:hide()  
            else
                
                if grid.value == 0 then
                    Button_add:show()
                    Image_crystal_item:hide()
                    -- Image_lv:hide()
                else
                    Button_add:hide()  
                    Image_crystal_item:show()
                    -- Image_lv:show()
                    local gridData = orbmentCache.getOrbData(grid.value)
                    self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                    -- Text_crystal_lv:setString(0)

                end
            end    
        else
            Image_lock:show()
            Image_crystal_item:hide()
            -- Image_lv:hide()
            Button_add:hide()    
        end   
    end   
   
    -- dump(self.orbmentData)
    for i = 1 ,7 do
        local star = g_seekWidgetByName(self.nodes.Panel_star_root,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        
        if not self.orbmentData or  i> self.orbmentData.star then
            star_light:hide()
        end    
        if #self.starData < i then
            star:hide()
        end
    end
    self:initListView_crystal()

    -- self.ListView_crystal:SetListItemCount(#self.starData)
end
function UIForceTipsCrystal:initListView_crystal()
	self.ListView_crystal = self.nodes.ListView_crystal
	-- self.ListView_crystal:InitGridView( 0, function(gridView, index, row, column)
    --     if index < 0  then
    --         return nil
    --     end

    --     local objItem = gridView:NewListViewItem("Panel_crystal_att")
    --     ExtendGameObject(objItem.gameObject)
    --     objItem.gameObject.data = self.starData[index+1]
    --     objItem.gameObject.index = index+1
    --     self:updateItem(objItem.gameObject,self.starData[index+1],index)

    --     return objItem
    -- end)
    local index = 1
    for i,v in ipairs(self.starData) do
        if self.orbmentData and v.StarLevel == self.orbmentData.star then
            index = i
        end
    end
    self.nodes.ListView_crystal:stopAllActions()
    self.nodes.ListView_crystal:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_crystal, -- 列表
        num = 1, --每行多少列
        datas = self.starData, --所有数据
        item = self.nodes.Panel_crystal_att, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.starData, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    if index > 4 and g_manager:find("UIForce") then
        self.nodes.ListView_crystal.jumpToIndexFunc(index)
    end
end

function UIForceTipsCrystal:updateItem(item)
    local data = item.data
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    local ListView_att = g_seekWidgetByName(item,"ListView_att")
    local Panel_star = g_seekWidgetByName(item,"Panel_star")
    local Text_lock = g_seekWidgetByName(item,"Text_lock")
    ListView_att:removeAllChildren()
    for i, v in ipairs(data.u_Attributes) do
        local itemAtt = self.nodes.Panel_property:clone()
        local Image_att_type = g_seekWidgetByName(itemAtt,"Image_attribute")
        local Text_basic_num = g_seekWidgetByName(itemAtt,"Text_valu")
        local att = g_tab("TAB_Attribute",v[1])
        local str = att.s_Describe
        if att.Percent == 1 then
            str = att.s_Describe.."+"..v[2]
        else
            str = att.s_Describe.."+"..v[2]/100 .."%"
        end
        Text_basic_num:setString(str)
        self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
        ListView_att:addChild(itemAtt)
    end
    for i = 1 ,7 do
        local star = g_seekWidgetByName(Panel_star,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        
        if i> data.StarLevel then
            star_light:hide()
        end    
        if #self.starData < i then
            star:hide()
        end
    end

    if self.orbmentData and data.StarLevel == self.orbmentData.star then
        Image_select:show()
        Text_lock:setColor(cc.c3b(20,150,32))
    end
    if self.orbmentData and data.StarLevel < self.orbmentData.star then
        Text_lock:setColor(cc.c3b(37,37,37))
    end
    if (self.orbmentData and data.StarLevel > self.orbmentData.star) or not self.orbmentData then
        Text_lock:setColor(cc.c3b(255,68,68))
    end
    if self._args.islook then
        Image_select:hide()
        Text_lock:setColor(cc.c3b(37,37,37))
    end
    Text_lock:setString(string.format(g_getStrById(23),data.StarLevel))
    
end

return UIForceTipsCrystal