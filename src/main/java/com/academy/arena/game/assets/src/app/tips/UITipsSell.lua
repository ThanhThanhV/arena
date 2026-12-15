local UITipsSell = class("UITipsSell",UIBase)

function UITipsSell:onInit()
    self.csbPath = "res/ccs/UITipsSell.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.configid = self._args[1]
    self._type = self._args[3]
    dump(self._args)
    self.data = g_tab("TAB_Item",self.configid)
    self.count = ItemCache.getItemInfo(self._args[2].data.id).count
    
    self.index = self.count

    self.Panel_item_0 = g_seekWidgetByName(self._root,"Panel_item_0")
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    if self._type then
        -- g_seekWidgetByName(self._root,"Image_expends"):hide()
        g_seekWidgetByName(self._root,"Text_resolve"):setString(g_getStrById(95))
    end
    self.Button_reduce = g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.max))
    self.TextField_number = g_seekWidgetByName(self._root,"TextField_number")
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.Image_expends_icon = g_seekWidgetByName(self._root,"Image_expends_icon")
    self.Text_expends_num = g_seekWidgetByName(self._root,"Text_expends_num")
    if self._type then
        -- g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_"..self.itemData.u_Decompose[1][1]..".png")
        -- self.Text_expends_num:setString(self.itemData.u_Decompose[1][2]*sel)
        -- g_seekWidgetByName(self._root,"Image_expends"):hide()
        g_seekWidgetByName(self._root,"Text_resolve"):setString(g_getStrById(95))
    end
    self.Button_resolve = g_seekWidgetByName(self._root,"Button_resolve",handler(self,self.sell))
    g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_8001.png",self)
    self.TextField_number:addEventListener(function(sender, eventType)
        print(eventType)
        local event = {}
        if eventType == 0 then
            self.Text_number:hide()
        elseif eventType == 1 then
            self.Text_number:show()
            self:checkNum()
        end
    end)
    self:DrawUI()
    self:setNum()
end

function UITipsSell:checkNum()
    self.num = self.TextField_number:getString()
    dump(self.num)
    if tonumber(self.num) and tonumber(self.num) == 0   then
        self.num = 1
    end
    if tonumber(self.num) then
        self.num = tonumber(self.num)
        if self.num >self.count then
            -- g_showTipsById(1101)
            self.num = self.count
        end
    else
        g_showTipsById(904)
        self.num = 1   
    end
    self.TextField_number:setString("")
    self.index = self.num
    self.Text_number:setString(self.num)
    self:setNum()
end

function UITipsSell:DrawUI()
    self.Text_equip_name:setString(self.data.s_Name)
    local data = {}
    data.configid = self.configid
    data.count = self.count
    if self.data.ButtonType == 1 then
        data.star = self.data.Star
    end
    local nitem = G_ItemAll:icon({configid = self.configid,netData = data})
    if  g_seekWidgetByName(nitem,"Text_num") then
        g_seekWidgetByName(nitem,"Text_num"):hide()
    end
    self.Panel_item_0:addChild(nitem)
end

function UITipsSell:add()
    self.index = self.index + 1
    if self.index >=self.count then
        self.index = self.count
    end
    self:setNum()
end

function UITipsSell:reduce()
    self.index = self.index - 1
    if self.index <= 1 then
        self.index = 1
    end
    self:setNum()
end

function UITipsSell:max(  )
    self.index = self.count
    self:setNum()
end

function UITipsSell:setNum(  )
    self.Text_number:setString(self.index)
    if self.data.ButtonType == 6 then
        local item =  g_tab("TAB_Treasure",self.configid)
        g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_"..item.u_Sell[1][1]..".png",self)
        self.Text_expends_num:setString(item.u_Sell[1][2]*self.index)
    else
        self.Text_expends_num:setString(self.index*self.data.SellPrice)

        if self._type then
            g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_"..self.data.u_Decompose[1][1]..".png",self)
            self.Text_expends_num:setString(self.data.u_Decompose[1][2]*self.index)
            -- g_seekWidgetByName(self._root,"Image_expends"):hide()
        end
    end
    
    g_disGray(self.Button_reduce)
    g_disGray(self.Button_add)  
    if self.index  <= 1  then
        g_gray(self.Button_reduce)
    elseif self.index >= self.count then
        g_gray(self.Button_add)    
    end
end

function UITipsSell:sell()
    -- if self.index == 0 then
        
    -- end
    if self.data.ButtonType == 6 then
        local reader = treasure_pb.MSG_TREASURE_SELL_REQ()
        reader.itemid:append(self._args[2].data.id)
        NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SELL_REQ,reader)
    else
        if self._type then
            local func = function()
                -- g_showFloatText(161)
                local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
                reader.itemid = self._args[2].data.id
                reader.count = self.index
                NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader)
            end
            -- g_openDlgWithName("UISureAgain",nil,{_type = 1}):setData(string.format(g_getStrById(813),self.itemData.u_Decompose[1][1], self.itemData.u_Decompose[1][2] ),function ()
            --    if self.itemData.Quality >=4 then
            --         g_openDlgWithName("UISureAgain"):setData(g_getStrById(1655),function ()
                        func()    
            --         end,nil,1)    
            --     else
            --         func()    
            --    end
            -- end,nil,1)
        else
            local reader = item_pb.MSG_ITEM_SINGLE_SELL_REQ()
            reader.itemid = self._args[2].data.id
            reader.num = self.index
            NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SINGLE_SELL_REQ,reader)    
        end
    end
    
   
end

function UITipsSell:onMessage(msgId,reader)
    
    if  msgId == msg_pb.MSGID_ITEM_SINGLE_SELL_RESP  then
		if reader.returncode == 0 then
            g_openDlgWithName("UIReward",DlgManager._border,{{configid = 8001 ,count = self.index*self.data.SellPrice }})
            self:close()
		end
    elseif msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end
    elseif msgId == msg_pb.MSGID_TREASURE_SELL_RESP then  
        printLog(reader)

        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end  
    end
end


return UITipsSell