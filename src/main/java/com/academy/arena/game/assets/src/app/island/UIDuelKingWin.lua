local UIDuelKingWin = class("UIDuelKingWin",UIBase)

function UIDuelKingWin:onInit()
	self.csbPath = "res/ccs/UIDuelKingWin.csb"
    self:createNode()
    self.score = self._args.score or DuelkingCache.fightendinfo.score
    self.death = self._args.death or DuelkingCache.fightendinfo.death
    self.round = self._args.round or DuelkingCache.fightendinfo.round
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    self.Text_round_num = g_seekWidgetByName(self._root,"Text_round_num")
    self.Text_hero_num = g_seekWidgetByName(self._root,"Text_hero_num")
    self.Text_score_num = g_seekWidgetByName(self._root,"Text_score_num")
    self.Image_head = g_seekWidgetByName(self._root,"Image_head")
    self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
    self.Text_exp_num = g_seekWidgetByName(self._root,"Text_exp_num")
    self.Text_my_lv = g_seekWidgetByName(self._root,"Text_my_lv")
    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")
    g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.openData))
    self.endtime = 3 + g_now_time()
    local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation_2",false)
    AudioUtils.playEffect("win")
    NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
    self:drawUI()
end

function UIDuelKingWin:drawUI()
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
    self.Text_fight_fun:setString(g_player.name)
    self.Text_score_num:setString(self.score)
    self.Text_my_lv:setString(g_player.lv)
    -- self.Text_history_num:setString(DuelkingCache.duelking[])
    g_setPlayerIcon(self,self.nodes.Image_head,g_player.configid,g_player.head_frame)
    self.exp = g_tab("TAB_RoleExp",g_player.lv,"Exp")
    self.LoadingBar_exp:setPercent(100 *g_player.exp/self.exp)
    self.Text_exp_num:setString(g_player.exp.."/"..self.exp)
end

function UIDuelKingWin:update()
	local leveTime = math.floor(self.endtime - g_now_time())
    if leveTime <= 0 then
        self.Text_close_time:hide()
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

function UIDuelKingWin:openData()
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.battleData.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battleData})
    NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
end

function UIDuelKingWin:sure()
    if g_manager:find("UIDuelKingdom") then
        g_openDlgWithName("UIDuelKingdomChoose",nil,{iscall = false,isSelect = true,curLevel = DuelkingCache.curLevel})
    end
    self:close()
end

function UIDuelKingWin:onExit()
    local UIDuelKingdom = g_manager:find("UIDuelKingdom")
    if UIDuelKingdom then
        UIDuelKingdom.losePage = nil
    end
end

return UIDuelKingWin