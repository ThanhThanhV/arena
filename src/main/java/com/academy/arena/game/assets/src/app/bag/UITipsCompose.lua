local UITipsCompose = class("UITipsCompose",UIBase)

function UITipsCompose:onInit( )
    self.csbPath = "res/ccs/UITipsCompose.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.configid = self._args.configid
    dump(self.configid)

    self.itemData = g_tab("TAB_Item",self.configid)
    self.TextField_number = g_seekWidgetByName(self._root,"TextField_number")
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.Panel_item_0 = g_seekWidgetByName(self._root,"Panel_item_0")
    self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
    self.Button_compose = g_seekWidgetByName(self._root,"Button_compose",handler(self,self.sell))
    self.Button_reduce = g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.count = math.floor(ItemCache.getItemCount(self.configid)/self.itemData.u_ComposeID[2])
    self.index = self.count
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
    self:setNum()
    self:DrawUI()
end

function UITipsCompose:checkNum()
    self.num = self.TextField_number:getString()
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

function UITipsCompose:DrawUI()
    self.Text_item_name:setString(self.itemData.s_Name)
    local data = {}
    data.configid = self.configid
    data.count = ItemCache.getItemCount(self.configid)
    data.star = self.itemData.Star
    local nitem = G_ItemAll:icon({configid = self.configid,netData = data})
    g_seekWidgetByName(nitem,"Text_num"):hide()
    self.Panel_item_0:addChild(nitem)
    
end


function UITipsCompose:add()
    self.index = self.index + 1
    -- if self.index >=self.count then
    --     self.index = self.count
    -- end
    self.index = math.min( self.index,self.count )
    self:setNum()
end

function UITipsCompose:reduce()
    self.index = self.index - 1
    -- if self.index <= 1 then
    --     self.index = 1
    -- end
    self.index = math.max( self.index,1)
    self:setNum()
end
function UITipsCompose:setNum(  )
    self.Text_number:setString(self.index)
    g_disGray(self.Button_add)
    g_disGray(self.Button_reduce)
    if self.index >= self.count then
        g_gray(self.Button_add)
    elseif self.index <= 1 then
        g_gray(self.Button_reduce)

    end
end

function UITipsCompose:sell()
    local reader = item_pb.MSG_ITEM_COMPOSE_REQ()
    reader.item_id = self.configid
    reader.num = self.index
    reader.guidid = 0
    reader.guidid2 = 0
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_REQ,reader)
end

function UITipsCompose:onMessage(msgId,reader)
    
    if  msgId == msg_pb.MSGID_ITEM_COMPOSE_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    end
end

return UITipsCompose