local UIActivityTurntable = class('UIActivityTurntable', ActBase)


function UIActivityTurntable:uiInit()
    self.csbPath = 'res/ccs/UIActivityTurntable.csb'
    self:createNode()

    self:addTouchEventListenerWithType(self.nodes.Button_giftshow, handler(self, self.showGift))
    self:addTouchEventListenerWithType(self.nodes.Button_question, handler(self, self.openHelp))
    self:addTouchEventListenerWithType(self.nodes.CheckBox_skip, handler(self, self.jumpAction))
    self:addTouchEventListenerWithType(self.nodes.CheckBox_times, handler(self, self.setStepNum))
    self:addTouchEventListenerWithType(self.nodes.Button_explore, handler(self, self.openGift))
    self:addTouchEventListenerWithType(self.nodes.Button_plus, handler(self, self.openGetway))
    
    self.nodes.LoadingBar_gift = g_seekWidgetByName(self._root, "LoadingBar_gift")

    self.nodes.Text_times:setString(g_getStrById(4439))
    self.nodes.Text_explore:setString(g_getStrById(4440))
    self.nodes.Text_skip:setString(g_getStrById(1694))
    self.nodes.Text_time_left_over:setString(g_getStrById(402))
    self.nodes.Text_giftshow:setString(g_getStrById(757))

    self.isFirstIn = true
    self.gifts = {}
    self.newPos = 0
    self.award = {}
    self.multiplePos = {} --倍数格子
    self.isOver = false -- 十连抽完成，但最后的光标动画未完成
    self.isFinish = true -- 单次抽取完成，期间不可抽取
    self.lastPos = {} -- 光标最后停留位置
    self.rewardlist = {} -- 十连抽中的所有倍数奖励
    for i = 1, 28 do
        local gift = g_seekWidgetByName(self.nodes.Panel_award, "Panel_gift_" .. i)
        table.insert(self.gifts, gift)
    end

    self.node_center = self.nodes.Panel_item:clone()
    self.node_center:setPosition(cc.p(self.nodes.Panel_award:getContentSize().width/2,self.nodes.Panel_award:getContentSize().height/2))
    self.nodes.Panel_award:addChild(self.node_center)
    self.node_center:removeAllChildren()
    self.isTen = (GameUserDefault.getString(g_player.id .. "turntable_stepNum") == "1") or false
    self.isJump = (GameUserDefault.getString(g_player.id .. "turntable_jump") == "1") or false

    self.nodes.CheckBox_times:setSelected(self.isTen)
    self.nodes.CheckBox_skip:setSelected(self.isJump)
    self._actions:play("animation0", true)
    -- self.nodes.Image_crystal_small2:hide()
    
    -- self.nodes.Panel_effect_flash:setPosition(cc.p(self.nodes.Image_turntable_bg:getPositionX(), self.nodes.Image_turntable_bg:getPositionY()))
end

function UIActivityTurntable:drawUI()
    ------dump("update======================")
    ------dump(self.data.lottery_pos)
    if self.data.lottery_pos == 0 then
        self.startPos = 1
    else
        self.startPos = self.data.lottery_pos 
    end
    self.isPlaying = false
    if self.isFirstIn then
        for i, v in ipairs(g_tabSrc("TAB_ActivityLottery")) do
            if v.Type == 1 then
                local item = self.nodes.Panel_item:clone()
                local icon = g_seekWidgetByName(item, "Image_question")
                local Image_sure = g_seekWidgetByName(item, "Image_sure")
                local Image_plus = g_seekWidgetByName(item, "Image_plus")
                local Panel_gift = g_seekWidgetByName(item, "Panel_gift")
                local Panel_effect = g_seekWidgetByName(item, "Panel_effect")
                local Text_num = g_seekWidgetByName(item, "Text_num")
                Image_sure:hide()
                Image_plus:hide()
                icon:hide()
                Panel_gift:show()
                Panel_effect:removeAllChildren()

                local drop = g_getRewardByDropId(v.Drop)
                local award = {}
                for i, v in ipairs(drop) do
                    local data = {}
                    data.configid = v.configid
                    data.count = v.itemNum
                    table.insert(award, data)
                end

                -- self:addTouchEventListenerWithType(Panel_gift,function ()
                --     -- g_openDlgWithName("UIRewardBox", DlgManager._window,
                --     --     { award, nil, true })
                -- end)
                g_showItemTips(Panel_gift, { configid = drop[1].configid })
                local nItem = G_ItemAll:icon({
                    configid = drop[1].configid,

                    -- netData = drop[1].netData
                    -- netData = {configid = drop[1].configid,count = drop[1].itemNum}
                })
                Text_num:setString(g_getBigNumString(drop[1].itemNum))
                if v.Icon == 0 then
                else
                    -- nItem.Image_icon:loadTexture("quality_bg_3.png",1)
                    g_loadTextureByCode(nItem.Image_icon, "res/icon/HeroHead/herohead_0.png", self)
                end
                item:setPosition(0, 0)
                -- nItem:setPosition(cc.p(Panel_gift:getContentSize().width / 2, Panel_gift:getContentSize().height / 2))
                -- nItem:setPosition(cc.p(Panel_gift:getContentSize().width / 2, Panel_gift:getContentSize().height / 2))
                nItem:setPosition(0, 0)
                Panel_gift:addChild(nItem)
                self.gifts[i]:addChild(item)
            elseif v.Type == 2 then
                local item = self.nodes.Panel_item:clone()
                local Image_sure = g_seekWidgetByName(item, "Image_sure")
                local icon = g_seekWidgetByName(item, "Image_question")
                local Image_plus = g_seekWidgetByName(item, "Image_plus")
                local Panel_effect = g_seekWidgetByName(item, "Panel_effect")
                g_seekWidgetByName(item, "Text_num"):hide()
                Panel_effect:removeAllChildren()

                for j, k in ipairs(g_tabSrc("TAB_ActivityLotteryTimes")) do
                    if k.Sort == v.Sort then
                        Image_plus:loadTexture("ui_activityturntable_" .. (k.Times + 1) .. ".png", 1)
                        icon:loadTexture("quality_bg_" .. (k.Times) .. ".png", 1)
                    end
                    table.insert(self.multiplePos, k.Sort)
                end
                -- icon:hide()
                Image_sure:hide()
                item:setPosition(0, 0)
                self.gifts[i]:addChild(item)
            elseif v.Type == 3 then
                local item = self.nodes.Panel_super:clone()
                local Image_sure = g_seekWidgetByName(item, "Image_sure")
                local Panel_effect = g_seekWidgetByName(item, "Panel_effect")
                -- g_seekWidgetByName(item,"Text_num"):hide()
                Panel_effect:removeAllChildren()

                Image_sure:hide()
                -- item:setPosition(cc.p(item:getContentSize().width / 2, item:getContentSize().height / 2))
                item:setPosition(0, 0)
                self.gifts[i]:addChild(item)
            end
            if v.Sort == self.startPos then
                local Image_sure = g_seekWidgetByName(self.gifts[i], "Image_sure")
                Image_sure:show()
            end
        end
        self:setStaticRota()
        self.isFirstIn = false
    end

    self:updateProgress()
end

function UIActivityTurntable:actionsCallBackEventBase(frame)
    local eventName = frame:getEvent() 
    -- print(eventName)
    if eventName == "appear" then
        self.nodes.Image_crystal_small:show()
        self.nodes.Image_crystal_small1:hide()
    elseif eventName == "dis" then
        self.nodes.Image_crystal_small:hide()
        self.nodes.Image_crystal_small1:show()
    end
    if eventName == "appear2" then
        self.nodes.Image_crystal_small3:show()
        self.nodes.Image_crystal_small2:hide()
    elseif eventName == "dis2" then
        self.nodes.Image_crystal_small2:show()
        self.nodes.Image_crystal_small3:hide()
    end
end

function UIActivityTurntable:showGift()
    g_openDlgWithName("UIProbability", nil, { chooseType = 1067 })
end


function UIActivityTurntable:openHelp()
    g_openDlgWithName("UIRule",DlgManager._border,{nil,self.data.des})
end

function UIActivityTurntable:jumpAction()
    self.isJump = not self.isJump
    self:changeState()
    
end

function UIActivityTurntable:changeState()
    if self.isJump then
        GameUserDefault.setString(g_player.id .. "turntable_jump", "1")
    else
        GameUserDefault.setString(g_player.id .. "turntable_jump", "0")
    end
    if self.isTen then
        GameUserDefault.setString(g_player.id .. "turntable_stepNum", "1")
    else
        GameUserDefault.setString(g_player.id .. "turntable_stepNum", "0")
    end
end

function UIActivityTurntable:setStepNum()
    if self.isFinish then
        self.isTen = not self.isTen
        self:changeState()
    else
        self:delayFunc(function ()
            self.nodes.CheckBox_times:setSelected(self.isTen)
        end,0.1)
    end
    
end

function UIActivityTurntable:updateProgress()
    local progress = self.data.lottery_value / g_tab("TAB_GlobleValue", 10429, "Value") * 100
    self.nodes.LoadingBar_gift:setPercent(progress)
    self.nodes.Text_loading:setString(self.data.lottery_value .."/".. g_tab("TAB_GlobleValue", 10429, "Value"))
    self.nodes.Image_box:show()
    self.nodes.Panel_effect:hide()
    if progress >= 100 then
        self.nodes.Image_box:hide()
        self.nodes.Panel_effect:show()
        local effect = GameEffect.createEffect(self,4,94, nil, nil, false, false)
        effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2,self.nodes.Panel_effect:getContentSize().height / 2))
        effect:setScale(0.75)
        effect:setAnimation(0,"box_1",true)
        self.nodes.Panel_effect:removeAllChildren()
        effect:addTo(self.nodes.Panel_effect)
        UIBase:addTouchEventListenerWithType(self.nodes.Panel_effect,handler(self,self.getBoxReward))
    else
        UIBase:addTouchEventListenerWithType(self.nodes.Image_box,handler(self,self.lookRewardBox))

    end
    g_loadTextureByCode(self.nodes.Image_item, "res/icon/Item/item_" .. g_tab("TAB_GlobleValue", 10425, "Value") .. ".png", self)
    g_showItemTips(self.nodes.Image_item,{configid =g_tab("TAB_GlobleValue", 10425, "Value") })

    self.nodes.Text_num:setString(ItemCache.getItemCount(g_tab("TAB_GlobleValue", 10425, "Value")))
end

function UIActivityTurntable:lookRewardBox()
    local drop = g_getRewardByDropId(g_tab("TAB_GlobleValue", 10427, "Value"))
    local award = {}
    for i, v in ipairs(drop) do
        local data = {}
        data.configid = v.configid
        data.count = v.itemNum
        table.insert(award, data)
    end
    g_openDlgWithName("UIRewardBox", nil, { award, nil, true })

end
function UIActivityTurntable:getBoxReward()
    local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.data.gmid
    reader.type = 2
    reader.index = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ, reader)
end


function UIActivityTurntable:playBigawardEff(index)
    ----dump("||||||||||||||||||||||||||||||||")
    local BigAwardNum = self.rewardlist[1].times
    local num1   = math.floor(BigAwardNum / 10)
    local num2   = BigAwardNum - num1 * 10
    --dump(BigAwardNum)
    --dump(num1, num2)
    local count1 = 1
    local count2 = 1

    self:delayFunc(function ()
        self.effect1 = GameEffect.createEffect(self, 4, 267, function()
        end, nil, false, false)
        self.effect1:addTo(self.nodes.Panel_effect_flash)
        self.effect1:setPosition(self.nodes.Panel_effect_flash:getContentSize().width / 2,
            self.nodes.Panel_effect_flash:getContentSize().height / 2)
        -- effect:setScaleX(2.5)
        self.effect1:setAnimation(0, "animation1", false)
        AudioUtils.playEffect('ui_tiger_jackpot')
    
        self:delayFunc(function()
            self.effect2 = GameEffect.createEffect(self, 4, 268, function(eventName)
                if (tonumber(eventName) == num1) and (count1 == 2) then
                    self.effect2:setTimeScale(0)
                elseif tonumber(eventName) == num1 then
                    count1 = count1 + 1
                end
            end, nil, false, false)
            self.effect2:addTo(self.nodes.Panel_effect_flash)
            self.effect2:setPosition(self.nodes.Panel_effect_flash:getContentSize().width / 2 - 80,
                self.nodes.Panel_effect_flash:getContentSize().height / 2)
            -- effect:setScaleX(2.5)

            self.effect2:setAnimation(0, "animation", true)
            AudioUtils.playEffect('ui_tiger_times')
    
            self.effect3 = GameEffect.createEffect(self, 4, 268, function(eventName)
                if tonumber(eventName) == num2 and count2 == 2 then
                    self.effect3:setTimeScale(0)
                    self:delayFunc(function(...)
                        -- body
                        self.effect1:removeFromParent()
                        self.effect2:removeFromParent()
                        self.effect3:removeFromParent()

                        local lighting_pos = self:getBigawardpos(self.lastPos)
                        self:startEff(lighting_pos)
                        -- self:effectPos(self.isTen)
                    end, 1)
                elseif tonumber(eventName) == num1 then
                    count2 = count2 + 1
                end
            end, nil, false, false)
            self.effect3:addTo(self.nodes.Panel_effect_flash)
            self.effect3:setPosition(self.nodes.Panel_effect_flash:getContentSize().width / 2 - 20,
                self.nodes.Panel_effect_flash:getContentSize().height / 2)
            -- effect:setScaleX(2.5)
            self.effect3:setAnimation(0, "animation", true)
        end, 1.2)
    end, (index - 1) * 3)

    
end
function UIActivityTurntable:openGift()
    if not self.isFinish then
        return
    end
    for i,v in ipairs(self.gifts) do
        local Panel_effect = g_seekWidgetByName(v,"Panel_effect")
        Panel_effect:removeAllChildren()
    end
    if ItemCache.getItemCount(g_tab("TAB_GlobleValue", 10425, "Value")) < 1 or (self.isTen and ItemCache.getItemCount(g_tab("TAB_GlobleValue", 10425, "Value")) < 10) then
        -- return g_showTipsById(3675)
        return g_openDlgWithName("UIGetAway", nil, {g_tab("TAB_GlobleValue", 10425, "Value")})

    end
    for i,v in ipairs(self.gifts) do
        g_seekWidgetByName(v,"Image_sure"):hide()
    end

    self.isPlaying = true 
    if self.isTen then
        local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
        reader.gmid = self.data.gmid
        reader.type = 1
        reader.index = 10
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ, reader)
    else
        local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
        reader.type = 1
        reader.index = 1
        reader.gmid = self.data.gmid
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
    end
end

function UIActivityTurntable:openGetway()
    g_openDlgWithName("UIGetAway", nil, { g_tab("TAB_GlobleValue", 10425, "Value") })
end

function UIActivityTurntable:update()
    if  g_server_time >= self.data.endtime then
        self.nodes.Text_time:setString(string.format(g_getStrById(1841)))
    else
          local str,senconds = g_getTimeLoadString(self.data.endtime)
        self.nodes.Text_time:setString(string.format(str))
    end
end

function UIActivityTurntable:setStaticRota()
    local rot = cc.DelayTime:create(0.5)
    local index =  self.startPos or 1
    -- if self.newPos > 0 then
    --     index = self.newPos
    -- elseif self.startPos > 0 then
    --     index = self.startPos or 1
    -- else
    --     index = 1
    -- end

    --dump(index)
    local roteEnd = cc.CallFunc:create(function ()
        if not self.isplaying then
            -- printf("-------------------------------------->",index)
            if self.gifts[index - 1] then
                g_seekWidgetByName(self.gifts[index - 1], "Image_sure"):hide()
            elseif index == 1 then
                g_seekWidgetByName(self.gifts[#self.gifts], "Image_sure"):hide()
            end
            ---- dump(self.startPos)
            ---- dump(self.newPos)
            ---- dump(index)
            g_seekWidgetByName(self.gifts[index], "Image_sure"):show()
            if index == #self.gifts then
                index = 1
            else
                index = index + 1
            end
        else
            index = self.startPos
        end
    end)
    local seq = cc.Sequence:create(rot,roteEnd)
    local action_ = cc.RepeatForever:create(seq)
    self:runAction(action_)
end

function UIActivityTurntable:shineAction(startPos, endPos,isTen)
    ---- ----dump(startPos)
    ---- ----dump(endPos)
    ---- ----dump(self.rewardlist)
    ------dump(self.lastPos)
    local num = 1 -- 转动的圈数
    function setRoad(start)
        local road = {}
        for i = start, 28 do
            table.insert(road, i)
        end
        -- 停点在下一圈
        if startPos > endPos then
            for i = 1, 28 do
                table.insert(road, i)
            end
            for i = 1, endPos do
                table.insert(road, i)
            end
        else
            for i = 1, startPos do
                table.insert(road, i)
            end
            for i = startPos, endPos do
                table.insert(road, i)
            end
        end
        return road
    end

    local road = setRoad(startPos, endPos)
    dump(#road)
    function shine(index)
        AudioUtils.playEffect('ui_tiger_roulette')
        local node = self.gifts[road[index]]
        local cursor = g_seekWidgetByName(node, "Image_sure")
        dump(index)
        if node then
            local needDelay = nil
            if index > 28 then
                needDelay = cc.DelayTime:create(0.03 + (index - 28) * 0.01)
            else
                needDelay = cc.DelayTime:create(0.03)
            end
            local needHide = cc.CallFunc:create(function()
                -- cursor:hide()
                local effect2 = GameEffect.createEffect(self, 4, 264, nil, function ()
                    -- effect2:removeFromParent()
                end, false, false)
                effect2:addTo(node)
                effect2:setPosition(node:getContentSize().width / 2, node:getContentSize().height / 2)
                if road[index] == 1 then
                    effect2:setScale(1.5)
                else
                    -- effect2:setScale(1.5)
                end
                effect2:setAnimation(0, "animation", false)
            end)
            local needDelay2 = cc.DelayTime:create(0.01)
            local needShow = cc.CallFunc:create(function()
                -- cursor:show()
            end)
            local toNext = cc.CallFunc:create(function()
                if index == #road then
                else
                    index = index + 1
                    shine(index)
                end
            end)
            local seq = nil
            if index == 1 then
                seq = cc.Sequence:create(needDelay, needHide, toNext)
                local effect = GameEffect.createEffect(self, 4, 263, nil, nil, false, false)
                effect:addTo(self.nodes.Panel_effect_flash)
                effect:setPosition(self.nodes.Panel_effect_flash:getContentSize().width / 2, self.nodes.Panel_effect_flash:getContentSize().height / 2)
                -- effect:setScaleX(2.5)
                effect:setAnimation(0, "animation1", true)
            elseif index == #road then
                seq = cc.Sequence:create(needDelay, needShow)
                -- 
                dump(g_server_time)
                AudioUtils.stopEffect()
                
                self:effectPos(isTen)
                self:lightIndexPos(self.newPos)

            else
                seq = cc.Sequence:create(needDelay, needShow, needDelay2, needHide, toNext)
            end
            -- node:stopAllActions()
            node:runAction(seq)
        end
    end

    shine(1)
    dump(g_server_time)
end

function UIActivityTurntable:startEff(arry)
    -- body
    function light_eff(index)
        -- body
        self.nodes.Panel_effect_flash:removeAllChildren()
        local node_light = g_seekWidgetByName(self.gifts[arry[index]], "Panel_effect")
        local effect = GameEffect.createEffect(self, 4, 263, nil, nil, false, false)
        effect:addTo(self.nodes.Panel_effect_flash)
        effect:setPosition(self.nodes.Panel_effect_flash:getContentSize().width / 2,
            self.nodes.Panel_effect_flash:getContentSize().height / 2)
        -- effect:setScaleX(2.5)
        AudioUtils.playEffect('ui_tiger_extract')

        effect:setAnimation(0, "animation2", false)
        -- 特效角度
        local angle = 0
        if self.nodes.Panel_effect_flash:getPositionX() < self.gifts[arry[index]]:getPositionX() then
            angle = getAngleByPos(
                cc.p(self.nodes.Panel_effect_flash:getPositionX(),
                    self.nodes.Panel_effect_flash:getPositionY()),
                cc.p(self.gifts[arry[index]]:getPositionX(), self.gifts[arry[index]]:getPositionY()))
            -- angle = math.floor(angle / 2) * 2
            effect:setRotation(-angle)
            local distance = cc.pGetDistance(
                cc.p(self.nodes.Panel_effect_flash:getPositionX(),
                    self.nodes.Panel_effect_flash:getPositionY()),
                cc.p(self.gifts[arry[index]]:getPositionX(), self.gifts[arry[index]]:getPositionY()))
            effect:setScaleX(distance / 314)
        else
            angle = getAngleByPos(cc.p(self.gifts[arry[index]]:getPositionX(), self.gifts[arry[index]]:getPositionY()),
                cc.p(self.nodes.Panel_effect_flash:getPositionX(),
                    self.nodes.Panel_effect_flash:getPositionY()))
            -- angle = math.floor(angle / 2) * 3
            effect:setRotation(-angle + 180)
            local distance = cc.pGetDistance(
                cc.p(self.gifts[arry[index]]:getPositionX(), self.gifts[arry[index]]:getPositionY()),
                cc.p(self.nodes.Panel_effect_flash:getPositionX(),
                    self.nodes.Panel_effect_flash:getPositionY()))
            effect:setScaleX(distance / 314)
        end
        local effect2 = GameEffect.createEffect(self, 4, 264, nil, nil, false, false)
        effect2:addTo(node_light)
        effect2:setPosition(node_light:getContentSize().width / 2, node_light:getContentSize().height / 2)
        if arry[index] == 1 then
            effect2:setScale(1.5)
            self:playBigawardEff(index)
        else
            effect2:setScale(2)
        end
        effect2:setAnimation(0, "animation", true)

        if index == #arry then
            if self.isBigAward and #arry == 1 then
            else
                self:delayFunc(function()
                    self:getReward()
                end, 1)
            end
        else
            self:delayFunc(function()
                index = index + 1
                light_eff(index)
            end, 0.5)
        end
    end

    if next(arry) then
        self:delayFunc(function()
            light_eff(1)
        end, 0.5)
    end
end



function UIActivityTurntable:effectPos(isTen)
    -- 电超级大奖→播宝箱倍数→电奖励物品

    if isTen then
        if self.isBigAward then
            self:startEff({ 1 })
        else
            local lighting_pos = self:getMaxRewardpos(self.lastPos)
            -- 闪电击中格子
            if next(lighting_pos) then
                self:startEff(lighting_pos)
                -- if lighting_pos[1] == 1 then
                --     -- 大奖倍数动画
                --     self:delayFunc(function()
                --         self.rewardlist = {}
                --         self:effectPos(false)
                --     end, #lighting_pos * 0.5+1)
                -- else
                --     self:startEff(lighting_pos)
                -- end
            else
                local last_pos = {}
                table.insert(last_pos, self.newPos)
                self:startEff(last_pos)
            end
        end
        -- self:delayFunc(function()
        --     g_award(self.award)
        --     self.award = {}
        --     self.isFinish = true
        -- end,#lighting_pos*0.5+1)
    else
        if self.isBigAward then
            self:startEff({ 1 })
        else
            if next(self.rewardlist) then
                local last_pos = {}
                for i = 1, #self.lastPos do
                    if i == 1 then
                    else
                        table.insert(last_pos, self.lastPos[i])
                    end
                end
                self:startEff(last_pos)
            else
                local last_pos = {}
                table.insert(last_pos, self.newPos)
                self:startEff(last_pos)
            end
        end
        -- if next(self.rewardlist) then
        --     local pos = self:getMaxRewardpos(self.lastPos)
        --     self:startEff(pos)
        --     self:delayFunc(function()
        --         self.rewardlist = {}
        --         self:effectPos(false)
        --     end, #self.rewardlist * 0.5+1)
        --     -- last_pos = self:getMaxRewardpos(self.lastPos)
        --     -- table.insert(last_pos,self.lastPos[#self.lastPos])
        -- else
        --     local last_pos = {}
        --     table.insert(last_pos,self.newPos)
        ----     ----dump(last_pos)
        --     self:startEff(last_pos)
        -- end
        -- g_award(self.award)
        -- self.award = {}
        -- self.isFinish = true
    end
end
function UIActivityTurntable:getBigawardpos(lastPos)
    local startIndex = table.indexOf(lastPos, self.rewardlist[1].sort)

    local lastIndex = #lastPos
    for i = 1, #lastPos do
        if lastPos[i] == 1 then
            lastIndex = i
        end
    end
    dump(self.rewardlist)
    dump(lastPos)
    -- 最大奖励下的中奖格子
    local reward_pos = {}
    for i = 1, self.rewardlist[1].times do
        table.insert(reward_pos, lastPos[startIndex + i])
    end
    dump(reward_pos)

    return reward_pos
end

function UIActivityTurntable:getMaxRewardpos(lastPos)
    
    table.sort(self.rewardlist,function (a,b)
        return a.times > b.times
    end)
    --dump(self.rewardlist)
    ----dump(self.lastPos)
    ------dump(self.multiplePos)
    local reward_pos = {}
    -- if next(self.rewardlist) then
    -- 只电每次抽奖的结果(倍数格+普通格)=>倍数格下的结果不要
    local reward_pos = table.clone(lastPos)
    if next(self.rewardlist) then
        if self.isTen then
            for i, v in ipairs(self.rewardlist) do
                local del = table.indexOf(reward_pos, v.sort)
                --dump(del)
                for _i = 1, v.times + 1 do
                    table.remove(reward_pos, del)
                end
            end
            for i = #self.rewardlist, 1, -1 do
                table.insert(reward_pos, 1, self.rewardlist[i].sort)
            end
        else
            reward_pos[1] = nil
        end
    end
    return reward_pos
end

function UIActivityTurntable:turnplateAction()
    local isTen = false
    if self.isTen then
        isTen = true
    else
        isTen = false
    end
    if next(self.rewardlist) then
        self.rewardlist = table.clone(self.rewardlist)
        table.sort(self.rewardlist, function(a, b)
            return a.times > b.times
        end)
        -- self:shineAction(self.startPos,self.rewardlist[1].sort,isTen)
        -- self.shineAction(self.startPos,self.newPos,isTen)
    else
    end
    --dump(self.startPos)
    --dump(self.newPos)
    self:shineAction(self.startPos, self.newPos, isTen)
end

function UIActivityTurntable:lightIndexPos(index)
    for i = 1, 28 do
        if i == index then
            local cursor = g_seekWidgetByName(self.gifts[i], "Image_sure"):show()
        else
            local cursor = g_seekWidgetByName(self.gifts[i], "Image_sure"):hide()
        end
    end
        
end

function UIActivityTurntable:getReward()
    if next(self.award) then
        self:showAward(self.award)
        self.award = {}
        self.isFinish = true
    end
    for i,v in ipairs(self.gifts) do
        local Panel_effect = g_seekWidgetByName(v,"Panel_effect")
        Panel_effect:removeAllChildren()
    end
    self.node_center:removeAllChildren()
end

function UIActivityTurntable:onExit()
    self:changeState()

    self:getReward()
end
function UIActivityTurntable:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
        if reader.returncode == 0 then
            local lastPos = {}
            for i, v in ipairs(reader.returnparam) do
                table.insert(lastPos, v)
            end
            if next(lastPos) then
                self.lastPos = table.clone(lastPos)
            end
            if not next(lastPos) then
                -- 宝箱领奖
                g_award(reader)
            else
                if reader.lottery_pos > 0 then
                    self.newPos = reader.lottery_pos
                end
                --dump(self.newPos)
                --dump(self.lastPos)
                printLog(reader)
                self.rewardlist = {}
                self.isBigAward = false
                self.BigAwardNum = 1
                for i, v in ipairs(reader.lottery) do
                    if v then
                        local lottery = {}
                        lottery.sort = v.sort
                        lottery.times = v.times
                        table.insert(self.rewardlist, lottery)
                    end
                end
                table.sort(self.rewardlist, function(a, b)
                    return a.times > b.times
                end)
                if next(self.rewardlist) then
                    if self.rewardlist[1].sort == 1 then
                        self.isBigAward = true
                        self.BigAwardNum = self.rewardlist[1].times
                    end
                end
                --dump(self.rewardlist)

                if next(self.lastPos) then
                    self.award = reader
                    self.isOver = false
                    self.isFinish = false
                    if self.isJump then
                        self:lightIndexPos(self.newPos)
                        self:getReward()
                        self.isplaying = true
                        -- self:stopAllActions()
                    else
                        self.isplaying = true
                        self:turnplateAction()
                    end
                else
                end
            end

            -- 刷新进度和新的起始位置
            local update = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
            update.gmid:append(reader.gmid)
            NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], update)
        end
    end
    
end


function UIActivityTurntable:showAward(reader)
    local award = {}
    for i, v in ipairs(reader.award) do
        local data = {}
        data.configid = v.configid
        data.count = v.count
        data.id = v.id
        if v.star and v.star ~= 0 then
            data.star = v.star
        end
        if v.lv and v.lv ~= 0 then
            data.lv = v.lv
        end
        if v.breaklv and v.breaklv ~= 0 then
            data.breaklv = v.breaklv
        end
        table.insert(award, data)
    end
    if  #award == 0 then
        return
    end
    local func = function()
        self.isplaying = false
        -- self:stopAllActions()
        -- self:setStaticRota()
    end
    if  #award >= 10 then
        g_openDlgWithName("UIRewardNew",DlgManager._border,{award = award,func = func})
    else
        if g_manager:findMoreAny('UIReward') then
            g_openDlgWithNameMore("UIReward",DlgManager._border,{award = award, moreui= math.random(999999),func = func})
        else
            g_openDlgWithName("UIReward",DlgManager._border,{award = award,func = func})
        end
    end  
end
return UIActivityTurntable