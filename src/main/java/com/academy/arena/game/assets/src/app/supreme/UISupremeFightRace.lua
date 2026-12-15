local UISupremeFightRace = class("UISupremeFightRace",UIBase)

function UISupremeFightRace:onInit( ... )
    self.csbPath = "res/ccs/UISupremeFightRace.csb"
    self:createNode()
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeMatch))
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeMatch))
    self.Button_look_list = g_seekWidgetByName(self._root,"Button_look_list",handler(self,self.matchRace))
    self.Text_title = g_seekWidgetByName(self._root,"Text_title")

    self.players = {}
    for i=1,6 do
        local player = g_seekWidgetByName(self._root,"Panel_player_"..i,handler(self,self.lookPlayer))
        player.Panel_hero_effect = g_seekWidgetByName(player,"Panel_hero_effect")
        player.Text_num = g_seekWidgetByName(player,"Text_num")
        player.Text_name_1 = g_seekWidgetByName(player,"Text_name_1")
        player.Image_zhanli = g_seekWidgetByName(player,"Image_zhanli")
        player.Image_bg_1 = g_seekWidgetByName(player,"Image_bg_1")
        player.Image_title = g_seekWidgetByName(player,"Image_title")
        -- dump(player.Panel_title)

        table.insert( self.players ,player  )
    end


    -- self.data = TopCompetitionCache.initMatchPeople()
    -- self.matchTime = self._args.race or #self.data

    -- self.currMatchRaceData =  self.data[self.matchTime]
    
    self.season = {}
    if TopCompetitionCache.season ~= 1 then
        self.matchTime = TopCompetitionCache.season - 1
    else
        self.matchTime = 1
    end
    dump(TopCompetitionCache.RankRecord)
    self:getMatchRaceData()
end

function UISupremeFightRace:getMatchRaceData()
    -- self.currMatchRaceData = self.data[self.matchTime][self.race]
    self.currMatchRaceData = {}
    -- dump(TopCompetitionCache.RankRecord)
    for i,v in ipairs(TopCompetitionCache.RankRecord) do
        if v.season == self.matchTime then
            table.insert(self.currMatchRaceData,v)
        end
        self.season[v.season] = 0
    end
    dump(self.season)
    if self.season then
        self.season[TopCompetitionCache.season] = 0
    end
    -- self.currMatchRaceData = TopCompetitionCache.RankRecord
    dump(self.currMatchRaceData)

    table.sort(self.currMatchRaceData,function (a,b)
        return a.rank < b.rank
        -- body
    end)
    dump(self.currMatchRaceData)


    if self.selecZone then
        self.Text_title:setString(string.format(g_getStrById(3022),self.matchTime,g_tab("TAB_StageArea",self.selecZone,"s_Name")))
    else
        self.Text_title:setString(string.format(g_getStrById(3022),self.matchTime,g_tab("TAB_StageArea",TopCompetitionCache.curzoneid,"s_Name")))
    end
    self:drawUI()
end    

function UISupremeFightRace:lookPlayer(sender)
   
end

function UISupremeFightRace:drawUI()
    local maxseason = 1
    for i,v in ipairs(TopCompetitionCache.RankRecord) do

        maxseason = math.max(maxseason,v.season)
    end

    if maxseason <= 1 then
        self.Button_left:hide()
        self.Button_right:hide()
    else
        self.Button_left:show()
        self.Button_right:show()
    end

    if TopCompetitionCache.season == self.matchTime then
        self.Button_right:hide()
    end 
    if self.matchTime == 1 then
        self.Button_left:hide()
    end
    
    for i,v in ipairs(self.players) do
        -- dump(v)

        -- g_loadTextureByCode(v.Image_title,"res/icon/Honor/honor_28.png",self)
        
        if i <= #self.currMatchRaceData then
            self:drawHor(i,v)
            local data = self.currMatchRaceData[i]
            v.Panel_hero_effect:removeAllChildren()
            v.Text_name_1:setString(data.name)
            v.Text_num:setString(data.power)
            v.Panel_hero_effect:show()
            v.Text_num:show()
            v.Image_zhanli:show()
            v.Image_title:show()
           
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.modelid), nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(v.Panel_hero_effect:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(v.Panel_hero_effect)
        else
            v.Panel_hero_effect:hide()
            v.Text_num:hide()
            v.Image_zhanli:hide()
            v.Text_name_1:setString(g_getStrById(620))
            v.Image_bg_1:hide()
            v.Image_title:hide()
        end
    end
end

function UISupremeFightRace:drawHor(i,v)
    local index = 1
    dump(v)

    if i == 1 then
        index = g_tab("TAB_RoleTitle",122,"TitlesIcon")
    elseif i <= 3 then
        index = g_tab("TAB_RoleTitle",123,"TitlesIcon")
    else
        index  = g_tab("TAB_RoleTitle",124,"TitlesIcon")


    end
    g_loadTextureByCode(v.Image_title,"res/icon/Honor/honor_"..index..".png",self)


end


function UISupremeFightRace:changeMatch(sender)
    if sender == self.Button_left then
        if self.matchTime > 1 then
            self.Button_right:show()
            self.matchTime = self.matchTime - 1
            if self.matchTime == 1 then
                self.Button_left:hide()
            end
            -- self.Button_left:
        else
            self.matchTime = 1
        end
    else
        if self.matchTime < #self.season then
            self.Button_left:show()
            self.matchTime = self.matchTime + 1
            if self.matchTime ==  #self.season then
                self.Button_right:hide()
            end
        else
            -- self.Button_right:hide()
             self.matchTime = #self.season
        end
        
    end
    self:getMatchRaceData()
end

function UISupremeFightRace:upRace(sender)
    self.selecZone = sender
    dump(self.selecZone)
    self:getMatchRaceData()

end

function UISupremeFightRace:matchRace()
    g_openDlgWithName("UISupremeFightRaceList",nil,{zoneid = TopCompetitionCache.Arrzoneid})
    -- body
end

function UISupremeFightRace:onMessage(msgId,reader)
    if reader.returncode == 0 then
        
    end

end

return UISupremeFightRace