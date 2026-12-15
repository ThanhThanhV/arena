local UIAllHeroFightNow = class("UIAllHeroFightNow",UIBase)

function UIAllHeroFightNow:onInit()
    self.csbPath = "res/ccs/UIAllHeroFightNow.csb"
    self:createNode()
    -- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_enemy = g_seekWidgetByName(self._root,"Panel_enemy")
    self.Panel_enemy_team = g_seekWidgetByName(self._root,"Panel_enemy_team")
    self.Panel_vs = g_seekWidgetByName(self._root,"Panel_vs")
    self.Panel_mine = g_seekWidgetByName(self._root,"Panel_mine")
    self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team")
    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
    self.Panel_button = g_seekWidgetByName(self._root,"Panel_button")
    self.ListView_fight = g_seekWidgetByName(self._root,"ListView_fight")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.teamName = {
        2835,2836,2837
    }
    local time = g_tab("TAB_GlobleValue",10237,"Value")
    self.endtime = time + CompetitionCache.matchTime
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        self:fight()
    end)
    print(self.endtime,g_server_time)
    if self.endtime < g_server_time then
        self:fight()
    end
    self:runAction(cc.Sequence:create(delay,cal))
    self.initY = self.nodes.Image_bg:getPosition()
    self.initHeight = self.nodes.Image_bg:getContentSize().height
    local item1 = self.Panel_enemy:clone()
    local Panel_enemy_image = g_seekWidgetByName(item1,"Panel_enemy_image")
    local Text_enemy_team = g_seekWidgetByName(item1,"Text_enemy_team")
    local Text_integral_num = g_seekWidgetByName(item1,"Text_integral_num")
    local Text_power = g_seekWidgetByName(item1,"Text_power")
    local Text_level = g_seekWidgetByName(item1,"Text_level")
    local Image_level = g_seekWidgetByName(item1,"Image_level")
    g_setPlayerIcon(self,Panel_enemy_image,g_player.configid,g_player.head_frame,nil,g_player.lv)
    Text_enemy_team:setString(string.format( g_getStrById(1220),g_player.servername,g_player.name ))

    local myData = g_tab("TAB_NationalArena",CompetitionCache.getMyRank(CompetitionCache.score))
    g_loadTextureByCode(Image_level,"res/icon/UIAllHeroFight/allherofight_"..myData.ShowPic..".png",self)
    Text_level:setString(myData.s_Name)
    Text_integral_num:setString(CompetitionCache.score)
    Text_power:setString("Lv. "..g_player.lv)
    self.ListView_fight:pushBackCustomItem(item1)
    local height1 = item1:getContentSize().height
    local height2 = 0
    local lines = {}
    for i,v in ipairs(CompetitionCache.def_line) do
        for i_,v_ in ipairs(v.heroid) do
            if v_ ~= 0 then
                table.insert( lines, v )
                break
            end
        end
    end
    
    for i,v in ipairs(lines) do
        -- if v.index == 1 then
            local item2 = self.Panel_enemy_team:clone()
            local Text_name = g_seekWidgetByName(item2,"Text_name")
            Text_name:setString(g_getStrById(self.teamName[i] ))
            local Text_power = g_seekWidgetByName(item2,"Text_power")
            Text_power:setString(v.power or 0)
            local Image_array = g_seekWidgetByName(item2,"Image_array")
            local ListView_list = g_seekWidgetByName(item2,"ListView_list")
            for i_,v_ in ipairs(v.heroid) do
                if v_ >1000 then
                    local hero = self.Panel_hero:clone()
                    local heroData 
                    if v_ ~= 0 then
                        heroData = CompetitionCache.getHero(math.floor(v_ / 10000),CompetitionCache.score)
                    else
                        heroData = CompetitionCache.getHero(v_,CompetitionCache.score)    
                    end
                    local Panel_hero = g_seekWidgetByName(hero,"Panel_hero_item")
                    local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                    Panel_hero:addChild(nitem)
                    ListView_list:pushBackCustomItem(hero)
                end
                
            end
       
            if v.relieferid ~= 0 then
                if v.relieferid >1000 then
                    local hero = self.Panel_hero:clone()
                    local heroData 
                    if v.relieferid ~= 0 then
                        heroData = CompetitionCache.getHero(math.floor(v.relieferid / 10000),CompetitionCache.score)
                    else
                        heroData = CompetitionCache.getHero(v.relieferid,CompetitionCache.score)    
                    end
                    local Panel_hero = g_seekWidgetByName(hero,"Panel_hero_item")
                    local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData, reliefer = 'reliefer'})
                    Panel_hero:addChild(nitem)
                    ListView_list:pushBackCustomItem(hero)
                end
            end
            if v.formationid == 0 then
                v.formationid = 1
            end
            Image_array:loadTexture("ui_linearray_"..v.formationid..".png",1)

            self.ListView_fight:pushBackCustomItem(item2)

            height2 = height2 + item2:getContentSize().height
        -- end
        
    end
    local item3 = self.Panel_vs:clone()
    self.ListView_fight:pushBackCustomItem(item3)
    local height3 = item3:getContentSize().height


    local item4 = self.Panel_mine:clone()
    local Panel_enemy_1 = g_seekWidgetByName(item4,"Panel_enemy")
    local Text_my_team = g_seekWidgetByName(item4,"Text_my_team")
    local Text_integral_num_1 = g_seekWidgetByName(item4,"Text_integral_num")
    local Text_power_1 = g_seekWidgetByName(item4,"Text_power")
    local Text_27 = g_seekWidgetByName(item4,"Text_27")
    local Image_your_level = g_seekWidgetByName(item4,"Image_your_level")
    local yourdata = g_tab("TAB_NationalArena",CompetitionCache.getMyRank(CompetitionCache.RivalInfo.info.score))
    g_loadTextureByCode(Image_your_level,"res/icon/UIAllHeroFight/allherofight_"..yourdata.ShowPic..".png",self)
    Text_27:setString(yourdata.s_Name)
    g_setPlayerIcon(self,Panel_enemy_1,CompetitionCache.RivalInfo.info.actor.headid,CompetitionCache.RivalInfo.info.actor.frameid,nil,CompetitionCache.RivalInfo.info.actor.lv)
    if CompetitionCache.RivalInfo.info.servernick and CompetitionCache.RivalInfo.info.servernick ~= '' then
        Text_my_team:setString('['..CompetitionCache.RivalInfo.info.servernick..']'..CompetitionCache.RivalInfo.info.actor.name )
    else
        Text_my_team:setString(string.format( g_getStrById(1220),CompetitionCache.RivalInfo.info.serverid,CompetitionCache.RivalInfo.info.actor.name ))
    end
    Text_integral_num_1:setString(CompetitionCache.RivalInfo.info.score)
    Text_power_1:setString("Lv. "..CompetitionCache.RivalInfo.info.actor.lv)
    self.ListView_fight:pushBackCustomItem(item4)

    local height4 = item4:getContentSize().height

    local height5 = 0
    for i,v in ipairs(CompetitionCache.RivalInfo.lineup) do
        local item5 = self.Panel_my_team:clone()
        local Text_name = g_seekWidgetByName(item5,"Text_name")
        Text_name:setString(g_getStrById(self.teamName[i] ))
        local Text_power = g_seekWidgetByName(item5,"Text_power")
        Text_power:setString(v.power or 0)
        local Image_array = g_seekWidgetByName(item5,"Image_32")
        local ListView_list = g_seekWidgetByName(item5,"ListView_list")
        for i_,v_ in ipairs(v.heros) do
            if v_ >1000 then
                local hero = self.Panel_hero:clone()
                local heroData 
                if v_ >1000000 then
                    heroData = CompetitionCache.getHero(math.floor(v_ / 10000),CompetitionCache.RivalInfo.info.score)
                else
                    heroData = CompetitionCache.getHero(v_,CompetitionCache.RivalInfo.info.score)    
                end
                -- local heroData = CompetitionCache.getHero(v_,CompetitionCache.RivalInfo.info.score)
                local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item")
                local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                Panel_hero_item:addChild(nitem)
                ListView_list:pushBackCustomItem(hero)
            end
           
        end
        if v.reliefer ~= 0 then
            if v.reliefer >1000 then
                local hero = self.Panel_hero:clone()
                local heroData 
                if v.reliefer >1000000 then
                    heroData = CompetitionCache.getHero(math.floor(v.reliefer / 10000),CompetitionCache.RivalInfo.info.score)
                else
                    heroData = CompetitionCache.getHero(v.reliefer,CompetitionCache.RivalInfo.info.score)    
                end
                local Panel_hero = g_seekWidgetByName(hero,"Panel_hero_item")
                local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData, reliefer = 'reliefer'})
                Panel_hero:addChild(nitem)
                ListView_list:pushBackCustomItem(hero)
            end
        end
        if v.formationid == 0 then
            v.formationid = 1
        end
        Image_array:loadTexture("ui_linearray_"..v.formationid..".png",1)

        self.ListView_fight:pushBackCustomItem(item5)
        height5 = height5 + item5:getContentSize().height
    end
    self.resetcount = g_tab("TAB_GlobleValue",10235,"Value") - CompetitionCache.resetcount

    local item6 = self.Panel_button:clone()

    local Text_last_0 = g_seekWidgetByName(item6,"Text_last_0")
    Text_last_0:setString(self.resetcount)
    self.ListView_fight:pushBackCustomItem(item6)
    local height6 = item6:getContentSize().height

    g_seekWidgetByName(item6,"Button_again",handler(self,self.agin))
    g_seekWidgetByName(item6,"Button_change",handler(self,self.line))
    g_seekWidgetByName(item6,"Button_challenge",handler(self,self.fight))
    -- NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELIST_REQ)
    if self.resetcount <= 0 then
        g_gray(g_seekWidgetByName(item6,"Button_again"))
    end
    local height = height1 + height2 + height3 + height4 + height5 + height6

    self.nodes.Image_bg:setContentSize(self.nodes.Image_bg:getContentSize().width,height+20)
    self.nodes.ListView_fight:setContentSize(self.nodes.ListView_fight:getContentSize().width,height+20)
    -- dump(self.initY , (self.initHeight - height)/2)
    print("==========")
    -- self.nodes.Image_bg:setPositionY((self.initY - (self.initHeight - height-20)/2))
    -- self.nodes.ListView_fight:setPositionY((self.initY - (self.initHeight - height-20)/2))

    self.Text_time:setPositionY(self.nodes.Image_bg:getPositionY() - self.nodes.Image_bg:getContentSize().height/2 - 10)
end

function UIAllHeroFightNow:update( ... )
    local leveTime = math.floor(self.endtime - g_server_time)
    if leveTime <= 0 then
        self.Text_time:hide()
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_time:setString(str)
end

function UIAllHeroFightNow:agin(  )
    if self.resetcount <= 0 then
        return 
    end
    self:close()

    g_openDlgWithName("UIAllHeroFightLoading",DlgManager._border)
end
function UIAllHeroFightNow:line( ... )
    g_manager:find("UIMainHome"):show()
    if g_manager:find("UIAllHeroFight") then
        g_manager:find("UIAllHeroFight"):hide()
    end
    self:hide()
    g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_10002,
            line_type = 18,
            fightin = true,
            uifrom = 'UIAllHeroFight',
            uifromZOrder = DlgManager._ui,
            uifromZedOrder = 9999,
            rightname = CompetitionCache.RivalInfo.info.actor.name
        })
end
function UIAllHeroFightNow:fight( ... )
    -- g_openDlgWithNameMore("UILine",DlgManager._ui,{
    --     _type = GameConst.FIGHT_TYPE_10002,
    --     line_type = 18,
    --     fightin = true,
    --     uifrom = 'UIAllHeroFight',
    --     uifromZOrder = DlgManager._ui,
    --     uifromZedOrder = 9999,
    --     rightname = CompetitionCache.RivalInfo.info.actor.name
    -- })
    local isCanFight = false
    local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
    for i,v in ipairs(CompetitionCache.def_line) do
        if v.index < NationalArena.TeamNum then
            for i_,v_ in ipairs(v.heroid) do
                if v_ ~= 0 then
                    isCanFight = true
                    break
                end
            end
        end
    end
    if not isCanFight then
        return  g_showListTips(2841)
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_CHALLENGE_REQ)
end

function UIAllHeroFightNow:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_COMPETITION_CHALLENGE_RESP and reader.returncode == 0 then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_10002) then
            return
        end
        g_manager:find("UIMainHome"):show()
        -- g_closeDlgWithName('UIAllHeroFight')
        if g_manager:find("UIAllHeroFight") then
            g_manager:find("UIAllHeroFight"):hide()
        end
        self:hide()
        local datalist = {}
        for i,v in ipairs(reader.data) do
            table.insert(datalist, CompetitionCache.battleData)
        end
        for i,v in ipairs(reader.battleids) do
            table.insert(datalist, v)
        end
        FightCache.calFightTimes(
            datalist[1],
            GameConst.FIGHT_TYPE_10002,
            CompetitionCache.RivalInfo.info.actor.name,
            g_player.name,
            CompetitionCache.RivalInfo.info.actor.name,
            reader.award,
            {
                datalist = datalist,
                dataIndex = 1,
                award = reader.award
            },
            datalist,
            1
        )
        FightCache.setBattleData(datalist[1],1,1,datalist,1)
        -- g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_10002,line_type = 18})
        g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_10002,
            line_type = 18,
            uifrom = 'UIAllHeroFight',
            uifromZOrder = DlgManager._ui,
            uifromZedOrder = 9999,
            rightname = CompetitionCache.RivalInfo.info.actor.name,
            award = reader.award
        })
        CompetitionCache.RivalInfo = {}
    end
end
return UIAllHeroFightNow