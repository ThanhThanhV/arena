local UIExpedCity = class("UIExpedCity",UIBase)

function UIExpedCity:onInit()
    self.csbPath = 'res/ccs/UIExpedCity.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    print('self._args.levelid', self._args.levelid)
    -- self.nodes.Text_7:setString(g_tab('TAB_ExpeditionLevel', self._args.levelid, 's_Des'))
    
    g_loadTextureByCode(self.nodes.Image_title,"res/images/UITitle/title_168.png",self)
    if self._args.levelid == ExpeditionCache.levelid then
        self.nodes.Button_go:hide()
    else
        self.nodes.Button_back:hide()
        self.nodes.Button_goon:hide()
    end
    local data = g_tab('TAB_ExpeditionLevel', self._args.levelid)
    g_loadTextureByCode(self.nodes.Image_back, "res/images/UIExpedCity/expedcity_bg_"..data.BackGround..".png",self)
    self.nodes.Text_city_name:setString(data.s_Name)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_INIT_REQ)
    local itemData = {configid = data.u_TreasureId[1],count = data.u_TreasureId[2]}
    local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
    self.nodes.Panel_big_reward:addChild(nitem)
    if data.MapType ~= 3 then
        g_showItemTips(self.nodes.Panel_big_reward,itemData)
    else
        UIBase:addTouchEventListenerWithType(self.nodes.Panel_big_reward,function ( ... )
            g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", itemData.configid, 'TotemID'),lv = 1,grade = 1}})
        end)
        
    end 
    self:addTouchEventListenerWithType(self.nodes.Button_box, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_goon, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.openview))
end

function UIExpedCity:openview(sender)
    if sender == self.nodes.Button_box then
        g_openDlgWithName('UIExpedBoxReward', nil, {levelid = self._args.levelid})
    elseif sender == self.nodes.Button_go then 
        if ExpeditionCache.levelid == 0 then
            g_closeDlgWithName('UIExpedList')
            ExpeditionCache.levelid = self._args.levelid
            g_openDlgWithName('UIExpedition', DlgManager._ui, {levelid = self._args.levelid,selectPage = self._args.selectPage})
            FightCache.removeBattleData(GameConst.FIGHT_TYPE_14001)
            self:close()
        else
            g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3169), g_tab('TAB_ExpeditionLevel', self._args.levelid, 's_Name')), function()
                self.openlevel = self._args.levelid
                local reader = expedition_pb.MSG_EXPEDITION_RESET_LEVEL_REQ()
                reader.levelid = ExpeditionCache.levelid
                NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_RESET_LEVEL_REQ, reader)
                FightCache.removeBattleData(GameConst.FIGHT_TYPE_14001)
            end)
        end
    elseif sender == self.nodes.Button_back then 
        if self.progress == 100 then
            local reader = expedition_pb.MSG_EXPEDITION_RESET_LEVEL_REQ()
            reader.levelid = self._args.levelid
            NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_RESET_LEVEL_REQ, reader)
            g_showTipsById(3216)
            FightCache.removeBattleData(GameConst.FIGHT_TYPE_14001)
            self:close()
        else
            g_openDlgWithName("UISureAgain"):setData(g_getStrById(3168), function()
                local reader = expedition_pb.MSG_EXPEDITION_RESET_LEVEL_REQ()
                reader.levelid = self._args.levelid
                NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_RESET_LEVEL_REQ, reader)
                g_showTipsById(3216)
                FightCache.removeBattleData(GameConst.FIGHT_TYPE_14001)
                self:close()
            end)
        end
    elseif sender == self.nodes.Button_goon then 
        ExpeditionCache.levelid = self._args.levelid
        g_openDlgWithName('UIExpedition', DlgManager._ui, {levelid = self._args.levelid,selectPage = self._args.selectPage})
        g_closeDlgWithName('UIExpedList')
        self:close()
        if FightCache.battleData[GameConst.FIGHT_TYPE_14001] then
            if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_14001) then
            else
                g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_14001,line_type = 22})
            end
        end
    end
end

function UIExpedCity:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_RESET_LEVEL_RESP and reader.returncode == 0 then
        if self.openlevel then
            self:delayFunc(function ()
                ExpeditionCache.levelid = nil
                g_openDlgWithName('UIExpedition', DlgManager._ui, {levelid = self._args.levelid,selectPage = self._args.selectPage})
                g_closeDlgWithName('UIExpedList')
                g_closeDlgWithName('UIExpedCity')
            end)
        else
            self:close()
        end

    elseif msgid == msg_pb.MSGID_EXPEDITION_INIT_RESP and reader.returncode == 0 then
        local boxnum = 0
        for j,k in ipairs(g_tabSrc('TAB_ExpeditionTreasure')) do
            if k.Level == self._args.levelid then
                boxnum = boxnum + 1
            end
        end
        local progress = 0
        for i,level in ipairs(ExpeditionCache.level) do
            print(level.levelid , self._args.levelid)
            if level.levelid == self._args.levelid then
                progress = level.progress
            end
        end
        self.progress = progress
        self.nodes.Text_num:setString(math.floor(progress/100*boxnum + 0.5)..'/'..boxnum)
        self.nodes.LoadingBar_2:setPercent(progress)
    end
end

return UIExpedCity