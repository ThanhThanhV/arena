local UIWelfareSilverCard = class("UIWelfareSilverCard",ActBase)

function UIWelfareSilverCard:uiInit()
	self.csbPath = 'res/ccs/UIWelfareSilverCard.csb'
	self:createNode()
	-- self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    -- self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showDetails))
    local data = ActivityCache.datacaches[self.gmid]

    self.data = {}
    self.data.outside = data.outside
    self.data.inside = data.inside
    self.data.picture = data.picture
    self.data.gmid = data.gmid
    self.data.delayday = data.delayday
    self.data.activityid = data.activityid
    self.data.starttime = data.starttime
    self.data.endtime = data.endtime
    self.data.rule = {}
    self.progress = 0
    self.condition = 98
    self.statsDay = 0
    self.day = 0
    for i,v in ipairs(data.rule) do
        local data = {}
        data.index = v.index
        data.rewardstatus = v.rewardstatus
        data.award = {}
        
        for _i,_v in ipairs(v.award) do
            local award = {}
            award.rewardtype = _v.rewardtype
            award.configid = _v.configid
            award.count = _v.count
            -- data.award = award
            table.insert( data.award, award )
        end
        data.ruletype = v.ruletype
        if data.ruletype == 1033 or data.ruletype == 1001 then
            self.progress = v.progress
        end
        if data.ruletype == 1002   and data.rewardstatus > 0 then
            self.statsDay = self.statsDay + 1
        end    
        data.condition = {}
        for _i,_v in ipairs(v.condition) do
            local condition = _v
            if  (data.ruletype ~= 1033 or data.ruletype ~= 1001) and _i == 1 and i == 1 then
                self.condition = _v
            end
            if  data.ruletype ~= 1033 and data.ruletype ~= 1001 and _v ~= 0 and v.progress >= _v   then
                self.day = self.day + 1 -- 可领取
            end         
            table.insert( data.condition, condition )
        end
        data.progress = v.progress
        data.subid = v.subid
        table.insert( self.data.rule, data )
    end

    self.nodes.Button_back:hide()
end

function UIWelfareSilverCard:FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end
function UIWelfareSilverCard:openView( ... )
    -- g_closeDlgWithName(self.aviewbase.__cname)
    local aviewbase = self.aviewbase
    g_closeActivityView()
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 2, aviewbase = aviewbase},9999)
end
function UIWelfareSilverCard:drawUI()
    -- dump(self.data)
    UIBase:addTouchEventListenerWithType(self.nodes.Button_source,handler(self,self.openView))
    self.nodes.Text_dily:setString(string.format( g_getStrById(1705),self.data.rule[10].award[1].count ))
    self.nodes.Text_continued:setString( g_getStrById(1706))
    print(self.condition)
    print(self.progress)
    self.nodes.Image_received:hide()
    if self.progress >= self.condition and self.progress ~= 0 then
        self.nodes.Panel_recharge:hide()
        self.nodes.Panel_draw:show()
        local time = self:FormatUnixTime2Date(self.data.starttime) 
        local newHour = time.hour
        local newMin = time.minute
        local newSecond = time.second
        local starTime = os.time() - newHour*3600-newMin*60-newSecond - (math.max( 0,self.day-1 ))*24*3600
        local nitem = G_ItemAll:icon({configid = self.data.rule[10].award[1].configid, netData = self.data.rule[10].award[1]})
        self.nodes.Panel_reward:addChild(nitem)
        self.nodes.Text_day:setString(string.format(g_getStrById(1986), self.statsDay))
        self.nodes.Text_expire:show()
        -- self.nodes.Text_expire:setString(string.format( g_getStrById(1712),os.date("%m.%d", starTime),os.date("%m.%d", starTime+(30)*24*3600-1) ))
        self:addTouchEventListenerWithType(self.nodes.Button_draw,handler(self,self.getAward))
        if self.day <= self.statsDay then
            -- g_gray(self.nodes.Button_draw)
            self.nodes.Button_draw:hide()
            self.nodes.Image_received:show()
        end
    else
        self.nodes.Panel_recharge:show()
        self.nodes.Panel_draw:hide()
        self.nodes.LoadingBar_strip:setPercent(self.progress/self.condition *100) 
        self.nodes.Text_now:setString(string.format( g_getStrById(1708),self.progress ))
        self.nodes.Text_activate:setString(string.format( g_getStrById(1709),self.condition ))
        self:addTouchEventListenerWithType(self.nodes.Button_charge,handler(self,self.pay))
    end
    
end    

function UIWelfareSilverCard:pay()
    local aviewbase = self.aviewbase
    g_closeActivityView()
    -- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3, aviewbase = aviewbase},9999)
    g_checkActivityOpenJump(ActBase.RULE_1033)
end

function UIWelfareSilverCard:getAward()
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.gmid
    reader.index = self.data.rule[self.statsDay+2].index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIWelfareSilverCard:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if self.statsDay then
            for i,v in ipairs(self.reader.rule) do
                if v.index == reader.index then
                    v.rewardstatus = reader.rewardstatus
                    -- g_award(reader)
                    self.statsDay = self.statsDay + 1
                    self:drawUI()
                    break
                end
            end
        end
    end
    
end

function UIWelfareSilverCard:update()


    local time = g_getAppointTimestamp(59, 59, 23) + (30 - self.data.rule[2].progress) * 24 * 60 * 60
    -- self.nodes.Text_expire:setString(g_getLeaveTimeH(time))
    local str,senconds = g_getTimeLoadString(time)
    self.nodes.Text_expire:setString(str)
    
    -- if g_server_time >= self.data.endtime then
    --     self.nodes.Text_expire:setString(g_getStrById(1841))
    -- else
        -- 
        -- g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) - g_server_time + (30- self.data.rule[2].progress) * 24 * 60 * 60)
        
    

end

return UIWelfareSilverCard