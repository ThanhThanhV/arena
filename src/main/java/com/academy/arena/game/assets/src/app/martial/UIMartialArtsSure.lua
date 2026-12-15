local UIMartialArtsSure = class("UIMartialArtsSure",UIBase)

function UIMartialArtsSure:onInit()
    self.csbPath = "res/ccs/UIMartialArtsSure.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_18.png",self)
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.buyTimes))
    self.Image_slippage_bg = g_seekWidgetByName(self._root,"Image_slippage_bg")
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.minus))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.Button_slippage = g_seekWidgetByName(self._root,"Button_slippage")
    self.Panel_slippage = g_seekWidgetByName(self._root,"Panel_slippage")
    self.LoadingBar_slippage = g_seekWidgetByName(self._root,"LoadingBar_slippage")
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.max))
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Text_totle_num = g_seekWidgetByName(self._root,"Text_totle_num")
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Text_residuals = g_seekWidgetByName(self._root,"Text_residuals")
    self.Text_residuals:setString(string.format( g_getStrById(1154),ZoneCache.buyCount ))
    self.maxNum = ZoneCache.buyCount
    self.buyNum = math.min(ZoneCache.buyCount,1)
    self.slippage = {}
	self.slippage.max = self.maxNum 
	self.slippage.cur = math.min(1, self.slippage.max)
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
            -- local touchPos = sender:getTouchMovePosition()
            -- local movex 
            -- if math.abs(self.Button_slippage:getPositionX() - sender.initTouchPos.x) >iWidth/2 then
                
            -- else
            --     return    
            -- end
            -- local movex = self.Button_slippage.initPos.x + (touchPos.x - sender.initTouchPos.x)
            -- -- print("++++++++++++",movex)
            -- -- dump("-------------",touchPos.x - sender.initTouchPos.x)
            -- local mm = math.abs( (touchPos.x - sender.initTouchPos.x) )
            -- local b = ( math.min( mm,self.Panel_slippage:getContentSize().width ) )/self.Panel_slippage:getContentSize().width

            -- if b<=0 then
            --     if b<= -1 then
            --         b = -1
            --     end
            --     b = b + 1
            -- end
            -- if b >=1 then
            --     b = 1    
            -- end
            
            -- self.buyNum = math.floor( self.maxNum/10 * b )
            -- -- if touchPos.x - sender.initTouchPos.x >0 then
            -- --     -- movex = self.Button_slippage.initPos.x + iWidth
            -- --     if sender.canTouch then
                    
            -- --     end
            -- -- elseif touchPos.x - sender.initTouchPos.x < 0 then
            -- --     -- movex = self.Button_slippage.initPos.x - iWidth 
            -- --     if sender.canTouch then

            -- --     end
            -- -- end
            -- self:upDateNum()

    		-- local x = movex
    		-- -- x = math.min(x,self.Panel_slippage:getPositionY() +self.Panel_slippage:getContentSize().width - size.width/2)
			
            -- if x <= self.Button_minus:getPositionX() + self.Button_minus:getContentSize().width/2 + iWidth then
            --    x = self.Button_minus:getPositionX() + self.Button_minus:getContentSize().width/2 + iWidth
            -- elseif x >= self.Button_minus:getPositionX() + self.Button_minus:getContentSize().width/2 + self.Panel_slippage:getContentSize().width then
            --     x = self.Button_minus:getPositionX()  + self.Panel_slippage:getContentSize().width + self.Button_minus:getContentSize().width/2 
            -- end
            -- self.Button_slippage:setPositionX(x)
            -- sender.canTouch = false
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
            self.slippage.cur = math.ceil((self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max)
            if self.slippage.max > 0 and self.slippage.cur == 0 then
                self.slippage.cur = 1
            end
            print(self.slippage.cur, self.slippage.max)
            self.buyNum  = self.slippage.cur
            self:upDateNum()
    	elseif _type == TOUCH_EVENT_ENDED then
    		
    	elseif _type == TOUCH_EVENT_CANCELED then
    	end

    end)
    self:upDateNum()
end

function UIMartialArtsSure:addPrice()
    local count = g_tab("TAB_Vip",19,"u_Configure")[1]
    local buyCount = count - ZoneCache.buyCount +self.buyNum
    local price = 0
    local onePrice = g_tab("TAB_PurchaseTimes",13,"u_Price")

    for i=count - ZoneCache.buyCount +1 ,buyCount do
        if onePrice[i] then
            price = price + onePrice[i]
        else
            price = price + onePrice[#onePrice]
        end
    end

    return price
end

function UIMartialArtsSure:buyTimes()
    if ItemCache.getItemCount(8002)< self:addPrice() then
        g_showItemNotEnough(8002)
        return 
    end
    if self.buyNum == 0 then
        self:close()
        return 
    end
    local reader = zone_pb.MSG_ZONE_ARENA_BUY_REQ()
    reader.num = self.buyNum
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BUY_REQ,reader)
end
function UIMartialArtsSure:minus()
    self.buyNum = self.buyNum - 1
    self.buyNum = math.min(self.buyNum,ZoneCache.buyCount)
    self:upDateNum()
end
function UIMartialArtsSure:setBarPercent()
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
function UIMartialArtsSure:upDateNum( ... )
    self.Text_coin_num:setString(self.buyNum)
    self.Text_totle_num:setString(self:addPrice())
    
    g_disGray(self.Button_minus)
    g_disGray(self.Button_add)
    g_disGray(self.Button_max)  
    
    if self.buyNum == 1 then
        g_gray(self.Button_minus)
    end
    if self.buyNum == ZoneCache.buyCount then
        g_gray(self.Button_add)
        g_gray(self.Button_max)    
    end
    self.slippage.cur = self.buyNum
    self.Text_coin_num:setString(self.buyNum)
    self:setBarPercent()
end

function UIMartialArtsSure:max()
    self.buyNum = ZoneCache.buyCount
    self.slippage.cur = self.buyNum
    self:upDateNum()
end
function UIMartialArtsSure:add()
    self.buyNum = self.buyNum + 1
    self.buyNum = math.min(self.buyNum,ZoneCache.buyCount)
    self.slippage.cur = self.buyNum
    self:upDateNum()
end


function UIMartialArtsSure:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_BUY_RESP then
        if reader.returncode == 0 then
            -- ZoneCache.count = ZoneCache.count + self.buyNum
            -- ZoneCache.buyCount = ZoneCache.buyCount - self.buyNum
            g_manager:find("UIMartialArts"):updateRank()
            self:close()
        end
    end
end
return UIMartialArtsSure