local UIArenaHigh = class("UIArenaHigh",UIBase)

function UIArenaHigh:onInit()
    self.csbPath = "res/ccs/UIArenaHigh.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_close",handler(self,self.openArenaMain))
    self._type = self._args._type
    dump(self._type)
    if self._type then
        -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_REQ)
        -- if ZoneChampion.stage ~= 0 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_REQ)
        -- end
    else
        if ArenaHighCache.stage ~= 0 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_GUESS_INFO_REQ)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)
        
    end
    self.guessLeftOrRight = 0
    self.Button_compete = g_seekWidgetByName(self._root,"Button_compete",handler(self,self.changeType))
    self.Button_guessing = g_seekWidgetByName(self._root,"Button_guessing",handler(self,self.changeType))
    self.Button_race = g_seekWidgetByName(self._root,"Button_race",handler(self,self.changeType))
    self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.changeType))
    self:addReddot(self.__cname, self.Button_guessing, -8, -8,     ArenaHighCache.guessRed, 1)
    self:showReddot()
    self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
    self.Image_activtiyBg = g_seekWidgetByName(self._root,"Image_activtiyBg")
    
    self.Text_compete = g_seekWidgetByName(self.Button_compete,"Text_compete")
    self.Text_guessing = g_seekWidgetByName(self.Button_guessing,"Text_guessing")
    self.Text_race = g_seekWidgetByName(self.Button_race,"Text_race")
    self.Text_rank = g_seekWidgetByName(self.Button_rank,"Text_rank")
    self.Panel_bili_show = g_seekWidgetByName(self._root,"Panel_bili_show")
    self.time = g_tabSrc("TAB_BilibiliSpeed")
    self.color = g_tabSrc("TAB_BilibiliColor")
    self.isShowBili = true
     
    self.endTime = {
        0.1,0.2,0.3,0.4,0.5,0.6,0.7,0.8
    }
    self.endtime = 0
    self.btns = {
        self.Button_compete,
        self.Button_guessing,
        self.Button_race,
        self.Button_rank
    }
    self.texts = {
        self.Text_compete,
        self.Text_guessing,
        self.Text_race,
        self.Text_rank
    }

    for i=1,4 do
        self.btns[i].index = i
        self.texts[i].index = i
    end

    self.selectPage = 1
    self.isFirstIn = true
    self.isMove = false
    self.isNeedHide = false
    self.matchsState = 1
    self:stageTimeAdd()
    self.stage = {
        g_getStrById(1046),g_getStrById(1047),g_getStrById(1048)
    }
    self.Schedule1 = {
        g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036)
    }
    self.Schedule2 = {
        -- g_getStrById(992),g_getStrById(991),g_getStrById(1057)
        g_getStrById(993),g_getStrById(992),g_getStrById(991)
    }
    self.Schedule4 = {
        g_getStrById(993),g_getStrById(992),g_getStrById(991)
    }
    self.Schedule3 = {
        g_getStrById(990),g_getStrById(989)
    }
    self.Schedule5 = {
        g_getStrById(1057),g_getStrById(990),g_getStrById(989)
    }
    self.Schedule = {
        self.Schedule1,self.Schedule2,self.Schedule3
    }
    if self._type then
        self.Schedule = {
            self.Schedule1,self.Schedule4,self.Schedule5
        }
    end
    self.Panel_wait = g_seekWidgetByName(self._root,"Panel_wait")
    self:panelWaitUI()
    self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
    self:panelTitleUI()
    self.Button_detain = g_seekWidgetByName(self._root,"Button_detain",handler(self,self.showMove))
    self.Panel_move = g_seekWidgetByName(self._root,"Panel_move")
    self.Panel_move.initPos = cc.p(self.Panel_move:getPositionX(),self.Panel_move:getPositionY())
    self.moveIsAction = true
    self.movePos = cc.p(self.Button_detain:getPositionX()+100,self.Panel_move:getPositionY())
    self:panelMoveUI()

   

    self.Panel_compete = g_seekWidgetByName(self._root,"Panel_compete",handler(self,self.closeCompete))
    self.Panel_infor = g_seekWidgetByName(self.Panel_compete,"Panel_infor"):show()
    

    self.Panel_blue_line = g_seekWidgetByName(self._root,"Panel_blue_line")
    self.Panel_blue_line.index = 1
    self.Panel_red_line = g_seekWidgetByName(self._root,"Panel_red_line")
    self.Panel_red_line.index = 2
    self.panelCompete = {
        self.Panel_blue_line,self.Panel_red_line
    }


    self:panelCompeteUI()

    self.Panel_no_compete = g_seekWidgetByName(self._root,"Panel_no_compete")
    self:panelNoCompeteUI()

    self.Panel_race = g_seekWidgetByName(self._root,"Panel_race")
    self:panelRaceUI()

    self.Panel_rank = g_seekWidgetByName(self._root,"Panel_rank")
    self:panelRankUI()

    self.Panel_bilibili = g_seekWidgetByName(self._root,"Panel_bilibili"):hide()
    self:panelBiliUI()

    self.Button_riddle = g_seekWidgetByName(self._root,"Button_riddle",handler(self,self.matchRiddle))
    self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.rewrdOpen))
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.Line))
    self.panels = {
        self.Panel_title,
        self.Panel_move,
        self.Panel_wait,
        self.Panel_no_compete,
        self.Panel_compete,
        self.Panel_race,
        self.Panel_rank,
        self.Button_riddle,
        self.Button_challenge,
        self.Panel_infor
    }
    if self._type then
        g_loadTextureByCode(self.Image_59,"res/common_bg/common_bg_73.png",self)
        g_loadTextureByCode(self.Image_activtiyBg,"res/images/arena_bg.png",self)
        self.Text_race:setString(g_getStrById(994))
        self.Text_match_top:setString(g_getStrById(991))
        self.Text_match_show:setString(g_getStrById(994))
        self:bilibiliAction(ZoneChampion.bili,1)
    else
        dump(ArenaHighCache.bili)
        self:bilibiliAction(ArenaHighCache.bili,1)    
    end
    self:changeType({index = self.selectPage})
end

function UIArenaHigh:onEnter()
    g_openDlgWithName("UIArenaHighBiliShow",DlgManager._study )
end

function UIArenaHigh:onExit()
    g_closeDlgWithName("UIArenaHighBiliShow")
end

function UIArenaHigh:stageTimeAdd()
    if ArenaHighCache.matchState == 2 then
        local time
        print(ArenaHighCache.section_time)
        print(g_server_time)
        if ArenaHighCache.section_time then
            for i,v in ipairs(g_tabSrc("TAB_ChampionRule")) do
                if v.Stage == ArenaHighCache.stage  and v.Round == ArenaHighCache.round    then
                    time = ArenaHighCache.section_time +g_init_zone_time + v.u_SectionTime[ArenaHighCache.section]
                end
            end
        else
            if g_server_time < ArenaCache.starTime +24*3600*2 + 22*3600 then
                time = ArenaCache.starTime  +24*3600*2+ 21*3600+5*60
            else
                time = ArenaCache.starTime +24*3600*5+ 21*3600+5*60   
            end
            local x = 0
            for i,v in ipairs(g_tabSrc("TAB_ChampionRule")) do
                if v.Stage == ArenaHighCache.stage  and v.Round == ArenaHighCache.round  then
                    x = v.id
                end
            end
            for i,v in ipairs(g_tabSrc("TAB_ChampionRule")) do
                if v.id < x then
                    for i_,v_ in ipairs(v.u_SectionTime) do
                        time = time + v_
                    end
                end
                if v.id == x then
                    for i_,v_ in ipairs(v.u_SectionTime) do
                        if i_ <= ArenaHighCache.section then
                            time = time + v_
                        end
                    end
                end
            end
        end
        self.currStateTime = time 
        print(self.currStateTime)
        if ArenaHighCache.section == 3 then
            self.showFightResultTime = self.currStateTime - 60
        else
            self.showFightResultTime = 0 
        end
        print("self.currStateTime===================",self.currStateTime)
    end
end

function UIArenaHigh:closeCompete( ... )
    if self.isNeedHide then
        self.Panel_compete:hide()
        self.isNeedHide = false
        self.Panel_race:show()
    end
end

function UIArenaHigh:Line()
    if self._type then
        g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 11,uifrom = 'UIArenaHigh'})
    else
        g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 7,uifrom = 'UIArenaHigh'})
    end
end

function UIArenaHigh:openArenaMain( ... )
    if self._type then
        g_openDlgWithName("UIArenaMain",DlgManager._ui,{_type = self._type,selectPage = 2})
    else
        g_openDlgWithName("UIArenaMain",DlgManager._ui,{selectPage = 2})    
    end
    self:close()
end

function UIArenaHigh:openShop( ... )
    g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,2})
end

function UIArenaHigh:matchRiddle( ... )
    if self._type then
        g_openDlgWithName("UIArenaHighGuess",DlgManager._border,{_type = self._type})
    else
        g_openDlgWithName("UIArenaHighGuess",DlgManager._border)
    end
end

function UIArenaHigh:rewrdOpen( ... )
    g_openDlgWithName("UIArenaHighReward")
end

function UIArenaHigh:changeType(sender)
    if self.isFirstIn then
    else
        if self.selectPage == sender.index then
            print("===-=-=-=-====---===----")
            return
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index
    for i,v in ipairs(self.panels) do
        -- v:setVisible(false)
        -- dump(v)
        v:hide()
    end
    self:updateText()
    local matchState 
    local myRank 
    local stage 
    local myScore 
    if self._type then
        matchState = ZoneChampion.matchState
        myRank = ZoneChampion.myRank
        myScore = ZoneChampion.myScore
        stage = ZoneChampion.stage
    else
        matchState = ArenaHighCache.matchState
        myRank = ArenaHighCache.myRank
        stage = ArenaHighCache.stage
        myScore = ArenaHighCache.myScore
    end
    self.Button_detain:show()
    if self.selectPage == 1 then
        self.isNeedHide = false
        self.Panel_move:show()
        self.Button_challenge:show()
        self:drawPanleTitle()
        if stage == 0 then
            if matchState == 1  or matchState == 0 then
                if not ArenaHighCache.getMyMatch() then
                    self.Panel_wait:show()
                end
            end
        end
        -- if matchState == 1 and  stage == 0 then
        --     self.Panel_title:show()
        --     -- self.Panel_wait:show()
        --     return 
        -- end
        print(stage,myScore,myRank)
        print(debug.traceback(  ))
        self.Panel_title:show()
        if stage ~= 0 and myScore == 0 and myRank > 128 then
            self.Panel_no_compete:show()
        else
            
            self.Panel_compete:show()
            if self._type then
                -- if ZoneChampion.getMyMatch() then
                --     self:drawCompete(ZoneChampion.myMatch)
                --     self:drawPanleTitle()
                -- else
                --     -- self.Panel_compete:hide()  
                --     self:drawCompete(ZoneChampion.myMatch)
                --     self:drawPanleTitle()
                -- end
            else
                if (ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4) and ArenaHighCache.stage == 0  then
                    self.Panel_no_compete:show()
                else
                    self:drawPanleTitle()
                    if ArenaHighCache.getMyMatch() then
                        -- self:drawCompete(ArenaHighCache.getMyMatch())
                        local reader = arena_pb.MSG_ARENA_CHAMP_VERSUS_REQ()
                        reader.versusid = ArenaHighCache.getMyMatch().versusid
                        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_VERSUS_REQ,reader)
                        
                    else
                        -- self:drawCompete(ArenaHighCache.myMatch)
                        print("====================================================")
                        if next(ArenaHighCache.myMatch) then
                            local reader = arena_pb.MSG_ARENA_CHAMP_VERSUS_REQ()
                            reader.versusid = ArenaHighCache.myMatch.versusid
                            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_VERSUS_REQ,reader)
                        else
                            self.Panel_compete:hide() 
                            if   myScore == 0 and stage ~= 0  then
                                self.Panel_no_compete:show()
                            end       
                        end
                        
                        -- self:drawPanleTitle()
                    end
                end
                
            end
        end
    end
    if self.selectPage == 2 then
        self.Panel_move:show()
        self.isNeedHide = false
        self.Panel_title:show()
        self.Button_riddle:show()
        self.Panel_compete:show()
        self.Panel_infor:show()
        if self._type then
            if not ZoneChampion.guessed.playerid then
                self.Panel_title:show()
                self:drawPanleTitle()
                return 
            end
            self:drawCompete(ZoneChampion.guessed)
            self:drawInfo(ZoneChampion.guessed)
            self:drawPanleTitle(ZoneChampion.guessed)
        else
            if (ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4) and ArenaHighCache.stage == 0  then
                self.Panel_no_compete:show()
            else
                self:drawCompete(ArenaHighCache.guessed)
                self:drawInfo(ArenaHighCache.guessed)
                self:drawPanleTitle(ArenaHighCache.guessed)
            end
           
        end
    end
    if self.selectPage == 3 then
        self.Panel_title:show()
        self.Panel_move:show()
        stage = 1
        self.Button_left:hide()
        self.Button_right:hide()
        if stage == 3 then
            self.Panel_match_top:show()
            self.PageView_match:hide()
            self:matchShow({index = 4})
        elseif stage == 2 or stage == 1  then
            self.Panel_match_top:hide()
            self.PageView_match:show() 
            self:drawRace({index = 32})
        elseif  stage == 0 then    
            -- self.Panel_match_top:hide()
            -- self.PageView_match:hide() 
            self.Panel_race:hide()
            if #ZoneChampion.matchStateData32 ~= 0 then
                self.Panel_match_top:hide()
                self.PageView_match:show() 
                self:drawRace({index = 32})

                self.Button_riddle:show()
                self.Panel_race:show()
            end
        end
        if  stage ~= 0  then
            self.Button_riddle:show()
            self.Panel_race:show()
        end
    end
    if self.selectPage == 4 then
        self.isNeedHide = false
        self.Button_detain:hide()
        self.Panel_rank:show()
        local data
        if self._type then
            data = ZoneChampion.ChampionRankList
        else
            data = ArenaHighCache.ArenaRankList
        end
        if #data == 0 then
            self.Image_no_list:show()
            return 
        end
        self.Image_no_list:hide()
        self:drawRankList()
    end
end
function UIArenaHigh:updateText()
    for i,v in ipairs(self.texts) do
		if i == self.selectPage then
            self.btns[i]:setBright(false)
            v:setColor(cc.c3b(113,49,11 ))
		else
            self.btns[i]:setBright(true)
            v:setColor(cc.c3b(242,226,176 ))
		end
	end
end
function UIArenaHigh:panelTitleUI()
    self.Text_bout = g_seekWidgetByName(self.Panel_title,"Text_bout")
    self.Text_stage = g_seekWidgetByName(self.Panel_title,"Text_stage")
    self.Button_tips = g_seekWidgetByName(self.Panel_title,'Button_tips',handler(self,self.showTips))
end
function UIArenaHigh:FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end
function UIArenaHigh:drawPanleTitle( data )
    if self._type then
        self.week = os.date("%w",g_now_time())
        self.ZoneisOpen = false
        self.ZonestarTime = 0
        self.ZoneendTime = 0
        local time = self:FormatUnixTime2Date(g_server_time)
        local newHour = time.hour
        local newMin = time.minute
        local newSecond = time.second
        if tonumber(self.week) == 0 then
            
            self.ZonestarTime  = g_server_time - newHour*3600 - newMin*60 - newSecond + 12*3600 + 3600*24
            self.ZoneendTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600   +3600*24
            if  g_server_time >=   self.ZonestarTime and   g_server_time <= self.ZoneendTime then
                self.ZoneisOpen = true
            end   
        else
            local day = 7- tonumber(self.week) 
            self.ZonestarTime  = g_server_time - newHour*3600 - newMin*60 - newSecond + 12*3600 + (day - 1)*3600*24
            self.ZoneendTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600 +  day*3600*24
        end
        
        if not self.ZoneisOpen then
            self.Text_bout:setString(string.format( g_getStrById(1037), os.date(" %m-%d ",self.ZonestarTime-1 )))
            
            self.Text_stage:hide()
            return 
        end
        if ZoneChampion.stage and ZoneChampion.stage ~= 0 then
            if self.selectPage == 1 then
                self.Text_bout:setString(self.Schedule[ZoneChampion.stage][ZoneChampion.round])
                self.Text_stage:setString(string.format(g_getStrById(1048),ZoneChampion.section))
            elseif self.selectPage == 2 then
                self.Text_bout:setString(self.Schedule[ZoneChampion.stage][ZoneChampion.round])
                self.Text_stage:setString(string.format(g_getStrById(1047),ZoneChampion.section))
            end
        end
    else
        if (ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4) and ArenaHighCache.stage == 0  then
            self.Text_bout:setString( g_getStrById(2164))
            self.Text_stage:setString(g_getStrById(2006))
            return 
        end
        if ArenaHighCache.matchState == 1  then
            self.Text_bout:setString(string.format( g_getStrById(1037), os.date(" %m-%d ", ArenaCache.starTime + 24*3600*3-1)))
            return 
        elseif ArenaHighCache.matchState == 3 then
        elseif ArenaHighCache.matchState == 4 then
        elseif ArenaHighCache.matchState == 5 then   
            self.Text_bout:setString(string.format( g_getStrById(1037), os.date(" %m-%d ", ArenaCache.starTime + 24*3600*6-1)))
            -- self.Text_stage:hide()
            return 
        elseif ArenaHighCache.matchState == 6 then
            self.Text_bout:setString( g_getStrById(1746))
            self.Text_stage:hide()
            return 
        elseif ArenaHighCache.matchState == 7 then  
            self.Text_bout:setString( g_getStrById(1746))
            self.Text_stage:hide()
            return 
        elseif  ArenaHighCache.matchState == 0 then     
            self.Text_bout:setString( g_getStrById(1746))
            self.Text_stage:hide()
            -- self.Text_stage:setString(g_getStrById(string.format( g_getStrById(2001),1 )))
            return 
        end
        if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 then
            if self.selectPage == 1 then
                self.Text_bout:setString(self.Schedule[ArenaHighCache.stage][ArenaHighCache.round])
                self.Text_stage:setString(string.format(g_getStrById(1048),ArenaHighCache.section))
            elseif self.selectPage == 2 then
                self.Text_bout:setString(self.Schedule[ArenaHighCache.stage][ArenaHighCache.round])
                self.Text_stage:setString(string.format(g_getStrById(1047),ArenaHighCache.section))
            end
        -- else
        --     self.Text_bout:setString(string.format( g_getStrById(1037), os.date("%m - %d ", ArenaCache.starTime + 24*3600*10)))
        --     self.Text_stage:hide()
        end
    end
    
    
end

function UIArenaHigh:showTips ()
    if self._type then
        g_openDlgWithName("UIRule",nil,{37})
    else
        g_openDlgWithName("UIRule",nil,{18})    
    end
end

function UIArenaHigh:showMove()
    -- self.Panel_move:stopAllActions()
    if self.isMove then
        return 
    end
    local moveTo
    self.isMove = true
    if self.moveIsAction then
        moveTo = cc.MoveTo:create(0.1, self.movePos)
        self.Button_detain:setScaleX(-1)
    else
        moveTo = cc.MoveTo:create(0.1, self.Panel_move.initPos)
        self.Button_detain:setScaleX(1)
    end
    local cal = cc.CallFunc:create(function ( ... )
        self.isMove = false
    end)
    local seq = cc.Sequence:create(moveTo,cal)
    self.Panel_move:runAction(seq)

    self.moveIsAction = not self.moveIsAction 

end

function UIArenaHigh:panelMoveUI( ... )
    self.Button_write = g_seekWidgetByName(self.Panel_move,"Button_write",handler(self,self.showWrite))
    self.Button_barrage = g_seekWidgetByName(self.Panel_move,"Button_barrage",handler(self,self.showBarrage))
end

function UIArenaHigh:showBarrage()
    -- body
    if self.isShowBili then
        self.Panel_bilibili:hide()
        g_manager:find("UIArenaHighBiliShow"):hide()
        self.Button_barrage:setBright(false)
    else
        self.Panel_bilibili:hide()    
        g_manager:find("UIArenaHighBiliShow"):show()
        self.Button_barrage:setBright(true)
    end
    self.isShowBili = not self.isShowBili 
end

function UIArenaHigh:showWrite()
    -- body
    g_openDlgWithName("UIArenaHighBili")
end

function UIArenaHigh:panelWaitUI()
    self.Text_no_open = g_seekWidgetByName(self.Panel_wait,"Text_no_open")
    self.Text_contown = g_seekWidgetByName(self.Panel_wait,"Text_contown")
    self.Text_des = g_seekWidgetByName(self.Panel_wait,"Text_des")
    self.Image_59 = g_seekWidgetByName(self.Panel_wait,"Image_59")
    self.Text_time = g_seekWidgetByName(self.Panel_wait,"Text_time")
    print(tolua.isnull(self.Text_time),"===========================")
    self:drawPanelWait()
end

function UIArenaHigh:drawPanelWait()
    -- self.Text_des:setString(1061)
    if self._type then
        local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_des,string.format(g_getStrById(1789),256))
        local width = math.min(self.Text_des:getContentSize().width,calWidth + 20)
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()
    
         g_createRichLabelByCopy(self.Text_contown,string.format( g_getStrById(1060),"" ))
    else
        local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_des,string.format(g_getStrById(1061),128))
        local width = math.min(self.Text_des:getContentSize().width,calWidth + 20)
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()
    
         g_createRichLabelByCopy(self.Text_contown,string.format( g_getStrById(1060),"" ))
        if  ArenaHighCache.matchState == 0 then
            self.Text_no_open:setString(g_getStrById(1746))
        end
    end
   
end



function UIArenaHigh:panelCompeteUI()
  
    self.Image_head_blue = g_seekWidgetByName(self.Panel_blue_line,"Image_head")
    self.Text_player_name_blue = g_seekWidgetByName(self.Panel_blue_line,"Text_player_name")
    self.Text_player_lv_blue = g_seekWidgetByName(self.Panel_blue_line,"Text_player_lv")
    self.Text_power_num_blue = g_seekWidgetByName(self.Panel_blue_line,"Text_power_num")
    self.Image_array_blue = g_seekWidgetByName(self.Panel_blue_line,"Image_array")
    self.Panel_artifact_blue = g_seekWidgetByName(self.Panel_blue_line,'Panel_artifact')
    self.Image_result_blue = g_seekWidgetByName(self.Panel_blue_line,"Image_result")
    self.Image_pet_lv_blue = g_seekWidgetByName(self.Panel_blue_line,"Image_pet_lv")
    self.Text_pet_lv_blue = g_seekWidgetByName(self.Panel_blue_line,"Text_pet_lv")

    self.Image_head_red = g_seekWidgetByName(self.Panel_red_line,"Image_head")
    self.Text_player_name_red = g_seekWidgetByName(self.Panel_red_line,"Text_player_name")
    self.Text_player_lv_red = g_seekWidgetByName(self.Panel_red_line,"Text_player_lv")
    self.Text_power_num_red = g_seekWidgetByName(self.Panel_red_line,"Text_power_num")
    self.Image_array_red = g_seekWidgetByName(self.Panel_red_line,"Image_array")
    self.Panel_artifact_red = g_seekWidgetByName(self.Panel_red_line,'Panel_artifact')
    self.Image_result_red = g_seekWidgetByName(self.Panel_red_line,"Image_result")
    self.Image_pet_lv_red = g_seekWidgetByName(self.Panel_red_line,"Image_pet_lv")
    self.Text_pet_lv_red = g_seekWidgetByName(self.Panel_red_line,"Text_pet_lv")


    self.buleHeroPos = {}
    self.redHeroPos = {}

    self.buleHeroImagePos = {}
    self.redHeroImagePos = {}
    for i=1,9 do
        local blueHero = g_seekWidgetByName(self.Panel_blue_line,"Panel_hero_line_"..i)
        blueHero.index = i
        table.insert( self.buleHeroPos, blueHero )
        local redHero = g_seekWidgetByName(self.Panel_red_line,"Panel_hero_line_"..(i+9))
        redHero.index = i
        table.insert( self.redHeroPos, redHero )

        local blueHeroImage = g_seekWidgetByName(self.Panel_blue_line,"Image_hero_line_"..i)
        blueHeroImage.index = i
        table.insert( self.buleHeroImagePos, blueHeroImage )
        local redHeroImage = g_seekWidgetByName(self.Panel_red_line,"Image_hero_line_"..(i+9))
        redHeroImage.index = i
        table.insert( self.redHeroImagePos, redHeroImage )
    end

    self.Panel_pet_blue = {}
    self.Panel_pet_red = {}
    for i=1,4 do
        local Panel_pet_blue = g_seekWidgetByName(self.Panel_blue_line,"Panel_pet_"..i)
        local Panel_pet_red = g_seekWidgetByName(self.Panel_red_line,"Panel_pet_"..i)
        table.insert( self.Panel_pet_blue, Panel_pet_blue )
        table.insert( self.Panel_pet_red, Panel_pet_red )
    end


    self.Button_look = g_seekWidgetByName(self.Panel_compete,"Button_look",handler(self,self.fightLook))
    self.Button_video = g_seekWidgetByName(self.Panel_compete,"Button_video",handler(self,self.fightVideo))
    self.Image_vs = g_seekWidgetByName(self.Panel_compete,"Image_vs")

   
    self.Button_vote_blue = g_seekWidgetByName(self.Panel_compete,"Button_vote_blue",handler(self,self.voteBlue))
    self.Button_vote_red = g_seekWidgetByName(self.Panel_compete,"Button_vote_red",handler(self,self.voteRed))

    self.LoadingBar_blue = g_seekWidgetByName(self.Panel_compete,"LoadingBar_blue")
    self.LoadingBar_red = g_seekWidgetByName(self.Panel_compete,"LoadingBar_red")
    self.Text_name_blue = g_seekWidgetByName(self.Panel_compete,"Text_name_blue")
    self.Text_name_red = g_seekWidgetByName(self.Panel_compete,"Text_name_red")
    self.Text_vote_blue = g_seekWidgetByName(self.Panel_compete,"Text_vote_blue")
    self.Text_vote_red = g_seekWidgetByName(self.Panel_compete,"Text_vote_red")
    self.Text_odds_blue = g_seekWidgetByName(self.Panel_compete,"Text_odds_blue")
    self.Text_odds_red = g_seekWidgetByName(self.Panel_compete,"Text_odds_red")

    self.Text_guess_des = g_seekWidgetByName(self.Panel_compete,"Text_guess_des")
    self.Image_guess_icon = g_seekWidgetByName(self.Panel_compete,"Image_guess_icon")
    if self._type then
        g_loadTextureByCode(self.Image_guess_icon,"res/icon/Item/item_8129.png",self)
    else
        g_loadTextureByCode(self.Image_guess_icon,"res/icon/Item/item_8029.png",self)
    end
    self.Text_guess_num = g_seekWidgetByName(self.Panel_compete,"Text_guess_num")
    self.Button_notes = g_seekWidgetByName(self.Panel_compete,"Button_notes",handler(self,self.openNotes))

    -- self:drawCompete()
end

function UIArenaHigh:openNotes()
    -- body
    if self._type then
        -- body
        g_openDlgWithName("UIArenaHighRecords",DlgManager._border,{_type = self._type})
    else
        g_openDlgWithName("UIArenaHighRecords",DlgManager._border)    
    end
    
end

function UIArenaHigh:fightVideo(sender)
    -- body
    if self._type then
        local reader = zone_pb.MSG_ZONE_BATTLE_PLAY_BACK_REQ()
        reader.battleid = sender.battleid
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_BATTLE_PLAY_BACK_REQ,reader)
    else
        dump(sender.battleid)
        print("==============================++++++++++++++++++++sender.battleid then return ***")
        if not sender.battleid then
            return 
        end
        g_fightVideo(sender.battleid)    
    end
    

end
function UIArenaHigh:fightLook()
    -- body
end
function UIArenaHigh:voteBlue()
    
    if self._type then
        if ZoneChampion.guessed.guessed == 1 then
            g_showTipsById(1069)
            return 
        end   
        
        if ZoneChampion.section ~= 2 then
            g_showTipsById(1771)
            return 
        end
        if ZoneChampion.guessed.guessed == 1 then
            g_showTipsById(1069)
            return 
        end
    else
        if ArenaHighCache.section ~= 2 then
            g_showTipsById(1771)
            return 
        end
        if ArenaHighCache.guessed.guessed == 1 then
            g_showTipsById(1069)
            return 
        end   
        
        
    end
    
    g_openDlgWithName("UIArenaHighGuessCost",nil,{1,self._type})
end
function UIArenaHigh:voteRed()
    if self._type then
        if ZoneChampion.guessed.guessed == 1 then
            g_showTipsById(1069)
            return 
        end
       
        
        if ZoneChampion.section ~= 2 then
            g_showTipsById(1771)
            return 
        end
       
    else
        if ArenaHighCache.guessed.guessed == 1 then
            g_showTipsById(1069)
            return 
        end
        if ArenaHighCache.section ~= 2 then
            g_showTipsById(1771)
            return 
        end
    end
   
    g_openDlgWithName("UIArenaHighGuessCost",nil,{2,self._type})
end
function UIArenaHigh:drawCompete(data)
    if self.selectPage == 1 then
        self.Button_notes:show()
    else
        self.Button_notes:hide()    
    end
    if not data or not next(data) then
        self.Panel_compete:hide()
        return 
    end
    
    local data = data
    data.linetype = 6
    local blue = data.atk
    -- self.Image_head_blue:removeAllChildren()
    local panret = self.Image_head_blue:getParent()
    if panret.headLine then
        panret.headLine:removeFromParent()
        panret.headLine = nil
    end
    if panret.headBg then
        panret.headBg:removeFromParent()
        panret.headBg = nil
    end

    if panret.lvlabel then
        panret.lvlabel:removeFromParent()
        panret.lvlabel = nil
    end
    g_setPlayerIcon(self,self.Image_head_blue,blue.headid,blue.frameid)
    UIBase:addTouchEventListenerWithType(self.Image_head_blue,function()
        if self._type then
            local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
            reader.playerid = blue.actorid  
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
        else
            g_look_other_player(blue) 
        end
    end)
    self.Text_player_name_blue:setString(blue.name)
    self.Text_player_lv_blue:setString(blue.lv)
    self.Text_power_num_blue:setString(blue.power)--战力
    self.Image_array_blue:loadTexture("ui_linearray_"..blue.line.formationid..".png",1)
    
    local bluemagicData = g_tab("TAB_Artifact",blue.line.weaponid)
    if bluemagicData then
        self.Panel_artifact_blue:show()
        if blue.artifact.skinId and blue.artifact.skinId ~= 0  then
            bluemagicData = g_tab("TAB_ArtifactTrans",blue.artifact.skinId)
            g_loadTextureByCode(self.Panel_artifact_blue,"res/icon/Magic/magic_"..bluemagicData.Icon..".png",self)
        else
            g_loadTextureByCode(self.Panel_artifact_blue,"res/icon/Magic/magic_"..bluemagicData.Icon..".png",self)
        end
        -- g_loadTextureByCode(self.Panel_artifact_blue,"res/icon/Magic/magic_"..bluemagicData.Icon..".png")
    else
        self.Panel_artifact_blue:hide()    
    end
    for i,v in ipairs(blue.line.heroid) do
        self.buleHeroPos[i]:removeAllChildren()
        self.buleHeroPos[i]:setEnabled(false)
        if v~=0 then
            self.buleHeroPos[i]:setEnabled(true)
            local heroData = self:getItemInfoById(blue.hero,v)
            local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
            nitem:setScale(0.7)
            self.buleHeroPos[i]:addChild(nitem)
            self.buleHeroPos[i].data = blue
            UIBase:addTouchEventListenerWithType(self.buleHeroPos[i],function ( sender )
                if blue.playerid == 0 then
                    g_showTipsById(1784)
                    return 
                end
                g_look_all_hero({id = blue.playerid,serverinstance = blue.instance,heroid = heroData.id})
            end)
        end
    end
    self.nodes.Panel_my_help:removeAllChildren()
    self.nodes.Panel_my_help:setEnabled(false)
    if blue.reliefer and blue.reliefer.configid > 0 then
        self.nodes.Panel_my_help:setEnabled(true)
        local nitem = G_ItemAll:icon({configid = blue.reliefer.configid,netData = blue.reliefer, reliefer = true})
        nitem:setScale(0.7)
        self.nodes.Panel_my_help:addChild(nitem)
        self.nodes.Panel_my_help.data = blue
        UIBase:addTouchEventListenerWithType(self.nodes.Panel_my_help,function ( sender )
            if blue.playerid == 0 then
                g_showTipsById(1784)
                return 
            end
            g_look_all_hero({id = blue.playerid,serverinstance = blue.instance,heroid = blue.reliefer.id})
            -- g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = blue.reliefer,item = blue.item,totem = blue.totem})
        end)
    end
    data.linetype = 6
    local red = data.def
    -- self.Image_head_red:removeAllChildren()
    local panretHead = self.Image_head_red:getParent()
   
    if panretHead.headLine then
        panretHead.headLine:removeFromParent()
        panretHead.headLine = nil
    end
    if panretHead.headBg then
        panretHead.headBg:removeFromParent()
        panretHead.headBg = nil
    end

    if panretHead.lvlabel then
        panretHead.lvlabel:removeFromParent()
        panretHead.lvlabel = nil
    end
    g_setPlayerIcon(self,self.Image_head_red,red.headid,red.frameid)
    UIBase:addTouchEventListenerWithType(self.Image_head_red,function()
        if self._type then
            local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
            reader.playerid = red.actorid  
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
        else
            g_look_other_player(red) 
        end
        
    end)
    self.Text_player_name_red:setString(red.name)
    self.Text_player_lv_red:setString(red.lv)
    self.Text_power_num_red:setString(red.power)--战力
    self.Image_array_red:loadTexture("ui_linearray_"..red.line.formationid..".png",1)
    local redmagicData = g_tab("TAB_Artifact",red.line.weaponid)
    if redmagicData then
        self.Panel_artifact_red:show()   
        if red.artifact.skinId and red.artifact.skinId ~= 0  then
            redmagicData = g_tab("TAB_ArtifactTrans",red.artifact.skinId)
            g_loadTextureByCode(self.Panel_artifact_red,"res/icon/Magic/magic_"..redmagicData.Icon..".png",self)
        else
            g_loadTextureByCode(self.Panel_artifact_red,"res/icon/Magic/magic_"..redmagicData.Icon..".png",self)
        end
    else
        self.Panel_artifact_red:hide()     
    end

    for i,v in ipairs(red.line.heroid) do
        self.redHeroPos[i]:removeAllChildren()
        self.redHeroPos[i]:setEnabled(false)
        if v~=0 then
            self.redHeroPos[i]:setEnabled(true)
            local heroData = self:getItemInfoById(red.hero,v)
            local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
            nitem:setScale(0.7)
            self.redHeroPos[i]:addChild(nitem)
            self.redHeroPos[i].data = red
            UIBase:addTouchEventListenerWithType(self.redHeroPos[i],function ( sender )
                if red.playerid == 0 then
                    g_showTipsById(1784)
                    return 
                end
                g_look_all_hero({id = red.playerid,serverinstance = red.instance,heroid = heroData.id})
            end)
        end
    end
    self.nodes.Panel_other_help:removeAllChildren()
    self.nodes.Panel_other_help:setEnabled(false)
    if red.reliefer and red.reliefer.configid > 0 then
        self.nodes.Panel_other_help:setEnabled(true)
        local nitem = G_ItemAll:icon({configid = red.reliefer.configid,netData = red.reliefer, reliefer = true})
        nitem:setScale(0.7)
        self.nodes.Panel_other_help:addChild(nitem)
        self.nodes.Panel_other_help.data = red
        UIBase:addTouchEventListenerWithType(self.nodes.Panel_other_help,function ( sender )
            if red.playerid == 0 then
                g_showTipsById(1784)
                return 
            end
            g_look_all_hero({id = red.playerid,serverinstance = red.instance,heroid = red.reliefer.id})
        end)
    end
    local func = function ( ... )
       
        if ArenaHighCache.section == 1 or ZoneChampion.section == 1  then
            self.Image_vs:show()
            self.Image_result_blue:hide()
            self.Image_result_red:hide()
            self.Button_look:hide()
            self.Button_video:hide()
        elseif ArenaHighCache.section == 2 or ZoneChampion.section == 2 then
            self.Image_vs:show()
            self.Image_result_blue:hide()
            self.Image_result_red:hide()
            self.Button_look:hide()
            self.Button_video:hide()
        elseif ArenaHighCache.section == 3 or ZoneChampion.section == 3 then
            
            if self.isPlayFight then
                self:fightVideo(data)
            end
            self.isPlayFight = false
            self.Image_vs:hide()
            self.Button_look:hide()
            self.Button_video:show()
            self.Image_result_blue:hide()
            self.Image_result_red:hide()
            if self.showFightResultTime - g_server_time <=0 then 
                if data.atkwin == 1 then
                    self.Image_result_blue:show()
                    self.Image_result_red:hide()
                else
                    self.Image_result_blue:hide()
                    self.Image_result_red:show()
                end
            else
                self:delayFunc(function()
                    if data.atkwin == 1 then
                        self.Image_result_blue:show()
                        self.Image_result_red:hide()
                    else
                        self.Image_result_blue:hide()
                        self.Image_result_red:show()
                    end
                end,self.showFightResultTime - g_server_time)    
            end
            
        end

        if  self.selectPage == 2 and (next(ZoneChampion.guessed) or next(ArenaHighCache.guessed)) and ( ArenaHighCache.section == 0 or ZoneChampion.section == 0)  then
            -- if self.isPlayFight then
            --     self:fightVideo(data)
            -- end
            -- self.isPlayFight = false
            -- self.Image_vs:hide()
            -- self.Button_look:hide()
            -- self.Button_video:show()
            -- if data.atkwin == 1 then
            --     self.Image_result_blue:show()
            --     self.Image_result_red:hide()
            -- else
            --     self.Image_result_blue:hide()
            --     self.Image_result_red:show()
            -- end
        end
        if ArenaHighCache.matchState ~= 2 then
            if data.atkwin == 1 then
                self.Image_result_blue:show()
                self.Image_result_red:hide()
            else
                self.Image_result_blue:hide()
                self.Image_result_red:show()
            end
        end
    end
    if self.selectPage == 2 then
        func()
    else
        print("data.curr_round,data.stage=======================",data.curr_round,data.stage)
        if self._type then
            if (data.curr_round ~= ZoneChampion.round and data.stage ~= ZoneChampion.stage) then
                self.Image_vs:hide()
                self.Button_look:hide()
                self.Button_video:show()
                if data.atkwin == 1 then
                    self.Image_result_blue:show()
                    self.Image_result_red:hide()
                else
                    self.Image_result_blue:hide()
                    self.Image_result_red:show()
                end
            else
                func()    
            end
        else
            if  (data.curr_round ~= ArenaHighCache.round and data.stage ~= ArenaHighCache.stage) and ArenaHighCache.round ~= 0   then
                self.Image_vs:hide()
                self.Button_look:hide()
                self.Button_video:show()
                if data.atkwin == 1 then
                    self.Image_result_blue:show()
                    self.Image_result_red:hide()
                else
                    self.Image_result_blue:hide()
                    self.Image_result_red:show()
                end
            else
                func()    
            end                
        end
        
    end
    
    
    self.Button_video.battleid = data.battleid

end

function UIArenaHigh:drawInfo(data)
    if not data or not next(data) then
        return 
    end
    self.Text_name_blue:setString(data.atk.name)
    self.Text_name_red:setString(data.def.name)
    self.Text_odds_blue:setString(string.format( g_getStrById(1054), data.atk_odds/10000) )
    self.Text_odds_red:setString(string.format( g_getStrById(1054), data.def_odds/10000))
    
    for i,v in ipairs(g_tabSrc("TAB_ChampionGambling")) do
        if data.atk_odds == v.LeftOdds and data.def_odds == v.RightOdds then
            self.LoadingBar_blue:setPercent((v.u_LeftRatio[1] + v.u_LeftRatio[2])/2)
        end
    end
    print(ArenaHighCache.guessed.guessed,"======")
    print(ArenaHighCache.guessed.playerid,"+++++++++++====================================================")
    print(ArenaHighCache.guessed.def.playerid)
    print(ArenaHighCache.guessed.atk.playerid)
    if ArenaHighCache.guessed.guessed == 1 then
        if ArenaHighCache.guessed.playerid == ArenaHighCache.guessed.def.playerid then
            self.Text_vote_red:setString(g_getStrById(2210))
        elseif ArenaHighCache.guessed.playerid == ArenaHighCache.guessed.atk.playerid then
            self.Text_vote_blue:setString(g_getStrById(2210))
        end
    else
       
        self.Text_vote_red:setString(g_getStrById(866))  
        self.Text_vote_blue:setString(g_getStrById(866))
    end
    
end

function UIArenaHigh:getItemInfoById(data,id)
    for i,v in ipairs(data) do
        if v.id == id then
            return v
        end
    end
    return nil
end

function UIArenaHigh:panelNoCompeteUI( )
    self.Text_no_compete = g_seekWidgetByName(self.Panel_no_compete,"Text_no_compete")
    self:drawNoCompete()
end

function UIArenaHigh:drawNoCompete()
    if (ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4) and ArenaHighCache.stage == 0  then
        self.Text_no_compete:setString( g_getStrById(2006))   
    else
        self.Text_no_compete:setString(string.format( g_getStrById(1055),128 ))   
    end
end

function UIArenaHigh:panelRaceUI()
    self.Button_match_show = g_seekWidgetByName(self.Panel_race,"Button_match_show",handler(self,self.matchShow))
    self.Button_match_show.index = 32
    self.Button_match_top = g_seekWidgetByName(self.Panel_race,"Button_match_top",handler(self,self.matchShow))
    self.Button_match_top.index = 4
    self.Text_match_show = g_seekWidgetByName(self.Panel_race,"Text_match_show")
    self.Text_match_top = g_seekWidgetByName(self.Panel_race,"Text_match_top")
    self.Text_group = g_seekWidgetByName(self.Panel_race,'Text_group')
    self.Text_group:setEnabled(false)
    self.group = {
        "A","B","C","D","E","F","G","H"
    }
    self.Panel_match_show = g_seekWidgetByName(self.Panel_race,"Panel_match_show")
    self.Panel_match_top = g_seekWidgetByName(self.Panel_race,"Panel_match_top"):hide()
    self.PageView_match = g_seekWidgetByName(self.Panel_race,"PageView_match")
    self.Panel_match_fight = g_seekWidgetByName(self.Panel_race,"Panel_match_fight")
    -- self.Button_look_up = {}
    -- self.Button_look_down = {}
    
    self.Button_left = g_seekWidgetByName(self.Panel_race,"Button_left",handler(self,self.change))
    self.Button_right = g_seekWidgetByName(self.Panel_race,'Button_right',handler(self,self.change))
    g_gray(self.Button_left)
    self.Text_group:setString(string.format( g_getStrById(1056),self.group[1] ))

    self.Button_left.index = 1
    self.Button_right.index = 2
    self.Panel_player_infor = g_seekWidgetByName(self._root,"Panel_player_infor")

end

function UIArenaHigh:drawMatchTop()
    self.Button_left:hide()
    self.Button_right:hide()
    if self._type then
        self.PageView_match:removeAllChildren()
        for i = 1, 1 do
            local up_show_players = {}
            local up_show_lines = {}
            local down_show_players = {}
            local down_show_lines = {}
            local item = self.Panel_match_fight:clone()
            local Panel_shooin_down = g_seekWidgetByName(item,"Panel_shooin_down")
            local Panel_shooin_up = g_seekWidgetByName(item,"Panel_shooin_up")
            local Image_line = g_seekWidgetByName(item,"Image_line")
            for i=1,7 do
                local player_up = g_seekWidgetByName(item,"Panel_player_left_"..i)
                table.insert( up_show_players, player_up )
                local player_right = g_seekWidgetByName(item,"Panel_player_right_"..i)
                table.insert( down_show_players, player_right )
            end
    
            for i=1,6 do
                local line_up = g_seekWidgetByName(item,"Image_line_left_"..i):hide()
                table.insert( up_show_lines, line_up )
                local line_right = g_seekWidgetByName(item,"Image_line_right_"..i):hide()
                table.insert( down_show_lines, line_right )
            end
            local Image_line = g_seekWidgetByName(item,"Image_line"):hide()
            table.insert( up_show_lines, Image_line )
            table.insert( down_show_lines, Image_line )
            local lookBtns = {}
            for i=1,7 do
                local look_up = g_seekWidgetByName(item,"Button_lookup_"..i,handler(self,self.look)):hide()
                look_up.index = i
                table.insert( lookBtns,look_up )
            end
            local matchData = ZoneChampion.matchStateData4[1]
            -- dump(#matchData)
            local match = {}
            for i,v in ipairs(ZoneChampion.matchStateData4) do
                for k,p in ipairs(v) do
                    table.insert( match, p )
                end
            end
            table.sort( match, function ( a,b )
                return a.round < b.round
            end )
            for t=1,7 do
                local playerItemLeft = self.Panel_player_infor:clone()
                playerItemLeft:setPosition(0,0)
                up_show_players[t]:addChild(playerItemLeft)
                local playerItemRight = self.Panel_player_infor:clone()
                playerItemRight:setPosition(0,0)
                down_show_players[t]:addChild(playerItemRight) 
                local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                atkName:setString("???")
                defName:setString("???")
                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
            end
            for i=1,2 do
                local match = ZoneChampion.matchStateData4[i]
                if match then
                    
                    local down = {1,2,5,7}
                    local up = {3,4,6}
                    if i == 1  then
                        for k=1,#match do
                            v = match[k]
                            up_show_players[down[k]]:removeAllChildren()
                            down_show_players[down[k]]:removeAllChildren()
                            local playerItemLeft = self.Panel_player_infor:clone()
                            playerItemLeft:setPosition(0,0)
                            up_show_players[down[k]]:addChild(playerItemLeft)
                            local playerItemRight = self.Panel_player_infor:clone()
                            playerItemRight:setPosition(0,0)
                            down_show_players[down[k]]:addChild(playerItemRight) 
                            lookBtns[down[k]].data = v
                            local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                            local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                            local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                            local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                            atkName:setString(v.atk_name)
                            defName:setString(v.def_name)


                            if #ZoneChampion.matchStateData4[i] <=2 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                            end
                            if #ZoneChampion.matchStateData4[i]>2 and #ZoneChampion.matchStateData4[i] <=3 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=4 then
                                    lookBtns[down[k]]:show()
                                    if v.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[down[k]]:show()
                                    else
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[down[k]]:show()
                                    end
                                end
                                
                            end
                            if #ZoneChampion.matchStateData4[i]>3 and #ZoneChampion.matchStateData4[i] <=4 and ZoneChampion.section < 3 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=6 then
                                    lookBtns[down[k]]:show()
                                    if v.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[down[k]]:show()
                                    else
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[down[k]]:show()
                                    end
                                end
                            end
                            if #ZoneChampion.matchStateData4[i] == 4 and  ZoneChampion.section == 3   then
                                lookBtns[down[k]]:show()
                                if v.atkwin == 1  then
                                    Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                    up_show_lines[down[k]]:show()
                                else
                                    Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                    down_show_lines[down[k]]:show()
                                end
                            end
                        end
                    end
                    if i == 2 and match then
                        for k=1,#match do
                            v = match[k]
                            up_show_players[up[k]]:removeAllChildren()
                            down_show_players[up[k]]:removeAllChildren()
                            local playerItemLeft = self.Panel_player_infor:clone()
                            playerItemLeft:setPosition(0,0)
                            up_show_players[up[k]]:addChild(playerItemLeft)
                            local playerItemRight = self.Panel_player_infor:clone()
                            playerItemRight:setPosition(0,0)
                            down_show_players[up[k]]:addChild(playerItemRight) 
                            lookBtns[up[k]].data = v
                            local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                            local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                            local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                            local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                            atkName:setString(v.atk_name)
                            defName:setString(v.def_name)

                            if #ZoneChampion.matchStateData4[1] <=2 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                            end
                            if #ZoneChampion.matchStateData4[1]>2 and #ZoneChampion.matchStateData4[i] <=3 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=3 then
                                    lookBtns[up[k]]:show()
                                    if v.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[up[k]]:show()
                                    else
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[up[k]]:show()
                                    end
                                end
                                
                            end
                            if #ZoneChampion.matchStateData4[1]>3 and #ZoneChampion.matchStateData4[1] <=4 and ZoneChampion.section < 3 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=4 then
                                    lookBtns[up[k]]:show()
                                    if v.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[up[k]]:show()
                                    else
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[up[k]]:show()
                                    end
                                end
                            end
                            if #ZoneChampion.matchStateData4[1] == 4 and  ZoneChampion.section == 3   then
                                lookBtns[up[k]]:show()
                                if v.atkwin == 1  then
                                    Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                    up_show_lines[up[k]]:show()
                                else
                                    Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                    down_show_lines[up[k]]:show()
                                end
                            end
                        end
                    end
                end
            end
            
            self.PageView_match:addPage(item)
        end 
    else
        local up_show_players = {}
        local up_show_lines = {}
        local down_show_players = {}
        local down_show_lines = {}
        for i=1,3 do
            local player_up = g_seekWidgetByName(self.Panel_match_top,"Panel_player_left_"..i)
            table.insert( up_show_players, player_up )
            local player_right = g_seekWidgetByName(self.Panel_match_top,"Panel_player_right_"..i)
            table.insert( down_show_players, player_right )
        end

        for i=1,3 do
            local line_up = g_seekWidgetByName(self.Panel_match_top,"Image_line_left_"..i):hide()
            table.insert( up_show_lines, line_up )
            local line_right = g_seekWidgetByName(self.Panel_match_top,"Image_line_right_"..i):hide()
            table.insert( down_show_lines, line_right )
        end
        local lookBtns = {}
        for i=1,3 do
            local look_up = g_seekWidgetByName(self.Panel_match_top,"Button_lookup_"..i,handler(self,self.look)):hide()
            look_up.index = i
            table.insert( lookBtns,look_up )
        end
        local match = {}
        for i,v in ipairs(ArenaHighCache.matchStateData4) do
            for k,p in ipairs(v) do
                table.insert( match, p )
            end
        end
        if #match ~= 0 then
            table.sort( match, function ( a,b )
                return a.round < b.round
            end )
        end
        for t=1,3 do
            local playerItemLeft = self.Panel_player_infor:clone()
            playerItemLeft:setPosition(0,0)
            up_show_players[t]:addChild(playerItemLeft)
            local playerItemRight = self.Panel_player_infor:clone()
            playerItemRight:setPosition(0,0)
            down_show_players[t]:addChild(playerItemRight) 
            local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
            local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
            local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
            local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
            atkName:setString("???")
            defName:setString("???")
            Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
            Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
        end
        for k=1,3 do
            local data = match[k]
            if data then
                print(i,k,data.atk_name,data.def_name)
                local playerItemLeft = self.Panel_player_infor:clone()
                playerItemLeft:setPosition(0,0)
                up_show_players[k]:addChild(playerItemLeft)
                local playerItemRight = self.Panel_player_infor:clone()
                playerItemRight:setPosition(0,0)
                down_show_players[k]:addChild(playerItemRight) 
                lookBtns[k].data = data
                local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                atkName:setString(data.atk_name)
                defName:setString(data.def_name)
                
                if ArenaHighCache.round ==3 then
                    
                    if ArenaHighCache.section ~= 3 then
                        Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                        Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                    end
                    if k<2 then
                        lookBtns[k]:show()
                        if data.atkwin == 1 then
                            Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                            Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                            up_show_lines[k]:show()
                        else
                            Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                            Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                            down_show_lines[k]:show()
                        end
                    end
                    
                end

                -- if ArenaHighCache.round >=2 and ArenaHighCache.section >=3 then
                --     Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                --     Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                    
                --     lookBtns[k]:show()
                --     if data.atkwin == 1 then
                --         Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                --         Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                --         up_show_lines[k]:show()
                --     else
                --         Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                --         Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                --         down_show_lines[k]:show()
                --     end
                    
                -- end
                if  ArenaHighCache.stage == 3 or ArenaHighCache.stage == 0 then
                    lookBtns[k]:show()
                    if data.atkwin == 1  then
                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                        up_show_lines[k]:show()
                    else
                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                        down_show_lines[k]:show()
                    end
                end
            end 
        end
    end   
end

function UIArenaHigh:sort32matchData(data)
    if ArenaHighCache.matchState ~= 2 then
        local data = table.clone(data)
        local fourData = {}
        local fiveAndSix = {}
        local sevenData = {}
        for i,v in ipairs(data) do
            if v.round == 1 then
                table.insert( fourData,v )
            end
            if v.round == 2 then
                table.insert( fiveAndSix,v )
            end
            if v.round == 3 then
                table.insert( sevenData,v )
            end
        end
        local newData = {}
        sevenData[1].sortIndex = 7
        table.insert( newData, sevenData[1])
        for i,v in ipairs(fiveAndSix) do
            if v.atk_id == sevenData[1].atk_id or v.def_id == sevenData[1].atk_id then
                v.sortIndex = 5
                table.insert( newData,v )
            end
            if v.atk_id == sevenData[1].def_id or v.def_id == sevenData[1].def_id then
                v.sortIndex = 6
                table.insert( newData,v )
            end
        end
        table.sort( fiveAndSix,function(a,b)
            return a.sortIndex < b.sortIndex
        end )
        for i,v in ipairs(fourData) do
            if v.atk_id == fiveAndSix[1].atk_id or v.def_id == fiveAndSix[1].atk_id then
                v.sortIndex = 1
                table.insert( newData,v )
            end
            if v.atk_id == fiveAndSix[1].def_id or v.def_id == fiveAndSix[1].def_id then
                v.sortIndex = 2
                table.insert( newData,v )
            end
            if v.atk_id == fiveAndSix[2].atk_id or v.def_id == fiveAndSix[2].atk_id then
                v.sortIndex = 3
                table.insert( newData,v )
            end
            if v.atk_id == fiveAndSix[2].def_id or v.def_id == fiveAndSix[2].def_id then
                v.sortIndex = 4
                table.insert( newData,v )
            end
        end
        table.sort( newData,function(a,b)
            return a.sortIndex < b.sortIndex
        end )

        return newData
    else
        return data    
    end
end

function UIArenaHigh:drawRace()
    if ArenaHighCache.stage == 2 then
        self.Button_left:show()
        self.Button_right:show()
    else
        self.Button_left:hide()
        self.Button_right:hide()    
    end
    -- if #ZoneChampion.matchStateData32 ~= 0 then
        
    -- end
    self.Button_match_show:setBright(false)
    self.PageView_match:removeAllChildren()
    local index = 4
    if self._type then
         index = 8
    end
    for i = 1, index do
        local up_show_players = {}
        local up_show_lines = {}
        local down_show_players = {}
        local down_show_lines = {}
        local item = self.Panel_match_show:clone()
        local Panel_shooin_down = g_seekWidgetByName(item,"Panel_shooin_down")
        local Panel_shooin_up = g_seekWidgetByName(item,"Panel_shooin_up")
        local Image_line = g_seekWidgetByName(item,"Image_line")
        for i=1,7 do
            local player_up = g_seekWidgetByName(item,"Panel_player_left_"..i)
            table.insert( up_show_players, player_up )
            local player_right = g_seekWidgetByName(item,"Panel_player_right_"..i)
            table.insert( down_show_players, player_right )
        end

        for i=1,6 do
            local line_up = g_seekWidgetByName(item,"Image_line_left_"..i):hide()
            table.insert( up_show_lines, line_up )
            local line_right = g_seekWidgetByName(item,"Image_line_right_"..i):hide()
            table.insert( down_show_lines, line_right )
        end
        local Image_line = g_seekWidgetByName(item,"Image_line"):hide()
        table.insert( up_show_lines, Image_line )
        table.insert( down_show_lines, Image_line )
        local lookBtns = {}
        for i=1,7 do
            local look_up = g_seekWidgetByName(item,"Button_lookup_"..i,handler(self,self.look)):hide()
            look_up.index = i
            table.insert( lookBtns,look_up )
        end
            local matchData = ArenaHighCache.matchStateData32[i]
            if ArenaHighCache.matchState ~= 2 and matchData and   #matchData ~= 0 then
                matchData = self:sort32matchData(matchData)
            end
            if self._type then
                matchData = ZoneChampion.matchStateData32[i]
            end
          
            if not   matchData or  #matchData ~= 0 then
                self.Button_left:hide()
                self.Button_right:hide()
            else
                self.Button_left:show()
                self.Button_right:show()
            end
            for t=1,7 do
                up_show_players[t]:removeAllChildren()
                down_show_players[t]:removeAllChildren()
                local playerItemLeft = self.Panel_player_infor:clone()
                playerItemLeft:setPosition(0,0)
                up_show_players[t]:addChild(playerItemLeft)
                local playerItemRight = self.Panel_player_infor:clone()
                playerItemRight:setPosition(0,0)
                down_show_players[t]:addChild(playerItemRight) 
                local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                atkName:setString("???")
                defName:setString("???")
                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
            end
            if matchData then
                self.Button_left:show()
                self.Button_right:show()
                for k=1,7 do
                    
                    local data = matchData[k]                    
                    if data then
                        up_show_players[k]:removeAllChildren()
                        down_show_players[k]:removeAllChildren()
                        local playerItemLeft = self.Panel_player_infor:clone()
                        playerItemLeft:setPosition(0,0)
                        up_show_players[k]:addChild(playerItemLeft)
                        local playerItemRight = self.Panel_player_infor:clone()
                        playerItemRight:setPosition(0,0)
                        down_show_players[k]:addChild(playerItemRight) 
                        lookBtns[k].data = data
                        local atkName = g_seekWidgetByName(playerItemLeft,"Text_fight_player")
                        local defName = g_seekWidgetByName(playerItemRight,"Text_fight_player")
                        local Image_condition_atk = g_seekWidgetByName(playerItemLeft,"Image_condition")
                        local Image_condition_def = g_seekWidgetByName(playerItemRight,"Image_condition")
                        atkName:setString(data.atk_name)
                        defName:setString(data.def_name)
                        -- dump(#matchData)
                        if ArenaHighCache.stage == 2 or ZoneChampion.stage == 2 then
                            if ArenaHighCache.section ~= 3 then
                            -- if  ArenaHighCache.round == 1 and ArenaHighCache.section then    
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                            end
                            if #matchData>4 and #matchData <=6  then
                            -- if  ArenaHighCache.round == 2 then    
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=4  then
                                    lookBtns[k]:show()
                                    if data.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[k]:show()
                                    elseif data.atkwin == 0 then
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[k]:show()
                                    end
                                end
                                
                            end
                            if #matchData>6 and #matchData <=7 then
                                Image_condition_atk:loadTexture("ui_arenahigh_4.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_4.png",1)
                                if k<=6  then
                                    lookBtns[k]:show()
                                    if data.atkwin == 1  then
                                        Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                        up_show_lines[k]:show()
                                    elseif data.atkwin == 0 then
                                        Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                        Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                        down_show_lines[k]:show()
                                    end
                                end
                            end
                        end
                      
                        if  ArenaHighCache.stage == 3 or ArenaHighCache.stage == 0 then
                            lookBtns[k]:show()
                            if data.atkwin == 1  then
                                Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                up_show_lines[k]:show()
                            elseif data.atkwin == 0 then
                                Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                down_show_lines[k]:show()
                            end
                        end
                        if self._type then
                            if  ZoneChampion.stage == 3 or ZoneChampion.stage == 0 then
                                lookBtns[k]:show()
                                if data.atkwin == 1  then
                                    Image_condition_atk:loadTexture("ui_arenahigh_3.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_5.png",1)
                                    up_show_lines[k]:show()
                                else
                                    Image_condition_atk:loadTexture("ui_arenahigh_5.png",1)
                                    Image_condition_def:loadTexture("ui_arenahigh_3.png",1)
                                    down_show_lines[k]:show()
                                end
                            end
                        end
                        
                    end
                    
                end
            end
        self.PageView_match:addPage(item)
    end  
    local func = function ( ... )
        g_disGray(self.Button_left)
        g_disGray(self.Button_right)
        if self._type then
            if self.PageView_match:getCurrentPageIndex() == 7 then
                g_gray(self.Button_right)
            end
        else
            if self.PageView_match:getCurrentPageIndex() == 3 then
                g_gray(self.Button_right)
            end
        end
        if self.PageView_match:getCurrentPageIndex() == 0 then
            g_gray(self.Button_left)
        end
         
        if  self._type then
            if ZoneChampion.stage == 1 then
                self.Text_group:setString(string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))
            else
                if ZoneChampion.stage == 0 then 
                    self.Text_group:setString(string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))

                else
                    self.Text_group:setString(self.Schedule[ZoneChampion.stage][ZoneChampion.round]..string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))    
                end    
            end   
        else
            if ArenaHighCache.stage == 1 then
                self.Text_group:setString(string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))
            else
                if ArenaHighCache.stage == 0 then
                    self.Text_group:setString(string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))
                else
                    self.Text_group:setString(self.Schedule[ArenaHighCache.stage][ArenaHighCache.round]..string.format( g_getStrById(1056),self.group[self.PageView_match:getCurrentPageIndex()+1] ))
                end
            end       
        end      
    end
    func()
    self.PageView_match:addEventListenerPageView(function(sender,event)
        if event==ccui.PageViewEventType.turning then
            func()
        end
    end)



end

function UIArenaHigh:look(sender)
    -- body
    if sender.data then
        self.Panel_compete:show()
        self.Panel_race:hide()
        self.isNeedHide = true
        local reader = arena_pb.MSG_ARENA_CHAMP_VERSUS_REQ()
        reader.versusid = sender.data.versusid
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_VERSUS_REQ,reader)
        -- 
    end
end

function UIArenaHigh:matchShow(sender)
    if sender.index == 32 then
        self.PageView_match:show()
        self.Panel_match_top:hide()
        self.Button_match_show:setBright(false)
        self.Button_match_top:setBright(true)
        self.Text_group:show()
        self:drawRace()
    elseif sender.index == 4 then
        self.Panel_match_top:show() 
        self.PageView_match:hide() 
        if self._type then
            self.PageView_match:show()
            self.Panel_match_top:hide()
        end
        self.Button_match_top:setBright(false)  
        self.Button_match_show:setBright(true)
        self.Text_group:hide()
        self:drawMatchTop()
    end
end

function UIArenaHigh:change(sender)
    g_disGray(self.Button_left)
    g_disGray(self.Button_right)
    if sender.index == 1 then
        local page = self.PageView_match:getCurrentPageIndex() -1
        if page <= 0 then
            page = 0
            g_gray(self.Button_left)
        end
        self.Text_group:setString(string.format( g_getStrById(1056),self.group[page+1] ))
        self.PageView_match:scrollToPage(page)
    else
        local page = self.PageView_match:getCurrentPageIndex() +1        

        if self._type then
            if page >=7 then
                page = 7
                g_gray(self.Button_right)
            end
            self.PageView_match:scrollToPage(page)    
            print("11111")
        else
            print("22222")
            if page >=3 then
                page = 3
                g_gray(self.Button_right)
            end    
            self.Text_group:setString(string.format( g_getStrById(1056),self.group[page+1] ))
            self.PageView_match:scrollToPage(page)    

        end

    end
end

function UIArenaHigh:panelRankUI( ... )
    self.Image_no_list = g_seekWidgetByName(self.Panel_rank,'Image_no_list'):hide()
    self.ListView_rank = g_seekWidgetByName(self.Panel_rank,"ListView_rank")
    self.Image_rank_all_my = g_seekWidgetByName(self.Panel_rank,"Image_rank_all_my")
    self.Text_rank_all_my = g_seekWidgetByName(self.Panel_rank,"Text_rank_all_my")
    self.Image_rankhead_my = g_seekWidgetByName(self.Panel_rank,"Image_rankhead_my")
    self.Text_rankpower_my_num = g_seekWidgetByName(self.Panel_rank,"Text_rankpower_my_num")
    self.Text_rank_my_name = g_seekWidgetByName(self.Panel_rank,"Text_rank_my_name")
    self.Text_clickit_my = g_seekWidgetByName(self.Panel_rank,"Text_clickit_my")
    self.Text_tryouts = g_seekWidgetByName(self.Panel_rank,"Text_tryouts")
    self.Text_34 = g_seekWidgetByName(self.Panel_rank,"Text_34")
    if self._type == 0 then
        if #ZoneChampion.ChampionRankList == 0 then
            self.Image_no_list:show()
        end
    else
        if #ArenaHighCache.ArenaRankList == 0 then
            self.Image_no_list:show()
        end
    end
    
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")

    self:drawMyUI()
    
end

function UIArenaHigh:drawRankList()
    self.Button_detain:hide()
    self:stopAllActions()
    self.ListView_rank:removeAllChildren()
    if self._type then
        g_createListViewItem(self,self.ListView_rank,1,ZoneChampion.ChampionRankList,self.Panel_rank_show,handler(self,self.updateItem),#ZoneChampion.ChampionRankList)
    else
        g_createListViewItem(self,self.ListView_rank,1,ArenaHighCache.ArenaRankList,self.Panel_rank_show,handler(self,self.updateItem),#ArenaHighCache.ArenaRankList)
    end
end

function UIArenaHigh:updateItem(item)
    local data = item.data
    -- dump(data)
    local Text_my_name = g_seekWidgetByName(item,"Text_rank_name")
    local Text_my_power = g_seekWidgetByName(item,"Text_rankpower_num")
    local Text_segment = g_seekWidgetByName(item,"Text_segment")
    local Text_segment_num = g_seekWidgetByName(item,"Text_tryouts_my")
    local Image_reward_rank = g_seekWidgetByName(item,"Image_rank_all")
    local Text_rank_player = g_seekWidgetByName(item,"Text_rank_all")
    local Image_head = g_seekWidgetByName(item,"Image_rankhead")
    local Button_likeit = g_seekWidgetByName(item,"Button_clickit",handler(self,self.rankPraise))
    local Text_likeit = g_seekWidgetByName(item,"Text_clickit")
    Button_likeit.data = data
    Text_my_name:setString(data.name)
    Text_my_power:setString(data.power)
    Text_segment_num:setString(g_getStrById(1823)..data.score)
    if data.rankid <4 then
        Image_reward_rank:show()
        Text_rank_player:hide()
        Image_reward_rank:loadTexture("number_".. data.rankid ..".png",1)
    else
        Image_reward_rank:hide()
        Text_rank_player:show()
        Text_rank_player:setString(data.rankid)
    end
    Text_likeit:setString(data.praise)

    if data.isCanPraise == 0 then
        g_gray(Button_likeit)
    end
    UIBase:addTouchEventListenerWithType(Image_head,function(  )
        if data.playerid == g_player.id  then
            return 
        end
        -- g_openDlgWithName("UIChatAdd")
        -- g_look_other_player({playerid=data.playerid})
        if self._type  then
            local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
            reader.playerid = data.actorid  
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
        else
            data.linetype = 6
            g_look_other_player(data)
        end
    end)
    g_setPlayerIcon(self,Image_head,data.headid,data.frameid,nil,data.lv)
end

function UIArenaHigh:rankPraise(sender)
    local data = sender.data
    if self._type then
        if g_tab("TAB_Thumbsup",10004,"Limit") <= ZoneChampion.praisednum  then
            g_showListTips(1611)
            return 
        end
        if sender.data.rankid > g_tab("TAB_Thumbsup",10004,"TopNum") then
            g_openTips(string.format( g_getStrById(1840),g_tab("TAB_Thumbsup",10004,"TopNum") ))
            return 
        end
        local reader = zone_pb.MSG_ZONE_CHAMP_RANK_PRAISE_REQ()
        reader.rank = sender.data.rankid
        self.rankid = sender.data.rankid
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_RANK_PRAISE_REQ,reader)
    else
        if g_tab("TAB_Thumbsup",10002,"Limit") <= ArenaHighCache.praisednum  then
            g_showListTips(1611)
            return 
        end
        if sender.data.rankid > g_tab("TAB_Thumbsup",10002,"TopNum") then
            g_openTips(string.format( g_getStrById(1840),g_tab("TAB_Thumbsup",10002,"TopNum") ))
            return 
        end
        local reader = arena_pb.MSG_ARENA_CHAMP_RANK_PRAISE_REQ()
        reader.rank = sender.data.rankid
        self.rankid = sender.data.rankid
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_REQ,reader)
    end
    g_gray(sender)

end

function UIArenaHigh:drawMyUI( ... )
    g_setPlayerIcon(self,self.Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
    local myRank 
    if self._type then
        myRank = ZoneChampion.myRank
        self.Text_clickit_my:setString(ZoneChampion.myPraise)
        self.Text_tryouts:setString(g_getStrById(1823)..ZoneChampion.myScore)
    else
        myRank = ArenaHighCache.myRank   
        self.Text_clickit_my:setString(ArenaHighCache.myPraise)
        self.Text_tryouts:setString(g_getStrById(1823)..ArenaHighCache.myScore) 
    end
    if myRank ~= 0  and myRank <4 then
        self.Image_rank_all_my:show()
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:loadTexture("number_"..myRank ..".png",1)
    else
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:show()
        self.Text_rank_all_my:setString(myRank)
        if myRank == 0 then
            self.Text_rank_all_my:setString(g_getStrById(660))
        end
    end

    self.Text_rank_my_name:setString(g_player.name)
    self.Text_rankpower_my_num:setString(g_player.fightpower)
    -- self.Text_level:setString(g_player.lv)
    
end

function UIArenaHigh:panelBiliUI()
    
end
--弹幕做出单独界面此处代码作废
function UIArenaHigh:bilibiliAction(data,index)
    -- if not data or #data == 0 then
    --     return
    -- end
    -- local textData = data[index]    
    -- local actions = {}
    -- local node = self.Panel_bili_show:clone()
    -- local text = g_seekWidgetByName(node,"Text_bilibili")
    -- local Image_select = g_seekWidgetByName(node,"Image_select"):hide()
    -- -- self.color 
    -- text:setString(textData.context)
    -- if textData.playerid == g_player.id then
    --     Image_select:show()
    --     -- local wight = g_getWigthForFont(textData.context,20)
    --     -- dump(wight)
    --     node:setContentSize(text:getContentSize().width+10,30)
    --     Image_select:setContentSize(text:getContentSize().width+10,30)
    -- end    
    -- -- dump(textData)
    -- local color = self.color[math.random( 1,#self.color )].s_Color
    -- text:setColor(g_getColorOfRGB(color))
    -- self.Panel_bilibili:addChild(node)
    -- local posY = self.Panel_bilibili:getContentSize().height/100*math.random( 1,100 )
    -- local posX = self.Panel_bilibili:getContentSize().width
    -- node:setPosition(posX,posY)
    -- local moveTo = cc.MoveTo:create(tonumber(self.time[math.random( 1,math.random(1,#self.time) )].s_Speed), cc.p(0 - node:getContentSize().width, posY  ))
    -- actions[#actions+1] = cc.Spawn:create(moveTo)
    -- actions[#actions+1] = cc.RemoveSelf:create()
    -- actions[#actions+1]  = cc.CallFunc:create(function ()
        
	-- end)
    -- local seq = cc.Sequence:create(actions)
    -- node:runAction(seq)
    -- self:delayFunc(function()
    --     index = index + 1
    --     if index >#data then
    --         index = 1
    --     end    
    --     if #data ~= #ArenaHighCache.bili  then
    --         self:bilibiliAction(ArenaHighCache.bili,#ArenaHighCache.bili)
    --     else
    --         self:bilibiliAction(data,index)    
    --     end
        
    -- end,4)
end

function UIArenaHigh:update()
    self.stageTime = 0
    if self._type then
        if ZoneChampion.times1 ~= 0 then
            if g_now_time() <= ZoneChampion.times1 then
                self.matchsState = 1
                self.stageTime = ZoneChampion.times1
            end
            if g_now_time() <= ZoneChampion.times2 and g_now_time() >ZoneChampion.times1 then
                self.matchsState = 2
                self.stageTime = ZoneChampion.times2
            end
            if g_now_time() <= ZoneChampion.times3 and g_now_time() >ZoneChampion.times2 then
                self.matchsState = 3
                self.stageTime = ZoneChampion.times3
            end
        end
        if self.ZoneisOpen then
            if ZoneChampion.stage and ZoneChampion.stage ~= 0 then
                if ZoneChampion.stage == 1 then
                    self.Text_bout:setString(string.format( self.Schedule[1][ZoneChampion.round],ZoneChampion.round ))
                else
                    self.Text_bout:setString( self.Schedule[ZoneChampion.stage][ZoneChampion.round] )
                end    
            end
        end
        if self.ZoneisOpen then
            if ZoneChampion.section ~= 0 then
                self.Text_stage:setString(string.format( self.stage[ZoneChampion.section],g_getLeaveTimeH(ZoneChampion.sectionTime[ZoneChampion.section] - g_server_time) ))
            end
        end    
        if ZoneChampion.starTime ~= 0 then
            self.ZoneisOpen = true
        end
        self.Text_guess_num:setString(ZoneChampion.guessMoney)
       
        if not  self.ZoneisOpen and tonumber(self.week) ~= 0 and self.Text_time then
            -- self.Text_time:setString(os.date("%m - %d ",self.ZonestarTime ))
            self.Text_time:setString(g_getLeaveTimeH(self.ZoneendTime - g_server_time))
        elseif  not  self.ZoneisOpen and tonumber(self.week) ~= 0 and self.Text_time  then
            -- self.Text_time:setString(g_getLeaveTimeH(self.ZonestarTime - g_server_time))
            self.Text_time:setString(g_getLeaveTimeH(self.ZoneendTime - g_server_time))
        end
        if ZoneChampion.stage == 0 then
            -- self.Text_stage:setString( string.format( g_getStrById(1060),g_getLeaveTimeH(self.ZoneendTime - g_server_time) ))
            self.Text_stage:setString(g_getLeaveTimeH(self.ZoneendTime - g_server_time) )
        end
        -- print(tolua.isnull(self.Text_time),self.ZoneisOpen,tonumber(self.week))
    else
        -- if ArenaHighCache.times1 ~= 0 then
        --     if g_now_time() <= ArenaHighCache.times1 then
        --         self.matchsState = 1
        --         self.stageTime = ArenaHighCache.times1
        --     end
        --     if g_now_time() <= ArenaHighCache.times2 and g_now_time() >ArenaHighCache.times1 then
        --         self.matchsState = 2
        --         self.stageTime = ArenaHighCache.times2
        --     end
        --     if g_now_time() <= ArenaHighCache.times3 and g_now_time() >ArenaHighCache.times2 then
        --         self.matchsState = 3
        --         self.stageTime = ArenaHighCache.times3
        --     end
        -- end
        if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 and ArenaHighCache.round ~= 0 then
            if ArenaHighCache.stage == 1  then
                self.Text_bout:setString(string.format( self.Schedule[1][1],ArenaHighCache.round ))
            else
                self.Text_bout:setString( self.Schedule[ArenaHighCache.stage][ArenaHighCache.round] )
            end    
        end
        if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 and ArenaHighCache.section~= 0 and self.currStateTime then
            -- print(ArenaHighCache.section,self.stage[ArenaHighCache.section],ArenaHighCache.sectionTime[ArenaHighCache.section])
            self.Text_stage:setString(string.format( self.stage[ArenaHighCache.section],g_getLeaveTimeH(self.currStateTime - g_server_time) ))
        end    
        
        self.Text_guess_num:setString(g_player.guess_money)

        if ( ArenaHighCache.matchState == 1 ) and self.Text_time then
            self.Text_time:setString(g_getLeaveTimeH(ArenaCache.starTime + 24*3600*2+ 21*3600+5*60 - g_server_time))
        elseif ( ArenaHighCache.matchState == 5 ) and self.Text_time then
            self.Text_time:setString(g_getLeaveTimeH(ArenaCache.starTime + 24*3600*5+21*3600+5*60 - g_server_time)) 
        elseif ArenaHighCache.matchState == 0 or ArenaHighCache.matchState == 6 or ArenaHighCache.matchState == 7 then    
            self.Text_time:setString(g_getStrById(1201))      
        end
        if ArenaHighCache.stage == 0 then
            if ArenaHighCache.matchState == 1 then
                self.Text_stage:setString( string.format( g_getStrById(1819),g_getLeaveTimeH(ArenaCache.starTime+ 24*3600*2+21*3600 + 5*60  - g_server_time) ))
                if ArenaCache.starTime+ 24*3600*2+21*3600 + 5*60  - g_server_time <=0 then
                    self.Text_bout:setString(g_getStrById(2164))
                    self.Text_stage:setString(g_getStrById(2171))
                    self.Panel_compete:hide()
                end
            elseif ArenaHighCache.matchState == 5  then
                self.Text_stage:setString( string.format(g_getStrById(1819),g_getLeaveTimeH(ArenaCache.starTime+ 24*3600*5+21*3600+5*60 - g_server_time)))
                if ArenaCache.starTime + 24*3600*5+21*3600+5*60 - g_server_time <=0 then
                    self.Text_bout:setString(g_getStrById(2164))
                    self.Text_stage:setString(g_getStrById(2171))
                    self.Panel_compete:hide()
                end
            elseif ArenaHighCache.matchState == 0  then
                self.Text_stage:setString( string.format(g_getStrById(1819),g_getLeaveTimeH(ArenaCache.starTime + 24*3600*7 - g_server_time)))      
            end
        end

        if (ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4) and ArenaHighCache.stage == 0  then
           self.Text_bout:setString(g_getStrById(2164))
           self.Text_stage:setString(g_getStrById(2171))
           self.Panel_compete:hide()
        end
    end
   
end


function UIArenaHigh:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_CHAMP_INIT_RESP  then
       
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_LOG_RESP then  
       
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_RESP then
       
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_BULLET_LIST_RESP then
       
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_SEND_BULLET_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            -- for i,v in ipairs(reader.bullet) do
                local data = {}
                data.playerid = reader.bullet.playerid
                data.context = reader.bullet.context
                table.insert( ArenaHighCache.bili ,data )
            -- end
            self:bilibiliAction(ArenaHighCache.bili,#ArenaHighCache.bili)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_STAGE_RESP then
        if reader.returncode == 0 then
            self.isFirstIn = true
            self:stageTimeAdd()
            if self.selectPage ~= 2 then
                self:changeType({index = self.selectPage})
            end
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_LIST_RESP then
        if  reader.returncode == 0 then

        end  
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_INFO_RESP then
        if  reader.returncode == 0 then
            ArenaHighCache.initCurrGuessList(reader)
            if self.selectPage == 2 then
                self.isFirstIn = true
                self:drawInfo(ArenaHighCache.guessed)
                self.isPlayFight = true
                if self.selectPage == 2 then
                    self:changeType({index = self.selectPage})
                end
            end
        end 
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                -- table.insert( data,award )
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end

            -- g_openDlgWithName("UIReward",DlgManager._tips,data)
            print(self.rankid)
            for i,v in ipairs(ArenaHighCache.ArenaRankList) do
                if i == self.rankid then
                    v.praise = v.praise + 1
                    v.isCanPraise =  0
                end
            end
            if self.rankid <4 and ArenaHighCache.ArenaMaininfo and next(ArenaHighCache.ArenaMaininfo) then
                ArenaHighCache.ArenaMaininfo[self.rankid].praise = ArenaHighCache.ArenaMaininfo[self.rankid].praise + 1
                ArenaHighCache.ArenaMaininfo[self.rankid].isCanPraise = 0
            end
            ArenaHighCache.praisednum = reader.praisednum
            self:drawRankList()
        end  
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_UPDATE_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            ArenaHighCache.stage = reader.stage
            ArenaHighCache.round = reader.round
            ArenaHighCache.section = reader.section
            ArenaHighCache.section_time = reader.sectime
                -- for i,v in ipairs(g_tabSrc("TAB_ChampionRule")) do
                --     if v.Stage == reader.stage  and v.Round == reader.round then
                --         ArenaHighCache.times1 = v.u_SectionTime[1] + g_server_time
                --         ArenaHighCache.times2 =  v.u_SectionTime[2] + g_server_time
                --         ArenaHighCache.times3 =  v.u_SectionTime[3] + g_server_time
                --         break
                --     end
                -- end
                -- ArenaHighCache.sectionTime = {
                --     ArenaHighCache.times1,ArenaHighCache.times2,ArenaHighCache.times3
                -- }
            self.isFirstIn = true
            -- if reader.section==2 then
                self.isPlayFight = true
                -- self:delayFunc(function (  )
                    if self.selectPage ~= 2 and self.selectPage ~= 1 then
                        self:changeType({index = self.selectPage})
                    end
                    if self.selectPage == 1 then
                        
                    end
                -- end,1)
            -- end
            if reader.section ~= 2 then
                self:remReddot(self.Button_guessing)
            end
            if reader.sectime == 1 then
                ArenaHighCache.guessLeftOrRight = 0
            end
            if ArenaHighCache.matchState == 1 and ArenaHighCache.stage == 0 then
                self.Text_bout:setString(string.format( g_getStrById(1037), os.date(" %m-%d ", ArenaCache.starTime + 24*3600*10)))
                self.Text_stage:hide()
                return 
            end

            if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 and ArenaHighCache.round ~= 0 then
                if ArenaHighCache.stage == 1  then
                    self.Text_bout:setString(string.format( self.Schedule[1][1],ArenaHighCache.round ))
                else
                    self.Text_bout:setString( self.Schedule[ArenaHighCache.stage][ArenaHighCache.round] )
                end    
            end
            if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 and ArenaHighCache.section~= 0 and self.currStateTime then
                self.Text_stage:setString(string.format( self.stage[ArenaHighCache.section],"00:00:00" ))
            end    
            self:stageTimeAdd()

            -- if ArenaHighCache.stage and ArenaHighCache.stage ~= 0 then
            --     if ArenaHighCache.round == 1 then
            --         self.Text_bout:setString(self.Schedule[ArenaHighCache.stage][ArenaHighCache.round])
            --         self.Text_stage:setString(string.format(g_getStrById(1048),"00:00:00"))
            --     else
            --         self.Text_bout:setString(self.Schedule[ArenaHighCache.stage][ArenaHighCache.round])
            --         self.Text_stage:setString(string.format(g_getStrById(1047),"00:00:00"))
            --     end
            -- end
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_AWARD_RESP then

    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_START_RESP then
        
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_END_RESP then
            self:close()
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_RESP then
        self.isFirstIn = true
        -- self:drawInfo(ArenaHighCache.guessed)
        self:changeType({index = self.selectPage})
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_UPDATE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            self.isFirstIn = true
            ArenaHighCache.guessed.atk_odds = reader.atk_odds
            ArenaHighCache.guessed.def_odds = reader.def_odds
            -- self:drawInfo(ArenaHighCache.guessed)
            self:changeType({index = self.selectPage})
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_VERSUS_RESP then
        if reader.returncode == 0 then
            -- self.isFirstIn = true
            -- self:changeType({index = self.selectPage})
            -- self:drawCompete(ArenaHighCache.currMatch)
            if self.selectPage == 1 then
                self:drawCompete(ArenaHighCache.currMatch)
            end
            if self.selectPage == 3 then
                self:drawCompete(ArenaHighCache.currMatch)
            end
        end 
    --跨服冠军赛
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_INIT_RESP  then
       
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_LOG_RESP then  
       
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_RANK_RESP then
       
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_BULLET_LIST_RESP then
       
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_SEND_BULLET_RESP then
        
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_STAGE_RESP then
        
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_LIST_RESP then
        if  reader.returncode == 0 then

        end  
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_RESP then
        if  reader.returncode == 0 then
            ZoneChampion.initCurrGuessList(reader)
            if self.selectPage == 2 then
                self:drawInfo(ZoneChampion.guessed)
            end
        end 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                -- table.insert( data,award )
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end

            -- g_openDlgWithName("UIReward",DlgManager._tips,data)
            print(self.rankid)
            for i,v in ipairs(ZoneChampion.ChampionRankList) do
                if i == self.rankid then
                    v.praise = v.praise + 1
                    v.isCanPraise =  0
                end
            end
            if self.rankid <4 then
                ZoneChampion.ChampionMaininfo[self.rankid].praise = ZoneChampion.ChampionMaininfo[self.rankid].praise + 1
                ZoneChampion.ChampionMaininfo[self.rankid].isCanPraise = 0
            end
            ZoneChampion.praisednum = reader.praisednum
            self:drawRankList()
        end  
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_UPDATE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            ZoneChampion.stage = reader.stage
            ZoneChampion.round = reader.round
            ZoneChampion.section = reader.section
            for i,v in ipairs(g_tabSrc("TAB_LadderRule")) do
                if v.Stage == reader.stage  and v.Round == reader.round then
                    ZoneChampion.times1 = v.u_SectionTime[1] + g_server_time
                    ZoneChampion.times2 =  v.u_SectionTime[2] + g_server_time
                    ZoneChampion.times3 =  v.u_SectionTime[3] + g_server_time
                    break
                end
            end
            ZoneChampion.sectionTime = {
                ZoneChampion.times1,ZoneChampion.times2,ZoneChampion.times3
            }
            -- self.week = os.date("%w",g_now_time())
            -- self.ZoneisOpen = false
            -- self.ZonestarTime = 0
            -- self.ZoneendTime = 0
            -- local time = self:FormatUnixTime2Date(g_server_time)
            -- local newHour = time.hour
            -- local newMin = time.minute
            -- local newSecond = time.second
            -- if tonumber(self.week) == 0 then
            --     self.ZonestarTime  = g_server_time - newHour*3600 - newMin*60 - newSecond + 12*3600
            --     self.ZoneendTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600   
            --     if  g_server_time >=   self.ZonestarTime and   g_server_time <= self.ZoneendTime then
            --         self.ZoneisOpen = true
            --     end   
            -- else
            --     local day = 7- tonumber(self.week) - 1
            --     self.ZonestarTime  = g_server_time - newHour*3600 - newMin*60 - newSecond + 12*3600 + day*3600*24
            --     self.ZoneendTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600 +  day*3600*24
            -- end
            -- self.isFirstIn = true
            -- -- if reader.section==2 then
            --     self.isPlayFight = true
            --     self:delayFunc(function (  )
            --         self:changeType({index = self.selectPage})
            --     end,1)
            -- -- end
            
            -- if not self.ZoneisOpen then
            --     self.Text_bout:setString(string.format( g_getStrById(1037), os.date("%m - %d ", self.ZonestarTime)))
            --     self.Text_stage:hide()
            --     return 
            -- end
            self.isFirstIn = true
            -- if reader.section==2 then
                self.isPlayFight = true
                -- self:delayFunc(function (  )
                    self:changeType({index = self.selectPage})
                -- end,1)
            if ZoneChampion.stage and ZoneChampion.stage ~= 0 then
                if self.selectPage == 1 then
                    self.Text_bout:setString(self.Schedule[ZoneChampion.stage][ZoneChampion.round])
                    self.Text_stage:setString(string.format(g_getStrById(1048),ZoneChampion.section))
                elseif self.selectPage == 2 then
                    self.Text_bout:setString(self.Schedule[ZoneChampion.stage][ZoneChampion.round])
                    self.Text_stage:setString(string.format(g_getStrById(1047),ZoneChampion.section))
                end
            end
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_AWARD_RESP then

    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_START_RESP then

    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_END_RESP then
        self.ZoneisOpen = false
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_UPDATE_RESP then 

    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_RESP then
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP then
        if reader.returncode == 0 then
            self.hero = {}
            self.hero.playerid = reader.actor.playerid
            self.hero.actorid = reader.actor.actorid
            self.hero.name = reader.actor.name
            self.hero.factionid = reader.actor.factionid
            self.hero.factionname = reader.actor.factionname
            self.hero.lv = reader.actor.lv
            self.hero.headid = reader.actor.headid
            self.hero.frameid = reader.actor.frameid
            self.hero.title = reader.actor.title
            self.hero.power = reader.actor.power
            self.hero.praise = reader.actor.praise
            self.hero.rank = reader.actor.rank
            self.hero.gender =reader.actor.gender
            self.hero.rank = reader.rank
            self.hero.hero = {}
            for i,v in ipairs(reader.hero) do
                if v.id == reader.lineup.relieferid then
                     self.hero.reliefer = HeroCache.copyReaderData(v)
                else
                    table.insert( self.hero.hero, HeroCache.copyReaderData(v) )
                end
            end
            self.hero.item = {}
            for i,v in ipairs(reader.item) do
                local data = {}
                local data = {}
                data.id				= v.id			
                data.configid		= v.configid	
                data.count			= v.count		
                data.heroid			= v.heroid		
                data.prop			= {}
                if v.score then
                    data.score = v.score
                end
                for k,m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop,tempData)
                end
                data.skill			= {}
                for k,m in ipairs(v.skill) do
                    table.insert(data.skill,m)
                end
                data.ready_prop		= {}
                for k,m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop,tempData)
                end
                data.ready_skill	= {}
                for k,m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill,m)
                end
                table.insert( self.hero.item, data )
            end
            self.hero.totem = {}
			if reader.totem then
				for i,v in ipairs(reader.totem) do
					local data = {}
					data.configid = v.configid
					data.lv = v.lv
					data.grade = v.grade
					data.heroid = v.heroid
					table.insert( self.hero.totem, data )
				end
			end
            g_openDlgWithName("UIChatAdd",DlgManager._border,{data = self.hero})    
        end   
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_VERSUS_RESP then   
        if reader.returncode == 0 then
            -- printLog(reader)
            -- self:delayFunc(function (  )
                -- self.isFirstIn = true
                -- self:changeType({index = self.selectPage})
                
            -- end,1)
        end   
    end
end

return UIArenaHigh