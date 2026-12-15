local UIArenaBuy = class("UIArenaBuy",UIBase)

function UIArenaBuy:onInit()
    self.csbPath = "res/ccs/UIArenaBuy.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- self.Image_show_bg = g_seekWidgetByName(self._root,"Image_show_bg",handler(self,self.checkNum))
    self.buyid = self._args.buyid
    self.canbuynum = self._args.canbuynum --道具可购买数量
    self.data = g_tab("TAB_Item",self.buyid)
    self.buyNum = 1
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_18.png",self)
    if self.canbuynum then
        -- self.maxNum = math.min(self.canbuynum, math.floor( g_player.diamond/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
        self.maxNum = self.canbuynum
        -- print(self.canbuynum,math.floor( g_player.diamond/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2]))
    else
         self.maxNum = math.max(1,math.floor( ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
    end
    if g_tab("TAB_SimpleShop", self.buyid, 'LimitNum') > 0 then
        local reader = shop_pb.MSG_SHOP_BUYCOUNT_REQ()
        reader.configid = self.buyid
        NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUYCOUNT_REQ, reader)
    else
        self.nodes.Text_limit:setString('')
    end
    if self.maxNum == 0 then
        self.buyNum = 0
    end
    if self.canbuynum then
        self.buyNum = math.min(self.canbuynum, math.floor( ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
    end
    g_loadTextureByCode(self.nodes.Image_coin, 'res/icon/Item/item_'..g_tab('TAB_Item', g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1], 'Icon')..'.png')
    self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
    self.Text_item_name:setString(self.data.s_Name)
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.TextField_number = g_seekWidgetByName(self._root,"TextField_number")

    self.Button_reduce = g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.Button_buy = g_seekWidgetByName(self._root,'Button_buy',handler(self,self.buItem))
    if GAME_NAME == "xiyou" then

        self.slippage = {}
        self.slippage.max = self.maxNum 
        self.slippage.cur = math.min(1, self.slippage.max)

        self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
        self.Text_have_num = g_seekWidgetByName(self._root,"Text_have_num")
        self.Text_have_num:setString(ItemCache.getItemCount(self.buyid))

        self.Button_slippage:addTouchEventListener(function(sender,_type)
            if _type == TOUCH_EVENT_BEGAN then
                AudioUtils.playButtonEffect()
                sender.canTouch = true
                sender.initTouchPos = sender:getTouchBeganPosition()
                self.Button_slippage.initPos = cc.p(self.Button_slippage:getPosition())
            elseif _type == TOUCH_EVENT_MOVED then
                
                local worldTouchX = sender:getTouchMovePosition().x
                local worldPanelX = self.nodes.Panel_slippage:convertToWorldSpace(cc.p(0, 0)).x
                local minOneWeiht = self.nodes.Panel_slippage:getContentSize().width / self.slippage.max
                if worldTouchX <= worldPanelX + minOneWeiht then
                    worldTouchX = worldPanelX + minOneWeiht
                end
                if worldTouchX >= worldPanelX + self.nodes.Panel_slippage:getContentSize().width then
                    worldTouchX = worldPanelX + self.nodes.Panel_slippage:getContentSize().width
                end
                self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX() + (worldTouchX - worldPanelX))
                
                -- self.buyNum = math.floor( (self.nodes.Button_slippage:getPositionX()/self.nodes.Panel_slippage:getContentSize().width)*self.maxNum )
                dump(self.buyNum)
                print("========================")
                self.slippage.cur = math.floor((self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max)
                if self.slippage.max > 0 and self.slippage.cur == 0 then
                    self.slippage.cur = self.buyNum or 1
                end
                print(self.slippage.cur, self.slippage.max)
                self.buyNum  = self.slippage.cur
                self:setNum()
                -- sender.canTouch = false
            elseif _type == TOUCH_EVENT_ENDED then
                
            elseif _type == TOUCH_EVENT_CANCELED then
            end


        end)

    end

    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    local nitem = G_ItemAll:icon({configid = self.buyid})
    self.Panel_item:addChild(nitem)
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
end



function UIArenaBuy:setBarPercent()
    -- local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
    -- self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    -- self.Button_slippage:setPositionX( iWidth*self.buyNum+self.point_X-self.Button_slippage:getContentSize().width/2)
    local iWidth = self.nodes.Image_slippage_bg:getContentSize().width/self.maxNum
    -- self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))

    
    self.nodes.LoadingBar_slippage:setPercent(self.slippage.cur / self.slippage.max * 100)
    if self.slippage.cur <= 1 then
        -- g_gray(self.nodes.Button_minus)
    else
        -- g_disGray(self.nodes.Button_minus)
    end
    if self.slippage.cur == self.slippage.max then
        g_gray(self.nodes.Button_add)
        -- g_gray(self.nodes.Button_max)
    else
        g_disGray(self.nodes.Button_add)
        -- g_disGray(self.nodes.Button_max)
    end
end

function UIArenaBuy:checkNum()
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
            g_showTipsById(1101)
        end
    else
        self.num = 0    
    end
    self.TextField_number:setString("")
    self.buyNum = self.num
    self.Text_number:setString(self.num)
    self:setNum()
end

function UIArenaBuy:setNum()
    print(self.buyNum)
    if self.maxNum == 0 then
        self.buyNum = 0
    end
    if GAME_NAME == "xiyou" then
        self.Text_coin_num:setString(self.buyNum*g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2])
        -- local LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
        -- LoadingBar_slippage:setPercent( 10000*self.buyNum /(g_player.diamond/self.buyNum*g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
        self:setBarPercent()
    else
        self.Text_coin_num:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])).."/"..g_getBigNumString(self.buyNum*g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2]))
    end
    self.Text_number:setString(self.buyNum)
end

function UIArenaBuy:reduce()
    self.buyNum = self.buyNum - 1
    if self.buyNum <= 1  and self.maxNum ~= 0 then
        self.buyNum = 1
        g_showTipsById(1100)
    else
        -- self.buyNum = 0    
    end
    if GAME_NAME == "xiyou" then
        self.slippage.cur = self.buyNum
    end
    self:setNum()
end

function UIArenaBuy:add( ... )
    self.buyNum = self.buyNum + 1
    -- if self.buyNum > self.maxNum and self.maxNum ~= 0 then
    --    self.buyNum = self.maxNum    
    --    g_showTipsById(1101)
    -- end
    if GAME_NAME == "xiyou" then
        self.slippage.cur = self.buyNum
    end
    self:setNum()
end

function UIArenaBuy:buItem(  )
    print("self.buyNum",self.buyNum,self.num)
    if self.buyNum == 0 then
        return 
    end
    if self.isbuying then
        return
    end
    if ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1]) < self.buyNum*g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] then
        g_showItemNotEnough(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])
        return 
    end
    self.isbuying = true
    local reader = shop_pb.MSG_SHOP_SIMPLE_BUY_REQ()
	reader.configid = self.buyid
	reader.num = self.buyNum
	NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_SIMPLE_BUY_REQ,reader)
end

function UIArenaBuy:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_SHOP_SIMPLE_BUY_RESP then
        if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                table.insert( award,data )
            end
            g_openDlgWithName("UIReward",DlgManager._border,award) 
            self:close()
            if g_manager:find("UIArena") then
                g_manager:find("UIArena"):drawUI()
            elseif g_manager:find("UIArenaMain") then
                g_manager:find("UIArenaMain"):drawUI()
            elseif g_manager:find("UIActivityNewTen") then
                g_manager:find("UIActivityNewTen"):drawUI()
            end
            self.isbuying = false
        end
    elseif msgId == msg_pb.MSGID_SHOP_BUYCOUNT_RESP then
        if self.canbuynum then
            self.maxNum = self.canbuynum
        else
            self.maxNum = math.min(g_tab("TAB_SimpleShop", self.buyid, 'LimitNum') - reader.leftcount, math.floor( ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
        end
        self.buyNum = math.min(g_tab("TAB_SimpleShop", self.buyid, 'LimitNum') - reader.leftcount, math.floor( ItemCache.getItemCount(g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[1])/g_tab("TAB_SimpleShop", self.buyid, 'u_CostID')[2] ))
        self.nodes.Text_limit:setString(string.format(g_getStrById(3436), g_tab("TAB_SimpleShop", self.buyid, 'LimitNum'), reader.leftcount, g_tab("TAB_SimpleShop", self.buyid, 'LimitNum')))
        self:setNum()
    end
end

return UIArenaBuy
