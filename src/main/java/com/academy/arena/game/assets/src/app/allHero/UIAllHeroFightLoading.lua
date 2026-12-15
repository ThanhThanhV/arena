local UIAllHeroFightLoading = class("UIAllHeroFightLoading",UIBase)

function UIAllHeroFightLoading:onInit()
    self.csbPath = "res/ccs/UIAllHeroFightLoading.csb"
    self:createNode()
    -- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")

    self.Panel_player = g_seekWidgetByName(self._root,"Panel_player")
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.Image_bg_3 = g_seekWidgetByName(self._root,"Image_bg_3")
    self.Image_item = g_seekWidgetByName(self._root,"Image_item")
    self.Text_level_name = g_seekWidgetByName(self._root,"Text_level_name")
    self.Image_loading = g_seekWidgetByName(self._root,"Image_loading")
    self.Image_success = g_seekWidgetByName(self._root,"Image_success"):hide()
    self.entertime = g_server_time
    self.arenaData = g_tab("TAB_NationalArena",CompetitionCache.getMyRank())
    g_loadTextureByCode(self.Image_item,"res/icon/UIAllHeroFight/allherofight_"..self.arenaData.ShowPic..".png",self)
    self.Text_level_name:setString(self.arenaData.s_Name)
    self.image = {
        "herocutsee_145111.png",
        "herocutsee_225131.png",
        "herocutsee_315121.png",
        "herocutsee_325161.png",
        "herocutsee_345091.png",
        "herocutsee_445071.png",
        "herocutsee_515081.png",
        "herocutsee_525101.png",
        "herocutsee_525131.png",
        "herocutsee_545061.png"
    }
    self.imageIndex = 0
    self.Text_player_name:setString(self:roleName())

    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_MATCHING_REQ)
    self:drawUI()
end

function UIAllHeroFightLoading:drawUI()
    self.headFram = {}
    for i,v in ipairs(g_tabSrc("TAB_RoleHeadFrame")) do
        if v.UseShow ~= 0 then
            table.insert( self.headFram, v )
        end
    end
    self:setbg()
end

function UIAllHeroFightLoading:setbg( ... )
    self:delayFunc(function(  )
        self:setHeroBg()
    end,0.2)
end

function UIAllHeroFightLoading:roleName()
	self.data = g_tabSrc("TAB_RandomName")
	self.fristName = self.data[math.random( 1,#self.data )].s_FirstName
	if self.selectIndex == 1 then
		self.lastName = self.data[math.random( 1,#self.data )].s_LastName
	else
		self.lastName = self.data[math.random( 1,#self.data )].s_GirlLastName
	end
	return self.fristName..self.lastName
end

function UIAllHeroFightLoading:setHeroBg()
    if self.stopName  then
        return 
    end
    local Heroid = g_tabSrc("TAB_Hero")[math.random(1,#g_tabSrc("TAB_Hero"))].id
    local picId = 0
    for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
        if Heroid == v.HeroId then
            picId = v.PictureID
            break
        end
    end
    local index  = math.random( 1,#self.image )
    if self.stopName  then
        return 
    end
    local headId = math.random( 1,#g_tabSrc("TAB_RoleHead") )
    self.Text_player_name:setString(self:roleName())
    g_loadTextureByCode(self.Image_hero,"res/icon/HeroCutSee/"..self.image[index],self)
  
    g_setPlayerIcon(self,self.Panel_player,g_tabSrc("TAB_RoleHead")[math.random( 1,#g_tabSrc("TAB_RoleHead") )].id, self.headFram[math.random( 1,# self.headFram)].id,math.random( 50,120 ))
    self:setbg()
end

function UIAllHeroFightLoading:update()
    if g_server_time - self.entertime >= g_tab("TAB_GlobleValue",10238,"Value") then
        self.entertime = g_server_time
        if self.matched then
            self.Image_loading:hide()
            self.Image_success:show()
            self.stopName = true
            self.Text_player_name:setString(CompetitionCache.RivalInfo.info.actor.name)
            print(CompetitionCache.RivalInfo.info.actor.name)
            local yourdata = g_tab("TAB_NationalArena",CompetitionCache.getMyRank(CompetitionCache.RivalInfo.info.score))
            g_loadTextureByCode(self.Image_item,"res/icon/UIAllHeroFight/allherofight_"..yourdata.ShowPic..".png",self)
            self.Text_level_name:setString(yourdata.s_Name)
            g_setPlayerIcon(self,self.Panel_player,CompetitionCache.RivalInfo.info.actor.headid,CompetitionCache.RivalInfo.info.actor.frameid,CompetitionCache.RivalInfo.info.actor.lv)

            self:delayFunc(function ( ... )
                g_closeDlgWithName("UIAllHeroFightNow")
                g_openDlgWithName('UIAllHeroFightNow')
                self:close()
            end,0.5)
           
        end
    end
end

function UIAllHeroFightLoading:onMessage(msgId,reader)

    if msgId == msg_pb.MSGID_COMPETITION_MATCHING_RESP then
        if reader.returncode == 0 then
            self.matched = true
            -- self:drawUI()
        end
    end
    
end

return UIAllHeroFightLoading