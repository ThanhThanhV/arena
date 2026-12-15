local UIForceFightWin = class("UIForceFightWin", UIBase)

local ForceFightCache = ForceFightCache

function UIForceFightWin:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightWin.prefab"
    self:createNode()
end
function UIForceFightWin:onInit()
    self.battleData = self._args.battleData
    self:addUpdate()
    self.Image_title_1 = g_seekWidgetByName(self._root, "Image_title_1")
    self.ListView_hero = g_seekWidgetByName(self._root, "ListView_hero")
    self.Text_win = g_seekWidgetByName(self._root, "Text_win")
    self.Text_win_num = g_seekWidgetByName(self._root, "Text_win_num")
    self.Text_box_next = g_seekWidgetByName(self._root, "Text_box_next")
    self.Text_progress_num = g_seekWidgetByName(self._root, "Text_progress_num")
    self.LoadingBar_1 = g_seekWidgetByName(self._root, "LoadingBar_1")
    self.Text_box_num = g_seekWidgetByName(self._root, "Text_box_num")
    self.Button_box = g_seekWidgetByName(self._root, "Button_box", handler(self, self.showRewardsFunc))
    self.Effect_box = g_seekWidgetByName(self._root, "Effect_box", handler(self, self.showRewardsFunc))
    self.Button_back = g_seekWidgetByName(self._root, "Button_back", handler(self, self.back))
    self.Button_confirm = g_seekWidgetByName(self._root, "Button_confirm", handler(self, self.close))
    self.Button_confirm2 = g_seekWidgetByName(self._root, "Button_confirm2", handler(self, self.close))
    self.Button_continue = g_seekWidgetByName(self._root, "Button_continue", handler(self, self.continue))
    self.Button_data = g_seekWidgetByName(self._root, "Button_data", handler(self, self.showFightData))
    self.Effect_UI_Loading = g_seekWidgetByName(self._root, "Effect_UI_Loading"):hide()

    self:drawUI()
end

function UIForceFightWin:drawUI()
    self.challengePlayer = ForceFightCache.challengePlayer
    self.winsInfo = ForceFightCache.winsInfo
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

    -- 宝箱升级特效
    logError("宝箱升级了  " .. tostring(ForceFightCache.isBoxSchedule))
    if ForceFightCache.isBoxSchedule then
        ForceFightCache.isBoxSchedule = false
        self.Effect_UI_Loading:show()
        delayCall(function()
            self.Effect_UI_Loading:hide()
        end, 0.7)
    end

    if self.battleData.returncode == 1 then
        g_add_UITitleAnimation(self, self.nodes.Panel_win_effect, 9)
        self:loadSprite(self.nodes.Image_title, "Assets/Builds/UI/Sprites/common_bg/common_bg_6.png")
        self:loadSprite(self.nodes.Image_title_1, "Assets/Builds/UI/IconAtlas/UITitle/title_21.png")
        self:loadSprite(self.nodes.Image_Sure_Gg, "Assets/Builds/UI/Sprites/common_bg/common_bg_13.png")
        AudioUtils.playEffect('UI/win')

        self.Text_win:show()
        self.Text_win_num:show()
        if self.winsInfo.current_win_num >= #ForceFightCache.matePlayer then
            self.Button_confirm:show()
            self.Button_back:hide()
            self.Button_confirm2:hide()
            self.Button_continue:hide()
            self.Text_box_next:setString(g_getStrById(4479))
        else
            self.Button_back:show()
            self.Button_continue:show()
            self.Button_confirm:hide()
            self.Button_confirm2:hide()
            local nextBoxCfg = boxCfg[currentBoxIndex + 1]
            if nextBoxCfg then
                self.Text_box_next:setString(string.format(g_getStrById(4481),
                    nextBoxCfg.Round - self.winsInfo.current_win_num))
            else
                self.Text_box_next:setString(g_getStrById(4479))
            end
        end

        if self.winsInfo.status == 1 then
            local time = g_tab("TAB_GlobleValue", 10001, "Value")
            self.endtime = time + g_now_time()
            local delay = cc.DelayTime.create(time)
            local cal = cc.CallFunc.create(function(...)
                ForceFightCache.challengeReturn = false
                NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_REQ)
            end)
            self:runAction(cc.Sequence.create(delay, cal))
        else
            self.nodes.Text_close_time:setString("")
        end
    else
        self.nodes.Text_close_time:setString("")
        self:loadSprite(self.nodes.Image_title, "Assets/Builds/UI/Sprites/common_bg/common_bg_35.png")
        self:loadSprite(self.nodes.Image_title_1, "Assets/Builds/UI/IconAtlas/UITitle/title_29.png")
        self:loadSprite(self.nodes.Image_Sure_Gg, "Assets/Builds/UI/Sprites/common_bg/common_bg_74.png")
        AudioUtils.playEffect('UI/lose')

        self.Text_win:hide()
        self.Text_win_num:hide()
        self.Button_confirm2:show()
        self.Button_back:show()
        self.Button_confirm:hide()
        self.Button_continue:hide()
        self.Text_box_next:setString(g_getStrById(4480))
    end

    local content = g_seekWidgetByName(self.ListView_hero, "Content")
    for _, hpInfo in ipairs(self.challengePlayer.battle_info) do
        local item = self.nodes.Panel_hero:clone()
        local hpBar = g_seekWidgetByName(item, "LoadingBar_blood")
        local heroItem = G_ItemAll:icon({
            configid = hpInfo.hero_config_id,
            netData = {
                star = hpInfo.star,
                lv = hpInfo.lv,
                skinid = hpInfo.skinid
            }
        }).gameObject
        local Image_bg = g_seekWidgetByName(heroItem, "Image_bg")
        local Image_icon = g_seekWidgetByName(heroItem, "Image_icon")
        if hpInfo.current_hp <= 0 then
            g_gray(Image_bg)
            g_gray(Image_icon)
        else
            g_disGray(Image_bg)
            g_disGray(Image_icon)
        end
        hpBar:setPercent(hpInfo.current_hp / hpInfo.total_hp * 100)
        item:addChild(heroItem)
        heroItem:setPosition(0, 25)
        content:addChild(item)
    end
end

function UIForceFightWin:showRewardsFunc()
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

function UIForceFightWin:back()
    self:close()
    if #ForceFightCache.matePlayer == 0 then
        if not g_manager:find("UIForceFightMain") then
            g_main_home:touchBtnFunc(g_main_home.btnFuncs[1], 1)
            g_openDlgWithName("UISeverFightMain", DlgManager._ui)
            g_openDlgWithName("UIForceFightMain", DlgManager._ui)
        end
    else
        if not g_manager:find("UIForceFightNow") then
            g_main_home:touchBtnFunc(g_main_home.btnFuncs[1], 1)
            g_openDlgWithName("UISeverFightMain", DlgManager._ui)
            g_openDlgWithName("UIForceFightNow", DlgManager._ui)
        end
    end
end

function UIForceFightWin:continue()
    if ForceFightCache.challengeReturn then
        ForceFightCache.challengeReturn = false
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_REQ)
    end
end

function UIForceFightWin:runAction(action, isPause)
    isPause = isPause or false;

    if not isNil(self.gameObject) then
        self.gameObject:runAction(action, isPause)
    end
end

function UIForceFightWin:showFightData()
    g_openDlgWithName("UIFightData", nil, {
        notes = self.battleData.notes,
        leftName = self.battleData.atk.name,
        rightName = self.battleData.def.name,
        battledata = self.battleData
    })
end

function UIForceFightWin:update()
    if self.battleData.returncode == 1 and self.endtime then
        local leveTime = math.floor(self.endtime - g_now_time())
        if leveTime <= 0 then
            leveTime = 1
        end
        local str = string.format(g_getStrById(4586), leveTime)
        self.nodes.Text_close_time:setString(str)
    end
end

function UIForceFightWin:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WINS_CHALLENGE_RESP and reader.returncode == 0 then
        local UIForceFightNow = g_manager:find("UIForceFightNow")
        if not UIForceFightNow then
            g_showTipsById(2095)
            self:close()
        end
    elseif msgId == msg_pb.MSGID_WINS_INFO_RESP and reader.returncode == 0 then
        self:drawUI()
    elseif msgId == msg_pb.MSGID_WINS_AWARD_BOX_RESP and reader.returncode == 0 then
        self:close()
    end
end

return UIForceFightWin
