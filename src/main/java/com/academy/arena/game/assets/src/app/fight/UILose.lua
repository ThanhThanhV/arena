local UILose = class("UILose",UIBase)

function UILose:onInit()
    self.csbPath = "res/ccs/UILose.csb"
    self:createNode()
    self.u_delayTime = 0.2 + g_now_time()
    self.fight_type = self._args.fight_type
    self.moreUIType = self._args.fight_type
    self.battleData = self._args.battleData
    self.award = self._args.award
    self.fight_des = self._args.fight_des
    self.leftName = self._args.leftName
    self.rightName = self._args.rightName
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    if  self.fight_type == GameConst.FIGHT_TYPE_2001 then  
        self.Text_close_time:hide()
    end    
    self.fightnum = 0
    dump(self.fight_type)
    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))
    self.Text_data = g_seekWidgetByName(self._root,"Text_data")
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    local time = g_tab("TAB_GlobleValue",10001,"Value")
    self.endtime = time + g_now_time()
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        if  self.fight_type ~= GameConst.FIGHT_TYPE_2001 then
            self:close()
        end
    end)
    self:runAction(cc.Sequence:create(delay,cal))

    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_3",false)
    effect:addTo(self.Panel_win_effect)
    self.Text_fight_fun:setString(self.fight_des)
    if self.fight_type == GameConst.FIGHT_TYPE_2004 then
        self.Text_fight_fun:setString(g_tab("TAB_HunterAnt",g_player.antKingLevel,"s_Name"))
    end
    self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
    self.Text_back = g_seekWidgetByName(self._root,"Text_back")
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")

    self.Button_fun_1 = g_seekWidgetByName(self._root,"Button_fun_1",handler(self,self.showFtnFunc1))
    self.Button_fun_2 = g_seekWidgetByName(self._root,"Button_fun_2",handler(self,self.showFtnFunc2))
    self.Button_fun_3 = g_seekWidgetByName(self._root,"Button_fun_3",handler(self,self.showFtnFunc3))
    self.Button_fun_4 = g_seekWidgetByName(self._root,"Button_fun_4",handler(self,self.showFtnFunc4))
    self.Button_back  = g_seekWidgetByName(self._root,"Button_back",handler(self,self.showStronger))
    self.Button_sure  = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))

    if GAME_NAME == "xiyou" then
        self.Panel_mvp_hero = g_seekWidgetByName(self._root,"Panel_mvp_hero")

        local configid = 0
        local starlv = 0
        local max_atk_score = 0
        for i,v in ipairs(self.battleData.notes) do
            if v.position <= 9 then
                if v.hurt + v.cure >= max_atk_score then
                    max_atk_score = v.hurt + v.cure
                    configid = v.configid
                    starlv = v.star
                end

            end
        end
        local starMd = LocalData.getHeroBaseInfo(configid,starlv)
        local effect  = GameEffect.createEffect(self,5,starMd.PictureID,nil,nil,false)
        self.Panel_mvp_hero:removeAllChildren()
        effect:setPosition(self.Panel_mvp_hero:getContentSize().width/2,self.Panel_mvp_hero:getContentSize().height/2)
        effect:setAnimation(0,"animation",true)
        effect:addTo(self.Panel_mvp_hero)
        

    end
    g_seekWidgetByName(self.Button_fun_1,"Text_btn")
    g_seekWidgetByName(self.Button_fun_2,"Text_btn")
    g_seekWidgetByName(self.Button_fun_3,"Text_btn")
    g_seekWidgetByName(self.Button_fun_4,"Text_btn")
    AudioUtils.playEffect('lose')

    self:drawMazeResult()
end

function UILose:drawMazeResult()
    if self.fight_type == GameConst.FIGHT_TYPE_9000 then
        self:stopAllActions()
        local time = g_tab("TAB_GlobleValue",10001,"Value")
        self.endtime = time + g_now_time()
        local delay = cc.DelayTime:create(time)
        local cal = cc.CallFunc:create(function ( ... )
            if  self.fight_type ~= GameConst.FIGHT_TYPE_2001 then
                self:close()
            end
        end)
        self:runAction(cc.Sequence:create(delay,cal))

        self.nodes.Button_again:hide()
        self.nodes.Panel_hp:hide()
        self.nodes.Panel_challage:hide()
        local alivehp = 0
        for i,v in ipairs(MazeCache.MazeData.herolist) do
            if v.id == MazeCache.MazeData.selecthero then
                alivehp = v.value[2]
            end
        end
        self.nodes.Text_hp:setString((alivehp/100)..'%')
        self.nodes.Text_challage:setString(string.format(g_getStrById(2217), MazeCache.MazeData.challengeCount))
        ----
            --已勾选【跳过并连续战斗】
            -- 我方未阵亡 --血量-场次-挑战
            -- 我方阵亡   --场次

            --未勾选【跳过并连续战斗】
            -- 我方未阵亡 --血量-挑战
            -- 我方阵亡   --
        ----
        dump(MazeCache.MazeData.herolist)
        dump(MazeCache.MazeData.selecthero)
        dump(alivehp)
        dump(self.battleData.returncode)
        if alivehp > 0 then
            if GameUserDefault.getString('MazeJump'..g_player.id) == "true" then
                self.nodes.Panel_hp:show()
                self.nodes.Panel_challage:show()
            else
                self.nodes.Panel_hp:show()
                self.nodes.Panel_hp:setPositionY(504)
            end
            self.nodes.Button_again:show()
            self:addTouchEventListenerWithType(self.nodes.Button_again, function()
                self.fightnum = 0
                local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
                reader.openpos = self._args.openpos
                reader.val = self._args.bossId
                NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
            end)
        else
            if GameUserDefault.getString('MazeJump'..g_player.id) == "true" then
                self.nodes.Panel_challage:show()
                self.nodes.Panel_challage:setPositionY(504)
            else
                --
            end
        end
    else
        self.nodes.Button_again:hide()
        self.nodes.Panel_hp:hide()
        self.nodes.Panel_challage:hide()
    end
end

function UILose:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP and reader.returncode == 0 then
        if GameUserDefault.getString('MazeJump'..g_player.id) == "true" then
            MazeCache.MazeData.challengeCount = MazeCache.MazeData.challengeCount + 1
            self.fightnum = self.fightnum + 1
            if reader.data.returncode == 1 then
                self:close()
            else
                if self.fightnum < 5 then
                    local alivehp = 0
                    for i,v in ipairs(MazeCache.MazeData.herolist) do
                        if v.id == MazeCache.MazeData.selecthero then
                            alivehp = v.value[2]
                        end
                    end
                    dump(MazeCache.MazeData.herolist)
                    dump(MazeCache.MazeData.selecthero)
                    dump(alivehp)
                    if alivehp > 0 then
                        local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
                        reader.openpos = self._args.openpos
                        reader.val = self._args.bossId
                        NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
                    else
                        self.fightnum = 0
                        self.battleData = UILine:getBattleData(reader)
                        self.award = reader.award
                        self:drawMazeResult()
                    end
                else
                    self.fightnum = 0
                    self.battleData = UILine:getBattleData(reader)
                    self.award = reader.award
                    self:drawMazeResult()
                end
            end
        else
            local battleData = UILine:getBattleData(reader)
            self._args.otherdata = self._args.otherdata or {}
            self._args.otherdata.bossId = self._args.bossId
            self._args.otherdata.openpos = self._args.openpos
            FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_9000, battleData.def.name, g_player.name, MazeCache.MazeData.enemy_name, reader.award, self._args.otherdata)
            FightCache.setBattleData(battleData,1,1)
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_9000,rightname = MazeCache.MazeData.enemy_name,battleData = battleData,bossId = self._args.bossId,openpos = self._args.openpos})
            self:close()
        end
    end
end

function UILose:closeUI()
    if g_now_time() < self.u_delayTime then
        return
    end
    if self.fight_type == GameConst.FIGHT_TYPE_9000 then
        NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
    end
    self:close()
    -- g_checkNeedGuildTask()
    if g_manager:find("UIHookFunction") then
        g_manager:find("UIHookFunction"):checkOpen()
    end
end

-- 变强
function UILose:showStronger( ... )
    -- g_showTipsById(161)
    g_openDlgWithName("UIStrongerRefer")
end

--召唤
function UILose:showFtnFunc1( ... )
    self:closeUI()
    for i,v in pairs(g_manager.uiTables) do
        if i == "UIMainHomeTitle" or i == "UIMainHome" or i == "UIMainHomeChat" or i == "UICityActivity" then
        else
            g_closeDlgWithName(i)
        end
    end
    g_openDlgWithName("UICall",DlgManager._ui)
end

--英雄
function UILose:showFtnFunc2( ... )
    self:closeUI()

    for i,v in pairs(g_manager.uiTables) do
        if i == "UIMainHomeTitle" or i == "UIMainHome" or i == "UIMainHomeChat" or i == "UICityActivity" then
        else
            g_closeDlgWithName(i)
        end
    end
    g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
end

--装备
function UILose:showFtnFunc3( ... )
    self:closeUI()
    for i,v in pairs(g_manager.uiTables) do
        if i == "UIMainHomeTitle" or i == "UIMainHome" or i == "UIMainHomeChat" or i == "UICityActivity" then
        else
            g_closeDlgWithName(i)
        end
    end
    g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
end

--神器
function UILose:showFtnFunc4( ... )
    self:closeUI()
    for i,v in pairs(g_manager.uiTables) do
        if i == "UIMainHomeTitle" or i == "UIMainHome" or i == "UIMainHomeChat" or i == "UICityActivity" then
        else
            g_closeDlgWithName(i)
        end
    end
    g_openDlgWithName("UIMagic",DlgManager._ui)
end

function UILose:showFightData( ... )
    -- g_showTipsById(161)
    if self.battleData then
        if self._args.fight_type == GameConst.FIGHT_TYPE_12000 and #self._args.datalist > 1 then
            g_openDlgWithName("UIWarVideoList",nil, {otherdata = self._args.otherdata, level = self._args.level})
        else
             if self._args.isMangLine then
                g_openDlgWithName("UISupremacyData",DlgManager._tips,{notes = self.battleData,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
            else
                g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
            end
        end
    end
end

function UILose:onExit()
   
     if self.fight_type == GameConst.FIGHT_TYPE_19000 then
        if g_manager:find("UIThreeWays") and ThreeWaysCache.battleData.SupportID then
            g_manager:find("UIThreeWays"):setShowStr(3)
        end
    end
end

function UILose:update()
    local leveTime = math.floor(self.endtime - g_now_time())
    if leveTime <= 0 then
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

return UILose