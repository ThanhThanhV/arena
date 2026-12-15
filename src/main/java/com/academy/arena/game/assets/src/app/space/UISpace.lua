local UISpace = class("UISpace",UIBase)

function UISpace:onInit( ... )
    self.csbPath = "res/ccs/UISpace.csb"
    self:createNode()
    self.data = self._args.data
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root,"Text_lv_des")
    self.Text_my_lv = g_seekWidgetByName(self._root,"Text_my_lv")
    self.Text_my_lv:setString(g_player.lv)
    g_seekWidgetByName(self._root,"Text_guild_des")
    self.Text_my_guild = g_seekWidgetByName(self._root,"Text_my_guild")
    g_seekWidgetByName(self._root,"Image_2",handler(self,self.hideList))
    if string.find(FAXINGNAME,"obt") then
         self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.openGift))
    end
    if self.data then
        if self.data.factionid == 0 then
            self.Text_my_guild:setString(g_getStrById(517))
        else
            self.Text_my_guild:setString(self.data.factionname)    
        end
        
    else
        if GuildCache.myGuildData.id and GuildCache.myGuildData.id > 0 then
            for i,v in ipairs(GuildCache.guildList) do
                if GuildCache.myGuildData.id  == v.id then
                    self.Text_my_guild:setString(v.name)
                    break
                end
            end
        else
            self.Text_my_guild:setString(g_getStrById(517))
        end    
    end
    self.isFriend = false
    if self.data then
        for i,v in ipairs(FriendCache.myFriendData ) do
            if v.id == self.data.playerid then
                -- self.Text_add_friend:setString(g_getStrById(281))
                self.isFriend = true
                break
            end
        end
    end
    if self.data then
        g_seekWidgetByName(self._root,"Text_id"):setString(self.data.playerid)
    else
        g_seekWidgetByName(self._root,"Text_id"):setString(g_player.id)
    end
    self.Button_siliao = g_seekWidgetByName(self._root,"Button_siliao",handler(self,self.chat)):hide()
    self.Panel_head_change = g_seekWidgetByName(self._root,"Panel_head_change",handler(self,self.changeHead))

    self.Image_hero_head = g_seekWidgetByName(self._root,"Image_hero_head")
    -- UIBase:addTouchEventListenerWithType(self.Image_hero_head,,nil,1)
    -- self.Image_hero_head:setScale(0.9)
    if self.data then
        g_setPlayerIcon(self,self.Image_hero_head,self.data.headid,self.data.frameid)
        self.Panel_head_change:setEnabled(false)
    else
        g_setPlayerIcon(self,self.Image_hero_head,g_player.configid,g_player.head_frame)
    end
    self.Text_change_des = g_seekWidgetByName(self._root,"Text_change_des")
    self.Text_change_des:setLocalZOrder(2)
    self.Text_my_name = g_seekWidgetByName(self._root,"Text_my_name")
    if self.data then
        self.Text_my_name:setString(g_name_decode(self.data.name))
    else
        self.Text_my_name:setString(g_name_decode(g_player.name))
    end
    g_seekWidgetByName(self._root,"Text_dan_des")
    self.Text_my_dan = g_seekWidgetByName(self._root,"Text_my_dan")
    if TopCompetitionCache.currank then
        self.Text_my_dan:setString(g_tab("TAB_Stage",TopCompetitionCache.currank,"s_StageName"))
    else
        self.Text_my_dan:setString(g_getStrById(517))
    end
    g_seekWidgetByName(self._root,"Text_province_des")
    self.Text_province_show = g_seekWidgetByName(self._root,"Text_province_show")
    self.Text_region_des = g_seekWidgetByName(self._root,"Text_region_des")
    self.Text_region_show = g_seekWidgetByName(self._root,"Text_region_show")

    self.ProvinceId = g_player.province or 110000
    self.CityId = g_player.city or 110101
    if not LocalData.areaData[self.ProvinceId] then
        self.ProvinceId = 110000
    end

    if not LocalData.areaData[self.ProvinceId][self.CityId] then
        self.CityId = 110101
    end

    self.ListView_province_show = g_seekWidgetByName(self._root,"ListView_province_show")
    self.ListView_region_show = g_seekWidgetByName(self._root,"ListView_region_show")
    
    g_seekWidgetByName(self._root,"Panel_province")
    g_seekWidgetByName(self._root,"Panel_region")
    if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")  or FAXINGNAME == 'obt' or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "xmt5" then
        self.nodes.Panel_province:hide()
        self.nodes.Panel_region:hide()
    end
    self.Panel_region_show = g_seekWidgetByName(self._root,"Panel_region_show"):hide()
    self.Panel_province_show = g_seekWidgetByName(self._root,"Panel_province_show"):hide()
    -- dump(self.Panel_province_show:isVisible())
    -- dump(self.Panel_region_show:isVisible())
    self.Panel_touchPro = g_seekWidgetByName(self._root,"Panel_touchPro",handler(self,self.showProvince))
    self.Button_pull_down_1 = g_seekWidgetByName(self._root,"Button_pull_down_1",handler(self,self.showProvince))
    self.Button_pull_down_1.index = 1
    self.Button_pull_down_2 = g_seekWidgetByName(self._root,"Button_pull_down_2",handler(self,self.showProvince))
    self.Button_pull_down_2.index = 2
    self.Panel_touchRegion = g_seekWidgetByName(self._root,"Panel_touchRegion",handler(self,self.showProvince))
    self.Panel_touchPro.index = 1
    self.Panel_touchRegion.index = 2
    self.Button_risk_taking = g_seekWidgetByName(self._root,"Button_risk_taking",handler(self,self.changeTaking))
    self.Button_titles = g_seekWidgetByName(self._root,"Button_titles",handler(self,self.changeTitle))
    self.Button_system_setup = g_seekWidgetByName(self._root,"Button_system_setup",handler(self,self.openSetting))
    self.Button_name_change = g_seekWidgetByName(self._root,"Button_name_change",handler(self,self.changeName))
    self.Button_friend_add = g_seekWidgetByName(self._root,"Button_friend_add",handler(self,self.chat)):hide()
    self.Text_friend_add = g_seekWidgetByName(self._root,"Text_friend_add")
    self.Text_friend_add:setString(g_getStrById(285))
    g_seekWidgetByName(self._root,"Text_setup_des")

    self.Panel_region_select = g_seekWidgetByName(self._root,"Panel_region_select")
    self.Panel_hero_item = g_seekWidgetByName(self._root,"Panel_hero_item")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.ListView_hero_item = g_seekWidgetByName(self._root,"ListView_hero_item")

    local MyHostName = socket.dns.gethostname()
    local MyIP = socket.dns.toip(MyHostName)
    if self.data then
        self.Button_risk_taking:hide()
        self.Button_titles:hide()
        self.Button_system_setup:hide()
        self.Button_name_change:hide()
        self.Text_change_des:hide()
        self.Text_my_lv:setString(self.data.lv)
        self.Button_siliao:show()
        self.nodes.Panel_province:hide()
        self.nodes.Panel_region:hide()
        if self.isFriend then
            self.Button_siliao:show()
            self.Button_friend_add:hide()
        else
            self.Button_siliao:hide()
            self.Button_friend_add:show()
        end
    end

    self.provinceData = {}
    for k,v in pairs(LocalData.areaData) do
        local first = {}
        for k,m in pairs(v) do
            first = m
            break
        end
        table.insert(self.provinceData,first)
    end
    table.sort( self.provinceData, function ( a,b )
        return a.ProvinceId < b.ProvinceId
    end )
    if GAME_NAME == "xiyou" then
        self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openQuestion))
        self.Button_code = g_seekWidgetByName(self._root,"Button_code",handler(self,self.openCode))
    end
    self:updateCity()
    self:drawUI()
end
function UISpace:openGift(  )
    -- g_showTipsById(161)
    g_openDlgWithName("UISpaceCode")
end


function UISpace:openCode(  )
    -- g_showTipsById(161)
    g_openDlgWithName("UISpaceCode")
end

function UISpace:openQuestion( ... )
    g_openDlgWithName("UISpaceBug")
end

function UISpace:updateCity( ... )
    print("_+_++_+_++_+_+__+",self.ProvinceId,self.CityId)
    self.Text_province_show:setString(LocalData.areaData[self.ProvinceId][self.CityId].s_ProvinceName)
    self.Text_region_show:setString(LocalData.areaData[self.ProvinceId][self.CityId].s_CityName)
end

function UISpace:changePlayerName( name )
    if name then
        self.Text_my_name:setString(name)
    end
    
end

function UISpace:chat(  )
    local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
    if g_player.lv + GB_VALUE < self.data.lv then
        return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
    end
    if self.isFriend  then
        local chat = {}
        chat.chat = {}
        chat.chat.playerid = self.data.playerid	
        chat.chatPlayerId = self.data.playerid
        chat.chat.headid = self.data.headid
        chat.chat.headframe = self.data.frameid
        chat.chat.name	= self.data.name
        chat.chat.lv = self.data.lv				
        chat.chat.channel  = 5
        chat.chat.context = nil
        chat.chat.create_time = os.time()
        chat.chat.targerid =  self.data.playerid
        chat.chat.toplayerid = self.data.playerid 
        chat.name = self.data.name
        chat.playerid = self.data.playerid
        chat.chat.targername = self.data.name
        chat.chat.param = 0
        chat.chat.targerid =  self.data.playerid
        chat.chat.targerlv =  self.data.lv
        ChatCahe.addPrivateChatInfo(chat)
        local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
        if self.data.lv + GB_VALUE < self.data.lv then
            return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
        end
        self.data.id = self.data.playerid
        g_closeDlgWithName('UIChatAdd')
        if g_manager:find('UIChat') then
            -- g_manager:find('UIChat'):chatToSomebody(4, self.data)
            g_closeDlgWithName("UIChat")
            g_openDlgWithName("UIChat",nil,{index = 4,id = self.data})
        else
            g_openDlgWithName("UIChat",nil,{index = 4,id = self.data})
        end
        self:close()
    else
        local reader = nfriend_pb.MSG_NFRIEND_APPLY_REQ()
        reader.playerid = self.data.playerid
        reader.instance = self.data.instance
        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_APPLY_REQ,reader)
        -- g_showTipsById(808)
    end
    
end

function UISpace:drawUI( ... )
    if self.data then
        local heros = table.clone(self.data.hero)
        if self._args.isMangLine then
            heros = table.clone(self.data.LinueupLook[self._args.selectLines].hero)
        end
        table.sort(heros,function ( a,b )
            return g_sort_table_max(a,b,{"star","fight","configid"})
        end  )
        if self._args.isMangLine then
            local data = self.data.LinueupLook[self._args.selectLines]
            if data.reliefer and next(data.reliefer) and data.reliefer.configid > 0 then
                table.insert(heros, data.reliefer)
            end
        else
            if self.data.reliefer and self.data.reliefer.configid > 0 then
                table.insert(heros, self.data.reliefer)
            end
        end
        for i,v in ipairs(heros) do
            if v ~= 0 then
                local item = self.Panel_hero_item:clone()
                local nitem
                if self.data.reliefer and self.data.reliefer.configid == v.configid then
                    nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
                else
                    nitem = G_ItemAll:icon({configid = v.configid,netData = v})
                end
                item:addChild(nitem)
                UIBase:addTouchEventListenerWithType(item,function ( ... )
                    -- g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = v,item = self.data.item,totem = self.data.totem,exclusive = self._args.exclusive})
                    if self.data then
                        g_look_all_hero({id = self.data.playerid,serverinstance = self.data.instance,heroid = v.id})
                    else
                        g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{stand = HeroCache.StandData,heroData = v,item = self.data.item,totem = self.data.totem,exclusive = self._args.exclusive})
                    end
                end)
                self.ListView_hero_item:pushBackCustomItem(item)
            end
        end
    else
        local hero = {}
        local line = g_player.lineups[1][1]
        for i,v in ipairs(line.heroid) do
            if v~=0 then
                local data = HeroCache.getHeroInfo(v)
                table.insert( hero,data )
            end
        end
        table.sort(hero,function ( a,b )
            return g_sort_table_max(a,b,{"star","fight","configid"})
        end  )
         if line.relieferid > 0 then
            local data = HeroCache.getHeroInfo(line.relieferid)
            table.insert( hero,data )
        end
        for i,v in ipairs(hero) do
            -- if v ~= 0 then
                local data = v
                local item = self.Panel_hero_item:clone()
                local nitem
                if data.id == line.relieferid then
                    nitem = G_ItemAll:icon({configid = data.configid,netData = data,reliefer = true})
                else
                    nitem = G_ItemAll:icon({configid = data.configid,netData = data})
                end
                local nitem = 
                item:addChild(nitem)
                item.data = data
                UIBase:addTouchEventListenerWithType(item,handler(self,self.openHeroAtt))
                self.ListView_hero_item:pushBackCustomItem(item)
            -- end
        end
    end
   
end

function UISpace:hideList( ... )
    if self.Panel_province_show:isVisible() or self.Panel_region_show:isVisible() then
        self.Panel_province_show:setVisible(false)
        self.Panel_region_show:setVisible(false)
    end
end

function UISpace:changeHead()
    g_openDlgWithName("UISpaceFigure",DlgManager._border,{selectPage = 1})
end
function UISpace:showProvince(sender)
    if sender.index == 1 then
       self.Panel_province_show:setVisible(not self.Panel_province_show:isVisible())
    end
    if sender.index == 2 then
        self.Panel_region_show:setVisible(not self.Panel_region_show:isVisible())
    end
    self:drawList()
end

function UISpace:drawList( ... )

    self.ListView_province_show:removeAllItems()
    self.ListView_region_show:removeAllItems()
    -- dump(LocalData.areaData)

    for i,v in ipairs(self.provinceData) do          --省
        if v.ProvinceId == 0 then
        else
            local item = self.Panel_region_select:clone()
            local Text_region_name = g_seekWidgetByName(item,"Text_region_name")
            local Image_region_select = g_seekWidgetByName(item,"Image_region_select")
            if v.ProvinceId == self.ProvinceId then
                Image_region_select:show()
            else
                Image_region_select:hide()
            end
            -- item.ProvinceId = i
            Text_region_name:setString(v.s_ProvinceName)
            UIBase:addTouchEventListenerWithType(item,function ( ... )
                if self.ProvinceId == v.ProvinceId then
                else
                    self.ProvinceId = v.ProvinceId
                    local cityData = {}
                    for k,v in pairs(LocalData.areaData[self.ProvinceId]) do
                        table.insert(cityData,v)
                    end
                    table.sort( cityData, function ( a,b )
                        return a.CityId < b.CityId
                    end )
                    self.CityId = cityData[1].CityId
                    local reader = player_pb.MSG_PLAYER_SETCITY_REQ()
                    reader.province = self.ProvinceId
                    reader.city = self.CityId
                    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_SETCITY_REQ,reader)
                end
                
                self.Panel_province_show:setVisible(false)
                self.Panel_region_show:setVisible(false)
            end)
            self.ListView_province_show:pushBackCustomItem(item)
        end
    end

    local cityData = {}
    dump(LocalData.areaData[self.ProvinceId])
    for k,v in pairs(LocalData.areaData[self.ProvinceId]) do
        table.insert(cityData,v)
    end
    table.sort( cityData, function ( a,b )
        return a.CityId < b.CityId
    end )
dump(cityData)
    for i,v in ipairs(cityData) do      --市
        print("==============i",i)
        -- if v.CityId == 0 then
        -- else
            local item = self.Panel_region_select:clone()
            local Text_region_name = g_seekWidgetByName(item,"Text_region_name")
            local Image_region_select = g_seekWidgetByName(item,"Image_region_select")
            if v.CityId == self.CityId then
                Image_region_select:show()
            else
                Image_region_select:hide()
            end
            Text_region_name:setString(v.s_CityName)
            UIBase:addTouchEventListenerWithType(item,function ( ... )
                if self.CityId == v.CityId then
                else
                    self.CityId = v.CityId
                    local reader = player_pb.MSG_PLAYER_SETCITY_REQ()
                    reader.province = self.ProvinceId
                    reader.city = self.CityId
                    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_SETCITY_REQ,reader)
                end
                
                self.Panel_region_show:setVisible(false)
                self.Panel_province_show:setVisible(false)
            end)
            self.ListView_region_show:pushBackCustomItem(item)
        -- end
    end
end

function UISpace:changeTaking()
    if self.data then
        return 
    end
    g_openDlgWithName("UISpaceFigure",nil,{selectPage = 3})
end
function UISpace:changeTitle()
    if self.data then
        return 
    end
    g_openDlgWithName("UISpaceFigure",nil,{selectPage = 4})
end
function UISpace:openSetting()
    if self.data then
        return 
    end
    g_openDlgWithName("UISpaceSetUp")
end
function UISpace:changeName()
    if self.data then
        return 
    end
    g_openDlgWithName("UISpaceRename")
end
function UISpace:openHeroAtt(sender)
    g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{stand = HeroCache.StandData,heroData = sender.data,exclusive = self._args.exclusive})
end

function UISpace:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_RESP then
		if reader.returncode == 0 then
            g_setPlayerIcon(self,self.Image_hero_head,g_player.configid,g_player.head_frame)
        end
    elseif msgId ==  msg_pb.MSGID_PLAYER_APPEARANCE_DELETE_RESP then
        if reader.returncode == 0 then
            -- g_setPlayerIcon(self,self.Image_hero_head,g_player.configid,g_player.headframe)
        end
    elseif msgId == msg_pb.MSGID_PLAYER_CHANGENAME_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            
        end
    elseif msgId == msg_pb.MSGID_PLAYER_SETCITY_RESP then
        if reader.returncode == 0 then
            self.ProvinceId = reader.province
            self.CityId = reader.city
            self:updateCity()
        end
    end
end

return UISpace