local UIForceFightNow = class("UIForceFightNow", UIBase)
local ForceFightCache = ForceFightCache
local endTimeCfg = g_tab("TAB_GlobleValue", 10445, "Value")
local openTimeCfg = g_tab("TAB_GlobleValue", 10444, "Value")
local ChallengeState = {
    Start = 1, -- 开始
    Continue = 2, -- 继续
    Reopen = 3 -- 重开
}
local randTime = 2 -- 随机动画时间

function UIForceFightNow:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightNow.prefab"
    self:createNode()
end

function UIForceFightNow:onInit()
    self.updateTime = socket.gettime() - 1
    self.updateTime2 = socket.gettime()
    self.updateTime3 = socket.gettime()
    self.randomTime = socket.gettime()
    self.curSelIndex = 0
    self.isPlayingAnim = false
    self.battleData = nil
    self.award = nil
    self:addUpdate()
    g_seekWidgetByName(self._root, "Button_back", handler(self, self.closeUI))
    self.Text_turn = g_seekWidgetByName(self._root, "Text_turn")
    self.enemyHead = {}
    for i = 1, 20, 1 do
        local head = g_seekWidgetByName(self._root, "Image_head_" .. i)
        ExtendGameObject(head)
        head.Image_herohead = g_seekWidgetByName(head, "Image_herohead")
        head.Image_select = g_seekWidgetByName(head, "Image_select")
        head.Image_mask = g_seekWidgetByName(head, "Image_mask")
        head.Image_win = g_seekWidgetByName(head, "Image_win")
        head.Image_lose = g_seekWidgetByName(head, "Image_lose")
        head.Panel_show_effect = g_seekWidgetByName(head, "Panel_show_effect"):hide()
        table.insert(self.enemyHead, head)
    end

    self.Image_loading = g_seekWidgetByName(self._root, "Image_loading")
    self.initPosX = self.Image_loading:getPositionX()
    self.Image_my_show = g_seekWidgetByName(self._root, "Image_my_show")
    self.Text_loading = g_seekWidgetByName(self._root, "Text_loading")
    self.Text_my_name = g_seekWidgetByName(self._root, "Text_my_name")
    self.Text_other_name = g_seekWidgetByName(self._root, "Text_other_name")
    self.Text_win_streak = g_seekWidgetByName(self._root, "Text_win_streak")
    self.Text_fatigue = g_seekWidgetByName(self._root, "Text_fatigue")
    self.Text_times = g_seekWidgetByName(self._root, "Text_times")
    self.Image_results = g_seekWidgetByName(self._root, "Image_results")
    self.Image_results_other = g_seekWidgetByName(self._root, "Image_results_other")
    self.Button_box = g_seekWidgetByName(self._root, "Button_box", handler(self, self.showRewardsFunc))
    self.Effect_box = g_seekWidgetByName(self._root, "Effect_box", handler(self, self.showRewardsFunc))
    self.Button_challenge = g_seekWidgetByName(self._root, "Button_challenge", handler(self, self.challenge))
    self.Text_find = g_seekWidgetByName(self.Button_challenge, "Text_find")
    self.LoadingBar_1 = g_seekWidgetByName(self._root, "LoadingBar_1")
    self.Text_box_next = g_seekWidgetByName(self._root, "Text_box_next")
    self.Text_progress_num = g_seekWidgetByName(self._root, "Text_progress_num")
    self.Text_box_num = g_seekWidgetByName(self._root, "Text_box_num")
    self.Button_line = g_seekWidgetByName(self._root, "Button_line", handler(self, self.goToFight))
    self.Button_rule = g_seekWidgetByName(self._root, "Button_rule", handler(self, self.tipsTired))
    self.CheckBox_skip = g_seekWidgetByName(self._root, "CheckBox_skip", handler(self, self.jumpFight))
    self.CheckBox_skip:setSelected(false)
    local jump = GameUserDefault.getString(g_player.id .. "forceFightJumpFight")
    if tonumber(jump) == 1 then
        self.CheckBox_skip:setSelected(true)
        self.isJumpFight = true
    else
        self.CheckBox_skip:setSelected(false)
        self.isJumpFight = false
    end

    self:loadSprite(self.Image_my_show,
        "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" .. g_Modelid(g_player.modelid) .. ".png")

    GameEffect.createEffect(self, 249, function(obj)
        self.nodes.Panel_ground_effect:addChild(obj)
        GameEffect.setAnimation(obj, 0, "animation", true)
    end)
end

function UIForceFightNow:onEnter()
    self:drawUI(true)
end

function UIForceFightNow:showMateEffect()
    ForceFightCache.isMate = false
    self.nodes.Effect_mate:removeAllChildren()
    GameEffect.createEffect(self, 253, function(obj)
        self.nodes.Effect_mate:addChild(obj)
    end)
end

function UIForceFightNow:drawUI(isFirst)
    if ForceFightCache.isMate then
        self:showMateEffect()
    end

    self.winsInfo = ForceFightCache.winsInfo
    self.matePlayer = ForceFightCache.matePlayer
    self.challengePlayer = ForceFightCache.challengePlayer
    self.notChallengeHead = {}
    self:loadSprite(self.Image_loading, "Assets/Builds/UI/SpriteAtlas/UIForceFightNow/ui_forcefightnow_9.png", true)
    self.isPlayingAnim = false
    self.Image_loading.transform:DOKill()
    self.Image_loading:setPositionX(self.initPosX)
    self.Text_turn:setString(string.format(g_getStrById(4477), self.winsInfo.current_win_num, #self.matePlayer))
    self.Text_win_streak:setString(g_getStrById(4478) .. string.format(": %s", self.winsInfo.current_win_num))
    self.Text_fatigue:setString(g_getStrById(4473) .. string.format(": %s", self.winsInfo.fatigue))
    self.Text_my_name:setString(string.format(g_player.name))
    self.Text_other_name:setString("???")
    self.Text_loading:hide()
    self.Image_results:hide()
    self.Image_results_other:hide()

    local info, headIcon
    local challengeTimes = 0
    self.curSelHead = nil
    for i, head in ipairs(self.enemyHead) do
        info = self.matePlayer[i]
        if info then
            head:show()
            headIcon = g_tab("TAB_RoleHead", info.configid, "s_HeadIcon")
            head.Image_win:hide()
            head.Image_lose:hide()
            head.Image_mask:hide()
            head.Image_select:hide()
            self:loadIcon(head.Image_herohead, "HeroHead", "herohead_" .. headIcon)

            if info.is_challenge == 1 then
                if self.challengePlayer.playerid == info.playerid then
                    if self.challengePlayer.batte_data.returncode == 1 then
                        head.Image_win:show()
                        head.Panel_show_effect:show()
                        head.Panel_show_effect:removeAllChildren()
                        if not isFirst then
                            GameEffect.createEffect(self, 251, function(obj)
                                head.Panel_show_effect:addChild(obj)
                                GameEffect.setAnimation(obj, 0, "animation", false, function()
                                    head.Panel_show_effect:hide()
                                end)
                            end)
                        end
                        self.Image_results:show()
                    else
                        head.Image_lose:show()
                        self.Image_results_other:show()
                    end
                    head.Image_select:show()
                    self:loadSprite(self.Image_loading, "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" ..
                        g_Modelid(tonumber(info.modelid)) .. ".png", true)
                    self.Text_other_name:setString(info.name)
                    self.curSelHead = {
                        head = head,
                        info = info,
                        index = i
                    }
                else
                    if info.is_win == 1 then
                        head.Image_win:show()
                    else
                        head.Image_lose:show()
                        head.Image_select:show()
                        self.Image_results_other:show()
                        self:loadSprite(self.Image_loading, "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" ..
                            g_Modelid(tonumber(info.modelid)) .. ".png", true)
                        self.Text_other_name:setString(info.name)
                        self.curSelHead = {
                            head = head,
                            info = info,
                            index = i
                        }
                    end
                end

                challengeTimes = challengeTimes + 1
                head.Image_mask:show()
                g_gray(head.Image_herohead)
            else
                g_disGray(head.Image_herohead)
                table.insert(self.notChallengeHead, {
                    head = head,
                    info = info,
                    index = i
                })
            end
        else
            head:hide()
        end
    end

    if self.winsInfo.current_win_num < #self.matePlayer then
        -- 挑战失败，重新开始匹配
        if self.winsInfo.current_win_num < challengeTimes then
            self.curChallengeState = ChallengeState.Reopen
            self.Text_find:setString(g_getStrById(657))
        else -- 还没开始挑战
            if challengeTimes == 0 then
                self.curChallengeState = ChallengeState.Start
                self.Text_find:setString(g_getStrById(658))
            else -- 继续挑战
                self.curChallengeState = ChallengeState.Continue
                self.Text_find:setString(g_getStrById(606))
            end
        end
    else -- 全部挑战胜利
        self.curChallengeState = ChallengeState.Reopen
        self.Text_find:setString(g_getStrById(657))
    end
    self:setBoxInfo()
end

function UIForceFightNow:setBoxInfo()
    local boxCfg = g_tabSrc("TAB_WinsFight")
    self.currentBoxCfg = nil
    local currentBoxIndex = 0
    for i, cfg in ipairs(boxCfg) do
        if cfg.Round <= self.winsInfo.current_win_num then
            self.currentBoxCfg = cfg
            currentBoxIndex = i
        end
    end

    local curBox = self.currentBoxCfg and self.currentBoxCfg.Round or 0
    self.Text_progress_num:setString(string.format("%s/%s", curBox, boxCfg[#boxCfg].Round))
    self.LoadingBar_1:setPercent(curBox / boxCfg[#boxCfg].Round * 100)
    self.Text_box_num:setString(curBox)
    local imgNum = 1
    local boxPorcess = curBox / (boxCfg[#boxCfg].Round / 4)
    if boxPorcess >= 1 then
        imgNum = math.min(math.floor(boxPorcess) + 1, 4)
    end

    self.Button_box:hide()
    self.Effect_box:hide()
    self.Effect_box:removeAllChildren()
    if self.winsInfo.status == 2 then
        self.Effect_box:show()
        GameEffect.createEffect(self, 172, function(obj)
            self.Effect_box:addChild(obj)
            GameEffect.setAnimation(obj, 0, "box_" .. imgNum, true)
        end, true)
    else
        self.Button_box:show()
        self:loadSprite(self.Button_box,
            "Assets/Builds/UI/IconAtlas/UIAllHeroFight/allherofight_box_" .. imgNum .. ".png", true)
    end

    if self.winsInfo.current_win_num >= #self.matePlayer then
        self.Text_box_next:setString(g_getStrById(4479))
    else
        if self.curChallengeState == ChallengeState.Reopen then
            self.Text_box_next:setString(g_getStrById(4480))
        else
            local nextBoxCfg = boxCfg[currentBoxIndex + 1]
            if nextBoxCfg then
                self.Text_box_next:setString(string.format(g_getStrById(4481),
                    nextBoxCfg.Round - self.winsInfo.current_win_num))
            else
                self.Text_box_next:setString(g_getStrById(4479))
            end
        end
    end
end

function UIForceFightNow:getEndTime()
    return g_getAppointTimestamp(0, 0, openTimeCfg) + endTimeCfg
end

function UIForceFightNow:update()
    if socket.gettime() >= self.updateTime + 1 then
        self.updateTime = socket.gettime()
        local endTime = self:getEndTime()
        if g_server_time < endTime then
            g_disGray(self.Button_challenge)
            self.Button_challenge:setTouchEnabled(true)
            self.Text_times:setString(g_getStrById(4475) .. string.format(": %s", g_getTimeLoadString(endTime)))
        else
            g_gray(self.Button_challenge)
            self.Button_challenge:setTouchEnabled(false)
            self.Text_times:setString(g_getStrById(1201))
        end
    end

    if self.isPlayingAnim then -- 挑战后播放随机动画
        if socket.gettime() >= self.updateTime2 + 0.7 then
            if socket.gettime() >= self.randomTime + randTime then
                if self.battleData then
                    self:showChallengeAnimation()
                end
            else
                self:showRandowPlayerAnim()
            end
            self.updateTime2 = socket.gettime()
        end
    else -- 未挑战时的默认动画
        if self.winsInfo.status == 1 and not self.battleData then
            if socket.gettime() >= self.updateTime3 + 2 then
                self.updateTime3 = socket.gettime()
                self:showPlayerAnim()
            end
        end
    end
end

function UIForceFightNow:showRandowPlayerAnim()
    if self.curSelHead then
        self.curSelHead.head.Image_select:hide()
    end

    if #self.notChallengeHead > 0 then
        local randomNum = math.random(1, #self.notChallengeHead)
        self.curSelHead = self.notChallengeHead[randomNum]
        self.curSelHead.head.Image_select:show()
        self.Text_other_name:setString(self.curSelHead.info.name)
        self.Text_loading:show()
        self:loadSprite(self.Image_loading, "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" ..
            g_Modelid(tonumber(self.curSelHead.info.modelid)) .. ".png", true)
        self.Image_loading:hide()
        self.Image_loading:setPositionX(self.initPosX + 600)
        self.Image_loading:show()
        AnimateHelp.LocalMoveXTo(self.Image_loading.transform, 0, 0.66, self.initPosX - 600)
    end
end

function UIForceFightNow:showPlayerAnim()
    if self.curSelHead then
        self.curSelHead.head.Image_select:hide()
    end

    self.curSelIndex = self.curSelIndex + 1
    if self.curSelIndex > #self.notChallengeHead then
        self.curSelIndex = 1
    end

    self.curSelHead = self.notChallengeHead[self.curSelIndex]
    if self.curSelHead then
        self.curSelHead.head.Image_select:show()
    end
end

function UIForceFightNow:goToFight()
    g_openDlgWithNameMore("UILine", DlgManager._ui, {
        _type = GameConst.FIGHT_TYPE_5005,
        line_type = 38
    })
end

function UIForceFightNow:jumpFight()
    if not self.isJumpFight then
        self.CheckBox_skip:setSelected(true)
        self.isJumpFight = true
        GameUserDefault.setString(g_player.id .. "forceFightJumpFight", 1)
    else
        self.CheckBox_skip:setSelected(false)
        self.isJumpFight = false
        GameUserDefault.setString(g_player.id .. "forceFightJumpFight", 0)
    end
end

function UIForceFightNow:tipsTired()
    g_openDlgWithName("UIForceFightFatigue")
end

function UIForceFightNow:showRewardsFunc()
    if not self.currentBoxCfg then
        g_showTipsById(791)
        return
    end

    if self.winsInfo.status == 2 then
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_AWARD_BOX_REQ)
        return
    end

    local dataValue = LocalData.getDropData(self.currentBoxCfg.DropID)
    local award = {}
    for i, v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert(award, data)
    end
    g_openDlgWithName("UIForceFightBox", nil, {award})
end

function UIForceFightNow:challenge()
    if self.winsInfo.status == 2 then
        g_showTipsById(849)
        return
    end

    if self.curChallengeState == ChallengeState.Start then
        ForceFightCache.challengeReturn = false
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_REQ)
    elseif self.curChallengeState == ChallengeState.Continue then
        ForceFightCache.challengeReturn = false
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_REQ)
    elseif self.curChallengeState == ChallengeState.Reopen then
        if self.winsInfo.use_challenge_count >= self.winsInfo.challenge_count then
            g_showTipsById(1991)
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_WINS_MATE_REQ)
        end
    end
end

function UIForceFightNow:closeUI()
    if self.isPlayingAnim then
        ForceFightCache.challengeReturn = false
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_REQ)
    end
    g_openDlgWithName("UIForceFightMain", DlgManager._ui)
    self:close()
end

function UIForceFightNow:showChallengeAnimation()
    if not self.battleData then
        return
    end

    self.isPlayingAnim = false
    for i, info in ipairs(self.matePlayer) do
        if info.playerid == self.challengePlayer.playerid then
            self.curSelHead.head.Image_select:hide()
            self.enemyHead[i].Image_select:show()
            self.curSelHead = {
                head = self.enemyHead[i],
                info = info,
                index = i
            }
            break
        end
    end

    if self.curSelHead then
        self.curSelHead.head.Image_select:show()
        self.Text_other_name:setString(self.curSelHead.info.name)
        self.Text_loading:show()
        self:loadSprite(self.Image_loading, "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" ..
            g_Modelid(tonumber(self.curSelHead.info.modelid)) .. ".png", true)
        self.Image_loading:hide()
        self.Image_loading:setPositionX(self.initPosX + 600)
        self.Image_loading:show()
        AnimateHelp.LocalMoveXTo(self.Image_loading.transform, 0, 0.66, self.initPosX)

        self.curSelHead.head.Panel_show_effect:show()
        self.curSelHead.head.Panel_show_effect:removeAllChildren()
        GameEffect.createEffect(self, 252, function(obj)
            self.curSelHead.head.Image_select:hide()
            self.curSelHead.head.Panel_show_effect:addChild(obj)
            GameEffect.setAnimation(obj, 0, "animation", true)
        end)
    end

    self:delayFunc(function()
        for i, head in ipairs(self.enemyHead) do
            head.Panel_show_effect:hide()
        end
        local battleData = UILine:getBattleData({
            data = self.battleData
        })
        FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5005, nil, g_player.name, battleData.def.name,
            self.award, {})
        FightCache.setBattleData(battleData, 1, 1)

        if self.isJumpFight then
            g_openDlgWithName("UIForceFightWin", nil, {
                battleData = FightCache.battleData[GameConst.FIGHT_TYPE_5005] or UILine:getBattleData({
                    data = self.battleData
                })
            })
            FightCache.removeBattleData(GameConst.FIGHT_TYPE_5005)
            if self.battleData.returncode == 1 then
                self.battleData = nil
            end
            self:drawUI()
            return
        end

        BattleManager.StopHangupBattle()
        local battledata = FightCache.battleData[GameConst.FIGHT_TYPE_5005]
        if battledata then
            g_openDlgWithNameMore("UILine", DlgManager._ui, {
                _type = GameConst.FIGHT_TYPE_5005,
                line_type = 38
            })
        else
            self:drawUI()
        end
    end, 1.5)
end

function UIForceFightNow:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WINS_INFO_RESP and reader.returncode == 0 then
        if not self.isPlayingAnim then
            self:drawUI()
        end
    elseif msgId == msg_pb.MSGID_WINS_LIST_MATE_PLAYER_RESP and reader.returncode == 0 then
        -- self:drawUI()
    elseif msgId == msg_pb.MSGID_WINS_AWARD_BOX_RESP and reader.returncode == 0 then
        self:drawUI()
    elseif msgId == msg_pb.MSGID_WINS_MATE_RESP and reader.returncode == 0 then
        self.curSelIndex = 0
        self.battleData = nil
        self.award = nil
        self:drawUI()
    elseif msgId == msg_pb.MSGID_WINS_CHALLENGE_RESP and reader.returncode == 0 then
        self.challengePlayer = ForceFightCache.challengePlayer
        self.Image_results_other:hide()
        self.Image_results:hide()
        local UIForceFightWin = g_manager:find("UIForceFightWin")
        if self.isJumpFight then
            if UIForceFightWin then
                local battleData = UILine:getBattleData({
                    data = reader.batte_data
                })
                FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5005, nil, g_player.name, battleData.def.name,
                    reader.award, {})
                FightCache.setBattleData(battleData, 1, 1)
                g_closeDlgWithName("UIForceFightWin")

                self:delayFunc(function()
                    g_openDlgWithName("UIForceFightWin", nil, {
                        battleData = FightCache.battleData[GameConst.FIGHT_TYPE_5005] or UILine:getBattleData({
                            data = reader.batte_data
                        })
                    })
                    FightCache.removeBattleData(GameConst.FIGHT_TYPE_5005)
                    self:drawUI()
                end, 0.1)
            else
                self.isPlayingAnim = true
                self.randomTime = socket.gettime()
                self.battleData = reader.batte_data
                self.award = reader.award
            end
        else
            if UIForceFightWin then
                g_closeDlgWithName("UIForceFightWin")
            end
            self.isPlayingAnim = true
            self.randomTime = socket.gettime()
            self.battleData = reader.batte_data
            self.award = reader.award
        end
    elseif msgId == msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_RESP and reader.returncode == 0 then
        self:loadSprite(self.Image_my_show,
            "Assets/Builds/UI/Sprites/Images/BigMove/bigmove_" .. g_Modelid(g_player.modelid) .. ".png", true)
    end
end

return UIForceFightNow
