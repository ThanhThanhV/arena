local UIEquipRuneSelect = class("UIEquipRuneSelect",UIBase)

function UIEquipRuneSelect:onInit()
    self.csbPath = "res/ccs/UIEquipRuneSelect.csb"
    self:createNode()
    self.data = self._args
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_6.png",self)
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getRune))
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Text_47 = g_seekWidgetByName(self._root,"Text_47")
    g_seekWidgetByName(self._root,"Text_get")
    self.Panel_item_rune = g_seekWidgetByName(self._root,"Panel_item_rune")
    g_seekWidgetByName(self.Panel_item_rune,"CheckBox_rune"):hide()
    self.runeData = {}
    for i,v in ipairs(table.clone(ItemCache.itemInfo)) do
        if g_tab("TAB_Item",v.configid,"ButtonType") == 4 and v.heroid == 0 and g_tab("TAB_Item",v.configid,"Quality") <= 4 then
            v.Quality = g_tab("TAB_Item",v.configid,"Quality")
            table.insert( self.runeData,v )
        end
    end
    table.sort( self.runeData, function (a,b)
		return g_sort_table_min(a,b,{"Quality","Star","id"})
    end )
    if #self.runeData == 0 then
        self.Image_no_list:show()
    end
    self.Text_47:setString("("..g_getStrById(105).. 0 .."/".."5"..")")
    self.selectItem = nil
    self.selectData =  {}
    self:DrawUI()
end

function UIEquipRuneSelect:DrawUI()
    g_createListViewItem(self,self.ListView_goods,5,self.runeData,self.Panel_item_rune,handler(self,self.updateItem),#self.runeData,nil,nil,nil,nil)
end

function UIEquipRuneSelect:updateItem(item)
    local _root = item
    local data = item.data
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
    end
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    _root.data = data
    g_seekWidgetByName(nitem,"Text_num"):hide()
    local Panel_item = g_seekWidgetByName(_root,"Panel_item"):setZOrder(2)
    local CheckBox_rune = g_seekWidgetByName(_root,"CheckBox_rune"):setZOrder(2)
    
    local Image_select_rune_bg = g_seekWidgetByName(_root,"Image_select_rune_bg"):setZOrder(2)
    Image_select_rune_bg.data = data
    -- dump(table.indexOf(self.data,data))
    for i,v in ipairs(self.data) do
       if v.id == data.id then
            CheckBox_rune:show()
            table.insert( self.selectData, item )
       end
       
    end
    Panel_item:addChild(nitem)
    UIBase:addTouchEventListenerWithType(Image_select_rune_bg,handler(self,self.touchItemFunc))

    UIBase:addTouchEventListenerWithType(_root,handler(self,self.showRuneTips))
     self.Text_47:setString("("..g_getStrById(105)..#self.selectData.."/".."5"..")")
end

function UIEquipRuneSelect:showRuneTips(sender)
    -- dump(sender.data)
    local itemData = g_tab("TAB_Item",sender.data.configid)
    local data  = {score = sender.data.score, configid = sender.data.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = sender.data.count,data = sender.data}

    g_openDlgWithName("UITipsRunes",nil,data)
end

function UIEquipRuneSelect:touchItemFunc(sender)
    -- if #self.selectData >= 5  then
    --     return 
    -- end
    if #self.selectData ~= 0 then
        for i,v in ipairs(self.selectData) do
            if sender.data.configid ~= v.data.configid  then
                g_showTipsById(363)
                return 
            end
        end
    end
    -- dump(self.selectData)
    local selectImage = g_seekWidgetByName(sender,"CheckBox_rune")
    if selectImage:isVisible() then
        g_seekWidgetByName(sender,"CheckBox_rune"):hide()
        for i,v in ipairs(self.selectData) do
           
            if v.data.id == sender.data.id then
                table.remove( self.selectData, i)
            end
        end
    else
        if #self.selectData >= 5  then
            g_showTipsById(272)
        else
            g_seekWidgetByName(sender,"CheckBox_rune"):show()

            table.insert( self.selectData, sender)
        end
        
    end
    self.Text_47:setString("("..g_getStrById(105)..#self.selectData.."/".."5"..")")
    self.selectItem = sender

end

function UIEquipRuneSelect:getRune()
    self:stopAllActions()
    -- if #self.selectData ~= 0  then
        local data = {}
        for i,v in ipairs(self.selectData) do
            table.insert( data,v.data )
        end
        -- dump(data)
        g_manager:find("UIEquip"):DrawRunes(data)
    -- end
    self:close()
end

return UIEquipRuneSelect