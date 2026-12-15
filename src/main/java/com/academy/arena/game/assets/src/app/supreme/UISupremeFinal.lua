
local UISupremeFinal = class("UISupremeFinal",UIBase)

function UISupremeFinal:onInit()
    self.csbPath = "res/ccs/UISupremeFinal.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_season, handler(self, self.btnTouchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_reward, handler(self, self.btnTouchHandler))
    self.btns = {self.nodes.Button_compete, self.nodes.Button_guessing, self.nodes.Button_race, self.nodes.Button_rank, self.nodes.Button_heats_rank}
    self.panels = {self.nodes.Panel_wait, self.nodes.Panel_compete, self.nodes.Panel_race, self.nodes.Panel_rank, self.nodes.Panel_heats_rank}
    for i,v in ipairs({self.showCompete, self.showGuessing, self.showRace, self.showRank, self.showHeatsRank}) do
        self.btns[i].pageindex = i
        self.panels[i].pageindex = i
        self.panels[i]:hide()
        self.panels[i].showfunc = v
        self:addTouchEventListenerWithType(self.btns[i], handler(self, self.changeRacePanelView))
    end
    self:changeRacePanelView(self.btns[1])
    self:addReddot(self.__cname, self.nodes.Button_season, -10, -15, TopCompetitionCache.reddotChampFinalPre, 1)
    self:addReddot(self.__cname, self.nodes.Button_guessing, -10, -15, TopCompetitionCache.reddotChamFinalGuess, 1)
end

function UISupremeFinal:onEnter()
    g_setDefaultLinetype(21)
    g_openDlgWithName("UISupremeFinalBiliShow",DlgManager._study )
end

function UISupremeFinal:changeRacePanelView(sender)
    self.pageindex = sender.pageindex
    for i,v in ipairs(self.panels) do
        if v.pageindex == self.pageindex then
            if i == 2 or i == 4 or i == 5 then --协议返回
            else
                v:show()
            end
            handler(self, v.showfunc)()
        else
            v:hide()
        end
    end
    self:chagenPanelTitleView()
end

function UISupremeFinal:chagenPanelTitleView()
    for i,v in ipairs(self.btns) do
        if i == self.pageindex then
            self.btns[i]:setBright(false)
            self.btns[i]:getChildren()[1]:setColor(cc.c3b(113,49,11))
        else
            self.btns[i]:setBright(true)
            self.btns[i]:getChildren()[1]:setColor(cc.c3b(242,226,176))
        end
    end
    if self.pageindex == 1 or self.pageindex == 2 then
        self.nodes.Panel_title:show()
        self.nodes.Panel_move:show()
        self.nodes.Button_detain:show()
        if self.pageindex == 1 then
            self.nodes.Button_challenge:show()
            self.nodes.Button_riddle:hide()
        else
            self.nodes.Button_riddle:show()
            self.nodes.Button_challenge:hide()
        end
    else
        self.nodes.Panel_title:hide()
        self.nodes.Panel_move:hide()
        self.nodes.Button_detain:hide()
        self.nodes.Button_riddle:hide()
        self.nodes.Button_challenge:hide()
    end
    if not self.nodes.Panel_title.listener then
        self.nodes.Panel_title.listener = true
        self.nodes.Button_barrage.isShowBili = true
        self.nodes.Panel_move.moveIsAction = true
        self.nodes.Panel_move.initPos = cc.p(self.nodes.Panel_move:getPositionX(),self.nodes.Panel_move:getPositionY())
        self.nodes.Panel_move.movePos = cc.p(self.nodes.Button_detain:getPositionX()+100,self.nodes.Panel_move:getPositionY())
        self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.titleTouchHandler))
        self:addTouchEventListenerWithType(self.nodes.Button_write, handler(self, self.titleTouchHandler))
        self:addTouchEventListenerWithType(self.nodes.Button_barrage, handler(self, self.titleTouchHandler))
        self:addTouchEventListenerWithType(self.nodes.Button_detain, handler(self, self.titleTouchHandler))
        self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.titleTouchHandler))
        self:addTouchEventListenerWithType(self.nodes.Button_riddle, handler(self, self.titleTouchHandler))
    end
    if self.pageindex == 1 then
        if self.compete_status == 1 then
            local opentime = g_server_time + (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday) * 24 * 3600
            local opendate = string.split(os.date("%m %d", opentime), ' ')
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), opendate[1]..g_getStrById(1041)..opendate[2]..g_getStrById(1042)))
        elseif self.compete_status == 2 then
            self.nodes.Text_stage:setString('')
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), g_getStrById(3085)))
        elseif self.compete_status == 3 or self.compete_status == 4 or self.compete_status == 5 or self.compete_status == 6 then
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), string.format(g_getStrById(3033), TopCompetitionCache.final.cur_round)))
        elseif self.compete_status == 7 then
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), g_getStrById(1201)))
        end
    elseif self.pageindex == 2 then
        if self.compete_status == 1 then
            local opentime = g_server_time + (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday) * 24 * 3600
            local opendate = string.split(os.date("%m %d", opentime), ' ')
            self.nodes.Text_bout:setString(string.format(g_getStrById(3032), opendate[1]..g_getStrById(1041)..opendate[2]..g_getStrById(1042)))
        elseif self.compete_status == 2 then
            self.nodes.Text_stage:setString('')
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), g_getStrById(3085)))
        elseif self.compete_status == 3 or self.compete_status == 4 or self.compete_status == 5 or self.compete_status == 6 then
            self.nodes.Text_bout:setString(string.format(g_getStrById(3091), TopCompetitionCache.final.cur_round))
        elseif self.compete_status == 7 then
            self.nodes.Text_stage:setString('')
            self.nodes.Text_bout:setString(string.format(g_getStrById(3031), g_getStrById(1201)))
        end
    end
end

function UISupremeFinal:titleTouchHandler(sender)
    if sender == self.nodes.Button_tips then
        g_openDlgWithName("UIRule",nil,{82})

    elseif sender == self.nodes.Button_write then
        if self.nodes.Panel_move.isMove then
            return 
        end
        g_openDlgWithName("UISupremeFinalBili")

    elseif sender == self.nodes.Button_challenge then
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 21,uifrom = 'UISupremeFinal'})

    elseif sender == self.nodes.Button_riddle then
        g_openDlgWithName("UISupremeFinalGuess",DlgManager._ui)      

    elseif sender == self.nodes.Button_barrage then
        if self.nodes.Panel_move.isMove then
            return 
        end
        if self.nodes.Button_barrage.isShowBili then
            self.nodes.Button_barrage:setBright(false)
            g_manager:find("UISupremeFinalBiliShow"):hide()
        else
            self.nodes.Button_barrage:setBright(true)
            g_manager:find("UISupremeFinalBiliShow"):show()
        end
        self.nodes.Button_barrage.isShowBili = not self.nodes.Button_barrage.isShowBili

    elseif sender == self.nodes.Button_detain then
        if self.nodes.Panel_move.isMove then
            return 
        end
        local moveTo
        self.nodes.Panel_move.isMove = true
        if self.nodes.Panel_move.moveIsAction then
            moveTo = cc.MoveTo:create(0.1, self.nodes.Panel_move.movePos)
            self.nodes.Button_detain:setScaleX(-1)
        else
            moveTo = cc.MoveTo:create(0.1, self.nodes.Panel_move.initPos)
            self.nodes.Button_detain:setScaleX(1)
        end
        local cal = cc.CallFunc:create(function ( ... )
            self.nodes.Panel_move.isMove = false
        end)
        local seq = cc.Sequence:create(moveTo,cc.DelayTime:create(0.2), cal)
        self.nodes.Panel_move:runAction(seq)
        self.nodes.Panel_move.moveIsAction = not self.nodes.Panel_move.moveIsAction
    end
end

function UISupremeFinal:update()
    -- self.compete_status == 1 then --未开启，倒计时
    -- self.compete_status == 2 then --开始了，未开成
    -- self.compete_status == 3 then --开始了，没资格
    -- self.compete_status == 4 then --开始了，未开打
    -- self.compete_status == 5 then --开始了，开打了
    -- self.compete_status == 6 then --开始了，淘汰了
    -- self.compete_status == 7 then --结束了，不玩了
    if self.pageindex == 1 then
        if self.compete_status == 1 and self.compete_time >= g_server_time then --未开启，倒计时
            self.nodes.Text_time:setString(g_getTimeLoadString(self.compete_time , nil, true))
        elseif self.compete_status == 4 or self.compete_status == 5 or self.compete_status == 6 then
            if TopCompetitionCache.final.section == 1 then
                self.nodes.Text_time:setString(string.format(g_getStrById(1046), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            elseif TopCompetitionCache.final.section == 2 then
                self.nodes.Text_time:setString(string.format(g_getStrById(1047), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            elseif TopCompetitionCache.final.section == 3 then
                self.nodes.Text_time:setString(string.format(g_getStrById(1048), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            end
        end
    end
    if self.pageindex == 2 or self.pageindex == 1 then
        if self.compete_status == 1 and self.compete_time >= g_server_time then --未开启，倒计时
            self.nodes.Text_stage:setString(string.format(g_getStrById(1045), g_getTimeLoadString(self.compete_time , nil, true)))
        elseif self.compete_status == 3 or self.compete_status == 4 or self.compete_status == 5 or self.compete_status == 6 then
            if TopCompetitionCache.final.section == 1 then
                self.nodes.Text_stage:setString(string.format(g_getStrById(1046), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            elseif TopCompetitionCache.final.section == 2 then
                self.nodes.Text_stage:setString(string.format(g_getStrById(1047), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            elseif TopCompetitionCache.final.section == 3 then
                self.nodes.Text_stage:setString(string.format(g_getStrById(1048), g_getTimeLoadString(TopCompetitionCache.final.sec_endtime, nil, true)))
            end
        end
    end
end

function UISupremeFinal:initCompStatus()
    if g_server_time < TopCompetitionCache.final.start_time then
        self.compete_status = 1
        self.compete_time = TopCompetitionCache.final.start_time
    elseif TopCompetitionCache.final.section_time > 0 then
        if TopCompetitionCache.final.started == 0 then
            self.compete_status = 2
        else
            if TopCompetitionCache._myrank == 0 or TopCompetitionCache._myrank > g_tab('TAB_StageFinRule', 1, 'Rank') then
                self.compete_status = 3
            else
                self.compete_status = 4
                local versus = TopCompetitionCache.final.lastversus
                if versus and versus.atk and versus.atk.lineup.formationid > 0 then
                    self.compete_status = 5
                    if TopCompetitionCache.isNowStageWeedout(TopCompetitionCache.final.stage, TopCompetitionCache.final.round) then
                        
                    else
                        self.compete_status = 6
                    end
                end
            end
        end
    elseif TopCompetitionCache.final.section_time == 0 then
        self.compete_status = 7
    end
    print('self.compete_status', self.compete_status)
end

-- 竞赛
function UISupremeFinal:showCompete(reader)
    self.nodes.Panel_on_compete:hide()
    self.nodes.Panel_my_compete:hide()
    self.nodes.Panel_no_compete:hide()
    if g_server_time < TopCompetitionCache.final.start_time then
        self.nodes.Panel_on_compete:show()
        self.nodes.Text_des_0:setString('')
        self.nodes.Text_no_open:setString(string.format(g_getStrById(3031), g_getStrById(3034)))
        self.compete_status = 1
        self.compete_time = TopCompetitionCache.final.start_time
    elseif TopCompetitionCache.final.section_time > 0 then
        if TopCompetitionCache.final.started == 0 then
            self.compete_status = 2
            self.nodes.Panel_on_compete:show()
            self.nodes.Text_no_open:setString(string.format(g_getStrById(3031), g_getStrById(3085)))
            self.nodes.Text_contown:setString('')
            self.nodes.Text_stage:setString('')
            self.nodes.Text_des_0:setString('')
            self.nodes.Text_des:setString(g_getStrById(3086))
            self.nodes.Text_time:setString('')
        else
            if TopCompetitionCache._myrank == 0 or TopCompetitionCache._myrank > g_tab('TAB_StageFinRule', 1, 'Rank') then
                self.compete_status = 3
                self.nodes.Panel_on_compete:show()
                self.nodes.Text_no_open:setString(g_getStrById(3083))
                self.nodes.Text_contown:setString('')
                self.nodes.Text_des:setString(g_getStrById(3084))
                self.nodes.Text_time:setString('')
                self.nodes.Text_des_0:setString('')
            else
                self.compete_status = 4
                local versus = TopCompetitionCache.final.lastversus
                if versus and versus.atk and versus.atk.lineup.formationid > 0 then
                    self.compete_status = 5
                    self.nodes.Panel_my_compete:show()
                    local Button_look = g_seekWidgetByName(self.nodes.Panel_my_compete, 'Button_look'):hide()
                    local MaxStageWeedout = TopCompetitionCache.getMaxStageWeedout()
                    if TopCompetitionCache.isNowStageWeedout(TopCompetitionCache.final.stage, TopCompetitionCache.final.round) then
                        self.nodes.Text_tips:setString('')
                        if MaxStageWeedout == 7 and TopCompetitionCache.final.section == 3 then
                            if versus.result == 1 and versus.atk.playerid == g_player.id or versus.result == 0 and versus.def.playerid == g_player.id then
                                self.nodes.Text_tips:setString(g_getStrById(3090))
                            else
                                self.nodes.Text_tips:setString(g_getStrById(3089))
                            end
                            self.myrace_end = true
                        end
                        if TopCompetitionCache.final.section == 3 then
                            Button_look:show()
                        end
                    else
                        Button_look:show()
                        self.myrace_end = true
                        self.compete_status = 6
                        self.nodes.Text_tips:setString(string.format(g_getStrById(3088), 128 / math.pow(2, MaxStageWeedout - 1 - 1)))
                    end
                    self:setVersusPlay(versus, self.nodes.Panel_my_compete)
                    self:addTouchEventListenerWithType(Button_look, function()
                        g_fightVideo({instance = 'WORLDSERVER_001', battleid = TopCompetitionCache.final.lastversus.battleid})
                    end)
                end
            end
        end
    elseif TopCompetitionCache.final.section_time == 0 then
        self.compete_status = 7
        self.nodes.Panel_on_compete:show()
        self.nodes.Text_contown:setString('')
        self.nodes.Text_stage:setString('')
        self.nodes.Text_time:setString('')
        self.nodes.Text_des_0:setString('')
        self.nodes.Text_des:setString('')
        if TopCompetitionCache.final.started == 0 then
            self.nodes.Text_no_open:setString(string.format(g_getStrById(3031), g_getStrById(3085)))
            self.nodes.Text_des:setString(g_getStrById(3086))
        else
            self.nodes.Text_no_open:setString(string.format(g_getStrById(3031), g_getStrById(1201)))
            if not self.copy_Text_des then
                self.copy_Text_des = g_createRichLabelByCopy(self.nodes.Text_des_0)
            end
            if #TopCompetitionCache.RankRecord > 0 then
                self.copy_Text_des:setString(string.format(g_getStrById(3118), TopCompetitionCache.RankRecord[1].name, TopCompetitionCache.RankRecord[1].servername))
            else
                self.copy_Text_des:setString(string.format(g_getStrById(3118), g_getStrById(620), ''))
            end
        end
    end
    print('self.compete_status', self.compete_status)
end

function UISupremeFinal:setVersusPlay(versus, panel, isguess)
    local vsdata = {versus.atk, versus.def}
    local nodes = {g_seekWidgetByName(panel, 'Panel_blue_line'), g_seekWidgetByName(panel, 'Panel_red_line')}
    for i,v in ipairs(nodes) do
        local Image_head = g_seekWidgetByName(v, 'Image_head')
        g_setPlayerIcon(self,Image_head,vsdata[i].headid,vsdata[i].frameid,nil,vsdata[i].lv)
        local Text_player_name = g_seekWidgetByName(v, 'Text_player_name')
        Text_player_name:setString(vsdata[i].name)
        local Text_player_lv = g_seekWidgetByName(v, 'Text_player_lv')
        Text_player_lv:setString(string.format(g_getStrById(361), vsdata[i].lv))
        local Image_result = g_seekWidgetByName(v, 'Image_result')
        local Text_power_num = g_seekWidgetByName(v, 'Text_power_num')
        local Image_array = g_seekWidgetByName(v, 'Image_array')
        Image_array:loadTexture("ui_linearray_"..vsdata[i].lineup.formationid..".png",1)
        local Panel_artifact = g_seekWidgetByName(v, 'Panel_artifact')
        local magic = g_tab("TAB_Artifact",vsdata[i].lineup.weaponid)
        if magic then
            Panel_artifact:show()
            if vsdata[i].artifact.skinid and vsdata[i].artifact.skinid ~= 0  then
                magic = g_tab("TAB_ArtifactTrans",vsdata[i].artifact.skinid)
                g_loadTextureByCode(Panel_artifact,"res/icon/Magic/magic_"..magic.Icon..".png",self)
            else
                g_loadTextureByCode(Panel_artifact,"res/icon/Magic/magic_"..magic.Icon..".png",self)
            end
        else
            Panel_artifact:hide()    
        end
        Image_result:hide()
        if isguess == 'guess' then
            if self.compete_status == 7 then
                if i == 1 and versus.result == 1 then
                    Image_result:show()
                elseif i == 2 and versus.result ~= 1 then
                    Image_result:show()
                end
            end
        else
            if self.myrace_end then
                if i == 1 and versus.result == 1 then
                    Image_result:show()
                elseif i == 2 and versus.result ~= 1 then
                    Image_result:show()
                end
            end
        end
        local function getItemInfoById(data,id)
            for i,v in ipairs(data) do
                if v.id == id then
                    return v
                end
            end
            return nil
        end
        local power = 0
        if i == 1 then
            for j=1,9 do
                local Panel_hero_line = g_seekWidgetByName(v, 'Panel_hero_line_'..j)
                Panel_hero_line:removeAllChildren()
                if vsdata[i].lineup.heroid[j] > 0 then
                    local heroData = getItemInfoById(vsdata[i].hero, vsdata[i].lineup.heroid[j])
                    power = power + heroData.fight
                    local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                    nitem:setScale(0.7)
                    Panel_hero_line:addChild(nitem)
                    self:addTouchEventListenerWithType(Panel_hero_line,function ( sender )
                        if vsdata[i].playerid == 0 then
                            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = vsdata[i].item,totem = vsdata[i].totem})
                        else
                            g_look_all_hero({id = vsdata[i].playerid,serverinstance = vsdata[i].instance,heroid = heroData.id})
                        end
                    end)
                else
                    Panel_hero_line:setTouchEnabled(false)
                end
            end
        else
            for j=10,18 do
                local Panel_hero_line = g_seekWidgetByName(v, 'Panel_hero_line_'..j)
                Panel_hero_line:removeAllChildren()
                if vsdata[i].lineup.heroid[j-9] > 0 then
                    local heroData = getItemInfoById(vsdata[i].hero, vsdata[i].lineup.heroid[j-9])
                    power = power + heroData.fight
                    local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                    nitem:setScale(0.7)
                    Panel_hero_line:addChild(nitem)
                    self:addTouchEventListenerWithType(Panel_hero_line,function ( sender )
                        if vsdata[i].playerid == 0 then
                            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = vsdata[i].item,totem = vsdata[i].totem})
                        else
                           g_look_all_hero({id = vsdata[i].playerid,serverinstance = vsdata[i].instance,heroid = heroData.id})
                        end
                    end)
                else
                    Panel_hero_line:setTouchEnabled(false)
                end
            end
        end
        local Panel_other_help = g_seekWidgetByName(v, 'Panel_other_help')
        if vsdata[i].reliefer then
            local nitem = G_ItemAll:icon({configid = vsdata[i].reliefer.configid,netData = vsdata[i].reliefer,reliefer = true})
            power = power + vsdata[i].reliefer.fight
            nitem:setScale(0.7)
            Panel_other_help:addChild(nitem)
            self:addTouchEventListenerWithType(Panel_other_help,function ( sender )
                -- g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = vsdata[i].reliefer,item = vsdata[i].item,totem = vsdata[i].totem})
                if vsdata[i].playerid == 0 then
                    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = vsdata[i].reliefer,item = vsdata[i].item,totem = vsdata[i].totem})
                else
                    g_look_all_hero({id = vsdata[i].playerid,serverinstance = vsdata[i].instance,heroid = vsdata[i].reliefer.id})
                end
            end)
        else
            Panel_other_help:setTouchEnabled(false)
        end
        Text_power_num:setString(power)
    end
end
-- 竞猜
function UISupremeFinal:showGuessing(reader)
    if self.compete_status == 2 or self.compete_status == 7 and TopCompetitionCache.final.started == 0 then
    elseif not reader then
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GUESS_INFO_REQ)
    else
        if not self.nodes.Panel_compete.listener then
            self:addTouchEventListenerWithType(self.nodes.Button_vote_blue, handler(self, self.voteSamebody))
            self:addTouchEventListenerWithType(self.nodes.Button_vote_red, handler(self, self.voteSamebody))
            self:addTouchEventListenerWithType(self.nodes.Button_video, handler(self, self.voteSamebody))
        end
        if g_server_time >= TopCompetitionCache.final.start_time and (TopCompetitionCache.final.section > 1 or TopCompetitionCache.final.round > 1 or TopCompetitionCache.final.stage > 1) then
            local final = TopCompetitionCache.final
            if final.vs and final.vs.atk and final.vs.atk.lineup.formationid > 0 then
                self.nodes.Text_vote_blue:setString(g_getStrById(866))
                self.nodes.Text_vote_red:setString(g_getStrById(866))
                if final.guessed == 1 then
                    if final.guessid == final.vs.atk.rodeoid then
                        self.nodes.Text_vote_blue:setString(g_getStrById(1247))
                    else
                        self.nodes.Text_vote_red:setString(g_getStrById(1247))
                    end
                    g_gray(self.nodes.Button_vote_blue)
                    g_gray(self.nodes.Button_vote_red)
                else
                    g_disGray(self.nodes.Button_vote_blue)
                    g_disGray(self.nodes.Button_vote_red)
                end
                self:setVersusPlay(final.vs, self.nodes.Panel_compete, 'guess')
                if final.section == 3 and self.compete_status ~= 7 then
                    self.nodes.Image_vs:hide()
                    self.nodes.Button_video:show()
                    self.nodes.Button_video.instance = 'WORLDSERVER_001'
                    self.nodes.Button_video.battleid = final.vs.battleid
                else
                    self.nodes.Image_vs:show()
                    self.nodes.Button_video:hide()
                end
                for i,v in ipairs(g_tabSrc("TAB_StageFinGambling")) do
                    if final.atk_odds == v.LeftOdds and final.def_odds == v.RightOdds then
                        self.nodes.LoadingBar_blue:setPercent((v.u_LeftRatio[1] + v.u_LeftRatio[2])/2)
                    end
                end
                self.nodes.Text_name_blue:setString(final.vs.atk.name)
                self.nodes.Text_name_red:setString(final.vs.def.name)
                self.nodes.Text_odds_blue:setString(string.format(g_getStrById(1054), final.atk_odds / 10000))
                self.nodes.Text_odds_red:setString(string.format(g_getStrById(1054), final.def_odds / 10000))
                self.nodes.Panel_compete:show()
            else
                self.nodes.Panel_wait:show()
                self.nodes.Panel_compete:hide()
            end
        else
            self.nodes.Panel_wait:show()
            self.nodes.Panel_compete:hide()
        end
        g_createClickIcon(self.nodes.Image_guess_icon, g_tab('TAB_Item', g_tab('TAB_StageFinRule', 1, 'GambItem'), 'Icon'), self)
        self.nodes.Text_guess_num:setString(TopCompetitionCache.final.guessnum)
    end
end

function UISupremeFinal:voteSamebody(sender)
    if sender == self.nodes.Button_vote_blue then
        if TopCompetitionCache.final.section ~= 2 then
            return g_showTipsById(3092)
        end
        if TopCompetitionCache.final.guessed == 1 then
            return g_showTipsById(3093)
        end
        g_openDlgWithName('UISupremeFinalGuessCost', nil, {_type = 1})
    elseif sender == self.nodes.Button_vote_red then
        if TopCompetitionCache.final.section ~= 2 then
            return g_showTipsById(3092)
        end
        if TopCompetitionCache.final.guessed == 1 then
            return g_showTipsById(3093)
        end
        g_openDlgWithName('UISupremeFinalGuessCost', nil, {_type = 2})
    elseif sender == self.nodes.Button_video then
        g_fightVideo({instance = sender.instance, battleid = sender.battleid})
    end
end

-- 对阵列表
function UISupremeFinal:showRace()
    if not self.nodes.Panel_race.listener then
        self.nodes.Panel_race.listener = true
        for i,v in ipairs({16, 4, 1}) do
            self.nodes['Button_match_'..i].stage = i
            self.nodes['Button_match_'..i].groupnum = v
            self:addTouchEventListenerWithType(self.nodes['Button_match_'..i], handler(self, self.showRaceStage))
        end
        self.nodes.ListView_btns.initX = self.nodes.ListView_btns:getPositionX()
        self:addTouchEventListenerWithType(self.nodes.Button_left, handler(self, self.changeRaceRound))
        self:addTouchEventListenerWithType(self.nodes.Button_right, handler(self, self.changeRaceRound))
    end
    self:showRaceStage(self.nodes['Button_match_'..1])
end

function UISupremeFinal:showRaceStage(sender)
    self.race_stage = sender.stage
    self.group_num = sender.groupnum
    if sender.stage < 3 then
        self.nodes.Image_round_bg:show()
        self.nodes.Button_left:show()
        self.nodes.Button_right:show()
        self.nodes.ListView_btns:removeAllChildren()
        for i=1,sender.groupnum do
            local Button_race_round = self.nodes.Button_race_round:clone()
            local Text_round = g_seekWidgetByName(Button_race_round, 'Text_round')
            Text_round:setString(g_getStrById(3133 + i- 1))
            Button_race_round.round = i
            self:addTouchEventListenerWithType(Button_race_round, handler(self, self.showRaceRound))
            self.nodes.ListView_btns:pushBackCustomItem(Button_race_round)
        end
        if sender.stage == 2 then
            self.nodes.ListView_btns:setPositionX(self.nodes.ListView_btns.initX + self.nodes.Button_race_round:getContentSize().width / 2)
            self.nodes.ListView_btns:setTouchEnabled(false)
        else
            self.nodes.ListView_btns:setPositionX(self.nodes.ListView_btns.initX)
            self.nodes.ListView_btns:setTouchEnabled(true)
        end
    else
        self.nodes.Image_round_bg:hide()
        self.nodes.Button_left:hide()
        self.nodes.Button_right:hide()
    end
    for i=1,3 do
        local btn = self.nodes['Button_match_'..i]
        if i == self.race_stage then
            btn:setBright(false)
            btn:getChildren()[1]:setColor(cc.c3b(113,49,11))
        else
            btn:setBright(true)
            btn:getChildren()[1]:setColor(cc.c3b(242,226,176))
        end
    end
    self:showRaceRound({round = 1})
end

function UISupremeFinal:showRaceRound(sender)
    self.race_round = sender.round
    for i,btn in ipairs(self.nodes.ListView_btns:getChildren()) do
        if btn.round == self.race_round then
            btn:setBright(false)
            btn:getChildren()[1]:setColor(cc.c3b(113,49,11))
        else
            btn:setBright(true)
            btn:getChildren()[1]:setColor(cc.c3b(242,226,176))
        end
    end
    self.sen_round = self.race_round  --//大回合1 - 21
    if self.race_stage == 2 then
        self.sen_round = self.sen_round + 16
    elseif self.race_stage == 3 then
        self.sen_round = self.sen_round + 16 + 4
    end
    if self.race_stage == 1 then
        self.nodes.Panel_match_top:hide()
        self.nodes.Panel_match_fight:show()
        local Versus = TopCompetitionCache.getFightVersusList(self.race_stage, self.sen_round)
        self:drawSingleVersusPlayer(self.nodes.Panel_match_fight, 'Panel_fight_', Versus[1], 4, 1)
        self:drawSingleVersusPlayer(self.nodes.Panel_match_fight, 'Panel_mid_fight_', Versus[2], 2, 2)
        self:drawSingleVersusPlayer(self.nodes.Panel_match_fight, 'Panel_last_fight', Versus[3], 0, 3)
        self:drawTopVersus(self.nodes.Panel_match_fight, Versus[3], nil)
    else
        self.nodes.Panel_match_top:show()
        self.nodes.Panel_match_fight:hide()
        local Versus = TopCompetitionCache.getFightVersusList(self.race_stage, self.sen_round)
        self:drawSingleVersusPlayer(self.nodes.Panel_match_top, 'Panel_fight_', Versus[1], 2, 1)
        self:drawSingleVersusPlayer(self.nodes.Panel_match_top, 'Panel_last_fight', Versus[2], 0, 2)
        self:drawTopVersus(self.nodes.Panel_match_top, Versus[2], self.race_stage == 3 and true or nil)
    end
end

function UISupremeFinal:drawTopVersus(nodes, versuss, showcham, round)
    local Panel_winner = g_seekWidgetByName(nodes, 'Panel_winner')
    local Panel_bg = g_seekWidgetByName(Panel_winner, 'Panel_bg')
    Panel_bg:removeAllChildren()
    local Image_win = g_seekWidgetByName(Panel_winner, 'Image_win'):hide()
    local Image_frame = g_seekWidgetByName(Panel_winner, 'Image_frame')
    if showcham then
        Image_win:show()
    end
    if self.race_stage < TopCompetitionCache.final.stage or TopCompetitionCache.final.section == 3 then
        if versuss then
            Image_frame:hide()
            Image_win:hide()
            local versus = versuss[1]
            local Panel_player_infor = self.nodes.Panel_player_infor:clone()
            local Image_win = g_seekWidgetByName(Panel_player_infor, 'Image_win'):hide()
            local Image_frame = g_seekWidgetByName(Panel_player_infor, 'Image_frame')
            if showcham then
                Image_win:show()
            end
            local Image_condition = g_seekWidgetByName(Panel_player_infor, 'Image_condition')
            if versus.result == 1 then
                g_setPlayerIcon(self,Image_condition,versus.atk.headid,versus.atk.headframe,nil,versus.atk.lv)
                local Text_name = g_seekWidgetByName(Panel_player_infor, 'Text_name')
                Text_name:setString(versus.atk.name)
                local Text_fu = g_seekWidgetByName(Panel_player_infor, 'Text_fu')
                Text_fu:setString(versus.atk.servernick)
            else
                g_setPlayerIcon(self,Image_condition,versus.def.headid,versus.def.headframe,nil,versus.def.lv)
                local Text_name = g_seekWidgetByName(Panel_player_infor, 'Text_name')
                Text_name:setString(versus.def.name)
                local Text_fu = g_seekWidgetByName(Panel_player_infor, 'Text_fu')
                Text_fu:setString(versus.def.servernick)
            end
            Panel_player_infor:setPosition(cc.p(Panel_bg:getContentSize().width / 2, Panel_bg:getContentSize().height / 2))
            Panel_bg:addChild(Panel_player_infor)
            local Button_look = g_seekWidgetByName(Panel_player_infor, 'Button_look'):hide()
            self:addTouchEventListenerWithType(Button_look, function()
                g_fightVideo({instance = 'WORLDSERVER_001', battleid = versus.battleid})
            end)
            Button_look:show()
        end
        
    end
end

function UISupremeFinal:drawSingleVersusPlayer(nodes, _namne, versus, versusnum, round)
    local setVersus = function(Panel, versus)
        local Image_line_left = g_seekWidgetByName(Panel, 'Image_line_left'):hide()
        local Image_line_right = g_seekWidgetByName(Panel, 'Image_line_right'):hide()
        local Panel_player_1 = g_seekWidgetByName(Panel, 'Panel_player_1')
        local Text_no1 = g_seekWidgetByName(Panel_player_1, 'Text_no')
        local Panel_player1 = g_seekWidgetByName(Panel_player_1, 'Panel_player')
        local Panel_player_2 = g_seekWidgetByName(Panel, 'Panel_player_2')
        local Text_no2 = g_seekWidgetByName(Panel_player_2, 'Text_no')
        local Panel_player2 = g_seekWidgetByName(Panel_player_2, 'Panel_player')
        if versus then
            local Panel_player_infor = self.nodes.Panel_player_infor:clone()
            local Image_condition = g_seekWidgetByName(Panel_player_infor, 'Image_condition')
            local Image_win = g_seekWidgetByName(Panel_player_infor, 'Image_win'):hide()
            local Image_frame = g_seekWidgetByName(Panel_player_infor, 'Image_frame'):hide()
            g_setPlayerIcon(self,Image_condition,versus.atk.headid,versus.atk.headframe,nil,versus.atk.lv)
            local Text_name = g_seekWidgetByName(Panel_player_infor, 'Text_name')
            Text_name:setString(versus.atk.name)
            local Text_fu = g_seekWidgetByName(Panel_player_infor, 'Text_fu')
            Text_fu:setString(versus.atk.servernick)
            Panel_player_infor:setPosition(cc.p(Panel_player1:getContentSize().width / 2, Panel_player1:getContentSize().height / 2))
            Panel_player1:removeAllChildren()
            Panel_player1:addChild(Panel_player_infor)
            local Button_look1 = g_seekWidgetByName(Panel_player_infor, 'Button_look'):hide()

            local Panel_player_infor = self.nodes.Panel_player_infor:clone()
            local Image_condition = g_seekWidgetByName(Panel_player_infor, 'Image_condition')
            local Image_win = g_seekWidgetByName(Panel_player_infor, 'Image_win'):hide()
            local Image_frame = g_seekWidgetByName(Panel_player_infor, 'Image_frame'):hide()
            g_setPlayerIcon(self,Image_condition,versus.def.headid,versus.def.headframe,nil,versus.def.lv)
            local Text_name = g_seekWidgetByName(Panel_player_infor, 'Text_name')
            Text_name:setString(versus.def.name)
            local Text_fu = g_seekWidgetByName(Panel_player_infor, 'Text_fu')
            Text_fu:setString(versus.def.servernick)
            Panel_player_infor:setPosition(cc.p(Panel_player2:getContentSize().width / 2, Panel_player2:getContentSize().height / 2))
            Panel_player2:removeAllChildren()
            Panel_player2:addChild(Panel_player_infor)
            local Button_look2 = g_seekWidgetByName(Panel_player_infor, 'Button_look'):hide()

            --上轮回放按钮
            if round > 1 and (self.race_stage < TopCompetitionCache.final.stage or round - 1 < TopCompetitionCache.final.round) then
                Button_look1:show()
                self:addTouchEventListenerWithType(Button_look1, function()
                    dump(versus.atkfront.battleid)
                    g_fightVideo({instance = 'WORLDSERVER_001', battleid = versus.atkfront.battleid})
                end)
                Button_look2:show()
                self:addTouchEventListenerWithType(Button_look2, function()
                    dump(versus.deffront.battleid)
                    g_fightVideo({instance = 'WORLDSERVER_001', battleid = versus.deffront.battleid})
                end)
            end

            --本轮胜负
            local rounds = TopCompetitionCache.final.stage_sort[self.race_stage]
            if rounds and rounds[round + 1] or self.race_stage < TopCompetitionCache.final.stage or ((self.race_stage == 1 and round == 3 or self.race_stage > 1 and round == 2) and TopCompetitionCache.final.section == 3) then
                if versus.result == 1 then
                    Image_line_left:show()
                    Image_line_right:hide()
                else
                    Image_line_left:hide()
                    Image_line_right:show()
                end
            end
        else
            Panel_player1:removeAllChildren()
            Panel_player2:removeAllChildren()
        end
    end
    if versusnum > 0 then
        for i=1,versusnum do
            if versus and versus[i] then
                setVersus(g_seekWidgetByName(nodes, _namne..i), versus[i])
            else
                setVersus(g_seekWidgetByName(nodes, _namne..i), nil)
            end
        end
    else
        if versus and versus[1] then
            setVersus(g_seekWidgetByName(nodes, _namne), versus[1])
        else
            setVersus(g_seekWidgetByName(nodes, _namne), nil)
        end
    end
end

function UISupremeFinal:changeRaceRound(sender)
    if sender == self.nodes.Button_left then
        if self.race_round > 1 then
            self:showRaceRound({round = self.race_round - 1})
        end
        if self.race_stage == 1 and self.race_round >= 5 then
            self.nodes.ListView_btns:jumpToItem(self.race_round - 5, cc.p(0,0.5), cc.p(0,0))
        end
    elseif sender == self.nodes.Button_right then
        if self.race_round < self.group_num then
            self:showRaceRound({round = self.race_round + 1})
        end
        if self.race_stage == 1 and self.race_round > 5 then
            self.nodes.ListView_btns:jumpToItem(self.race_round - 5, cc.p(0,0.5), cc.p(0,0))
        end
    end
end

function UISupremeFinal:setRankView(Panel_heats_rank, ranks, Panel_rank_show, ruleid)
    local Image_no_list = g_seekWidgetByName(Panel_heats_rank, 'Image_no_list')
    local ListView_final_rank = g_seekWidgetByName(Panel_heats_rank, 'ListView_final_rank')
    local Image_rank_all_my = g_seekWidgetByName(Panel_heats_rank, 'Image_rank_all_my')
    local Text_rank_all_my = g_seekWidgetByName(Panel_heats_rank, 'Text_rank_all_my')
    local Image_rankhead_my = g_seekWidgetByName(Panel_heats_rank, 'Image_rankhead_my')
    local Text_rankpower_my_num = g_seekWidgetByName(Panel_heats_rank, 'Text_rankpower_my_num')
    local Text_rank_my_name = g_seekWidgetByName(Panel_heats_rank, 'Text_rank_my_name')
    local Button_des = g_seekWidgetByName(Panel_heats_rank, 'Button_des', function()
        g_openDlgWithName("UIRule",DlgManager._border,{ruleid})
    end)
    local rankin
    if ranks then
        for i,v in ipairs(ranks) do
            if v.playerid == g_player.id then
                if i <= 3 then
                    Image_rank_all_my:show()
                    Image_rank_all_my:loadTexture('number_'..i..'.png', 1)
                    Text_rank_all_my:setString('')
                else
                    Text_rank_all_my:setString(i)
                    Image_rank_all_my:hide()
                end
                rankin = true
                break
            end
        end
    end
    Text_rankpower_my_num:setString(g_player.fightpower)
    Text_rank_my_name:setString(g_player.name)
    g_setPlayerIcon(self,Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
    if not rankin then
        Image_rank_all_my:hide()
        Text_rank_all_my:setString(g_getStrById(660))
    end
    if ranks and #ranks > 0 then
        Image_no_list:hide()
        ListView_final_rank:show()
        local args = {
            parentUI = self, -- 父节点
            listView = ListView_final_rank, -- 列表
            num = 1, --每行多少列
            datas = ranks, --所有数据
            item = Panel_rank_show, -- 需要多次创建的控件
            updateFunc = handler(self,self.drawRankItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #ranks, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    else
        Image_no_list:show()
        ListView_final_rank:hide()
    end
end

-- 决赛榜
function UISupremeFinal:showRank(reader)
    if not reader then
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_RANK_REQ)
    else
        self:setRankView(self.nodes.Panel_rank, TopCompetitionCache.final.ranks, self.nodes.Panel_rank_show, 85)
        self.nodes.Panel_rank:show()
    end
end

-- 预赛榜
function UISupremeFinal:showHeatsRank(reader)
    if not reader then
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANKLIST_REQ)
    else
        self:setRankView(self.nodes.Panel_heats_rank, TopCompetitionCache.rankList, self.nodes.Panel_rank_show, 84)
        self.nodes.Panel_heats_rank:show()
    end
end

function UISupremeFinal:drawRankItem(item)
    local Image_1 = g_seekWidgetByName(item, 'Image_1')
    local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
    local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
    local Image_rankhead = g_seekWidgetByName(item, 'Image_rankhead')
    local Text_rank_name = g_seekWidgetByName(item, 'Text_rank_name')
    local Text_rankpower_num = g_seekWidgetByName(item, 'Text_rankpower_num')
    local Text_tryouts_my = g_seekWidgetByName(item, 'Text_tryouts_my')
    local Panel_9 = g_seekWidgetByName(item, 'Panel_9')
    if item.index <= 3 then
        Text_rank_all:setString('')
        Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
    else
        Image_rank_all:hide()
        Text_rank_all:setString(item.index)
    end
    g_loadRankImage(Image_1,item.index,self)
    g_setPlayerIcon(self,Image_rankhead,item.data.headid,item.data.frameid,nil,item.data.lv)
    Text_rank_name:setString(item.data.name)
    Text_rankpower_num:setString(item.data.power)
    if item.data.factionname == '' then
        Text_tryouts_my:setString(g_getStrById(324))
    else
        Text_tryouts_my:setString(string.format(g_getStrById(1149), item.data.factionname))
    end
    self:addTouchEventListenerWithType(Panel_9, function()
        if item.data.playerid == 0 then
            local reader = topcompetition_pb.MSG_TOPCOMPETITION_LOOK_REQ()
            reader.id = item.data.id
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LOOK_REQ, reader)
        else
            g_look_other_player({playerid = item.data.playerid,serverinstance = item.data.instance})
        -- else
            -- g_look_other_player({playerid = sender.data.playerid})
        end
        -- local reader = topcompetition_pb.MSG_TOPCOMPETITION_LOOK_REQ()
        -- reader.id = item.data.id
        -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LOOK_REQ, reader)
    end)
end

function UISupremeFinal:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_RESP and reader.returncode == 0 then
        if TopCompetitionCache.final.end_flag then
            self:initCompStatus()
            self:changeRacePanelView(self.btns[self.pageindex])
        end
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_RANK_RESP and reader.returncode == 0 then
        if self.pageindex == 4 then
            self:showRank(reader)
        end
    end
    if (msgid == msg_pb.MSGID_TOPCOMPETITION_UPDATE_RESP or msgid == msg_pb.MSGID_TOPCOMPETITION_GUESS_INFO_RESP or msgid == msg_pb.MSGID_TOPCOMPETITION_GUESS_UPDATE_RESP or msgid == msg_pb.MSGID_TOPCOMPETITION_GUESS_RESP) and reader.returncode == 0 then
        if self.pageindex == 2 then
            self:showGuessing(reader)
        end
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_UPDATE_RESP and reader.returncode == 0 then
        if TopCompetitionCache.final.end_flag then
            self:initCompStatus()
        end
        self:chagenPanelTitleView()
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_GUESS_INFO_RESP and reader.returncode == 0 and TopCompetitionCache.final.playvs then
        TopCompetitionCache.final.playvs = nil
        g_fightVideo({instance = 'WORLDSERVER_001', battleid = TopCompetitionCache.final.vs.battleid})
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_STAGE_RESP and reader.returncode == 0 then
        if self.pageindex == 3 then
            self:showRaceStage(self.nodes['Button_match_'..self.race_stage])
        end
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_LAST_VERSUS_RESP and reader.returncode == 0 then
        if self.pageindex == 1 then
            self:showCompete(reader)
        end
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_RANKLIST_RESP and reader.returncode == 0 then
        if self.pageindex == 5 then
            self:showHeatsRank(reader)
        end
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_GUESS_AWARD_RESP and reader.returncode == 0 then
        self.nodes.Text_guess_num:setString(TopCompetitionCache.final.guessnum)
    end
    if msgid == msg_pb.MSGID_TOPCOMPETITION_LOOK_RESP and reader.returncode == 0 then
        g_openDlgWithName("UIChatAdd",DlgManager._border,{data = TopCompetitionCache.final.look})
    end
end

function UISupremeFinal:btnTouchHandler(sender)
    if sender == self.nodes.Button_season then
        g_openDlgWithName('UISupremePeakTop')
    elseif sender == self.nodes.Button_reward then
        g_openDlgWithName('UISupremeFinalReward', nil, {top = 2})
    end
end

function UISupremeFinal:onExit()
    g_closeDlgWithName("UISupremeFinalBiliShow")
end

return UISupremeFinal