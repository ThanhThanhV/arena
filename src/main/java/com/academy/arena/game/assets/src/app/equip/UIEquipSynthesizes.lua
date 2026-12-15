local UIEquipSynthesizes = class("UIEquipSynthesizes",UIBase)

function UIEquipSynthesizes:onInit()
    self.csbPath = "res/ccs/UIEquipSynthesizes.csb"
    self:createNode()
    self.type = self._args[1]
    self.data = self._args[2]
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_4.png",self)
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))

    self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
    self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip")

    self.Panel_equip_item = g_seekWidgetByName(self._root,"Panel_equip_item")
    -- local reader = item_pb.MSG_ITEM_AUTO_COMPOSE_PRE_REQ()
    -- reader.itemtype = self.type
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_AUTO_COMPOSE_PRE_REQ,reader)
    self:drawUI()
end

function UIEquipSynthesizes:onMessage(msgId,reader)
    -- if msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_PRE_RESP then
    --     if reader.returncode == 0 then
    --         local data = {}
    --         for i,v in ipairs(reader.cost) do
    --             data.cost = {}
    --             data.cost.count = v.count
    --             data.cost.itemid = v.itemid
    --         end
    --         data.item = {}
    --         for i,v in ipairs(reader.item) do
    --             local itemdata = {}
    --             itemdata.count = v.count
    --             itemdata.itemid = v.itemid
    --             table.insert( data.item, itemdata )
    --         end
            
    --         self:drawUI(data)
    --     end
    -- else
    if msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_RESP then  
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(self.data.item) do
                data[i] = {}
                data[i].configid = v.itemid
                data[i].count = v.count
            end
            g_openDlgWithName("UIReward",nil,data)
            g_manager:find("UIEquip"):setEquipPanel()
            self:close()
        end 
    end    
end

function UIEquipSynthesizes:sure()
    if not self.data then
        return 
    end

    if ItemCache.getItemCount(8001) < self.data.cost.count  then
        g_showItemNotEnough(8001)
    end

    local reader = item_pb.MSG_ITEM_AUTO_COMPOSE_REQ()
    reader.itemtype = self.type
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_AUTO_COMPOSE_REQ,reader)
end


function UIEquipSynthesizes:drawUI()
    local data = self.data
    if not data.item or not data.cost then
        print("++++++")
        return 
    end
    self.data = data
    local str = string.format(g_getStrById(350),8001,g_getBigNumString(data.costcoin))
    local Text_chat_info_content , calWidth= g_createRichLabelByCopy(self.Text_tips, str)
    local width = math.min(self.Text_tips:getContentSize().width,calWidth + 20)
    Text_chat_info_content:setContentSize(width,0)
	Text_chat_info_content:ignoreContentAdaptWithSize(false)
    Text_chat_info_content:formatText()
    self.ListView_equip:removeAllItems()
    g_createListViewItem(self,self.ListView_equip,5,data.item,self.Panel_equip_item,handler(self,self.updateEquip),#data.item,nil,nil,nil,nil)
    -- dump(self.ListView_equip:getContentSize())
    -- dump(self.ListView_equip:getInnerContainer():getContentSize())

end

function UIEquipSynthesizes:updateEquip(item)
    local data = {}
    data.configid = item.data.itemid
    data.count = item.data.count
    data.star = g_tab("TAB_Item",item.data.itemid,"Star")
    local Panel_equip = g_seekWidgetByName(item,"Panel_equip")
    Panel_equip:removeAllChildren()
    local Text_equip_name = g_seekWidgetByName(item,"Text_equip_name")
    Text_equip_name:setString(g_tab("TAB_Item",item.data.itemid,"s_Name"))
    Text_equip_name:setColor(g_getColor(g_tab("TAB_Item",item.data.itemid,"Quality")+1))
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    UIBase:addTouchEventListenerWithType(item,function()
        local itemData = g_tab("TAB_Item",data.configid)
        local data  = {score = 0, configid = data.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,data = data}
    
        g_openDlgWithName("UITipsEquip",nil,data)
    end)
    Panel_equip:addChild(nitem)
end

return UIEquipSynthesizes