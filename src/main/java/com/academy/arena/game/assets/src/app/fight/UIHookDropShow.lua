local UIHookDropShow = class("UIHookDropShow",UIBase)

function UIHookDropShow:onInit()
    self.csbPath = "res/ccs/UIHookDropShow.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_16.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.isOpen = true
    self.level = g_player.levelid
    -- self.level = 50
    -- print(self.level)
    self.data = g_tab("TAB_Level",self.level)
    -- dump(self.data)
    self.ChapterData = {}
    self.levelData = {}
    self.isShowItems = true
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
        if v.id >self.level and #v.u_ShowDrop ~= 0  then
            table.insert( self.ChapterData, v )
            if #self.ChapterData == 3 then
                break
            end
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
        if v.ChapterId - 1 > self.data.ChapterId then
        else
            if #v.u_ShowClearReward ~= 0 then
                self.levelData[v.ChapterId] = self.levelData[v.ChapterId] or{}
                table.insert( self.levelData[v.ChapterId],v )
            end
            
        end
    end
    -- dump(self.ChapterData)
    -- dump(self.levelData)
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Button_all = g_seekWidgetByName(self._root,"Button_all",handler(self,self.showAll),nil,1.0):hide()
    self.Button_now = g_seekWidgetByName(self._root,"Button_now",handler(self,self.showNow),nil,1.0):hide()
    self.Panel_stanza = g_seekWidgetByName(self._root,"Panel_stanza")
    self.ListView_stanza = g_seekWidgetByName(self.Panel_stanza,"ListView_stanza")
    self.Panel_stanza_now = g_seekWidgetByName(self._root,"Panel_stanza_now")
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.ListView_goods_now = g_seekWidgetByName(self._root,"ListView_goods_now")
    self.Panel_chapter = g_seekWidgetByName(self._root,"Panel_chapter")
    g_seekWidgetByName(self.Button_all,"Text_btn")
    g_seekWidgetByName(self.Button_now,"Text_btn")
    self:showNow()
end

function UIHookDropShow:showAll()
    self:stopAllActions()
    self.Button_all:setBright(false)
    self.Button_now:setBright(true)
    self.Panel_stanza_now:hide()
    self.ListView_goods_now:hide()
    self.ListView_goods_now:removeAllChildren()
    self.ListView_goods:show()
    self.ListView_goods:removeAllChildren()
    g_seekWidgetByName(self.Button_all,"Text_btn"):setColor(cc.c3b(113,49,11 ))
    g_seekWidgetByName(self.Button_now,"Text_btn"):setColor(cc.c3b(242,226,176 ))
    -- g_createListViewItem(self,self.ListView_goods,1,self.levelData,self.Panel_chapter,handler(self,self.updateItemAll),#self.levelData,nil,nil,nil,nil)
    for i,v in ipairs(self.levelData) do
        local item = self.Panel_chapter:clone()
        item.index = i
        item.data = v
        item.chapter = i
        self:updateItemAll(item)
    end
    -- dump(self.levelData)
    print(#self.levelData - 1)
    -- if self.isOpen then
        self.insertIndex = #self.levelData - 1
        self.insertNode = self.ListView_goods:getChildren()[#self.levelData - 1]
        self:insertItem(self.ListView_goods:getChildren()[#self.levelData - 1])
    -- end
end

function UIHookDropShow:showNow()
    self:stopAllActions()
    self.isShowItems = true
    self.isOpen = true
    self.Button_all:setBright(true)
    self.Button_now:setBright(false)
    self.Panel_stanza_now:show()
    g_seekWidgetByName(self.Button_now,"Text_btn"):setColor(cc.c3b(113,49,11 ))
    g_seekWidgetByName(self.Button_all,"Text_btn"):setColor(cc.c3b(242,226,176 ))
   
    self.ListView_goods_now:show()
    self.ListView_goods:hide()
    self.ListView_goods:removeAllChildren()
    self.ListView_goods_now:removeAllChildren()
    local ListView_stanza = g_seekWidgetByName(self.Panel_stanza_now,"ListView_stanza")
    ListView_stanza:removeAllChildren()
    local Text_stanza = g_seekWidgetByName(self.Panel_stanza_now,"Text_stanza")
    Text_stanza:setString(g_getStrById(157))
    local data = self.data.u_ShowDrop
    -- dump(data)
    
    if #data == 0 then
        local lv = self.level
        for i=1,self.level do
            lv = lv - 1
            if lv == 0 then
                break 
            end
            if #g_tab("TAB_Level",lv,"u_ShowDrop") ~= 0  then
                data = g_tab("TAB_Level",lv,"u_ShowDrop")
                break
            end
        end
    end
    
    g_createListViewItemWidth(self,ListView_stanza,1,data,self.Panel_item,handler(self,self.updateItem),#data,nil,nil,nil,nil)
    
    g_createListViewItem(self,self.ListView_goods_now,1,self.ChapterData,self.Panel_stanza,handler(self,self.updateItemNow),#self.ChapterData,cc.FadeIn:create(1),nil,nil,nil)

end

function UIHookDropShow:updateItemAll(item)
    local data = item.data
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_open_arrow = g_seekWidgetByName(item,"Image_open_arrow")
    local Image_close_arrow = g_seekWidgetByName(item,"Image_close_arrow")
    Image_open_arrow:show()
    Image_close_arrow:hide()
    Image_lock:hide()
    if self.isOpen then
        if item.index == self.insertIndex  then
           
            Image_open_arrow:hide()
            Image_close_arrow:show()

            
        end
        
    end
    UIBase:addTouchEventListenerWithType(item,function (sender)
        if item.index == #self.levelData  then
            return 
        end
        self:setItems(sender)
    end)

    -- UIBase:addTouchEventListenerWithType(Image_open_arrow,function()
    --     self:insertItem(item)
    --     if Image_open_arrow:isVisible() then
    --         Image_open_arrow:hide()
    --         Image_close_arrow:show() 
    --     else
    --         Image_open_arrow:show()
    --         Image_close_arrow:hide()
               
    --     end
    -- end)
    -- UIBase:addTouchEventListenerWithType(Image_close_arrow,function()
    --     self:removeItem()
    --     if Image_open_arrow:isVisible() then
    --         Image_open_arrow:hide()
    --         Image_close_arrow:show() 
    --     else
    --         Image_open_arrow:show()
    --         Image_close_arrow:hide()
               
    --     end
    -- end)
    local Text_chapter_name = g_seekWidgetByName(item,"Text_chapter_name")
    -- dump(data)
    Text_chapter_name:setString(string.format(g_getStrById(238) ,data[1].ChapterId ).."  "..data[1].s_Name)
    if data[1].ChapterId >self.data.ChapterId then
        Image_lock:show()
        Image_open_arrow:hide()
        Image_close_arrow:hide()
    end
    self.ListView_goods:addChild(item)
end

function UIHookDropShow:setItems(node)
    local items = self.ListView_goods:getChildren()
    for i,v in ipairs(items) do
        if v.chapter and v.chapter ~= #self.levelData then
            local Image_open_arrow = g_seekWidgetByName(v,"Image_open_arrow")
            local Image_close_arrow = g_seekWidgetByName(v,"Image_close_arrow")
            Image_open_arrow:show()
            Image_close_arrow:hide()
        end
        
    end
    local Image_close_arrow = g_seekWidgetByName(node,"Image_close_arrow")
    
    local Image_open_arrow = g_seekWidgetByName(node,"Image_open_arrow")
    
    print(self.insertIndex,node.index,"____________")
    if  self.insertIndex  ~= node.index then
            self.insertIndex   = node.index
            self:removeItem()
            self:insertItem(node)
            Image_open_arrow:hide()
            Image_close_arrow:show() 
            self.isShowItems = true
    else
        self.insertIndex   = node.index
        if self.isShowItems then
            self:removeItem() 
            Image_close_arrow:hide()
            Image_open_arrow:show()
        else
            self:insertItem(node)  
            Image_close_arrow:show()
            Image_open_arrow:hide() 
        end
        self.isShowItems = not self.isShowItems

    end

end

function UIHookDropShow:insertItem(node )
        self.inserData = node.data
        table.sort( self.inserData,function(a,b)
            return a.id >b.id
        end )
        self.index = node.index
        for i,v in ipairs(node.data) do
            local item = self.Panel_stanza:clone()
            item.data = v
            item.index = i
            item.isCanRemove = true
            self:updateInsertItem(item)
        end
        self.isOpen = false
end

function UIHookDropShow:removeItem(node)
    local removeItem = {}
    for i,v in ipairs(self.ListView_goods:getChildren()) do
        if v.isCanRemove then
            table.insert( removeItem, v)
        end
    end
    for i,v in ipairs(removeItem) do
        -- v:removeFromParent()
        self.ListView_goods:removeItem(self.index)

    end
    self.ListView_goods:refreshView()
    -- self.ListView_goods:sortAllChildren()
    
end

function UIHookDropShow:updateInsertItem(item)
    
    print(self.insertIndex,"_________")
    self.ListView_goods:insertCustomItem(item,self.insertIndex)
    local data = item.data.u_ShowClearReward
    local ListView_stanza = g_seekWidgetByName(item,"ListView_stanza")
    ListView_stanza:stopAllActions()
    local Text_stanza = g_seekWidgetByName(item,"Text_stanza")
    Text_stanza:setString(item.data.s_Name)
    self.ListView_goods:refreshView()
    g_createListViewItemWidth(ListView_stanza,ListView_stanza,1,data,self.Panel_item,handler(self,self.updateItem),#data,nil,nil,nil,nil)
end

function UIHookDropShow:updateItemNow( item )
    local item = item
    item:setOpacity(0)
    local data = item.data
    local Text_stanza = g_seekWidgetByName(item,"Text_stanza")
    Text_stanza:setString(data.s_Name)
    local ListView_stanza = g_seekWidgetByName(item,"ListView_stanza")
    local data = data.u_ShowDrop
    g_createListViewItemWidth(self,ListView_stanza,1,data,self.Panel_item,handler(self,self.updateItem),#data,nil,nil,nil,nil)
end

function UIHookDropShow:updateItem(item)
    local data ={}
    data.configid = item.data
    data.count = 0
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    g_seekWidgetByName(nitem,"Text_num"):hide()
    item:addChild(nitem)
    g_showItemTips(item,{configid = data.configid,netData = data})
end

return UIHookDropShow