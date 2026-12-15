local UIMartialArtsBuy = class("UIMartialArtsBuy",UIBase)

function UIMartialArtsBuy:onInit()
    self.csbPath = "res/ccs/UIMartialArtsBuy.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.maxNum = ZoneCache.count
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_111.png",self)
    self.Button_reduce = g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self:addTouchEventListenerWithType(self.nodes.Text_vip_activated,handler(self,self.activate))
    self.buyNum = 1
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))
    self.Button_min = g_seekWidgetByName(self._root,"Button_min",handler(self,self.min))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.max))
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.TextField_number = g_seekWidgetByName(self._root,"TextField_number")
    self.Image_title = g_seekWidgetByName(self._root,"Image_title")
    self.Text_buy_des = g_seekWidgetByName(self._root,"Text_buy_des")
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
    if self._args.from == "UIChaosMain" then
        g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_"..111 ..".png",self)
        self.nodes.Text_des:setString(string.format(g_getStrById(1290),g_getVipData(10071,4).u_Configure[1],g_getVipData(10072,4).u_Configure[1]))
        if RechargeCache.chaosVip then
            self.nodes.Text_vip_activated:hide()
            self.nodes.Text_activate:show()
        else
            self.nodes.Text_vip_activated:show()
            self.nodes.Text_activate:hide()
        end
    elseif self._args.from == "UIActivityExchange" then
        dump("UIActivityExchange")
        g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_"..194 ..".png",self)
        self.nodes.Text_des:hide()
        self.nodes.Text_vip_activated:hide()
        self.nodes.Text_activate:hide()
        self.Text_buy_des:setString(g_getStrById(3713))
    else
        g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_"..110 ..".png",self)
        self.nodes.Text_des:setString(g_getStrById(1153))
        self.nodes.Text_vip_activated:hide()
            self.nodes.Text_activate:hide()
    end
    self:updateBtns()
end

function UIMartialArtsBuy:activate( ... )
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
    self:close()
end

function UIMartialArtsBuy:setNum()
    print(self.buyNum)
    if self.maxNum == 0 then
        self.buyNum = 0
    end
    -- self.Text_coin_num:setString(g_getBigNumString(g_player.diamond).."/"..self.buyNum*20)
    self.Text_number:setString(self.buyNum)
end
function UIMartialArtsBuy:checkNum()
    self.num = self.TextField_number:getString()

    
    local strlen = string.len(self.num)
    for i=1,strlen do
        local _b = string.byte(self.num, i)
        if _b < 48 or _b > 58 then
            g_showListTips(904)
            self.num = 1
            self.TextField_number:setString("")
            self:setNum()
            return 
        end
    end
    if g_isHaveSpecialCharacters(self.num) then
        return 
    end
    if tonumber(self.num) and tonumber(self.num) == 0 then
        self.num = 1
        g_showTipsById(1100)
    end
    if tonumber(self.num) then
        self.num = tonumber(self.num)
        if self.num >self.maxNum then
            self.num = self.maxNum
            if self._args.from == "UIActivityExchange" then
                g_showTipsById(3712)
            else
                g_showTipsById(2097)
            end
            
        end
    else
        self.num = 0    
    end
    if self._args.from == "UIActivityExchange" then
        if tonumber(self.num) > self._args.maxcount then
            self.num = self._args.maxcount
        end
    end
    self.num = math.min(g_player.chaos_free_count, self.num)
    self.TextField_number:setString("")
    self.buyNum = self.num
    self.Text_number:setString(self.num)
    self:updateBtns()
end
function UIMartialArtsBuy:reduce(  )
    self.buyNum = self.buyNum - 1
    self.buyNum = math.max(1,self.buyNum)
    self:updateBtns()
end
function UIMartialArtsBuy:add(  )
    self.buyNum = self.buyNum + 1
    if self._args.from == "UIChaosMain" then
        self.buyNum = math.min(self.buyNum, g_player.chaos_free_count)
    elseif self._args.from == "UIActivityExchange" then
        self.buyNum = math.min(self.buyNum, self._args.maxcount)
    else
        if ZoneCache.buyCount == 0 then
           g_showTipsById(2093)
        end
        self.buyNum = math.min(self.buyNum,ZoneCache.count)
    end
    self:updateBtns()
end
function UIMartialArtsBuy:sure( ... )
    if self._args.from == "UIChaosMain" then
        -- local reader = chaos_pb.MSG_CHAOS_AUTO_REQ()
        -- reader.race = self._args.race
        -- reader.num = self.buyNum
        -- NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_AUTO_REQ,reader)
        local reader = chaos_pb.MSG_CHAOS_LEVEL_AUTO_REQ()
        reader.race = self._args.race
        reader.levelid = self._args.levelid
        reader.num = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_LEVEL_AUTO_REQ,reader)
    elseif self._args.from == "UIActivityExchange" then
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self._args.gmid
        reader.index = self._args.index
        reader.count = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)
    else
        if ItemCache.getItemCount(8002) < self.buyNum*20 and ZoneCache.count <0 then
            g_showItemNotEnough(8002)
            return 
        end
        local reader = zone_pb.MSG_ZONE_ARENA_AUTO_REQ()
        reader.num = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_AUTO_REQ,reader)
    end
end
function UIMartialArtsBuy:min( ... )
    self.buyNum = 1
    self:updateBtns()
end
function UIMartialArtsBuy:max( ... )
    if self._args.from == "UIChaosMain" then
        self.buyNum = g_player.chaos_free_count
    elseif self._args.from == "UIActivityExchange" then
        self.buyNum = self._args.maxcount 
    else
        self.buyNum = ZoneCache.count
    end
    self:updateBtns()
end

function UIMartialArtsBuy:updateBtns( )
    g_disGray(self.Button_reduce)
    g_disGray(self.Button_min)  
    g_disGray(self.Button_add)
    g_disGray(self.Button_max)  
    self.Text_number:setString(self.buyNum)
    -- body
    if self.buyNum == 1 then
        g_gray(self.Button_reduce)
        g_gray(self.Button_min)    
    end
    if self._args.from == "UIActivityExchange" then
        if self._args.maxcount <= self.buyNum  then
            g_gray(self.Button_max) 
            g_gray(self.Button_add)
        end
    end
    if self.buyNum == ZoneCache.count then
        g_gray(self.Button_add)
        g_gray(self.Button_max)    
    end
end

function UIMartialArtsBuy:onMessage(msgId,reader  )
    if msgId == msg_pb.MSGID_ZONE_ARENA_AUTO_RESP then
        if reader.returncode == 0 then
            ZoneCache.count = ZoneCache.count -  self.buyNum
            g_manager:find("UIMartialArts"):updateRank()
            self:close()
        end
    elseif msgId == msg_pb.MSGID_CHAOS_AUTO_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    elseif msgId == msg_pb.MSGID_CHAOS_LEVEL_AUTO_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    elseif msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    end
end
return UIMartialArtsBuy