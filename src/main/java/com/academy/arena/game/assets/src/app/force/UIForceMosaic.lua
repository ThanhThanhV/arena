local UIForceMosaic = class("UIForceMosaic",UIBase)

function UIForceMosaic:initUI()
    display.loadSpriteFrames('res/plist/UIForcePreview.plist','res/plist/UIForcePreview.png')
    self.csbPath = "UI/Prefabs/UIForceMosaic.prefab"
	self:createNode()
    
end

function UIForceMosaic:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.orb = self._args.orb
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.openCys))
    self.Button_set = g_seekWidgetByName(self._root,"Button_set",handler(self,self.setCys))
    self.Button_change = g_seekWidgetByName(self._root,"Button_change",handler(self,self.setCys))
    self.Button_lvup = g_seekWidgetByName(self._root,"Button_lvup",handler(self,self.openCys))
    self.Text_go = g_seekWidgetByName(self._root,"Text_go",handler(self,self.goToGet))
    self.Text_set = g_seekWidgetByName(self._root,"Text_set")
    self.Text_noset = g_seekWidgetByName(self._root,"Text_noset")
    local starData = orbmentCache.getForceAtt(self.data.StarID)[self.orb.star]
    
    self.gmHole = g_tab("TAB_OrbmentHole",starData.u_Holes[self._args.pos],"u_GemType")
    dump(self.gmHole)
    -- for i, v in ipairs(g_tabSrc("TAB_OrbmentHole")) do
    --     if v.Position == self._args.pos then
    --         self.gmHole = v.u_GemType
    --     end
    -- end
    self.Image_crystal_item = g_seekWidgetByName(self._root,"Image_crystal_item")
    self.Image_item_bg = g_seekWidgetByName(self._root,"Image_item_bg")
    -- self.Text_crystal_lv = g_seekWidgetByName(self._root,"Text_crystal_lv")
    self.Text_name = g_seekWidgetByName(self._root,"Text_name")
    self.ListView_basic = g_seekWidgetByName(self._root,"ListView_basic")
    self.Button_unload = g_seekWidgetByName(self._root,"Button_unload",handler(self,self.unload))
    
    self.orbCys = self._args.orb.grid[self._args.pos]
    if self.orbCys.value ~= 0 then
        self.Button_unload:show()
        self.Button_set:hide()  
        self.Text_set:show()
        self.Text_noset:hide()
    else
        self.Button_unload:hide()
        self.Button_set:show()    
        self.Text_set:hide()
        self.Text_noset:show()
    end
    self.orbData = {}
    for i, v in ipairs(ItemCache.itemInfo) do
        local data = g_tab("TAB_Item",v.configid)
        if data.ButtonType == 7 then
            local orb = orbmentCache.getOrbData(v.configid)
            local v_ = table.clone(v)
            v_.orb = orb
            table.insert(self.orbData ,v_)
        end
    end
    self.btns = {}
    for i = 1, 4 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType))
        ExtendGameObject(btn)
        btn.index = i
        if not table.indexof(self.gmHole,i) and #self.gmHole ~= 0 then
            local child = ccui.Layout:create()
            g_gray(btn)
            btn:addChild(child)
            child:setContentSize(btn:getContentSize().width,btn:getContentSize().height)
            child.index = i
            self:addTouchEventListenerWithType(child,handler(self,self.changeType))
        end
        table.insert(self.btns,btn)
    end
    self.btnAll = g_seekWidgetByName(self._root,"Button_type_all",handler(self,self.changeType))
    ExtendGameObject(self.btnAll)
    self.btnAll.index = 5
    table.insert(self.btns,self.btnAll)
    self:changeType({index = 5})
    
end

function UIForceMosaic:initListView_hero()
	self.ListView_hero = self.nodes.ListView_hero
	-- self.ListView_hero:InitGridView( 0, function(gridView, index, row, column)
    --     if index < 0  then
    --         return nil
    --     end

    --     local objItem = gridView:NewListViewItem("Panel_item")
    --     ExtendGameObject(objItem.gameObject)
    --     objItem.gameObject.data = self.itemdata[index+1]
    --     objItem.gameObject.index = index+1
    --     UIBase:addTouchEventListenerWithType(objItem.gameObject,handler(self,self.selectCys),objItem.gameObject)
    --     self:updateItem(objItem.gameObject,self.itemdata[index+1],index)

    --     return objItem
    -- end)
    self.nodes.ListView_hero:stopAllActions()
    self.nodes.ListView_hero:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_hero, -- 列表
        num = 5, --每行多少列
        datas = self.itemdata, --所有数据
        item = self.nodes.Panel_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.itemdata, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForceMosaic:changeType(sender)
    if self.selectPage and self.selectPage == sender.index then
        return
    end
    if  self.selectPage and not table.indexof(self.gmHole,sender.index) and #self.gmHole ~= 0 and sender.index ~= 5 then
        return g_showTipsById(4706)
    end    
    self.selectItem = nil
    self.selectPage = sender.index
    self.itemdata = {}
    if self.selectPage == 5 then
        self.itemdata = self.orbData
    else
        for i, v in ipairs(self.orbData) do
            -- local orb = orbmentCache.getOrbData(v.configid)
            -- local v_ = table.clone(v)
            -- v_.orb = orb
            if v.orb.Type == self.selectPage then
                table.insert(self.itemdata,v)
            end
        end    
    end   
    if not next(self.itemdata) then
        self.nodes.Image_no_list:show()
        self.nodes.ListView_hero:hide()
        self.nodes.Panel_cost:hide()
        self.nodes.Panel_no:show()
        self.Button_go:hide()
        self.Button_change:hide()
        self.Button_lvup:hide()
        g_gray(self.Button_set)
        -- g_gray(self.Button_set)
    else

        for i, v in ipairs(self.itemdata) do
            v.sort = v.orb.Level
            if self.orbCys and v.orb.ItemID == self.orbCys.value then
                v.sort = 100
            end
            if not table.indexof(self.gmHole,v.orb.Type) and #self.gmHole ~= 0 then
                v.sort = v.orb.Level - 100
            end
        end

        table.sort(self.itemdata,function (a,b)
            if a.sort ~= b.sort then
                return a.sort > b.sort
            end   
            if a.orb.Type ~= b.orb.Type then
                return a.orb.Type < b.orb.Type
            end   
        end)

        self.nodes.Image_no_list:hide() 
        self.nodes.ListView_hero:show()  
        -- self.ListView_hero:SetListItemCount(#self.itemdata) 
    end 

    self:drawCrystal()
    self:updateBtns()
    self:initListView_hero()
end

function UIForceMosaic:updateBtns()
    for i, v in ipairs(self.btns) do
        if v.index == self.selectPage then
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()    
        end
    end
end

function UIForceMosaic:drawCrystal()
    if self.selectItem then
        self.nodes.Panel_cost:show()
        self.nodes.Panel_no:hide()
        local orb = self.selectItem.data.orb
        -- self.Text_crystal_lv:setString(orb.Level)
        self:loadIcon(self.Image_crystal_item,"Item","item_"..orb.info.Icon)
        self.Text_name:setString(orb.info.s_Name)
        local color = g_tab("TAB_Color",orb.info.Quality+1,"s_Color")
        -- self:loadSprite(self.Image_item_bg, "Assets/Builds/UI/IconAtlas/HeroQuality/quality_equip_" .. orb.info.Quality)
        self.Image_item_bg:loadTexture('quality_bg_'..orb.info.Quality..'.png',1)
        self.Text_name:setColor(g_convertColor(color))
        -- self.nodes.Text_setdes:setColor(cc.c3b(78,35,6))
        if self.orbCys.value ~= 0 then
            self.Button_unload:show()
            self.Button_set:hide()  
            self.Text_set:hide()
            self.Text_noset:hide()
            self.Button_change:show()
            self.Button_lvup:show()
        else
            g_disGray(self.Button_set)
            self.Button_unload:hide()
            self.Button_set:show()    
            self.Text_set:hide()
            self.Text_noset:hide()
            self.Button_change:hide()
            self.Button_lvup:hide()
        end

        self:drawAttList(orb)
    else
        g_gray(self.Button_set)
        -- self.nodes.Text_setdes:setColor(cc.c3b(33,33,33))
        self.Button_unload:hide()
        self.Button_set:show()  
        self.Button_change:hide()
        self.Button_lvup:hide()
        self.nodes.Panel_cost:hide()
        self.nodes.Panel_no:show()
    end
end

function UIForceMosaic:openCys()
    g_openDlgWithName("UIForceSynthetic")
end

function UIForceMosaic:setCys()
    if next(self.gmHole) and not table.indexof(self.gmHole,self.selectItem.data.orb.Type) and #self.gmHole ~= 0 then
        return g_showTipsById(4328)
    end
    local reader = orbment_pb.MSG_ORBMENT_GEMUP_REQ()
    reader.configid = self._args.data.id
    reader.itemid = self.selectItem.data.orb.ItemID
    reader.index = self._args.pos
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMUP_REQ,reader)
end

function UIForceMosaic:unload()
    -- g_openDlgWithName("UISureAgain"):setData(g_getStrById(1) , function( ... )
        local reader = orbment_pb.MSG_ORBMENT_GEMDOWN_REQ()
        reader.configid = self._args.data.id
        reader.index = self._args.pos
        NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMDOWN_REQ,reader)
    -- end,nil,1)
end

function UIForceMosaic:updateItem(item,data,index)
    local data = item.data
    local index = item.index
    UIBase:addTouchEventListenerWithType(item,handler(self,self.selectCys))
    local Image_selected = g_seekWidgetByName(item,"Image_selected")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    Image_selected:hide()
    Image_lock:hide()
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    item:addChild(nitem)
    ExtendGameObject(item)
    item.nitem = nitem
    if not table.indexof(self.gmHole,data.orb.Type) and #self.gmHole ~= 0 then
        nitem:setGray(true)
    end    
    if (not self.selectItem and table.indexof(self.gmHole,data.orb.Type)) or (#self.gmHole == 0 and index == 1) then
        self.selectItem = item
        self.selectItem.nitem:setSelect(true)
        self:selectCys(self.selectItem,data)
    end
    
    self:addTouchEventListenerWithType(item,handler(self,self.selectCys))
end

function UIForceMosaic:checkIsNeedLock(data)
    for i, v in ipairs(self._args.orb.grid) do
        if i ~= self._args.pos and tonumber(v.value) == data.configid then
            return true
        end
    end
end

function UIForceMosaic:selectCys(sender,data)
    if not table.indexof(self.gmHole,sender.data.orb.Type) and #self.gmHole ~= 0 then
        return g_showTipsById(4706)
    end 
    if self.selectItem then
        -- g_seekWidgetByName(self.selectItem,"Image_selected"):hide()
        self.selectItem.nitem:setSelect(false)
    end
    self.selectItem = sender
    -- g_seekWidgetByName(self.selectItem,"Image_selected"):show()
    self.selectItem.nitem:setSelect(true)
    
    self:drawCrystal()
end

function UIForceMosaic:drawAttList(data)
    self.ListView_basic:stopAllActions()
    self.ListView_basic:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_basic, -- 列表
        num = 2, --每行多少列
        datas = data.u_Attributes, --所有数据
        item = self.nodes.Panel_basic_att, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateatt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data.u_Attributes, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    -- for i, v in ipairs(data.u_Attributes) do
    --     local item = self.nodes.Panel_basic_att:clone()
       
    --     self.ListView_basic:addChild(item)
    -- end
end

function UIForceMosaic:updateatt(item)
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")
    local att = g_tab("TAB_Attribute",v[1])
    if att.Percent == 1 then
        Text_basic_num:setString(v[2])
    else
        Text_basic_num:setString(v[2]/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    if g_language == "en" or g_language == "th" then
        g_setLabelScale(Text_basic_name)
    end
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForceMosaic:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_GEMUP_RESP then   
        if reader.returncode == 0 then
            if reader.award then
                -- g_award(reader)
            end
            g_showTipsById(4707)
           self:close()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMDOWN_RESP then  
        if reader.returncode == 0 then
            if reader.award then
                -- g_award(reader)
            end
           self:close()
        end 
    end              
end

function UIForceMosaic:goToGet()
    g_openUIBySouceType(174)
end

return UIForceMosaic