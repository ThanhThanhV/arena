local UIStory = class("UIStory",UIBase)

function UIStory:onInit()
    self.csbPath = "res/ccs/UIStory.csb"
    self:createNode()
    self.level = g_tab("TAB_Level", g_player.levelid + 1)
    g_seekWidgetByName(self.nodes.Image_island, 'Text_level'):setString(string.format(g_getStrById(238), self.level.ChapterId))
    g_seekWidgetByName(self.nodes.Image_island, 'Text_level_name'):setString(self.level.s_StageName)
    g_seekWidgetByName(self.nodes.Panel_center, 'Text_level'):setString(self.level.ChapterId..'-'..(g_player.levelid + 1))
    g_seekWidgetByName(self.nodes.Panel_center, 'Text_level_name'):setString(self.level.s_Name)
    self.chapters = {}
    self.levels = g_tabSrc('TAB_Level')
    self.vipHookTimeData = {}
    for i,v in ipairs(self.levels) do
        if v.id > 0 then
            if v.ChapterId ~= self.chapt then
                self.chapt = v.ChapterId
                table.insert(self.chapters, table.clone(v))
                self.chapters[#self.chapters].minchap = v.id
                if #self.chapters > 1 then
                    self.chapters[#self.chapters - 1].maxchap = v.id - 1
                end
            end
        end
    end
    self.chapters[#self.chapters].maxchap = self.levels[#self.levels].id
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == 30000 then
            table.insert( self.vipHookTimeData,v )
        end
    end
    dump(self.chapters[self.level.ChapterId])
    dump(g_player.levelid)
    self.vipHookTime = self.vipHookTimeData[g_player.vipLv+1].u_Configure[1]*60*60
    for i,v in ipairs(self.chapters) do
        if g_player.levelid > v.maxchap then
        elseif g_player.levelid > v.minchap then
            self.nodes.Text_offered_num:setString(math.ceil((g_player.levelid - v.minchap + 1) / (v.maxchap - v.minchap + 1) * 100)..'% ')
        end
    end
    self.Panel_offline_effect = g_seekWidgetByName(self._root,"Panel_offline_effect",handler(self,self.receiveBox))
    self.offline_effect = GameEffect.createEffect(self,4,8,nil,nil,false,false)
    self.offline_effect:addTo(self.Panel_offline_effect)
    self.offline_effect:setPosition(self.Panel_offline_effect:getContentSize().width/2,self.Panel_offline_effect:getContentSize().height/2)
    self:checkCanIFight()
    self:updateCatAction()
    self:drawBar()
    self:addTouchEventListenerWithType(self.nodes.Button_map, function()
        g_openDlgWithName('UIStoryCatalog')
    end)
    self.Button_challenge_next = g_seekWidgetByName(self._root,"Button_challenge_next",handler(self,self.chanllengeNext)):hide()
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.chanllengeNext))
end

function UIStory:receiveBox()
    -- print("+++++++++++++++")
    if g_tab("TAB_Source",76,"NeedPlayerLv") > g_player.lv then
        g_openTips(string.format( g_getStrById(7), g_tab("TAB_Source",76,"NeedPlayerLv")))
        return 
    end
    if socket.gettime()-g_player.boxaward_time >= 60  then
        g_openDlgWithName("UIHookReward")
    else
        if not g_manager:find("UIGuildTask") then
            g_showTipsById(241) 
        else
            g_openDlgWithName("UIHookReward")
        end
    end
end

function UIStory:chanllengeNext()
    if not g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
    else
        if g_player.lv >= g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1})
        else
            g_openTips(string.format(g_getStrById(1681), g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel")))
        end
    end
end

function UIStory:drawBar()
    local time = g_server_time - g_player.boxaward_time
    if time >=self.vipHookTime then
        time = self.vipHookTime
    end
    self.nodes.LoadingBar_offline:setPercent(100*time/self.vipHookTime)
    self.nodes.Text_offline_time:setString(g_getLeaveTimeH(time))
end

function UIStory:update()
    if g_player.boxaward_time then
        if socket.gettime()-g_player.boxaward_time == 60 then
            self:updateCatAction()
        elseif  socket.gettime()-g_player.boxaward_time == 600  then
            self:updateCatAction()
        end
    end
    self:drawBar()
end

function UIStory:updateCatAction(index)
    if index or g_manager:find("UIGuildTask") and g_learn_id == 1055  then
        self.offline_effect:setAnimation(0,"animation_3",true)
    else
        if socket.gettime()-g_player.boxaward_time <= 60 then
            self.offline_effect:setAnimation(0,"animation_1",true)
        elseif socket.gettime()-g_player.boxaward_time > 60 and  socket.gettime()-g_player.boxaward_time <= 600  then
            self.offline_effect:setAnimation(0,"animation_2",true)
        elseif socket.gettime()-g_player.boxaward_time > 600  then  
            self.offline_effect:setAnimation(0,"animation_3",true)
        end
    end
    
end

function UIStory:onMessage(msgId,reader)
   if msgId == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP then
        if reader.returncode == 0 then
            self:checkCanIFight()
        end
    end
end

function UIStory:checkCanIFight( ... )
    local OpenLevel = g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel")
    print('g_player.levelid', g_player.levelid)
    print('OpenLevel', OpenLevel)
    if not g_tab("TAB_Level",g_player.levelid + 1,"OpenLevel") then
        self.nodes.Button_challenge_lv:hide()
        self.nodes.Button_challenge:hide()
        self.nodes.Button_challenge_next:hide()
        self.nodes.Button_wait:show()
    else
        if g_player.lv < OpenLevel then
            self.nodes.Text_can_fight_lv:setString(OpenLevel)
            self.nodes.Button_challenge_lv:show()
            self.nodes.Button_challenge:hide()
            self:addTouchEventListenerWithType(self.nodes.Button_challenge_lv, function()
                g_openTips(string.format(g_getStrById(1681), OpenLevel))
            end)
            self.nodes.Button_challenge:setTouchEnabled(false)
            self.nodes.Button_challenge_next:setTouchEnabled(false)
        else
            self.nodes.Button_challenge:show()
            self.nodes.Panel_fist_effect:removeAllChildren()
            local effect = GameEffect.createEffect(self,4, 131, nil, nil, false, true)
            effect:setPosition(cc.p(self.nodes.Panel_fist_effect:getContentSize().width / 2, self.nodes.Panel_fist_effect:getContentSize().height / 2))
            effect:setAnimation(0,"animation",true)
            effect:addTo(self.nodes.Panel_fist_effect)
            self.nodes.Button_challenge:setTouchEnabled(true)
            self.nodes.Button_challenge_next:setTouchEnabled(true)
            self.nodes.Button_challenge_lv:hide()
        end
        self.nodes.Button_wait:hide()
    end
end

return UIStory