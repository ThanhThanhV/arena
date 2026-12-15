local UISupremeFightNow = class("UISupremeFightNow",UIBase)

function UISupremeFightNow:onInit( ... )
    self.csbPath = "res/ccs/UISupremeFightNow.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Panel_mine = g_seekWidgetByName(self._root,"Panel_mine")
    self.Button_team_change = g_seekWidgetByName(self._root,"Button_team_change",handler(self,self.openLine))
    self.Button_find = g_seekWidgetByName(self._root,"Button_find",handler(self,self.findPlayer))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addNum))
    self.Text_time_1 = g_seekWidgetByName(self._root,"Text_time_1"):hide()
    self.Text_time_2 = g_seekWidgetByName(self._root,"Text_time_2"):hide()
    self.Text_up_tips = g_seekWidgetByName(self._root,"Text_up_tips"):hide()
    self.Panel_them = g_seekWidgetByName(self._root,"Panel_them"):hide()
    self.Image_loading = g_seekWidgetByName(self._root,"Image_loading")
    self.Text_loading = g_seekWidgetByName(self._root,"Text_loading"):hide()
    self.Panel_no_people = g_seekWidgetByName(self._root,"Panel_no_people")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Text_last_num = g_seekWidgetByName(self._root,"Text_last_num")
    self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.onCheckBox))
    self.CheckBox_skip:show()

    self.Panel_hero_all = g_seekWidgetByName(self._root,"Panel_hero_all")
    self.Panel_hero_all.x = self.Panel_hero_all:getPositionX()
    self.Image_hero_1 = g_seekWidgetByName(self.Panel_them,"Panel_them")
    self.Image_hero_1.x = self.Image_hero_1:getPositionX()

    self.isHavaPlayer = next(TopCompetitionCache.rival)
    dump(GameUserDefault.getString('fight_now_'..g_player.id))
    self.selectState = false
     if GameUserDefault.getString('fight_now_'..g_player.id) ~= "" and GameUserDefault.getString('fight_now_'..g_player.id) == "true" then
        self.selectState = true
        GameUserDefault.setString('fight_now_'..g_player.id, 'true')
    end
    self.findState = false
    self.CheckBox_skip:setSelected(self.selectState)
    if  GameUserDefault.getString('is_uprank_'..g_player.id) ~= "" and GameUserDefault.getString('is_uprank_'..g_player.id) == "true" then
        self.Text_up_tips:show()
    end
    dump(TopCompetitionCache.matchtime)
    if self.isHavaPlayer then
        self:setPlayer(self.nodes.Panel_enemy,TopCompetitionCache.rival)
    else
        self.Button_team_change:show()
        self.Button_find:show()
    end
    dump(GameUserDefault.getString('is_fight_'..g_player.id))
    self:setMyLine()
    self:setCount()
end 

function UISupremeFightNow:getPower(lineups)
    local power = 0
    for i,v in ipairs(lineups.heroid) do
        if v ~= 0 then
            power = HeroCache.getHeroInfo(v).fight + power
        end
    end
    dump(lineups)
    if lineups.relieferid ~= 0 then
        power = power + HeroCache.getHeroInfo(lineups.relieferid).fight
    end
    return power

end

function UISupremeFightNow:setMyLine( ... )
    local power = self:getPower(g_player.lineups[19][1])

    local myData = {}
    myData.actor = {}
    myData.actor.playerid           = g_player.id
    myData.actor.name               = g_player.name
    myData.actor.lv                 = g_player.lv
    myData.actor.power              = power
    myData.actor.gender             = g_player.gender
    myData.actor.modelid            = g_player.modelid
    myData.actor.servernick         = g_player.servername

    myData.actor.serverid           = g_player.serverid
    myData.currank                  = TopCompetitionCache.currank
    myData.playerid                 = g_player.id
    myData.line                     = g_player.lineups[19][1]
    myData.servername               = g_server_name or "1"
    myData.reliefer                 = {}
    if g_player.lineups[19][1].relieferid ~= 0 then
        myData.reliefer                 = HeroCache.getHeroInfo(g_player.lineups[19][1].relieferid)    
    end
    self:setPlayer(self.Panel_mine,myData)
    -- dump(g_player.power)
end


function UISupremeFightNow:update()
    if TopCompetitionCache.matchtime and TopCompetitionCache.matchtime > 0 then
        local time 
        if self.selectState then
            time = g_tab("TAB_GlobleValue",10266,"Value")
            self.endtime = time + TopCompetitionCache.matchtime + g_init_zone_time
            self.Button_team_change:hide()
            self.Button_find:hide()
           
        else
            time = g_tab("TAB_GlobleValue",10265,"Value")
            self.endtime = time + TopCompetitionCache.matchtime + g_init_zone_time
            self.Button_team_change:show()
            self.Button_find:show()
        end
        local leveTime = math.floor(self.endtime - g_server_time)
        -- self.Text_up_tips:hide()
        local str = string.format(g_getStrById(2883),leveTime)
        self.Text_time_1:setString(str)
        
        self.nodes.Text_time_2:hide()
        self.nodes.Text_find:show()
        self.nodes.Text_find:setString(g_getStrById(658))
        self.Text_time_1:show()
        self.Text_up_tips:hide()
        self.Panel_no_people:hide()
        self.Image_loading:hide()
        self.Panel_them:show()
        -- self:setPlayer(self.nodes.Panel_enemy,TopCompetitionCache.rival)
    end
end

function UISupremeFightNow:action()
    self._actions:play("move",true)
end

function UISupremeFightNow:setText( ... )
    self:delayFunc(function ( ... )
        self.index = self.index + 1
        if self.index == 1 then
            self.nodes.Text_time_2:setString(g_getStrById(2885)..".")
        elseif self.index == 2 then
            self.nodes.Text_time_2:setString(g_getStrById(2885).."..")
        elseif self.index == 3 then
            self.nodes.Text_time_2:setString(g_getStrById(2885).."...")
        end
        self:setText()
        if self.index == 3 then
            self.index = 0
        end
    end,0.2)
end

function UISupremeFightNow:onCheckBox(sender)
    -- dump(GameUserDefault.getString('fight_now_'..g_player.id))
    self:delayFunc(function ()
        if self.selectState then
            self.selectState = false
             self.CheckBox_skip:setSelected(false)
            GameUserDefault.setString('fight_now_'..g_player.id,"false")
        else
            self.selectState = true
             self.CheckBox_skip:setSelected(true)
            GameUserDefault.setString('fight_now_'..g_player.id,"true")
        end
        -- self.CheckBox_skip:setSelected(self.selectState)
        -- dump(GameUserDefault.getString('fight_now_'..g_player.id))
        -- dump(self.selectState)
    end)

end

function UISupremeFightNow:textAction( ... )
    self.index = 1
    self.nodes.Text_find:hide()
    self.nodes.Text_time_2:show()
    self.nodes.Text_time_2:setString(g_getStrById(2885)..".")
    self:setText()
end
function UISupremeFightNow:findPlayer()
    if not  self.findState then
        self.findState = true
        self.Text_loading:show()
        if self.isHavaPlayer then
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_CHALLENGE_REQ)
        else
            self:textAction()
            self.Image_loading:hide()
            self.Panel_no_people:show()
            -- self.Text_up_tips:hide()
            self.Text_loading:show()
            self:action()
            -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_MATCHING_REQ)
        end
        
    else
        g_openTips(g_getStrById(2885))
    end
end
function UISupremeFightNow:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "action_over" then
        if self.isHavaPlayer then
            self.Panel_no_people:hide()
            self.Text_loading:hide()
            self.Panel_hero_all:setPosition(self.Panel_hero_all.x + 600,self.Panel_hero_all:getPositionY())
            self.Image_hero_1:setPosition(self.Image_hero_1.x - 600,self.Image_hero_1:getPositionY())
            self.Panel_them:show()
            local moveTo1 = cc.MoveTo:create(0.1,cc.p(self.Panel_hero_all.x  ,self.Panel_hero_all:getPositionY()))
            local moveTo2 = cc.MoveTo:create(0.1,cc.p(self.Image_hero_1.x  ,self.Image_hero_1:getPositionY()))
            self.Panel_hero_all:runAction(moveTo1)
            self.Image_hero_1:runAction(moveTo2)
        else
            if not self.isFirst then
                self.isFirst = true
                NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_MATCHING_REQ)
            end
            -- self:textAction()
            -- self.Image_loading:hide()
            -- self.Panel_no_people:show()
            -- -- self.Text_up_tips:hide()
            -- self.Text_loading:show()
            -- self:action()
        end
        -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_MATCHING_REQ)
    end  
end
function UISupremeFightNow:setPlayer(node,data)
    local Image_gender_1 = g_seekWidgetByName(node,"Image_gender_1")
    local Text_name_1 = g_seekWidgetByName(node,"Text_name_1")
    local Image_hero_1 = g_seekWidgetByName(node,"Image_hero_1")
    local Text_level_1 = g_seekWidgetByName(node,"Text_level_1")
    local Image_level_1 = g_seekWidgetByName(node,"Image_level_1")

    local Text_zhanli_1 = g_seekWidgetByName(node,"Text_zhanli_1")
    local Image_formation = g_seekWidgetByName(node,"Image_formation")
    local Panel_hero_else = g_seekWidgetByName(node,"Panel_hero_else")
    local panel_heros = {}
    for i=1,9 do
        local Panel_hero = g_seekWidgetByName(node,"Panel_hero_"..i)
        table.insert( panel_heros, Panel_hero )
    end
    for i,v in ipairs(data.line.heroid) do
        panel_heros[i]:removeAllChildren()
        if data.actor.playerid == g_player.id then
            if v ~= 0 then
                local heroData = HeroCache.getHeroInfo(v)
                local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                panel_heros[i]:addChild(nitem)
            end
        else
            for k,m in pairs(data.hero) do
                if v ~= 0 and v == m.id then
                    dump(i)
                    local nitem = G_ItemAll:icon({configid = m.configid,netData = m})
                    panel_heros[i]:addChild(nitem)
                end
            end
        end
    end
    if next(data.reliefer) then
        local nitem = G_ItemAll:icon({configid = data.reliefer.configid,netData = data.reliefer, reliefer = true})
        Panel_hero_else:addChild(nitem)
    else
        Panel_hero_else:removeAllChildren()
    end
    Text_level_1:setString(g_tab("TAB_Stage",data.currank,"s_StageName"))
    Text_zhanli_1:setString(data.actor.power)
    g_loadTextureByCode(Image_level_1,"res/icon/UISupremeFight/supremefight_".. g_tab("TAB_Stage",data.currank,"StageIcon")..".png",self)
    if data.actor.gender == 1 then
        Image_gender_1:loadTexture('ui_supremefightnow_8.png',1)
    else
        Image_gender_1:loadTexture('ui_supremefightnow_9.png',1)    
    end
    -- dump(data.line.formationid)
    local u_IconShow = g_tab("TAB_Arrangment",data.line.formationid,"u_IconShow")
    Image_formation:loadTexture('ui_linearray_' ..u_IconShow[1] .. '.png',1)
    -- g_loadTextureByCode(Image_hero_1,"")
    -- Text_name_1:setString("("..data.actor.serverid ..")"..data.actor.name)
    if data.actor.servernick and data.actor.servernick ~= '' then
        -- Text_name_1:setString(string.format('[%s]',data.actor.servernick)..data.actor.name)
        Text_name_1:setString(string.format(g_getStrById(1164),data.actor.serverid)..data.actor.name)

    else
        Text_name_1:setString(string.format(g_getStrById(1164),data.actor.serverid)..data.actor.name)
    end

     for i,v in ipairs(g_tabSrc("TAB_RoleModel")) do
         if v.s_Modelid == g_Modelid(data.actor.modelid) then
            g_loadTextureByCode(Image_hero_1,"res/icon/HeroMvp/heromvp_"..v.s_Modelid..".png",self)
            -- Image_hero_1:setScale(0.3)
            break
        end
    end
end

function UISupremeFightNow:openLine()
    
    g_openDlgWithNameMore("UILine",DlgManager._ui,{
        _type = 0,
        line_type = 19,
        uifrom = 'UISupremeFightNow',
        uifromZOrder = DlgManager._ui,
    })
    self:close()
end
function UISupremeFightNow:addPrice()
    local onePrice = g_tab("TAB_PurchaseTimes",18,"u_Price")
    return onePrice[TopCompetitionCache.buyCount + 1] or onePrice[#onePrice]
end

function UISupremeFightNow:addNum()
     if self:setCount() <= 0 then
        g_openTips(g_getStrById(2168))
        return
    end
    if g_getVipCount(100001) <= TopCompetitionCache.buyCount then 
        g_openTips(string.format(g_getStrById(1685),g_checkShowSvip(self:showShopVip())))
        return
    end

    local cost_ = g_tab("TAB_PurchaseTimes", 18, "u_Price")
    g_openDlgWithName("UIChaosTips", nil, {
        cost = cost_,
        maxNum = self:setCount(),
        lastNum = self:setCount(),
        callBack = function(buycount)
            local costAll = 0
            for i, v in ipairs(g_tab("TAB_PurchaseTimes", 18, "u_Price")) do
                if i<= buycount then
                    costAll = costAll + v
                end
            end
            if ItemCache.getItemCount(8002) < costAll then
                g_showItemNotEnough(8002)
                return
            end
            dump(buycount)
            while tonumber(buycount) - 1 >= 0 do
                NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_BUY_REQ)
                buycount = buycount - 1
            end
        end,
        from = 'UISupremeFight'
    })
end

function UISupremeFightNow:showShopVip()
    local curCount = g_getVipCount(100001)
    local needVipLv = 0
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == 100001 and v.u_Configure[1] > curCount  then
            needVipLv = v.param
            break
        end
    end
    return needVipLv
end

function UISupremeFightNow:setCount()
    -- dump(TopCompetitionCache.count)
    self.Text_num:setString(TopCompetitionCache.count .. "/" .. g_getVipCount(100000) )
    local maxCount = 0
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == 100001 then
            if maxCount < v.u_Configure[1] then
                maxCount = v.u_Configure[1]
            end
        end
    end
    self.Text_last_num:setString(maxCount - TopCompetitionCache.buyCount)
    return maxCount - TopCompetitionCache.buyCount
end

function UISupremeFightNow:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_MATCHING_RESP then
        if reader.returncode == 0 then
            -- dump(TopCompetitionCache.rival.actor.name)
            if TopCompetitionCache.rival.actor.power == 0 then
                NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_MATCHING_REQ)
                return
            end
            self._actions:pause()
            self.isFirst = false
             self.isHavaPlayer = true
            -- printLog(reader.rival.line)
            self:setPlayer(self.nodes.Panel_enemy,TopCompetitionCache.rival)
            self.findState = false
            GameUserDefault.setString('is_fight_'..g_player.id, 'true')
            -- GameUserDefault.setString('is_reboot_'..g_player.id,'false')
            -- GameUserDefault.setString('issupfight_now_'..g_player.id,'false')
        end
    elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP then 
        if reader.returncode == 0 then
            self:setMyLine()
        end
    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_UPDATE_RESP then
        if reader.returncode == 0 then
            self:setCount()
        end
    end
end

return UISupremeFightNow