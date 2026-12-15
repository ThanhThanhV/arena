local UISupremeFight = class("UISupremeFight",UIBase)

function UISupremeFight:onInit()
    self.csbPath = "res/ccs/UISupremeFight.csb"
    self:createNode()
    self.Image_big_bg = g_seekWidgetByName(self._root,"Image_big_bg")
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    self.selectPage = self._args.selectPage or 1
    self.Button_normal = g_seekWidgetByName(self._root,"Button_normal",handler(self,self.changeType),nil,1)
    self.Button_normal.index = 1
    self.Button_champion = g_seekWidgetByName(self._root,"Button_champion",handler(self,self.changeType),nil,1)
    self.Button_champion.index = 2
    self.btns = {
        self.Button_normal,self.Button_champion
    }
    self.texts = {
        g_seekWidgetByName(self._root,"Text_nor"),g_seekWidgetByName(self._root,"Text_cha")
    }
    self.Panel_normal = g_seekWidgetByName(self._root,"Panel_normal")
    self.Text_2 = g_seekWidgetByName(self._root,"Text_2")
    self.Panel_champion = g_seekWidgetByName(self._root,"Panel_champion")
    self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule)):hide()
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_now_time = g_seekWidgetByName(self._root,"Text_now_time")
    self.Text_next = g_seekWidgetByName(self._root,"Text_next")
    self.Button_rule = g_seekWidgetByName(self._root,"Button_rule",handler(self,self.gameRule))
    self.Button_team = g_seekWidgetByName(self._root,"Button_team",handler(self,self.openLine))
    self.Button_level = g_seekWidgetByName(self._root,"Button_level",handler(self,self.levelDes))
    self.Button_person = g_seekWidgetByName(self._root,"Button_person",handler(self,self.person))
    self.Button_season = g_seekWidgetByName(self._root,"Button_season",handler(self,self.gameSeason))
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challengeLog))
    self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
    self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.openGift))
    self.Button_race = g_seekWidgetByName(self._root,"Button_race",handler(self,self.gameRace)):hide()
    g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openfund))
    self.Panel_centre = g_seekWidgetByName(self._root,"Panel_centre")
    self.Image_bg_1 = g_seekWidgetByName(self._root,"Image_bg_1")
    self.Image_level = g_seekWidgetByName(self.Panel_centre,"Image_level")
    print(tolua.isnull(self.Image_level))
    self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
    self.Text_next_one = g_seekWidgetByName(self._root,"Text_next_one")
    self.Image_bg_2 = g_seekWidgetByName(self._root,"Image_bg_2")
    self.LoadingBar_lv = g_seekWidgetByName(self._root,"LoadingBar_lv")
    self.LoadingBar_lan = g_seekWidgetByName(self._root,"LoadingBar_lan")
    self.Text_score = g_seekWidgetByName(self._root,"Text_score")
    self.Text_tips_1 = g_seekWidgetByName(self._root,"Text_tips_1")

    self.Panel_two = g_seekWidgetByName(self._root,"Panel_two")
    self.Text_next_two = g_seekWidgetByName(self._root,"Text_next_two")
    self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2")

    self.rounds = {}
    for i=1,3 do
        local round = g_seekWidgetByName(self._root,"Image_round_"..i)
        round.Image_lose = g_seekWidgetByName(round,"Image_lose_"..i)
        round.Image_win = g_seekWidgetByName(round,"Image_win_"..i)
        round.Text_lose = g_seekWidgetByName(round,"Text_lose_"..i)
        round.Text_win = g_seekWidgetByName(round,"Text_win_"..i)
        table.insert( self.rounds, round )
    end

    self.Text_tips_3 = g_seekWidgetByName(self._root,"Text_tips_3")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getRawerd))
    self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
    self.Text_mine = g_seekWidgetByName(self._root,"Text_mine")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addNum))
    self.Text_last_num = g_seekWidgetByName(self._root,"Text_last_num")
    self.Panel_reward = g_seekWidgetByName(self._root,"Panel_reward")
    self.Panel_champion = g_seekWidgetByName(self._root,"Panel_champion"):hide()
    self.isFrist = true
    -- self.Panel_champion = g_seekWidgetByName(self._root,"Panel_champion"):hide()
    
    dump(TopCompetitionCache.rankscore,"rankscore")
    dump(TopCompetitionCache.currank,"currank")
    dump(TopCompetitionCache.rank,"rank")
    dump(TopCompetitionCache.result,"result")
    dump(TopCompetitionCache.Arrzoneid,"Arrzoneid")
    dump(TopCompetitionCache.season,"season")
    dump(TopCompetitionCache.myrank)

    -- dump(TopCompetitionCache.rivallist)

    self.UIall = {"UIRule","UISupremeFightLevel","UISupremeFightRace","UISupremeFightRaceList","UISupremeVideo","UISupremeVideoList"}
    -- self.Text_num:setString(TopCompetitionCache.buyCount)
-- 巅峰赛
    g_seekWidgetByName(self.Panel_champion,"Button_rule",handler(self,self.gameRule))
    g_seekWidgetByName(self.Panel_champion,"Button_ranking",handler(self,self.openRanking))
    self.Button_challenge2 =g_seekWidgetByName(self.Panel_champion,"Button_challenge",handler(self,self.challengeLog))
    self.Button_season2 = g_seekWidgetByName(self.Panel_champion,"Button_season",handler(self,self.gameSeason))
    g_seekWidgetByName(self.Panel_champion,"Button_team",handler(self,self.openLine))
    g_seekWidgetByName(self.Panel_champion,"Button_review",handler(self,self.openGift))
    g_seekWidgetByName(self.Panel_champion,"Panel_review",handler(self,self.openGift))
    g_seekWidgetByName(self.Panel_champion,"Button_get",handler(self,self.getRawerd))
    g_seekWidgetByName(self.Panel_champion,"Button_refresh",handler(self,self.refresh))
    g_seekWidgetByName(self.Panel_champion,"Button_add",handler(self,self.addNum))
    g_seekWidgetByName(self.Panel_champion,"Button_onkeyfight",handler(self,self.onkeyfight))
    self.Button_race2 = g_seekWidgetByName(self.Panel_champion,"Button_race",handler(self,self.showAchiv))
    self.Text_1 = g_seekWidgetByName(self.Panel_champion,"Text_1")
    self.Text_num_2 = g_seekWidgetByName(self.Panel_champion,"Text_num")
    self.Text_last_num_2 = g_seekWidgetByName(self.Panel_champion,"Text_last_num")
    self.Text_no_refresh = g_seekWidgetByName(self.Panel_champion,"Text_no_refresh"):hide()
    self.Text_mine_2 = g_seekWidgetByName(self.Panel_champion,"Text_mine")
    self.Text_time_2 = g_seekWidgetByName(self.Panel_champion,"Text_time")
    self.ListView_reward_2 = g_seekWidgetByName(self.Panel_champion,"ListView_reward")

    self.heros = {}
    for i = 1,3 do
        local hero = g_seekWidgetByName(self.Panel_champion,"Panel_hero_"..i)
        hero.index = i
        hero.Panel_hero_hold = g_seekWidgetByName(hero,"Panel_hero_hold",handler(self, self.changeRivalLine))
        hero.Image_hero_bg = g_seekWidgetByName(hero,"Image_hero_bg")
        hero.Image_4 = g_seekWidgetByName(hero,"Image_4")
        hero.Text_hero_no = g_seekWidgetByName(hero,"Text_hero_no")
        hero.Panel_show = g_seekWidgetByName(hero,"Panel_show")
        hero.Button_fight = g_seekWidgetByName(hero,"Button_fight",handler(self,self.changeRivalLine))
        table.insert(self.heros,hero)
    end
     local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1049, 21)
    if data then
        self.nodes.Button_fund:hide()
        for k,m in ipairs(data.rule) do
            if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
                self.nodes.Button_fund:show()
                break
            end
        end
    end


    g_setDefaultLinetype(19)
    g_setDefaultLinetype(20)
    self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, TopCompetitionCache.shopReddot, 3)
    self:addReddot(self.__cname, self.nodes.Button_fund, -16, -24, ActivityCache.reddotSupremeFightFund, 1)
    self:showReddot()

    self:changeType({index = self.selectPage})
    self:initLine()
    self:setCount()

end

function UISupremeFight:openfund()
    g_openUIBySouceType(276)
end

function UISupremeFight:changeType(sender)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end

    self.isFrist = false
    self.selectPage = sender.index
    

    if self.selectPage == 1 then
        g_loadTextureByCode(self.Image_big_bg,"res/images/UISupremeFight/supremefight_bg_1.png")
       self.Panel_normal:show()
       self.Panel_champion:hide()
       self:drawNormalUI()
       self:updateBtnsState()
       
    else

        -- if true then
        --     g_openTips(g_getStrById(3019))
        --     self.selectPage = 1
        --     self:updateBtnsState()
        --     return
        -- end
        g_loadTextureByCode(self.Image_big_bg,"res/images/UISupremeFight/supremefight_bg_2.png")
        if TopCompetitionCache.openday > g_tab('TAB_StageSeason', 3, 'FinishTime')  then
            self.selectPage = 1
            self:updateBtnsState()
             g_loadTextureByCode(self.Image_big_bg,"res/images/UISupremeFight/supremefight_bg_1.png")
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANKLIST_REQ)
            g_openDlgWithName('UISupremeFinal', DlgManager._ui)
        -- elseif TopCompetitionCache.rank >= g_tab("TAB_GlobleValue", 10258, 'Value') then
        elseif TopCompetitionCache.openday >= g_tab('TAB_StageSeason', 3, 'StartTime')  then
            self:setPeakLine()
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ)
            self.Panel_normal:hide()
            self.Panel_champion:show()
            self:updateBtnsState()
        else
            self.Panel_normal:hide()
            self.Panel_champion:show()
            self:drawChampionUI()
            self:updateBtnsState()
        end
        -- self:drawChampionUI()
    end
end

function UISupremeFight:addPrice()
    if self.selectPage == 1 then
        local onePrice = g_tab("TAB_PurchaseTimes",18,"u_Price")
        return onePrice[TopCompetitionCache.buyCount + 1] or onePrice[#onePrice]
    else
        local onePrice = g_tab("TAB_PurchaseTimes",19,"u_Price")
        return onePrice[TopCompetitionCache._buyCount + 1] or onePrice[#onePrice]
    end
end

function UISupremeFight:updateRedpoint()
    self:addSingleReddot(self.Button_fight, -20, -20,TopCompetitionCache.changeRed)
    self:addSingleReddot(self.Button_get, -8, -6,TopCompetitionCache.btnRedPot)
    self:addSingleReddot(self.Button_challenge, -18, -16,TopCompetitionCache.challengeRedPot)

    if self.selectPage == 1 then
        if TopCompetitionCache.openday > g_tab('TAB_StageSeason', 3, 'FinishTime')  then
            self:addSingleReddot(self.nodes.Button_champion, -10, -10,TopCompetitionCache.reddotChamFinalTab)
        else
            self:addSingleReddot(self.nodes.Button_champion, -10, -10,TopCompetitionCache.reddotChampFinalPre)
        end
    elseif self.nodes.Button_champion.pushNode then
        self.nodes.Button_champion.pushNode:hide()
    end
    self:addSingleReddot(self.Button_season2, -20, -20,TopCompetitionCache.reddotChampFinalPreThumb)
    self:addSingleReddot(self.Button_challenge2, -20, -20,TopCompetitionCache.reddotChampFinalPreRecords)
    self:addSingleReddot(self.Button_race2, -20, -20,TopCompetitionCache.reddotChampFinalPreAchi)
end

function UISupremeFight:drawNormalUI()
    self:updateRedpoint()
    -- self:addReddot(self.__cname, self.Button_fight, -20, -20,TopCompetitionCache.redpot,1)
    g_disGray(self.Button_get)
    self.datas = g_tabSrc("TAB_Stage")
    dump(#self.datas)
    dump(TopCompetitionCache.rank,"rank")
    dump(TopCompetitionCache.rankscore,"rankscore")
    dump(TopCompetitionCache.currank,"currank")
    dump(self.datas[TopCompetitionCache.currank].StageExp)
    dump(TopCompetitionCache.result,"result")
    dump(TopCompetitionCache.count,"count")
    dump(TopCompetitionCache.redpot,"redpot")
    self.Text_2:setString(self.datas[TopCompetitionCache.currank].s_StageName)
    local totalProgress = self.datas[TopCompetitionCache.currank].CushionExp + self.datas[TopCompetitionCache.currank].StageExp
    if TopCompetitionCache.rankscore < self.datas[TopCompetitionCache.currank].StageExp then 
        self.Panel_two:hide()
        self.Panel_one:show()
        if TopCompetitionCache.rankscore >= 0 then
            if self.datas[TopCompetitionCache.currank].CushionExp == 0 then
                self.Text_tips_1:hide()
            else
                self.Text_tips_1:show()
            end
            self.LoadingBar_lan:show()

            if TopCompetitionCache.currank == #self.datas then
                self.LoadingBar_lan:setPercent(10)
                self.LoadingBar_lv:setPercent(10 + (TopCompetitionCache.rankscore / self.datas[TopCompetitionCache.currank].StageExp) * 90)
                self.Text_score:setString(TopCompetitionCache.rankscore)
            else
                self.LoadingBar_lan:setPercent(self.datas[TopCompetitionCache.currank].CushionExp * 100 / totalProgress)
                self.LoadingBar_lv:setPercent((TopCompetitionCache.rankscore + self.datas[TopCompetitionCache.currank].CushionExp) * 100 / totalProgress)
                self.Text_score:setString(TopCompetitionCache.rankscore .."/"..self.datas[TopCompetitionCache.currank].StageExp)
            end
        else
            if self.datas[TopCompetitionCache.currank].CushionExp ~= 0 and self.datas[TopCompetitionCache.currank].CushionExp+TopCompetitionCache.rankscore > 0 then
                self.Text_tips_1:show()

                if TopCompetitionCache.currank == #self.datas then
                    self.LoadingBar_lan:setPercent((self.datas[TopCompetitionCache.currank].CushionExp+TopCompetitionCache.rankscore) * 10 / self.datas[TopCompetitionCache.currank].CushionExp)
                    self.LoadingBar_lv:setPercent(0)
                    self.Text_score:setString(self.datas[TopCompetitionCache.currank].CushionExp+TopCompetitionCache.rankscore)
                else
                    self.LoadingBar_lan:setPercent((self.datas[TopCompetitionCache.currank].CushionExp+TopCompetitionCache.rankscore) * 100 / totalProgress)
                    self.LoadingBar_lv:setPercent(0)
                    self.Text_score:setString(self.datas[TopCompetitionCache.currank].CushionExp+TopCompetitionCache.rankscore)
                    
                end
            else
                self.Text_score:setString(0 .."/"..self.datas[TopCompetitionCache.currank].StageExp)
                self.LoadingBar_lan:setPercent(0)
                self.LoadingBar_lv:setPercent(0)
                self.Text_tips_1:hide()
            end
        end
        if self.datas[TopCompetitionCache.currank + 1] then
            self.Text_next:setString(string.format(g_getStrById(2865),self.datas[TopCompetitionCache.currank + 1].s_StageName))
        else
            self.Text_next:setString(g_getStrById(3035))
        end
       GameUserDefault.setString('is_uprank_'..g_player.id, 'false')
    -- 升段显示
    else
        if self.datas[TopCompetitionCache.currank + 1] then
            Text_next = g_seekWidgetByName(self.nodes.Panel_two,"Text_next"):setString(string.format(g_getStrById(2865),self.datas[TopCompetitionCache.currank + 1].s_StageName))
        else
            Text_next = g_seekWidgetByName(self.nodes.Panel_two,"Text_next"):setString(g_getStrById(3035))
        end
        self.Text_tips_2:show()
        if self.datas[TopCompetitionCache.currank].StageNum == 1 then
            self.Text_tips_2:setString(g_getStrById(3024))
        else
            self.Text_tips_2:setString(g_getStrById(3025))
        end

        self.Panel_one:hide()
        self.Panel_two:show()
        self:winTime()
         GameUserDefault.setString('is_uprank_'..g_player.id, 'true')
    end
    local dayTime = g_FormatUnixTime2Date(g_server_time)
    dump(dayTime)
    dump(TopCompetitionCache.openday)
    local hasOpen = (TopCompetitionCache.openday - 1) * 24 * 60 * 60 + dayTime.hour * 3600 + dayTime.minute * 60 + dayTime.second --段位赛已经经过的时间
    dump(g_FormatUnixTime2Date(hasOpen))
    local actstart= g_server_time -  hasOpen --段位赛开启的时间戳
    dump(g_FormatUnixTime2Date(actstart))
    local  actend = actstart + g_tab("TAB_GlobleValue",10249,"Value") * 24 * 60* 60 
    actend = actend - 1   --段位赛结束的时间戳
    local starTime = g_FormatUnixTime2Date(actstart).month .. g_getStrById(1041)..g_FormatUnixTime2Date(actstart).day..g_getStrById(1042)
    local endTime = g_FormatUnixTime2Date(actend).month .. g_getStrById(1041)..g_FormatUnixTime2Date(actend).day..g_getStrById(1042)
    if FAXINGNAME == "obt" then
        starTime = g_FormatUnixTime2Date(actstart).day..g_getStrById(1042) .. g_FormatUnixTime2Date(actstart).month .. g_getStrById(1041)
        endTime = g_FormatUnixTime2Date(actend).day..g_getStrById(1042) .. g_FormatUnixTime2Date(actend).month .. g_getStrById(1041)
    end
if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
        starTime = string.format("%02d / %02d",g_FormatUnixTime2Date(actstart).month,g_FormatUnixTime2Date(actstart).day)
        endTime = string.format("%02d / %02d",g_FormatUnixTime2Date(actend).month ,g_FormatUnixTime2Date(actend).day)
    end
    local str = starTime .. "-" .. endTime
    if not self.desTime then
        self.desTime =  g_createRichLabelByCopy(self.Text_time, string.format(g_getStrById(2858),TopCompetitionCache.season,g_tab("TAB_StageArea",TopCompetitionCache.curzoneid,"s_Name"),str),OUTLINE_FLAG)
    end
    local stage = math.floor(TopCompetitionCache.openday / 10) >= 1 and 2 or 1
    local stageData = g_tab("TAB_StageSeason",stage)
    local stageDes = stage == 2 and 2859 or 3020
    if TopCompetitionCache.openday >= stageData.StartTime and TopCompetitionCache.openday <= stageData.FinishTime and not self.desnowTime then
        if stageData.FinishTime - TopCompetitionCache.openday <= 0 then
            local hour = 24 - g_FormatUnixTime2Date(g_server_time).hour - 1
            if hour < 1 then 
                self.desnowTime, self.calWidth =  g_createRichLabelByCopy(self.Text_now_time, string.format(g_getStrById(stageDes),g_getStrById(3036) ),OUTLINE_FLAG)
            else
                self.desnowTime, self.calWidth =  g_createRichLabelByCopy(self.Text_now_time, string.format(g_getStrById(stageDes),hour..g_getStrById(404) ),OUTLINE_FLAG)
            end
        else
            local day =  stageData.FinishTime - TopCompetitionCache.openday
            self.desnowTime, self.calWidth = g_createRichLabelByCopy(self.Text_now_time, string.format(g_getStrById(stageDes),day..g_getStrById(403)),OUTLINE_FLAG)
        end
    end
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        local width = math.min(self.Text_now_time:getContentSize().width, self.calWidth)
        self.desnowTime:setContentSize(width,0)
        self.desnowTime:ignoreContentAdaptWithSize(false)
        self.desnowTime:formatText()
    end
    -- g_createRichLabelByCopy(self.Text_now_time, string.format(g_getStrById(2859),g_tab("TAB_StageSeason",TopCompetitionCache.season,"s_StageName"),g_FormatUnixTime2Date(retime).day),OUTLINE_FLAG)
    g_loadTextureByCode(self.Image_level,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.currank].StageIcon..".png",self)
    self:reawrd()
    if TopCompetitionCache.myrank == 0 then
        self.Text_mine:setString(string.format(g_getStrById(2869),g_getStrById(660)))
    else 
        self.Text_mine:setString(string.format(g_getStrById(2869),TopCompetitionCache.myrank))
    end
    -- g_isFinishByIndex(CompetitionCache.scoremark,sender.data.id)
    -- self:setTime()
   
end

function UISupremeFight:reawrd()
    self.getward = nil
    for i,v in ipairs(g_tabSrc("TAB_Stage")) do
        if not g_isFinishByIndex(TopCompetitionCache.scoremark,i) and v.id <= TopCompetitionCache.currank and v.FirstReward ~= 0 then
            self.getward = v
            break
        end    
    end
    if not self.getward then
        g_gray(self.Button_get)
        local index = TopCompetitionCache.rank
        if index == 0 then
            index = 1
        end
        self.getward = g_tab("TAB_Stage",math.min(#g_tabSrc("TAB_Stage"), index + 1))
    end
    dump(self.getward)
    self.Text_tips_3:setString(string.format(g_getStrById(2867),self.datas[self.getward.id].s_StageName))
    self.ListView_reward:removeAllChildren()
    local award = g_getRewardByDropId(self.datas[self.getward.id].FirstReward)
    for i,v in ipairs(award) do
        local nitem = G_ItemAll:icon({configid = v.configid,netData = {configid = v.configid,count = v.netData.count}})
        local Panel_reward = self.Panel_reward:clone()
        Panel_reward:addChild(nitem)
        g_showItemTips(Panel_reward,{configid = v.configid})
        self.ListView_reward:pushBackCustomItem(Panel_reward)
    end
end

function UISupremeFight:winTime()
    dump(self.datas[TopCompetitionCache.currank].StageNum)
    if self.datas[TopCompetitionCache.currank].StageNum == 3 then
        for i,v in ipairs(self.rounds) do
            v:show()
            v.Image_win:hide()
            v.Image_lose:hide()
            
            if TopCompetitionCache.result[i] == 1 then
                v.Image_lose:hide()
                v.Image_win:show()
            elseif TopCompetitionCache.result[i] == 0 then
                v.Image_win:hide() 
                v.Image_lose:show()
            end
        end
    else
        for i,v in ipairs(self.rounds) do    
            v:show()
            if i == 2 then
                -- if #TopCompetitionCache.result ~= 0 then
                --     if TopCompetitionCache.result[i] == 1 then
                --         v.Image_lose:hide()
                --     else
                --         v.Image_win:hide()
                --     end
                -- else
                    v.Image_lose:hide()
                    v.Image_win:hide()
                -- end
            else
                v:hide()
            end
        end
    end
end

function UISupremeFight:drawChampionUI()
    self:updateRedpoint()
    -- dump(TopCompetitionCache.rivallist)
    -- self.Text_time_2:setString(string.format(g_getStrById(2924),""))
    for i,v in ipairs(self.heros) do
        if not TopCompetitionCache.rivallist or not TopCompetitionCache.rivallist[i] then
            local Text_hero_lv = g_seekWidgetByName(v.Image_hero_bg,"Text_hero_lv")
            Text_hero_lv:setString(g_getStrById(624))
            v.Panel_show:hide()
            v.Panel_hero_hold:removeAllChildren()
            v.Panel_hero_hold.notopen = true
            v.Button_fight.notopen = true
            local effect = GameEffect.createEffect(self,0, string.split(g_tab('TAB_StageFinRule', 1, 's_Model'), ',')[i], nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(v.Panel_hero_hold:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(v.Panel_hero_hold)
        else
            local data = TopCompetitionCache.rivallist[i]
            if data.currank == TopCompetitionCache._myrank then
                local reader = topcompetition_pb.MSG_TOPCOMPETITION_GETRIVAL_REQ()
                reader.refresh = 1
                NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ,reader)
                return
            end
            v.Button_fight.data = data
            v.Panel_hero_hold.data = data
            v.Text_hero_no:hide()
            local Text_hero_name = g_seekWidgetByName(v.Panel_show,"Text_hero_name")
            local Text_hero_fight = g_seekWidgetByName(v.Panel_show,"Text_hero_fight")
            local Text_hero_lv = g_seekWidgetByName(v.Image_hero_bg,"Text_hero_lv")
            v.Panel_hero_hold:removeAllChildren()
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.actor.modelid), nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(v.Panel_hero_hold:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(v.Panel_hero_hold)
            if data.actor.servernick and data.actor.servernick ~= '' then
                Text_hero_name:setString('['..data.actor.servernick..']'..data.actor.name)
            else
                Text_hero_name:setString(data.actor.name)
            end
            Text_hero_fight:setString(data.actor.power)
            Text_hero_lv:setString(string.format(g_getStrById(1293),data.currank))
        end
    end
    if TopCompetitionCache.rank >= g_tab("TAB_GlobleValue", 10258, 'Value') then
        if TopCompetitionCache._myrank == 0 then
            self.Text_mine_2:setString(string.format(g_getStrById(3047),g_getStrById(624)))
            self.ListView_reward_2:hide()
            self.nodes.Text_tips_5:show()
        else 
            self.Text_mine_2:setString(string.format(g_getStrById(3047),TopCompetitionCache._myrank))
            self.ListView_reward_2:show()
            self.ListView_reward_2:removeAllChildren()
            for i,v in ipairs(g_tabSrc("TAB_StageFinReward")) do
                if v.Type == 1 then
                    if TopCompetitionCache._myrank >= v.u_Range[1] and TopCompetitionCache._myrank <= v.u_Range[2] then
                        for j,k in ipairs(v.u_Reward) do
                            local Panel_reward = self.nodes.Panel_reward:clone()
                            local item = G_ItemAll:icon({configid = k[1], netData = {count = k[2]}})
                            Panel_reward:addChild(item)
                            g_showItemTips(Panel_reward, {configid = k[1], netData = {count = k[2]}})
                            self.ListView_reward_2:pushBackCustomItem(Panel_reward)
                        end
                    end
                end
            end
            self.nodes.Text_tips_5:hide()
        end
    else
        self.Text_mine_2:setString(string.format(g_getStrById(3047),g_getStrById(624)))
        self.ListView_reward_2:hide()
        self.nodes.Text_tips_5:show()
    end
    self:setCount()
end


function UISupremeFight:setPanelHero(node,index)
    local data = nil
    data = node.data
    if not self.isActiveOpen or not data then
        data = self.randomHero[index]
        local heroBase = LocalData.getHeroBaseInfo(data.id, data.InitialStar).RoleShapesID
        local effect = GameEffect.createEffect(self,0, heroBase, nil, nil, false, true)
        effect:setScale(0.4)
        effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
        effect:setAnimation(0,"holdon",true)
        effect:addTo(node)
    else
        
        if data then
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.modelid), nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(node)
    
        end
       
    end
end
-- 巅峰赛排行榜
function UISupremeFight:openRanking()
    g_openDlgWithName("UISupremeRank")
    -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANKLIST_REQ)

end

function UISupremeFight:refresh()
     if self.prestatus == 1 then
        return g_openTips(self.notice_str)
    end
    if TopCompetitionCache.rank < g_tab("TAB_GlobleValue", 10258, 'Value') then
        return g_showTipsById(3115)
    end
    g_getrival_ref_time = g_server_time + 3
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_GETRIVAL_REQ()
    reader.refresh = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ,reader)

end

function UISupremeFight:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            -- self.texts[i]:setColor(cc.c3b(113,49,11 ))
            -- self.texts[i]:setColor(cc.c3b(255,232,115 ))
		else
            v:setBright(true)
            -- self.texts[i]:setColor(cc.c3b(242,226,176 ))
            -- self.texts[i]:setColor(cc.c3b(255,255,255 ))
		end
    end
end

function UISupremeFight:changeRival(sender)
    if self.prestatus == 1 then
        g_openTips(self.notice_str)
    else
        if TopCompetitionCache._count > 0 then
            if sender.notopen then
                g_showTipsById(2494)
            else
                local reader = topcompetition_pb.MSG_TOPCOMPETITION_PRECHALLENGE_REQ()
                reader.rank = sender.data.currank
                self.changeRivaldata = sender.data
                NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_REQ, reader)
            end
        else
            g_showTipsById(1991)
        end
    end
end

function UISupremeFight:changeRivalLine(sender)
    if not sender.data then
        return
    end
    dump(sender.data.actor.name)
    dump(g_player.name)
    if g_server_time >= g_getAppointTimestamp(00, 30, 23) then
        return g_showTipsById(3081)
    end
     if self.prestatus == 1 then
        return g_openTips(self.notice_str)
    end
    if TopCompetitionCache.currank < g_tab("TAB_GlobleValue", 10258, 'Value') then
        return g_showTipsById(3115)
    end
    if sender.data.actor.name == g_player.name then
        g_showTipsById(2873)
        local reader = topcompetition_pb.MSG_TOPCOMPETITION_GETRIVAL_REQ()
        reader.refresh = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ,reader)
    end
   
    if sender.notopen then
        return g_showTipsById(2494)
    end
    if TopCompetitionCache._count <= 0 then
        if tonumber(self.Text_last_num_2:getString()) > 0 then
            local cost_ = g_tab("TAB_PurchaseTimes", 19, "u_Price")
            return g_openDlgWithName("UIChaosTips", nil, {
                cost = cost_,
                maxNum = self:setCount(),
                lastNum = self:setCount(),
                hasbuyNum = TopCompetitionCache._buyCount,
                callBack = function(buycount)
                    local cost = g_tab("TAB_PurchaseTimes", 19, "u_Price")
                    if ItemCache.getItemCount(8002) < cost[buycount] * buycount then
                        g_showItemNotEnough(8002)
                        return
                    end
                    dump(buycount)
                    while tonumber(buycount)>=1 do
                        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
                        buycount = buycount - 1
                    end
                    g_openDlgWithName('UISupremePeakNow', nil, {otherdata = sender.data})
                end,
                from = 'UISupremeFight'
            })


            -- return g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2032), 8002, self:addPrice(), 1), function()
                -- if ItemCache.getItemCount(8002) < self:addPrice() then
                    -- g_showItemNotEnough(8002)
                -- else
                    -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
                    -- g_openDlgWithName('UISupremePeakNow', nil, {otherdata = sender.data})
                -- end
            -- end, nil, 1)
        else
            return g_showTipsById(1991)
        end
    end
   
    g_openDlgWithName('UISupremePeakNow', nil, {otherdata = sender.data})
end

function UISupremeFight:upDateList()
    self:drawNormalUI()
    -- self:winTime()
    

end

function UISupremeFight:setCount()
    dump(self.selectPage)
    if self.selectPage == 1 then
        dump(TopCompetitionCache.count)
        self.Text_num:setString(TopCompetitionCache.count .. "/" .. g_getVipCount(100000) )
        local maxCount = 0
        for i,v in ipairs(g_tabSrc("TAB_Vip")) do
            if v.VIPType == 100001 then
                if v.param <= g_player.vipLv then
                    maxCount = v.u_Configure[1]
                end
            end

        end
        self.Text_last_num:setString(maxCount - TopCompetitionCache.buyCount)

        return maxCount - TopCompetitionCache.buyCount
    else
        dump(TopCompetitionCache._count)
        self.Text_num_2:setString(TopCompetitionCache._count .. "/" .. g_getVipCount(100010) )
        local maxCount = 0
        for i,v in ipairs(g_tabSrc("TAB_Vip")) do
            if v.VIPType == 100011 then
                if maxCount < v.u_Configure[1] then
                    maxCount = v.u_Configure[1]
                end
            end

        end
        self.Text_last_num_2:setString(maxCount - TopCompetitionCache._buyCount)

        return maxCount - TopCompetitionCache._buyCount
    end
end

--规则说明
function UISupremeFight:gameRule( ... )
    -- body
    if self.selectPage == 1 then

        g_openDlgWithName("UIRule",DlgManager._tips,{80})
    else
        g_openDlgWithName("UIRule",DlgManager._tips,{82})


    end
end
--赛程
function UISupremeFight:gameRace( ... )
    -- body
    -- g_openDlgWithName("UISupremeReward")
end
--赛季传奇
function UISupremeFight:gameSeason( ... )
    -- body
    if self.selectPage == 1 then
        local reader = topcompetition_pb.MSG_TOPCOMPETITION_RANK_REQ()
        reader.zoneid = TopCompetitionCache.curzoneid
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANK_REQ,reader)
    else
        g_openDlgWithName("UISupremePeakTop")
    end
    
end

function UISupremeFight:onkeyfight()
    dump('扫荡')
    if TopCompetitionCache.currank < g_tab("TAB_GlobleValue", 10258, 'Value') then
        return g_showTipsById(3115)
    end
     if self.prestatus == 1 then
        return g_openTips(self.notice_str)
    end
    if g_server_time >= g_getAppointTimestamp(00, 30, 23) then
        return g_showTipsById(3081)
    end
    if TopCompetitionCache._count > 0 then
        if TopCompetitionCache._count >= 2 then
            g_openDlgWithName('UISupremeFightNum')
        else
            local reader = topcompetition_pb.MSG_TOPCOMPETITION_AUTOCHALLENGE_REQ()
            reader.num = 1
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_REQ, reader)
        end
    else
        if tonumber(self.Text_last_num_2:getString()) > 0 then
            local cost_ = g_tab("TAB_PurchaseTimes", 19, "u_Price")
            return g_openDlgWithName("UIChaosTips", nil, {
                cost = cost_,
                maxNum = self:setCount(),
                lastNum = self:setCount(),
                hasbuyNum = TopCompetitionCache._buyCount,
                callBack = function(buycount)
                    local cost = g_tab("TAB_PurchaseTimes", 19, "u_Price")
                    if ItemCache.getItemCount(8002) < cost[buycount] * buycount then
                        return g_showItemNotEnough(8002)
                    end
                    dump(buycount)
                    local fightNum = buycount
                    while tonumber(buycount) - 1 >= 0 do
                        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
                        buycount = buycount - 1
                    end
                    local reader = topcompetition_pb.MSG_TOPCOMPETITION_AUTOCHALLENGE_REQ()
                    reader.num = fightNum
                    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_REQ, reader)
                end, 
                from = 'UISupremeFight'
            })
            -- return g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2032), 8002, self:addPrice(), 1), function()
            --     if ItemCache.getItemCount(8002) < self:addPrice() then
            --         g_showItemNotEnough(8002)
            --     else
            --         NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
            --         local reader = topcompetition_pb.MSG_TOPCOMPETITION_AUTOCHALLENGE_REQ()
            --         reader.num = 1
            --         NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_REQ, reader)
            --     end
            -- end, nil, 1)
        else
            return g_showTipsById(2168)
        end
    end
end

function UISupremeFight:showAchiv()
    g_openDlgWithName('UISupremeReward')
end
-- 奖励预览
function UISupremeFight:openGift( ... )
    -- body

    if self.selectPage == 1 then
        g_openDlgWithName("UISupremeRewardList")
    else
        g_openDlgWithName('UISupremeFinalReward', nil, {top = 1})
    end
end
--商店
function UISupremeFight:openShop( ... )
    -- body
    -- local jump, open = g_checkCanJump(60)
    -- if jump then
    --     g_openDlgWithName("UIShopCentre",DlgManager._ui, {3,5})
    -- end
    -- self:showReddot()
    PushManager.push()
    g_openDlgWithName("UIServerShop",nil,{shopId = 8})

end
--挑战记录
function UISupremeFight:challengeLog( ... )

    if self.selectPage == 1 then
        self:remReddot(self.Button_challenge)
        g_openDlgWithName("UISupremeVideo")
        
        if TopCompetitionCache.challengeRedPot() then
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_REDPOT_REQ)
        end

    else
        g_openDlgWithName("UISupremeVideos")

    end
    -- body
    -- g_openDlgWithName("UISupremeVideo")
end

function UISupremeFight:initLine()
    g_setDefaultLinetype(19)
end

function UISupremeFight:setPeakLine()
    local needset = true
    for i,v in ipairs(g_player.lineups[20][1].heroid) do
        if v > 0 then
            needset = false
            break
        end
    end
    if needset then
        local lineup = g_player.lineups[19][1]
        local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
        readerline.lineuptype = 20
        readerline.index = 0
        readerline.formationid = lineup.formationid
        readerline.weaponid = lineup.weaponid
        readerline.heartenid = lineup.heartenid
        readerline.relieferid = lineup.relieferid
        for i,v in ipairs(lineup.heroid) do
            readerline.heroid:append(v)
        end
         for i,v in ipairs(lineup.cards) do
            readerline.cards:append(v)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
    end

end

--布阵
function UISupremeFight:openLine( ... )

    
    if self.selectPage == 1 then
        g_openDlgWithName("UILine",DlgManager._ui,{
            _type = 0,
            line_type = 19,
            uifrom = 'UISupremeFight',
            page = self.selectPage,
            uifromZOrder = DlgManager._ui,
        })
        self:close()
    else
        g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = 0,
            line_type = 21,
            uifrom = 'UISupremeFight',
            page = self.selectPage,
            uifromZOrder = DlgManager._ui
        })
    
    end
   
end

-- 个人战绩
function UISupremeFight:person( ... )
    -- body
    if self.selectPage == 1 then
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_HISTORY_REQ)
    else

    end
end
-- 段位说名
function UISupremeFight:levelDes( ... )
    -- body
    g_openDlgWithName("UIRule",DlgManager._tips,{81})
    -- g_openDlgWithName("UISupremeLevelDes")
end
-- 购买界面
function UISupremeFight:addNum( ... )
    -- dump(g_getVipCount(100001))
    -- dump(TopCompetitionCache.count)
    -- dump(TopCompetitionCache.canBuyCount)
    -- dump(g_player.vipLv)
    if self.selectPage == 1 then
        if self:setCount() <= 0 then
             g_openTips(g_getStrById(2168))
            return
        end
   
        if g_getVipCount(100001) <= TopCompetitionCache.buyCount then 
            g_openTips(string.format(g_getStrById(1685),g_checkShowSvip(self:showShopVip())))
            return
        end

        local cost_ = g_tab("TAB_PurchaseTimes", 18, "u_Price")
        g_openDlgWithName("UIChaosTips", nil, {
            cost = cost_,
            maxNum = self:setCount(),
            lastNum = self:setCount(),
            hasbuyNum = TopCompetitionCache.buyCount,
            callBack = function(buycount)
                local cost = g_tab("TAB_PurchaseTimes", 18, "u_Price")
                if ItemCache.getItemCount(8002) < cost[buycount] * buycount then
                    g_showItemNotEnough(8002)
                    return
                end
                dump(buycount)
                while tonumber(buycount) - 1 >= 0 do
                    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_BUY_REQ)
                    buycount = buycount - 1
                end
            end,
            from = 'UISupremeFight'
        })
        -- g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(543), 8002,self:addPrice(), 1) , function( ... )
        --     if ItemCache.getItemCount(8002) < self:addPrice() then
        --         g_showItemNotEnough(8002)
        --     return
        --     end
        --         NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_BUY_REQ)
        --     end, nil, 1)
    else
        if self.prestatus == 1 then
            return g_openTips(self.notice_str)
        end

        if TopCompetitionCache._count >= g_getVipCount(100010) then
            return g_showTipsById(1739)
        end

        if self:setCount() <= 0 then
             g_openTips(g_getStrById(2168))
            return
        end
        if TopCompetitionCache.rank < g_tab("TAB_GlobleValue", 10258, 'Value') then
            return g_showTipsById(3115)
        end
   
        if g_getVipCount(100011) <= TopCompetitionCache._buyCount then 
            g_openTips(string.format(g_getStrById(1685),g_checkShowSvip(self:showShopVip())))
            return
        end

        local cost_ = g_tab("TAB_PurchaseTimes", 19, "u_Price")
        g_openDlgWithName("UIChaosTips", nil, {
            cost = cost_,
            maxNum = self:setCount(),
            lastNum = self:setCount(),
            hasbuyNum = TopCompetitionCache._buyCount,

            callBack = function(buycount)
                local cost = g_tab("TAB_PurchaseTimes", 19, "u_Price")
                if ItemCache.getItemCount(8002) < cost[buycount] * buycount then
                    g_showItemNotEnough(8002)
                    return
                end
                dump(buycount)
                while tonumber(buycount) - 1 >= 0 do
                    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
                    buycount = buycount - 1
                end
            end,
            from = 'UISupremeFight'
        })
        
        -- g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(543), 8002,self:addPrice(), 1) , function( ... )
        --     if ItemCache.getItemCount(8002) < self:addPrice() then
        --         g_showItemNotEnough(8002)
        --     return
        --     end
        --         NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYBUY_REQ)
        --     end, nil, 1)
    end
    -- body
end

function UISupremeFight:showShopVip()
    if self.selectPage == 1 then
        local curCount = g_getVipCount(100001)
        local needVipLv = 0
        for i,v in ipairs(g_tabSrc("TAB_Vip")) do
            if v.VIPType == 100001 and v.u_Configure[1] > curCount  then
                needVipLv = v.param
                break
            end
        end

        return needVipLv
    else
        local curCount = g_getVipCount(100011)
        local needVipLv = 0
        for i,v in ipairs(g_tabSrc("TAB_Vip")) do
            if v.VIPType == 100011 and v.u_Configure[1] > curCount  then
                needVipLv = v.param
                break
            end
        end

        return needVipLv
    end

end



function UISupremeFight:fight( ... )
    -- dump(next(TopCompetitionCache.rival))
    -- TopCompetitionCache.rival = {}

    -- if g_getVipCount(100001) <= TopCompetitionCache.buyCount then 
    --         g_openTips(string.format(g_getStrById(1685),self:showShopVip()))
    --         return
    --     end

    local time = g_FormatUnixTime2Date(g_server_time)
    dump(time)
    local minute = time.hour * 3600 + time.minute * 60 + time.second
    dump(minute)
    dump(24 * 3600 - 30 * 60)
    if minute > 24 * 3600 - 30 * 60 then
        g_openTips(g_getStrById(3030))
        return
    end

    if TopCompetitionCache.count <= 0 then
        if self:setCount() <= 0 and GameUserDefault.getString('is_fight_'..g_player.id) ~= "true" and GameUserDefault.getString('is_fight_'..g_player.id) ~= "" then
            g_openTips(g_getStrById(2168))
            return
        end
        if g_getVipCount(100001) <= TopCompetitionCache.buyCount and GameUserDefault.getString('is_fight_'..g_player.id) ~= "true" and GameUserDefault.getString('is_fight_'..g_player.id) ~= "" then 
            g_openTips(string.format(g_getStrById(1685),g_checkShowSvip(self:showShopVip())))
        else
            if GameUserDefault.getString('is_fight_'..g_player.id) ~= "true" and GameUserDefault.getString('is_fight_'..g_player.id) ~= ""  then
                local cost_ = g_tab("TAB_PurchaseTimes", 19, "u_Price")
                g_openDlgWithName("UIChaosTips", nil, {
                    cost = cost_,
                    maxNum = self:setCount(),
                    lastNum = self:setCount(),
                    hasbuyNum = TopCompetitionCache.buyCount,
                    callBack = function(buycount)
                        local cost = g_tab("TAB_PurchaseTimes", 19, "u_Price")
                        if ItemCache.getItemCount(8002) < cost[buycount] * buycount then
                            g_showItemNotEnough(8002)
                            return
                        end
                        dump(buycount)
                        while tonumber(buycount) >= 1 do
                            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_BUY_REQ)
                            buycount = buycount - 1
                        end
                        self:Tomatching()
                    end,
                    from = 'UISupremeFight'
                })
                
                
                --     g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3028), 8002,self:addPrice(),1) , function( ... )
                --     if ItemCache.getItemCount(8002) < self:addPrice() then
                --         g_showItemNotEnough(8002)
                --         return
                --     end
                --     NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_BUY_REQ)
                --     self:Tomatching()
                -- end, nil, 1)
            else
                    self:Tomatching()
            end
        end
        return
    end
    self:Tomatching()
   
    
    -- body
end

function UISupremeFight:Tomatching()
     if FightCache.battleData[GameConst.FIGHT_TYPE_13001] then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_13001) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_13001,line_type = 19,uifrom = "UISupremeFight",uifromZOrder = DlgManager._ui,})
        self:close()
        return
    end 
    if next(TopCompetitionCache.rival) then
        g_openDlgWithName("UISupremeFightNow",DlgManager._ui,{isHavaPlayer = true})
    else
        g_openDlgWithName("UISupremeFightNow",DlgManager._ui)
    end

end


function UISupremeFight:getRawerd( ... )
    -- body
    if self.selectPage == 1 then

        local reader = topcompetition_pb.MSG_TOPCOMPETITION_GETSCOREREWARD_REQ()
        reader.rank = self.getward.id
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETSCOREREWARD_REQ,reader)

    else

    end

end
function UISupremeFight:openRule()

    
end
function UISupremeFight:closeUI()
    -- body
    self:close()
end

function UISupremeFight:update( ... )
    local time = g_FormatUnixTime2Date(g_server_time)
    local minute = time.hour * 3600 + time.minute * 60
    if minute > 24 * 3600 - 30 * 60 then
        self:addSingleReddot(self.Button_fight, -20, -20,TopCompetitionCache.changeRed)
        -- self:remReddot(self.Button_get)
    end
    if self.selectPage == 2 then
        -- local dayTime = g_FormatUnixTime2Date(g_server_time)
        -- local hasOpen = (TopCompetitionCache.openday - 1) * 24 * 60 * 60 + dayTime.hour * 3600 + dayTime.minute * 60 + dayTime.second --段位赛已经经过的时间
        -- local actstart= g_server_time -  hasOpen --段位赛开启的时间

        -- self.Text_time_2:setString(string.format(g_getStrById(2924),19 - g_FormatUnixTime2Date(actstart).day))
        if not self.copy_text_time2 then
            self.copy_text_time2 = g_createRichLabelByCopy(self.Text_time_2, '', OUTLINE_FLAG)
        end
        if TopCompetitionCache.openday < g_tab('TAB_StageSeason', 3, 'StartTime') then
            self.prestatus = 1
            local time = (g_getAppointTimestamp(59, 59, 23) - g_server_time) + g_server_time + (g_tab('TAB_StageSeason', 3, 'StartTime') - TopCompetitionCache.openday -  1) * 24 * 3600 + g_init_zone_time
            if time - g_server_time < 24 * 3600 then
                self.notice_str = string.format(g_getStrById(1045), g_getTimeLoadString(time , 1, true))
                self.copy_text_time2:setString(string.format(g_getStrById(3116), g_getTimeLoadString(time , 1, true)))
            else
                self.notice_str = string.format(g_getStrById(1045), g_getTimeLoadString(time , nil, true))
                self.copy_text_time2:setString(string.format(g_getStrById(3116), g_getTimeLoadString(time , nil, true)))
            end
        elseif TopCompetitionCache.openday <= g_tab('TAB_StageSeason', 3, 'FinishTime') then
            self.prestatus = 2
            local time = (g_getAppointTimestamp(59, 59, 23) - g_server_time) + g_server_time + (g_tab('TAB_StageSeason', 3, 'FinishTime') - TopCompetitionCache.openday) * 24 * 3600 + g_init_zone_time
            if time - g_server_time < 24 * 3600 then
                self.notice_str = g_getStrById(823) .. g_getTimeLoadString(time , 1, true)
                self.copy_text_time2:setString(string.format(g_getStrById(3114) , g_getTimeLoadString(time , 1, true)))
            else
                self.notice_str= g_getStrById(823) .. g_getTimeLoadString(time , nil, true)
                self.copy_text_time2:setString(string.format(g_getStrById(3114) , g_getTimeLoadString(time , nil, true)))
            end
        end
        if TopCompetitionCache.openday > g_tab('TAB_StageSeason', 3, 'FinishTime')  then
            self.selectPage = 1
            self:updateBtnsState()
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANKLIST_REQ)
            g_openDlgWithName('UISupremeFinal', DlgManager._ui)
        end
    end
   
    if g_getrival_ref_time and g_server_time <  g_getrival_ref_time then
        g_gray(self.nodes.Button_refresh)
        self.nodes.Text_refresh:setString(g_getTimeLoadString(g_getrival_ref_time - g_init_zone_time , 1, true))
    elseif g_getrival_ref_time then
        g_getrival_ref_time = nil
        g_disGray(self.nodes.Button_refresh)
        self.nodes.Text_refresh:setString(g_getStrById(301))
    end
    -- dump(123456789)

    -- body
end
function UISupremeFight:onMessage(msgId,reader)
    -- body
    if reader.returncode == 0 then
        if msgId == msg_pb.MSGID_TOPCOMPETITION_MATCHING_RESP then
            
                -- g_openDlgWithName("UISupremeFightNow",DlgManager._ui)
                -- g_award(reader)
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GETSCOREREWARD_RESP then
            printLog(reader)
            dump("刷新")
            g_award(reader)
            self:drawNormalUI()
            -- self:reawrd()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_HISTORY_RESP then
            g_openDlgWithName("UISupremeFightLevel")
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_RANK_RESP then
            -- printLog(reader)
            g_openDlgWithName("UISupremeFightRace",DlgManager._ui)
        elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_UPDATE_RESP then
            self:setCount()

        -- elseif msgId == msg_pb.MSGID_TOPCOMPETITION_CHALLENGE_RESP then
        --     self.PlayFight = false
        --     if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_13001) then
        --         return
        --     end
        --     for i,v in ipairs(self.UIall) do
        --         g_closeDlgWithName(v)
        --     end
            
        --     local battleData = UILine:getBattleData(reader)
        --         FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_13001, "", g_player.name, TopCompetitionCache.rival.actor.name, reader.award, {})
        --         FightCache.setBattleData(battleData,1,1)
        --         g_openDlgWithNameMore("UILine",DlgManager._ui,{
        --             _type = GameConst.FIGHT_TYPE_13001,
        --             line_type = 19,
        --             uifrom = 'UISupremeFight',
        --             uifromZOrder = DlgManager._ui,
        --             uifromZedOrder = 9999,
        --             rightname = TopCompetitionCache.rival.actor.name,
        --             award = reader.award,
        --             battleData = battleData
        --         })
        --         TopCompetitionCache.rival = {}
                -- self:close()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_REDPOT_RESP then
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_WARRECORD_RESP then
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_THUMBS_RESP then
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_RESP then
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_ACHREWARD_RESP then
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_BUY_RESP then
            -- dump(123456789)
            self:setCount()
            self:updateRedpoint()
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_RESP then
            if self.selectPage == 2 then
                self.Panel_normal:hide()
                self.Panel_champion:show()
                self:drawChampionUI()
                self:updateBtnsState()
                self:updateRedpoint()
            end
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_RANKLIST_RESP then
            -- g_openDlgWithName("UISupremeRank")
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_RESP then
            self:drawChampionUI()
            if g_manager:findMore('UILine', GameConst.FIGHT_TYPE_13002) then
                return
            end
            local battleData = UILine:getBattleData(reader)
            local otherdatas = {}
            otherdatas.changeRivaldata = self.changeRivaldata
            FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_13002, "", g_player.name, self.changeRivaldata.actor.name, reader.award, otherdatas)
            FightCache.setBattleData(battleData,1,1)
            g_openDlgWithNameMore("UILine",DlgManager._ui,{
                _type = GameConst.FIGHT_TYPE_13002,
                line_type = 1,
                uifrom = 'UISupremeFight',
                uifromZOrder = DlgManager._ui,
                uifromZedOrder = 9999,
                uifromParams = {selectPage = self.selectPage},
                rightname = self.changeRivaldata.actor.name,
                changeRivaldata = self.changeRivaldata,
                award = reader.award,
                battleData = battleData
            })
        elseif msgId == msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_RESP then
            g_award(reader)
        end
    end
end
return UISupremeFight