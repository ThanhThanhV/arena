local UIWelfareGoldCard = class("UIWelfareGoldCard",ActBase)

function UIWelfareGoldCard:uiInit()
    self.csbPath = 'res/ccs/UIWelfareGoldCard.csb'
    self:createNode()
    self.silData = self:formatGmdata(ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1009, 1))
    self.golData = self:formatGmdata(ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1009, 2))
    self.Text_activates = {}
end

function UIWelfareGoldCard:formatGmdata(data)
    local fdata = {}
    fdata.outside = data.outside
    fdata.inside = data.inside
    fdata.picture = data.picture
    fdata.gmid = data.gmid
    fdata.delayday = data.delayday
    fdata.activityid = data.activityid
    fdata.starttime = data.starttime
    fdata.endtime = data.endtime
    fdata.rule = {}
    fdata.progress = 0
    fdata.condition = 98
    fdata.statsDay = 0
    fdata.day = 0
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
            table.insert( data.award, award )
        end
        data.ruletype = v.ruletype
        if data.ruletype == 1033 or data.ruletype == 1001 then
            fdata.progress = v.progress
        end
        if data.ruletype == 1002   and data.rewardstatus > 0 then
            fdata.statsDay = fdata.statsDay + 1 -- 已领取
        end     
        data.condition = {}
        for _i,_v in ipairs(v.condition) do
            local condition = _v
            if  (data.ruletype ~= 1033 or data.ruletype ~= 1001) and _i == 1 and i == 1 then
                fdata.condition = _v
            end
            if fdata.picture == 1 then
                if  data.ruletype ~= 1033 and data.ruletype ~= 1001 and _v ~= 0 and v.progress >= _v   then
                    fdata.day = fdata.day + 1 -- 可领取
                end    
            elseif fdata.picture == 2 then
                if  data.ruletype ~= 1033 and data.ruletype ~= 1001 and  _i == 1 and _v ~= 0 and v.progress >= _v   then
                    fdata.day = fdata.day + 1 -- 可领取
                end        
            end
            table.insert( data.condition, condition )
        end
        data.progress = v.progress
        data.subid = v.subid
        table.insert( fdata.rule, data )
    end
    return fdata
end

function UIWelfareGoldCard:FormatUnixTime2Date(unixTime)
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

function UIWelfareGoldCard:drawUI()
    local datas = {}
    table.insert(datas, {panel = self.nodes.Panel_main_silver, data = self.silData})
    table.insert(datas, {panel = self.nodes.Panel_main_gold, data = self.golData})
    for i,v in ipairs(datas) do
        local Panel_recharge = g_seekWidgetByName(v.panel, 'Panel_recharge')
        local Panel_draw = g_seekWidgetByName(v.panel, 'Panel_draw')
        if v.data.progress >= v.data.condition and v.data.progress ~= 0 then
            Panel_recharge:hide()
            Panel_draw:show()
            local Text_day = g_seekWidgetByName(v.panel, 'Text_day')
            local Text_expire = g_seekWidgetByName(v.panel, 'Text_expire')
            local Button_draw = g_seekWidgetByName(v.panel, 'Button_draw')
            local time = self:FormatUnixTime2Date(v.data.starttime) 
            local newHour = time.hour
            local newMin = time.minute
            local newSecond = time.second
            local starTime = os.time() - newHour*3600-newMin*60-newSecond - (math.max( 0,v.data.day-1 ))*24*3600
            Text_day:setString(string.format(g_getStrById(1986), v.data.statsDay))
            Text_expire:show()
            Button_draw.data = v.data
            self:addTouchEventListenerWithType(Button_draw,handler(self,self.getAward))
            if v.data.day <= v.data.statsDay then
                g_gray(Button_draw)
            end
        else
            Panel_recharge:show()
            Panel_draw:hide()
            local LoadingBar_1 = g_seekWidgetByName(v.panel, 'LoadingBar_1')
            local Text_now = g_seekWidgetByName(v.panel, 'Text_now')
            local Text_activate = g_seekWidgetByName(v.panel, 'Text_activate')
            local Button_charge = g_seekWidgetByName(v.panel, 'Button_charge')
            LoadingBar_1:setPercent(v.data.progress/v.data.condition *100) 
            Text_now:setString(string.format( g_getStrById(1708),v.data.progress * 10 ))
            local condition = v.data.condition
            if v.data.rule[1].ruletype == 1033 then
                condition = condition * 10
            end
            self.Text_activates[i] = self.Text_activates[i] or g_createRichLabelByCopy(Text_activate,string.format( g_getStrById(4399),condition ))
            -- Text_activate:setString(string.format( g_getStrById(1709),condition ))
            self:addTouchEventListenerWithType(Button_charge,handler(self,self.pay))
        end
    end
    self:addTouchEventListenerWithType(self.nodes.Button_source,handler(self,self.openView))
end    

function UIWelfareGoldCard:openView( ... )
    local aviewbase = self.aviewbase
    g_closeActivityView()
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 2, aviewbase = aviewbase},9999)
end

function UIWelfareGoldCard:pay()
    local aviewbase = self.aviewbase
    g_closeActivityView()
    g_checkActivityOpenJump(ActBase.RULE_1033)
end

function UIWelfareGoldCard:getAward(sender)
    self.carddata = sender.data
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = sender.data.gmid
    reader.index = sender.data.rule[sender.data.statsDay+2].index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIWelfareGoldCard:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
        if self.carddata then
            for i,v in ipairs(self.carddata.rule) do
                if v.index == reader.index then
                    v.rewardstatus = reader.rewardstatus
                    self.carddata.statsDay = self.carddata.statsDay + 1
                    self:drawUI()
                    break
                end
            end
            self.carddata = nil
        end
    end
end

function UIWelfareGoldCard:update()
    local datas = {}
    table.insert(datas, {panel = self.nodes.Panel_main_silver, data = self.silData})
    table.insert(datas, {panel = self.nodes.Panel_main_gold, data = self.golData})
    for i,v in ipairs(datas) do
        local time = g_getAppointTimestamp(59, 59, 23) + (30 - v.data.rule[2].progress) * 24 * 60 * 60
        local str,senconds = g_getTimeLoadString(time)
        local Text_expire = g_seekWidgetByName(v.panel, 'Text_expire')
        Text_expire:setString(str)
    end
end

return UIWelfareGoldCard