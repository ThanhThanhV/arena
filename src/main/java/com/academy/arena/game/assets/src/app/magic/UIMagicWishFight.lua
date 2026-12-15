local UIMagicWishFight = class("UIMagicWishFight", UIBase)

function UIMagicWishFight:initUI()
    self.csbPath = "UI/Prefabs/UIMagicWishFight.prefab"
    self:createNode()
end

function UIMagicWishFight:onInit()
    self:initUI()
    self:addUpdate()
    self.isRefresh = false
    self.isFrist = true
    g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))
    g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
    g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
    g_seekWidgetByName(self._root,"Button_explain",handler(self,self.openRule))
    self.content = g_seekWidgetByName(self._root, "List_pass")
    self.nodes.Panel_listview:hide()
    self.nodes.Text_title_lose.initFontSize = self.nodes.Text_title_lose:getFontSize()
    self.opentime = AinGrandeCache.open_time + g_server_time
    self.Text_pass_des = g_seekWidgetByName(self._root,"Text_pass_des")
    self.openGlb = g_tab("TAB_GlobleValue",10454,"Value")
    self.nodes.Panel_touch:hide()
    -- AinGrandeCache.diff = 1
    -- AinGrandeCache.floor = 3
    local effect = GameEffect.createEffect(self,4,289,nil,nil,false,true)
    effect:setPosition(cc.p(self.nodes.Panel_yun_effect:getContentSize().width/2,self.nodes.Panel_yun_effect:getContentSize().height/2))
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_yun_effect)
    self.yanHuoPanel = {}
    for i=1,3 do
        local Panel_firework_effect = g_seekWidgetByName(self._root,"Panel_firework_effect_"..i)
        Panel_firework_effect:setZOrder(10)
        table.insert(self.yanHuoPanel,Panel_firework_effect)
    end
    self.boxCloseImage = {
        "ui_magicwishfight_16.png",
        "ui_magicwishfight_18.png",
        "ui_magicwishfight_20.png",
    }
    self.boxOpenImage = {
        "ui_magicwishfight_17.png",
        "ui_magicwishfight_19.png",
        "ui_magicwishfight_21.png",
    }
    self:drawUI()
end

function UIMagicWishFight:drawUI()
    self.nodes.Panel_box_effect:stopAllActions()
    self.nodes.Panel_box_effect:removeAllChildren()
    self:getOpenTime()
    self.endtime = AinGrandeCache.end_time + g_server_time
    self.isOver = false
    self.floorData = {}
    self.oldfloor = AinGrandeCache.floor
    local diff = AinGrandeCache.diff
    self.nodes.Image_pass_des:show()
    self.maxDiff = 0
    for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
        if v.Difficulty == diff then
            table.insert(self.floorData,v)
        end
        self.maxDiff = v.Difficulty
    end
    self:overSHow()
    self:playEffect()
    self:drawNotOpenUI()
    if #self.floorData <= AinGrandeCache.floor and self.isFrist and self:check5006() then
        self.isFrist = false
        g_openDlgWithName("UIMagicWishFightSure")
    end
    local data = table.clone(self.floorData)
    table.sort(data,function (a,b)
        return a.Level > b.Level
    end)
    local firstPosY = 300
    local lastPosy = 270
    local height = firstPosY
    local hasGetawrad = 0
    self.content:removeAllChildren()
    self.content.AllItem = {}
    self.Panel_listview = self.nodes.Panel_listview:clone()
    local layout = ccui.Layout:create()
    local toolLayout = ccui.Layout:create()
    local count = 3
    for i,v in ipairs(data) do
        if v.ProgressDrop ~= 0 then
            local box = self.nodes.Panel_box:clone()
            box.index = v.Level
            box.Icon = count
            count = count - 1
            self:drawBox(box,v)
            layout:addChild(box)
            box:setPosition(self.content:getContentSize().width / 2,-height)
            height = height + self.nodes.Panel_pass_show_root:getContentSize().height
            table.insert(self.content.AllItem,box)
            if AinGrandeCache.floor >= v.Level and box.isGetAward then
                hasGetawrad = hasGetawrad + 1
            end
        end
        local item = nil
        if v.Level % 2 == 0 then
            item = self.nodes.Panel_pass_show_root_2:clone()
        else
            item = self.nodes.Panel_pass_show_root:clone()
        end
        item.index = v.Level
        self:drawItems(item,v)
        layout:addChild(item)
        item:setPosition(self.content:getContentSize().width / 2,-height)
        height = height + item:getContentSize().height
        table.insert(self.content.AllItem,item)
    end
    height = lastPosy + height
    firstPosY = firstPosY + lastPosy
    local LoadingBar_1 = g_seekWidgetByName(self.Panel_listview,"LoadingBar_1")
    local Image_loading_bg = g_seekWidgetByName(self.Panel_listview,"Image_loading_bg")
    LoadingBar_1:setPositionX(self.Panel_listview:getContentSize().width / 2)
    Image_loading_bg:setPositionX(self.Panel_listview:getContentSize().width / 2)
    local offset = LoadingBar_1:getPositionY() - (LoadingBar_1:getContentSize().width / 2)
    LoadingBar_1:setContentSize(height - self.nodes.Panel_pass_show_root:getContentSize().height - firstPosY  ,LoadingBar_1:getContentSize().height)
    Image_loading_bg:setContentSize(height - self.nodes.Panel_pass_show_root:getContentSize().height - firstPosY,Image_loading_bg:getContentSize().height)
    self.Panel_listview:setPosition(self.nodes.Panel_pass_show_root:getContentSize().width / 2, (-(height - firstPosY) / 2) - firstPosY  - self.nodes.Panel_pass_show_root:getContentSize().height - offset + lastPosy - 15 )
    layout:addChild(self.Panel_listview)
    self.Panel_listview:setZOrder(-1)
    toolLayout:setContentSize(self.content:getContentSize().width,height)
    self.content:pushBackCustomItem(layout)
    self.content:pushBackCustomItem(toolLayout)
    self.content:addScrollViewEventListener(function(sender, eventType)
        if eventType == 9 then
            self:moveBg(height)
        end
    end)
    self.Panel_listview:show()
    self.Text_pass_des:setString(string.format(g_getStrById(14591),AinGrandeCache.diff).."  "..string.format(g_getStrById(14592),AinGrandeCache.floor,#self.floorData))
    self.Text_pass_des:show()
    self.content:setVisible(self:check5006())
    self.content:jumpToBottom()
    self.content.jumpToIndexFunc = function(index)
        local item = self.content.AllItem[math.min( index + 1,10)]
        if item then
            local endPosY = item:getPositionY() + firstPosY - lastPosy 
            -- local time = 1 * math.abs( endPosY) / height
            -- local moveto = cc.MoveTo:create(time,cc.p(self.content:getInnerContainer():getPositionX(),endPosY))
            -- self.content:getInnerContainer():runAction(moveto)
            self.content:getInnerContainer():setPositionY(endPosY)
        end
    end
    -- if self.isOver then
        -- self.content:jumpToTop()
    -- else
        self.content.jumpToIndexFunc(AinGrandeCache.floor + hasGetawrad)
        self:moveBg(height)
    -- end
    local oneCell = 100 / (#self.content.AllItem - 1)
    local Percent =  (AinGrandeCache.floor + hasGetawrad)  * oneCell
    LoadingBar_1:setPercent(0)
    LoadingBar_1:setPercent(Percent)
end

function UIMagicWishFight:playEffect()
    if AinGrandeCache.floor >= #self.floorData and AinGrandeCache.diff >= self.maxDiff then
        if not self:check5006() then
            return
        end
    else
        return
    end
    local randomPos = function(pos)
        local width1 = self.yanHuoPanel[pos]:getParent():getContentSize().width
        local posx = math.random(self.yanHuoPanel[pos]:getContentSize().width,width1 - self.yanHuoPanel[pos]:getContentSize().width)
        local height1 = (self.yanHuoPanel[pos]:getParent():getContentSize().height / 2) - self.nodes.Image_maskbg:getContentSize().height
        local posY = math.random(0,self.yanHuoPanel[pos]:getParent():getContentSize().height - self.nodes.Image_maskbg:getContentSize().height)
        dump(cc.p(posx,posY))
        return cc.p(posx,posY)
    end
    local effFunc = function(pos)
        self.yanHuoPanel[pos]:removeAllChildren()
        local effect = GameEffect.createEffect(self,4,232,nil,function()
        end,false,false)
        effect:setAnimation(0, 'animation_'..math.random(1,4), false)
        -- effect:setScale(1.5)
        effect:addTo(self.yanHuoPanel[pos])
        self.yanHuoPanel[pos]:setPosition(randomPos(pos))
        effect:setPosition(self.yanHuoPanel[pos]:getContentSize().width/2,self.yanHuoPanel[pos]:getContentSize().height+self.yanHuoPanel[pos]:getContentSize().height/2)
    end
    local randomYanhuo = function()
        local index = math.random(1,3)
        return index
    end
    local roteEnd = cc.CallFunc:create(function ()
        local index = randomYanhuo()
        if self.randomPos and self.randomPos == index then
            index = randomYanhuo()
        else
            self.randomPos = index
        end
        if index then
            effFunc(index)
        end
    end)
    local day = cc.DelayTime:create(0.8)
    local seq = cc.Sequence:create(roteEnd,day)
    local action_ = cc.RepeatForever:create(seq)
    self:runAction(action_)
end

function UIMagicWishFight:moveBg(height)
    local posY = (self.nodes.Panel_bg:getContentSize().height * 0.5) *  self.content:getInnerContainer():getPositionY() / height
    local posY2 = (self.nodes.Panel_bg_1:getContentSize().height * 0.3) *  self.content:getInnerContainer():getPositionY() / height
    self.nodes.Panel_bg:setPositionY(posY)
    self.nodes.Panel_bg_1:setPositionY(posY2)
end

function UIMagicWishFight:drawNotOpenUI()
    if self:check5006()  then
        return
    end
    local floorData = {}
    for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
        if v.Difficulty == (AinGrandeCache.diff+1) then
            table.insert(floorData,v)
        end
    end
    if next(floorData) then
    else
        for i, v in ipairs(g_tabSrc("TAB_AinGrandeLevel")) do
            if v.Difficulty == (AinGrandeCache.diff) then
                table.insert(floorData,v)
            end
        end
    end
    self.nodes.Panel_touch:show()
    self.nodes.Text_title_lose:setFontSize(self.nodes.Text_title_lose.initFontSize)
    if next(self.floorData) and AinGrandeCache.floor >= #self.floorData then
        self.nodes.Text_title_1:setString(g_getStrById(4769))
        self.nodes.Text_title_1:setColor(g_convertColor("#FFDC39"))
        if AinGrandeCache.diff + 1 > self.maxDiff then
            self.nodes.Text_title_2:hide()
            self.nodes.Text_title_3:hide()
            self.nodes.Text_title_4:hide()
            self.nodes.Text_title_lose:show()
            self.nodes.Text_title_lose:setString(string.format( g_getStrById(4773),AinGrandeCache.diff ))
        else
            self.nodes.Text_title_2:show()
            self.nodes.Text_title_2:setString(g_getStrById(4771))
            self.nodes.Text_title_3:show()
            self.nodes.Text_title_3:setString(floorData[1].FightLimit)
            self.nodes.Text_title_4:show()
            self.nodes.Text_title_4:setString(string.format(g_getStrById(4772),AinGrandeCache.diff + 1))
        end
        self.nodes.Text_title_lose:hide()
    else
        if AinGrandeCache.diff == 0 and AinGrandeCache.floor <= 0 then
            self.nodes.Text_title_1:hide()
            self.nodes.Text_title_2:hide()
            self.nodes.Text_title_3:hide()
            self.nodes.Text_title_4:hide()
            self.nodes.Text_title_lose:show()
            self.nodes.Text_title_lose:setFontSize(30)
            self.nodes.Text_title_lose:setString(g_getStrById(4776))
        else
            self.nodes.Text_title_1:setString(g_getStrById(4768))
            self.nodes.Text_title_1:setColor(g_convertColor("#C6D2FE"))
            self.nodes.Text_title_2:hide()
            self.nodes.Text_title_3:hide()
            self.nodes.Text_title_4:hide()
            self.nodes.Text_title_lose:show()
            self.nodes.Text_title_lose:setString(string.format(g_getStrById(4770),#floorData,AinGrandeCache.diff))
        end
    end
end

function UIMagicWishFight:overSHow()
    if AinGrandeCache.floor >= #self.floorData or not self:check5006() then
        if not self:isGetAward(self.floorData[AinGrandeCache.floor]) then
            self.nodes.Text_fight:setString(g_getStrById(4766))
            self.isOver = false
            g_disGray(self.nodes.Button_fight)
            self.nodes.Button_fight:setEnabled(true) 
        else
            self.nodes.Text_fight:setString(g_getStrById(98))
            self.isOver = true
            g_gray(self.nodes.Button_fight)
            self.nodes.Button_fight:setEnabled(false)
        end
    else
        self.isOver = false
        g_disGray(self.nodes.Button_fight)
        self.nodes.Button_fight:setEnabled(true) 
        if not self:isGetAward(self.floorData[AinGrandeCache.floor]) then
            self.nodes.Text_fight:setString(g_getStrById(4766))
        else
            self.nodes.Text_fight:setString(g_getStrById(98))
        end
    end
end

function UIMagicWishFight:openRule()
    g_openDlgWithName("UIRule",nil,{117})
end

function UIMagicWishFight:drawItems(item,data)
    local Panel_pass_show_root = g_seekWidgetByName(item,"Panel_pass_show_root")
    local Panel_pass_effect = g_seekWidgetByName(item,"Panel_pass_effect")
    local Image_node_noopen = g_seekWidgetByName(item,"Image_node_noopen")
    local Text_node_noopen = g_seekWidgetByName(item,"Text_node_noopen")
    local Image_node = g_seekWidgetByName(item,"Image_node")
    local Image_pass = g_seekWidgetByName(item,"Image_pass")
    local Text_pass = g_seekWidgetByName(item,"Text_pass")
    local Image_mask = g_seekWidgetByName(item,"Image_mask")
    local Image_over = g_seekWidgetByName(item,"Image_over")
    local Image_name = g_seekWidgetByName(Image_over,"Image_name")
    local Panel_pass_effect = g_seekWidgetByName(item,"Panel_pass_effect")
    local Panel_Loading_effect = g_seekWidgetByName(item,"Panel_Loading_effect")
    Panel_pass_effect:removeAllChildren()
    Panel_Loading_effect:removeAllChildren()
    
    Image_name:loadTexture('ui_magicwishfight_9.png',1)
    g_loadTextureByCode(Image_pass,"res/images/UIMagicWishFight/magicwishfight_bg_"..(data.Level + 5)..".png",self)
    local Text_node = g_seekWidgetByName(item,"Text_node")
    Text_node_noopen:setString(item.index)
    Text_node:setString(item.index)
    if item.index <= #self.floorData then
        Panel_pass_effect:removeAllChildren()
        Text_pass:setString(data.s_Name)
        if data.Level <= AinGrandeCache.floor then
            Image_node_noopen:hide()
            Image_mask:hide()
            Image_node:show()
            Image_over:show()
        elseif data.Level == AinGrandeCache.floor+1 and self:isGetAward(self.floorData[data.Level - 1]) then
            Image_node_noopen:show()
            Image_node:hide()
            Image_mask:show()
            Image_over:hide()  
            local showEff287 = function()
                Image_node_noopen:hide()
                Image_mask:hide()
                Image_node:show()
                Image_over:hide() 
                local effect = GameEffect.createEffect(self,4,287,nil,nil,false,true)
                effect:setPosition(cc.p(Panel_pass_effect:getContentSize().width/2,Panel_pass_effect:getContentSize().height/2))
                effect:setAnimation(0,"animation",true)
                effect:addTo(Panel_pass_effect)
            end
            if self.isShowEff then
                local effect = GameEffect.createEffect(self,4,288,nil,function()
                    showEff287()
                    Panel_Loading_effect:hide()
                    self.isShowEff = false
                end,false,true)
                local scalex = 1
                if data.Level % 2 == 0 then
                    scalex = -1
                end
                effect:setPosition(cc.p(Panel_Loading_effect:getContentSize().width/2,Panel_Loading_effect:getContentSize().height/2))
                effect:setAnimation(0,"animation",false)
                effect:addTo(Panel_Loading_effect)
                effect:setTimeScale(0.6)
                effect:setScaleX(scalex)
            else
                showEff287()
            end
        else
            Image_node_noopen:show()
            Image_node:hide()
            Image_mask:show()
            Image_over:hide()     
        end  
    end   
    -- if not self:check5006() then
    --     Image_node_noopen:show()
    --     Image_node:hide()
    --     Image_mask:show()
    --     Image_over:hide()     
    -- end 
end

function UIMagicWishFight:isGetAward(data)
    local isGetAward = false
    if not data or data.ProgressDrop == 0 then
        return true
    end
    if table.indexof(AinGrandeCache.fir_porogress,data.id) then
        isGetAward = true
        local time = AinGrandeCache.fir_openTime[data.id]
        if time and time.open_time and not g_checkOneDay(time.open_time) then
            if table.indexof(AinGrandeCache.porogress,data.id) then
                isGetAward = true
            else
                isGetAward = false
            end  
        end
    end
    if not self:check5006() then
        isGetAward = true
    end
    return isGetAward
end

function UIMagicWishFight:drawBox(item,data)
    local Image_box_open = g_seekWidgetByName(item,"Image_box_open")
    local Image_box_close = g_seekWidgetByName(item,"Image_box_close")
    local Image_box_pass = g_seekWidgetByName(item,"Image_box_pass")
    local Panel_box_effect = g_seekWidgetByName(item,"Panel_box_effect")
    local Image_first = g_seekWidgetByName(item,"Image_first")
    local Image_6 = g_seekWidgetByName(item,"Image_6")
    local Image_5 = g_seekWidgetByName(item,"Image_5")
    local Image_4 = g_seekWidgetByName(item,"Image_4")
    Image_6:loadTexture(self.boxCloseImage[3],1)
    Image_5:loadTexture(self.boxCloseImage[3],1)
    Image_4:loadTexture(self.boxOpenImage[3],1)
    Image_first:loadTexture("ui_magicwishfight_23.png",1)
    local time = AinGrandeCache.fir_openTime[data.id]
    if time and time.open_time and not g_checkOneDay(time.open_time) then
        Image_first:hide()
        Image_6:loadTexture(self.boxCloseImage[2],1)
        Image_5:loadTexture(self.boxCloseImage[2],1)
        Image_4:loadTexture(self.boxOpenImage[2],1)
    end
    local Panel_boxpass_effect = g_seekWidgetByName(item,"Panel_boxpass_effect")
    local isGetAward = false
    Panel_boxpass_effect:removeAllChildren()
    if AinGrandeCache.floor >= data.Level then
        isGetAward = self:isGetAward(data)
        if isGetAward then
            Image_box_open:hide()
            Image_box_close:hide()
            Image_box_pass:show()
        else
            Image_box_open:show()
            Image_box_close:hide()    
            Image_box_pass:hide()
            local time = AinGrandeCache.fir_openTime[data.id]
            local effectId = 285
            self.OpenBoxInex = 3
            self.item = {}
            self.item.Panel_box_effect = Panel_box_effect 
            self.item.Image_5 = Image_5 
            if time and time.open_time and not g_checkOneDay(time.open_time) then
                effectId = 286
                self.OpenBoxInex = 2
            end
            local effect = GameEffect.createEffect(self,4,effectId,nil,nil,false,true)
            effect:setPosition(cc.p(Panel_boxpass_effect:getContentSize().width/2,Panel_boxpass_effect:getContentSize().height/2))
            effect:setAnimation(0,"animation",true)
            effect:addTo(Panel_boxpass_effect)
        end  
    else
        Image_box_pass:hide()
        Image_box_open:hide()
        Image_box_close:show()  
        if Image_first:isVisible() then
            Image_first:loadTexture("ui_magicwishfight_24.png",1)
        end
    end
    item.isGetAward = isGetAward
    -- if not self:check5006() then
    --     Image_box_pass:hide()
    --     Image_box_open:hide()
    --     Image_box_close:show()   
    -- end
          
    self:addTouchEventListenerWithType(Image_box_open,function ()
        if not isGetAward then
            local reader = aingrade_pb.MSG_AINGRADE_REWARD_REQ()
            reader.id = data.id
            reader.is_first = 0
            NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_REWARD_REQ,reader)
            return
        end
    end)
    local touchFunc = function ()

        if not table.indexof(AinGrandeCache.fir_porogress,data.id) then
            local dataValue = g_getRewardByDropId(data.FirstProgressDrop)
            g_openDlgWithName("UIMagicWishFightBox", nil, {dataValue,true})
        else
            local time = AinGrandeCache.fir_openTime[data.id]
            if time and time.open_time and not g_checkOneDay(time.open_time) then
                local dataValue = g_getRewardByDropId(data.ProgressDrop)
                g_openDlgWithName("UIMagicWishFightBox", nil, {dataValue})   
            else
                local dataValue = g_getRewardByDropId(data.FirstProgressDrop)
                g_openDlgWithName("UIMagicWishFightBox", nil, {dataValue,true})
            end          
        end
    end
    self:addTouchEventListenerWithType(Image_box_close,touchFunc)
    self:addTouchEventListenerWithType(Image_box_pass,touchFunc)

end

function UIMagicWishFight:getOpenTime()
    local week = tonumber(os.date("%w",g_server_time))
    if week == 0 then
        week = 7
    end

    local time = ArenaHighCache.FormatUnixTime2Date(g_server_time)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    local today = g_server_time - time.hour*3600-newMin*60-newSecond

    self.nextOpen = 0
    if week == 7 or week == 2 or week == 4   then
        self.nextOpen = today + 2*24*3600
    elseif week == 1 or week == 3 or week == 5 or week == 6 then
        self.nextOpen = today + 24*3600
    end
end

function UIMagicWishFight:check5006()
    local week = tonumber(os.date("%w",g_server_time))
    if week == 0 then
        week = 7
    end
    local str = tostring(g_tab("TAB_GlobleValue",10454,"Value"))
    if string.find(str,week) then
        return true
    end
    return false
end

function UIMagicWishFight:update()
    if AinGrandeCache.end_time and AinGrandeCache.end_time ~= 0 and not self.isOver then
        local str = g_getTimeLoadString(self.endtime - g_init_zone_time)
        self.nodes.Text_time:setString(string.format(g_getStrById(14593),str))    
    end
    if self.isOver and self.nextOpen and self.nextOpen > 0 then
        local str = g_getTimeLoadString(self.nextOpen - g_init_zone_time)
        self.nodes.Text_time:setString(string.format(g_getStrById(14595),str))  
    end     
end

function UIMagicWishFight:fight()
    local data = self.floorData[AinGrandeCache.floor+1]
    self.fightFloor = data
    if not data then
        data = self.floorData[AinGrandeCache.floor]
    end
    dump(self.floorData[AinGrandeCache.floor])
    if not self:isGetAward(self.floorData[AinGrandeCache.floor]) then
        local curInfo = self.floorData[AinGrandeCache.floor]
        local reader = aingrade_pb.MSG_AINGRADE_REWARD_REQ()
        reader.id = curInfo.id
        reader.is_first = 0
        NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_REWARD_REQ,reader)
        return
    end
    if self.isShowEff then
        return
    end
    g_openDlgWithName("UIMagicWishFightStand",nil,{data = data })
end

function UIMagicWishFight:openShop()
    g_openDlgWithName("UIIslandShop",nil,{shopId = 44})
end

function UIMagicWishFight:midnightRefresh()
    self.isRefresh = true
    self:getOpenTime()
    NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_GETINFO_REQ) 
end

function UIMagicWishFight:updateUI()
    self:drawUI() 
end

function UIMagicWishFight:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_AINGRADE_GETINFO_RESP then
        if reader.returncode == 0 then
            self.isFrist = false
            if self.oldfloor ~= AinGrandeCache.floor then
                self.isShowEff = true
            end
            if not self.isShowEff then
                self:drawUI()
            else
                if self.isRefresh then
                    self.isRefresh = false
                    self:drawUI()
                end
            end
            if g_manager:find("UIMagicWishFightWin") and AinGrandeCache.floor == #self.floorData then
                g_manager:find("UIMagicWishFightWin"):hideFight()
            end
        end 
    -- elseif msgid == msg_pb.MSGID_AINGRADE_CHALLENGE_RESP and false then
    --     if reader.returncode == 0 then
    --         local isJump = false
    --         if GameUserDefault.getString('magicFight'..g_player.id) ~= "" and GameUserDefault.getString('magicFight'..g_player.id) == "1" then
    --             isJump = true
    --         end
    --         if not isJump then
    --             return
    --         end
    --         self.award = reader.award
    --         self.otherData = self.otherData or {}
    --         self.otherData.award = reader.award
    --         self.otherData.createtime = g_server_time
    --         self.otherData.datalist = {}
    --         for i,v in ipairs(reader.data) do
    --             table.insert(self.otherData.datalist, UILine:getBattleData({data = v}))
    --         end
    --         self.otherData.dataIndex = 1
    --         self.battleData = self.otherData.datalist[self.otherData.dataIndex]
    --         self._args.datalist = self.otherData.datalist
    --         self._args.dataIndex = self.otherData.dataIndex
    --         self:delayFunc(function ( ... )
    --             FightCache.calFightTimes(
    --                 self.otherData.datalist[self.otherData.dataIndex], 
    --                 GameConst.FIGHT_TYPE_5006, 
    --                 self.otherData.datalist[self.otherData.dataIndex].def.name,
    --                 g_player.name,
    --                 self.otherData.datalist[self.otherData.dataIndex].def.name, 
    --                 self.award,
    --                 {
    --                     datalist = self.otherData.datalist[self.otherData.dataIndex],
    --                     dataIndex = 1,
    --                     award = self.award,
    --                 },
    --                 self.otherData.datalist,
    --                 1
    --             )
    --             FightCache.setBattleData(self.otherData.datalist[self.otherData.dataIndex],1,1,self.otherData.datalist,1)
    --             local args = {
    --                 line_type = 39,
    --                 _type = GameConst.FIGHT_TYPE_5006,
    --                 leftName = g_player.name,
    --                 rightname = self.fightFloor.s_Name,
    --                 award = self.award,
    --                 battleData = self.otherData.datalist[self.otherData.dataIndex],
    --                 datalist = self.otherData.datalist,
    --                 dataIndex = self.otherData.dataIndex,
    --             }
    --             g_openDlgWithNameMore("UILine",DlgManager._ui,args)
    --         end)
    --     end
    elseif msgid == msg_pb.MSGID_AINGRADE_REWARD_RESP   then    
        if reader.returncode == 0 then
            self.isOpenbox = true
            self.award = reader
            self.item.Image_5:hide()
            local effect = GameEffect.createEffect(self,4,284,nil,function()
                self.isShowEff = true
                self.isOpenbox = false
                self.item.Image_5:show()
                self.item.Panel_box_effect:hide()
                self.item.Image_5:loadTexture(self.boxOpenImage[3],1)
                self:showAward(reader)
            end,false,true)
            effect:setPosition(cc.p(self.item.Panel_box_effect:getContentSize().width/2,self.item.Panel_box_effect:getContentSize().height/2))
            effect:setAnimation(0,"animation_"..self.OpenBoxInex,false)
            effect:addTo(self.item.Panel_box_effect)
        end       
    end
end

function UIMagicWishFight:onExit()
    if self.isOpenbox then
        g_award(self.award)
    end
end

function UIMagicWishFight:showAward(reader)
    local award = {}
    for i, v in ipairs(reader.award) do
        local data = {}
        data.configid = v.configid
        data.count = v.count
        data.id = v.id
        if v.star and v.star ~= 0 then
            data.star = v.star
        end
        if v.lv and v.lv ~= 0 then
            data.lv = v.lv
        end
        if v.breaklv and v.breaklv ~= 0 then
            data.breaklv = v.breaklv
        end
        table.insert(award, data)
    end
    if  #award == 0 then
        return
    end
    local func = function()
        if AinGrandeCache.floor >= #self.floorData and self:check5006() then
            g_openDlgWithName("UIMagicWishFightSure")
        end
        self.item.Panel_box_effect:show()
        self:drawUI()
    end
    if  #award >= 10 then
        g_openDlgWithName("UIRewardNew",DlgManager._border,{award = award,func = func})
    else
        if g_manager:findMoreAny('UIReward') then
            g_openDlgWithNameMore("UIReward",DlgManager._border,{award = award, moreui= math.random(999999),func = func})
        else
            g_openDlgWithName("UIReward",DlgManager._border,{award = award,func = func})
        end
    end  
end

return UIMagicWishFight
