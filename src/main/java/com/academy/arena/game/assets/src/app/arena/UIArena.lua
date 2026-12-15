local UIArena = class("UIArena",UIBase)

function UIArena:onInit( ... )
    self.csbPath = "res/ccs/UIArena.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Panel_close_rank",handler(self,self.closeRank))
    g_seekWidgetByName(self._root,"Panel_close_reward",handler(self,self.closeReward))
    self.Text_remaintime = g_seekWidgetByName(self._root,"Text_remaintime")
    if GAME_NAME == "xiyou" then
        self.Button_daily = g_seekWidgetByName(self._root,"Button_daily",handler(self,handler(self,self.showDailyReward)))
        self.Button_race = g_seekWidgetByName(self._root,"Button_race",handler(self,handler(self,self.showRaceReward)))
        self.Text_17 = g_seekWidgetByName(self._root,"Text_17")
        self.needHideTop = true
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
    end
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }

    self.Panel_rivals_show = g_seekWidgetByName(self._root,"Panel_rivals_show")
    self.Panel_player = g_seekWidgetByName(self._root,"Panel_player")
    self.Panel_rankget_item = g_seekWidgetByName(self._root,"Panel_rankget_item")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_player_my = g_seekWidgetByName(self._root,"Panel_player_my")
    self.Button_place = g_seekWidgetByName(self._root,"Button_place",handler(self,self.showMain))
    self.lastCrossingTime = self.lastCrossingTime or 0
    self.btns = {}
    for i=1,4 do
        if GAME_NAME == "xiyou" then
            local btn = g_seekWidgetByName(self._root,"Button_arena_"..i,handler(self,self.changeType))
            btn.index = i
            table.insert( self.btns,btn )
        else

            local btn = g_seekWidgetByName(self._root,"Button_arena_"..i,handler(self,self.changeType),nil,1.0)
            btn.index = i
            table.insert( self.btns,btn )
        end
    end

    self.panels = {}
    for i=1,4 do
        local panel = g_seekWidgetByName(self._root,"Panel_arena_"..i)
        if GAME_NAME == "xiyou" then
            panel:hide()
        end
        panel.index = i
        table.insert( self.panels,panel )
    end
    self.selectPage = 1
    self.isFirstIn = true
    self:changeType({index = self.selectPage})
    self:setPanelRankAwardShow()
    self:setPanelDayAwardShow()  
    self:setPanelRank()    
    self:setPanelChallenge()
    self:addReddot(self.__cname, self.nodes.Button_challengerecord, -16, -24, ArenaCache.reddotFightRecord, 1, g_player.id..'_'..self.__cname..'_'..self.nodes.Button_challengerecord:getName())
    self:showReddot()
    if GAME_NAME == "xiyou" then
        self.Text_fight = g_seekWidgetByName(self._root,"Text_fight")
        self.Text_fight:setString(g_player.fightpower)
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LIST_REQ)
end


function UIArena:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UIArena:closeReward( ... )
    self.panels[3]:hide()
end

function UIArena:closeRank( ... )
    self.panels[2]:hide()
end

function UIArena:changeType(sender)
    self:stopAllActions()
    if self.isFirstIn then
	else

        if GAME_NAME == "xiyou" then
        else
    		if self.selectPage == sender.index then
    			return
    		end
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index 
    self:updatePageBtns()

    if GAME_NAME == "xiyou" then
    else
        for i,v in ipairs(self.panels) do
            v:hide()
        end
    end
    self.panels[self.selectPage]:show()
    if sender.index  == 1 then
        
    elseif  sender.index  == 2 then
        -- self:setPanelRankAwardShow()
        self:drawRankList()
        self:drawMy()
    elseif self.selectPage == 3 then
        self:drawPanelDayAward()  
    else
        self:drawPanelRankAward()     
    end
end

function UIArena:showMain( ... )
    g_openDlgWithName("UIArenaMain")
end

function UIArena:setPanelChallenge()
    self.Text_my_rank = g_seekWidgetByName(self._root,"Text_my_rank")
    self.Text_my_integral = g_seekWidgetByName(self._root,"Text_my_integral")
    self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_1007.png",self)
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.buyItem))

    self.ListView_rivals_show = g_seekWidgetByName(self._root,"ListView_rivals_show")

    self.Button_defenline = g_seekWidgetByName(self._root,"Button_defenline",handler(self,self.defenLine))
    self.Button_challengerecord = g_seekWidgetByName(self._root,"Button_challengerecord",handler(self,self.challengeRecord))
    self.Button_sportinggoods = g_seekWidgetByName(self._root,"Button_sportinggoods",handler(self,self.goShop))

    self.Text_over_time = g_seekWidgetByName(self._root,"Text_over_time")
    self.Text_over = g_seekWidgetByName(self._root,"Text_over")
    self.CheckBox_jump = g_seekWidgetByName(self._root,"CheckBox_jump",handler(self,self.jumpFight))
    self.CheckBox_jump:setSelected(false)
    self.isJumpFight = false
    local jump = GameUserDefault.getString(g_player.id.."arenajumpFight")
    -- dump(jump)
    if ArenaCache.battlejump == 1 then
        if jump == "" then
            jump = 1
            GameUserDefault.setString(g_player.id.."arenajumpFight",1)
        end
    end
    if  g_player.rank_atk_count >= 20 or tonumber(jump) == 1 then
        self.CheckBox_jump:setSelected(true)
        self.isJumpFight = true
    end
    self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.refresh))
    self.Text_refresh = g_seekWidgetByName(self._root,"Text_refresh")
    self.Text_refresh:setString(g_getStrById(247))
    self.Text_coll_box_num = g_seekWidgetByName(self._root,"Text_coll_box_num")
    self.LoadingBar_box = g_seekWidgetByName(self._root,"LoadingBar_box")
    self.Panel_box_lv = g_seekWidgetByName(self._root,"Panel_box_lv")
    self.Panel_box_reward = g_seekWidgetByName(self._root,"Panel_box_reward") 
    self:drawUI()
    self:drawList()
    self:drawBox()
end

function UIArena:buyItem()
    g_openDlgWithName("UIArenaBuy", nil, {buyid = 1007})
end

function UIArena:refresh()
    self.lastCrossingTime = g_server_time
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_TARGET_REQ)
end

function UIArena:drawBox()
    self.Text_coll_box_num:setString(string.format( g_getStrById(825),g_player.rank_atk_count ))
    local width = self.Panel_box_lv:getContentSize().width
    local awardBox = g_tab("TAB_QualifyingReward",1,"u_TimeReward")
    self.Panel_box_lv:removeAllChildren()
    self.LoadingBar_box:setPercent(100*g_player.rank_atk_count/120)
    if GAME_NAME == "xiyou" then
        self.Image_gradual_change = g_seekWidgetByName(self._root,"Image_gradual_change")
        local x = self.LoadingBar_box:getPositionX() - self.LoadingBar_box:getContentSize().width/2 + self.LoadingBar_box:getContentSize().width*g_player.rank_atk_count/120
        self.Image_gradual_change:setPositionX(x)

    end
    for i,v in ipairs(awardBox) do
        local item = self.Panel_box_reward:clone()
        self.Panel_box_lv:addChild(item)
        if GAME_NAME == "xiyou" then
            item:setPosition(width*(v[1]/120)  -item:getContentSize().width/2 ,-24)
        else
            item:setPosition(width*(v[1]/120)  ,-item:getContentSize().height/2)
        end

        local Image_box = g_seekWidgetByName(item,"Image_box"):show()
        local Panel_box_reward_effect = g_seekWidgetByName(item,"Panel_box_reward_effect")
        local Text_box_reward = g_seekWidgetByName(item,"Text_box_reward")
        Text_box_reward:setString(v[1])
        -- if i<3 then
        --     g_loadTextureByCode(Image_box,"res/icon/Box/box_1.png")
        -- elseif i>=3 and i<5 then    
        --     g_loadTextureByCode(Image_box,"res/icon/Box/box_2.png")
        -- else
        --     g_loadTextureByCode(Image_box,"res/icon/Box/box_3.png")    
        -- end

        -- if not	g_isFinishByIndex(g_player.rank_award_flag, i) and  g_player.rank_atk_count >= v[1] then
        --     local effect  = GameEffect.createEffect(self,4,53,nil,nil,false,false)
        --     effect:addTo(Panel_box_reward_effect)
        --     effect:setScale(0.5)
        --     effect:setPosition(Panel_box_reward_effect:getContentSize().width/2,Panel_box_reward_effect:getContentSize().height/2)
        --     effect.effect:setAnimation(0,"animation",true)
        -- end
        -- if g_isFinishByIndex(g_player.rank_award_flag, i) then
        --     print("i====",i)
        --     Panel_box_reward_effect:removeAllChildren()
        --     g_gray(item)
        --     g_gray(Image_box)
        -- end

        local box_pic = 1
        if i < 3 then
            box_pic = 1
        elseif i>=3 and i<5 then
            box_pic = 2
        else
            box_pic = 3
        end
        
        if g_player.rank_atk_count < v[1] then --不可领
            g_loadTextureByCode(Image_box, "res/icon/Box/box_"..box_pic..".png",self)
        else --可领取
            if g_isFinishByIndex(g_player.rank_award_flag, i) then
                g_loadTextureByCode(Image_box, "res/icon/Box/box_open_"..box_pic..".png",self)
            else
                Image_box:hide()
                g_loadTextureByCode(Image_box, "res/icon/Box/box_"..box_pic..".png",self)
                local effect = GameEffect.createEffect(self,4,94, nil, nil, false, false)
                effect:setPosition(cc.p(Panel_box_reward_effect:getContentSize().width / 2,0))
                effect:setScale(0.75)
                effect:setAnimation(0,"box_"..box_pic,true)
                effect:addTo(Panel_box_reward_effect)
            end
        end
        UIBase:addTouchEventListenerWithType(item,function ( )
            if not	g_isFinishByIndex(g_player.rank_award_flag, i) and  g_player.rank_atk_count >= v[1] then
                self:getRewardFunc(i)
            else
                self:showRewardsFunc(v[2])
            end	
        end)
        
        item.data = v
    end
end

function UIArena:showRewardsFunc(data)
    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == data then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    dump(dataValue)
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    g_openDlgWithName("UIRewardBox",nil,{award})
end

function UIArena:getRewardFunc( index )
    local reader = arena_pb.MSG_ARENA_RANK_REWARD_REQ()
	reader.index = index
	NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_REWARD_REQ, reader)
end

function UIArena:drawList()
    self.ListView_rivals_show:removeAllChildren()
    table.sort( ArenaCache.ArenaRank,function(a,b)
        return g_sort_table_min(a,b,{'score', "power"})
    end)
    for i,v in ipairs(ArenaCache.ArenaRank) do
        local item = self.Panel_rivals_show:clone()
        local Text_name = g_seekWidgetByName(item,"Text_name")
        local Text_integral = g_seekWidgetByName(item,"Text_integral")
        local Image_head = g_seekWidgetByName(item,"Image_head",handler(self,self.lookPlayer))
        Image_head.data = v
        local Text_level = g_seekWidgetByName(item,"Text_level")
        local Text_power = g_seekWidgetByName(item,"Text_power")
        local Button_cost_challenge = g_seekWidgetByName(item,"Button_cost_challenge",handler(self,self.challenge)):hide()
        local Button_free_challenge = g_seekWidgetByName(item,"Button_free_challenge",handler(self,self.challenge))
        Button_free_challenge:setName("Button_free_challenge_"..i)
        Button_cost_challenge.data = v
        Button_free_challenge.data = v
        Text_name:setString(v.name)
        g_setPlayerIcon(self,Image_head,v.headid,v.frameid,nil,v.lv)
        Text_level:setString(v.lv)
        Text_power:setString(v.power)
        if g_player.fightpower >= v.power then
            Text_power:setColor(cc.c3b(63,51,36))
        else
            Text_power:setColor(cc.c3b(255,96,96))
        end
        Text_integral:setString(g_getStrById(249)..":".. v.score)
        local Image_cost_icon = g_seekWidgetByName(item,"Image_cost_icon")
        g_loadTextureByCode(Image_cost_icon,"res/icon/Item/item_1007.png",self)
        if g_getVipCount(10041) -g_player.rank_free_atk_num <1   then
            Button_cost_challenge:show()
            Button_free_challenge:hide()
        end
        
        self.ListView_rivals_show:pushBackCustomItem(item)
    end
end

function UIArena:lookPlayer(sender)
    if g_is_ios_check then
        return 
    end
    dump(sender.data)
    local reader = arena_pb.MSG_ARENA_RANK_LOOK_REQ()
    reader.playerid = sender.data.playerid
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LOOK_REQ,reader)
end

function UIArena:challenge(sender)
    -- if g_manager:find("UIWeakGuide") then
    --     g_closeDlgWithName("UIWeakGuide")
    -- end
    if    g_getVipCount(10041) -g_player.rank_free_atk_num  <1   then
        if ItemCache.getItemCount(1007) < 1 then
            g_showItemNotEnough(1007)
            return 
        end
    end
    if sender:getName() == "Button_free_challenge_1" and g_manager:find("UIWeakGuide") then
        -- g_checkLearnTaskEnd(true)
        g_checkWeakGuideOver(true)
    end
    local reader = arena_pb.MSG_ARENA_RANK_CHALLENGE_REQ()
    reader.playerid = sender.data.playerid
    if self.isJumpFight then
        reader.jump = 1
    else
        reader.jump = 0
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_CHALLENGE_REQ,reader)
    ArenaCache.other = sender.data
end

function UIArena:drawUI()
    self.Text_cost_coin:setString(ItemCache.getItemCount(1007))
    self.Text_my_integral:setString(g_getStrById(249)..":".. ArenaCache.myScore)
    self.Text_my_rank:setString(g_getStrById(477)..":".. ArenaCache.myRank)


end

--0点刷新
function UIArena:midnightRefresh()
    self.isFirstIn = true
    self:changeType({index = self.selectPage})
    -- self:setPanelRankAwardShow()
    self:setPanelDayAwardShow()  
    self:setPanelRank()    
    self:setPanelChallenge()
    self:addReddot(self.__cname, self.nodes.Button_challengerecord, -16, -24, ArenaCache.reddotFightRecord, 1, g_player.id..'_'..self.__cname..'_'..self.nodes.Button_challengerecord:getName())

    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LIST_REQ)
end

function UIArena:drawChallenge()
    
end

function UIArena:defenLine()
    g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 6,uifrom = "UIArena",page = self.selectPage})
end

function UIArena:goShop( ... )
    -- g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,2})
    g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,nil,5})
end

function UIArena:challengeRecord()
    g_openDlgWithName("UIArenaVideo")
end

function UIArena:jumpFight( ... )
    local jump = GameUserDefault.getString(g_player.id.."arenajumpFight")
    if ArenaCache.battlejump == 1 then
        if jump == "" then
            jump = 1
        end
    end
    if jump == "" then
        if g_player.rank_atk_count < 20 then
            g_showTipsById(1105)
            self.CheckBox_jump:setSelected(true)
            return 
        end
    else
        if  tonumber(jump) == 0 or jump == "" then
            GameUserDefault.setString(g_player.id.."arenajumpFight",1)
        else
            GameUserDefault.setString(g_player.id.."arenajumpFight",0)
        end            
    end

    self.isJumpFight = not self.isJumpFight
end

function UIArena:setPanelRank()
    self.Text_my_name = g_seekWidgetByName(self.Panel_player_my,"Text_my_name")
    self.Text_my_power = g_seekWidgetByName(self.Panel_player_my,"Text_my_power")
    self.Text_mysegment_max = g_seekWidgetByName(self.Panel_player_my,"Text_mysegment_max")
    self.Text_mysegment_num = g_seekWidgetByName(self.Panel_player_my,"Text_mysegment_num")
    self.Image_my_rank_player = g_seekWidgetByName(self.Panel_player_my,"Image_my_rank_player")
    self.Text_my_rank_player = g_seekWidgetByName(self.Panel_player_my,"Text_my_rank_player")
    self.Image_head = g_seekWidgetByName(self.Panel_player_my,"Image_head")
    self.Text_level = g_seekWidgetByName(self.Panel_player_my,"Text_level")
    self.Button_my_likeit = g_seekWidgetByName(self.Panel_player_my,"Button_my_likeit")
    g_gray(self.Button_my_likeit)
    self.Text_my_likeit = g_seekWidgetByName(self.Panel_player_my,"Text_my_likeit")
    self.ListView_player = g_seekWidgetByName(self._root,"ListView_player")
    
end

function UIArena:drawMy()
    g_setPlayerIcon(self,self.Image_head,g_player.configid,g_player.head_frame,nil,g_player.lv)
    if ArenaCache.myRank ~= 0  and ArenaCache.myRank <4 then
        self.Image_my_rank_player:show()
        self.Text_my_rank_player:hide()
        self.Image_my_rank_player:loadTexture("number_".. ArenaCache.myRank ..".png",1)
    else
        self.Image_my_rank_player:hide()
        self.Text_my_rank_player:show()
        self.Text_my_rank_player:setString(ArenaCache.myRank)
    end
    self.Text_my_name:setString(g_player.name)
    self.Text_my_power:setString(g_player.fightpower)
    self.Text_level:setString(g_player.lv)
    self.Text_my_likeit:setString(ArenaCache.myPraise)
    self.Text_mysegment_num:setString(ArenaCache.myScore)

end

function UIArena:drawRankList()
    -- self:stopAllActions()
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_player, -- 列表
        num = 1, --每行多少列
        datas = ArenaCache.ArenaRankList, --所有数据
        item = self.Panel_player, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateRankList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #ArenaCache.ArenaRankList, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    -- self.ListView_player:stopAllActions()
    self.ListView_player:removeAllChildren()
    g_createListViewItemNew(args)
    -- for i,v in ipairs(ArenaCache.ArenaRankList) do
    --     local Panel_get_item = ListCell:create(self.Panel_player, v, i, 6, handler(self,self.updateRankList))
    --     self.ListView_player:pushBackCustomItem(Panel_get_item)
    -- end
    
    -- self.ListView_player.posY = self.ListView_player:getInnerContainer():getPositionY() +1
    -- g_createListViewItem(self,self.ListView_player,1,ArenaCache.ArenaRankList,self.Panel_player,handler(self,self.updateRankList),#ArenaCache.ArenaRankList)
end

function UIArena:updateRankList (item)
    local data = item.data
    -- dump(data)
    local Text_my_name = g_seekWidgetByName(item,"Text_other_name")
    local Text_my_power = g_seekWidgetByName(item,"Text_other_power")
    local Text_segment = g_seekWidgetByName(item,"Text_segment")
    local Text_segment_num = g_seekWidgetByName(item,"Text_segment_num")
    local Image_reward_rank = g_seekWidgetByName(item,"Image_rank_player")
    local Text_rank_player = g_seekWidgetByName(item,"Text_rank_player")
    local Image_head = g_seekWidgetByName(item,"Image_head")
    local Text_level = g_seekWidgetByName(item,"Text_level")
    local Button_likeit = g_seekWidgetByName(item,"Button_likeit",handler(self,self.rankPraise))
    local Text_likeit = g_seekWidgetByName(item,"Text_likeit")
    local Image_7 = g_seekWidgetByName(item,"Image_7")

    local Image_light = g_seekWidgetByName(item,"Image_light")
    if GAME_NAME == "xiyou" then
        if g_player.id == data.playerid then
            Image_light:show()
        else
            Image_light:hide()
        end
    end
    g_loadRankImage(Image_7,data.rankid,self)
    Button_likeit.data = data
    Text_my_name:setString(data.name)
    Text_my_power:setString(data.power)
    Text_segment_num:setString(data.score)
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
    Image_head.data = data
    UIBase:addTouchEventListenerWithType(Image_head,function(  )
        -- if data.playerid == g_player.id  then
        --     return 
        -- end
        -- g_openDlgWithName("UIChatAdd")
        g_look_other_player({playerid = data.playerid,linetype = 6})
        -- self:lookPlayer(Image_head)
    end)
    g_setPlayerIcon(self,Image_head,data.headid,data.frameid,nil,data.lv)
end

function UIArena:rankPraise(sender)
    if ArenaCache.praisednum >= g_tab("TAB_Thumbsup",10001,"Limit") then
        g_showListTips(1611)
        return 
    end
    if sender.data.rankid > g_tab("TAB_Thumbsup",10001,"TopNum") then
        g_openTips(string.format( g_getStrById(1840),g_tab("TAB_Thumbsup",10001,"TopNum") ))
        return 
    end
    g_gray(sender)
    g_seekWidgetByName(sender,"Text_likeit"):setString(sender.data.praise + 1)
    local reader = arena_pb.MSG_ARENA_RANK_PRAISE_REQ()
    reader.rank = sender.data.rankid
    self.rankid = sender.data.rankid
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_PRAISE_REQ,reader)
end

function UIArena:setPanelDayAwardShow()
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.ListView_daily_reward = g_seekWidgetByName(self._root,"ListView_daily_reward")
    self.Text_notice = g_seekWidgetByName(self._root,'Text_notice')
    self.Text_myreward_rank_day = g_seekWidgetByName(self.panels[3],"Text_myreward_rank")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.ListView_reward_2 = g_seekWidgetByName(self._root,"ListView_reward_my")
    self.Text_no_reward = g_seekWidgetByName(self._root,"Text_no_reward"):hide()
    self.Text_rank_reward = g_seekWidgetByName(self._root,"Text_rank_reward")
    self.Text_keep = g_seekWidgetByName(self._root,"Text_keep")
    self.Text_myreward_rank_day:setString(ArenaCache.myRank)
    
    if GAME_NAME == "xiyou" then
        self.Button_daily:setBright(false)
        self.Button_race:setBright(true)
        self.Text_notice:show()
        self.Text_remaintime:hide()
    end

end

function UIArena:drawPanelDayAward()
    self.ListView_daily_reward:stopAllActions()
    self.ListView_daily_reward:removeAllChildren()
    self.ListView_reward_2:removeAllChildren()
    local data = g_tab("TAB_QualifyingReward",1,"u_EveryDayReward")
    if GAME_NAME == "xiyou" then
         g_createListViewItem(self.ListView_daily_reward,self.ListView_daily_reward,1,data,self.Panel_rankget_item,handler(self,self.updateRank),#data)
    else
        g_createListViewItem(self,self.ListView_daily_reward,1,data,self.Panel_rankget_item,handler(self,self.updateRank),#data)
    end
    for i,v in ipairs(data) do
        if ArenaCache.myRank >=v[1] and ArenaCache.myRank <= v[2] then
            local award = g_getRewardByDropId(v[3])
            if #award == 0 then
                self.Text_no_reward:show()
            else
                for k,p in ipairs(award) do
                    local cell = self.Panel_goods:clone()
                    local netData = {}
                    netData.configid = p.configid
                    netData.count = p.itemNum
                    -- cell:setScaleX(-1)
                    local nitem = G_ItemAll:icon({configid = p.configid,netData = netData})
                    cell:addChild(nitem)
                    g_showItemTips(cell,{configid =  p.configid})
                    self.ListView_reward_2:pushBackCustomItem(cell)
                end
            end    
            
            break
        end
    end
end

function UIArena:setPanelRankAwardShow( ... )
    self.Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    self.Text_des_4 = g_seekWidgetByName(self._root,"Text_des_4")
    self.ListView_rank_reward = g_seekWidgetByName(self._root,"ListView_rank_reward")
    self.Text_remaintime = g_seekWidgetByName(self._root,"Text_remaintime")
    self.Text_myreward_rank = g_seekWidgetByName(self.panels[4],"Text_myreward_rank")
    self.ListView_rank_reward_1 = g_seekWidgetByName(self._root,"ListView_rank_reward_1")
    self.Text_no_reward_1 = g_seekWidgetByName(self._root,"Text_no_reward_1"):hide()
    self.Text_rank_reward_1 = g_seekWidgetByName(self._root,"Text_rank_reward_1")
    self.Text_keep_1 = g_seekWidgetByName(self._root,"Text_keep_1")
    self.Text_myreward_rank:setString(ArenaCache.myRank)
    -- self:drawPanelRankAward()

end    

function UIArena:showDailyReward( ... )
    self:drawPanelDayAward()

    self.Button_daily:setBright(false)
    self.Button_race:setBright(true)
    self.Text_notice:show()
    self.Text_remaintime:hide()

    self.Text_17:setString(g_getStrById(2397))
end

function UIArena:showRaceReward( ... )
    if GAME_NAME == "xiyou" then
        self.Button_daily:setBright(true)
        self.Button_race:setBright(false)
        self.Text_notice:hide()
        self.Text_remaintime:show()
        self.Text_17:setString(g_getStrById(2398))

        self.ListView_daily_reward:stopAllActions()
        self.ListView_daily_reward:removeAllChildren()
        self.ListView_reward_2:removeAllChildren()
        local data = g_tab("TAB_QualifyingReward",1,"u_EndReward")
        dump(data)

        g_createListViewItem(self.ListView_daily_reward,self.ListView_daily_reward,1,data,self.Panel_rankget_item,handler(self,self.updateRank),#data)

        for i,v in ipairs(data) do
            if ArenaCache.myRank >=v[1] and ArenaCache.myRank <= v[2] then
                local award = g_getRewardByDropId(v[3])
                if #award == 0 then
                    self.Text_no_reward:show()
                else
                    for k,p in ipairs(award) do
                        local cell = self.Panel_goods:clone()
                        local netData = {}
                        netData.configid = p.configid
                        netData.count = p.itemNum
                        -- cell:setScaleX(-1)
                        local nitem = G_ItemAll:icon({configid = p.configid,netData = netData})
                        cell:addChild(nitem)
                        g_showItemTips(cell,{configid =  p.configid})
                        self.ListView_reward_2:pushBackCustomItem(cell)
                    end
                end    
                
                break
            end
        end
    end

end

function UIArena:drawPanelRankAward()
    self.ListView_rank_reward_1:removeAllChildren()
    self.ListView_rank_reward:removeAllChildren()
    local data = g_tab("TAB_QualifyingReward",1,"u_EndReward")
    dump(data)
    g_createListViewItem(self,self.ListView_rank_reward_1,1,data,self.Panel_rankget_item,handler(self,self.updateRank),#data)

    for i,v in ipairs(data) do
        if ArenaCache.myRank >=v[1] and ArenaCache.myRank <= v[2] then
            local award = g_getRewardByDropId(v[3])
            if #award == 0 then
                self.Text_no_reward_1:show()
            else
                for k,p in ipairs(award) do
                    local cell = self.Panel_goods :clone()
                    local netData = {}
                    netData.configid = p.configid
                    netData.count = p.itemNum
                    -- -- cell:setScaleX(-1)
                    local nitem = G_ItemAll:icon({configid = p.configid,netData = netData})
                    cell:addChild(nitem)
                    g_showItemTips(cell,{configid =  p.configid})
                    self.ListView_rank_reward:pushBackCustomItem(cell)
                end    
            end
            
            break
        end
    end
end

function UIArena:updateRank(item)
    local data = item.data
    -- dump(data)
    local Image_reward_rank = g_seekWidgetByName(item,"Image_reward_rank")
    local Text_reward_rank = g_seekWidgetByName(item,"Text_reward_rank")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    -- ListView_reward:setScaleX(-1)
    if data[1]  <=3 then
        Image_reward_rank:show()
        Text_reward_rank:hide()
        Image_reward_rank:loadTexture(self.RankNum[ data[1] ],1)
    else
        Image_reward_rank:hide()
        Text_reward_rank:show()
        Text_reward_rank:setString(data[1].."-"..data[2])
    end
    local drop = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == data[3] then
            table.insert( drop,v )
        end
    end
    for i,v in ipairs(drop) do
        local cell = self.Panel_goods:clone()
        local netData = {}
        netData.configid = v.DropItemID
        netData.count = v.MinDropNum
        -- cell:setScaleX(-1)
        local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = netData})
        cell:addChild(nitem)
        g_showItemTips(cell,{configid = v.DropItemID})
         ListView_reward:pushBackCustomItem(cell)
    end
end

function UIArena:updatePageBtns()
    if GAME_NAME == "xiyou" then
    else
        for i,v in ipairs(self.btns) do
    		if i == self.selectPage then
                v:setBright(false)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            else
                v:setBright(true)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
               
    		end
    	end
    end
end

function UIArena:closeUI( ... )
    if GAME_NAME == "xiyou" then
    else
        g_openDlgWithName("UIArenaMain",DlgManager._ui)
    end
    self:close()
end

function UIArena:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_RANK_PRAISE_RESP then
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
            for i,v in ipairs(ArenaCache.ArenaRankList) do
                if i == self.rankid then
                    v.praise = v.praise + 1
                    v.isCanPraise =  0
                end
            end
            if self.rankid <4 then
                ArenaCache.ArenaMaininfo[self.rankid].praise = ArenaCache.ArenaMaininfo[self.rankid].praise + 1
                ArenaCache.ArenaMaininfo[self.rankid].isCanPraise = 0
            end
            ArenaCache.praisednum = reader.praisednum
            -- self:drawRankList()
        end
    elseif msgId == msg_pb.MSGID_ARENA_RANK_CHALLENGE_RESP then
        if   reader.returncode == 0 then
            -- printLog(reader)
            
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                table.insert( data,award )
                printLog(v)
            end
            local battleData = UILine:getBattleData(reader)
            -- ArenaCache.battleData = battleData

            if not self.isJumpFight then
                dump(battleData.def.name)
                FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5000, battleData.def.name, g_player.name,battleData.def.name, reader.award, {})
                FightCache.setBattleData(battleData,1,1)
            end
           
            if self.isJumpFight then
               
                g_openDlgWithName("UIArenaEnd", nil, {
                    fight_type = self._type,
                    battleid = reader.battleid,
                    battleData = battleData,
                    win = battleData.returncode,
                    award = data,
                    fight_des = battleData.def.name,
                    leftName = g_player.name,
                    rightName = battleData.def.name
                })
            else
                g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5000,line_type = 1,reader = reader, battleData = battleData})
            end
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LIST_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ) 
            self:drawBox()
            self:drawUI()
            -- self:showReddot()
            if reader.data.returncode ~= 1 then
                self:drawList()
                print("====]]]]]]]]]]]]]]]")
            end
        end 
    elseif msgId == msg_pb.MSGID_ARENA_RANK_TARGET_RESP then
        if reader.returncode == 0 then
            ArenaCache.initArenaRank(reader)
            self:drawList()
        end      

    elseif msgId == msg_pb.MSGID_TURNTABLE_GETBOXREWARD_RESP then  
        if   reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                table.insert( data,award )
            end

            g_openDlgWithName("UIReward",DlgManager._border,data)
        end 
    elseif msgId == msg_pb.MSGID_ARENA_RANK_LOOK_RESP then
        if   reader.returncode == 0 then
            -- printLog(reader.playerid)
            g_openDlgWithName("UIArenaInfor",DlgManager._ui,reader)
        end 
    elseif msgId == msg_pb.MSGID_ARENA_RANK_REWARD_RESP then
        if   reader.returncode == 0 then
            g_award(reader)
            self:drawBox()
        end 
    elseif msgId == msg_pb.MSGID_ARENA_RANK_LOG_RESP then
        if   reader.returncode == 0 then
            ArenaCache.initArenaLog(reader)
            -- self:showReddot()
        end
    elseif msgId == msg_pb.MSGID_ARENA_RANK_BEATTACK_RESP then
        if   reader.returncode == 0 then
           self:drawUI()
        end  
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        end
    end
end

function UIArena:update()
    if g_server_time - self.lastCrossingTime < 3 and self.lastCrossingTime ~= 0 then
        self.Text_refresh:setString((3-(g_server_time - self.lastCrossingTime)).."s")
        self.Button_refresh:setBright(false)
        self.Button_refresh:setEnabled(false)
    else
        self.Button_refresh:setBright(true)
        self.Button_refresh:setEnabled(true)
        self.Text_refresh:setString(g_getStrById(247))
        self.lastCrossingTime = 0
    end

    self.Text_over_time:setString(g_getLeaveTimeH((ArenaCache.starTime  + 7*24*3600)- g_server_time ))
    -- self.Text_remaintime:setString(g_getStrById(830)..g_getLeaveTimeH((ArenaCache.starTime + 7*24*3600 )-g_server_time ))
    self.rich_Text_remaintime = self.rich_Text_remaintime or g_createRichLabelByCopy(self.Text_remaintime,"")
    self.rich_Text_remaintime:setString(string.format(g_getStrById(4435),g_getLeaveTimeH((ArenaCache.starTime + 7*24*3600 )-g_server_time )))
    
end

return UIArena