local UITowerPurWin = class("UITowerPurWin",UIBase)

function UITowerPurWin:onInit()
    self.csbPath = "res/ccs/UITowerPurWin.csb"
    self:createNode()
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.Panel_win_effect)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))

    self.fight_des = self._args.fight_des
    self.leftName = self._args.leftName
    self.rightName = self._args.rightName
    self.fight_type = self._args._type
    self.battleData = self._args.battleData
    self.startype = self._args.startype or g_towerstartype
    self.award = self._args.award
    -- dump(self.startype)
    self.texts = {    }
    self.grayStar = {}
    self.lightStar = {}
    for i=1,3 do
        local text = g_seekWidgetByName(self._root,"Text_cond_"..i)
        local Image_star_light = g_seekWidgetByName(self._root,"Image_star_light_"..i)
        local Image_star_dark = g_seekWidgetByName(self._root,"Image_star_dark_"..i)

        table.insert( self.texts,text )
        table.insert( self.grayStar,Image_star_dark )
        table.insert( self.lightStar,Image_star_light )
    end
    -- 
    self.layer = self._args.layer or g_towerPurLayer
    self.data = g_tab("TAB_PurgatoryTower",self.layer)

    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    for i,v in ipairs(self.data.u_StarType) do
           
        local text = g_seekWidgetByName(self._root,"Text_cond_"..i)
        print(tolua.isnull(text),i,v)
        local grayStar = g_seekWidgetByName(self._root,"Image_star_dark_"..i)
        local lightStar = g_seekWidgetByName(self._root,"Image_star_light_"..i)
        local typeData = g_tab("TAB_PurgatoryTask",v)
        dump(typeData)
        if v == 1 then
            text:setString(typeData.s_Describe)
        else
            text:setString(string.format( typeData.s_Describe,typeData.Progress ))
        end
        if table.indexOf(self.startype,v) then
            lightStar:show()
            grayStar:hide()
        else
            lightStar:hide()
            grayStar:show()
        end

        
    end

    self:drawReward()

end

function UITowerPurWin:onExit( ... )
    g_towerPurLayer = nil
    g_towerstartype = nil
end

function UITowerPurWin:drawReward()
    local rewardData = self.award
    local layout = nil
    local num = 5
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.ListView_reward:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
    
        
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local Image_21 = g_seekWidgetByName(cell,"Image_21"):hide()
            if v.isFirst == 1 then
                Image_21:show()
            end
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_goods:getContentSize().height)
                self.ListView_reward:addChild(layout)
            end
            g_showItemTips(Panel_item,{configid = v.configid})
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItem(self,self.ListView_reward,5,self.award,self.Panel_goods,handler(self,self.updateItem),#self.award)
    end
end

function UITowerPurWin:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},needCallBack = false})
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    g_showItemTips(Panel_item,{configid = item.data.configid})
    Panel_item:addChild(nitem)
end

function UITowerPurWin:showFightData( ... )
    -- g_showTipsById(161)
    g_openDlgWithName("UIFightData",nil,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
end

return UITowerPurWin