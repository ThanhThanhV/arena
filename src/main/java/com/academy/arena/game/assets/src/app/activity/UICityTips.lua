local UICityTips = class("UICityTips",UIBase)

function UICityTips:onInit()
    self.csbPath = "res/ccs/UICityTips.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.active = self._args.active
    self.pos = self._args.pos
    dump(self.active)
    self.ListView_btn = g_seekWidgetByName(self._root,"ListView_btn")
    self.Panel_btn = g_seekWidgetByName(self._root,"Panel_btn")
    self.Panel_limit_show = g_seekWidgetByName(self._root,"Panel_limit_show")
    self.rewardTimeSec = g_tab("TAB_GlobleValue",10199,"Value")*60*60 + (g_tab("TAB_GlobleValue",10198,"Value")-1)*24*60*60
    -- if g_manager:find("UICityActivity") then
    --     local view = g_manager:find("UICityActivity")
    --     local ListView_sys = view.nodes.ListView_sys
    --     local btnIndex = 0
    --     for i,v in ipairs(ListView_sys:getChildren()) do
    --         if v:getName() == 'activity_8' then
    --             btnIndex = i
    --         end
    --     end
    --     self.Panel_limit_show:setPositionY(ListView_sys:getPositionY() + ListView_sys:getChildren()[1]:getContentSize().height * (btnIndex ))    
    -- end
    self.worldBossEndtime =  g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value')
    self.auctionStartTime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10324, 'Value')
    self.auctionEndTime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10347, 'Value')
    self.Panel_limit_show:setPositionY(self.pos.y + 45)
    self.timelabel = {}
    self.isGo = {}
    table.sort(self.active, function(a, b)
        if g_tab("TAB_MainReminder",a,"Sequence") ~= g_tab("TAB_MainReminder",b,"Sequence") then
            return g_tab("TAB_MainReminder",a,"Sequence") < g_tab("TAB_MainReminder",b,"Sequence")
        end
    end)
    for i,v in ipairs(self.active) do
        local item = self.Panel_btn:clone()
        local Image_6 = g_seekWidgetByName(item,"Image_6")
        local Image_limit_icon = g_seekWidgetByName(item,"Image_limit_icon")
        local Text_limit_activity_name = g_seekWidgetByName(item,"Text_limit_activity_name")
        local Text_des = g_seekWidgetByName(item,"Text_des")
        local Button_btn = g_seekWidgetByName(item,"Button_btn")
        local Text_limit_time = g_seekWidgetByName(item,"Text_limit_time")
        local data = {
            v,
            Text_limit_time,
            Text_des
        }
        dump(data)
        if v == 11001 then
            Text_limit_activity_name:setString(g_tab("TAB_MainReminder",v,"s_Name") .. g_tab("TAB_UnrealDistance",ContestCache.info.stage,"s_StartTText"))
        else
            Text_limit_activity_name:setString(g_tab("TAB_MainReminder",v,"s_Name"))
        end
        g_setLabelScale(Text_limit_activity_name)
        g_loadTextureByCode(Image_limit_icon,"res/icon/Item/item_"..g_tab("TAB_MainReminder",v,"Icon")..".png",self)
        table.insert( self.timelabel,data )
        Button_btn.JumpId = g_tab("TAB_MainReminder",v,"JumpId")
        self:addTouchEventListenerWithType(Button_btn, handler(self, self.goActibe), nil, 1)
        self.ListView_btn:pushBackCustomItem(item)
    end
    self.nodes.Image_bg:setContentSize(self.nodes.Image_bg:getContentSize().width, self.nodes.Image_bg:getContentSize().height * #self.active)
end

function UICityTips:goActibe(sender)
    g_openUIBySouceType(sender.JumpId)
end

function UICityTips:update()
    for i,v in ipairs( self.timelabel) do
        if v[1] == 5001 then
            if g_server_time -ArenaCache.starTime -  2*3600*24 > 0 and g_server_time -ArenaCache.starTime-2*3600*24 - 3600 * 21 - 5*60 <0  then
                v[3]:setString(g_getStrById(245)..":")
                v[2]:setString(g_getLeaveTimeH((ArenaCache.starTime+2*3600*24 + 3600 * 21 +5*60)-g_server_time))
            end
            if g_server_time -ArenaCache.starTime -  2*3600*24 - 3600 * 21 - 5*60 > 0 and g_server_time -ArenaCache.starTime-2*3600*24 - 3600 * 22 <0  then
                v[3]:setString(g_getStrById(2206))
                v[2]:setString(g_getLeaveTimeH((ArenaCache.starTime+2*3600*24 + 3600 * 22)-g_server_time))
            end
            if g_server_time -ArenaCache.starTime -  5*3600*24 > 0 and g_server_time -ArenaCache.starTime-5*3600*24 - 3600 * 21  -  5*60 <0  then
                v[3]:setString(g_getStrById(245)..":")
                v[2]:setString(g_getLeaveTimeH((ArenaCache.starTime+5*3600*24 + 3600 * 21 +5*60)-g_server_time))
            end
            if g_server_time -ArenaCache.starTime -  5*3600*24 - 3600 * 21  -  5*60 > 0 and g_server_time -ArenaCache.starTime-5*3600*24 - 3600 * 22  <0  then
                v[3]:setString(g_getStrById(2206))
                v[2]:setString(g_getLeaveTimeH((ArenaCache.starTime+5*3600*24 + 3600 * 22)-g_server_time))
            end
        elseif v[1] == 7001 then
            local week = tonumber(os.date("%w",g_server_time))
            if week == 0 then
                week = 7
            end
            local second = tonumber(os.date("%S",g_server_time))
            local hour = tonumber(os.date("%H",g_server_time))
            local minute = tonumber(os.date("%M",g_server_time))
            local s = second + hour*60*60 + minute*60 + (week-1)*24*60*60
            v[3]:setString(g_getStrById(2206))
            v[2]:setString(g_getLeaveTimeH(self.rewardTimeSec - s))
        elseif v[1] == 11001 then
            local time = g_server_time
            local week = tonumber(os.date("%w",time))
            if week == 0 then
                week = 7
            end

            local nowStateData = {}
            local second = tonumber(os.date("%S",time))
            local hour = tonumber(os.date("%H",time))
            local minute = tonumber(os.date("%M",time))

            local nowSecond = second + hour*60*60 + minute*60 + (week-1)*24*60*60

            local datas = g_tabSrc("TAB_UnrealDistance")
            table.sort( datas, function (a,b)
                return a.id < b.id
            end)
            local leaves = 0
            local data = g_tab("TAB_UnrealDistance",ContestCache.info.stage)
            local StartTime = data.StartTime
            local week = math.floor(StartTime/10000) - 1
            local h = math.floor(StartTime/100) %100
            local m = StartTime%100
            local nowStartS = week*24*60*60 + h*60*60 + m*60
            local nextStartS = 0
            if g_tab("TAB_UnrealDistance",ContestCache.info.stage + 1) then
                local info = g_tab("TAB_UnrealDistance",ContestCache.info.stage + 1)
                local sweek = math.floor(info.StartTime/10000) - 1
                local sh = math.floor(info.StartTime/100) %100
                local sm = info.StartTime%100
                nextStartS = sweek*24*60*60 + sh*60*60 + sm*60
            else
                nextStartS = 7*24*60*60
            end
            leaves = nextStartS - nowSecond

            local name = g_tab("TAB_UnrealDistance",tonumber(ContestCache.info.stage),"s_StartTText")
            if v[3] then
                v[3]:setString(g_getStrById(2206))
                v[2]:setString(g_getLeaveTimeH(leaves))
            end
            -- if ContestCache.info.stage == 2 then
            -- elseif ContestCache.info.stage == 4 then
            -- 
            -- elseif ContestCache.info.stage == 5 then

            -- elseif ContestCache.info.stage == 6 then

            -- end
        elseif v[1] == 13003 then
            if g_server_time < TopCompetitionCache.final.start_time then
                v[3]:setString(g_getStrById(245)..":")
                v[2]:setString(g_getLeaveTimeH(TopCompetitionCache.final.start_time - g_server_time + g_init_zone_time))
            elseif g_server_time < g_getAppointTimestamp(59, 35,20) then
                v[3]:setString(g_getStrById(2206))
                v[2]:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 35,20) - g_server_time))
            else
                v[3]:setString(g_getStrById(1201))
                v[2]:setString('')
            end
        elseif v[1] == 32 then
            if g_server_time < self.worldBossEndtime then
                v[2]:setString(g_getLeaveTimeH(self.worldBossEndtime - g_server_time))
                v[3]:setString(string.split( g_getStrById(1045),"%")[1])
            end    
        elseif v[1] == 33 then
            if g_server_time > self.auctionStartTime and g_server_time < self.auctionEndTime then
                 v[2]:setString(g_getLeaveTimeH(self.auctionEndTime - g_server_time))
                v[3]:setString(g_getStrById(823)..":")
            end       
        end
    end
end

return UICityTips