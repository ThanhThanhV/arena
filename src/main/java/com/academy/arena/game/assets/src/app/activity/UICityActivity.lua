local UICityActivity = class('UICityActivity', UIBase)

function UICityActivity:onInit()
    self.csbPath = 'res/ccs/UICityActivity.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_retract_out, handler(self, self.zoomChargeArea))
    self:addTouchEventListenerWithType(self.nodes.Button_retract_in, handler(self, self.zoomChargeArea))
    self.arenaTime1 = ArenaCache.starTime + 2 * 3600 * 24 + 21 * 3600 + 5 * 60
    self.arenaTime2 = ArenaCache.starTime + 5 * 3600 * 24 + 21 * 3600 + 5 * 60
    self.initLimitArena = 0
    self._g_server_time = g_server_time
    self:retain()
    self.worldBossEndtime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value')
    self.auctionStartTime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10324, 'Value')
    self.auctionEndTime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10347, 'Value')
    g_itemnodes_cp = {
        Panel_item = self.nodes.Panel_item,
        ItemDuelCard = self.nodes.Panel_duelcard,
        ItemEquip = self.nodes.Panel_equip,
        ItemGoldEquip = self.nodes.Panel_goldequip,
        ItemHero = self.nodes.Panel_hero,
        ItemShards = self.nodes.Panel_shards,
        ItemShow = self.nodes.Panel_show,
        Panel_skill = self.nodes.Panel_skill,
        ItemImprint = self.nodes.Panel_imprint,
        Skill = self.nodes.Panel_skill
    }

    local initY = self.nodes.ListView_recharge:getPositionY() - self.nodes.ListView_recharge:getContentSize().height / 2
    self.nodes.Button_retract_in:setPositionY(initY)
    self.nodes.Button_retract_out:setPositionY(initY)

    self.nodes.Button_retract_out:hide()
    self.nodes.Button_retract_in:hide()
    self.FirstBigImage = {
        "activity_19.png", "activity_48.png", "activity_49.png"
    }
    self.arenaBtn = nil
    self.fightTimeSec = g_tab("TAB_GlobleValue", 10197, "Value") * 60 * 60 +
        (g_tab("TAB_GlobleValue", 10196, "Value") - 1) * 24 * 60 * 60
    self.rewardTimeSec = g_tab("TAB_GlobleValue", 10199, "Value") * 60 * 60 +
        (g_tab("TAB_GlobleValue", 10198, "Value") - 1) * 24 * 60 * 60
    self:initTimeAct()

    self.ostime = string.split(os.date("%w %H", g_server_time), ' ') --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
    if g_is_ios_check then
    else
        if g_player.lv >= g_tab('TAB_Adventure', 6, 'OpenLv') and g_player.svropenday >= g_tab('TAB_Adventure', 6, 'SeverTime')
            and tonumber(self.ostime[1]) > 0 and (tonumber(self.ostime[1]) % 2) == 0 then --22:00 结算   -- 8:00 开启
            self.endtimes = {
                { status = 0, times = g_getAppointTimestamp(0, 0, 8) },
                { status = 0, times = g_getAppointTimestamp(0, 0, 22) }
            }
        end
    end
    self.ArenaHighCacheState = ArenaHighCache.stage or 0
end

function UICityActivity:update()
    for i, v in pairs(DlgManager[DlgManager._view]:getChildren()) do
        if v.__cname == 'UICity' or v.__cname == 'UICityActivity' or v.uType == 'AViewBase' or v.uType == 'ActBase' or
            v.__cname == "UIHookExp" then
        else
            return self:hide()
        end
    end

    for i, v in pairs(DlgManager[DlgManager._ui]:getChildren()) do
        if v.__cname == 'UICity' or v.__cname == 'UICityActivity' or v.uType == 'AViewBase' or v.uType == 'ActBase' or
            v.__cname == "UIHookExp" then
        else
            return self:hide()
        end
    end

    self:show()
    if not g_manager:find("UICity") then
        g_openDlgWithName("UICity", DlgManager._view)
    end
    -- self.isOpenArena = false

    if g_player.lv >= g_tab("TAB_Source", 8, 'NeedPlayerLv') then
        if not self.isOpenArena and g_server_time - ArenaCache.starTime - 2 * 3600 * 24 > 0 and
            g_server_time - ArenaCache.starTime - 2 * 3600 * 24 - 3600 * 22 < 0 then
            self.isOpenArena = true
            if self.initLimitArena == 0 and not self.arenaBtn and not g_manager:find("UIGuildTask") then
                self:initTimeAct()
            end
        end
        if self.isOpenArena and g_server_time - ArenaCache.starTime - 5 * 3600 * 24 > 0 and
            g_server_time - ArenaCache.starTime - 5 * 3600 * 24 - 3600 * 22 < 0 then
            self.isOpenArena = false
            if self.initLimitArena == 0 and not self.arenaBtn and not g_manager:find("UIGuildTask") then
                self:initTimeAct()
            end
        end
        if self.ArenaHighCacheState ~= 0 and ArenaHighCache.stage == 0 and self.arenaBtn then
            self.ArenaHighCacheState = 0
            self.arenaBtn:removeFromParent()
            self.arenaBtn = nil
            self:initTimeAct()
        end
        if self.isOpenArena == false and self.initLimitArena == 1 and not self.arenaBtn and
            not g_manager:find("UIGuildTask") then
            self.initLimitArena = 2
            self:initTimeAct()
        end
    end

    if g_tab("TAB_GlobleValue", 10215, "Value") and g_player.lv >= g_tab("TAB_GlobleValue", 10215, "Value") and
        g_player.svropenday > g_tab("TAB_GlobleValue", 10216, "Value") then
        if not self.isOpenContest and
            (
            ContestCache.info.stage == 2 or ContestCache.info.stage == 4 or ContestCache.info.stage == 5 or
                ContestCache.info.stage == 6) then -- 报名
            if ContestCache.info.stage == 6 and ContestCache.info.opp_serverid == 0 then
            elseif ContestCache.info.stage == 4 and ContestCache.info.enrolled == 0 then
            elseif ContestCache.info.stage == 5 and ContestCache.info.enrolled == 0 then
            else
                self.isOpenContest = true
                if not g_manager:find("UIGuildTask") then
                    self:initTimeAct()
                end
            end
        end
        if (ContestCache.info.stage == 1 or ContestCache.info.stage == 3) and self.isOpenContest then
            self.isOpenContest = false
            self:initTimeAct()
        end
    end

    if g_tab("TAB_GlobleValue", 10166, "Value") and g_player.lv >= g_tab("TAB_GlobleValue", 10166, "Value") and
        g_player.svropenday > g_tab("TAB_GlobleValue", 10167, "Value") then
        local week = tonumber(os.date("%w", g_server_time))
        if week == 0 then
            week = 7
        end
        local second = tonumber(os.date("%S", g_server_time))
        local hour = tonumber(os.date("%H", g_server_time))
        local minute = tonumber(os.date("%M", g_server_time))
        local s = second + hour * 60 * 60 + minute * 60 + (week - 1) * 24 * 60 * 60
        if s >= self.fightTimeSec and s < self.rewardTimeSec and not g_manager:find("UIGuildTask") then
            if self.raceMainStatus ~= 1 then
                self.raceMainStatus = 1
                self:initTimeAct()
            end
        elseif s >= self.rewardTimeSec and not g_manager:find("UIGuildTask") then
            if self.raceMainStatus ~= 2 then
                self.raceMainStatus = 2
                self:initTimeAct()
            end
        end
    end

    if g_tab("TAB_Source", 163, 'NeedPlayerLv') and g_player.lv >= g_tab("TAB_Source", 163, 'NeedPlayerLv') then
        if TopCompetitionCache.openday then
            if TopCompetitionCache.openday >= g_tab('TAB_StageSeason', 4, 'StartTime') and
                TopCompetitionCache.openday <= g_tab('TAB_StageSeason', 4, 'FinishTime') then
                if g_server_time <= g_getAppointTimestamp(59, 35, 20) then
                    if self.chamFinalStatus ~= 1 then
                        self.chamFinalStatus = 1
                        self:initTimeAct()
                    end
                else
                    if self.chamFinalStatus ~= 2 then
                        self.chamFinalStatus = 2
                        self:initTimeAct()
                    end
                end
            end
        end
    end
    if g_is_ios_check then
        return
    end
    if g_server_time < self.worldBossEndtime and not self.isworldBoss then
        self.isworldBoss = true
        self:initTimeAct()
    end
    if g_server_time > self.auctionStartTime and not self.isauction and g_server_time < self.auctionEndTime then
        self.isauction = true
        self:initTimeAct()
    end
    if self.endtimes then
        for i, v in ipairs(self.endtimes) do
            if v.status == 0 and g_server_time >= v.times then
                v.status = 1
                PushManager.push()
                NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_OPEN_REQ)
            end
        end
    end

    if (string.find(FAXINGNAME,"moya") or FAXINGNAME == 'moya') and self.nodes.Text_time then
        local fortime = string.split(os.date("%Y %m %d %X", g_server_time), ' ')
        self.nodes.Text_time:setString(fortime[2] .. '/' .. fortime[3] .. '/' .. fortime[1] .. '/' .. fortime[4])
    end

    self:refActEndtime()
end

--活动时间
function UICityActivity:refActEndtime()
    if not self.timelist then
        self.timelist = {
            {
                panel = self.nodes.ListView_activity,
                actid = {
                    {
                        id = ActBase.ACTID6007,
                        func = UIWelfareOver.getActExitTimes,
                        pic = 1
                    },
                    {
                        id = ActBase.ACTID499,
                        func = UIActivityLimit.getActExitTimes,
                        pic = 1
                    },
                    {
                        id = ActBase.ACTID1032,
                        func = UIFeedback.getActExitTimes,
                        pic = 1
                    },
                    {
                        id = ActBase.ACTID1025,
                        func = UIActivityExtra.getActExitTimes,
                        pic = 12
                    },
                    {
                        id = ActBase.ACTID7003,
                        func = CompetitionCache.getActAllHeroTimes,
                        pic = 1
                    },
                    {
                        id = ActBase.ACTID1018,
                        func = UIActivityWind.getActExitTimes,
                        pic = 1
                    },
                    {
                        id = ActBase.ACTID6001,
                        func = UIActivityTitleTrial.getActExitTimes,
                        pic = 1
                    },
                    -- {
                    -- 	id = ActBase.ACTID1035,
                    -- 	func = UIWelfareOverNew.getActExitTimes,
                    -- 	pic = 1
                    -- },
                }
            },
            {
                panel = self.nodes.ListView_activity,
                actid = {

                }
            }
        }
    end
    if self._g_server_time and g_server_time and g_server_time > self._g_server_time then --优化效率
        self._g_server_time = g_server_time
        for s, side in ipairs(self.timelist) do
            for a, act in ipairs(side.actid) do
                for p, Panel_activity in ipairs(side.panel:getChildren()) do
                    if Panel_activity.tabDesp.Activityid == act.id and Panel_activity.tabDesp.Photoid == act.pic then
                        if act.func then
                            local gmdata = ActivityCache.getGmdataByPicidAndActid(act.id, act.pic)
                            local endtime = act.func(gmdata)
                            if endtime > 0 then
                                g_seekWidgetByName(Panel_activity, 'Text_activity_times'):setString(g_getTimeLoadString(endtime
                                    , 1, true))
                            else
                                if g_seekWidgetByName(Panel_activity, 'Text_activity_times'):getString() ~= '' then --时间到了
                                    self:drawEventsAct() --重绘按钮
                                    return
                                end
                                g_seekWidgetByName(Panel_activity, 'Text_activity_times'):setString('')
                            end
                        else
                            g_seekWidgetByName(Panel_activity, 'Text_activity_times'):setString('')
                        end
                        break
                    end
                end
            end
        end
        if CompetitionCache.getActAllHeroOutView() then
            self:drawEventsAct()
        end
    end
end

--活动数据Cache更新完调用
function UICityActivity:formatEventsAct()
    self.outsideList = {}
    self.tabrange    = { 200, 500, 700 } -- 小于200(上方活动) 小于500(..) 小于700(右边充值)
    self.tabnum      = 0
    for i, v in ipairs(ActivityCache.actlist) do
        local gmdata = ActivityCache.datacaches[v.gmid]
        if not gmdata then
            print('活动数据不存在 gmid:', v.gmid, v.activityname)
        else
            local activityid = gmdata.activityid
            local picture = gmdata.picture
            local isopen = true
            if gmdata.sinfo ~= nil then
                if gmdata.sinfo.status ~= 1 then --活动已关闭
                    isopen = false
                end
                activityid = gmdata.sinfo.activityid
                picture = gmdata.sinfo.picture
            end
            if isopen and gmdata and ActivityCache.getActivityOpen(activityid, picture) then
                for i_, v_ in ipairs(self.tabrange) do
                    if v.outside < v_ then
                        if not self.outsideList[v_] then
                            self.outsideList[v_] = {}
                        end
                        if not self.outsideList[v_][v.outside] then
                            self.outsideList[v_][v.outside] = { outside = v.outside, list = {} }
                        end
                        self.tabnum = self.tabnum + 1
                        table.insert(self.outsideList[v_][v.outside].list, v)
                        break
                    end
                end
            end
        end
    end
    self:addSnagFunction()
end

-- 非活动，特定功能按钮
function UICityActivity:addSnagFunction()

    if GAME_NAME == "xiyou" then
    else
        local _side = 3
        for i, v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
            if v.Difference == 2 and g_player.lv >= 30 then --急速养成
                local td = table.clone(v)
                td.snag = true
                if not self.outsideList[self.tabrange[_side]] then
                    self.outsideList[self.tabrange[_side]] = {}
                end
                if not self.outsideList[self.tabrange[_side]][v.Activityid] then
                    self.outsideList[self.tabrange[_side]][v.Activityid] = { outside = v.Activityid, list = {} }
                end
                td.func = RechargeCache.reddotBargaingift
                table.insert(self.outsideList[self.tabrange[_side]][v.Activityid].list, td)
            end
        end
    end
    local _side = 1
    for i, v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
        if v.Difference == 1 and RechargeCache.openGiftList[RechargeCache.RECHANGE_6] and
            #RechargeCache.openGiftList[RechargeCache.RECHANGE_6] > 0 then --限时礼包
            if UIActivityLimit.getActExitTimes() > 0 then
                local td = table.clone(v)
                td.snag = true
                if not self.outsideList[self.tabrange[_side]] then
                    self.outsideList[self.tabrange[_side]] = {}
                end
                if not self.outsideList[self.tabrange[_side]][v.Activityid] then
                    self.outsideList[self.tabrange[_side]][v.Activityid] = { outside = v.Activityid, list = {} }
                end
                td.func = RechargeCache.reddotLimitgift
                table.insert(self.outsideList[self.tabrange[_side]][v.Activityid].list, td)
            end
        end
    end
    local _side = 1
    for i, v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
        if v.Difference == 4 and v.LvOpen < g_player.lv then --分享好友
            local td = table.clone(v)
            td.snag = true
            if not self.outsideList[self.tabrange[_side]] then
                self.outsideList[self.tabrange[_side]] = {}
            end
            if not self.outsideList[self.tabrange[_side]][v.Activityid] then
                self.outsideList[self.tabrange[_side]][v.Activityid] = { outside = v.Activityid, list = {} }
            end
            td.func = ActivityCache.reddotInvitePlayer
            table.insert(self.outsideList[self.tabrange[_side]][v.Activityid].list, td)
        end
    end

    local _side = 1
    for i, v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
        if v.Difference == 3 and g_dowload_small_net_data and g_dowload_small_net_data.downurls and
            #g_dowload_small_net_data.downurls > 0 and
            (
            self:ishavedownloadReward() or
                (
                g_dowload_small_net_data and #g_dowload_small_net_data.downurls > 0 and
                    GameUserDefault.getString("is_compressed" .. #g_dowload_small_net_data.downurls) ~= "ok")) then --限时礼包
            local td = table.clone(v)
            td.snag = true
            if not self.outsideList[self.tabrange[_side]] then
                self.outsideList[self.tabrange[_side]] = {}
            end
            if not self.outsideList[self.tabrange[_side]][v.Activityid] then
                self.outsideList[self.tabrange[_side]][v.Activityid] = { outside = v.Activityid, list = {} }
            end
            td.func = ActivityCache.dowloadReward
            table.insert(self.outsideList[self.tabrange[_side]][v.Activityid].list, td)
        end
    end

end

function UICityActivity:ishavedownloadReward()
    return g_player.loadrewarded == 0
end

-- 绘制后台活动按钮
function UICityActivity:drawEventsAct()
    self:formatEventsAct()
    self.nodes.ListView_activity:removeAllChildren()
    self.nodes.ListView_recharge:removeAllChildren()
    for ix, rangenum in pairs(self.tabrange) do
        if self.outsideList[rangenum] then
            local eachOutside = self.outsideList[rangenum]
            local outsidePos = {} --每个主入口位置
            local outsideLifes = {}
            for i, v in pairs(eachOutside) do
                if rangenum == 400 and i <= 399 and i >= 350 then
                    table.insert(outsideLifes, i)
                else
                    table.insert(outsidePos, i)
                end
            end
            table.sort(outsideLifes, function(a, b) --outside排序
                return a < b
            end)
            self.outsideLifesData = {}
            local index1 = outsideLifes[#outsideLifes]
            table.remove(outsideLifes,#outsideLifes)
            local index2 = outsideLifes[#outsideLifes]
            table.remove(outsideLifes,#outsideLifes)
            for i,v in ipairs(outsideLifes) do
                local Odata = eachOutside[v]
                local gmdata = ActivityCache.datacaches[Odata.list[1].gmid]
                table.insert(self.outsideLifesData,gmdata)
            end
            if index1 then
                table.insert(outsidePos,index1)
            end
            if index2 then
                table.insert(outsidePos,index2)
            end
            table.sort(outsidePos, function(a, b) --outside排序
                return a < b
            end)
            for i, v in ipairs(outsidePos) do
                local Panel_activity = self.nodes.Panel_activity:clone()
                local Text_activity_name = g_seekWidgetByName(Panel_activity, 'Text_activity_name')
                local Text_activity_times = g_seekWidgetByName(Panel_activity, 'Text_activity_times')
                local Button_activity = g_seekWidgetByName(Panel_activity, 'Button_activity',
                    handler(self, self.btnEventsTouch), nil, 0.9)
                local Panel_effect_black = g_seekWidgetByName(Panel_activity, 'Panel_effect_black')
                local Panel_effect_up = g_seekWidgetByName(Panel_activity, 'Panel_effect_up')
                Text_activity_times:setString('')
                Button_activity.rangenum = rangenum
                Button_activity:setName('Panel_activity_' .. i) --红点参数
                Panel_activity.clickargs = 'Panel_activity_' .. i --红点参数
                Panel_activity.btn = Button_activity --收放参数
                Panel_activity.eff = Panel_effect_black
                local tabDesp = ActivityCache.getActivityDesp(v, 1) --先找outside主入口，有则是活动中心
                if tabDesp then
                    Button_activity.outside = v
                    Text_activity_name:setString(tabDesp.s_Name)
                    if g_is_ios_check then
                    else
                        Text_activity_name:setColor(g_convertColor(tabDesp.s_ColorId))
                    end
                    local Odata = eachOutside[outsidePos[i]]
                    if Odata.list[1].snag then --非活动固定功能图标
                        self:addReddot(self.__cname, Button_activity, -25, -25, Odata.list[1].func, 1)
                    else
                        self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 1,
                            { outside = v })
                    end
                end
                if not tabDesp then --没找到该活动outside，则是独立活动
                    local Odata = eachOutside[outsidePos[i]]
                    if Odata.list[1].snag then --非活动固定功能图标
                        Button_activity.snag = Odata.list[1]
                        Text_activity_name:setString(Odata.list[1].s_Name)
                        tabDesp = ActivityCache.getActivityDesp(Odata.list[1].Activityid, Odata.list[1].Photoid)
                        self:addReddot(self.__cname, Button_activity, -25, -25, Odata.list[1].func, 1)
                    else --活动入口
                        local gmdata = ActivityCache.datacaches[Odata.list[1].gmid]
                        Button_activity.gmdata = gmdata
                        if( index2 and v == index2) then
                            Panel_activity.outsideList =true
                            Button_activity.outsideList =true
                            Button_activity.outsideLifesData = self.outsideLifesData
                            table.insert(self.outsideLifesData,gmdata)
                            table.sort(self.outsideLifesData,function(a,b)
                                return a.picture > b.picture
                            end)
                        end
                        if gmdata.sinfo ~= nil then
                            Text_activity_name:setString(gmdata.sinfo.activityname)
                            tabDesp = ActivityCache.getActivityDesp(Odata.list[1].activityid, gmdata.sinfo.picture)
                        else
                            Text_activity_name:setString(gmdata.activityname)
                            tabDesp = ActivityCache.getActivityDesp(Odata.list[1].activityid, gmdata.picture)
                        end

                        if tabDesp.Activityid == ActBase.ACTID1011 then --首充每次上线提示
                            self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 3
                                , { outside = v })
                        elseif tabDesp.Activityid == ActBase.ACTID1012 then --每日首充，每天上线提示
                            self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 3
                                , { outside = v })
                        elseif tabDesp.Activityid == ActBase.ACTID6001 then --觉醒试炼上线提示
                            self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 3
                                , { outside = v })
                        elseif tabDesp.Activityid == ActBase.ACTID1025 and tabDesp.Photoid == 12 then
                            dump(v)
                            self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 3
                                , { outside = v })
                        else
                            self:addReddot(self.__cname, Button_activity, -25, -25, ActivityCache.reddotEachActRewards, 1
                                , { gmid = Odata.list[1].gmid })
                        end
                    end
                end
                if tabDesp.Activityid == 6008 then
                    Button_activity:setName('Panel_activity_' .. 6008) --红点参数
                    Panel_activity.clickargs = 'Panel_activity_' .. 6008 --红点参数
                end    
                if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"obt") or string.find(FAXINGNAME, "moya") then
                    g_setLabelScale(Text_activity_name, true)
                end
                Button_activity:loadTextureNormal(g_getdecode('res/icon/UIActivity/activity_' .. tabDesp.Buttonid ..
                    '.png'), 0)
                Button_activity:loadTexturePressed(g_getdecode('res/icon/UIActivity/activity_' ..
                    tabDesp.Buttonid .. '.png'), 0)
                if tabDesp.UpEffectid and tabDesp.UpEffectid > 0 and Panel_effect_up then
                    Panel_effect_up:removeAllChildren()
                    local effect = GameEffect.createEffect(self, 4, tabDesp.UpEffectid, nil, nil, false, true)
                    effect:setPosition(cc.p(Panel_effect_up:getContentSize().width / 2,
                        Panel_effect_up:getContentSize().height / 2))
                    effect:setAnimation(0, "animation_1", true)
                    effect:addTo(Panel_effect_up)
                    Panel_effect_black:removeAllChildren()
                    local effect = GameEffect.createEffect(self, 4, tabDesp.UpEffectid, nil, nil, false, true)
                    effect:setPosition(cc.p(Panel_effect_black:getContentSize().width / 2,
                        Panel_effect_black:getContentSize().height / 2))
                    effect:setAnimation(0, "animation_2", true)
                    effect:addTo(Panel_effect_black)
                elseif tabDesp.Effectid > 0 then
                    Panel_effect_black:removeAllChildren()
                    local effect = GameEffect.createEffect(self, 4, tabDesp.Effectid, nil, nil, false, true)
                    effect:setPosition(cc.p(Panel_effect_black:getContentSize().width / 2,
                        Panel_effect_black:getContentSize().height / 2))
                    effect:setAnimation(0, "animation", true)
                    effect:addTo(Panel_effect_black)
                end
                Panel_activity.tabDesp = tabDesp
                -- dump(tabDesp)
                Panel_activity:setName('Panel_activity_' .. tabDesp.Activityid)
                if Panel_activity.tabDesp.Activityid == 1011 and Panel_activity.tabDesp.Photoid == 1 then
                    g_scheduleNodeAction(Button_activity, function()
                        Button_activity.num = Button_activity.num or 1
                        Button_activity.num = Button_activity.num + 1
                        if Button_activity.num > #self.FirstBigImage then
                            Button_activity.num = 1
                        end
                        Button_activity:loadTextureNormal(g_getdecode('res/icon/UIActivity/' ..
                            self.FirstBigImage[Button_activity.num]), 0)
                        Button_activity:loadTexturePressed(g_getdecode("res/icon/UIActivity/" ..
                            self.FirstBigImage[Button_activity.num]), 0)
                        -- print(Panel_activity.tabDesp.Activityid,"Panel_activity.tabDesp.Activityid")
                    end, 2.0, true)

                end
                if rangenum == 200 then --上边栏活动
                    local modi = (i % 5)
                    if modi == 0 then
                        modi = 5
                    end
                    local posx = (5 - modi) * (Panel_activity:getContentSize().width + 10) -
                        Panel_activity:getContentSize().width / 2 + 45
                    local curh = math.floor((i - 1) / 5) + 1
                    local posy = (1 - curh) * Panel_activity:getContentSize().height
                    Panel_activity:setPosition(cc.p(posx, posy))
                    Panel_activity.initPos = cc.p(posx, posy)
                    self.nodes.ListView_activity:addChild(Panel_activity)
                elseif rangenum == 500 then

                elseif rangenum == 700 then --右边栏充值
                    local posy = (i - 1) * Panel_activity:getContentSize().height
                    Panel_activity:setPosition(cc.p(0, -posy))
                    Panel_activity.initPos = cc.p(0, -posy)
                    self.nodes.ListView_recharge:addChild(Panel_activity)
                end
            end
        end
    end
    if self.tabnum > 0 then
        self.nodes.Button_retract_in:show()
        self.nodes.Button_retract_out:hide()
        -- if #self.nodes.ListView_activity:getChildren() < 5 then
        self.nodes.Button_retract_in:setPositionX(self.nodes.Button_retract_out:getPositionX() -
            math.min(#self.nodes.ListView_activity:getChildren(), 5) *
            (self.nodes.Panel_activity:getContentSize().width + 10))
        -- end
    end
    self:activitySpec()
    self:showReddot()
    -- self:openFirstActivity()
end

--登陆弹出
function UICityActivity:openFirstActivity(ifinit)
    g_openfirst_popup = g_openfirst_popup or {}
    for i, actdes in ipairs(g_tabSrc('TAB_ActivityDescribe')) do
        local popkey = 'actpop_' .. actdes.Activityid .. '_' .. actdes.Photoid .. '_' .. g_player.id
        --当前版本需要2个类型。1-仅弹出1次；2-在奖励未领取时，每次登录弹出1次
        if actdes.Popup > 0 and
            (g_player.lv >= actdes.PopLevel and g_player.levelid >= actdes.PopStage and g_player.vipLv >= actdes.PopVip)
            and (actdes.PopType == 2 or actdes.PopType == 1 and GameUserDefault.getString(popkey) == '') then
            -- dump(actdes)
            local inserts = false
            for j, pup in ipairs(g_openfirst_popup) do
                if pup.actdes.Activityid == actdes.Activityid and pup.actdes.Photoid == actdes.Photoid then
                    inserts = true
                    break
                end
            end
            if not inserts then
                local tabinsert = false
                local gmdata = ActivityCache.getGmdataByPicidAndActid(actdes.Activityid, actdes.Photoid)
                if gmdata and not gmdata.sinfo then
                    if actdes.PopParam == 0 then --通用规则，有奖可领取
                        for k, v in ipairs(gmdata.rule) do
                            if v.rewardstatus == 0 and v.progress >= v.condition[1] then
                                table.insert(g_openfirst_popup, { actdes = actdes, open = 0 })
                                tabinsert = true
                                break
                            end
                        end
                    elseif actdes.PopParam == 1 then --八日登录：玩家>=7级，且未领取八日登录的首日奖励时，首次切到主城即弹出八日登录界面，该弹出每次登录仅会弹出1次。若满足等级条件且未领取奖励，则下次登陆还会弹出
                        local rule = gmdata.rule[1]
                        if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
                            table.insert(g_openfirst_popup, { actdes = actdes, open = 0 })
                            tabinsert = true
                        end
                    elseif actdes.PopParam == 2 then --首充：玩家>=10级，且未首充时，首次切到主城即弹出首充界面，该弹出仅会弹出1次，下次登录不再弹出
                        for k, v in ipairs(gmdata.rule) do
                            if ((v.condition[1] == 6 and v.ruletype == ActBase.RULE_1033) or (v.condition[1] == 60 and v.ruletype == ActBase.RULE_1001) )and v.progress == 0 then
                                table.insert(g_openfirst_popup, { actdes = actdes, open = 0 })
                                tabinsert = true
                                break
                            end
                        end
                    elseif actdes.PopParam == 3 then --通用无条件
                        if ActBase.ACTID1042 == actdes.Activityid then
                            local keys = GameUserDefault.getString('remskin_notice_' .. g_player.id)
                            if keys == '' or
                                tonumber(string.split(keys, '~')[2]) ~= tonumber(os.date("%j", g_server_time)) or
                                string.split(keys, '~')[1] ~= 'true' then
                                table.insert(g_openfirst_popup, { actdes = actdes, open = 0 })
                                tabinsert = true
                            end
                        else
                            table.insert(g_openfirst_popup, { actdes = actdes, open = 0 })
                            tabinsert = true
                        end
                    end
                end
                if tabinsert then
                    GameUserDefault.setString(popkey, 'true')
                end
            end
        end
    end
    -- dump(g_openfirst_popup)
    if #g_openfirst_popup > 0 then
        table.sort(g_openfirst_popup, function(a, b)
            if a.actdes.PopupID ~= b.actdes.PopupID then
                return a.actdes.PopupID < b.actdes.PopupID
            end
        end)
        if not g_first_popup_opening then
            for i, v in ipairs(g_openfirst_popup) do
                if v.open == 0 then
                    v.open = 1
                    g_first_popup_opening = true
                    -- 引导中首次弹出 || 主城
                    g_openDlgWithName(ActivityCache.getActivityDesp(v.actdes.Activityid, v.actdes.Photoid).s_activity,
                        DlgManager._tips,
                        { guide = true, activityid = v.actdes.Activityid, picture = v.actdes.Photoid,
                            g_openfirst_popup = true }) --ActBase  -- 全屏活动
                    break
                end
            end
        end
    else
        if not g_hook_time_opend and g_player.lv >= g_tab('TAB_GlobleValue', 10297, 'Value') and
            (g_server_time - g_player.boxaward_time) / 3600 >= g_tab('TAB_GlobleValue', 10298, 'Value') then
            g_openDlgWithName("UIActivityHook")
        end
    end
end

-- 通过ui名字获取活动按钮
-- 只限一级按钮使用
function UICityActivity:getButtonByActui(uiname)
    for i, v in ipairs(self.nodes.ListView_activity:getChildren()) do
        if v.tabDesp.s_activity == uiname then
            return v
        end
    end
    for i, v in ipairs(self.nodes.ListView_recharge:getChildren()) do
        if v.tabDesp.s_activity == uiname then
            return v
        end
    end
end

function UICityActivity:activitySpec(...)
    --历练
    ActivityCache.isOpen1013 = false
    ActivityCache.parameters1013 = {}
    --英雄回退
    ActivityCache.isOpen1039 = false
    ActivityCache.parameters1039 = {}

    for i, v in pairs(ActivityCache.actlist) do
        if v.activityid == ActBase.ACTID1013 then
            ActivityCache.isOpen1013 = true
            if ActivityCache.datacaches[v.gmid] then
                for i_, v_ in ipairs(ActivityCache.datacaches[v.gmid].parameters) do
                    table.insert(ActivityCache.parameters1013, v_)
                end
            end
        end
        if v.activityid == ActBase.ACTID1039 then
            ActivityCache.isOpen1039 = true
            if ActivityCache.datacaches[v.gmid] then
                ActivityCache.parameters1039 = ActivityCache.datacaches[v.gmid]
            end
        end
    end
end

function UICityActivity:btnEventsTouch(sender)
    print('sender.rangenum = ', sender.rangenum)
    if sender.rangenum == 200 then --上边栏活动
        if sender.gmdata then
            local activityid = sender.gmdata.activityid
            local picture = sender.gmdata.picture
            local gmid = sender.gmdata.gmid
            if sender.gmdata.sinfo ~= nil then
                activityid = sender.gmdata.sinfo.activityid
                picture = sender.gmdata.sinfo.picture
                gmid = sender.gmdata.sinfo.gmid
            end
            print('OPEN - ', 'activityid:' .. activityid, 'picture:' .. picture, 'gmid:' .. gmid)
            if self:openOtherView({ activityid = activityid, gmid = gmid }) then
                g_closeActivityView()
            else
                if activityid == ActBase.ACTID6007 or activityid == ActBase.ACTID1002 or activityid == ActBase.ACTID7003 then --独立活动不放到上层的
                    g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, DlgManager._ui,
                        sender.gmdata, 9999) --ActBase
                elseif(sender.outsideList) then
                    g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, nil, sender.outsideLifesData) 
                else
                    g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, nil, sender.gmdata) --ActBase
                end
            end
        elseif sender.outside then
            print('sender.outside', sender.outside)
            local uiname = ActivityCache.getActivityDesp(sender.outside, 1).s_activity
            if uiname == "UIDownloadReward" then
                g_openDlgWithName(uiname, DlgManager._tips, sender.gmdata)
            elseif sender.outside == ActBase.ACTID499 then
                g_openDlgWithName(uiname, nil, { outside = sender.outside }) --AViewBase
            else
                g_openDlgWithName(uiname, DlgManager._ui, { outside = sender.outside }, 9999) --AViewBase
            end
        end
    elseif sender.rangenum == 500 then

    elseif sender.rangenum == 700 then --右边栏充值
        if sender.snag then
            print('sender.snag.Activityid = ', sender.snag.Activityid, 'sender.snag.Photoid =', sender.snag.Photoid)
            g_openDlgWithName(ActivityCache.getActivityDesp(sender.snag.Activityid, sender.snag.Photoid).s_activity)
        elseif sender.gmdata then
            local activityid = sender.gmdata.activityid
            local picture = sender.gmdata.picture
            if sender.gmdata.sinfo ~= nil then
                activityid = sender.gmdata.sinfo.activityid
                picture = sender.gmdata.sinfo.picture
            end
            print('OPEN - ', activityid, picture)
            if activityid == ActBase.ACTID1029 or activityid == ActBase.ACTID1011 or activityid == ActBase.ACTID1012 then
                g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, nil, sender.gmdata) --ActBase  -- 全屏活动
            elseif activityid == ActBase.ACTID1050 and
                (
                FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or
                    FAXINGNAME == "xmt5" or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt")) and
                device.platform ~= "windows" then
                if picture == 3 then
                    for i, v in ipairs(sender.gmdata.rule) do
                        if i >= 2 then
                            for _i, _v in ipairs(v.condition) do
                                if IOS_CHECK_PACK_VERSION == _v and _v ~= 0 then
                                    sdk_openUrl(sender.gmdata.rule[i].describe)
                                    break
                                end
                            end
                        end
                    end
                else
                    sdk_openUrl(sender.gmdata.des)
                end
            elseif activityid == ActBase.ACTID1050 and (FAXINGNAME == "moya" or string.find(FAXINGNAME, "moya")) and
                device.platform ~= "windows" then
                if picture == 4 then
                    g_openDlgWithName("UIFiveStar"):setData(sender.gmdata, function()
                        sdk_openUrlcallb(sender.gmdata.des)
                    end)
                elseif picture == 5 then
                    sdk_fbshare()
                elseif picture == 3 then
                    for i, v in ipairs(sender.gmdata.rule) do
                        if i >= 2 then
                            for _i, _v in ipairs(v.condition) do
                                if IOS_CHECK_PACK_VERSION == _v and _v ~= 0 then
                                    sdk_openUrl(sender.gmdata.rule[i].describe)
                                    break
                                end
                            end
                        end
                    end
                else
                    g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, DlgManager._ui,
                        sender.gmdata, 9999) --ActBase
                end
            elseif activityid == 1050 and
                (FAXINGNAME == "kaibu2" or FAXINGNAME == "kaibu3" or FAXINGNAME == "kaibu4" or FAXINGNAME == "kaibu6")
                and device.platform ~= "windows" then
                sdk_tellkefu(sender.gmdata.des)
            else
                g_openDlgWithName(ActivityCache.getActivityDesp(activityid, picture).s_activity, DlgManager._ui,
                    sender.gmdata, 9999) --ActBase
            end
        elseif sender.outside then
            g_openDlgWithName(ActivityCache.getActivityDesp(sender.outside, 1).s_activity, DlgManager._ui,
                { outside = sender.outside }, 9999) --AViewBase
        end
    end
end

--是否其他界面介入
function UICityActivity:openOtherView(Item)
    if ActBase.ACTID6001 == Item.activityid and FightCache.battleData[GameConst.FIGHT_TYPE_8000] then
        if g_manager:findMore("UILine", GameConst.FIGHT_TYPE_8000) then
            return true
        end
        local u_ShowMonster = g_tab("TAB_ExtremeTraining", TrainingCache.TrainingCacheData.chapterid, "u_ShowMonster")
        local heroData = g_tab("TAB_Hero", u_ShowMonster[TrainingCache.TrainingCacheData.bossindex])
        if not heroData then
            heroData = g_tab("TAB_Monster", u_ShowMonster[TrainingCache.TrainingCacheData.bossindex])
        end
        g_openDlgWithNameMore("UILine", DlgManager._ui, {
            _type = GameConst.FIGHT_TYPE_8000,
            rightname = heroData.s_Name,
            line_type = 12,
            aviewbase = {
                __cname   = self.__cname,
                __gmid    = Item.gmid,
                __actid   = Item.activityid,
                __outside = self._args.outside
            }
        })
        return true
    end
end

--限时活动
function UICityActivity:initTimeAct()
    if g_is_ios_check then
        return
    end
    self.nodes.ListView_sys:removeAllChildren()

    local index = 0
    local opened = false
    for k, v in pairs(HeartenCache.hearten) do
        if k == 101 then
            opened = true
        end
    end

    for i, v in ipairs(g_tabSrc('TAB_OpenShow')) do
        if v.Type == 5 then
            if v.s_UiName == 'UISupportFavor' and (opened or g_player.lv < v.u_OpenParms[1]) then

            elseif v.s_UiName == 'UICityTips' and
                (
                not self.isOpenArena and self.raceMainStatus ~= 1 and self.chamFinalStatus ~= 1 and
                    not self.isOpenContest and g_server_time >= self.worldBossEndtime) then

            elseif v.s_UiName == 'UICityTips' and
                (
                self.isOpenArena or self.raceMainStatus == 1 or self.chamFinalStatus == 1 or self.isOpenContest or
                    g_server_time < self.worldBossEndtime) then
                if (self.isOpenArena and g_tab('TAB_MainReminder', 5001)) or
                    (self.raceMainStatus == 1 and g_tab('TAB_MainReminder', 7001)) or
                    (self.chamFinalStatus == 1 and g_tab('TAB_MainReminder', 13003)) or
                    (self.isOpenContest and g_tab('TAB_MainReminder', 11001))
                    or
                    (
                    GuildCache.myGuildData.id ~= 0 and g_server_time < self.worldBossEndtime and
                        g_tab('TAB_MainReminder', 32)) or
                    (
                    g_server_time > self.auctionStartTime and GuildCache.myGuildData.id ~= 0 and
                        g_tab('TAB_MainReminder', 33) and g_server_time < self.auctionEndTime) then
                    self.initLimitArena = 1
                    local Panel_limit = self.nodes.Panel_limit:clone()
                    local Text_limit_name = g_seekWidgetByName(Panel_limit, 'Text_limit_name')
                    local Button_limit = g_seekWidgetByName(Panel_limit, 'Button_limit', handler(self, self.showArena))
                    self.arenaBtn = Button_limit
                    Button_limit.data = v
                    Text_limit_name:setString(v.s_Name)
                    g_setLabelScale(Text_limit_name)
                    Button_limit:loadTextureNormal(g_getdecode('res/icon/UIActivity/' .. v.s_Icon .. '.png'), 0)
                    Button_limit:loadTexturePressed(g_getdecode('res/icon/UIActivity/' .. v.s_Icon .. '.png'), 0)
                    Panel_limit:setPosition(cc.p(0, Panel_limit:getContentSize().height * index))
                    Panel_limit:setName(v.s_Icon)
                    self.nodes.ListView_sys:addChild(Panel_limit)
                    index = index + 1
                end
            else
                local Panel_limit = self.nodes.Panel_limit:clone()
                local Text_limit_name = g_seekWidgetByName(Panel_limit, 'Text_limit_name')
                local Button_limit = g_seekWidgetByName(Panel_limit, 'Button_limit', handler(self, self.btnLimitsTouch))
                Button_limit.data = v
                Text_limit_name:setString(v.s_Name)
                g_setLabelScale(Text_limit_name)
                Button_limit:loadTextureNormal(g_getdecode('res/icon/UIActivity/' .. v.s_Icon .. '.png'), 0)
                Button_limit:loadTexturePressed(g_getdecode('res/icon/UIActivity/' .. v.s_Icon .. '.png'), 0)
                Panel_limit:setPosition(cc.p(0, Panel_limit:getContentSize().height * index))
                Panel_limit:setName(v.s_Icon)
                self.nodes.ListView_sys:addChild(Panel_limit)
                index = index + 1
                -- print('=========Panel_limit:setPositionY(', Panel_limit:getContentSize().height * index,'==========')
                if v.s_UiName == 'UISupportFavor' then
                    self:addReddot(self.__cname, Panel_limit, -18, -18, HeartenCache.redddotSupImportMain, 1)
                end
            end
        end
    end

    self:showReddot()
end

function UICityActivity:showArena(sender)
    local pos = sender:getWorldPosition()
    local active = {}
    print("debug.traceback()")
    if self.isOpenArena and g_tab('TAB_MainReminder', 5001) then
        table.insert(active, 5001)
    end
    if self.raceMainStatus == 1 and g_tab('TAB_MainReminder', 7001) then
        table.insert(active, 7001)
    end

    if self.chamFinalStatus == 1 and g_tab('TAB_MainReminder', 13003) then
        table.insert(active, 13003)
    end

    if self.isOpenContest then
        table.insert(active, 11001)
    end
    if g_server_time < self.worldBossEndtime and GuildCache.myGuildData.id > 0 and g_tab("TAB_GlobleValue", 10331,"Value") and GuildCache.myGuildData.lv >= g_tab("TAB_GlobleValue", 10331, "Value") then
        table.insert(active, 32)
    end
    if g_server_time > self.auctionStartTime and g_server_time < self.auctionEndTime then
        table.insert(active, 33)
    end
    if #active == 0 then
        return
    end
    g_openDlgWithName("UICityTips", DlgManager._window, { active = active, pos = pos })
end

function UICityActivity:btnLimitsTouch(sender)
    if sender.data.u_OpenParms[1] > g_player.lv then
        g_showTipsById(7, sender.data.u_OpenParms[1])
    else
        if sender.data.s_UiName == 'UISupportFavor' then
            g_openDlgWithName(sender.data.s_UiName, DlgManager._view)
        else
            g_openDlgWithName(sender.data.s_UiName)
        end
    end
end

function UICityActivity:openChargeArea()
    self:zoomChargeArea(self.nodes.Button_retract_out)
end

function UICityActivity:zoomChargeArea(sender)
    if self.tabnum == 0 then
        return
    end
    for i, v in ipairs(self.nodes.ListView_recharge:getChildren()) do
        v:stopAllActions()
    end
    for i, v in ipairs(self.nodes.ListView_activity:getChildren()) do
        v:stopAllActions()
    end
    if sender == self.nodes.Button_retract_out then
        self.nodes.Button_retract_in:show()
        self.nodes.Button_retract_out:hide()
        for i, v in ipairs(self.nodes.ListView_recharge:getChildren()) do
            local move   = cc.MoveTo:create(0.15, v.initPos)
            local fadein = cc.FadeIn:create(0.15)
            local spa    = cc.Spawn:create(move, fadein)
            v.btn:setTouchEnabled(true)
            v.eff:show()
            v:runAction(spa)
        end
        for i, v in ipairs(self.nodes.ListView_activity:getChildren()) do
            local move   = cc.MoveTo:create(0.15, v.initPos)
            local fadein = cc.FadeIn:create(0.15)
            local spa    = cc.Spawn:create(move, fadein)
            v.btn:setTouchEnabled(true)
            v.eff:show()
            v:runAction(spa)
        end
    else
        self.nodes.Button_retract_in:hide()
        self.nodes.Button_retract_out:show()
        for i, v in ipairs(self.nodes.ListView_recharge:getChildren()) do
            local move = cc.MoveTo:create(0.15, cc.p(0, 0))
            if i ~= 1 then
                local fadeOut = cc.FadeOut:create(0.15)
                local spa     = cc.Spawn:create(move, fadeOut)
                v.btn:setTouchEnabled(false)
                v.eff:hide()
                v:runAction(spa)
            else
                v:runAction(move)
            end
        end
        for i, v in ipairs(self.nodes.ListView_activity:getChildren()) do
            local move    = cc.MoveTo:create(0.15,
                cc.p(self.nodes.ListView_activity:getContentSize().width + v:getContentSize().width, v.initPos.y))
            local fadeOut = cc.FadeOut:create(0.15)
            local spa     = cc.Spawn:create(move, fadeOut)
            v.btn:setTouchEnabled(false)
            v.eff:hide()
            v:runAction(spa)
        end
    end
end

return UICityActivity
