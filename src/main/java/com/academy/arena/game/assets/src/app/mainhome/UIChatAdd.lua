local UIChatAdd = class("UIChatAdd",UIBase)

function UIChatAdd:onInit()
    display.loadSpriteFrames(g_getdecode("res/plist/UISpace.plist"),g_getdecode("res/plist/UISpace.png"))
    self.csbPath = "res/ccs/UIChatAdd.csb"
	self:createNode()
    self.Panel_touth = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.data = self._args.data
    self.Button_add_friend = g_seekWidgetByName(self._root,"Button_add_friend",handler(self,self.addFriend))
    self.Text_add_friend = g_seekWidgetByName(self._root,"Text_add_friend")
    self.Button_sparring = g_seekWidgetByName(self._root,"Button_sparring",handler(self,self.sparring)):show()
    self.Button_blacklist = g_seekWidgetByName(self._root,"Button_blacklist",handler(self,self.addBlack)):show()
    self.Button_reporting = g_seekWidgetByName(self._root,"Button_reporting",handler(self,self.reporting))
    self.Button_sparring_0 = g_seekWidgetByName(self._root,"Button_sparring_0",handler(self,self.toPraviteChat))
    if GAME_NAME == "xiyou" then
        self.Button_sparring_0:hide()
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_176.png",self)
    self.Image_hero_head = g_seekWidgetByName(self._root,"Image_hero_head")
    self.Button_space = g_seekWidgetByName(self._root,"Button_space",handler(self,self.openSpace))
    self.Button_space.data = self.data
    self.Panel_touchPro = g_seekWidgetByName(self._root,"Panel_touchPro",handler(self,self.showLines))
    self.nodes.Panel_province_show:hide()
    self.power = g_seekWidgetByName(self._root,"power")
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.vip = g_seekWidgetByName(self._root,"vip")
    self.vip:setString(g_checkShowSvip(self.data.viplv,1))
    -- if self.data.viplv and self.data.viplv < 0 then
    --     -- self.vip:setString("  ")
    --     -- self.nodes.Image_vip:hide()
    --     self.nodes.Text_player_name:setPositionX(190)
    -- end
    -- if self.data.viplv and (self.data.viplv >= 10 or self.data.viplv < 0) then
    --     self.Text_player_name:setPositionX(self.Text_player_name:getPositionX()+10)
    -- end

    if (g_player.serverid ~= self.data.serverid or g_player.toWord) and self.data.server_title then
        self.Text_player_name:setString(string.format("(%s)%s",self.data.server_title,g_name_decode(self.data.name)))
    else
        self.Text_player_name:setString(g_name_decode(self.data.name))
    end
    g_setPlayerIcon(self,self.Image_hero_head,self.data.headid,self.data.frameid,nil,self.data.lv)
    self.Text_segment_des = g_seekWidgetByName(self._root,"Text_segment_des")
    self.Panel_help_effect = g_seekWidgetByName(self._root,"Panel_help_effect"):show()
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    if self.data.toprank and self.data.toprank > 0 then
        self.Text_segment_des:setString(g_tab("TAB_Stage",math.min(#g_tabSrc("TAB_Stage"), self.data.toprank),"s_StageName"))
    end
    self.Text_guild_des = g_seekWidgetByName(self._root,"Text_guild_des")
    if self.data.factionid ~= 0 then
        self.Text_guild_des:setString(g_name_decode(self.data.factionname))
    else
        self.Text_guild_des:setString(g_getStrById(517))
    end

    if self._args.linedes  then
        self.nodes.Text_des_1:setString(self._args.linedes)
    end
    
    self.isFriend = false
    for i,v in ipairs(FriendCache.myFriendData ) do
        if v.id == self.data.playerid then
            print("+++++++++++++++++++")
            self.Text_add_friend:setString(g_getStrById(281))
            self.isFriend = true
            break
        end
    end
    g_gray(self.Button_reporting)
    if self.data.playerid == g_player.id or self.data.instance ~= g_player.instance or self._args.notpk then
        self.Button_add_friend:hide()
        self.Button_sparring:hide()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
    end
    if self.data.playerid ~= g_player.id and self.data.instance ~= g_player.instance then
        self.Button_add_friend:hide()
        self.Button_sparring:show()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
        -- self.Button_sparring:setPositionX(600)
    end
    if self.data.instance == g_player.instance and self.data.playerid ~= g_player.id then
        self.Button_add_friend:show()
        self.Button_sparring:show()
        self.Button_blacklist:show()
        self.Button_reporting:show()
        self.Button_space:show()
    end
    if self.data.playerid == g_player.id then
        self.Button_add_friend:hide()
        self.Button_sparring:hide()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
    end


    if self._args.showpk and self.data.playerid ~= g_player.id then
        self.Button_add_friend:hide()
        self.Button_sparring:show()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
        -- self.Button_sparring:setPositionX(600)
    end
    if self.data.playerid == 0 then
        g_gray(self.Button_sparring)
        g_gray(self.Button_blacklist)
        g_gray(self.Button_reporting)
        g_gray(self.Button_add_friend)
        g_gray(self.Button_space)
    end
    local effect = GameEffect.createEffect(self,0, g_Modelid(self.data.modelid), nil, nil, false, true)
    effect:setScale(0.7)
    effect:setPosition(cc.p(self.nodes.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.nodes.Panel_hero_effect)
    
    if self.data.titleid and self.data.titleid ~= 0 then
        g_loadTextureByCode(self.nodes.Image_honor,"res/icon/Honor/honor_"..g_tab("TAB_RoleTitle",self.data.titleid,"TitlesIcon")..".png",self)
    else
        self.nodes.Image_honor:hide()
    end
    self.lines = {1,6,9,15,19,35}
    self.des = {966,1020,1027,2351,2930,4302}
    self.selectLines = 1
    self:drawUI()
    self:drawSelectLine()
end

function UIChatAdd:drawUI()
    local data = nil
    if self._args.isMangLine then
        if self.data.LinueupLook and self.data.LinueupLook[self.selectLines] then
        else
            self.selectLines = 1
            for i,v in pairs(self.lines) do
                if self.data.LinueupLook and self.data.LinueupLook[v] then
                    self.selectLines = v
                    break
                end
            end
        end
        -- self.power:setString(self.data.LinueupLook[self.selectLines].power)
        data = self.data.LinueupLook[self.selectLines]
    else
        data = self.data
    end
    self.power:setString(data.power)
    self.Playerdata = data
    --绘制英雄
    self:drawHeros(self.Playerdata)
    --绘制神器
    self:drawMagic(self.Playerdata)
    --绘制应援
    self:drawHearten(self.Playerdata)
    --绘制载具
    self:drawVehicle(self.Playerdata)
    --绘制决斗盘
    self:drawDueldisk(self.Playerdata)
end

function UIChatAdd:showLines()
    self.nodes.Panel_province_show:setVisible(not self.nodes.Panel_province_show:isVisible())
    self:drawSelectLine()
end

function UIChatAdd:drawSelectLine()
    self.nodes.ListView_province_show:removeAllItems()
    -- self.nodes.Panel_province_list
    self.Panel_list = {}
    for i,v in ipairs(self.lines) do
        if (i >= 2 and not self._args.isMangLine) or (self.data.LinueupLook and not self.data.LinueupLook[v]) then
        else
            local line = self.nodes.Panel_province_list:clone()
            line.index = v
            line.desIndex = i
            local Image_76 = g_seekWidgetByName(line,"Image_76"):hide()
            if v == self.selectLines then
                Image_76:show()
                self.nodes.Text_des_1:setString(g_getStrById(self.des[i]))
            end
            local Text_province_list = g_seekWidgetByName(line,"Text_province_list")
            Text_province_list:setString(g_getStrById(self.des[i]))
            UIBase:addTouchEventListenerWithType(line,handler(self,self.updateLine))
            table.insert(self.Panel_list,line)
            self.nodes.ListView_province_show:pushBackCustomItem(line)
        end

    end
end

function UIChatAdd:updateLine(sender)
    for i,v in ipairs(self.Panel_list) do
        if v.index == sender.index then
            g_seekWidgetByName(v,"Image_76"):show()
            self.selectLines = v.index
            self.nodes.Panel_province_show:hide()
            self.nodes.Text_des_1:setString(g_getStrById( self.des[v.desIndex]))
            self:drawUI()
        else
            g_seekWidgetByName(v,"Image_76"):hide()
        end
    end
end

function UIChatAdd:drawHeros(data)
    local heros = table.clone(data.hero)
    table.sort(heros,function ( a,b )
        return g_sort_table_max(a,b,{"star","fight","configid"})
    end  )
    if data.reliefer and next(data.reliefer) and data.reliefer.configid > 0 then
        table.insert(heros, data.reliefer)
    end
    self.nodes.ListView_hero:removeAllChildren()
    for i,v in ipairs(heros) do
        local Panel_hero_show = self.nodes.Panel_hero_show:clone()
        local nitem
        if data.reliefer and data.reliefer.configid == v.configid then
            nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
        else
            nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        end
        Panel_hero_show:addChild(nitem)
        UIBase:addTouchEventListenerWithType(Panel_hero_show,function ( sender )
            if data.playerid == 0 then
                g_showTipsById(1784)
                return 
            end
            local args = {
                heroData = v,
                item = data.item,
                totem = data.totem,
                tricklist = data.tricklist,
                exclusive = data.exclusives, 
                hallows = data.hallows,
                stand   = data.stand
            }
            -- g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,args)
            -- self.selectHeroId = v.id
            if self._args.isMangLine then
                g_look_all_hero({id = self.data.playerid,serverinstance = self.data.instance,heroid = v.id})
            else
                g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,args)
            end
        end)
        self.nodes.ListView_hero:pushBackCustomItem(Panel_hero_show)
    end
end

function UIChatAdd:drawMagic(data)
    local magic = self.nodes.Panel_item:clone()
    local Text_item_num = g_seekWidgetByName(magic,"Text_item_num")
    local Image_item_magic = g_seekWidgetByName(magic,"Image_item")
    local Image_no_item_magic = g_seekWidgetByName(magic,"Image_no_item"):hide()
    local Image_huan_magic = g_seekWidgetByName(magic,"Image_huan"):hide()
    local Image_item_bg_magic = g_seekWidgetByName(magic,"Image_item_bg")
    local Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    magic:setPosition(0,0)
    if data.artifact and data.artifact.configid and data.artifact.configid ~= 0 then
        local artInfo = table.clone(data.artifactblessreopen)
        artInfo.configid = data.artifact.configid
        local param = {
            artifactblessreopen = artInfo
        }
        UIBase:addTouchEventListenerWithType(magic,function()
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{g_tab("TAB_Artifact",data.artifact.configid, 'Skill'),data.artifact.skilllv,nil,nil,nil,nil,nil,param})
        end)
        Text_item_num:setString(data.artifact.skilllv)
        Text_des_3:setString(string.format(g_getStrById(4279),data.artifact.lv) )
        Image_item_bg_magic:loadTexture("quality_bg_" .. g_tab("TAB_Artifact",data.artifact.configid, 'Quality') .. ".png",1)
        
        if not data.artifact.skinid or data.artifact.skinid == 0 then
            g_loadTextureByCode(Image_item_magic,"res/icon/Magic/magic_".. g_tab("TAB_Artifact",data.artifact.configid,"Icon")..".png",self)
        else
            local skinData = g_tab("TAB_ArtifactTrans",data.artifact.skinid)
            g_loadTextureByCode(Image_item_magic,"res/icon/Magic/magic_"..skinData.Icon..".png",self)
        end
    else
        Text_des_3:setString(g_getStrById(6))
        Text_item_num:hide()
        Image_item_magic:hide()
        Image_no_item_magic:show()
        Image_item_bg_magic:show()
    end
    self.nodes.Panel_magic:addChild(magic)
end

function UIChatAdd:drawHearten(data)
    local hearten = self.nodes.Panel_item:clone()
    local Image_item_hearten = g_seekWidgetByName(hearten,"Image_item")
    local Image_no_item_hearten = g_seekWidgetByName(hearten,"Image_no_item"):hide()
    local Image_huan_hearten = g_seekWidgetByName(hearten,"Image_huan"):hide()
    local Image_item_bg_hearten = g_seekWidgetByName(hearten,"Image_item_bg")
    local Text_item_num = g_seekWidgetByName(hearten,"Text_item_num")
    local Text_des_4 = g_seekWidgetByName(self._root,"Text_des_4")
    dump(data.hearten)
    hearten:setPosition(0,0)
    if data.hearten and data.hearten ~= 0 and data.hearten.configid and data.hearten.configid ~= 0 then
        UIBase:addTouchEventListenerWithType(hearten,function()
            for i,v in ipairs(g_tabSrc('TAB_HeartenSkill')) do
                if v.GroupID == g_tab('TAB_Hearten', data.hearten.configid, 'Skill') and v.Level == data.hearten.skilllv then
                    self.heartSkill = v
                    break
                end
            end
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level].id,  data.hearten.skilllv, 999})
        end)
        Text_item_num:setString(data.hearten.skilllv)
        Text_des_4:setString(string.format(g_getStrById(4280),data.hearten.lv))
        Image_item_bg_hearten:loadTexture("quality_bg_" .. g_tab("TAB_Hearten",data.hearten.configid, 'Quality') .. ".png",1)
        g_loadTextureByCode(Image_item_hearten, 'res/icon/Support/support_head_'..g_tab('TAB_Hearten', data.hearten.configid, 'Icon')..'.png',self)
    else
        Text_des_4:setString(g_getStrById(18))
        Text_item_num:hide()
        Image_item_hearten:hide()
        Image_no_item_hearten:show()
        Image_item_bg_hearten:show()
    end
    self.nodes.Panel_support:addChild(hearten)
end

function UIChatAdd:drawVehicle(data)
    g_seekWidgetByName(self.nodes.Panel_help,"Image_help_skill"):hide()
    self.Image_9 = g_seekWidgetByName(self._root,"Image_9"):hide()
    local Image_help_title_bg = g_seekWidgetByName(self._root,"Image_help_title_bg"):hide()
    if data.vehicle and data.vehicle.reform_level ~= 0 then
        local info = supportVehicleCache.getSupportVehicleReformLv(data.vehicle.reform_level)
        self.Image_9:show()
        Image_help_title_bg:show()
        dump(data.vehicle)
        local Text_help_name = g_seekWidgetByName(self.nodes.Panel_help,"Text_help_name")
        local Text_help_level = g_seekWidgetByName(self.nodes.Panel_help,"Text_help_level")
        Text_help_name:setString(info.s_Name)
        Text_help_level:setString(string.format(g_getStrById(3759), data.vehicle.streng_level))
        local effect  = GameEffect.createEffect(self,4,info.ModelID,nil,nil,false,false)
        -- local effect = GameEffect.createEffect(self,4,160,nil,nil,false,true)
        effect:setAnimation(0, "holdon", true)
        effect:setScale(0.4)
        effect:setPosition(cc.p(self.Panel_help_effect:getContentSize().width/2,self.Panel_help_effect:getContentSize().height/2))
        effect:addTo(self.Panel_help_effect)
    end
end

function UIChatAdd:drawDueldisk(data)
    if data.dueldisk and data.dueldisk.hole then
        self.Text_des_2:setString(g_getStrById(3339)..(data.dueldisk.lv or 0).."("..g_getStrById(21).. data.dueldisk.breaklv ..")")
        self.nodes.ListView_duel_card:stopAllActions()
        self.nodes.ListView_duel_card:removeAllChildren()
        for i=1,4 do
            local v = data.dueldisk.hole[i] or 0
            dump(v)
            if v and v ~= 0 then
                local Panel_item = self.nodes.Panel_hero_show:clone()
                UIBase:addTouchEventListenerWithType(Panel_item,function()
                    -- g_openDlgWithName("UITipsDuelCard",DlgManager._tips, {data = {configid = v}, hidetabs = true})

                end)
                
                local edata =  g_tab('TAB_DuelCard', v) 
                g_showItemTips(Panel_item, {configid = edata.Item})
                local gitem = G_ItemAll:icon({configid = edata.Item})
                Panel_item:addChild(gitem)
                self.nodes.ListView_duel_card:pushBackCustomItem(Panel_item)
            else
                local Panel_item = self.nodes.Panel_hero_show:clone()
                local edata =  g_tab('TAB_DuelCard', 1110) 
                local gitem = G_ItemAll:icon({configid = edata.Item})
                gitem.nodes.Image_icon:hide()
                gitem.nodes.Panel_duelcard:hide()
                gitem.nodes.Image_bg:loadTexture("quality_bg_0.png",1)
                gitem.nodes.Image_lock_0:show()
                Panel_item:addChild(gitem)
                self.nodes.ListView_duel_card:pushBackCustomItem(Panel_item)
            end
        end
    else
        self.nodes.ListView_duel_card:stopAllActions()
        self.nodes.ListView_duel_card:removeAllChildren()
        self.Text_des_2:setString(g_getStrById(3339)..(0).."("..g_getStrById(21).. (0) ..")")
        for i=1,4 do
            local Panel_item = self.nodes.Panel_hero_show:clone()
            local edata =  g_tab('TAB_DuelCard', 1110) 
            local gitem = G_ItemAll:icon({configid = edata.Item})
            gitem.nodes.Image_icon:hide()
            gitem.nodes.Panel_duelcard:hide()
            gitem.nodes.Image_bg:loadTexture("quality_bg_0.png",1)
            gitem.nodes.Image_lock_0:show()
            Panel_item:addChild(gitem)
            self.nodes.ListView_duel_card:pushBackCustomItem(Panel_item)
        end
    end
end

function UIChatAdd:toPraviteChat( ... )
    g_openDlgWithName("UIChat"):selectPrivatePlayer(self.data.playerid)
end

function UIChatAdd:openSpace(sender)
    local data = sender
    if self.data.playerid == g_player.id then
        g_showTipsById(2090)
        return
    end
    g_openDlgWithName("UISpace",DlgManager._border,{data = self.data,exclusive = self.Playerdata.exclusives,isMangLine = self._args.isMangLine,selectLines = self.selectLines})
end

function UIChatAdd:addFriend()
    local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
    if g_player.lv + GB_VALUE < self.data.lv and  self.isFriend then
        return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
    end
    if self.isFriend then
        local chat = {}
        chat.chat = {}
        chat.chat.playerid = self.data.playerid	
        chat.chatPlayerId = self.data.playerid
        chat.chat.headid = self.data.headid
        chat.chat.headframe = self.data.frameid
        chat.chat.name	= g_name_decode(self.data.name)
        chat.chat.lv = self.data.lv				
        chat.chat.channel  = 5
        chat.chat.context = nil
        chat.chat.create_time = os.time()
        chat.chat.targerid =  self.data.playerid
        chat.chat.toplayerid = self.data.playerid 
        chat.name = g_name_decode(self.data.name)
        chat.playerid = self.data.playerid
        chat.chat.targername = g_name_decode(self.data.name)
        chat.chat.param = 0
        chat.chat.targerid =  self.data.playerid
        chat.chat.targerlv =  self.data.lv
        ChatCahe.addPrivateChatInfo(chat)
        local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
        if self.data.lv + GB_VALUE < self.data.lv then
            return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
        end
        self.data.id = self.data.playerid
        g_closeDlgWithName("UIChat")
        g_openDlgWithName("UIChat",nil,{index = 4,id = self.data})
        self:close()
        return 
    end
    if self.data.playerid ~= 0 then
        local maxAppNum = g_tab("TAB_GlobleValue",118,"Value")
        if #FriendCache.myFriendData  >= g_tab("TAB_GlobleValue",116,"Value") then
            g_showTipsById(1886)
            return 
        end
        if g_player.friend_apply_count >= maxAppNum then
            g_showTipsById(1885)
            return
        end
        local reader = nfriend_pb.MSG_NFRIEND_APPLY_REQ()
        reader.playerid = self.data.playerid
        reader.instance = self.data.instance
        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_APPLY_REQ,reader)
        for i,v in ipairs(FriendCache.myBlackList) do
            if v.id ==self.data.playerid  then
                return 
            end
        end
        
    else
        g_showTipsById(808)
    end
    
end

function UIChatAdd:sparring()
    -- local reader = player_pb.MSG_PLAYER_PLAY_REQ()
    
    -- reader.playerid = self.data.playerid
    -- reader.instance = self.data.instance
    -- reader.linetype = self.data.linetype
    -- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_REQ,reader)
    local linetype = 35
    if  self:islinehasHero(35) then
    else
        return g_openTips(g_getStrById(4333))
    end
    local reader = player_pb.MSG_PLAYER_PLAY_REQ()
    reader.playerid = self.data.playerid
    reader.instance = self.data.instance
    reader.linetype = linetype
    reader.tar_linetype = self.selectLines
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_REQ,reader)
end

function UIChatAdd:islinehasHero(type)
    local  ishasHreo = {}
    for i,v in ipairs(g_player.lineups[type]) do
        local isHero = false
        for _i,_v in ipairs(v.heroid) do
            if _v ~= 0 then
                isHero = true
            end
        end
        ishasHreo[i] = isHero
    end
    local count = 0 
    for i,v in ipairs(ishasHreo) do
        if v then
            count = count + 1
        end
    end
    return count >= #ishasHreo

end

function UIChatAdd:addBlack()
    g_openDlgWithName("UISureAgain", DlgManager._border):setData(string.format(g_getStrById(2174), self.data.name), function( ... )
        local reader = nfriend_pb.MSG_NFRIEND_ADD_BLACK_REQ()
        dump(self.data)
        reader.playerid = self.data.playerid
        reader.name      = self.data.name
        reader.configid  = self.data.modelid
        reader.headframe = self.data.frameid
        reader.headid    = self.data.headid
        reader.lv        = self.data.lv
        reader.power     = self.Playerdata.power
        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_ADD_BLACK_REQ,reader)
    end)
end
function UIChatAdd:reporting()
    
end

function UIChatAdd:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_PLAYER_PLAY_RESP then
        -- printLog(reader)
        if reader.returncode == 0 then
            local battleData = UILine:getBattleData(reader)
            FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_100, self.data.name, g_player.name, self.data.name, reader.award, {})
            FightCache.setBattleData(battleData,1,1)
            
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_100,line_type = 35,reader = reader, battleData = battleData})
            self:close()
            g_closeDlgWithName('UIChat')
            g_closeDlgWithName('UIChatAdd')
            g_closeDlgWithName('UIFightRank')
            if g_main_chat and g_main_chat.show then
                g_main_chat:show()
            end

            if g_manager:find("UIArenaHighRank") then
               g_manager:find("UIArenaHighRank"):hide()
            end

            if g_manager:find("UILevelRank") then
                g_manager:find("UILevelRank"):hide()
            end
            if g_manager:find("UIAdventureTrialRank") then
                g_manager:find("UIAdventureTrialRank"):hide()
            end

            if g_manager:find("UIGuildRank") then
                g_manager:find("UIGuildRank"):hide()
            end

            if g_manager:find("UIMazeRank") then
                g_manager:find("UIMazeRank"):hide()
            end

            if g_manager:find("UIGuildWarRank") then
                g_manager:find("UIGuildWarRank"):hide()
            end

            g_closeDlgWithName("UIRankReward")

        end
    elseif msgId == msg_pb.MSGID_NFRIEND_ADD_BLACK_RESP then
        if    reader.returncode == 0 then
            self:close()
            g_showTipsById(750)
        end    
    end
end

return UIChatAdd