local UISupremeFightLevel = class("UISupremeFightLevel",UIBase)

function UISupremeFightLevel:onInit()
    self.csbPath = "res/ccs/UISupremeFightLevel.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_156.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- dump(self._args.data)
    self.Button_total = g_seekWidgetByName(self._root,"Button_total",handler(self,self.changeType))
    self.Button_total.index = 1
    self.Button_season = g_seekWidgetByName(self._root,"Button_season",handler(self,self.changeType))
    self.Button_season.index = 2
    self.btns = {
        self.Button_total,self.Button_season
    }
    self.texts = {
        g_seekWidgetByName(self._root,"Text_total"),g_seekWidgetByName(self._root,"Text_season")
    }
    self.Button_share = g_seekWidgetByName(self._root,"Button_share",handler(self,self.share))

    self.Panel_total = g_seekWidgetByName(self._root,"Panel_total")
    self.Panel_season = g_seekWidgetByName(self._root,"Panel_season")

    self.totalText = {}
    for i=1,11 do
        local Text_num = g_seekWidgetByName(self.Panel_total,"Text_num_"..i)
        table.insert( self.totalText, Text_num )
    end
    self.total_Panel_hero = g_seekWidgetByName(self.Panel_total,"Panel_hero")
    self.total_Panel_hero.Image_hero_bg = g_seekWidgetByName(self.total_Panel_hero,"Image_hero_bg")
    self.total_Panel_hero.Panel_good_hero = g_seekWidgetByName(self.total_Panel_hero,"Panel_good_hero")
    self.total_Panel_hero.Text_hero_name = g_seekWidgetByName(self.total_Panel_hero,"Text_hero_name")
    self.total_Panel_hero.Text_no_hero = g_seekWidgetByName(self.total_Panel_hero,"Text_no_hero")

    self.total_Panel_player = g_seekWidgetByName(self.Panel_total,"Panel_player")
    self.total_Panel_player.Image_player_bg = g_seekWidgetByName(self.total_Panel_player,"Image_player_bg")
    self.total_Panel_player.Panel_player = g_seekWidgetByName(self.total_Panel_player,"Panel_player")
    self.total_Panel_player.Image_zhanli_bg = g_seekWidgetByName(self.total_Panel_player,"Image_zhanli_bg")
    self.total_Panel_player.Image_zhanli = g_seekWidgetByName(self.total_Panel_player,"Image_zhanli")
    self.total_Panel_player.Text_zhanli_num = g_seekWidgetByName(self.total_Panel_player,"Text_zhanli_num")
    self.total_Panel_player.Text_player_name = g_seekWidgetByName(self.total_Panel_player,"Text_player_name")
    self.total_Panel_player.Text_no_player = g_seekWidgetByName(self.total_Panel_player,"Text_no_player")

    self.seasonText = {}
    self.totalText = {}
    for i=1,11 do
        local Text_num = g_seekWidgetByName(self.Panel_season,"Text_num_"..i)
        local Text_num_total = g_seekWidgetByName(self.Panel_total,"Text_num_"..i)
        table.insert( self.seasonText, Text_num )
        table.insert(self.totalText, Text_num_total)

    end

    self.season_Panel_hero = g_seekWidgetByName(self.Panel_season,"Panel_hero")
    self.season_Panel_hero.Image_hero_bg = g_seekWidgetByName(self.season_Panel_hero,"Image_hero_bg")
    self.season_Panel_hero.Panel_good_hero = g_seekWidgetByName(self.season_Panel_hero,"Panel_good_hero")
    self.season_Panel_hero.Text_hero_name = g_seekWidgetByName(self.season_Panel_hero,"Text_hero_name")
    self.season_Panel_hero.Text_no_hero = g_seekWidgetByName(self.season_Panel_hero,"Text_no_hero")

    self.season_Panel_player = g_seekWidgetByName(self.Panel_season,"Panel_player")
    self.season_Panel_player.Image_player_bg = g_seekWidgetByName(self.season_Panel_player,"Image_player_bg")
    self.season_Panel_player.Panel_player = g_seekWidgetByName(self.season_Panel_player,"Panel_player")
    -- self.season_Panel_player_player = g_seekWidgetByName(self.season_Panel_player.Panel_player,"Panel_player")
    self.season_Panel_player.Image_zhanli_bg = g_seekWidgetByName(self.season_Panel_player,"Image_zhanli_bg")
    self.season_Panel_player.Image_zhanli = g_seekWidgetByName(self.season_Panel_player,"Image_zhanli")
    self.season_Panel_player.Text_zhanli_num = g_seekWidgetByName(self.season_Panel_player,"Text_zhanli_num")
    self.season_Panel_player.Text_player_name = g_seekWidgetByName(self.season_Panel_player,"Text_player_name")
    self.season_Panel_player.Text_no_player = g_seekWidgetByName(self.season_Panel_player,"Text_no_player")

    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeMatch))
    self.Button_left.index = 1
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeMatch)):hide()
    self.Button_right.index = 2
    self.Text_total_title = g_seekWidgetByName(self._root,"Text_total_title")
    self.season_Text_total_title = g_seekWidgetByName(self.Panel_season,"Text_total_title")


    self.isFrist = true
    self.selectPage = 1
    
    dump(TopCompetitionCache.currank)
    self.selectRank = TopCompetitionCache.season
    dump(TopCompetitionCache.season)
    self.zhanji = TopCompetitionCache.topRecord
    dump(TopCompetitionCache.rankscore)
    -- self.test = table.clone(self.zhanji)
    -- for i,v in ipairs(self.test) do
    --     table.insert(self.zhanji,v)
    -- end
    if self._args.data then
        self.zhanji = self._args.data
        self.Button_share:hide()
    end
    dump(self.zhanji)

    -- dump(self._args)
    self:changeType({index = self.selectPage})
end



function UISupremeFightLevel:changeType(sender)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index
    self:updateBtnsState()

    if self.selectPage == 1 then
        self:drawAllLog()
        self.Panel_total:show()
        self.Panel_season:hide()
    else
        self:drawMatchLog()
        self.Panel_total:hide()
        self.Panel_season:show()
    end
end


function UISupremeFightLevel:changeMatch(sender)
    if sender.index == 1 then
        if self.selectRank > 1 then
             self.Button_right:show()
            self.selectRank = self.selectRank - 1 
            if self.selectRank == 1 then
                self.Button_left:hide()
            end
        else
            self.selectRank = 1
            -- self.Button_left:hide()
        end
    else
        if self.selectRank < TopCompetitionCache.season then
            self.Button_left:show()
            self.selectRank  = self.selectRank + 1
            if self.selectRank ==  TopCompetitionCache.season then
                self.Button_right:hide()
            end
        else
            self.selectRank =  TopCompetitionCache.season
            
        end

    end
    self:drawMatchLog()
end

function UISupremeFightLevel:getMaxNum(num,num2)
    -- if (num or 0) < num2 then
    --     return num2
    -- end
    return math.max((num or 0),num2)

end


function UISupremeFightLevel:drawAllLog( ... )
     self.Text_total_title:setString(g_getStrById(2889))
    self.Panel_total:show()
    self.Panel_season:hide()
    local data = {}
    local hero = {}
    local power = 0
    local herocount = 0
    local temp
    for i,v in ipairs(self.zhanji) do
        data.currank = v[1]
        data.maxrank = self:getMaxNum(data.maxrank,v[2])
        data.totalCount = (data.totalCount or 0) + v[3]
        data.totalWinCount = (data.totalWinCount or 0) + v[4]
        data.maxhurt = self:getMaxNum(data.maxhurt,v[5])
        data.elitescore = v[6]
        data.maxscore = self:getMaxNum(data.maxscore,v[7])
        data.seniorcount = (data.seniorcount or 0) + v[8]
        data.seniorwin = (data.seniorwin or 0) + v[9]
        data.maxwin = self:getMaxNum( data.maxwin,v[10])
        
        
        if power < v[12].power then
            data.rival = v[12]
        end


        hero[v[13].id] = (hero[v[13].id] or 0) + 1

        if hero[v[13].id] > herocount then
            herocount = hero[v[13].id]
            temp = v[13]
        end
        -- table.insert(hero,v[13].id)

        

    end
    data.mvp = temp
   

    dump(TopCompetitionCache.elitescore)

    if self._args.data then 
        self.totalText[1]:setString(g_tab("TAB_Stage",data.currank or 1 ,"s_StageName"))
        self.totalText[6]:setString(data.elitescore or 0)
    else
        self.totalText[1]:setString(g_tab("TAB_Stage",TopCompetitionCache.currank or 1,"s_StageName"))
        self.totalText[6]:setString(TopCompetitionCache.elitescore or 0)
    end
    self.totalText[2]:setString(g_tab("TAB_Stage",data.maxrank or 1,"s_StageName"))
    self.totalText[3]:setString(data.totalCount or 0)
    if not data.totalCount or  data.totalCount == 0  then
        self.totalText[4]:setString(0)
    else
        self.totalText[4]:setString(math.modf(data.totalWinCount / data.totalCount * 100).."%")
    end
    self.totalText[5]:setString(data.maxhurt or 0)
    self.totalText[7]:setString(data.maxscore or 0)
    self.totalText[8]:setString(data.seniorcount or 0)
    if not data.seniorcount or data.seniorcount == 0 then
        self.totalText[9]:setString(0) 
    else
         self.totalText[9]:setString(math.modf(data.seniorwin / data.seniorcount * 100) .."%") 
    end
    self.totalText[10]:setString(data.maxwin or 0)
    if data.rival and next(data.rival) and data.rival.headid ~= 0 and data.rival.headid then
        g_setPlayerIcon(self,self.total_Panel_player.Image_player_bg,data.rival.headid,data.rival.headframe,nil,data.rival.lv)
        local palyerData = {}
        palyerData.playerid = data.rival.id
        palyerData.serverinstance = data.rival.instance
        self.total_Panel_player.Image_player_bg.palyerData = palyerData
        self:addTouchEventListenerWithType(self.total_Panel_player.Image_player_bg, handler(self, self.openInfo))
        self.total_Panel_player.Text_zhanli_num:setString(data.rival.power)
        self.total_Panel_player.Text_player_name:setString(data.rival.name)
        self.total_Panel_player.Text_no_player:hide()
    else
        self.total_Panel_player.Image_player_bg:hide()
        self.total_Panel_player.Image_zhanli_bg:hide()
        self.total_Panel_player.Image_zhanli:hide()
        self.total_Panel_player.Text_zhanli_num:hide() 
        self.total_Panel_player.Text_player_name:hide()
        self.total_Panel_player.Text_no_player:show()
    end
    if data.mvp and next(data.mvp) and data.mvp.configid ~= 0 and data.mvp.configid then
        -- self.total_Panel_hero.Image_hero_bg:removeAllChildren()
        local nitem = G_ItemAll:icon({configid = data.mvp.configid,netData = data.mvp})

        self.total_Panel_hero.Image_hero_bg:addChild(nitem)
        -- self.total_Panel_hero.Panel_good_hero:show()
        self.total_Panel_hero.Text_hero_name:setString(g_tab("TAB_Hero",data.mvp.configid,"s_Name"))
        self.total_Panel_hero.Text_no_hero:hide()

    else
        self.total_Panel_hero.Panel_good_hero:hide()
        self.total_Panel_hero.Text_hero_name :hide()
        self.total_Panel_hero.Text_no_hero:show()
        self.total_Panel_hero.Image_hero_bg:hide()
    end
end

function UISupremeFightLevel:drawMatchLog()
    dump(self.selectRank)
    local str = string.sub(g_getStrById(3022),1,9)
    self.season_Text_total_title:setString(string.format(str, self.selectRank))
   
    dump(self.selectRank)
    
    local data = self.zhanji[self.selectRank]
    local maxseason = 1
    for i,v in ipairs(self.zhanji) do
        if v[11] == self.selectRank then
            data = v
            -- break
        end
        maxseason = math.max(v[11],maxseason)

    end
     if maxseason <= 1 then
        self.Button_left:hide()
        self.Button_right:hide()
    end
    -- dump(TopCompetitionCache.topRecord)
    dump(data)
    self.Panel_season:show()
    self.Panel_total:hide()
   if data then
        for i,v in ipairs(self.seasonText) do
            -- dump(data[i])

            if i == 1 or i == 2 then
                self.seasonText[i]:setString(g_tab("TAB_Stage",data[i],"s_StageName"))
            elseif i == 4 then
                self.seasonText[i]:setString(math.modf(data[i] / data[i-1] * 100) .. "%")
            elseif i == 6 then
                self.seasonText[i]:setString(TopCompetitionCache.elitescore)

            else
                self.seasonText[i]:setString(data[i])
            end
        end
    else
        for i,v in ipairs(self.seasonText) do
            if i == 1 or i == 2 then
                 self.seasonText[i]:setString(g_tab("TAB_Stage",TopCompetitionCache.currank,"s_StageName"))
            elseif i == 6 or i == 7 then
                self.seasonText[i]:setString(TopCompetitionCache.elitescore)
            else
                 self.seasonText[i]:setString(0)
            end
        end

    end
    local panret = self.season_Panel_player.Image_player_bg:getParent()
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
    if data then
        -- mvp英雄
        
        if next(data[13]) and data[13].configid ~= 0 and data[13].configid  then
            -- self.season_Panel_hero.Image_hero_bg:removeAllChildren()
            self:drawHero(1)
            local nitem = G_ItemAll:icon({configid = data[13].configid,netData = data[13]})
            self.season_Panel_hero.Image_hero_bg:addChild(nitem)
            self.season_Panel_hero.Text_hero_name:setString(g_tab("TAB_Hero",data[13].configid,"s_Name"))
            self.season_Panel_hero.Text_no_hero:hide()
        else
            self:drawHero(2)
            
        end

        -- 对手信息
        if next(data[12]) and data[12].headid ~= 0 and data[12].headid then

            self:drawPlayer(1)
            dump()
            g_setPlayerIcon(self,self.season_Panel_player.Image_player_bg,data[12].headid,data[12].headframe,nil,data[12].lv)
            local palyerData = {}
            palyerData.playerid = data[12].id
            palyerData.serverinstance = data[12].instance
            self.season_Panel_player.Image_player_bg.palyerData = palyerData
            self:addTouchEventListenerWithType(self.season_Panel_player.Image_player_bg, handler(self, self.openInfo))
            self.season_Panel_player.Text_zhanli_num:setString(data[12].power)
            self.season_Panel_player.Text_player_name:setString(data[12].name)
        else

           self:drawPlayer(2)
          
        end
    else
        self:drawHero(2)
        self:drawPlayer(2)
         
    end
end

function UISupremeFightLevel:drawHero(index)
    if index == 1 then
        self.season_Panel_hero.Image_hero_bg:show()
        self.season_Panel_hero.Panel_good_hero:show()
        self.season_Panel_hero.Text_hero_name :show()
        self.season_Panel_hero.Text_no_hero:hide()
    else
        self.season_Panel_hero.Image_hero_bg:hide()
        self.season_Panel_hero.Panel_good_hero:hide()
        self.season_Panel_hero.Text_hero_name :hide()
        self.season_Panel_hero.Text_no_hero:show()

    end

   
end

function UISupremeFightLevel:drawPlayer(index)
    if index == 1 then
        self.season_Panel_player.Image_player_bg:show()
        -- self.season_Panel_player.Panel_player:show()
        self.season_Panel_player.Image_zhanli_bg:show()
        self.season_Panel_player.Image_zhanli:show()
        self.season_Panel_player.Text_zhanli_num:show() 
        self.season_Panel_player.Text_player_name:show()
        self.season_Panel_player.Text_no_player:hide()
    else
        self.season_Panel_player.Image_player_bg:hide()
        -- self.season_Panel_player.Panel_player:hide()
        self.season_Panel_player.Image_zhanli_bg:hide()
        self.season_Panel_player.Image_zhanli:hide()
        self.season_Panel_player.Text_zhanli_num:hide() 
        self.season_Panel_player.Text_player_name:hide()
        self.season_Panel_player.Text_no_player:show()
    end
end

function UISupremeFightLevel:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            self.texts[i]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            self.texts[i]:setColor(cc.c3b(242,226,176 ))
		end
    end
end

function UISupremeFightLevel:openInfo(sender)
    g_look_other_player({id = sender.palyerData.playerid,serverinstance = sender.palyerData.serverinstance,linetype = 19})
end

function UISupremeFightLevel:share(sender) 

    g_openDlgWithName("UIVideoShareTips",nil,{data = self.zhanji , _type = 9,pos = sender:getWorldPosition()})
   
end

function UISupremeFightLevel:onMessage(msgid,reader)

end

return UISupremeFightLevel