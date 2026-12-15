local UIArenaHighGuessCost = class("UIArenaHighGuessCost",UIBase)

function UIArenaHighGuessCost:onInit()
    self.csbPath = "res/ccs/UIArenaHighGuessCost.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = {}
    self.guess = 0
    self._type = self._args[2]
    if self._args[1] == 1 then
        if self._type then
            self.data = ZoneChampion.guessed.atk
            self.guess = ZoneChampion.guessed.atk_odds
        else
            self.data = ArenaHighCache.guessed.atk
            self.guess = ArenaHighCache.guessed.atk_odds    
        end
        
    else
        if self._type then
            self.data = ZoneChampion.guessed.def
            self.guess = ZoneChampion.guessed.def_odds
        else
            self.data = ArenaHighCache.guessed.def
            self.guess = ArenaHighCache.guessed.def_odds
        end
        
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_107.png",self)
    self.Text_des_4 = g_seekWidgetByName(self._root,"Text_des_4")
    self.Text_player_name = g_seekWidgetByName(self._root,'Text_player_name')
    self.Text_player_name:setString(self.data.name)
    self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
    g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_8029.png",self)
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    if self._type then
        self.Text_coin_num:setString(ZoneChampion.guessMoney)
    else
        self.Text_coin_num:setString(g_player.guess_money)    
    end
    
    self.Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    self.Image_slippage_bg = g_seekWidgetByName(self._root,'Image_slippage_bg')
    self.LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
    self.Panel_slippage = g_seekWidgetByName(self._root,"Panel_slippage")
    self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.Image_26 = g_seekWidgetByName(self._root,"Image_26")
    g_loadTextureByCode(self.Image_26,"res/icon/Item/item_8029.png",self)
    self.Text_cost_num = g_seekWidgetByName(self._root,"Text_cost_num")
    self.Text_cost_num:setString(g_player.guess_money)
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.Image_26_0 = g_seekWidgetByName(self._root,"Image_26_0")
    g_loadTextureByCode(self.Image_26_0,"res/icon/Item/item_8029.png",self)
    self.Text_get_num = g_seekWidgetByName(self._root,"Text_get_num")
    
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.itemNumReduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.itemNumAdd))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.itemNumMax))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))
    self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
    self.point_X = self.Button_slippage:getPositionX()

    
    -- self.maxNum = 1
    self.maxNum = math.min(math.floor( g_player.guess_money/10 ),g_tab("TAB_GlobleValue",10187,"Value")/10)
    if self._type then
        
        self.maxNum = math.min(math.floor( ZoneChampion.guessMoney/10 ),g_tab("TAB_GlobleValue",10187,"Value")/10)
    end
    -- self.buyNum = 10
    
    self.slippage = {}
	self.slippage.max = self.maxNum 
	self.slippage.cur = math.min(1, self.slippage.max)
    -- self.buyNum = self.slippage.cur
    self.buyNum = 1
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

function UIArenaHighGuessCost:sure()
    if self._type then
        local reader = zone_pb.MSG_ZONE_CHAMP_GUESS_REQ()
        reader.actorid = self.data.actorid
        reader.num = self.buyNum*10
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_REQ,reader)
    else
        local reader = arena_pb.MSG_ARENA_CHAMP_GUESS_REQ()
        reader.playerid = self.data.playerid
        reader.num = self.buyNum*10
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_GUESS_REQ,reader)
      
    end
    
end

function UIArenaHighGuessCost:setBarPercent()
    -- local iWidth = self.Panel_slippage:getContentSize().width/self.maxNum
    -- self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    -- self.Button_slippage:setPositionX( iWidth*self.buyNum+self.point_X-self.Button_slippage:getContentSize().width/2)
    local iWidth = self.Image_slippage_bg:getContentSize().width/self.maxNum
    -- self.LoadingBar_slippage:setPercent(100*self.buyNum/self.maxNum)
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width))

    
    self.nodes.LoadingBar_slippage:setPercent(self.slippage.cur / self.slippage.max * 100)
	if self.slippage.cur <= 1 then
		g_gray(self.nodes.Button_minus)
	else
		g_disGray(self.nodes.Button_minus)
	end
	if self.slippage.cur == self.slippage.max then
		g_gray(self.nodes.Button_add)
		g_gray(self.nodes.Button_max)
	else
		g_disGray(self.nodes.Button_add)
		g_disGray(self.nodes.Button_max)
	end
end

function UIArenaHighGuessCost:DrawUI()
    local itemData ={}
    
end

function UIArenaHighGuessCost:upDateNum()
    self.Text_coin_num:setString(self.buyNum*10)
    if self._type then
        if self._args==1 then
            self.Text_get_num:setString(self.buyNum*ZoneChampion.guessed.atk_odds/10000*10)
        else
            self.Text_get_num:setString(self.buyNum*ZoneChampion.guessed.def_odds/10000*10)    
        end
    else
        if self._args==1 then
            self.Text_get_num:setString(self.buyNum*ArenaHighCache.guessed.atk_odds/10000*10)
        else
            self.Text_get_num:setString(self.buyNum*ArenaHighCache.guessed.def_odds/10000*10)    
        end
    end
   
    
    self:setBarPercent()
end

function UIArenaHighGuessCost:itemNumReduce()
    self.buyNum = self.buyNum - 1
    if self.buyNum <= 0 then
        if self.maxNum == 1 then
            self.buyNum = 0
        else
            self.buyNum = 1   
        end
       
    end
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIArenaHighGuessCost:itemNumAdd()
    self.buyNum = self.buyNum + 1
    if self.buyNum >= self.maxNum then
        self.buyNum = self.maxNum
    end
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIArenaHighGuessCost:itemNumMax()
    self.buyNum = math.floor( self.maxNum )
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIArenaHighGuessCost:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            ArenaHighCache.guessLeftOrRight = self._args[1]
            ArenaHighCache.guessed.playerid = self.data.playerid
            ArenaHighCache.guessed.guessed = 1
            ArenaHighCache.isCanGuess = false
            PushManager.push()
            print("==============================]]]]]]]]]]]]]]]]]]")
            g_showTipsById(1204)
            self:close()
            g_manager:find("UIArenaHigh"):drawInfo(ArenaHighCache.guessed)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_RESP then
        -- printLog(reader)
        if reader.returncode == 0 then
            ZoneChampion.guessed.playerid = self.data.playerid
            ZoneChampion.guessed.guessed = 1
            g_showTipsById(1204)
            self:close()
            -- g_manager("UIArenaHigh"):changeType({index = 2})
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_STAGE_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    end
end

return UIArenaHighGuessCost