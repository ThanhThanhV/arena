local UIShopBuy = class("UIShopBuy",UIBase)

function UIShopBuy:onInit()
    self.csbPath = "res/ccs/UIShopBuy.csb"
    self:createNode()
    self.data = self._args
    dump(self.data)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_18.png",self)
    self.cointNum = ItemCache.getItemCount(self.data.costid) or 0
    if self._args._act_cointNum then --活动兑换道具
        self.cointNum = self._args._act_cointNum
    end
    self.isMax = self:isNeedshowMax()

    dump(self.cointNum)
    g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
    -- if self._args.from == "UIChaos" then
        -- self.Text_item_name:setString(self.data.s_Name)
    -- else
        self.Text_item_name:setString(g_tab("TAB_Item",self.data.itemId,"s_Name"))
    -- end
    if GAME_NAME == "xiyou" then
        self.Text_item_name:setColor(g_getColor(g_tab('TAB_Item', self.data.itemId, 'Quality') + 1) )
    end
    dump(self.data.s_Name)
    self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Text_purchase = g_seekWidgetByName(self._root,"Text_purchase")
    self.Text_buy_num = g_seekWidgetByName(self._root,"Text_buy_num")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.itemNumReduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.itemNumAdd))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.itemNumMax))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.buyItem))
    self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
    self.point_X = self.Button_slippage:getPositionX()
    self.LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
    self.Text_total_num = g_seekWidgetByName(self._root,"Text_total_num")
    self.Panel_slippage = g_seekWidgetByName(self._root,"Panel_slippage")
    self.Image_slippage_bg = g_seekWidgetByName(self._root,"Image_slippage_bg")
    g_seekWidgetByName(self._root,"Text_buy_des"):setString(g_getStrById(269))
    g_seekWidgetByName(self._root,"Text_total"):setString(g_getStrById(268))

    self.maxNum = math.max(math.floor(self.cointNum/self.data.price))

    if self.maxNum == 0 then
        self.maxNum = math.min( g_tab('TAB_GlobleValue',10138,"Value"),self.data.max_buy -self.data.buy_count )
        -- self.data.max_buy = self.maxNum
    elseif self.data.max_buy == 0 then
        self.maxNum = math.min( g_tab('TAB_GlobleValue',10138,"Value"),self.maxNum )
    else
        if self.maxNum >self.data.max_buy -self.data.buy_count then
            self.maxNum = self.data.max_buy -self.data.buy_count
            self.buyNum = 1
        else
            if self.data.max_buy -self.data.buy_count <=0 then
                self.maxNum = 0
                self.buyNum = self.maxNum
            else
                -- self.maxNum = 1   
                self.buyNum = self.maxNum 
            end      
        end        
    end
    self.slippage = {}
	self.slippage.max = self.maxNum 
	self.slippage.cur = math.max(1, self.slippage.max)
    if not self.isMax then
        self.slippage.cur = math.min(1,self.cointNum)
        self:addTouchEventListenerWithType(self.Button_max,handler(self,self.itemNumMax))
    end
    self.Button_max:loadTextureNormal("common_48.png",1)
    self.Button_max:loadTexturePressed("common_48.png",1)
    self.Button_max:loadTextureDisabled("common_52.png",1)
    self.buyNum = self.slippage.cur
    local size = self.Button_slippage:getContentSize()
    local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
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
                self.slippage.cur = 1
            end
            print(self.slippage.cur, self.slippage.max)
            self.buyNum  = self.slippage.cur
            self:upDateNum()
    		-- sender.canTouch = false
    	elseif _type == TOUCH_EVENT_ENDED then
    		
    	elseif _type == TOUCH_EVENT_CANCELED then
    	end

    end)
    -- self.Button_slippage:setPositionX(self.Button_minus:getPositionX()   + self.Button_minus:getContentSize().width  )
    self:DrawUI()
    self:upDateNum()
end

function UIShopBuy:isNeedshowMax()
    local goodsData = g_tab("TAB_Goods",self.data.configid)
    -- dump(goodsData)
    if goodsData.GetMax and goodsData.GetMax == 1 then
        return true
    end
end

function UIShopBuy:setBarPercent()
    local iWidth = self.Image_slippage_bg:getContentSize().width/self.maxNum
    -- self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() - (self.nodes.Button_slippage:getContentSize().width / 2) + ((self.slippage.cur * self.nodes.Panel_slippage:getContentSize().width / self.slippage.max) )))
    self.nodes.LoadingBar_slippage:setPercent(self.slippage.cur / self.slippage.max * 100)
	if self.slippage.cur == self.slippage.max then
		g_gray(self.nodes.Button_add)
	else
		g_disGray(self.nodes.Button_add)
	end
    -- if not self.isMax then
        if self.slippage.cur >= 1 then
            g_disGray(self.Button_max)
            if self.slippage.cur == self.slippage.max then
                g_gray(self.Button_max)
            end
        else
            g_gray(self.Button_max)
        end
    -- else
        -- if self.slippage.cur <= 1 then
        --     g_gray(self.Button_max)
        -- else
        --     g_disGray(self.Button_max)
        -- end
    -- end
end

function UIShopBuy:DrawUI()
    local itemData ={}
    if g_tab("TAB_Item",self.data.itemId,"ButtonType") == 5 then
        itemData.configid = self.data.itemId
        itemData.count = self.data.num
        itemData.star =  g_tab("TAB_Hero",self.data.itemId,"InitialStar")
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        g_showItemTips(self.Panel_item,{configid = itemData.configid,netData = itemData})
        self.Panel_item:addChild(nitem)
    else
        itemData.configid = self.data.itemId
        itemData.count = self.data.num
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        if self.data.from == "UIChaos" then
        else
            g_showItemTips(self.Panel_item,{configid = itemData.configid,netData = itemData})
        end
        self.Panel_item:addChild(nitem)    
    end
    
    g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",self.data.costid,"Icon")..".png",self)
    self.Text_coin_num:setString(self.data.price)
    dump(self.data.max_buy)
    if self.data.max_buy == 0 then
        self.Text_purchase:hide()
    end
    self.Text_purchase:setString(string.format(g_getStrById(270),self.data.max_buy -self.data.buy_count ))
end

function UIShopBuy:upDateNum()
    self.Text_buy_num:setString(self.buyNum)
    if self.data.from == "UIChaos" then
        self.Text_total_num:setString(self.buyNum*self.data.price)
    else
        self.Text_total_num:setString(self.buyNum*self.data.price)
    end
    
    self:setBarPercent()
end

function UIShopBuy:itemNumReduce()
    self.buyNum = self.buyNum - 1
    if self.buyNum <= 0 then
        if self.maxNum == 0 then
            self.buyNum = 0
        else
            self.buyNum = 1    
        end
       
    end
    self.slippage.cur = self.buyNum

    self:upDateNum()
end

function UIShopBuy:itemNumAdd()
    self.buyNum = self.buyNum + 1
    if self.buyNum >= self.maxNum then
        self.buyNum = self.maxNum
    end
    self.slippage.cur = self.buyNum
    -- self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))

    self:upDateNum()
end

function UIShopBuy:itemNumMax()
    self.buyNum = self.maxNum
    -- self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIShopBuy:itemNumMin()
     self.buyNum = math.min(1, self.slippage.max)
    -- self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIShopBuy:buyItem()
    if self.data.from == 'UIGuildWarShop' then
        local reader = factionwar_pb.MSG_FACTIONWAR_SHOPBUY_REQ()
        reader.id = self.data.id
        reader.num = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_SHOPBUY_REQ,reader)
        self:close()
    elseif self.data.from == 'UIActivityShop' or self.data.from == 'UIActivitySupportShop' then
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = self.data.index
        reader.count = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
        self:close()
    elseif self.data.from == "UIChaos" then
        local reader = chaos_pb.MSG_CHAOS_BUY_COUNT_REQ()
        reader.num = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BUY_COUNT_REQ, reader)
        self:close()
    elseif self.data.from == "UIChess" then
        if ItemCache.getItemCount(self.data.costid) < self.buyNum*self.data.price then
            g_showItemNotEnough(self.data.costid)
            return
        end
        local reader = chessboard_pb.MSG_CHESSBOARD_BUY_REQ()
        reader.count = self.buyNum
        NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_BUY_REQ, reader)
        self:close()
    else
        dump(self.data)
        local reader = shop_pb.MSG_SHOP_BUY_GOODS_REQ()
    	reader.configid = self.data.shopId
    	reader.position = self.data.position
    	reader.count = self.buyNum
    	reader.guidid = 0
    	reader.guidid2 = 0
    	NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUY_GOODS_REQ,reader)
    end
end

function UIShopBuy:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                table.insert( award,data )
            end
            g_openDlgWithName("UIReward",DlgManager._border,award) 
            -- self:showReddot() --公会活跃 || ~~
            self:close()
        end
    elseif msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
            g_player.chaos_buy_count = self.buyNum + g_player.chaos_buy_count
        end
    end
end

return UIShopBuy