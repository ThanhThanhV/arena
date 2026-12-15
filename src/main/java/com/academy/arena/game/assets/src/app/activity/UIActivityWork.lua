--开工福利
local UIActivityWork = class('UIActivityWork', ActBase)

function UIActivityWork:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityWork.csb'
    self:createNode()

	self.day = self:FormatUnixTime2Date(g_server_time)
    -- self.week = self:getWeek_comm(self.day["year"],self.day["month"],self.day["day"])
    self.week = tonumber(os.date("%w",g_server_time))
    if self.week  == 0 then
        self.week = 7
    end
	print("--------------------------",self.gmid,self.week)
	-- printLog(ActivityCache.datacaches[self.gmid])
end

function UIActivityWork:drawUI()
	local str1 = 1
    local str2 = 1
    local day
    local str1_time
    if self.week > 1 then
        day = self.day["day"] + 6 - self.week
    else
        day = self.day["day"] - 2
    end
    str1_time = os.time({year =self.day["year"], month = self.day["month"], day = day})
    str1 = os.date("%Y",str1_time) .. g_getStrById(2031) .. os.date("%m",str1_time) .. g_getStrById(1041) .. os.date("%d",str1_time) .. g_getStrById(1042)

    str2_time = os.time({year =self.day["year"], month = self.day["month"], day = day + 2})
    str2 = os.date("%Y",str2_time) .. g_getStrById(2031) .. os.date("%m",str2_time) .. g_getStrById(1041) .. os.date("%d",str2_time) .. g_getStrById(1042)

    print("--------------------str1",str1,day)
	self.nodes.Text_time:setString(g_getStrById(1327) .. string.format(g_getStrById(2030),str1,str2))
    if string.find(FAXINGNAME,"obt") then
        self.nodes.Text_time:setString(os.date("%d/%m/%Y",str1_time)..'-'..os.date("%d/%m/%Y",str2_time))
    end 
    local egg = {"Image_blue_egg","Image_violet_egg","Image_orange_egg"}
    -- print()
	for i,v in ipairs(self.data.rule) do
        dump(v)
		local Text_diamond = g_seekWidgetByName(self._root,"Text_diamond_"..i)
		local Text_explore = g_seekWidgetByName(self._root,"Text_explore_"..i)
		local Panel_effect = g_seekWidgetByName(self._root,"Panel_effect_"..i)
		local Image_overdue = g_seekWidgetByName(Panel_effect,"Image_overdue")
        local Panel_effect_get = g_seekWidgetByName(self._root,"Panel_effect_get_"..i)
        Panel_effect_get:removeAllChildren()
        Image_overdue:hide()
        if v.rewardstatus == 0 then
            -- Image_overdue:hide()
            g_seekWidgetByName(Panel_effect,egg[i]):show()
            if v.progress >= v.condition[1]  then
                Image_overdue:hide()
                local effect  = GameEffect.createEffect(self,4,118,nil,nil,false)    
                effect:addTo(Panel_effect_get)
                effect:setPosition(Panel_effect_get:getContentSize().width/2,Panel_effect_get:getContentSize().height/2)
                effect:setAnimation(0,"animation"..i,true)
                -- Panel_effect_get.effect = effect
                g_seekWidgetByName(Panel_effect,egg[i]):hide()
            end
            -- Image_overdue:loadTexture("ui_activitywork_"..7 .. ".png",1)
        elseif v.rewardstatus == 1 then
            Image_overdue:show()
            Image_overdue:loadTexture("ui_activitywork_"..7 .. ".png",1)
            g_seekWidgetByName(Panel_effect,egg[i]):show()
        elseif v.rewardstatus == 2 then
            Image_overdue:show()
            Image_overdue:loadTexture("ui_activitywork_"..5 .. ".png",1)
            g_seekWidgetByName(Panel_effect,egg[i]):show()
        end

		Text_diamond:setString(g_tab("TAB_Item",v.award[1].configid,"s_Name") .. "*" .. v.award[1].count)
		Text_explore:setString(g_tab("TAB_Item",v.award[2].configid,"s_Name") .. "*" .. v.award[2].count)

		Panel_effect.index = v.index
        Panel_effect.rewardstatus = v.rewardstatus
		self:addTouchEventListenerWithType(Panel_effect, handler(self, self.btnGet))
	end
end

function UIActivityWork:FormatUnixTime2Date(unixTime)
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

function UIActivityWork:getWeek_comm(y,m,d)
    if m == 1 or m == 2 then
        m = m + 12
        y = y - 1  
    end
    local m1,_ = math.modf(3 * (m + 1) / 5)
    local m2,_ = math.modf(y / 4)
    local m3,_ = math.modf(y / 100)
    local m4,_ = math.modf(y / 400)
 
    local iWeek = (d + 2 * m + m1 + y + m2 - m3  + m4 ) % 7
    local weekTab = {
        ["0"] = 1,
        ["1"] = 2,
        ["2"] = 3,
        ["3"] = 4,
        ["4"] = 5,
        ["5"] = 6,
        ["6"] = 7,
    }
    return weekTab[tostring(iWeek)] 
end

function UIActivityWork:btnGet(sender)
    if sender.rewardstatus ~= 0 then
        return
    end
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

return UIActivityWork