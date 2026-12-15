local UIBagSellGod = class("UIBagSellGod",UIBase)

function UIBagSellGod:onInit(  )
    self.csbPath = "res/ccs/UIBagSellGod.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.btnStars = {}
    self.star = {1}
    for i=1,5 do
        local star = g_seekWidgetByName(self._root,"CheckBox_star"..i,handler(self,self.selectStar))
        star.index = i
        if i == 5 then
            star:hide()
            break
        end
        table.insert( self.btnStars,star )
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_5.png",self)
    self.btnQuality = {}
    self.quality = {1}
    for i=1,3 do
        local quality = g_seekWidgetByName(self._root,"CheckBox_quality"..i,handler(self,self.selectQuality))
        quality.index = i
        local Text_quality = g_seekWidgetByName(quality,"Text_quality"..i)
        Text_quality:setString(g_getStrById(2772 + i))
        table.insert( self.btnQuality,quality )
    end

    dump(self.data)

    -- if self._args == 1 then
    --     for i,v in ipairs(self.btnQuality) do
    --         v:hide()
    --     end
    -- end

    self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
    self.Button_sell = g_seekWidgetByName(self._root,"Button_sell",handler(self,self.oneKeySell))
end

function UIBagSellGod:selectStar( sender )
    if not table.indexOf(self.star,sender.index) then
        table.insert( self.star,sender.index )
    else
        for i,v in ipairs(self.star) do
            if v == sender.index then
                table.remove( self.star,i )
            end
        end
    end
    dump(self.star)
end

function UIBagSellGod:selectQuality( sender )
    if not table.indexOf(self.quality,sender.index) then
        table.insert( self.quality,sender.index )
    else
        for i,v in ipairs(self.quality) do
            if v == sender.index then
                table.remove( self.quality,i )
            end
        end
    end
    dump(self.quality)
end

function UIBagSellGod:oneKeySell()
    print("ppp")
    local gold = 0
    self.treasure = {}
    for i,v in ipairs(ItemCache.itemInfo) do
        local item = g_tab("TAB_Item",v.configid)
        local tres = g_tab("TAB_Treasure",v.configid)
        if v.heroid == 0 and item.ButtonType == 6 and table.indexOf(self.star,tres.Star) and table.indexOf(self.quality,tres.Grade) then
            table.insert(self.treasure,v)
        end
    end
    dump(#self.treasure)
    if #self.treasure == 0   then
        g_showTipsById(747)
        return 
    end
    for i,v in ipairs(self.treasure) do
        gold = gold + g_tab("TAB_Item",v.configid,"SellPrice") * v.count
    end
    g_openDlgWithName("UITreasureSell"):setData(function ()
        local reader = treasure_pb.MSG_TREASURE_SELL_REQ()
        for i,v in ipairs(self.treasure) do
            reader.itemid:append(v.id)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SELL_REQ,reader)
    end,self.treasure)
end

function UIBagSellGod:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TREASURE_SELL_RESP and reader.returncode == 0  then
        g_award(reader)
        self:close()
    end 
end


return UIBagSellGod
