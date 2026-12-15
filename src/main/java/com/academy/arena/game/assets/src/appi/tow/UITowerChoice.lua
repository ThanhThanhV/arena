local UITowerChoice = class("UITowerChoice",UIBase)

function UITowerChoice:onInit()
    self.csbPath = "res/ccs/UITowerChoice.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_3,"res/icon/UITowerChoice/ui_towerchoice_title.png",self)

    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

    self.ListView_Tran = g_seekWidgetByName(self._root,"ListView_Tran")

    self.Panel_Tran = g_seekWidgetByName(self._root,"Panel_Tran")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self:setList()
end

function UITowerChoice:setList( ... )
    self.ListView_Tran:removeAllItems()
    for i,v in ipairs(g_tabSrc("TAB_TowerChoice")) do
                        
        local Panel_join_item = ListCell:create(self.Panel_Tran, v, i, 5, handler(self,self.updateItem))
        self.ListView_Tran:pushBackCustomItem(Panel_join_item)
    end
    self.ListView_Tran.posY = self.ListView_Tran:getInnerContainer():getPositionY()+1
end

function UITowerChoice:updateItem(item)
    local data = item.data
    -- item:setName("Panel_Tran"..item.index)
    local Image_Tran = g_seekWidgetByName(item,"Image_Tran")
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Image_noopen = g_seekWidgetByName(item,"Image_noopen")
    local Text_openlv = g_seekWidgetByName(item,"Text_openlv")
    local Text_layer_num = g_seekWidgetByName(item,"Text_layer_num")
    local Image_title = g_seekWidgetByName(item,"Image_title")

    if data.id == 1 then
        Image_noopen:hide()
        Text_openlv:hide()
        self:remReddot(Image_Tran)
        if PlayerCache.reddotMainTower(1, {tid = 2}) then
            self:addReddot(self.__cname, Image_Tran, -10, -12, nil, 1, nil, nil, 'noinsert')
        end
        if Text_layer_num then
            Text_layer_num:setString(string.format(g_getStrById(360) ,g_player.tower_process ))
        end
        if Image_title then
            g_loadTextureByCode(Image_title,"res/icon/UITowerChoice/ui_towerchoice_title.png")
        end
    else
        self:remReddot(Image_Tran)
        if g_player.tower_process >= g_tab("TAB_GlobleValue",10147,"Value") then
            Image_noopen:hide()
            Text_openlv:hide()
            if TowerPurgatoryCache.reddotPurTower() then
                self:addReddot(self.__cname, Image_Tran, -10, -12, nil, 1, nil, nil, 'noinsert')
            end
        end      
        if Text_layer_num then
            Text_layer_num:setString(string.format(g_getStrById(360) ,TowerPurgatoryCache.curlayer+1))
        end 

        if Image_title then
            g_loadTextureByCode(Image_title,"res/icon/UITowerChoice/ui_towerchoice_title_2.png")
        end 
    end
    g_loadTextureByCode(Image_Tran,"res/icon/UITowerChoice/ui_towerchoice_"..data.IconShow..".png",self)
    Text_openlv:setString(data.s_Open)
    ListView_item:removeAllChildren()
    for i,v in ipairs(data.u_ItemShow) do
        local icon = self.Panel_item:clone()
        local nitem = G_ItemAll:icon({configid = v})
        icon:addChild(nitem)
        g_showItemTips(icon,{configid = v})
        icon:setScale(1)
        ListView_item:pushBackCustomItem(icon)
    end
    Image_Tran.data = data
    UIBase:addTouchEventListenerWithType(Image_Tran,handler(self,self.openTower))
end

function UITowerChoice:updateListView()
    for i,v in ipairs(self.ListView_Tran:getItems()) do
        self:updateItem(v)
    end
end

function UITowerChoice:openTower(sender)
    if sender.data.id == 2 and g_player.tower_process < g_tab("TAB_GlobleValue",10147,"Value") then
        return 
    end
    -- if FightCache.battleData[GameConst.FIGHT_TYPE_2000] and sender.data.s_OpenUI == "UITower" then
    --     if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2000) then
    --         return
    --     end
    --     g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2})
    --     return
    -- end
    -- if FightCache.battleData[GameConst.FIGHT_TYPE_2001] and sender.data.s_OpenUI == "UITowerPurgatory" then
    --     if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2001) then
    --         return
    --     end
    --     g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 2})
    --     return
    -- end
    -- if FightCache.battleData[GameConst.FIGHT_TYPE_2002] and sender.data.s_OpenUI == "UITowerPurgatory" then
    --     if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2002) then
    --         return
    --     end
    --     g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2002,line_type = 2})
    --     return
    -- end
    g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui,{uifrom = "UITowerChoice"})
    -- self:close()
end

function UITowerChoice:update( )
	if self.ListView_Tran then
		local innerSize = self.ListView_Tran:getInnerContainerSize()
        local listviewSize = self.ListView_Tran:getContentSize()
        local direct = self.ListView_Tran:getDirection()
        local posY = self.ListView_Tran:getInnerContainer():getPositionY()
        if posY ~= self.ListView_Tran.posY then
	        for i,item in ipairs(self.ListView_Tran:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.ListView_Tran.posY = self.ListView_Tran:getInnerContainer():getPositionY()
        end
    end
end

return UITowerChoice