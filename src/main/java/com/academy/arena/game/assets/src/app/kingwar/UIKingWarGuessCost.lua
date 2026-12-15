local UIKingWarGuessCost = class("UIKingWarGuessCost",UIBase)

function UIKingWarGuessCost:onInit()
    self.csbPath = "res/ccs/UIKingWarGuessCost.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_107.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data =  self._args.data
    self.guessCoinId = g_tab("TAB_GlobleValue",10423,"Value") or 8046
    self.Text_des_4 = g_seekWidgetByName(self._root,"Text_des_4")
    self.Text_player_name = g_seekWidgetByName(self._root,'Text_player_name')
    self.Text_player_name:setString(string.format(g_getStrById(4601),self.data.name) )
    self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
    g_createClickIcon(self.Image_coin,  self.guessCoinId, self)
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Text_coin_num:setString(CrosspvpCache.final_score)    
    self.Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    self.Image_slippage_bg = g_seekWidgetByName(self._root,'Image_slippage_bg')
    self.LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
    self.Panel_slippage = g_seekWidgetByName(self._root,"Panel_slippage")
    self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.Text_des_1:setString(string.format( g_getStrById(969),""))
    self.Image_26 = g_seekWidgetByName(self._root,"Image_26")
    g_createClickIcon(self.Image_26,  self.guessCoinId, self)
    self.Text_cost_num = g_seekWidgetByName(self._root,"Text_cost_num")
    self.Text_cost_num:setString(ItemCache.getItemCount(self.guessCoinId))
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.Image_26_0 = g_seekWidgetByName(self._root,"Image_26_0")
    g_createClickIcon(self.Image_26_0,  self.guessCoinId, self)
    self.Text_get_num = g_seekWidgetByName(self._root,"Text_get_num")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.itemNumReduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.itemNumAdd))
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.itemNumMax))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))
    self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
    self.point_X = self.Button_slippage:getPositionX()
    local hasNum = math.floor(ItemCache.getItemCount(self.guessCoinId) / 10) * 10
    self.maxNum = g_tab("TAB_CrossPvpBet",CrosspvpCache.round,"Max")
    self.minNum = g_tab("TAB_CrossPvpBet",CrosspvpCache.round,"Min")
    self.haveNum =  ItemCache.getItemCount(self.guessCoinId)
    self.slippage = {}
    self.slippage.max = self.maxNum
    self.slippage.cur = self.minNum
    print(self.slippage.cur,self.slippage.max)
    self.buyNum = self.minNum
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
            local minOneWeiht = self.nodes.Panel_slippage:getContentSize().width / self.maxNum
            if worldTouchX <= worldPanelX + minOneWeiht then
                worldTouchX = worldPanelX + minOneWeiht
            end
            if worldTouchX >= worldPanelX + (self.Panel_slippage:getContentSize().width * self.haveNum/self.maxNum) then
                worldTouchX = worldPanelX + (self.Panel_slippage:getContentSize().width * self.haveNum/self.maxNum)
            end
            self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX() + (worldTouchX - worldPanelX))
            local Num = (self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max
            self.slippage.cur = math.min( math.floor(Num / 10) * 10,self.maxNum )
            print(self.slippage.cur, self.slippage.max)
            self.buyNum  = math.min( self.slippage.cur,self.maxNum)
            self.buyNum  = math.max( self.buyNum,self.minNum)
            self:upDateNum()
        elseif _type == TOUCH_EVENT_ENDED then
            
        elseif _type == TOUCH_EVENT_CANCELED then
        end
    end)
    self:upDateNum()
end

function UIKingWarGuessCost:setBarPercent()
    local iWidth = self.Image_slippage_bg:getContentSize().width/self.maxNum
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.slippage.cur / self.slippage.max) * self.nodes.Panel_slippage:getContentSize().width) - self.minNum * iWidth)
    self.nodes.LoadingBar_slippage:setPercent(self.slippage.cur / self.slippage.max * 100)
    if self.slippage.cur <= 100 then
        g_gray(self.nodes.Button_minus)
    else
        g_disGray(self.nodes.Button_minus)
    end
    dump(self.buyNum)
    dump(self.haveNum)
    if self.slippage.cur == self.slippage.max or self.haveNum - self.buyNum < 10 then
        g_gray(self.nodes.Button_add)
        g_gray(self.nodes.Button_max)
    else
        g_disGray(self.nodes.Button_add)
        g_disGray(self.nodes.Button_max)
    end
end

function UIKingWarGuessCost:upDateNum()
    self.Text_coin_num:setString(self.buyNum.."/"..self.maxNum)
    self.Text_get_num:setString(self.buyNum * (tonumber(g_tab("TAB_CrossPvpBet",CrosspvpCache.round,"Odds") / 100)))
    local num = self.haveNum - self.buyNum
    num = math.max(0,num)
    self.Text_cost_num:setString(num)
    if num <= 10 then
        self.Text_cost_num:setColor(cc.c3b(255,0,0))
    else
        self.Text_cost_num:setColor(cc.c3b(0,211,0))
    end
    self:setBarPercent()
end

function UIKingWarGuessCost:itemNumReduce()
    self.buyNum = self.buyNum - 10
    self.buyNum = math.max(self.minNum,self.buyNum)
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIKingWarGuessCost:itemNumAdd()
    self.buyNum = self.buyNum + 10
    self.buyNum = math.min(self.buyNum,self.maxNum)
    self.buyNum = math.floor(self.buyNum / 10) * 10
    -- self.buyNum = math.min(self.buyNum,self.minNum)
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIKingWarGuessCost:itemNumMax()
    -- self.buyNum = math.floor( self.maxNum )
    self.buyNum = math.min(self.haveNum,self.maxNum)
    self.buyNum = math.floor(self.buyNum / 10) * 10
    self.slippage.cur = self.buyNum
    self:upDateNum()
end

function UIKingWarGuessCost:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_BET_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            g_showTipsById(1204)
            self:close()
        end
    end
end

function UIKingWarGuessCost:sure()
    if ItemCache.getItemCount(self.guessCoinId) < self.buyNum then
        g_showItemNotEnough(self.guessCoinId)
        return
    end
	local reader = crosspvp_pb.MSG_CROSSPVP_FINAL_GUESS_BET_REQ()
	reader.matchid = CrosspvpCache.GuessInfo.MatchInfo.matchid
	reader.guess_player_id = self.data.playerid
	reader.guess_score = self.buyNum
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_BET_REQ,reader)
end

return UIKingWarGuessCost