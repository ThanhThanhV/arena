local UIArenaMain = class("UIArenaMain",UIBase)

function UIArenaMain:onInit()
    self.csbPath = "res/ccs/UIArenaMain.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
     if GAME_NAME == "xiyou" then
        if g_manager:find("UIMainHome") then
            g_manager:find("UIMainHome"):hide()
        end
    end
    self._type = self._args._type
    if self._type then
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_INIT_REQ)
    else
        if self._args.selectPage and self._args.selectPage == 1 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)
        elseif self._args.selectPage and self._args.selectPage == 2 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)    
        end
    end
    self.Button_qualifying = g_seekWidgetByName(self._root,"Button_qualifying",handler(self,self.changeType), nil, 1.0)
    self.Button_qualifying.index = 1
    self.Button_match = g_seekWidgetByName(self._root,"Button_match",handler(self,self.changeType), nil, 1.0)
    self.Button_match.index = 2
    self.Button_rank_show = g_seekWidgetByName(self._root,"Button_rank_show",handler(self,self.openRank))
    self.Button_figure = g_seekWidgetByName(self._root,"Button_figure",handler(self,self.openSpance))
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showTips))
    self.heroPanel = {}
    for i=1,3 do
        local  panel = g_seekWidgetByName(self._root,"Panel_hero_"..i)
        panel.index = i
        panel.button = g_seekWidgetByName(panel,"Button_click")
        table.insert( self.heroPanel,panel )
    end

    self.Text_integral = g_seekWidgetByName(self._root,"Text_integral")
    self.Text_integral_num = g_seekWidgetByName(self._root,"Text_integral_num")
    self.Text_myrank = g_seekWidgetByName(self._root,"Text_myrank")
    self.Text_myrank_num = g_seekWidgetByName(self._root,"Text_myrank_num")
    self.Text_useitem = g_seekWidgetByName(self._root,"Text_useitem")
    self.Text_useitem_num = g_seekWidgetByName(self._root,"Text_useitem_num")
    self.Text_times = g_seekWidgetByName(self._root,"Text_times")
    self.Text_times_num = g_seekWidgetByName(self._root,"Text_times_num")
    self.Text_times_residuals = g_seekWidgetByName(self._root,"Text_times_residuals")
    self.Text_next_3 = g_seekWidgetByName(self._root,"Text_next_3")
    self.Text_next_time_3 = g_seekWidgetByName(self._root,"Text_next_time_3")
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.AddItem))
    self.Text_worships = g_seekWidgetByName(self._root,"Text_worships")
    self.Text_worships_num = g_seekWidgetByName(self._root,"Text_worships_num")
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.openChallenge))
    
    self.Button_line = g_seekWidgetByName(self._root,"Button_line",handler(self,self.myLine))
    self.select = self._args.selectPage or 1
    self.isFrist = true
    self.day = self:FormatUnixTime2Date(g_server_time)
    self.week = self:getWeek_comm(self.day["year"],self.day["month"],self.day["day"])
    self.playSpeedScale = {1,1.4,1.8}
    self.playSpeed = 1
    self.Panel_title_all = g_seekWidgetByName(self._root,"Panel_title_all")
    self.Image_week_title = g_seekWidgetByName(self._root,"Image_week_title"):hide()
    if self._type  then
        self.Panel_title_all:hide()
        self.Image_week_title:show()
        local img = {
            "common_bg_69.png",
            "common_bg_70.png",
            "common_bg_71.png"
        }
        local runk = {
            "rank_7.png",
            "rank_8.png",
            "rank_9.png"
        }
        for i,v in ipairs(self.heroPanel) do
            local img_bg = g_seekWidgetByName(v,"Image_14")
            local Image_4 = g_seekWidgetByName(v,"Image_4")
            -- img_bg:loadTexture(img[i],1)
            -- Image_4:loadTexture(runk[1],1)
            g_loadTextureByCode(img_bg,"res/common_bg/"..img[i],self)
            g_loadTextureByCode(Image_4,"res/icon/UIRank/"..img[i],self)
        end
    end
    self.Schedule1 = {
        g_getStrById(912), g_getStrById(912), g_getStrById(912), g_getStrById(912), g_getStrById(912), g_getStrById(912)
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
    
    -- self:changeType({index = self._args.selectPage or 1})

    
end

function UIArenaMain:showPlayer(sender)
    g_look_other_player({playerid = sender.playerid,linetype = 6})
end

function UIArenaMain:drawHero()
    local data = {}
    if self.select == 1 then
        data = ArenaCache.ArenaMaininfo
    else 
        data = ArenaHighCache.ArenaMaininfo   
    end
    if self._type then
        data = ZoneChampion.ChampionMaininfo
    end
    -- dump(data)
    if next(data) then
        for i,v in ipairs(self.heroPanel) do
            g_seekWidgetByName(v,"Text_hero_name"):hide()
            g_seekWidgetByName(v,"Text_none"):show()
            g_seekWidgetByName(v,"Text_click"):setString(0)
            g_disGray( g_seekWidgetByName(v,"Button_click"))
            g_seekWidgetByName(v,"Image_honor"):hide()
        end
    end
    for i,v in ipairs(data) do
        local item = self.heroPanel[i]
        -- item:removeAllChildren()
        local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
        Panel_hero:removeAllChildren()
        g_seekWidgetByName(item,"Text_none"):hide()
        local Text_hero_name = g_seekWidgetByName(item,"Text_hero_name"):show()
        local Button_click = g_seekWidgetByName(item,"Button_click",handler(self,self.mainPraise)):show()
        -- g_disGray(Button_click)
        Button_click.index = i
        Button_click.data = v
        if self._type then
            if v.actorid == ZoneCache.actorid then
                g_gray(Button_click)
            end
        else
            if v.playerid == g_player.id then
                g_gray(Button_click)
                print("===========================9999999")
            end
        end
        
        local Text_click = g_seekWidgetByName(item,"Text_click")
        Text_hero_name:setString(v.name)
        Text_click:setString(v.praise)
        
            -- local hero = Hero:create({heroData = heroData,isFlipX = 1,parentPos = cc.p( Panel_hero:getContentSize().width/2,Panel_hero:getPositionY() ),fightUI = self})
            -- hero:setPosition(Panel_hero:getContentSize().width/2,0)
        Panel_hero:removeAllChildren()
            -- Panel_hero:addChild(hero)
        if GAME_NAME == "xiyou" then
            local Button_details = g_seekWidgetByName(item,"Button_details_"..i,handler(self,self.showPlayer))
            Button_details.playerid = v.playerid
            local Image_hero_pic = g_seekWidgetByName(item,"Image_hero_pic")
            g_loadTextureByCode(Image_hero_pic,"res/icon/HeroDraw/herodraw_".. v.modelid  .. ".png",self)

        else
            local effect = GameEffect.createEffect(self, 0, g_Modelid(v.modelid), nil, nil, false, true)
            effect:setScale(0.5)
            effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(Panel_hero)
        end
        

        
        dump(v.isCanPraise)
        if v.isCanPraise == 0 then
            g_gray(Button_click) 
        end
        
    end
    
end

function UIArenaMain:myLine()
    if self._type then
        g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 11,uifrom = "UIArenaMain",page = self.select})
    else
        g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 7,uifrom = "UIArenaMain",page = self.select})
    end
end

function UIArenaMain:openRank()
    if self._type then
        g_openDlgWithName("UIArenaHighRank",DlgManager._ui,{_type = self._type})
    else
        g_openDlgWithName("UIArenaHighRank")
    end
   
end

function UIArenaMain:mainPraise(sender)
   
    if self._type then
        if sender.data.actorid == ZoneCache.actorid then
            g_showListTips(1185)
            return 
        end
        local reader = zone_pb.MSG_ZONE_ARENA_PRAISE_REQ()
        reader.rank = sender.index
        self.rankid = sender.index
        self.selectButton = sender
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_PRAISE_REQ,reader)
    else
        if sender.data.playerid == g_player.id then
            g_showListTips(1185)
            return 
        end
        if self.select == 1 then
            if ArenaCache.praisednum >= g_tab("TAB_Thumbsup",10001,"Limit") then
                g_showListTips(1611)
                return 
            end
            local reader = arena_pb.MSG_ARENA_RANK_PRAISE_REQ()
            reader.rank = sender.index
            self.rankid = sender.index
            self.selectButton = sender
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_PRAISE_REQ,reader)
        else
            if ArenaHighCache.praisednum >= g_tab("TAB_Thumbsup",10003,"Limit") then
                g_showListTips(1611)
                return 
            end
            local reader = arena_pb.MSG_ARENA_CHAMP_RANK_PRAISE_REQ()
            reader.rank = sender.index
            self.rankid = sender.index
           
            self.selectButton = sender
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_REQ,reader)
            -- 
        end
    end
    
end

function UIArenaMain:drawUI()
    if self.Text_integral_1 then
        self.Text_integral_1:removeFromParent()
        self.Text_integral_1 = nil
    end
    if self.Text_myrank_1 then
        self.Text_myrank_1:removeFromParent()
        self.Text_myrank_1 = nil
    end
    if self.Text_useitem_1 then
        self.Text_useitem_1:removeFromParent()
        self.Text_useitem_1 = nil
    end
    if self.Text_times_1 then
        self.Text_times_1:removeFromParent()
        self.Text_times_1 = nil
    end
    if self._type then
        self.Button_add:hide()
        self.Button_line:show()
        self.Button_rank_show:show()

        -- self.Text_next_3:setString(g_getStrById(867))
        -- self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(863),ArenaCache.myScore))
        -- self.Text_myrank_1 = g_createRichLabelByCopy(self.Text_myrank,g_getStrById(827)..ArenaCache.myRank)
        -- self.Text_useitem_1 = g_createRichLabelByCopy(self.Text_useitem,string.format(g_getStrById(864),ItemCache.getItemCount(1007)))
        -- self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),"10.22-10.29","5day3h"))
        self.week = os.date("%w",g_now_time())
        local isOpen = false
        local starTime
        local endTime 
        if tonumber(self.week) == 0 then
            local time = self:FormatUnixTime2Date(g_server_time)
            local newHour = time.hour
            local newMin = time.minute
            local newSecond = time.second
            starTime  = g_server_time- newHour*3600 - newMin*60 - newSecond + 12*3600 
            endTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600  + 24*3600 
            if  g_server_time >=   starTime and   g_server_time <= endTime then
                isOpen = true
            end    
        else
            local time = self:FormatUnixTime2Date(g_server_time)
            local newHour = time.hour
            local newMin = time.minute
            local newSecond = time.second
            local day = 7- tonumber(self.week) 
            dump(day)
            starTime  = g_server_time - newHour*3600 - newMin*60 - newSecond + 12*3600 + ( day- 1)*3600*24
            endTime = g_server_time - newHour*3600 - newMin*60 - newSecond + 13*3600   + day*3600*24
        end
        if isOpen then
            self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),self.Schedule[ZoneChampion.stage][ZoneChampion.round].."-"..g_getStrById(1764)))  
        else
            self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),g_getStrById(913)))   
        end
        self.Text_myrank_1 = g_createRichLabelByCopy(self.Text_myrank,g_getStrById(827)..ZoneChampion.myRank)
        self.Text_useitem_1 = g_createRichLabelByCopy(self.Text_useitem,string.format(g_getStrById(914),math.min(ZoneChampion.myMaxRank,ZoneChampion.myRank)))
      
        self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(endTime)))
    else
        print("---->>>>>>>self.select>>>",self.select)
        if self.select == 1 then
            self.Button_add:show()
            self.Button_line:hide()
            self.Button_rank_show:hide()
          
            self.Text_next_3:setString(g_getStrById(867))
            self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(863),ArenaCache.myScore))
            self.Text_myrank_1 = g_createRichLabelByCopy(self.Text_myrank,g_getStrById(827)..ArenaCache.myRank)
            self.Text_useitem_1 = g_createRichLabelByCopy(self.Text_useitem,string.format(g_getStrById(864),ItemCache.getItemCount(1007)))
            
            self.Text_worships_num:setString(ArenaCache.myPraise)
            
            if ArenaCache.starTime then
                local time = self:FormatUnixTime2Date(ArenaCache.starTime)
                local newHour = time.hour
                local newMin = time.minute
                local newSecond = time.second
                local starTime = ArenaCache.starTime
                local endTime = starTime + 7*3600*24-1
                local residueTime = endTime - g_server_time
                self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(residueTime)))
            end
           
        else
            self.Button_add:hide()
            self.Button_line:show()
            self.Button_rank_show:show()
    
            self.Text_worships_num:setString(ArenaHighCache.myPraise)
            
            print("=========ArenaHighCache.stage===>>>>>>>>>=",ArenaHighCache.stage)
            if ArenaHighCache.stage == 0 then
                if tonumber(cc.UserDefault:getInstance():getStringForKey(g_player.id.."matchSettle")) == 1 then
                    if ArenaHighCache.fight_count == 0 then
                        cc.UserDefault:getInstance():setStringForKey(g_player.id.."matchSettle",0)
                    else
                        g_openDlgWithName("UIArenaHighSettle")
                    end
                    
                end
                local star = ArenaCache.starTime + 3*24*60*60
                local gameover = ArenaCache.starTime+ 6*24*60*60-1
                local time = self:FormatUnixTime2Date(ArenaCache.starTime)
                local newHour = time.hour
                local newMin = time.minute
                local newSecond = time.second
                local starTime
                local endTime
                print("============>>>>>>>>>=",ArenaHighCache.matchState)
                if ArenaHighCache.matchState == 1 or ArenaHighCache.matchState == 5   then
                    if ArenaHighCache.matchState == 1 then
                        starTime = ArenaCache.starTime
                        endTime = starTime - newHour*3600 - newMin*60 - newSecond + 2*24*60*60 + 21*60*60+5*60
                    else
                        starTime = ArenaCache.starTime + 3*24*3600
                        endTime = ArenaCache.starTime  + 5*24*60*60 + 21*60*60+5*60
                    end
                    
                    print(starTime,endTime,"time===========")
                    local residueTime = endTime - g_server_time
                    self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),g_getStrById(913)))
                    self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(residueTime))) 

                elseif    ArenaHighCache.matchState == 3 or ArenaHighCache.matchState == 4 or ArenaHighCache.matchState == 2 then
                    if ArenaHighCache.matchState == 3 then
                        starTime = ArenaCache.starTime
                        endTime = starTime + 2*24*60*60 + 22*60*60
                    elseif ArenaHighCache.matchState == 4 then
                        starTime = ArenaCache.starTime + 3*24*3600
                        endTime = ArenaCache.starTime + 5*24*60*60 + 22*60*60
                    end
                    if ArenaHighCache.matchState == 2  then
                       
                        if ArenaHighCache.starTime == 0 or ArenaHighCache.starTime <ArenaCache.starTime +2*24*60*60 + 22*60*60  then
                            starTime = ArenaCache.starTime
                            endTime = starTime + 2*24*60*60 + 22*60*60
                        elseif ArenaHighCache.starTime > ArenaCache.starTime and  ArenaHighCache.starTime <   ArenaCache.starTime +6*24*60*60 + 22*60*60 then
                            starTime = ArenaCache.starTime + 3*24*3600
                            endTime = ArenaCache.starTime + 5*24*60*60 + 22*60*60
                        elseif    ArenaHighCache.starTime  >   ArenaCache.starTime + 7 *24 *3600 then
                            starTime = ArenaCache.starTime + 3*24*3600
                            endTime = ArenaCache.starTime + 5*24*60*60 + 22*60*60
                        end
                    end    
                    
                        print(endTime)
                        local residueTime = endTime - g_server_time
                        self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(residueTime))) 
                   
                        local residueTime = endTime - g_server_time
                        if residueTime <= 0 then
                            self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),g_getStrById(1201))) 
                        else
                            self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(residueTime))) 
                        end   
                                     
                    self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),g_getStrById(913)))
                    
                elseif   ArenaHighCache.matchState == 7 or ArenaHighCache.matchState == 6 then 
                    if ArenaHighCache.matchState == 6 then
                        star = ArenaCache.starTime
                        gameover = ArenaCache.starTime + 3*24*60*60-1
                    elseif ArenaHighCache.matchState == 7 then
                        star = ArenaCache.starTime + 3*24*60*60
                        gameover = ArenaCache.starTime + 6*24*60*60-1
                    end
                    self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", star).."-"..os.date("%m.%d", gameover),g_getStrById(1201))) 
                    self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),g_getStrById(1201)))
               
                elseif ArenaHighCache.matchState == 0 then
                    self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", star).."-"..os.date("%m.%d", gameover),g_getStrById(1746))) 
                    self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),g_getStrById(1201)))
                end
            else
                if ArenaHighCache.stage == 0 then
                    ArenaHighCache.stage = 1
                end
                if ArenaHighCache.round == 0 then
                    ArenaHighCache.round = 1
                end
                local star = ArenaCache.starTime + 2*24*60*60
                local gameover = ArenaCache.starTime + 6*24*60*60
                self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),self.Schedule[ArenaHighCache.stage][ArenaHighCache.round].."-"..g_getStrById(1764)))  
                local starTime = ArenaHighCache.starTime
                local endTime = starTime+ 55*60
                local residueTime = endTime - g_server_time
                if ArenaHighCache.matchState == 2  then
                       
                    if ArenaHighCache.starTime == 0 or ArenaHighCache.starTime <ArenaCache.starTime +2*24*60*60 + 22*60*60  then
                        starTime = ArenaCache.starTime
                        endTime = starTime + 2*24*60*60 + 22*60*60

                    elseif ArenaHighCache.starTime > ArenaCache.starTime and  ArenaHighCache.starTime <   ArenaCache.starTime +5*24*60*60 + 22*60*60 then
                        starTime = ArenaCache.starTime + 3*24*3600
                        endTime = ArenaCache.starTime + 5*24*60*60 + 22*60*60

                    elseif    ArenaHighCache.starTime  >   ArenaCache.starTime + 7 *24 *3600 then
                        starTime = ArenaCache.starTime + 3*24*3600
                        endTime = ArenaCache.starTime + 5*24*60*60 + 22*60*60

                    end
                    print(endTime)
                    local residueTime = endTime - g_server_time
                    self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", starTime).."-"..os.date("%m.%d", endTime),self:getLeaveTimeH(residueTime))) 
                else
                    if residueTime <= 0 then
                        self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", star).."-"..os.date("%m.%d", gameover),g_getStrById(1201))) 
                    else
                        self.Text_times_1 = g_createRichLabelByCopy(self.Text_times,string.format(g_getStrById(865),os.date("%m.%d", star).."-"..os.date("%m.%d", gameover),self:getLeaveTimeH(residueTime))) 
                    end
                end
            end
            if ArenaHighCache.myRank == 0 then
                self.Text_myrank_1 = g_createRichLabelByCopy(self.Text_myrank,g_getStrById(827)..g_getStrById(660))
            else
                self.Text_myrank_1 = g_createRichLabelByCopy(self.Text_myrank,g_getStrById(827)..ArenaHighCache.myRank)
            end
            if ArenaHighCache.myMaxRank == 0 then
                self.Text_useitem_1 = g_createRichLabelByCopy(self.Text_useitem,string.format(g_getStrById(914),g_getStrById(660)))
            else
                self.Text_useitem_1 = g_createRichLabelByCopy(self.Text_useitem,string.format(g_getStrById(914),math.min(ArenaHighCache.myMaxRank,ArenaHighCache.myRank)))
            end
           
        end    
    end
    self:drawHero()
    
end

function UIArenaMain:midnightRefresh( ... )
    if self._type then
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_INIT_REQ)
    else
        if  self.selectPage == 1 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)
        elseif  self.selectPage == 2 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
        end
    end
end

function UIArenaMain:getLeaveTimeH(leaveSecond)
    local newDay = math.floor(leaveSecond/3600/24)
	local newHour = math.floor(leaveSecond/3600)
	local newMin = math.floor(leaveSecond%3600/60)
	-- local newSecond = leaveSecond%60

    if leaveSecond < 0 then
        newDay = 0
		newHour = 0
		newMin = 0
		-- newSecond = 0
	end

	local str = string.format("%02d%s%02d%s",newHour,g_getStrById(404),newMin,g_getStrById(405))
	return str
end

function UIArenaMain:changeType(sender)
    if self.isFrist then
    else
        if self.select == sender.index  then
            return 
        end
    end
    for i,v in ipairs(self.heroPanel) do
        local Panel_hero = g_seekWidgetByName(v,"Panel_hero")
        g_seekWidgetByName(v,"Button_click"):hide()
        g_seekWidgetByName(v,"Text_hero_name"):hide()
        g_seekWidgetByName(v,"Text_none"):show()
        Panel_hero:removeAllChildren()
    end
    self:remReddot(self.Button_challenge)
    if sender.index == 1 then
        self.Button_match:setBright(true)
        g_seekWidgetByName(self.Button_qualifying,"Text_qualifying"):setColor(cc.c3b(255,255,255 ))
        self.Button_qualifying:setBright(false)
        g_seekWidgetByName(self.Button_match,"Text_match"):setColor(cc.c3b(255,255,255 ))
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_INIT_REQ)
    else
        self.Button_match:setBright(false)
        self.Button_qualifying:setBright(true)  
        g_seekWidgetByName(self.Button_match,"Text_match"):setColor(cc.c3b(255,255,255 ))
        g_seekWidgetByName(self.Button_qualifying,"Text_qualifying"):setColor(cc.c3b(255,255,255 ))
        if ArenaHighCache.matchState == 2 then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
        end

        self:addReddot(self.__cname, self.Button_challenge, -8, -8, ArenaHighCache.guessRed, 1)
        self:showReddot()
    end
    self.isFrist = false
    self.select = sender.index
    self:drawUI()

end

function UIArenaMain:openChallenge( ... )
    -- body
    if self._type then
        g_openDlgWithName("UIArenaHigh",DlgManager._ui,{_type = self._type})    
    else
        if self.select == 1 then
            g_openDlgWithName("UIArena",DlgManager._ui)
        else
           
            g_openDlgWithName("UIArenaHigh",DlgManager._ui)    
        end
    end
    
    self:close()
end

function UIArenaMain:AddItem( ... )
    g_openDlgWithName("UIArenaBuy", nil, {buyid = 1007})
end

function UIArenaMain:showTips()
    -- body
    if self._type then
        g_openDlgWithName("UIRule",nil,{37})
        return 
    end
    if self.select == 1 then
        -- body
        g_openDlgWithName("UIRule",nil,{17})
    else
        g_openDlgWithName("UIRule",nil,{18})    
    end
    
end

function UIArenaMain:openSpance()
    g_openDlgWithName("UISpaceFigure",nil,{selectPage = 3})
end

function UIArenaMain:getYMD(leaveSecond)
	local newHour = math.floor(leaveSecond/3600)
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	if leaveSecond < 0 then
		newHour = 0
		newMin = 0
		newSecond = 0
	end

	local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
	return str
end

function UIArenaMain:getWeek_comm(y,m,d)
    if m == 1 or m == 2 then
        m = m + 12
        y = y - 1  
    end
    local m1,_ = math.modf(3 * (m + 1) / 5)
    local m2,_ = math.modf(y / 4)
    local m3,_ = math.modf(y / 100)
    local m4,_ = math.modf(y / 400)
 
    local iWeek = (d + 2 * m + m1 + y + m2 - m3  + m4 ) % 7
    local weekTab = {
        ["0"] = 1,
        ["1"] = 2,
        ["2"] = 3,
        ["3"] = 4,
        ["4"] = 5,
        ["5"] = 6,
        ["6"] = 7,
    }
    return weekTab[tostring(iWeek)] 
end

function UIArenaMain:FormatUnixTime2Date(unixTime)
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

function UIArenaMain:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_RANK_PRAISE_RESP then
        printLog(reader)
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
            print("rankid=================",self.rankid)
            
            if self.rankid then
                for i,v in ipairs(ArenaCache.ArenaRankList) do
                    if i == self.rankid then
                        v.praise = v.praise + 1
                        v.isCanPraise =  0
                    end
                end
                if self.rankid <4 then
                    ArenaCache.ArenaMaininfo[self.rankid].praise =ArenaCache.ArenaMaininfo[self.rankid].praise + 1
                    ArenaCache.ArenaMaininfo[self.rankid].isCanPraise = 0
                    g_seekWidgetByName(self.heroPanel[self.rankid].button,"Text_click"):setString(ArenaCache.ArenaMaininfo[self.rankid].praise)
                    g_gray(self.heroPanel[self.rankid].button)
                end
            else
                self:delayFunc(function ( ... )
                    self:drawHero()    
                end)
            end
            ArenaCache.praisednum = reader.praisednum
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_PRAISE_RESP then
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
            -- print(self.rankid)
           
            if self.rankid then
                for i,v in ipairs(ZoneChampion.ChampionRankList) do
                    if i == self.rankid then
                        v.praise = v.praise + 1
                        v.isCanPraise =  0
                    end
                end
              
                if self.rankid <4 then
                    ZoneChampion.ChampionMaininfo[self.rankid].praise = ZoneChampion.ChampionMaininfo[self.rankid].praise + 1
                    ZoneChampion.ChampionMaininfo[self.rankid].isCanPraise = 0
                    g_seekWidgetByName(self.heroPanel[self.rankid].button,"Text_click"):setString(ZoneChampion.ChampionMaininfo[self.rankid].praise)
                    g_gray(self.heroPanel[self.rankid].button)
                end
            else
                self:delayFunc(function ( ... )
                    self:drawHero()    
                end)
            end
            ZoneChampion.praisednum = reader.praisednum

        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                -- table.insert( data,award )
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end
            if self.rankid then
                for i,v in ipairs(ArenaHighCache.ArenaRankList) do
                    if i == self.rankid then
                        v.praise = v.praise + 1
                        v.isCanPraise =  0
                    end
                end
                if self.rankid <4 then
                    ArenaHighCache.ArenaMaininfo[self.rankid].praise = ArenaHighCache.ArenaMaininfo[self.rankid].praise + 1
                    ArenaHighCache.ArenaMaininfo[self.rankid].isCanPraise = 0
                    g_seekWidgetByName(self.heroPanel[self.rankid].button,"Text_click"):setString(ArenaHighCache.ArenaMaininfo[self.rankid].praise)
                    g_gray(self.heroPanel[self.rankid].button)
                end
            else
                self:delayFunc(function ( ... )
                    self:drawHero()    
                end)
            end
            ArenaHighCache.praisednum = reader.praisednum
            
            -- -- g_openDlgWithName("UIReward",DlgManager._tips,data)
            -- print(self.rankid,"self.rankid ============//////////////")

            -- ArenaHighCache.ArenaRankList[self.rankid].praise = ArenaHighCache.ArenaRankList[self.rankid].praise + 1
            -- ArenaHighCache.ArenaRankList[self.rankid].isCanPraise = 0
            
           
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_UPDATE_RESP then
        if reader.returncode == 0 then
            if self.Text_integral_1 then
                self.Text_integral_1:removeFromParent()
            end
            self.Text_integral_1 = g_createRichLabelByCopy(self.Text_integral,string.format(g_getStrById(911),self.Schedule[math.max(reader.stage,1 )][math.max(reader.round,1 )]))
        end 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_INIT_RESP or  msgId == msg_pb.MSGID_ARENA_INIT_RESP or  msgId == msg_pb.MSGID_ARENA_CHAMP_INIT_RESP then
        if reader.returncode == 0 then
            self:changeType({index = self.select })
        end
    end
end

function UIArenaMain:onExit(  )
    
    if not g_manager:find("UICity") then
        g_openDlgWithName("UICity",DlgManager._view)
    end

    if GAME_NAME == "xiyou" then
        if not g_manager:find("UIArenaMain") then
            g_manager:find("UIMainHome"):show()
        end
    end
end

return UIArenaMain