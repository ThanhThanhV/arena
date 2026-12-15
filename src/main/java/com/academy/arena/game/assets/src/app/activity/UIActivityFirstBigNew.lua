local UIActivityFirstBigNew = class("UIActivityFirstBigNew",ActBase)

function UIActivityFirstBigNew:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityFirstBigNew.csb'
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.imageArr = {}
    self.image = {}
    self.size = {}
    self.posArr = {}
    -- for i=1,3 do
    --     local image = g_seekWidgetByName(self._root,"Image_character_"..i)
    --     local pic = "res/icon/UIActivity/activity_first_big_"..i..".png"
    --     table.insert( self.posArr, ccp(image:getPositionX(),image:getPositionY()) )
    --     table.insert( self.size, {width =image:getContentSize().width, height =image:getContentSize().height} )
    --     table.insert( self.imageArr,image )
    --     table.insert( self.image, pic)
    -- end
    self.Panel_39 = g_seekWidgetByName(self._root,"Panel_39")
    -- self.Panel_one_hundred_six = g_seekWidgetByName()
    
    self.Image_bg_big = g_seekWidgetByName(self._root,"Image_bg_big")
    self.panel_six = g_seekWidgetByName(self._root,"Panel_six")
    self.Panel_hundred = g_seekWidgetByName(self._root,"Panel_hundred")

    self.Text_recharge = g_seekWidgetByName(self._root,"Text_recharge")
    self.Button_go_recharge = g_seekWidgetByName(self._root,"Button_go_recharge",handler(self,self.recharge))
    self.Button_go_recharge:setEnabled(true)
    self.Image_name = g_seekWidgetByName(self._root,"Image_name")
    self.Button_hundred = g_seekWidgetByName(self._root,"Button_hundred",handler(self,self.changeType),nil,1.2)
    self.Button_six = g_seekWidgetByName(self._root,"Button_six",handler(self,self.changeType),nil,1.2)
    self.Button_eight = g_seekWidgetByName(self._root,"Button_eight",handler(self,self.changeType),nil,1.2)
    self.Button_hundred.index = 3
    self.Button_six.index = 1
    self.Button_eight.index = 2
    self.timer1 = nil
    self.timernum1 = 1
    self.selectPage = 1

    -- self.poss = {
	-- 	{self.nodes.Panel_equip_4:getPositionX(),self.nodes.Panel_equip_4:getPositionY()},
	-- 	{self.nodes.Panel_equip_3:getPositionX(),self.nodes.Panel_equip_3:getPositionY()},
	-- 	{self.nodes.Panel_equip_2:getPositionX(),self.nodes.Panel_equip_2:getPositionY()},
	-- 	{self.nodes.Panel_equip_1:getPositionX(),self.nodes.Panel_equip_1:getPositionY()},
	-- }

    for i=1,2 do
        local node = g_seekWidgetByName(self._root,"Panel_equip_"..i)
        node.x = node:getPositionX()
        node.y = node:getPositionY()

        self:moveAction(node)
    end
    self:delayFunc(function ( ... )
        for i=3,4 do
            local node = g_seekWidgetByName(self._root,"Panel_equip_"..i)
            node.x = node:getPositionX()
            node.y = node:getPositionY()
    
            self:moveAction(node)
        end
    end,0.8)
    
    self.nodes.Panel_cut_effect:setEnabled(false)

    self.nodes.Button_right_six:hide()
    self.nodes.Button_lift_six:hide()
    self.nodes.Button_lift:hide()
    self.nodes.Button_right:hide()
    self.nodes.Button_right_eight:hide()
    self.nodes.Button_lift_eight:hide()

    UIBase:addTouchEventListenerWithType(self.nodes.Button_right_six,handler(self,self.changeItem))
    self.nodes.Button_right_six.index = 1
    UIBase:addTouchEventListenerWithType(self.nodes.Button_lift_six,handler(self,self.changeItem))
    self.nodes.Button_lift_six.index = -1

    UIBase:addTouchEventListenerWithType(self.nodes.Button_right_eight,handler(self,self.changeItem))
    self.nodes.Button_right_eight.index = 1
    UIBase:addTouchEventListenerWithType(self.nodes.Button_lift_eight,handler(self,self.changeItem))
    self.nodes.Button_lift_eight.index = -1

    UIBase:addTouchEventListenerWithType(self.nodes.Button_right,handler(self,self.changeItem))
    self.nodes.Button_right.index = 1
    UIBase:addTouchEventListenerWithType(self.nodes.Button_lift,handler(self,self.changeItem))
    self.nodes.Button_lift.index = -1

    self.isFrist = true
    self:imageCarousel()

    self.nodes.Panel_auto:hide()
    -- self.nodes.Image_bg_big:hide()
--     明日奈：31514
-- 斩魄：21512
-- 笠：11512
    -- self.heroname = { 31514,11512,21512}
    self.heroname = { 11514,11514,11514}
    for i=1,3 do
        local Image_name =  g_seekWidgetByName(self._root, 'Image_name_'..i, function()
            local heroData = LocalData.getHeroBaseInfo(g_tab("TAB_GlobleValue", 1100000, 'Value'), 5)
            g_openDlgWithName("UIHandbook",DlgManager._tips,{single = true, selectRaceType = heroData.HeroRace, starMod = heroData, isHide = true, allDatas = {heroData}})
            -- g_closeActivityView()
        end)
        
        g_seekWidgetByName(Image_name,"Button_look", function()
            local heroData = LocalData.getHeroBaseInfo(g_tab("TAB_GlobleValue", 1100000, 'Value'), 5)
            g_openDlgWithName("UIHandbook",DlgManager._tips,{single = true, selectRaceType = heroData.HeroRace, starMod = heroData, isHide = true, allDatas = {heroData}})
            -- g_closeActivityView()
        end)
        g_seekWidgetByName(Image_name,"Text_name_"..i):setString(g_tab("TAB_Item",tonumber(g_tab("TAB_GlobleValue", 1100000, 'Value')),"s_Name"))
    end
    self.Panel_names = {1400112,1400212,1400312,1400412}
    for i=1,4 do
        local Panel_equip = g_seekWidgetByName(self._root, 'Panel_equip_'..i)
        local Panel_name = g_seekWidgetByName(self._root, 'Panel_name_'..i)
        g_seekWidgetByName(Panel_name,"Text_name"):setString(g_tab("TAB_Item",self.Panel_names[i],"s_Name"))
        g_showItemTips(Panel_equip, {configid = g_tab("TAB_GlobleValue", 10275 + i - 1, 'Value')})
        g_showItemTips(Panel_name, {configid = g_tab("TAB_GlobleValue", 10275 + i - 1, 'Value')})
        local Button_look = g_seekWidgetByName(Panel_name,"Button_look")
        g_showItemTips(Button_look,{configid = g_tab("TAB_GlobleValue", 10275 + i - 1, 'Value')})

    end
   
    
    self:showReddot() --入口红点
end

function UIActivityFirstBigNew:moveAction(node,i)
	local x = node.x
	local y = node.y
    local action1 = cc.MoveTo:create(1.6,cc.p(x,y+16))
    local action2 = cc.MoveTo:create(1.6,cc.p(x,y))
    local callfunc = cc.CallFunc:create(function (  )
    end)
    local seq = cc.Sequence:create(action1,action2,callfunc)
    local RepeatForever = cc.RepeatForever:create(seq)
	
	node:stopAllActions()
    node:runAction(RepeatForever)
end

function UIActivityFirstBigNew:recharge( ... )
    -- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
    self:close()
    g_checkActivityOpenJump(ActBase.RULE_1033)
end

function UIActivityFirstBigNew:changeType(sender)
    if self.isFrist then
    else
        if sender.index == self.selectPage then
            return 
        end
    end
    self.itemNum = 2
    self.isFrist = false
    self.selectPage = sender.index
    if sender.index == 1 or sender.index == 2 then
        self.nodes.Panel_open_effect:removeAllChildren()
        self.nodes.Panel_open_effect:show()
        self.gameEffect = nil
        self.gameEffect = GameEffect.createEffect(self,4, 293, nil, function(event)
            if event.animation == 'innerPage_2' then
                self.gameEffect:setAnimation(0, 'loopAnimation', true)
                -- self.nodes.Panel_auto:show()
                -- self.nodes.Image_bg_big:show()
            end
        end, false, true)
        self.gameEffect:addTo(self.nodes.Panel_open_effect)
        self.gameEffect:setPosition(self.nodes.Panel_open_effect:getContentSize().width / 2, self.nodes.Panel_open_effect:getContentSize().height / 2)
        self.gameEffect:setAnimation(0, 'innerPage_2', false)
        self.nodes.Panel_auto:show()
        self.nodes.Image_bg_big:hide()
        if sender.index == 1 then
            self.nodes.Button_hundred:setBright(true)
            self.nodes.Button_eight:setBright(true)
            self.nodes.Button_six:setBright(false)
            self.nodes.Text_hundred:setColor(cc.c3b(53,51,56 ))
            self.nodes.Text_six:setColor(cc.c3b(111,37,12 ))
            self.nodes.Text_eight:setColor(cc.c3b(53,51,56 ))
            self.nodes.Panel_six:show()
            self.nodes.Panel_eight:hide()
            self.nodes.Panel_hundred:hide()
            self:drawSix()
        else
            self.nodes.Button_hundred:setBright(true)
            self.nodes.Button_eight:setBright(false)
            self.nodes.Button_six:setBright(true)
            self.nodes.Panel_six:hide()
            self.nodes.Panel_eight:show()
            self.nodes.Panel_hundred:hide()
            self.nodes.Text_hundred:setColor(cc.c3b(53,51,56 ))
            self.nodes.Text_six:setColor(cc.c3b(53,51,56 ))
            self.nodes.Text_eight:setColor(cc.c3b(111,37,12 ))
            self:draweight()
        end
    else
        self.nodes.Panel_open_effect:hide()
        self.nodes.Image_bg_big:show()
        self.nodes.Panel_auto:hide()
        self.Button_hundred:setBright(false)
        self.Button_six:setBright(true)
        self.nodes.Button_eight:setBright(true)
        self.nodes.Text_hundred:setColor(cc.c3b(111,37,12 ))
        self.nodes.Text_six:setColor(cc.c3b(53,51,56 ))
        self.nodes.Text_eight:setColor(cc.c3b(53,51,56 ))
        self.panel_six:hide()
        self.Panel_hundred:show()
        self:drawHundred()
    end
    self.Text_recharge:setString(string.format( g_getStrById(1901),self.pro[self.selectPage].progress ))
    if self.pro[self.selectPage].progress >= self.pro[self.selectPage].condition[1] then
        self.nodes.Text_recharge:hide()
        self.nodes.Button_go_recharge:hide()
        self.nodes.Text_recharge_over:show()
    else
        self.nodes.Text_recharge:show()
        self.nodes.Button_go_recharge:show()
        self.nodes.Text_recharge_over:hide()
    end
end

function UIActivityFirstBigNew:draweight()
    if #self.six <= 3 then
        self.nodes.ListView_list_eight:setTouchEnabled(false)
    end 
    self:setList(self.nodes.ListView_list_eight, self.nodes.Panel_one_hundred, self.eight)
end

function UIActivityFirstBigNew:drawSix()
   if #self.six <= 3 then
    self.nodes.ListView_list_six:setTouchEnabled(false)
   end 
    self:setList(self.nodes.ListView_list_six,self.nodes.Panel_one_hundred,self.six)
end

function UIActivityFirstBigNew:drawHundred()
  if #self.hundred <= 3 then
    self.nodes.ListView_list:setTouchEnabled(false)
   end 
    self:setList(self.nodes.ListView_list,self.nodes.Panel_one_hundred,self.hundred)
end

function UIActivityFirstBigNew:changeItem(sender)
    local num = 0
    if sender.index <=0   then
        self.itemNum = self.itemNum - 1
        self.itemNum = math.max( 1,self.itemNum )
        num = self.itemNum 
    else
        self.itemNum = self.itemNum + 1
        self.itemNum = math.min( 6,self.itemNum )
        num = self.itemNum 
    end
    if self.selectPage == 1 then
        -- self.nodes.ListView_list_six:jumpToItem(num, cc.p(0.5,0.5), cc.p(0,0))
    elseif   self.selectPage == 2 then
        -- self.nodes.ListView_list:jumpToItem(num, cc.p(0.5,0.5), cc.p(0,0))  
    end
end

function UIActivityFirstBigNew:setList(node,panel,data)
    node:removeAllItems()
    dump(data)
    for i,v in ipairs(data) do
        local item = panel:clone()
        item.data = v
        local Image_one_bg_hund = g_seekWidgetByName(item,"Image_one_bg_hund")
        local Text_one_hundred = g_seekWidgetByName(item,"Text_one_hundred")
        local Button_one_hundred = g_seekWidgetByName(item,"Button_one_hundred",handler(self,self.getAward))
        local Text_one_re_hun = g_seekWidgetByName(item,"Text_one_re_hun")
        Text_one_re_hun:setString(g_getStrById(126))
        local Image_one_hundred = g_seekWidgetByName(item,"Image_one_hundred")
        local ListView_hundred_one = g_seekWidgetByName(item,"ListView_hundred_one")

        for _i,_v in ipairs(v.award) do
            local panelItem = self.nodes.Panel_item:clone()
            local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
            if nitem then
                panelItem:addChild(nitem)
            else
                print("_v.configid",_v.configid)    
            end
            g_showItemTips(panelItem,{configid = _v.configid})
            ListView_hundred_one:pushBackCustomItem(panelItem)
        end
        dump(v.rewardstatus)
        if v.progress >= v.condition[1] and v.rewardstatus == 0 then
            Image_one_bg_hund:hide()
            Button_one_hundred:show()
            Image_one_hundred:hide()
            if FAXINGNAME == "obt" then
                if node == self.nodes.ListView_list_six and i == 1 and not g_player.isFristBig and (device.platform == "android" or device.platform == "ios")  then
                    g_player.isFristBig = 1
                    sdk_obteventUp("Quanapdau")
                end
            end
        elseif  v.progress >= v.condition[1] and v.rewardstatus > 0 then   
            Image_one_bg_hund:hide()
            Button_one_hundred:hide()
            Image_one_hundred:show()
        elseif     v.progress < v.condition[1] then
            Image_one_bg_hund:show()
            Button_one_hundred:hide()
            Image_one_hundred:hide()
            Text_one_hundred:setString(v.describe)
        end
        Button_one_hundred.data = v
        node:pushBackCustomItem(item)
    end
    for i,v in ipairs(data) do
        if v.progress >= v.condition[1] and v.rewardstatus == 0 then
            -- node:jumpToItem(i, cc.p(0.5,0.5), cc.p(0,0))  
            break
        end
    end
end

function UIActivityFirstBigNew:updateState(index)
    local data = {}
    local node = {}
    print('index', index)
    print('self.selectPage', self.selectPage)
    if self.selectPage == 1 then
        for i,v in ipairs(self.nodes.ListView_list_six:getItems()) do
            print('v.data.index', v.data.index, 'index', index)
            if v.data.index == index then
                g_seekWidgetByName(v,"Image_one_bg_hund"):hide()
                g_seekWidgetByName(v,"Button_one_hundred"):hide()
                g_seekWidgetByName(v,"Image_one_hundred"):show()
            end
        end
        data = self.six
        node = self.nodes.ListView_list_six
    elseif self.selectPage == 2 then
            for i,v in ipairs(self.nodes.ListView_list_eight:getItems()) do
                if v.data.index == index then
                    g_seekWidgetByName(v, "Image_one_bg_hund"):hide()
                    g_seekWidgetByName(v, "Button_one_hundred"):hide()
                    g_seekWidgetByName(v, "Image_one_hundred"):show()
                end
            end
            data = self.eight
            node = self.nodes.ListView_list_eight
    else
        for i,v in ipairs(self.nodes.ListView_list:getItems()) do
            if v.data.index == index then
                g_seekWidgetByName(v,"Image_one_bg_hund"):hide()
                g_seekWidgetByName(v,"Button_one_hundred"):hide()
                g_seekWidgetByName(v,"Image_one_hundred"):show()
            end
        end
        data = self.hundred
        node = self.nodes.ListView_list
    end
    for i,v in ipairs(data) do
        if v.progress >= v.condition[1] and v.rewardstatus == 0 then
            -- node:jumpToItem(i, cc.p(0.5,0.5), cc.p(0,0))   
            break
        end
    end
end

function UIActivityFirstBigNew:getAward(sender)
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end
function UIActivityFirstBigNew:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
        -- printLog(reader)
		-- for i,v in ipairs(self.data.rule) do
            -- if v.index == reader.index then
                dump(self.data.rule)
                print('reader.index', reader.index)
                print('reader.rewardstatus', reader.rewardstatus)
                for i,v in ipairs(self.data.rule) do
                    if v.index == reader.index then
                        v.rewardstatus = reader.rewardstatus
                    end   
                end
                dump(self.data.rule)
                -- self.data.rule[reader.index].rewardstatus = reader.rewardstatus
                -- self:drawUI()
                self.isFrist = true
                -- self:changeType({index = self.selectPage})
                -- self:changeItem({index = self.itemNum})
                self.isDrawUI = true
                self:drawUI()
                self:updateState(reader.index)
			-- end
		-- end
	end
end
function UIActivityFirstBigNew:drawUI()
    if self.isDrawUI  then
        self.isDrawUI =nil
        return 
    end
    
    self.six = {}
    self.eight = {}
    self.hundred = {}
    self.pro = {}
    self.proType = 0
    self.proType2 = 0
    self.proType3 = 0

    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 1001 or v.ruletype == 1033 then
            if self.proType == 0 then 
                self.proType = v.condition[1]
                self.proType2 = v.condition[1]
            end

            if self.proType ~= v.condition[1] and self.proType == self.proType2 then 
                self.proType2 = v.condition[1]
            else
                self.proType3 = v.condition[1]
            end

        end
         if v.ruletype == 1033 or v.ruletype == 1001 then
            table.insert( self.pro,v )
        end
    end
    -- dump(self.data)
  
    for i,v in ipairs(self.data.rule) do
        if v.condition[2] == self.proType then
            table.insert( self.six, v )
        elseif  v.condition[2] == self.proType2  then
            if v.progress >= v.condition[1] and v.rewardstatus == 0 then
                self.selectPage = 2
            end
            table.insert( self.eight, v )
        elseif v.condition[2] == self.proType3 then
            if v.progress >= v.condition[1] and v.rewardstatus == 0 then
                self.selectPage = 3
            end
             table.insert( self.hundred, v )
        end
        -- if v.ruletype == 1001 or v.ruletype == 1033 then
        --     self.proType = v.condition[1]
        -- end
        -- if v.ruletype == 1033 or v.ruletype == 1001 then
        --     table.insert( self.pro,v )
        -- end
    end
    
    -- dump(self.data)
    self:changeType({index = self.selectPage})
    
end

function UIActivityFirstBigNew:imageCarousel()
    
 --    local schedule = CCDirector:sharedDirector():getScheduler()
 --    self.Panel_39:hide()
 --    self.nodes.Image_1:show()
 --    self.timer1 = schedule:scheduleScriptFunc(handler(self,self.funcall), 2, false) 
 --    self.effectnum = 1
 --    self.effect  = GameEffect.createEffect(self,4,110,nil,nil,false,false)
 --    self.effect:addTo(self.Panel_39)
	-- self.effect:setPosition(self.Panel_39:getContentSize().width/2,self.Panel_39:getContentSize().height/2)
	-- self.effect.effect:setAnimation(0,"animation1",true)
end

function UIActivityFirstBigNew:funcall()
    -- 110

    -- self.timer1 = schedule:scheduleScriptFunc(function ( ... )
        self.effect.effect:setAnimation(0,"animation"..self.effectnum,false)
        self.nodes.Image_1:hide()

        self.Panel_39:show()

        self.effectnum = self.effectnum + 1
        if self.effectnum >3 then
            self.effectnum = 1
        end
        self.Image_name:loadTexture("ui_activityfirstbig_"..(14+self.effectnum).. ".png",1)
    -- end, 3, false)
    
    -- for i,v in ipairs(self.imageArr) do
    --     v:hide()
    -- end    
    --     if i == 1 then
    --         v:setZOrder(2)
    --     elseif i == 2 then
    --         v:setZOrder(1)  
    --     elseif i == 3 then  
    --         v:setZOrder(1)      
    --     end
    --      -- 位置数组  
    --     local array
    --     if i == 1 then
    --         array = {  
    --             cc.p(self.posArr[1].x, self.posArr[1].y),  
    --             cc.p(self.posArr[1].x+100, self.posArr[1].y-50),  
    --             cc.p(self.posArr[2].x, self.posArr[2].y),  
    --           } 
    --     elseif i == 2 then
    --         array = {  
    --             cc.p(self.posArr[2].x, self.posArr[2].y),  
    --             cc.p(self.posArr[2].x+100, self.posArr[2].y+50), 
    --             cc.p(self.posArr[3].x, self.posArr[3].y),  
    --           } 
    --     elseif i == 3 then
    --         array = {  
    --             cc.p(self.posArr[3].x, self.posArr[3].y),
    --             cc.p(self.posArr[3].x-100, self.posArr[3].y+50),
    --             cc.p(self.posArr[1].x, self.posArr[1].y),   
    --           } 
    --     end
        
    --     local callFun = cc.CallFunc:create(function ()
    --         g_loadTextureByCode(v,self.image[i])
    --         v:setContentSize(self.size[i].width,self.size[i].height)
    --         v:setPosition(cc.p(self.posArr[i].x, self.posArr[i].y))
    --         if i == 1 then
    --             v:setZOrder(2)
    --         else
    --             v:setZOrder(1)    
    --         end
    --     end)
    --     local action = cc.BezierTo:create(0.5, array) 
    --     local seq = cc.Sequence:create(action,callFun)  
         
    --     v:runAction(seq)
        
         
    -- end
    -- local temp = self.image[1]
    -- self.image[1] = self.image[3]
    -- self.image[3] = self.image[2]
    -- self.image[2] = temp

    -- local tempSize = self.size[1]
    -- self.size[1] = self.size[3]
    -- self.size[3] = self.size[2]
    -- self.size[2] = tempSize
end

function UIActivityFirstBigNew:killbanner()
    -- self.timernum1 = 1
    -- local schedule = CCDirector:sharedDirector():getScheduler()
    -- schedule:unscheduleScriptEntry(self.timer1)
end

function UIActivityFirstBigNew:onExit()
    self:killbanner()
end
return UIActivityFirstBigNew