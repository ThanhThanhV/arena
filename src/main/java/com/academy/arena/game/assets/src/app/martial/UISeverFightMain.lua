local UISeverFightMain = class("UISeverFightMain",UIBase)

function UISeverFightMain:onInit()
    self.csbPath = "res/ccs/UISeverFightMain.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_3,"res/icon/UISeverFightMain/ui_severfightmain_title.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
    self.ListView_fightmain = g_seekWidgetByName(self._root,"ListView_fightmain")
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_INIT_REQ)            --天梯排位赛
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_INIT_REQ)            --天梯冠军赛
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)
    if g_player.lv >= g_tab("TAB_GlobleValue",10215,"Value") and g_player.svropenday > g_tab("TAB_GlobleValue",10216,"Value") then  
        NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_INIT_REQ)
        NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ADVENTURE_LIST_REQ)
    end
    self.data = {}
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Panel_fightmain = g_seekWidgetByName(self._root,"Panel_fightmain")

    for i,v in ipairs(g_tabSrc("TAB_SeverFight")) do
        if v.OpenLv < 999 then
            table.insert(self.data,v)
        end
    end
    table.sort( self.data, function(a,b)
        return a.Order < b.Order
    end )
    g_createListViewItem(self,self.ListView_fightmain,1,self.data,self.Panel_fightmain,handler(self,self.updateItem))


end

function UISeverFightMain:updateItem(item)

    local data = item.data
    local Image_fightmain = g_seekWidgetByName(item,"Image_fightmain")
    g_loadTextureByCode(Image_fightmain, 'res/icon/UISeverFightMain/ui_severfightmain_'..item.data.IconShow..'.png',self)
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Text_openlv = g_seekWidgetByName(item,"Text_openlv")
    local Text_des = g_seekWidgetByName(item,"Text_des")
    local Image_noopen = g_seekWidgetByName(item,"Image_noopen")
    local Button_fight_other = g_seekWidgetByName(item,"Button_fight_other"):hide()
    Text_openlv:setString(data.s_Open)
    if data.s_OpenUI == "UIMartialArts" then
        self:addReddot(self.__cname, item, -17, -17, ZoneCache.ZoneRot, 1)
        self:showReddot()
        if g_player.lv >=data.OpenLv   then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end
    elseif data.s_OpenUI == "UIHeroRaceMain" then
        self:addReddot(self.__cname, item, -17, -17, TeamCache.allPush, 1)
        self:showReddot()
        if g_player.lv >=data.OpenLv and g_player.svropenday  > g_tab("TAB_GlobleValue",10167,"Value") then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end
    elseif data.s_OpenUI == "UIContest" then
        self:addReddot(self.__cname,item,-17,-17,ContestCache.allPush,1)
        self:showReddot()

        if g_player.lv >=data.OpenLv and g_player.svropenday  > g_tab("TAB_GlobleValue",10216,"Value") then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end

    elseif data.s_OpenUI == "UISupremeFight" then
        self:addReddot(self.__cname,item,-17,-17,TopCompetitionCache.redPoint,1)
        self:showReddot()
        if (g_player.lv >= g_tab("TAB_GlobleValue",10245,"Value") and g_player.worldLv >= g_tab("TAB_GlobleValue",10246,"Value")) or g_player.lv  >= g_tab("TAB_GlobleValue",10389,"Value") then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end
        data.s_Open = string.format(g_getStrById(3018),g_tab("TAB_GlobleValue",10245,"Value"),g_tab("TAB_GlobleValue",10246,"Value"),g_tab("TAB_GlobleValue",10389,"Value"))
    elseif data.s_OpenUI == "UIDuelKingdom" then
        self:addReddot(self.__cname,item,-17,-17,DuelkingCache.reddotFirstClick,3)
        self:showReddot()
        if g_player.lv >= data.OpenLv  then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end
    elseif data.s_OpenUI == "UISupremacy" then
        if g_player.lv >= data.OpenLv and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value")  then
            self:addReddot(self.__cname, item, -17,-17, CrosspvpCache.allredpot,1)
            Image_noopen:hide()
            Text_openlv:hide()
        else
            item.notOpen = true
            g_gray(item)    
        end
        if g_player.lv >= g_tab("TAB_GlobleValue",10396,"Value") and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value") then
            self:addReddot(self.__cname,Button_fight_other,-35,-30,CrosspvpCache.finalRedpot,1)
            Button_fight_other:show()
        else
            Button_fight_other:hide()
        end
         self:showReddot()
         UIBase:addTouchEventListenerWithType(Button_fight_other,function ()
            if g_player.lv < data.OpenLv or g_player.svropenday < g_tab("TAB_GlobleValue",10366,"Value") then
                 g_openTips(string.format(g_getStrById(2425),g_tab("TAB_GlobleValue",10367,"Value"),g_tab("TAB_GlobleValue",10366,"Value")))
                return
            end
            g_openDlgWithName("UIKingWar",DlgManager._ui)
        end)
    elseif data.s_OpenUI == "UIKingWar" then
        if g_player.lv >= data.OpenLv and g_player.lv >= g_tab("TAB_GlobleValue",10396,"Value")  then
            if CrosspvpCache.finalState == 0 then
                item.notOpen = true
                g_gray(item) 
                Text_openlv:setString(string.format(g_getStrById(3019)))
            else
                Image_noopen:hide()
                Text_openlv:hide()
            end
        else
            item.notOpen = true
            g_gray(item)    
        end
    elseif data.s_OpenUI == "UIForceFightMain" then
        self:addReddot(self.__cname, item, -17,-17, ForceFightCache.redPoint, 1)
        self:showReddot()
        if g_player.lv >= data.OpenLv then
            Image_noopen:hide()
            Text_openlv:hide()
        else
            notOpen = true
            g_gray(item)
        end
    end
    -- if item.index == 1 then
    -- else
    --     Image_noopen:show()
    --     g_gray(item)  
    -- end
    
    -- Text_openlv:setString(string.format( g_getStrById(7),data.OpenLv))
    
    Text_des:setString(data.s_Des)

    for i,v in ipairs(data.u_ItemShow) do
        dump(v)
        local itemp = self.Panel_item:clone()
        local nitem = G_ItemAll:icon({configid = v,netDate = {configid = v}})
        itemp:addChild(nitem)
        g_showItemTips(itemp,{configid = v})
        ListView_item:pushBackCustomItem(itemp)
    end
    UIBase:addTouchEventListenerWithType(item,handler(self,self.openFun))
end

function UISeverFightMain:openFun(sender)
    if sender.data.s_OpenUI == "UIArenaMain" then
        g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui,{_type = 5001})
    elseif sender.data.s_OpenUI == "UIHeroRaceMain" then
        if sender.notOpen then
            g_openTips(string.format(g_getStrById(2425),g_tab("TAB_GlobleValue",10166,"Value"),g_tab("TAB_GlobleValue",10167,"Value") + 1))
            return
        end
        g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui)
    elseif sender.data.s_OpenUI == "UIContest" then
        if sender.notOpen then
            g_openTips(string.format(g_getStrById(2425),g_tab("TAB_GlobleValue",10215,"Value"),g_tab("TAB_GlobleValue",10216,"Value") + 1))
            return
        end
        local week = tonumber(os.date("%w",g_server_time))
        -- if ContestCache.isNotOpen and (week == 5 or week == 6 or week == 0)  then
        --     g_openTips(g_getStrById(4606))
        --     return
        -- end
        g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui)
    elseif sender.data.s_OpenUI == "UISupremeFight" then
        dump(sender.notOpen)
        if sender.notOpen then
            g_openTips(string.format(g_getStrById(3018),g_tab("TAB_GlobleValue",10245,"Value"),g_tab("TAB_GlobleValue",10246,"Value"),g_tab("TAB_GlobleValue",10389,"Value")))
            return
        end
       

        if FightCache.battleData[GameConst.FIGHT_TYPE_13001] then
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_13001,line_type = 19})
        else
            -- msgId == msg_pb.MSGID_TOPCOMPETITION_INFO_RESP
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_INFO_REQ)
            g_openDlgWithName("UISupremeFight",DlgManager._ui)
        end
    elseif sender.data.s_OpenUI == "UIDuelKingdom" then
        dump(sender.notOpen)
        if sender.notOpen then
            g_openTips(string.format(g_getStrById(3614),g_tab("TAB_GlobleValue",10302,"Value")))
            return
        end
        if FightCache.battleData[GameConst.FIGHT_TYPE_17000] then
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_17000,line_type = 23,curLevel = DuelkingCache.curLevel,rightName = DuelkingCache.alllevel[DuelkingCache.curLevel].s_Name})
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_GETLINELIST_REQ)
            g_openDlgWithName("UIDuelKingdom",DlgManager._ui)
        end
    elseif sender.data.s_OpenUI == "UISupremacy" then
         if sender.notOpen then
            g_openTips(string.format(g_getStrById(2425),g_tab("TAB_GlobleValue",10367,"Value"),g_tab("TAB_GlobleValue",10366,"Value")))
            return
        end
        if FightCache.battleData[GameConst.FIGHT_TYPE_5004] and not FightCache.battleData[GameConst.FIGHT_TYPE_5004].otherData.islookVideo  then
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5004,line_type = 32,heroData = FightCache.battleData[GameConst.FIGHT_TYPE_5004].otherData.heroData})
        else
            g_openDlgWithName("UISupremacy",DlgManager._ui)
        end
    elseif sender.data.s_OpenUI == "UIKingWar" then
        
        if sender.notOpen then
            if CrosspvpCache.finalState == 0 then
                g_showTipsById(3019)
            else
                g_openTips(string.format(g_getStrById(2425),g_tab("TAB_GlobleValue",10367,"Value"),g_tab("TAB_GlobleValue",10366,"Value")))
            end
            return
        end
        if FightCache.battleData[GameConst.FIGHT_TYPE_5004] and not FightCache.battleData[GameConst.FIGHT_TYPE_5004].otherData.islookVideo  then
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5004,line_type = 33,heroData = FightCache.battleData[GameConst.FIGHT_TYPE_5004].otherData.heroData})
        else
            g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui)
        end  
    elseif sender.data.s_OpenUI == "UIForceFightMain" then
        if sender.notOpen then
            g_openTips(sender.data.s_Open)
            return
        end

        if FightCache.battleData[GameConst.FIGHT_TYPE_5005] then
            g_openDlgWithNameMore("UILine", DlgManager._ui, {
                _type = GameConst.FIGHT_TYPE_5005,
                line_type = 38
            })
        else
            if ForceFightCache.winsInfo.status == 0 or ForceFightCache.winsInfo.status == 3 then
                g_openDlgWithName("UIForceFightMain", DlgManager._ui)
            else
                g_openDlgWithName("UIForceFightNow", DlgManager._ui)
            end
        end
    else
        if FightCache.battleData[GameConst.FIGHT_TYPE_5002] and sender.data.s_OpenUI == "UIMartialArts" then
            if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_5002) then
                return
            end
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5002,line_type = 1})
            return
        else
            g_openDlgWithName(sender.data.s_OpenUI,DlgManager._ui)    
        end    
    end
end

-- function UISeverFightMain:onMessage(msgId,reader)
    -- if reader.returncode == 0 then
    --     if msgId == msg_pb.MSGID_TOPCOMPETITION_INFO_RESP then
    --         dump("点击初始化")
    --         g_openDlgWithName("UISupremeFight",DlgManager._ui)
    --     end
    -- end
-- end

return UISeverFightMain