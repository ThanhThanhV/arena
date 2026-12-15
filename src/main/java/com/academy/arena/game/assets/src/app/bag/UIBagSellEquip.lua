local UIBagSellEquip = class("UIBagSellEquip",UIBase)

function UIBagSellEquip:onInit()
    self.csbPath = "res/ccs/UIBagSellEquip.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.btnStars = {}
    self.star = {1}
    for i=1,5 do
        local star = g_seekWidgetByName(self._root,"CheckBox_star"..i)
        star.index = i
        star:addEventListenerCheckBox(handler(self,self.selectStar))
        table.insert( self.btnStars,star )
    end
    self.nodes.CheckBox_star6:hide()

    self.btnQuality = {}
    self.quality = {0}
    for i=1,6 do
        local quality = g_seekWidgetByName(self._root,"CheckBox_quality"..(i-1))
        quality.index = i
        quality:addEventListenerCheckBox(handler(self,self.selectQuality))
        table.insert( self.btnQuality,quality )
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_5.png",self)
    self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
    self.Button_sell = g_seekWidgetByName(self._root,"Button_sell",handler(self,self.oneKeySell))
    self.CheckBox_allsell = g_seekWidgetByName(self._root,"CheckBox_allsell",handler(self,self.allSell))
    self.isAllSell = false
end

function UIBagSellEquip:selectStar(sender)
    if not table.indexOf(self.star,sender.index) then
        table.insert( self.star,sender.index )
    else
        for i,v in ipairs(self.star) do
            if v == sender.index then
                table.removebyvalue( self.star,v )
                break
            end
        end
    end
    
end

function UIBagSellEquip:selectQuality(sender)
    if not table.indexOf(self.quality,sender.index-1) then
        dump(sender.index-1)
        table.insert( self.quality,sender.index-1 )
        dump(self.quality)
    else
        for i,v in ipairs(self.quality) do
            if v == sender.index-1 then
                table.removebyvalue( self.quality,v )
                break
            end
        end
    end

end


function UIBagSellEquip:getItemId(configid)
    for i,v in ipairs(ItemCache.itemInfo) do
        if v.configid == configid then
            return v.id
        end
    end
end

function UIBagSellEquip:oneKeySell()
    local equip = {}
    local gold = 0
    dump(self.quality)
    dump(self.star)
    for i,v in ipairs(ItemCache.itemInfo) do
        local item = g_tab("TAB_Item",v.configid)
        if   item.ButtonType == 1 and table.indexOf(self.quality,item.Quality) then
            if table.indexOf(self.star,item.Star) then
                table.insert( equip,v.id )
            end
        end
    end
    -- for i,v in ipairs(g_tabSrc("TAB_Item")) do
    --     if table.indexOf(self.quality,v.Quality) and v.ButtonType == 1  then
    --         if table.indexOf(self.star,v.Star) then
    --             if self:getItemId(v.id) then
    --                 table.insert( equip,self:getItemId(v.id) )
    --             end
    --         end
    --     end
    -- end
    if #equip == 0 then
        g_showTipsById(747)
        return 
    end
    dump(equip)
    for i,v in ipairs(equip) do
        gold = gold + g_tab("TAB_Item",ItemCache.getItemInfo(v).configid,"SellPrice")*ItemCache.getItemInfo(v).count
    end
    g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(1627),8001, g_getBigNumString(gold)),function ()
        local reader = item_pb.MSG_ITEM_SELL_REQ()
        for i,v in ipairs(equip) do
            reader.item_id:append(v)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SELL_REQ,reader)
    end,nil,1)
    
end

function UIBagSellEquip:allSell()
    self.isAllSell = not self.isAllSell
    if self.isAllSell then
        self.quality = {0,1,2,3,4,5}
        self.star = {1,2,3,4,5,6}
        for i,v in ipairs(self.btnStars) do
            v:setSelected(true)
        end
        for i,v in ipairs(self.btnQuality) do
            v:setSelected(true)
        end
    else
        self.quality = {}
        self.star = {}
        for i,v in ipairs(self.btnStars) do
            v:setSelected(false)
        end
        for i,v in ipairs(self.btnQuality) do
            v:setSelected(false)
        end
    end
end

function UIBagSellEquip:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_SELL_RESP  then
        if reader.returncode then
            self:close()
        end
    end 
end
return UIBagSellEquip