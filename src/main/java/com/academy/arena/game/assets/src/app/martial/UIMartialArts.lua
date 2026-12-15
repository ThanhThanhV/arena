local UIMartialArts = class("UIMartialArts",UIBase)

function UIMartialArts:onInit()
    self.csbPath = "res/ccs/UIMartialArts.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

    self.PanelHero = {}
    self.week = os.date("%w",g_server_time)
    self.time = 0
    local time = self:FormatUnixTime2Date(g_server_time)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    self.time = g_server_time - newHour*3600 - newMin*60 - newSecond + 2*24*3600
    if tonumber(self.week) == 6 then
        local time = self:FormatUnixTime2Date(g_server_time)
        local newHour = time.hour
        local newMin = time.minute
        local newSecond = time.second
        self.time = g_server_time - newHour*3600 - newMin*60 - newSecond + 1*24*3600 + 1*23*3600
    end
    if tonumber(self.week) == 0 then
        local time = self:FormatUnixTime2Date(g_server_time)
        local newHour = time.hour
        local newMin = time.minute
        local newSecond = time.second
        self.time = g_server_time - newHour*3600 - newMin*60 - newSecond + 1*23*3600
    end
    self.refreshTime = 0
    self.isActiveOpen = false
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ) 
    if tonumber(self.week) == 6 or tonumber(self.week) == 0 then
        self.isActiveOpen = true
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)    
    else
        
    end

    
    self.randomHero = {}
    while( #self.randomHero < 5 )
    do
        local Heroid = g_tabSrc("TAB_RobotHeroTemp")[math.random(1,#g_tabSrc("TAB_RobotHeroTemp"))].Heroid
        local value = g_tab("TAB_Hero",Heroid)
        value.id = Heroid
        if not table.indexOf(self.randomHero,value) then
            table.insert( self.randomHero,value )
        end
    end

    for i=1,5 do
        local panel = g_seekWidgetByName(self._root,"Panel_hero_"..i)
        table.insert( self.PanelHero,panel )
    end
    -- dump(self.randomHero)
    self.Text_inform = g_seekWidgetByName(self._root,"Text_inform")

    self.Button_instr = g_seekWidgetByName(self._root,"Button_instr",handler(self,self.showTips))

    self.Button_king = g_seekWidgetByName(self._root,"Button_king",handler(self,self.kings))

    self.Button_log = g_seekWidgetByName(self._root,"Button_log",handler(self,self.logShow))

    self.Button_rewards = g_seekWidgetByName(self._root,"Button_rewards",handler(self,self.rewardShow))

    self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))

    self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))

    self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.refresh))

    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.onekeyChallenge))

    self.Button_line = g_seekWidgetByName(self._root,"Button_line",handler(self,self.openLine))

    self.Text_finish_time = g_seekWidgetByName(self._root,"Text_finish_time")
    self.Button_coins_add = g_seekWidgetByName(self._root,"Button_coins_add",handler(self,self.buyChallengeTimes))
    self.Text_finish = g_seekWidgetByName(self._root,"Text_finish")
    self.Text_challenge_num = g_seekWidgetByName(self._root,"Text_challenge_num")
    self.Text_residuals = g_seekWidgetByName(self._root,"Text_residuals")
    self.Text_20 = g_seekWidgetByName(self._root,"Text_20"):hide()
    if  self.isActiveOpen then
        self.Text_finish:setString(g_getStrById(823))
        self.Text_finish_time:setString(g_getLeaveTimeH(self.time - g_server_time))
        -- g_createRichLabelByCopy(self.Text_finish,string.format(g_getStrById(823),g_getLeaveTimeH(self.time - os.time())))
    else
        self.Text_finish:setString(g_getStrById(1689))
        self.Text_finish_time:hide()    
    end

    self.Image_coinitem = g_seekWidgetByName(self._root,"Image_coinitem")
    g_loadTextureByCode(self.Image_coinitem,"res/icon/Item/item_8036.png",self)
    self.Text_coinitem_num = g_seekWidgetByName(self._root,"Text_coinitem_num")
    self.Text_rankdes = g_seekWidgetByName(self._root,"Text_rankdes")
    self.Text_rankdes_num = g_seekWidgetByName(self._root,"Text_rankdes_num")

    self:addReddot(self.__cname, self.Button_king, -8, -8, ZoneCache.praiseRot, 1)
    -- self:addReddot(self.__cname,self.Button_log,-8, -8,)
    self:addReddot(self.__cname, self.Button_log, -8, -8, ZoneCache.reddotFightRecord, 1)

    self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, ZoneCache.shopReddot, 3)

    self:showReddot()

    self:updateRank()
    
    self:drawHero()

end

function UIMartialArts:closeUI( ... )
    self:close()
    if g_manager:find("UISeverFightMain") then
        
    else
        g_openDlgWithName("UISeverFightMain",DlgManager._ui)    

    end
end

function UIMartialArts:FormatUnixTime2Date(unixTime)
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


-- function UIMartialArts:update()
--     if not self.isActiveOpen and self.PanelHero[1] then
--         if tonumber(self.week) == 6 or tonumber(self.week) == 0 then
--             self.isActiveOpen = true
--             NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_INIT_REQ)
--         end
--     else
--         if self.time <= g_server_time then
--             self.Text_finish_time:setString(g_getStrById(1201))
--         else
--             self.Text_finish_time:setString(g_getLeaveTimeH(self.time - g_server_time))    
--         end
--     end
    
-- end

function UIMartialArts:updateRank()
    if ZoneCache.myRank == 0 then
        self.Text_rankdes_num:setString(g_getStrById(517))
    else
        if self.isActiveOpen then
            self.Text_rankdes_num:setString(ZoneCache.myRank)
        else
            self.Text_rankdes_num:setString(g_getStrById(517))    
        end
    end
    self.Text_coinitem_num:setString(0)

    self.Text_challenge_num:setString(g_getStrById(1263).. math.max(ZoneCache.count,0))
    self.Text_residuals:setString(g_getStrById(526)..ZoneCache.buyCount)
    self.Text_coinitem_num:setString(g_getBigNumString(ItemCache.getItemCount(8036)))
end

function UIMartialArts:drawHero()
    for i,v in ipairs(self.PanelHero) do
        local Panel_hero_hold = g_seekWidgetByName(v,"Panel_hero_hold",handler(self,self.openPlayerMessage)) 
        Panel_hero_hold:removeAllChildren() 
        local data = ZoneCache.ZoneChallengePlayer[i]
        Panel_hero_hold.data = data
        local Text_hero_lv = g_seekWidgetByName(v,"Text_hero_lv") 
        local Text_hero_no = g_seekWidgetByName(v,"Text_hero_no"):hide()
        local Panel_show = g_seekWidgetByName(v,"Panel_show") 
        local Text_hero_name = g_seekWidgetByName(v,"Text_hero_name") 
        local Text_hero_fight = g_seekWidgetByName(v,"Text_hero_fight")
        local Button_fight = g_seekWidgetByName(v,"Button_fight",handler(self,self.fight))
        Button_fight.data = data
        local Panel_no_open = g_seekWidgetByName(v,"Panel_no_open")
        local text_zwkq = g_seekWidgetByName(v,"text_zwkq")
        local text_kqsj = g_seekWidgetByName(v,"text_kqsj")
        text_zwkq:setString(g_getStrById(161))
        text_kqsj:setString(g_getStrById(1248))
        self:setPanelHero(Panel_hero_hold,i)
        
        if self.isActiveOpen and data then
            Panel_show:show()
            Panel_no_open:hide()
            Text_hero_lv:setString(string.format(g_getStrById(1293),data.rank))
            if data.servernick and data.servernick ~= '' then
                Text_hero_name:setString('['..data.servernick..']' ..data.name)
            else
                Text_hero_name:setString(data.name)
            end
            Text_hero_fight:setString(data.power)
        else
            Panel_no_open:show()
            Panel_show:hide()
            Text_hero_lv:setString(g_getStrById(624))
        end
        
    end
end


function UIMartialArts:setPanelHero(node,index)
    local data = nil
    data = node.data
    if not self.isActiveOpen or not data then
        data = self.randomHero[index]
        local heroBase = LocalData.getHeroBaseInfo(data.id, data.InitialStar).RoleShapesID
        local effect = GameEffect.createEffect(self,0, heroBase, nil, nil, false, true)
        effect:setScale(0.4)
        effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
        effect:setAnimation(0,"holdon",true)
        effect:addTo(node)
    else
        
        if data then
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.modelid), nil, nil, false, true)
            effect:setScale(0.4)
            effect:setPosition(cc.p(node:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(node)
    
        end
       
    end
end

function UIMartialArts:fight(sender)
    if not self.isActiveOpen then
        g_showTipsById(1248)
        return 
    end
    if self.time <= g_server_time then
        return g_showTipsById(3435)
    end
    if ZoneCache.count <= 0 then
        -- g_openTips(string.format( g_getStrById(312),g_getStrById(1543)  ))
        local price = self:addPrice()
        g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(3157), 8002, price, ZoneCache.buyCount ), function()
            if ZoneCache.buyCount > 0 then
                if price <= g_player.diamond then
                    self.fightData = sender.data
                    local reader = zone_pb.MSG_ZONE_ARENA_BUY_REQ()
                    reader.num = 1
                    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BUY_REQ,reader)
                else
                    -- g_openTips(string.format(g_getStrById(312), g_tab('TAB_Item', 8002, 's_Name')))
                    g_showItemNotEnough(8002)
                end
            else
                -- g_openTips(string.format( g_getStrById(312),g_getStrById(1543)  ))
                g_showTipsById(2089)
            end
        end, nil, 1)
        return 
    end    
    self.fightData = sender.data
    local reader = zone_pb.MSG_ZONE_ARENA_BATTLE_REQ()
    reader.rank = sender.data.rank
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BATTLE_REQ,reader)
end

function UIMartialArts:showTips()
    g_openDlgWithName("UIRule",nil,{64})
end

function UIMartialArts:kings()
    if #ZoneCache.ZoneMaininfo == 0 then
        g_showTipsById(660)
        return 
    end
    self.isShowTop = true
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_INIT_REQ)

    -- 
end

function UIMartialArts:logShow()
    g_openDlgWithName("UIMartialArtsReport")
end

function UIMartialArts:rewardShow()
    g_openDlgWithName("UIMartialArtsReward")
end

function UIMartialArts:openShop()
    -- g_openDlgWithName("UIMartialArtsShop")
    -- self:showReddot()
    PushManager.push()
    g_openDlgWithName("UIServerShop",nil,{shopId = 14})
end

function UIMartialArts:openRank()
    g_openDlgWithName("UIMartialArtsRank")
end

function UIMartialArts:openLine()
    g_openDlgWithName("UILine",DlgManager._ui,{_type = 0,line_type = 9,uifrom = 'UIMartialArts'})
end

function UIMartialArts:openPlayerMessage(sender)
    -- body
    if not self.isActiveOpen then
        g_showTipsById(1248)
        return 
    end
    -- if sender.data.playerid == 0 then
    --     g_showTipsById(1784)
    --     return 
    -- end
    if self.time <= g_server_time then
        return g_showTipsById(3435)
    end
    self.fightData = sender.data
    ZoneCache.zoneLook.argsfightdata = self.fightData
    g_openDlgWithName("UIMartialArtsChallenge",nil,sender.data)
end

function UIMartialArts:refresh()
    -- if not self.isActiveOpen then
    --     g_showTipsById(1248)
    --     return 
    -- end
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)
    self.refreshTime = g_server_time + g_tab("TAB_GlobleValue",10185,"Value")
    
end

function UIMartialArts:update( ... )
    if  self.refreshTime and self.refreshTime > 0  then
		if g_server_time - self.refreshTime < g_tab("TAB_GlobleValue",10185,"Value")  then
			self.nodes.Text_refresh:setString((self.refreshTime - g_server_time ).."s")
			g_gray(self.Button_refresh)
		else
			g_disGray(self.Button_refresh)
			self.nodes.Text_refresh:setString(g_getStrById(247))
			self.refreshTime = 0
		end
	end
    if self.time <= g_server_time then
        self.Text_finish_time:setString(g_getStrById(1201))
    else
        self.Text_finish_time:setString(g_getLeaveTimeH(self.time - g_server_time))    
    end
end

function UIMartialArts:onekeyChallenge()
    if not self.isActiveOpen then
        -- g_showTipsById(1248)
        g_openTips(g_getStrById(1248))
        return 
    end
    if ZoneCache.count <=0 then
        -- g_showTipsById()
        g_openTips(string.format( g_getStrById(312),g_getStrById(1543)  ))
        return 
    end
    self.fightData = nil
    g_openDlgWithName("UIMartialArtsBuy")
    
end

function UIMartialArts:addPrice()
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
function UIMartialArts:buyChallengeTimes( )
    if not self.isActiveOpen then
        g_showTipsById(1248)
        return 
    end
    if ZoneCache.buyCount == 0 then
        g_showTipsById(2168)
        return
    end
    g_openDlgWithName("UIMartialArtsSure")
end

function UIMartialArts:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_TARGET_RESP then
        if reader.returncode == 0 then
            self:drawHero()
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_AUTO_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:updateRank()
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_BATTLE_RESP then 
        if reader.returncode == 0 then
             -- printLog(reader)
            ZoneCache.count = ZoneCache.count - 1
            ZoneCache.lastRank = ZoneCache.myRank
            ZoneCache.myRank = reader.rank
            -- dump( reader.rank)
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                table.insert( data,award )
            end
            local battleData = UILine:getBattleData(reader)
            -- dump( battleData.def.name)
            battleData.award = data
            battleData.def.configid = self.fightData.headid
            battleData.def.headframe = self.fightData.frameid
            battleData.fightData = self.fightData
            battleData.fightdata = self.fightData
            if self.fightData.rank > g_tab("TAB_GlobleValue", 10395, "Value") then
                local args = {
                    fight_type = GameConst.FIGHT_TYPE_5002,
                    battleData = battleData,
                    award = data,
                    fight_des = battleData.def.name,
                    leftName = g_player.name,
                    rightName = battleData.def.name,
                    fightdata = self.fightData
                    -- fightdata = self.otherData.datalist[self.otherData.dataIndex],
                    -- datalist = self.otherData.datalist,
                    -- dataIndex = self.otherData.dataIndex,
                    -- battleids = self.otherData.battleids,
                    -- heroData = self.heroData
                    -- position = self.fightPosition,
                    -- planewar_g_type = self.g_type
                }
                g_openDlgWithName("UIMartialArtsWin", DlgManager._ui,args)
            else
                FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_5002, battleData.def.name, g_player.name, battleData.def.name, reader.award, {})
                FightCache.setBattleData(battleData,1,1)
                ZoneCache.zoneLook.argsfightdata = self.fightData
                self.fightData = nil
                if not g_manager:findMore('UILine', GameConst.FIGHT_TYPE_5002) then
                    g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5002,line_type = 1,reader = reader, battleData = battleData,fightdata = self.fightData,award = data})
                end
            end
            if g_manager:find("UIMartialArtsChallenge") then
                    g_closeDlgWithName("UIMartialArtsChallenge")
                end
            self:updateRank()
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_BUY_RESP then
        if  reader.returncode == 0 then
            self:updateRank()
            if self.fightData then
                local reader = zone_pb.MSG_ZONE_ARENA_BATTLE_REQ()
                reader.rank = self.fightData.rank
                NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BATTLE_REQ,reader)
            end
        end  
    -- elseif msgId == msg_pb.MSGID_ZONE_ARENA_INIT_RESP then
    --     if  reader.returncode == 0 then
    --         self:drawHero()
    --     end  
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_INIT_RESP then
        if    reader.returncode == 0 then
            if self.isShowTop then
                g_openDlgWithName("UIMartialArtsTop")
                self.isShowTop = false
            end
        end        
    end
end

return UIMartialArts