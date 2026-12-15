local UISupremeFightWin = class("UISupremeFightWin",UIBase)

function UISupremeFightWin:onInit( ... )
    self.csbPath = "res/ccs/UISupremeFightWin.csb"
    self:createNode()

    self.fight_type = self._args.fight_type
    self.moreUIType = self._args.fight_type
    self.battleData = self._args.battleData

    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showFightData))

    self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
    self.Panel_up = g_seekWidgetByName(self._root,"Panel_up")
    self.Image_icon_one = g_seekWidgetByName(self.Panel_one,"Image_icon")
    self.Text_level_one = g_seekWidgetByName(self.Panel_one,"Text_level")

    self.Text_exp_num_one = g_seekWidgetByName(self.Panel_up,"Text_exp_num")
    self.Image_up_1_one = g_seekWidgetByName(self.Panel_up,"Image_up_1")
    self.Text_up_1_one = g_seekWidgetByName(self.Panel_up,"Text_up_1")
    self.Text_fen_one = g_seekWidgetByName(self.Panel_up,"Text_fen")
    self.Image_up_2_one = g_seekWidgetByName(self.Panel_up,"Image_up_2")
    self.Text_up_2_one = g_seekWidgetByName(self.Panel_up,"Text_up_2")

    self.Panel_two = g_seekWidgetByName(self._root,"Panel_two")
    self.Image_icon_1_two = g_seekWidgetByName(self.Panel_two,"Image_icon_1")
    self.Image_icon_two = g_seekWidgetByName(self.Panel_two,"Image_icon")
    self.Text_level_two = g_seekWidgetByName(self.Panel_two,"Text_level")
    self.Text_level_1_two = g_seekWidgetByName(self.Panel_two,"Text_level_1")
    self.Text_exp_num_two = g_seekWidgetByName(self.Panel_up,"Text_exp_num")
    self.Image_up_1_two = g_seekWidgetByName(self.Panel_up,"Image_up_1")
    self.Text_up_1_two = g_seekWidgetByName(self.Panel_up,"Text_up_1")
    self.Text_fen_two = g_seekWidgetByName(self.Panel_up,"Text_fen")
    self.Image_up_2_two = g_seekWidgetByName(self.Panel_up,"Image_up_2")
    self.Text_up_2_two = g_seekWidgetByName(self.Panel_up,"Text_up_2")

    self.Panel_round = g_seekWidgetByName(self._root,"Panel_round")
    self.rounds = {}
    for i=1,3 do
        local round = g_seekWidgetByName(self._root,"Image_round_"..i)
        round.Image_lose = g_seekWidgetByName(round,"Image_lose")
        round.Image_win = g_seekWidgetByName(round,"Image_win")
        round.Text_lose = g_seekWidgetByName(round,"Text_lose")
        round.Text_win = g_seekWidgetByName(round,"Text_win")
        table.insert( self.rounds, round )
    end

    self.Panel_exp = g_seekWidgetByName(self._root,"Panel_exp")
    self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
    self.LoadingBar_exp_1 = g_seekWidgetByName(self._root,"LoadingBar_exp_1")
    self.Text_exp_num = g_seekWidgetByName(self._root,"Text_exp_num")
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    self.Panel_bubian = g_seekWidgetByName(self._root,"Panel_bubian"):hide()
    local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
	if self.battleData.returncode == 1 then
        effect.effect:setAnimation(0,"animation_2",false)
        AudioUtils.playEffect("win") 
    else
        effect.effect:setAnimation(0,"animation_3",false)
        AudioUtils.playEffect("lose")    
    end

    GameUserDefault.setString('is_fight_'..g_player.id, 'false')

    self.award = {}
    -- dump(self._args.award)
    if self._args.award then
        for i,v in ipairs(self._args.award) do
            local data = {}
            data.award_type = v.award_type
            data.id = v.id
            data.configid = v.configid
            data.count = v.count
            table.insert(self.award,data)
        end
    end

    --  self.isupRank = false
    --  if GameUserDefault.getString('is_uprank_'..g_player.id) ~= "" and GameUserDefault.getString('is_uprank_'..g_player.id) == "true" then
    --     self.isupRank = true
    --     GameUserDefault.setString('is_uprank_'..g_player.id, 'true')
    -- end

    -- local time = g_tab("TAB_GlobleValue",10001,"Value")
    -- self.endtime = time + g_now_time()
    -- local delay = cc.DelayTime:create(time)
    -- local cal = cc.CallFunc:create(function ( ... )
    --     if not g_manager:find("UIWeakGuide") then
    --         self:closeUI()
    --     end
        
    -- end)
    -- self:runAction(cc.Sequence:create(delay,cal))
  
    self.result = TopCompetitionCache.resultTime
    self.winCount = 0
    self:setArenaIcon()
    self:drawList()
end

function UISupremeFightWin:setArenaIcon( ... )
    -- body
end



function UISupremeFightWin:drawList( ... )
    local rewardData = self.award
    local layout = nil
    local num = 4
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.ListView_reward:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
    
        
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData,nogetway = true})
            g_showItemTips(cell,{configid = v.configid,nogetway = true})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_goods:getContentSize().height)
                self.ListView_reward:addChild(layout)
            end
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItem(self,self.ListView_reward,4,self.award,self.Panel_goods,handler(self,self.updateItem),#self.award)
    end

    if #rewardData >4 and #rewardData <= 8 then
        self:delayFunc(function (  )
            self.ListView_reward:scrollToBottom(0.3,false)
        end,1)
    elseif #rewardData > 8 then
        self:delayFunc(function (  )
            self.ListView_reward:scrollToBottom(0.3,false)
        end,1)
    end

    self:winState()
end

function UISupremeFightWin:winState()
    dump(TopCompetitionCache.resultTime)
    dump(TopCompetitionCache.currankNow,"currankNow")
    dump(TopCompetitionCache.oldrank,"oldrank")
    dump(TopCompetitionCache.rankscore,"rankscore")
    dump(TopCompetitionCache.oldrankscore,"oldrankscore")
    self.isupRank = false
     if GameUserDefault.getString('is_uprank_'..g_player.id) ~= "" and GameUserDefault.getString('is_uprank_'..g_player.id) == "true" then
        self.isupRank = true
        GameUserDefault.setString('is_uprank_'..g_player.id, 'true')
    end
    self.datas = g_tabSrc("TAB_Stage")

    -- dump( self.datas[TopCompetitionCache.currankNow].StageExp)
    -- 常规赛
    local totalProgress = self.datas[TopCompetitionCache.currankNow].StageExp + self.datas[TopCompetitionCache.currankNow].CushionExp
    if  not self.isupRank then
        dump("常规赛")
        self.Panel_two:hide()
        self.Panel_round:hide()
        self.Panel_exp:show()
        self.Panel_one:show()
        self.Panel_up:show()
        self.Panel_bubian:hide()
        if TopCompetitionCache.rankscore >= 0 then

            if TopCompetitionCache.currankNow == #self.datas then
                self.LoadingBar_exp:setPercent( 10 + (TopCompetitionCache.rankscore / self.datas[TopCompetitionCache.currankNow].StageExp) * 90)
                self.LoadingBar_exp_1:setPercent(10)
                self.Text_exp_num:setString(TopCompetitionCache.rankscore)

            else
                self.LoadingBar_exp:setPercent((TopCompetitionCache.rankscore + self.datas[TopCompetitionCache.currankNow].CushionExp) * 100 / totalProgress)
                self.LoadingBar_exp_1:setPercent(self.datas[TopCompetitionCache.currankNow].CushionExp * 100 / totalProgress)
                self.Text_exp_num:setString(TopCompetitionCache.rankscore.."/"..self.datas[TopCompetitionCache.currankNow].StageExp)
            end
        else
            if TopCompetitionCache.rankscore + self.datas[TopCompetitionCache.currankNow].CushionExp > 0 then
                if TopCompetitionCache.currankNow == #self.datas then
                    self.LoadingBar_exp_1:setPercent((self.datas[TopCompetitionCache.currankNow].CushionExp + TopCompetitionCache.rankscore)  * 10 / self.datas[TopCompetitionCache.currankNow].CushionExp )
                    self.Text_exp_num:setString(self.datas[TopCompetitionCache.currankNow].CushionExp + TopCompetitionCache.rankscore)
                else
                    self.LoadingBar_exp_1:setPercent((self.datas[TopCompetitionCache.currankNow].CushionExp + TopCompetitionCache.rankscore) * 100 / totalProgress)
                    self.Text_exp_num:setString(self.datas[TopCompetitionCache.currankNow].CushionExp + TopCompetitionCache.rankscore)
                end
            else
                self.LoadingBar_exp_1:setPercent(0)
                self.Text_exp_num:setString(0 .."/"..self.datas[TopCompetitionCache.currankNow].StageExp )
            end
            self.LoadingBar_exp:setPercent(0)
            
        end
        g_loadTextureByCode(self.Image_icon_one,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.currankNow].StageIcon..".png",self)
        self:updateText()
        -- 判断是否胜利
        if self.battleData.returncode == 1 then

        else
            self.Image_up_1_one:loadTexture("common_210.png",1)
            self.Image_up_2_one:loadTexture("common_210.png",1)
        end


    -- 升段赛
    -- 升段赛小局胜利但未升段或失败
    elseif self:getWinCount() < self.datas[TopCompetitionCache.oldrank].WinNum  then
        dump("升段赛")
        self.Panel_two:hide()
        self.Panel_exp:hide()
        self.Panel_round:show()
        self.Panel_one:show()
        -- self:upRank()
        self:winTime()
        g_loadTextureByCode(self.Image_icon_one,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.currankNow].StageIcon..".png",self)
        self.Text_level_one:setString(self.datas[TopCompetitionCache.currankNow].s_StageName)

        -- if self.battleData.returncode == 1 then
           
        -- else
        --     self.Panel_bubian:hide()
        --     self.Panel_up:show()
        --     self:updateText()
        --     self.Image_up_1_two:loadTexture("common_210.png",1)
        --     self.Image_up_2_two:loadTexture("common_210.png",1)
        -- end
        

        if TopCompetitionCache.resultTime and  #TopCompetitionCache.resultTime == self.datas[TopCompetitionCache.oldrank].StageNum and  self.battleData.returncode ~= 1 then
            self.Panel_bubian:hide()
            self.Panel_up:show()
            self:updateText()
            self.Image_up_1_two:loadTexture("common_210.png",1)
            self.Image_up_2_two:loadTexture("common_210.png",1)
        else
             self.Panel_bubian:show()
            self.Panel_up:hide()
            local Text_exp_num = g_seekWidgetByName(self.Panel_bubian,"Text_exp_num")
            Text_exp_num:setString(TopCompetitionCache.rankscore)
            local Text_fen = g_seekWidgetByName(self.Panel_bubian,"Text_fen")
            Text_fen:setString(TopCompetitionCache.elitescore)
        end

    -- 升段赛
    -- 升段成功
    elseif  self:getWinCount() >= self.datas[TopCompetitionCache.oldrank].WinNum then
        dump("升段成功")
        self.isupRank = false
        self.Panel_one:hide()
        self.Panel_exp:hide()
        self.Panel_up:show()
        self.Panel_round:show()
        self.Panel_two:show()
        self.Panel_bubian:hide()
        if TopCompetitionCache.currankNow > TopCompetitionCache.oldrank then
            g_loadTextureByCode(self.Image_icon_two,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.oldrank].StageIcon..".png",self)
            g_loadTextureByCode(self.Image_icon_1_two,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.currankNow].StageIcon..".png",self)
            self.Text_level_two:setString(self.datas[TopCompetitionCache.oldrank].s_StageName)
            self.Text_level_1_two:setString(self.datas[TopCompetitionCache.currankNow].s_StageName)
        else
            g_loadTextureByCode(self.Image_icon_one,"res/icon/UISupremeFight/supremefight_".. self.datas[TopCompetitionCache.currankNow].StageIcon..".png",self)
            self.Text_level_one:setString(self.datas[TopCompetitionCache.currankNow].s_StageName)
        end
        
        -- self.Text_exp_num_two:setString(TopCompetitionCache.rankscore)
        -- self.Text_up_1_two:setString(TopCompetitionCache.rankscore - TopCompetitionCache.oldrankscore)
        -- self.Text_fen_two:setString(TopCompetitionCache.elitescore)
        -- self.Text_up_2_two:setString(TopCompetitionCache.elitescore - TopCompetitionCache.oldelitescore)
        self:winTime()
        -- self:upRank()
        if self.battleData.returncode == 1 then
            --  self.Panel_bubian:show()
            -- self.Panel_up:hide()
            -- local Text_exp_num = g_seekWidgetByName(self.Panel_bubian,"Text_exp_num")
            -- Text_exp_num:setString(TopCompetitionCache.rankscore)
            -- local Text_fen = g_seekWidgetByName(self.Panel_bubian,"Text_fen")
            -- Text_fen:setString(TopCompetitionCache.elitescore)
            self:updateText()
        else
            self.Image_up_1_two:loadTexture("common_210.png",1)
            self.Image_up_2_two:loadTexture("common_210.png",1)
        end
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_INFO_REQ)
end

function UISupremeFightWin:getWinCount()
    local winCount = 0
    dump(TopCompetitionCache.resultTime)

    if TopCompetitionCache.resultTime then 
        for i,v in ipairs(TopCompetitionCache.resultTime) do
            if v == 1 then
                winCount = winCount + 1
            end
        end
    end
    return winCount
end


function UISupremeFightWin:updateText()
    dump(TopCompetitionCache.rankscore,"rankscore")
    dump(TopCompetitionCache.oldrankscore,"oldrankscore")
    self.Text_level_one:setString(self.datas[TopCompetitionCache.currankNow].s_StageName)
    self.Text_exp_num_one:setString(TopCompetitionCache.rankscore)
    if TopCompetitionCache.currankNow == TopCompetitionCache.oldrank then
        self.Text_up_1_one:setString((TopCompetitionCache.rankscore - TopCompetitionCache.oldrankscore))
    elseif TopCompetitionCache.currankNow > TopCompetitionCache.oldrank then
         self.Text_up_1_one:setString((TopCompetitionCache.rankscore - 0))
    elseif TopCompetitionCache.currankNow < TopCompetitionCache.oldrank then
        self.Text_up_1_one:setString( -self.datas[TopCompetitionCache.currankNow].StageExp + TopCompetitionCache.rankscore)
    end
    self.Text_fen_one:setString(TopCompetitionCache.elitescore)
    self.Text_up_2_one:setString(TopCompetitionCache.elitescore - TopCompetitionCache.oldelitescore)

end

function UISupremeFightWin:upRank()
    self.Text_level_two:setString(self.datas[TopCompetitionCache.oldrank].s_StageName)
    self.Text_level_1_two:setString(self.datas[TopCompetitionCache.currankNow].s_StageName)
    self.Text_exp_num_one:setString(TopCompetitionCache.rankscore)
    self.Text_up_1_one:setString(TopCompetitionCache.rankscore)
    self.Text_fen_one:setString(TopCompetitionCache.elitescore)
    self.Text_up_2_one:setString(TopCompetitionCache.elitescore)


end

function UISupremeFightWin:winTime()
    -- dump(#TopCompetitionCache.resultTime)
    if self.datas[TopCompetitionCache.oldrank].StageNum ~= 1 then
        for i,v in ipairs(self.rounds) do
            v.Image_win:hide()
            v.Image_lose:hide()
            if TopCompetitionCache.resultTime[i] == 1 then
                v.Image_lose:hide()
                v.Image_win:show()
            elseif TopCompetitionCache.resultTime[i] == 0 then
                v.Image_win:hide() 
                v.Image_lose:show()
            end
        end
    else
        for i,v in ipairs(self.rounds) do    
            if i == 2 then
                if self.battleData.returncode == 1  then
                    v.Image_lose:hide()
                    v.Image_win:show()
                else
                    v.Image_win:hide()
                    v.Image_lose:show()
                end
            else
                v:hide()
            end
        end
    end
end

function UISupremeFightWin:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
    else
        g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    end
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    Panel_item:addChild(nitem)
end



function UISupremeFightWin:showFightData()
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self.battleData.notes,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
end


function UISupremeFightWin:update()
    -- local leveTime = math.floor(self.endtime - g_now_time())
    -- if leveTime <= 0 then
    --     self.Text_close_time:hide()
    --     leveTime = 1
    -- end
    -- local str = string.format(g_getStrById(178),leveTime)
    -- self.Text_close_time:setString(str)
    -- if GameUserDefault.getString('supfight_now_'..g_player.id) == 'true' then
    --     GameUserDefault.setString('supfight_now_'..g_player.id,'false') 
    -- end
    
end

function UISupremeFightWin:onExit()
    -- GameUserDefault.setString('supfight_now_'..g_player.id,'false') 
end

function UISupremeFightWin:onMessage(msgId,reader)
    if reader.returncode == 0 then
        if msgId == msg_pb.MSGID_TOPCOMPETITION_INFO_RESP then
            dump(123456)
            if g_manager:find("UISupremeFight") then
                g_manager:find("UISupremeFight"):upDateList()
            end
            
        end
    end


end

-- function UISupremeFightWin:

return UISupremeFightWin