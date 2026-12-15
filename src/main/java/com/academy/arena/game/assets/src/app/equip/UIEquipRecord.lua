local UIEquipRecord = class("UIEquipRecord",UIBase)

function UIEquipRecord:onInit( )
    self.csbPath = "res/ccs/UIEquipRecord.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_23.png",self)
    self.ListView_equip_show = g_seekWidgetByName(self._root,"ListView_equip_show")
    self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip")
    self.Panel_equip_item = g_seekWidgetByName(self._root,"Panel_equip_item")

    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_LOG_REQ)
end
function UIEquipRecord:onMessage(msgId,reader)
    local recordData = {}
    if msgId == msg_pb.MSGID_ITEM_COMPOSE_LOG_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            for i,v in ipairs(reader.log) do
                
                local data = {}
                data.compose = {}
                for k,p in ipairs(v.compose) do
                    local d = {}
                    d.itemid = p.itemid
                    d.count = p.count

                    table.insert( data.compose,d )
                end
                data.cost = {}
                for k,p in ipairs(v.cost) do
                    if p.itemid == 8001 then
                        data.cost.itemid = p.itemid
                        data.cost.count = p.count
                    end
                end
                data.create_time = v.create_time

                table.insert(recordData,data)
            end
            if #recordData == 0 then
                self.Image_no_list:show()
            end
            self:drawUI(recordData)
        end
    end    
end

function UIEquipRecord:drawUI(data)
    table.sort( data,function(a,b)
        return a.create_time >b.create_time
    end )
    g_createListViewItem(self,self.ListView_equip_show,1,data,self.Panel_equip,handler(self,self.updateItem),#data,nil,nil,nil,nil)
end

function UIEquipRecord:updateItem(item)
    local data = item.data
    local Text_times = g_seekWidgetByName(item,"Text_times")
    local Text_cost_des = g_seekWidgetByName(item,"Text_cost_des")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_cost_icon = g_seekWidgetByName(item,"Image_cost_icon")
    local ListView_composite = g_seekWidgetByName(item,"ListView_composite")
    local Text_composite_des = g_seekWidgetByName(item,"Text_composite_des")
    Text_cost_num:setString(g_getBigNumString(data.cost.count))
    g_loadTextureByCode(Image_cost_icon,"res/icon/Item/item_".. data.cost.itemid ..".png",self)
    Text_times:setString(os.date("%Y-%m-%d %H:%M %S", data.create_time))
    local composeData = data.compose
    g_createListViewItemWidth(item,ListView_composite,1,data.compose,self.Panel_equip_item,handler(self,self.updateEquip),#composeData,nil,nil,nil,nil)
end

function UIEquipRecord:updateEquip(item)
    local data = {}
    data.configid = item.data.itemid
    data.count = item.data.count
    data.star = g_tab("TAB_Item",item.data.itemid,"Star")
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    item:addChild(nitem)

    UIBase:addTouchEventListenerWithType(item,handler(self,self.touchItem))
end

function UIEquipRecord:touchItem(sender)
    local itemData = g_tab("TAB_Item",sender.data.itemid)
    dump(itemData)
    local data  = {score = g_getEquipScore(sender.data.itemid), configid = sender.data.itemid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,data = sender.data}

    g_openDlgWithName("UITipsEquip",nil,data)
end

return UIEquipRecord