local UITowerPurStar = class("UITowerPurStar",UIBase)

function UITowerPurStar:onInit()
    self.csbPath = "res/ccs/UITowerPurStar.csb"
    self:createNode()

    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_floor = g_seekWidgetByName(self._root,"Panel_floor"):hide()
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
    self.Text_king = g_seekWidgetByName(self._root,"Text_king")
    self.btns = {
        g_seekWidgetByName(self._root,"Button_one_star",handler(self,self.changeType)),
        g_seekWidgetByName(self._root,"Button_two_star",handler(self,self.changeType))
    }
    
    for i,v in ipairs(self.btns) do
        v.index = i
    end
    self.texts = {
        g_seekWidgetByName(self._root,"Text_one_star"),g_seekWidgetByName(self._root,"Text_two_star")
    }
    self.selectPage = 1
    self.isFrist = true
    self:changeType({index = self.selectPage} )

end
function UITowerPurStar:numArrSort(list)
    table.sort(list)
    local index = 1
    while list[index+1] do
        if list[index] == list[index+1] then
            table.remove(list,index+1)
        else
            index = index + 1
        end
    end
   
    return list
end
function UITowerPurStar:changeType(sender)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index

    local data = {}
    if sender.index == 1 then
        data = self:numArrSort(TowerPurgatoryCache.star1)
    else
        data = self:numArrSort(TowerPurgatoryCache.star2)
    end

    self.ListView_list:stopAllActions()
    self.ListView_list:removeAllItems()
    -- self.Text_king:hide()
    if #data ~= 0 then
        self.nodes.Image_no_list:hide()
    else
        self.nodes.Image_no_list:show()
        self.Text_king:setString(string.format(g_getStrById(1933),self.selectPage))    
    end
    g_createListViewItem(self.ListView_list,self.ListView_list,2,data,self.Panel_floor,handler(self,self.updateItem),#data)
    self:updateBtnsState()
end

function UITowerPurStar:updateItem(item)
    local data = item.data
    item:show()
    local Text_one_floor = g_seekWidgetByName(item,"Text_one_floor")
    Text_one_floor:setString(string.format( g_getStrById(360),data ))
    local Button_one_floor = g_seekWidgetByName(item,"Button_one_floor",handler(self,self.openTower))
    Button_one_floor.data = data
end

function UITowerPurStar:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOWER_PURGATORY_STAR_RESP then
        self.isFrist = true
        self:changeType({index = self.selectPage})
    end    
end

function UITowerPurStar:openTower(sender)
    -- g_manager:find("UITowerPurgatory"):jumpTo(sender.data)
    -- self:close()
    g_openDlgWithName("UITowerPurMass",DlgManager._ui,{data = g_tab("TAB_PurgatoryTower",sender.data)})
end

function UITowerPurStar:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if self.selectPage == v.index then
            v:setBright(false)
            self.texts[v.index]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            self.texts[v.index]:setColor(cc.c3b(242,226,176 ))
        end
    end
end
return UITowerPurStar