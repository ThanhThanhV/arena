local UIDuelKingLose = class("UIDuelKingLose",UIBase)

function UIDuelKingLose:onInit()
	self.csbPath = "res/ccs/UIDuelKingLose.csb"
    self:createNode()
    self.death = self._args.death or DuelkingCache.fightendinfo.death
    self.round = self._args.round or DuelkingCache.fightendinfo.round
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.openData))
    g_seekWidgetByName(self._root,"Button_fun_1",handler(self,self.openStore))
    g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    self.Text_round_num = g_seekWidgetByName(self._root,"Text_round_num")
    self.Text_hero_num = g_seekWidgetByName(self._root,"Text_hero_num")
    self.endtime = 3 + os.time()
    local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation_3",false)
    AudioUtils.playEffect("lose")
    self:drawUI()
end

function UIDuelKingLose:drawUI()
    local deathNum = 0
    local roundNum = 0
    for i,v in ipairs(self.death) do
        deathNum = deathNum + v
    end
    for i,v in ipairs(self.round) do
        roundNum = roundNum + v
    end
    self.Text_round_num:setString(roundNum)
    self.Text_hero_num:setString(deathNum)
end

function UIDuelKingLose:openData()
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.battleData.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battleData})
end

function UIDuelKingLose:openStore()
    g_openDlgWithName("UICall",DlgManager._ui)
    self:close()
end

function UIDuelKingLose:update()
    local leveTime = math.floor(self.endtime - os.time())
    if leveTime <= 0 then
        self.Text_close_time:hide()
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

function UIDuelKingLose:onExit()
    local UIDuelKingdom = g_manager:find("UIDuelKingdom")
    if UIDuelKingdom then
        UIDuelKingdom.losePage = self._args.curIndex
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)

end

-- function UIDuelKingLose:

return UIDuelKingLose