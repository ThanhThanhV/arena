local UIMartialArtsChallenge = class("UIMartialArtsChallenge",UIBase)

function UIMartialArtsChallenge:onInit(  )
    self.csbPath = "res/ccs/UIMartialArtsChallenge.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    dump( self._args)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_64.png",self)
    local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
    reader.playerid = self._args.actorid  --
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
    self:hide()
    self.hero = {}
    self.Image_head = g_seekWidgetByName(self._root,"Image_head")
    self.BitmapFontLabel_vip = g_seekWidgetByName(self._root,"BitmapFontLabel_vip")
    self.Text_my_name = g_seekWidgetByName(self._root,"Text_my_name")
    self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")
    self.Text_guild = g_seekWidgetByName(self._root,"Text_guild")
    self.Text_power_num = g_seekWidgetByName(self._root,"Text_power_num")
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")

    self.pet = {}
    
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BATTLE_REQ,reader)
    for i=1,4 do
        local pet = g_seekWidgetByName(self._root,"Panel_pet_"..i)
        table.insert( self.pet,pet )
    end

    self.Button_quit = g_seekWidgetByName(self._root,"Button_quit",handler(self,self.defense)):hide()
    self.Button_switching = g_seekWidgetByName(self._root,"Button_switching",handler(self,self.challenge))
    self.Button_switching:setPositionX(self.nodes.Panel_action:getContentSize().width / 2)
    

    
end

function UIMartialArtsChallenge:drawUI( ... )
    self:show()
    self.Text_my_name:setString(self.hero.actor.serverid == 0 and self.hero.actor.name or string.format( g_getStrById(1164),self.hero.actor.serverid )..self.hero.actor.name )
    self.Text_rank:setString(string.format(g_getStrById(818),self.hero.actor.rank) )
    g_setPlayerIcon(self,self.Image_head,self.hero.actor.headid,self.hero.actor.frameid,nil,self.hero.actor.lv)
    self.Text_power_num:setString(self.hero.actor.power)
    -- if self.hero.actor.factionname == "" then
    --     self.Text_guild:setString(string.format( g_getStrById(1149), g_getStrById(517) ))
    -- else
        self.Text_guild:setString(string.format( g_getStrById(1149),self.hero.actor.factionname == "" and g_getStrById(517)  or self.hero.actor.factionname ))
    
    -- end
    self.BitmapFontLabel_vip:setString(g_checkShowSvip(self.hero.actor.vip or 0,1))
    if self.hero.actor.vip < 0 then
        self.BitmapFontLabel_vip:hide()
    end
    for i,v in ipairs(self.hero.hero) do
        
            
            local item = self.Panel_hero:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            item.data = v
            UIBase:addTouchEventListenerWithType(item,handler(self,self.openHeroAtt))
            self.ListView_hero:pushBackCustomItem(item)
        
    end
    if self.hero.reliefer then
        local v = self.hero.reliefer
        local item = self.Panel_hero:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v, reliefer = true})
        item:addChild(nitem)
        item.data = v
        UIBase:addTouchEventListenerWithType(item,handler(self,self.openHeroAtt))
        self.ListView_hero:pushBackCustomItem(item)
    end
end

function UIMartialArtsChallenge:openHeroAtt(sender)
    if self._args.playerid == 0 then
        g_showTipsById(1784)
        return 
    end
    g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = sender.data,item = self.hero.item,totem = self.hero.totem})
end

function UIMartialArtsChallenge:defense( )
    ZoneCache.zoneLook.fightvalue = self.hero.actor.power
    ZoneCache.zoneLook.rank = self.hero.actor.rank
    g_openDlgWithNameMore("UILine",DlgManager._ui,{
        _type = GameConst.FIGHT_TYPE_5002,
        line_type = 9,
        uifrom = 'UIMartialArtsChallenge',
        uifromParams = self._args,
        rightName = self.hero.actor.name
    })
    self:hide()
end

function UIMartialArtsChallenge:challenge( )
    if ZoneCache.count <= 0 then
        -- g_showTipsById(2089)
        local price = self:addPrice()
        g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(3157), 8002, price, ZoneCache.buyCount), function()
            if ZoneCache.buyCount > 0 then
                if price <= g_player.diamond then
                    g_manager:find("UIMartialArts").fightData = self._args
                    local reader = zone_pb.MSG_ZONE_ARENA_BUY_REQ()
                    reader.num = 1
                    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BUY_REQ,reader)
                else
                    g_showItemNotEnough(8002)
                end
            else
                g_showTipsById(2089)
            end
        end, nil, 1)
        return 
    end
    local reader = zone_pb.MSG_ZONE_ARENA_BATTLE_REQ()
    reader.rank = self.hero.actor.rank
    g_manager:find("UIMartialArts").fightData = self._args
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BATTLE_REQ,reader)
   
end

function UIMartialArtsChallenge:addPrice()
    local count = g_tab("TAB_Vip",19,"u_Configure")[1]
    local buyCount = count - ZoneCache.buyCount +1
    local price = 0
    local onePrice = g_tab("TAB_PurchaseTimes",13,"u_Price")

    for i=count - ZoneCache.buyCount +1 ,buyCount do
        if onePrice[i] then
            price = price + onePrice[i]
        else
            price = price + onePrice[#onePrice]
        end
    end

    return price
end
function UIMartialArtsChallenge:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            self.hero.actor = {}
            self.hero.actor.playerid = reader.actor.playerid
            self.hero.actor.name = reader.actor.name
            self.hero.actor.factionid = reader.actor.factionid
            self.hero.actor.vip = reader.actor.viplv
            self.hero.actor.factionname = reader.actor.factionname
            self.hero.actor.lv = reader.actor.lv
            self.hero.actor.headid = reader.actor.headid
            self.hero.actor.frameid = reader.actor.frameid
            self.hero.actor.title = reader.actor.title
            self.hero.actor.power = reader.actor.power
            self.hero.actor.praise = reader.actor.praise
            self.hero.actor.rank = reader.actor.rank
            self.hero.actor.serverid = reader.actor.serverid
            self.hero.actor.gender =reader.actor.gender
            self.hero.rank = reader.rank
            self.hero.power = 0
            self.hero.hero = {}
            for i,v in ipairs(reader.hero) do
                if v.id == reader.lineup.relieferid then
                    self.hero.reliefer = HeroCache.copyReaderData(v)
                else
                    table.insert( self.hero.hero, HeroCache.copyReaderData(v) )
                end
            end
            
            self.hero.item = {}
            for i,v in ipairs(reader.item) do
                local data = {}
                local data = {}
                data.id             = v.id          
                data.configid       = v.configid    
                data.count          = v.count       
                data.heroid         = v.heroid      
                data.prop           = {}
                if v.score then
                    data.score = v.score
                end
                for k,m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop,tempData)
                end
                data.skill          = {}
                for k,m in ipairs(v.skill) do
                    table.insert(data.skill,m)
                end
                data.ready_prop     = {}
                for k,m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop,tempData)
                end
                data.ready_skill    = {}
                for k,m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill,m)
                end
                table.insert( self.hero.item, data )
            end
            self.hero.totem = {}
            if reader.totem then
                for i,v in ipairs(reader.totem) do
                    local data = {}
                    data.configid = v.configid
                    data.lv = v.lv
                    data.grade = v.grade
                    data.heroid = v.heroid
                    table.insert( self.hero.totem, data )
                end
            end
            self:drawUI()
        end    
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_BATTLE_RESP then   
            if reader.returncode == 0 then
                -- ZoneCache.count = ZoneCache.count - 1
                -- ZoneCache.lastRank = ZoneCache.myRank
                -- ZoneCache.myRank = reader.rank
                -- dump( reader.rank)
                -- local data = {}
                -- for i,v in ipairs(reader.award) do
                --     local award = {}
                --     award.configid = v.configid
                --     award.count = v.count
                --     table.insert( data,award )
                -- end
                -- local battleData = UILine:getBattleData(reader)
                -- -- dump( battleData.def.name)
                -- battleData.def.configid = self.fightData.headid
                -- battleData.def.headframe = self.fightData.frameid
                -- FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5002, battleData.def.name, g_player.name, battleData.def.name, reader.award, {})
                -- FightCache.setBattleData(battleData,1,1)
                
                -- g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_5002,line_type = 1,reader = reader, battleData = battleData,fightdata = self.fightData,award = data})
            end
        -- self:close()
    end
end

return UIMartialArtsChallenge