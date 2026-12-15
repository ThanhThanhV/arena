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

    display.loadImage(g_getdecode('res/images/UITowerPurgatory/towerpurgatory_bg_1.png'))
    display.loadImage(g_getdecode('res/images/UITower/tower_bg_1.png'))
end

function UITowerChoice:setList( ... )
    self.ListView_Tran:removeAllItems()
    for i,v in ipairs(g_tabSrc("TAB_TowerChoice")) do
                        
        local Panel_join_item = ListCell:create(self.Panel_Tran, v, i, 5, handler(self,self.updateItem))
        self.ListView_Tran:pushBackCustomItem(Panel_join_item)
    end
    self.ListView_Tran.posY = self.ListView_Tran:getInnerContainer():getPositionY()+1

    if g_player.lv >= g_tab("TAB_GlobleValue",10356,"Value") then
        local item =  self.nodes.Panel_Race:clone()
        self.ListView_Tran:pushBackCustomItem(item)
        self.races = {}
        for i=1 ,5 do
            local race = g_seekWidgetByName(item,"Image_race_"..i,handler(self,self.openRaceTower))
            race.index = i
            table.insert(self.races,race)
        end    
        self:getWeek()
        self:drawRace()
    end    
end

function UITowerChoice:drawRace( ... )
    for i,v in ipairs(g_tabSrc("TAB_RaceTowerOpen")) do
        local item = self.races[i]
        local Text_time = g_seekWidgetByName(item,"Text_time")
        local Text_lv = g_seekWidgetByName(item,"Text_lv")
        local data = RaceTowerCache.getRaceInfo(v.Race)
        if data then
            Text_lv:setString(string.format(g_getStrById(360),data.current_layer) )
        else
            Text_lv:setString(string.format(g_getStrById(360),0) )
        end    
        if not item.Text_time_x then
           local Text_time_x, calWidth = g_createRichLabelByCopy(Text_time,g_getStrById(3947+i))
           item.Text_time_x = Text_time_x
           local width = math.min(Text_time:getContentSize().width,calWidth)
            Text_time_x:setContentSize(width,0)
            Text_time_x:ignoreContentAdaptWithSize(false)
            Text_time_x:formatText()
        end    
        item.data = v
        if table.indexOf(v.u_Open,self.week) and g_player.lv >= v.OpenLv then
            item:getVirtualRenderer():setState(0) 
            item.open = true
        else
           item:getVirtualRenderer():setState(1)  
           item.open = false   
        end    
        self:addSingleReddot(item,-10,-15,function ()
           return RaceTowerCache.getRoddetByIndex(i)
        end)
    end
end

function UITowerChoice:openRaceTower(sender)
    if not sender.open then
        return
    end
    self.fightGround = {
        GameConst.FIGHT_TYPE_2011,
        GameConst.FIGHT_TYPE_2012,
        GameConst.FIGHT_TYPE_2013,
        GameConst.FIGHT_TYPE_2014,
        GameConst.FIGHT_TYPE_2015
    }
    self.lineupid = {
        24,25,26,27,28
    }
    if FightCache.battleData[self.fightGround[sender.data.Race - 1]] then
        if g_manager:findMore("UILine",self.fightGround[sender.data.Race - 1]) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = self.fightGround[sender.data.Race - 1],line_type = self.lineupid[sender.data.Race - 1],race = sender.data.Race})
        return
    end    
    g_openDlgWithName("UITowerRace",DlgManager._ui,{data = sender.data})
end

function UITowerChoice:getWeek( ... )
    self.week = os.date("%w",g_server_time)
    -- if tonumber(self.week) == 0 then
    --     self.week = 7
    -- end    
    print(self.week,"self.week")
    self.week = tonumber(self.week)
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
        if i<= 2 then
            self:updateItem(v)
        end    
    end
end

function UITowerChoice:openTower(sender)
    if sender.data.id == 2 and g_player.tower_process < g_tab("TAB_GlobleValue",10147,"Value") then
        return g_openTips(sender.data.s_Des)
    end
    if FightCache.battleData[GameConst.FIGHT_TYPE_2000] and sender.data.s_OpenUI == "UITower" then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2000) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2})
        self:close()
        return
    end
    if FightCache.battleData[GameConst.FIGHT_TYPE_2001] and sender.data.s_OpenUI == "UITowerPurgatory" then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2001) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 1})
        self:close()
        return
    end
    if FightCache.battleData[GameConst.FIGHT_TYPE_2002] and sender.data.s_OpenUI == "UITowerPurgatory" then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2002) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2002,line_type = 1})
        self:close()
        return
    end
    g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui,{uifrom = "UITowerChoice"})
    
end

function UITowerChoice:onMessage(msgid,reader )
    if msgid == msg_pb.MSGID_RACETOWER_INFO_RESP and reader.returncode == 0 then
        self:drawRace()
    end    
end

function UITowerChoice:update( )
    -- if self.ListView_Tran then
    --  local innerSize = self.ListView_Tran:getInnerContainerSize()
 --        local listviewSize = self.ListView_Tran:getContentSize()
 --        local direct = self.ListView_Tran:getDirection()
 --        local posY = self.ListView_Tran:getInnerContainer():getPositionY()
 --        if posY ~= self.ListView_Tran.posY then
    --         for i,item in ipairs(self.ListView_Tran:getItems()) do
    --             local itemSize = item:getContentSize()
    --             local itemPosY = item:getPositionY()
    --             -- aa = bb +cc 
    --             if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
    --                 item:reload()
    --             else
    --                 item:unload()
    --             end
    --         end
    --         self.ListView_Tran.posY = self.ListView_Tran:getInnerContainer():getPositionY()
 --        end
 --    end
end

return UITowerChoice