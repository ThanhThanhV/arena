local UIEquipRuneList = class("UIEquipRuneList",UIBase)

function UIEquipRuneList:onInit()
	self.csbPath = "res/ccs/UIEquipRuneList.csb"
	self:createNode()
    dump(self._args.selectPage)
    g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_6.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_get",handler(self,self.getRune))
	self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
	self.Panel_item_rune = g_seekWidgetByName(self._root,"Panel_item_rune")
    self.selectPage = 0
    self:DrawUI()
    
end

function UIEquipRuneList:DrawUI()
	self.runeData = {}
    for i,v in ipairs(table.clone(ItemCache.itemInfo)) do
        if g_tab("TAB_Item",v.configid,"ButtonType") == 4 and g_tab("TAB_Item",v.configid,"Quality") == 5 then
            v.Quality = g_tab("TAB_Item",v.configid,"Quality")
            table.insert( self.runeData,v )
        end
    end
    table.sort( self.runeData,function(a,b)
        return g_sort_table_max(a,b,{"Quality","refinelv","score"})
    end )

	g_createListViewItem(self,self.ListView_goods,5,self.runeData,self.Panel_item_rune,handler(self,self.updateItem),#self.runeData,nil,nil,nil,nil)

  
end

function UIEquipRuneList:updateItem(item)
	if not item or not item.data then
		return
	end
	if not item.allDatas then
		return
    end
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
    g_seekWidgetByName(nitem,"Text_num"):hide()
    local Panel_item = g_seekWidgetByName(item,"Panel_item"):setZOrder(2)
    local CheckBox_rune = g_seekWidgetByName(item,"CheckBox_rune"):setZOrder(2)
    local Image_select_rune_bg = g_seekWidgetByName(item,"Image_select_rune_bg",handler(self,self.touchItemFunc)):setZOrder(2)
    Image_select_rune_bg.data = item.data
    Image_select_rune_bg.state = false
    Panel_item:addChild(nitem)
    g_seekWidgetByName(Image_select_rune_bg,"CheckBox_rune"):hide()

    if self._args.selectPage and self._args.selectPage.id == item.data.id then
        g_seekWidgetByName(Image_select_rune_bg,"CheckBox_rune"):show()
        self.selectRune = item
    end
    Panel_item.data = item.data
    UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.showRuneTips))

end

function UIEquipRuneList:touchItemFunc(sender)
    if self.selectRune then
        g_seekWidgetByName(sender,"CheckBox_rune"):hide()
        if self.selectRune.data.id == sender.data.id then
            self.selectRune = nil
            return
        else
            g_seekWidgetByName(self.selectRune,"CheckBox_rune"):hide()
        end
    end
    

	local Image = g_seekWidgetByName(sender,"CheckBox_rune")
	if Image:isVisible() then
		g_seekWidgetByName(sender,"CheckBox_rune"):hide()
        self.selectRune = nil
	else
		g_seekWidgetByName(sender,"CheckBox_rune"):show()
        self.selectRune = sender
	end
end

function UIEquipRuneList:showRuneTips(sender)
    -- dump(sender.data)
    local itemData = g_tab("TAB_Item",sender.data.configid)
    local data  = {score = sender.data.score, configid = sender.data.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = sender.data.count,data = sender.data, showownner = true}
    g_openDlgWithName("UITipsRunes",nil,data)
    
end

function UIEquipRuneList:getRune()
    self:stopAllActions()
    if self.selectRune then
        g_manager:find("UIEquipRune"):DrawRunes(self.selectRune.data)
    else
        g_manager:find("UIEquipRune"):DrawRunes()    
    end
    self:close()
end

return UIEquipRuneList