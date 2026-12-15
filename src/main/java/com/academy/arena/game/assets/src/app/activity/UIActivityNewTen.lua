local UIActivityNewTen = class("UIActivityNewTen",ActBase)

function UIActivityNewTen:uiInit()
    self.csbPath = 'res/ccs/UIActivityNewTen.csb'
	self:createNode()

    self.lockMask = {}
    self.panel_rolling = {}
    for i=1,4 do
        local mask = g_seekWidgetByName(self._root,"Image_mask_"..i)
        -- mask.textMask = g_seekWidgetByName(mask,"Text_mask_"..i)
        -- table.insert( self.lockMask, mask )

        local Panel_rolling = g_seekWidgetByName(self._root,"Panel_rolling_"..i)
        table.insert( self.panel_rolling, Panel_rolling )
    end
    self.delTime = 0
    self.Button_chou = g_seekWidgetByName(self._root,"Button_chou",handler(self,self.getOne))
    self.Button_chou.index = 1
    self.Text_have_des = g_seekWidgetByName(self._root,"Text_have_des")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.showdetail))
    self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.payEndFun)):hide()

    self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.goShop))
    -- self:addReddot(self.__cname, self.Button_reward, -6, -6, handler(self,self.shopRedDot), 1)
    -- self:showReddot()
    self.Image_have_coin = g_seekWidgetByName(self._root,"Image_have_coin")
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.getItem))
    self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Image_item = g_seekWidgetByName(self.Button_chou,"Image_item")
    self.Text_item_num = g_seekWidgetByName(self.Button_chou,"Text_item_num")
    self.Text_free = g_seekWidgetByName(self.Button_chou,"Text_free")
    self.Text_chou = g_seekWidgetByName(self.Button_chou,"Text_chou")
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ)
end

function UIActivityNewTen:getItem()
    g_showItemNotEnough(self.costconfigid)
end
function UIActivityNewTen:drawUI()
    if self.data then
        local index = 0
        self.reward = {}
        self.sinfo = {}
        for i,v in ipairs(self.data.rule) do
            if v.award[1].rewardtype ~= 0 then
                index = index + 1
            end
            table.insert(self.reward,v.award[1])
        end
        for i,v in ipairs(self.reward) do
            if v.rewardtype == 0 then
                self.costconfigid = self.data.rule[index + 1].condition[1]
                self.costcount = self.data.rule[index + 1].condition[2]
                break
            end
        end
        self.index = index
        if index == #self.reward then
            self.costconfigid = self.data.rule[index].condition[1]
            self.costcount = self.data.rule[index].condition[2]
        end

        -- self.sinfo = self.data.sinfo
        -- self.costconfigid = self.data.costconfigid
        -- self.costcount = self.data.costcount
        self.sinfo.des = self.data.des
        self.sinfo.endimte = self.data.endtime
        self:drawList()
    else
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ)
    end

end

function UIActivityNewTen:drawList()
    if self.isPlaying  then
        return 
    end
    local count = 1
    self.foolr = {}
    self.costItem = {}
    self.shopData = {}
    for i,v in ipairs(self.reward) do
    	local index = 0
    	if i <= 10 and i >= 7 then
	        index = 4
            self.foolr[4] = self.foolr[4] or {}
	    elseif i <= 6 and i >= 4 then
	    	self.foolr[3] = self.foolr[3] or {}
            index = 3
    	elseif i <= 3 and i>= 2 then
            self.foolr[2] = self.foolr[2] or {}
             index = 2
    	else
            self.foolr[1] = self.foolr[1] or {}
            index = 1
    	end
        table.insert( self.foolr[index],v)
    end
    dump(self.costconfigid)
    g_createClickIcon(self.Image_have_coin,self.costconfigid,self)
    if self.index == 0 then
        self.Text_free:show()
        self.Image_item:hide()
        self.Text_chou:hide()
    else
        self.Text_free:hide()
        self.Image_item:show()
        self.Text_chou:show()
        g_loadTextureByCode(self.Image_item,"res/icon/Item/item_"..self.costconfigid..".png",self)
        self.Text_item_num:setString(self.costcount)
    end
    self.Text_have_des:setString(g_getBigNumString(ItemCache.getItemCount(self.costconfigid)))
    self.items = {}
    for i,v in ipairs(self.foolr) do
        local layout = self.panel_rolling[i]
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
                -- Image_down:loadTexture("ui_activitysupportfloor_4.png",1)
            end
            local panel_item = g_seekWidgetByName(item,"Panel_item")
            panel_item:removeAllChildren()
            local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
            local Image_got = g_seekWidgetByName(item,"Image_got"):hide()           
            item.Image_select = Image_select
            item.award = v_
            item.pos = count
            count = count + 1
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
            if v_.rewardtype ~= 0 then
                Image_got:show()
            else
                table.insert(self.items,item  )
            end
            
        end
    end
    for i,v in ipairs(self.items) do
        v.index = i
    end
    if self.index == 10 then
        self.Text_free:show()
        self.Image_item:hide()
        self.Text_chou:hide()
        self.Text_free:setString(g_getStrById(3501))
        self.Text_free:setFontSize(25)
        g_gray(self.Button_chou)
    end

end

function UIActivityNewTen:playActionOneTime(jumpTime)
	
	self.itemSum = #self.items  --跳转数量
	self.runTime = jumpTime[1] + #self.items*4 -- 跳动次数
	self.curRunTime = self.countIndex --目前跳转的次数
	local maxSpaceTime = 0.05  --最大间隔
	local minSpaceTime = 0.01  --最小间隔
	local lastSpaceNum = #self.items / 2 --最后减慢的格子数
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
	self:lightItemByIndex(self.countIndex)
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

function UIActivityNewTen:endPlayFunc( )
	if self.isPlaying then
		self:stopAllActions()
        local time = 0.5   
		g_scheduleNodeAction(self, function()
			self:lightItemByIndex(self.jumpTime[1] + 1)
            g_award(self.award)
			self.reward = {}
			self.isPlaying = false
            g_not_show_act_reawrd = false
			self.runCurAction = nil
			self.delTime = 0
            self:drawUI()
            self:lightItemByIndex(0)
            if self.data then
            else
                NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ)
            end
		end, time)
	end
end

function UIActivityNewTen:payEndFun()
     g_openDlgWithName("UIArenaBuy", nil, {buyid = 1075})
end

function UIActivityNewTen:runOneTime(curLightIndex, _t, isJump)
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

function UIActivityNewTen:lightItemByIndex(index)
	for i,v in ipairs(self.items) do
		v.Image_select:setVisible(index == i)
	end
end


function UIActivityNewTen:getOne(sender)
    -- self.getIndex = sender.index
    if self.isPlaying then
        return
    end
    if g_server_time >= self.sinfo.endimte then
        g_showTipsById(1841)
        return 
    end  
    if ItemCache.getItemCount(self.costconfigid) < self.costcount then
        g_showItemNotEnough(self.costconfigid)
        return
    end
    if self.data then
        g_not_show_act_reawrd = true
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    else
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_NEWARARED_REQ)
    end
    -- local jumpTime = {}
    -- table.insert(jumpTime,2)
    -- self.countIndex = 1
    -- self:playActionOneTime(jumpTime)
end  

function UIActivityNewTen:update( )
    if self.sinfo and self.sinfo.endimte then
        if g_server_time >= self.sinfo.endimte then
            self.Text_time:setString(g_getStrById(1841))
        else
            local str,senconds,payEnd = g_getTimeLoadString(self.sinfo.endimte)--payEnd 为开启限时购买道具参数
            self.Text_time:setString(str)    
            if payEnd == 1 then
                  --开启限时按钮
                  self.Button_buy:show()
            else

            end
        end
    end
end

function UIActivityNewTen:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.sinfo.des})
end

function UIActivityNewTen:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_GETNEWAWARED_RESP and reader.returncode == 0 then 
        printLog(reader)
        self.reward = {}
        if reader.reward then
            for i,v in ipairs(reader.reward) do
                table.insert(self.reward,v)
            end
        end
        self.index = reader.index
        self.sinfo = reader.sinfo
        self.costconfigid = reader.costconfigid
        self.costcount = reader.costcount
        self:drawList()
    elseif msgId == msg_pb.MSGID_ACTIVITY_NEWARARED_RESP and reader.returncode == 0  then
        local index = reader.index + 1
        local jumpTime = {}
        for i,v in ipairs(self.items) do
            dump(v.pos)
            if index == v.pos then
                table.insert(jumpTime,i)
                break
            end
        end
        if #self.items == 1 then
            g_award(reader)
            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ)
            return
        end
        self.award = reader
        self.jumpTime = jumpTime
        self.award = reader
        self.countIndex = index
        dump(jumpTime)
        dump(self.countIndex)
        self:playActionOneTime(jumpTime)
    elseif msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
        dump("获得奖励")
        -- g_award(reader)
        printLog(reader)
        local index = reader.index + 1
        local jumpTime = {}
        for i,v in ipairs(self.items) do
            dump(v.pos)
            if index == v.pos then
                table.insert(jumpTime,i)
                break
            end
        end
        if #self.items == 1 then
            g_award(reader)
            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETNEWAWARED_REQ)
            return
        end
        self.award = reader
        self.jumpTime = jumpTime
        self.award = reader
        self.countIndex = index
        dump(jumpTime)
        dump(self.countIndex)
        self:playActionOneTime(jumpTime)

	end
end

function UIActivityNewTen:onExit()
	if self.isPlaying then
		g_award(self.award)
         g_not_show_act_reawrd = false
	end
end
return UIActivityNewTen