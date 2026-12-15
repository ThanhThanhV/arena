local UIForceFightMain = class('UIForceFightMain', UIBase)

local openWeekCfg = g_tab("TAB_GlobleValue", 10443, "Value")
local endTimeCfg = g_tab("TAB_GlobleValue", 10445, "Value")
local openTimeCfg = g_tab("TAB_GlobleValue", 10444, "Value")
local intervalTimeCfg = g_tab("TAB_GlobleValue", 10465, "Value")
local ForceFightCache = ForceFightCache

function UIForceFightMain:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightMain"
    self:createNode()
end

function UIForceFightMain:onInit()
    self.updateTime = socket.gettime() - 1
    self:addUpdate()
    g_seekWidgetByName(self._root, "Button_close", handler(self, self.close))
    g_seekWidgetByName(self._root, "Button_tips", handler(self, self.openHelp))
    g_seekWidgetByName(self._root, "Button_tipstired", handler(self, self.tipsTired))
    g_seekWidgetByName(self._root, "Button_record", handler(self, self.openRecord))
    g_seekWidgetByName(self._root, "Button_rank", handler(self, self.openRank))
    g_seekWidgetByName(self._root, "Button_shop", handler(self, self.openShop))
    g_seekWidgetByName(self._root, "Button_line", handler(self, self.goToFight))
    g_seekWidgetByName(self._root, "Button_reward", handler(self, self.showReward))
    self.Button_task = g_seekWidgetByName(self._root, "Button_task", handler(self, self.openTask))
    self.Button_challenge = g_seekWidgetByName(self._root, "Button_challenge", handler(self, self.challenge))
    self.Text_challenge = g_seekWidgetByName(self.Button_challenge, "Text_challenge")
    self.Text_history_high_num = g_seekWidgetByName(self._root, "Text_history_high_num")
    self.Text_history_win_num = g_seekWidgetByName(self._root, "Text_history_win_num")
    self.Text_now_rank_num = g_seekWidgetByName(self._root, "Text_now_rank_num")
    self.Text_today_win_num = g_seekWidgetByName(self._root, "Text_today_win_num")
    self.Text_now_tired_num = g_seekWidgetByName(self._root, "Text_now_tired_num")
    self.Text_now_win_num = g_seekWidgetByName(self._root, "Text_now_win_num")
    self.Text_time = g_seekWidgetByName(self._root, "Text_time")
    self.Text_challenge_num = g_seekWidgetByName(self._root, "Text_challenge_num")
    self.Panel_hero = {}
    self.Button_click = {}
    for i = 1, 3, 1 do
        local heroItem = g_seekWidgetByName(self._root, "Panel_hero_" .. i)
        table.insert(self.Panel_hero, heroItem)
        ExtendGameObject(heroItem)
        heroItem.Text_hero_name = g_seekWidgetByName(heroItem, "Text_hero_name")
        heroItem.Text_none = g_seekWidgetByName(heroItem, "Text_none")
        heroItem.Panel_hero = g_seekWidgetByName(heroItem, "Panel_hero")
        heroItem.Panel_hero_empty = g_seekWidgetByName(heroItem, "Panel_hero_empty")

        table.insert(self.Button_click,
            g_seekWidgetByName(self._root, "Button_click_" .. i, handler(self, self.clickLike), i))
        ExtendGameObject(self.Button_click[i])
        self.Button_click[i].Text_click = g_seekWidgetByName(self.Button_click[i], "Text_click")
    end
    self.endTime, self.isOpen = self:getEndTime()
    NetWorkManager.sendMsg(msg_pb.MSGID_WINS_INFO_REQ)
    NetWorkManager.sendMsg(msg_pb.MSGID_WINS_RANK_REQ)

    GameEffect.createEffect(self, 250, function(obj)
        self.nodes.Panel_ground_effect:addChild(obj)
        -- obj:setPositionY(60)
        -- obj:setScale(0.4)
        GameEffect.setAnimation(obj, 0, "animation", true)
    end)
end

function UIForceFightMain:onEnter()
    self:drawUI()
    self:drawHero()
end

function UIForceFightMain:drawUI()
    self.winsInfo = ForceFightCache.winsInfo
    self.matePlayer = ForceFightCache.matePlayer
    self.challengePlayer = ForceFightCache.challengePlayer
    self.matchTime = math.max(intervalTimeCfg - (g_server_time - ForceFightCache.mateTime), 0)
    self.isMatching = self.matchTime > 0 and self.winsInfo.status ~= 1
    if not self.isMatching then
        if self.winsInfo.status == 0 or self.winsInfo.status == 3 then
            self.Text_challenge:setString(g_getStrById(4474))
        else
            self.Text_challenge:setString(g_getStrById(606))
        end
    end

    self.Text_history_high_num:setString(self.winsInfo.max_rank)
    self.Text_history_win_num:setString(self.winsInfo.max_win_num_history)
    self.Text_now_rank_num:setString(self.winsInfo.rank)
    self.Text_today_win_num:setString(self.winsInfo.max_win_num)
    self.Text_now_tired_num:setString(self.winsInfo.fatigue)
    self.Text_now_win_num:setString(self.winsInfo.current_win_num)
    self.Text_challenge_num:setString(string.format(g_getStrById(4446),
        self.winsInfo.challenge_count - self.winsInfo.use_challenge_count, self.winsInfo.challenge_count))
    self:addReddot(self.__cname, self.Button_challenge, -5, -5, ForceFightCache.challengeTimesRedPoint, 1)
    self:addReddot(self.__cname, self.Button_task, -20, -25, ForceFightCache.taskRedPoint, 1)
    self:showReddot()
end

function UIForceFightMain:drawHero()
    self.rank = ForceFightCache.rank

    for i = 1, 3, 1 do
        local info = self.rank[i]
        local buttonClick = self.Button_click[i]
        self:remReddot(buttonClick)
        if info and info.is_like == 0 then
            self:addReddot(self.__cname, buttonClick, -5, -5, function()
                return true
            end, 1)
        end
    end
    self:showReddot()

    for i = 1, 3, 1 do
        local heroItem = self.Panel_hero[i]
        heroItem.Text_hero_name:setString("")
        heroItem.Text_none:show()
        heroItem.Panel_hero:hide()
        heroItem.Panel_hero_empty:removeAllChildren()
        GameEffect.createEffect(self, 106, function(obj)
            heroItem.Panel_hero_empty:addChild(obj)
            obj:setPositionY(60)
            obj:setScale(0.4)
            GameEffect.setAnimation(obj, 0, "black", true)
        end)
        heroItem.Panel_hero_empty:show()
        g_gray(self.Button_click[i])
        self.Button_click[i].Text_click:setString(0)
    end

    if #self.rank > 0 then
        for i, info in ipairs(self.rank) do
            if i > 3 then
                break
            end

            local heroItem = self.Panel_hero[i]
            if info.servername and info.servername ~= '' then
                heroItem.Text_hero_name:setString('[' .. info.servername .. ']' .. info.name)
            else
                heroItem.Text_hero_name:setString('[S' .. info.serverid .. ']' .. info.name)
            end
            heroItem.Text_none:hide()
            heroItem.Panel_hero:show()
            heroItem.Panel_hero_empty:hide()
            g_add_UITexture(self, heroItem.Panel_hero, g_Modelid(tonumber(info.modelid)))

            if info.is_like == 0 then
                g_disGray(self.Button_click[i])
            end
            self.Button_click[i].Text_click:setString(info.like_num)
        end
    end
end

function UIForceFightMain:getEndTime()
    local week = tonumber(os.date("%w", g_server_time))
    if week == 0 then
        week = 7
    end

    local weekList = string.split(tostring(openWeekCfg), "")
    local isOpen = false
    local function func(num)
        return tonumber(string.sub(tostring(openWeekCfg), num, num))
    end

    -- 周一、三、五
    for i = 1, #tostring(openWeekCfg) do
        if week == func(i) then
            isOpen = true
            break
        end
    end

    if not isOpen then
        g_gray(self.Button_challenge)
        self.Button_challenge:setTouchEnabled(false)
    end

    return g_getAppointTimestamp(0, 0, openTimeCfg) + endTimeCfg, isOpen
end

function UIForceFightMain:update()
    if socket.gettime() >= self.updateTime + 1 then
        self.updateTime = socket.gettime()
        self.endTime, self.isOpen = self:getEndTime()
        if self.isOpen then
            if g_server_time < self.endTime then
                if not self.isMatching then
                    g_disGray(self.Button_challenge)
                    self.Button_challenge:setTouchEnabled(true)
                else
                    g_gray(self.Button_challenge)
                    self.Button_challenge:setTouchEnabled(false)
                end
                self.Text_time:setString(g_getStrById(4475) .. string.format(": %s", g_getTimeLoadString(self.endTime)))
            else
                self.Text_time:setString(g_getStrById(1201))
                g_gray(self.Button_challenge)
                self.Button_challenge:setTouchEnabled(false)
            end
        else
           
            self.Text_time:setString(g_getStrById(4476) ..
                                         string.format(": %s", g_getTimeLoadString(
                    g_getAppointTimestamp(0, 0, openTimeCfg) - g_init_zone_time + 24 * 3600) ))
        end

        if self.isMatching then
            if self.matchTime ~= 0 then
                self.Text_challenge:setString(string.format(g_getStrById(4485), math.floor(self.matchTime) .. "s"))
                self.matchTime = self.matchTime - 1
            else
                self.isMatching = false
                self.matchTime = intervalTimeCfg
                -- ForceFightCache.mateTime = g_server_time
                g_disGray(self.Button_challenge)
                if self.winsInfo.status == 0 or self.winsInfo.status == 3 then
                    self.Text_challenge:setString(g_getStrById(4474))
                else
                    self.Text_challenge:setString(g_getStrById(606))
                end
                -- g_showTipsById(4486)
            end
        end
    end
end

function UIForceFightMain:showReward()
    g_openDlgWithName("UIForceFightReward")
end

function UIForceFightMain:goToFight()
    g_openDlgWithNameMore("UILine", DlgManager._ui, {
        _type = GameConst.FIGHT_TYPE_5005,
        line_type = 38
    })
end

function UIForceFightMain:openTask()
    g_openDlgWithNameMore("UIForceFightTask")
end

function UIForceFightMain:challenge()
    if self.winsInfo.status == 0 or self.winsInfo.status == 3 then
        if self.winsInfo.use_challenge_count >= self.winsInfo.challenge_count then
            g_showTipsById(1991)
        else
            self.isMatching = true
            self.matchTime = intervalTimeCfg
            -- ForceFightCache.mateTime = g_server_time
            g_gray(self.Button_challenge)
            self.Button_challenge:setTouchEnabled(false)
            self:showReddot()
            NetWorkManager.sendMsg(msg_pb.MSGID_WINS_MATE_REQ)
        end
    else
        if FightCache.battleData[GameConst.FIGHT_TYPE_5005] then
            g_openDlgWithNameMore("UILine", DlgManager._ui, {
                _type = GameConst.FIGHT_TYPE_5005,
                line_type = 38
            })
        else
            g_openDlgWithName("UIForceFightNow", DlgManager._ui)
            self.gameObject:hide()
        end
    end
end

function UIForceFightMain:clickLike(btn, likePos)
    if #self.rank > 0 and self.rank[likePos] then
        local reader = wins_pb.MSG_WINS_LIKE_REQ()
        reader.like_player = self.rank[likePos].playerid
        reader.like_player_rank = likePos
        ForceFightCache.likePlayerId = self.rank[likePos].playerid
        ForceFightCache.likePlayerRank = likePos
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_LIKE_REQ, reader)
    end
end

function UIForceFightMain:openHelp()
    g_openDlgWithName("UIRule", DlgManager._border, {115})
end

function UIForceFightMain:tipsTired()
    g_openDlgWithName("UIForceFightFatigue")
end

function UIForceFightMain:openRecord()
    g_openDlgWithName("UIForceFightVideo")
end

function UIForceFightMain:openRank()
    g_openDlgWithName("UIForceFightRank")
end

function UIForceFightMain:openShop()
    g_openDlgWithName("UIServerShop", nil, {
        shopId = 43
    })
end

function UIForceFightMain:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_WINS_LIKE_RESP and reader.returncode == 0 then
        self:drawHero()
    elseif msgid == msg_pb.MSGID_WINS_INFO_RESP and reader.returncode == 0 then
        self:drawUI()
    elseif msgid == msg_pb.MSGID_WINS_RANK_RESP and reader.returncode == 0 then
        self:drawHero()
    elseif msgid == msg_pb.MSGID_WINS_MATE_RESP and reader.returncode == 0 then
        g_openDlgWithName("UIForceFightNow", DlgManager._ui)
        self:drawUI()
        self.gameObject:hide()
    end
end

return UIForceFightMain
