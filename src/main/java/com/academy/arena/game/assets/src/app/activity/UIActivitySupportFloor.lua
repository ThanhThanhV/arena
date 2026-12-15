local UIActivitySupportFloor = class("UIActivitySupportFloor",ActBase)

function UIActivitySupportFloor:uiInit()
    self.csbPath = 'res/ccs/UIActivitySupportFloor.csb'
	self:createNode()

    self.lockMask = {}
    self.panel_rolling = {}
    for i=1,4 do
        local mask = g_seekWidgetByName(self._root,"Image_mask_"..i)
        mask.textMask = g_seekWidgetByName(mask,"Text_mask_"..i)
        table.insert( self.lockMask, mask )

        local Panel_rolling = g_seekWidgetByName(self._root,"Panel_rolling_"..i)
        table.insert( self.panel_rolling, Panel_rolling )
    end
    self.delTime = 0
    self.Button_cost_one = g_seekWidgetByName(self._root,"Button_cost_one",handler(self,self.costOne))
    self.Button_cost_one.index = 1
    self.Button_get_one = g_seekWidgetByName(self._root,"Button_get_one",handler(self,self.getOne))
    self.Button_get_one.index = 1
    self.Button_get_five = g_seekWidgetByName(self._root,"Button_get_five",handler(self,self.getOne))
    self.Button_get_five.index = 5

    self.Text_refresh_num = g_seekWidgetByName(self._root,"Text_refresh_num")
    self.Text_have_des = g_seekWidgetByName(self._root,"Text_have_des")

    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    self.Image_one_coin = g_seekWidgetByName(self._root,"Image_one_coin")
    self.Image_five_coin = g_seekWidgetByName(self._root,"Image_five_coin")
    self.Image_have_coin = g_seekWidgetByName(self._root,"Image_have_coin")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_have_des = g_seekWidgetByName(self._root,"Text_have_des")

    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.showdetail))
    self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.goShop))
    self:addReddot(self.__cname, self.Button_reward, -6, -6, handler(self,self.shopRedDot), 1)
    self:showReddot()
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.getItem))
    self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
end

function UIActivitySupportFloor:getItem()
    g_showItemNotEnough(self.costItem[1].condition[2])
end

function UIActivitySupportFloor:drawUI()
    
    if self.isPlaying  then
        return 
    end
    self.foolr = {}
    self.lockFoolr = 1
    self.costItem = {}
    self.shopData = {}
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 9013 then
            if v.condition[1] ~= 0 then
                self.foolr[v.condition[1]] = self.foolr[v.condition[1]] or {}
                table.insert( self.foolr[v.condition[1]],v.award[1] )
            end
        end
        if v.ruletype == 9012 then
            self.lockFoolr = v.progress + 1
        end
        if v.ruletype == 9011 then
            table.insert( self.costItem,v )
        end
        if v.ruletype == 1023 then
            table.insert( self.shopData,v )
        end
    end
    if g_manager:find('UIActivitySupportShop') then
		g_manager:find('UIActivitySupportShop'):initData(self.shopData)
	end
    for i=1,4 do
        self.lockMask[i]:show()
    end
    if self.items and #self.items ~= 0 then
        for i,v in ipairs(self.items) do
            v.Image_select:setVisible(false)
        end
    end
    g_loadTextureByCode(self.Image_one_coin,"res/icon/Item/item_"..g_tab("TAB_Item",self.costItem[1].condition[2],"Icon")..".png",self)
    self.nodes.Text_cost_num:setString(self.costItem[2].condition[4]..g_getStrById(2269))
    g_loadTextureByCode(self.Image_five_coin,"res/icon/Item/item_"..g_tab("TAB_Item",self.costItem[1].condition[2],"Icon")..".png",self)
    self.nodes.Text_get_one:setString(self.costItem[1].condition[4].."x"..g_getStrById(2269))
    g_loadTextureByCode(self.Image_have_coin,"res/icon/Item/item_"..g_tab("TAB_Item",self.costItem[1].condition[2],"Icon")..".png",self)
    self.nodes.Text_get_five:setString(self.costItem[1].condition[5].."x"..g_getStrById(2269))
    g_createClickIcon(self.Image_have_coin,self.costItem[1].condition[2],self)
    self.Text_have_des:setString(ItemCache.getItemCount(self.costItem[1].condition[2]))
    self.nodes.Text_refresh_num:setString(self.costItem[2].condition[1] - self.costItem[2].progress.."/"..self.costItem[2].condition[1])
    self.Button_get_one.costNum = self.costItem[1].condition[4]
    self.Button_get_five.costNum = self.costItem[1].condition[5]
    self.items = {}
    self.index = 1
    for i,v in ipairs(self.foolr) do
        if i <= self.lockFoolr then
            self.lockMask[i]:hide()
        end
        local layout = self.panel_rolling[i]
        layout:stopAllActions()
        layout:removeAllChildren()
        local num = #v
        local boder = 0 
        local rewardDataNum = #v
        local margin = 5
        local allMargin = (rewardDataNum - 1)*margin
        boder = (layout:getContentSize().width - allMargin - self.Panel_item_show:getContentSize().width*rewardDataNum)/2
        for i_,v_ in ipairs(v) do
            
            local item = self.Panel_item_show:clone()
            local Image_down = g_seekWidgetByName(item,"Image_down")
            if i == 4 then
                Image_down:loadTexture("ui_activitysupportfloor_4.png",1)
            end
            local panel_item = g_seekWidgetByName(item,"Panel_item")
            panel_item:removeAllChildren()
            local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
            item.Image_select = Image_select
            item.award = v_
            local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
            if nitem.Image_floorShow then
                nitem:Image_floorShow()
            end
            panel_item:addChild(nitem)
            nitem:setScale(0.9)
            g_showItemTips(panel_item,{configid = v_.configid})
            local x = (i_-1)*(item:getContentSize().width + margin ) + boder
            item:setPosition(cc.p(x,0))
            layout:addChild(item)
            if i <= self.lockFoolr then
                if i < self.lockFoolr and g_tab("TAB_Item",v_.configid,"ItemType") == 10002  then
                    nitem:setGray()
                else
                    table.insert(self.items,item  )
                end
                
            end

        end
    end
    for i,v in ipairs(self.items) do
        v.index = i
    end

end

function UIActivitySupportFloor:floorAction()
    
end

function UIActivitySupportFloor:playActionOneTime(jumpTime)
	
	self.itemSum = #self.items  --跳转数量
	self.runTime = jumpTime[1]+1 + #self.items*4 -- 跳动次数
	self.curRunTime = self.index --目前跳转的次数
	local maxSpaceTime = 0.05  --最大间隔
	local minSpaceTime = 0.01  --最小间隔
	local lastSpaceNum = 5 --最后减慢的格子数
	local lastSpaceTime = 0.3 --最后减慢的时间
	
	local timeList = {}
	for i=1,self.runTime do
		if i<=2 then
			table.insert(timeList, lastSpaceTime)
		elseif i+lastSpaceNum >= self.runTime and i ~= self.runTime  then
			table.insert(timeList, lastSpaceTime)
		elseif i == self.runTime then
			table.insert(timeList, 0.5)
		else
			table.insert(timeList, (maxSpaceTime-minSpaceTime )/self.runTime*(self.runTime-i))
		end
		
	end
	self:lightItemByIndex(self.index)
	
	self.isPlaying = true
	g_scheduleNodeAction(self, function()
		if self.runCurAction then
			return
		end

		self.curRunTime = self.curRunTime + 1 
		self:runOneTime(self.curRunTime, timeList[self.curRunTime])	
		if self.curRunTime == self.runTime then
			self:stopActionByTag(1002)
			self:endPlayFunc()
			return
		end
	end, 0.01, true, 1002)
	
end


function UIActivitySupportFloor:endPlayFunc( )
	if self.isPlaying then
		self:stopAllActions()
        local time = 0.5
        if g_manager:find("UISupportAgainReward") then
            time = 0.01
        end    
        g_closeDlgWithName("UISupportAgainReward")
		g_scheduleNodeAction(self, function()
			self:lightItemByIndex(self.jumpTime[1] + 1)
            if self.reset and self.reset == 1 then
                g_openDlgWithName("UIActivitySupportOver",DlgManager._window)
            end
			-- g_award(self.reward)
            local award = {}
            for i,v in ipairs(self.reward.award) do
                local data = {}
                data.configid = v.configid
                data.count =  v.count
                data.id = v.id
               
                table.insert( award,data )
            end
            if self.getIndex == 2 then
                g_openDlgWithName("UISupportAgainReward",nil,{award = award,itemConfigid = 8002,index = self.getIndex,costItem = self.costItem})
            else    
                g_openDlgWithName("UISupportAgainReward",nil,{award = award,itemConfigid = self.costItem[1].condition[2],index = self.getIndex,costItem = self.costItem})
            end    
			self.reward = {}
			-- g_not_show_act_reawrd = false
			self.isPlaying = false
			self.runCurAction = nil
			self.delTime = 0
            self:drawUI()
            self:lightItemByIndex(0)

		end, time)
		
	end
end


function UIActivitySupportFloor:runOneTime(curLightIndex, _t, isJump)
	self.runCurAction = g_scheduleNodeAction(self, function()
		self:lightItemByIndex(curLightIndex%self.itemSum + 1)
		if self.curRunTime == self.runTime or isJump then
			g_scheduleNodeAction(self, function()
				self.isPlaying = false
				self.runCurAction = nil
				self.reward = {}
			end, 0.3)
		else
			self.runCurAction = nil
		end
	end, _t)
end


function UIActivitySupportFloor:lightItemByIndex(index)
	for i,v in ipairs(self.items) do
		v.Image_select:setVisible(index == i)
	end
end


function UIActivitySupportFloor:getOne(sender)
    if self.isPlaying then
        return 
    end
    self.getIndex = sender.index
    if g_server_time >= self.data.endtime then
        g_showTipsById(1841)
        return 
    end  
    if ItemCache.getItemCount(self.costItem[1].condition[2]) < sender.costNum then
        g_showItemNotEnough(self.costItem[1].condition[2])
        return
    end
    local reader = activity_pb.MSG_ACTIVITY_BEAUTYSTAIRS_REQ()
    reader.costid = self.costItem[1].condition[2]
    reader.costnum = sender.costNum
    reader.count = sender.index
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BEAUTYSTAIRS_REQ, reader)

end

function UIActivitySupportFloor:costOne()
    if self.isPlaying then
        return 
    end
    self.getIndex = 2
    if g_server_time >= self.data.endtime then
        g_showTipsById(1841)
        return 
    end    
    if self.costItem[2].condition[1] - self.costItem[2].progress <= 0 then
        g_showTipsById(2270)
        return
    end    
    if ItemCache.getItemCount(self.costItem[2].condition[2]) < self.costItem[2].condition[4] then
        g_showItemNotEnough(self.costItem[2].condition[2])
        return
    end
    local reader = activity_pb.MSG_ACTIVITY_BEAUTYSTAIRS_REQ()
    reader.costid = self.costItem[2].condition[2]
    reader.costnum = self.costItem[2].condition[4]
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BEAUTYSTAIRS_REQ, reader)
end    

function UIActivitySupportFloor:shopRedDot()
    if g_server_time >= self.data.endtime and ItemCache.getItemCount(3099) >=1 then
        return true
    end		
end    

function UIActivitySupportFloor:update( )
   
    
    if g_server_time >= self.data.endtime then
        self.Text_time:setString(g_getStrById(1841))
    else
        local str,senconds = g_getTimeLoadString(self.data.endtime)
        self.Text_time:setString(str)    
    end
    -- if not self.isPlaying and #self.items ~= 0 and self.index and g_now_time()-self.delTime >0.5 then
		
		
	-- 		self.index = self.index + 1
	-- 		if self.index >#self.items  then
	-- 			self.index = 1
	-- 		end
	-- 		self.delTime = g_now_time()
	-- 		self:lightItemByIndex(self.index)
		
	-- end
end

function UIActivitySupportFloor:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivitySupportFloor:goShop()
    -- g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1025,picture = 11},9999)
    -- g_openUIBySouceType(99)
    g_openDlgWithName("UIActivitySupportShop",DlgManager._window,{shopData = self.shopData,endTime = self.data.endtime,gmid = self.reader.gmid})
end

function UIActivitySupportFloor:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ACTIVITY_BEAUTYSTAIRS_RESP then

        if reader.returncode == 0 then
            local jumpTime = {}
            local index = 1
            local configid = 0
            local pos = 1
            for i,v in ipairs(reader.award) do
                if i == 1 then
                    configid = v.configid
                end
            end
            for i,v in ipairs(self.items) do
                if configid == v.award.configid then
                    table.insert(jumpTime, i-1)
                    pos = i
                    break
                end
            end
            self.reset = reader.reset
            index = pos
            self.index = index
            self.reward = reader
            self.jumpTime = jumpTime
            if g_manager:find("UISupportAgainReward") then
                self.isPlaying = true
                self:endPlayFunc()
            else
                self:playActionOneTime(jumpTime)
                   
            end    
            
        end    
	end
end
function UIActivitySupportFloor:onExit( ... )
	if self.isPlaying then
        if self.reset and self.reset == 1 then
            g_openDlgWithName("UIActivitySupportOver",DlgManager._window)
        end
		g_award(self.reward)
	end
end
return UIActivitySupportFloor