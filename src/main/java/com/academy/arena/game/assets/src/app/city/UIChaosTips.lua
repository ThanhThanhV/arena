local UIChaosTips = class("UIChaosTips",UIBase)

function UIChaosTips:onInit()
	self.csbPath = "res/ccs/UIChaosTips.csb"
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure,handler(self, self.sure))
	self:addTouchEventListenerWithType(self.nodes.Button_Close,handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.activate))
    self:addTouchEventListenerWithType(self.nodes.Button_minus, handler(self, self.minus))
    self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.add))
    self:addTouchEventListenerWithType(self.nodes.Button_max, handler(self, self.max))
    g_loadTextureByCode(self.nodes.Image_title, "res/icon/UITitle/title_4.png", self)
    self.nodes.Text_buy_num = g_seekWidgetByName(self._root,"Text_buy_num")
    self.nodes.Text_total_num = g_seekWidgetByName(self._root,"Text_total_num")

    self.buyNum = 1
    self.data = self._args
    self:updateProgress()
    self.nodes.Text_des:hide()

    if RechargeCache.chaosVip then
		self.nodes.Button_go:hide()
		self.nodes.Text_activate:show()
	else
		self.nodes.Button_go:show()
		self.nodes.Text_activate:hide()
    end
    if self.data.num_free and self.data.num_extral then
        self.nodes.Text_tips:setString(string.format(g_getStrById(1290), self.data.num_free, self.data.num_extral))

    else
        self.nodes.Text_tips:hide()
        self.nodes.Button_go:hide()
		self.nodes.Text_activate:hide()
    end
    self:DrawProgress()

end

function UIChaosTips:DrawProgress()
    self.slippage = {}
    self.slippage.max = self.data.maxNum
	self.slippage.cur = self.buyNum
    self.buyNum = self.slippage.cur
    local size = self.nodes.Button_slippage:getContentSize()
    local iWidth = self.nodes.Panel_slippage:getContentSize().width/self.data.maxNum
    self.nodes.Button_slippage:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		AudioUtils.playButtonEffect()
    		sender.canTouch = true
    		sender.initTouchPos = sender:getTouchBeganPosition()
    		self.nodes.Button_slippage.initPos = cc.p(self.nodes.Button_slippage:getPosition())
    	elseif _type == TOUCH_EVENT_MOVED then
            local worldTouchX = sender:getTouchMovePosition().x
			local worldPanelX = self.nodes.Panel_slippage:convertToWorldSpace(cc.p(0, 0)).x
			local minOneWeiht = self.nodes.Panel_slippage:getContentSize().width / self.slippage.max
			if worldTouchX <= worldPanelX  then
				worldTouchX = worldPanelX 
            end
            if worldTouchX >= worldPanelX + self.nodes.Panel_slippage:getContentSize().width + minOneWeiht then
                worldTouchX = worldPanelX + self.nodes.Panel_slippage:getContentSize().width + minOneWeiht
			end
            self.nodes.Button_slippage:setPositionX(self.nodes.Panel_slippage:getPositionX() + (worldTouchX - worldPanelX))
            
            -- self.buyNum = math.floor( (self.nodes.Button_slippage:getPositionX()/self.nodes.Panel_slippage:getContentSize().width)*self.maxNum )
            self.slippage.cur = math.floor((self.nodes.Button_slippage:getPositionX() - self.nodes.Panel_slippage:getPositionX()) / self.nodes.Panel_slippage:getContentSize().width * self.slippage.max)
            if self.slippage.max > 0 and self.slippage.cur == 0 then
                self.slippage.cur = 1
            end
            self.buyNum  = self.slippage.cur
            self:updateProgress()
    		-- sender.canTouch = false
    	elseif _type == TOUCH_EVENT_ENDED then
    	elseif _type == TOUCH_EVENT_CANCELED then
    	end
    end)
end

function UIChaosTips:updateProgress()
    local costAll = 0
    local maxCost = 0
    if self.data.hasbuyNum then
        local count = 0
        if self.data.lastNum > #self.data.cost then
            maxCost = self.data.cost[#self.data.cost]
            for i=1,self.data.lastNum - #self.data.cost do
                table.insert(self.data.cost,maxCost)
            end
        end
        for i, v in ipairs(self.data.cost) do
            if i > self.data.hasbuyNum then
                count = count + 1
                maxCost = math.max(maxCost,v)
                if count <= self.buyNum then
                    costAll = costAll + v
                end
            end
        end
    else
         for i, v in ipairs(self.data.cost) do
            if i <= self.buyNum then
                costAll = costAll + v
            end
        end
    end
    self.nodes.Text_total_num:setString(costAll)
    self.nodes.Text_buy_num:setString(self.buyNum)
    self.nodes.Text_buy_num_last:setString(self.data.lastNum)
    self.nodes.Button_slippage:setPositionX(math.floor(self.nodes.Panel_slippage:getPositionX() + (self.buyNum / self.data.maxNum) * self.nodes.Panel_slippage:getContentSize().width))
    self.nodes.LoadingBar_slippage:setPercent(self.buyNum / self.data.maxNum * 100)

    if self.buyNum == self.data.maxNum then
        g_gray(self.nodes.Button_add)
        g_gray(self.nodes.Button_max)
    else
        g_disGray(self.nodes.Button_add)
        g_disGray(self.nodes.Button_max)
    end
    if self.buyNum <= 1 then
        g_gray(self.nodes.Button_minus)
    else
        g_disGray(self.nodes.Button_minus)
    end
end

function UIChaosTips:max()
    self.buyNum = self.data.maxNum
    self:updateProgress()
end

function UIChaosTips:minus()
    self.buyNum =  math.max(self.buyNum-1,1)
    self:updateProgress()
end

function UIChaosTips:add()
    self.buyNum =  math.min(self.buyNum+1,self.data.maxNum)
    self:updateProgress()
    
end

function UIChaosTips:setData(num_cost,num_free,num_extral,callBack,_type)
	self.callBack = callBack
	if not num_cost then
		local u_Price = g_tab("TAB_PurchaseTimes",13,"u_Price")
		num_cost = u_Price[#u_Price]
	end

	local width = self.nodes.Text_des:getContentSize().width
	local width_new = 0

	local str
	if _type == 1 then --挑战
		str = string.format(g_getStrById(2113),8002, num_cost)
	elseif _type == 2 then --扫荡
		str = string.format(g_getStrById(2112),8002, num_cost)
	else
		str = string.format(g_getStrById(1289),8002, num_cost)
	end
	self.num_cost = num_cost
	self.nodes.Text_des,width_new = g_createRichLabelByCopy(self.nodes.Text_des,str)
	if width_new > width then
		self.nodes.Text_des:setContentSize(width,0)
		self.nodes.Text_des:ignoreContentAdaptWithSize(false)
		self.nodes.Text_des:formatText()
	end

	if RechargeCache.chaosVip then
		self.nodes.Button_go:hide()
		self.nodes.Text_activate:show()
	else
		self.nodes.Button_go:show()
		self.nodes.Text_activate:hide()
	end

	-- self.nodes.Text_tips:setString(string.format(g_getStrById(1290),num_free,num_extral))

end

function UIChaosTips:activate( ... )
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
	self:close()
end

function UIChaosTips:sure()
	-- self.callBack()
    if g_player.diamond < tonumber(self.nodes.Text_total_num:getString()) then
		g_openDlgWithName('UIGetAway', nil, {8002})
	else
        local func = self.data.callBack
		func(self.buyNum)
        self:close()
	end
end

return UIChaosTips