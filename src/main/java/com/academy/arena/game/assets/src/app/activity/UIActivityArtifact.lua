local UIActivityArtifact = class("UIActivityArtifact",ActBase)

function UIActivityArtifact:uiInit()
    self.csbPath = "res/ccs/UIActivityArtifact.csb"
    self:createNode()
    self.items = {}
    for i = 1, 30 do
        local Panel_rock = g_seekWidgetByName(self._root,"Panel_rock_"..i)
        table.insert( self.items,Panel_rock )
    end
    
    self.nodes.Image_roll:hide()
    self.speed = 300
    self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
    -- self.Image_statue = g_seekWidgetByName(self._root,"Image_statue",handler(self,self.openFight))
    self.hero.effect:setTimeScale(0.8)
    self.hero:setAnimation(0,"holdon",true)
    self.hero:setScale(0.3)
    self.hero:addTo(self.nodes.Panel_hero)
    self.hero:setPosition(self.nodes.Panel_hero:getContentSize().width/2,0)
    self.Button_white_dice = g_seekWidgetByName(self._root,"Panel_white_touch",handler(self,self.speet))
    self.Button_red_dice = g_seekWidgetByName(self._root,"Panel_red_touch",handler(self,self.speet))
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.question))
    self.Button_white_dice.index = 1
    self.Button_red_dice.index = 2 
    self.index = 1
    self.Panel_mask = g_seekWidgetByName(self._root,"Panel_mask",handler(self,self.openBigFight),nil,1.0)
    self.Panel_build = g_seekWidgetByName(self._root,"Panel_build",handler(self,self.openFight),nil,1.0)
    self.Button_place = g_seekWidgetByName(self._root,"Button_place",handler(self,self.showBuild))
    self.buildIndex = 1
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.buyRedCount))
    self.Image_god_home = g_seekWidgetByName(self._root,"Image_god_home",handler(self,self.openBigFight_god))
    self.nodes.Image_red_number_bg:hide()
    self.nodes.Image_big_nuamber_bg:show()
    self.nodes.Image_jihuo_circle:hide()
    self.nodes.Image_white_bg:hide()
    self.nodes.Image_red_bg:show()
    self.currPos = {}
    self:showBuild()

end

function UIActivityArtifact:openBigFight_god(sender)
    for i,v in ipairs(self.build) do
        if v.rewardstatus == 0 then
            local item = self.buildCell[i]
            local node = g_seekWidgetByName(item,"Panel_effect")
            local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,true,false)
            gameEffect:setPosition(node:getContentSize().width/2, 0)
            gameEffect:addTo(node)
            gameEffect:setAnimation(0,'animation',false)
            gameEffect:setScale(0.5)
        end
    end
    if sender.data.progress ~= 0 then
        local data = sender.data
        g_openDlgWithName("UIActivityArtifactFight",DlgManager._window,{gmid = self.gmid,data = data,worldLv = self.worldLv,aviewbase = self.aviewbase})
    else
        g_showListTips(2404)
    end
end

function UIActivityArtifact:showBuild(  )
    local pos = self.nodes.Panel_landmark:getPosition()
    if self.buildIndex == 1 then
        self.buildIndex = 2
		-- self._actions:play("move_close",false)
        local moveTo = cc.MoveTo:create(0.2,cc.p(self.nodes.Panel_landmark:getPositionX() -self.nodes.Panel_landmark:getContentSize().width ,self.nodes.Panel_landmark:getPositionY()))
        self.nodes.Panel_landmark:runAction(moveTo)
		self.nodes.Image_arrow:setScaleX(-1)
	elseif self.buildIndex == 2 then
        self.buildIndex = 1
		-- self._actions:play("move_show",false)
        local moveTo = cc.MoveTo:create(0.2,cc.p(self.nodes.Panel_landmark:getPositionX() +self.nodes.Panel_landmark:getContentSize().width ,self.nodes.Panel_landmark:getPositionY()))
        self.nodes.Panel_landmark:runAction(moveTo)
		self.nodes.Image_arrow:setScaleX(1)
	end
end

function UIActivityArtifact:drawUI( ... )
    -- if not next(self.shaiziData) then
        if self.isMove then
            return 
        end
        self.shaiziData = {}
        self.build = {}
        self.buildCell = {}
        self.worldLv = 0
        self.buyCount = {}
        for i,v in ipairs(self.data.rule) do
            if v.ruletype == 9006 then
                table.insert( self.shaiziData, v )
            end
            if v.ruletype == 9012 then
                self.currPos =  v
                if v.progress == 0 then
                    self.pos = 0
                else
                    self.pos = v.progress    
                end
            end
            if v.ruletype == 9017 then
                if v.condition[2] == 1 then
                    self.Button_white_dice.data = v
                    self.nodes.Text_number_white:setString(v.progress)
                    self.nodes.Text_number_1:setString(v.progress)
                else
                    self.Button_red_dice.data = v
                    self.nodes.Text_number_red:setString(v.progress)
                    self.nodes.Text_number_2:setString(v.progress)
                end
            end
            if v.ruletype == 9018 then
                self.reTime = v.progress
            end
            if v.ruletype == 9019 then
                self.worldLv = v.progress
            end
            if v.ruletype == 9020 then
                self.buyCount = v
            end
        end
        if self.index == 2 then
            self.nodes.Text_time_huifu:setString(g_getStrById(2464))
            self.nodes.Text_huifu_time:setString(string.format( g_getStrById(2465), self.buyCount.condition[1]- self.buyCount.progress))
        end
        for i,v in ipairs(self.items) do
            local cell = self.nodes.Panel_rock:clone()
            local data = self.shaiziData[i]
            local award = data.award[1]
            local Image_rock_1 = g_seekWidgetByName(cell,"Image_rock_1"):hide()
            local Image_rock_2 = g_seekWidgetByName(cell,"Image_rock_2"):hide()
            local Image_item = g_seekWidgetByName(cell,"Image_item")
            local Image_build = g_seekWidgetByName(cell,"Image_build")
            local Text_number = g_seekWidgetByName(cell,"Text_number")
            local Panel_rock_effect = g_seekWidgetByName(cell,"Panel_rock_effect")
            local Image_36 = g_seekWidgetByName(cell,"Panel_effect"):hide()
            local Image_hubble = g_seekWidgetByName(cell,"Image_hubble")
            local Panel_item_touch = g_seekWidgetByName(cell,"Panel_item_touch")
            if i>=24 or i<=8  then
                Image_rock_1:show()
                Image_rock_2:hide()    
            else
                Image_rock_1:hide()
                Image_rock_2:show()
            end
            v.data = data
            cell.data = data
            Panel_item_touch.data = data
            if data.condition[4] ~= 0 then
                Image_build:show()
                Image_item:hide()
                Text_number:hide()
                table.insert( self.build,data )
                table.insert( self.buildCell,cell )
                UIBase:addTouchEventListenerWithType(Panel_item_touch,handler(self,self.openFight),nil,1)
                g_loadTextureByCode(Image_build,"res/icon/ActivityArtifact/activityartifact_event_"..data.condition[4] ..".png",self)
                if data.progress == 0 then
                    Image_build:getVirtualRenderer():setState(1)
                    
                    -- local gameEffect = GameEffect.createEffect(self,4,72,nil,nil,false,true)
                    -- gameEffect:setPosition(Image_36:getContentSize().width/2, 0)
                    -- gameEffect:addTo(Image_36)
                    -- gameEffect:setAnimation(0,'animation',true)
                    -- gameEffect:setScale(0.5)
                else
                    Image_build:getVirtualRenderer():setState(0)    
                end
                if data.rewardstatus ~= 0 then
                    local effect  = GameEffect.createEffect(self,4,63,nil,nil,false,false)
                    effect:addTo(Panel_rock_effect)
                    effect:setPosition(Panel_rock_effect:getContentSize().width/2,0)
                    effect:setAnimation(0,"animation",true) 
                end
                Image_36:show()
                -- self:moveAction(Image_36)
                Image_hubble:hide()
            else
                Text_number:setString(g_getBigNumString(award.count))
                Image_build:hide()
                g_showItemTips(Panel_item_touch,{configid =g_tab("TAB_Item",award.configid,"Icon") })
                g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",award.configid,"Icon")..".png",self)
            end
            v.cell = Image_rock_1
            if v.item then
                v.item:removeFromParent()
                v.item = nil
            end
            v.item = cell
            v:addChild(cell)
            
            cell:setPosition(cc.p(0,v:getContentSize().height / 2))
        end
    -- end
    -- for i,v in ipairs(self.data.rule) do
       
        
    -- end
    -- dump(self.reTime)

    self.Image_god_home.data = self.shaiziData[#self.shaiziData]
    self.Panel_mask.data = self.shaiziData[#self.shaiziData]
    if self.Panel_mask.data.rewardstatus ~= 0 then
        self.nodes.Image_jihuo_circle:show()
    end
    self.nodes.Panel_god_effect:removeAllChildren()
    if self.Panel_mask.data.progress ~= 0 then
        self.nodes.Image_mask:hide()
        self.nodes.Image_lock:hide()
        self.nodes.Text_six_unlock:setString(self.Panel_mask.data.describe)
    else
        local effect  = GameEffect.createEffect(self,4,166,nil,nil,false,false)
        effect:setScale(0.3)
        effect:addTo(self.nodes.Panel_god_effect)
        effect:setPosition(self.nodes.Panel_god_effect:getContentSize().width/2,0)
        effect:setAnimation(0,"animation",true)    
    end
    
    g_loadTextureByCode(self.nodes.Image_picture_big,"res/icon/ActivityArtifact/activityartifact_event_"..self.Panel_mask.data.condition[4] ..".png",self)

    if self.currPos.progress ~= 0 then
        local pos = self.items[self.currPos.progress].cell:getWorldPosition()
        self.nodes.Panel_hero:setPosition(pos.x,self.nodes.Panel_hero:getContentSize().height/2 + pos.y +self.items[self.pos].cell:getContentSize().height/8)
    else
        local pos = self.nodes.Image_start_rock:getWorldPosition()
        self.nodes.Panel_hero:setPosition(pos.x,self.nodes.Panel_hero:getContentSize().height/2 + pos.y +self.nodes.Image_start_rock:getContentSize().height/8)
    end
    self:drawBuildList()
end

function UIActivityArtifact:moveAction(node)
	local x = node:getPositionX()
	local y = node:getPositionY()
    local action1 = cc.MoveTo:create(1.2,cc.p(x,y+6))
    local action2 = cc.MoveTo:create(1.2,cc.p(x,y))
    local callfunc = cc.CallFunc:create(function (  )
    	-- self:moveAction(node,i)
    end)
    local seq = cc.Sequence:create(action1,action2,callfunc)
    local RepeatForever = cc.RepeatForever:create(seq)
	
	node:stopAllActions()
    node:runAction(RepeatForever)
	-- node:setPosition()
end

function UIActivityArtifact:drawBuildList()
    self.nodes.ListView_mark:removeAllChildren()
    local num = 3
	local boder = 0 
	local layout = nil
	local margin = self.nodes.ListView_mark:getItemsMargin()
	local allMargin = (#self.build - 1)*margin
	self.nodes.ListView_mark:removeAllItems()
	local _size = self.Panel_build:getContentSize()
	local itemWidth = self.Panel_build:getContentSize().width
	local itemHeight = self.Panel_build:getContentSize().height
	local listViewWidth = self.nodes.ListView_mark:getContentSize().width
    for i,v in ipairs(self.build) do
        local item = self.Panel_build:clone()
        item.index = i
        item.data = v
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        local Image_picture = g_seekWidgetByName(item,"Image_picture_small")
        local Image_gray = g_seekWidgetByName(item,"Image_gray")
        local Text_name = g_seekWidgetByName(item,"Text_name")
        -- local Text_six_unlock = g_seekWidgetByName(item,"Text_six_unlock")
        local Image_jihuo = g_seekWidgetByName(item,"Image_jihuo_angle"):hide()
        g_loadTextureByCode(Image_picture,"res/icon/ActivityArtifact/activityartifact_event_"..v.condition[4] ..".png",self)
        Text_name:setString(v.describe)
        if v.rewardstatus ~= 0 then
            
            Image_jihuo:show()
        end
        if v.progress ~= 0 then
            Image_gray:hide()
        end
        layout:addChild(item)
        if not layout:getParent() then
            self.nodes.ListView_mark:pushBackCustomItem(layout)
        end
    end
end

function UIActivityArtifact:openBigFight(sender)

    for i,v in ipairs(self.build) do
        if v.rewardstatus == 0 then
            local item = self.buildCell[i]
            local node = g_seekWidgetByName(item,"Panel_effect")
            local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,true,false)
            gameEffect:setPosition(node:getContentSize().width/2, 0)
            gameEffect:addTo(node)
            gameEffect:setAnimation(0,'animation',false)
            gameEffect:setScale(0.5)
        end
    end
    if sender.data.progress ~= 0 then
        local data = sender.data
        g_openDlgWithName("UIActivityArtifactFight",DlgManager._window,{gmid = self.gmid,data = data,worldLv = self.worldLv,aviewbase = self.aviewbase})
    else
        g_showListTips(2404)    
    end
    -- local data = sender.data
    -- g_openDlgWithName("UIActivityArtifactFight",DlgManager._window,{gmid = self.gmid,data = data,worldLv = self.worldLv,aviewbase = self.aviewbase})
end

function UIActivityArtifact:openFight(sender)
    if not sender.data then
        return 
    end
    if sender.data.progress == 0 and  sender.index then
        local Image_36 = g_seekWidgetByName(self.buildCell[sender.index],"Panel_effect"):show()
        local gameEffect = GameEffect.createEffect(self,4,72,nil,nil,true,false)
        gameEffect:setPosition(Image_36:getContentSize().width/2, 0)
        gameEffect:addTo(Image_36)
        gameEffect:setAnimation(0,'animation',false)
        gameEffect:setScale(0.5)
        return 
    end
    local data = sender.data
    g_openDlgWithName("UIActivityArtifactFight",DlgManager._window,{gmid = self.gmid,data = data,worldLv = self.worldLv,aviewbase = self.aviewbase})
end

function UIActivityArtifact:question()
    g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})

end

function UIActivityArtifact:onTuichu( )
    if self.szAward and self.isMove then
        g_award(self.szAward)
    end
end

function UIActivityArtifact:moveFunc()
    self.isMove = true
    self.moveTimes = self.moveTimes or 1
    local nowPos = self.pos
	local nextPos = self.pos+1
    print(self.pos,"posssss")
    if self.moveTimes > self.dianshu then
        self.moveTimes = nil
        self.hero:setAnimation(0,"holdon",true)
        
        g_award(self.szAward)
        -- if self.items[self.pos].data.condition[4]  then
        --     -- body
        -- end
        self.szAward = nil
        self.isMove = false
        if self.items[self.pos].data.condition[4] ~= 0 and self.items[self.pos].data.rewardstatus == 0 then
            self.items[self.pos].data.progress = self.items[self.pos].data.progress == 0 and 1 or self.items[self.pos].data.progress 
            g_openDlgWithName("UIActivityArtifactFight",DlgManager._window,{gmid = self.gmid,data = self.items[self.pos].data,worldLv = self.worldLv,aviewbase = self.aviewbase})
        end
        self:drawUI()
        return 
    end
    if nextPos >30 then
        nextPos = 1
    end
    local nowPostion
    if self.pos == 0 then
        nowPostion = self.nodes.Image_start_rock:getWorldPosition()
        nowPostion = cc.p(nowPostion.x  ,nowPostion.y +self.nodes.Panel_hero:getContentSize().height/2 +self.nodes.Image_start_rock:getContentSize().height/8)

    else
        nowPostion = self.items[nowPos].cell:getWorldPosition()  
        nowPostion = cc.p(nowPostion.x  ,nowPostion.y +self.nodes.Panel_hero:getContentSize().height/2 +self.items[nowPos].cell:getContentSize().height/8)
  
    end
	local nextPosition = cc.p(self.items[nextPos].cell:getWorldPosition())
    nextPosition = cc.p(nextPosition.x  ,nextPosition.y +self.nodes.Panel_hero:getContentSize().height/2+self.items[nextPos].cell:getContentSize().height/8)

	local tem = (nowPostion.x  - nextPosition.x)*(nowPostion.x  - nextPosition.x)   + (nowPostion.y  - nextPosition.y)*(nowPostion.y  - nextPosition.y)
	local len = math.sqrt(tem)
	local time = len/self.speed

	if nextPosition.x > nowPostion.x then
		self.nodes.Panel_hero:setScaleX(1)
	else
		self.nodes.Panel_hero:setScaleX(-1)
	end
    self.hero:setAnimation(0,"move",true)
	local moveTo = cc.MoveTo:create(time,nextPosition)
	local seq = cc.Sequence:create(moveTo,cc.CallFunc:create(function ( ... )
		self.pos = self.pos+1
        self.moveTimes = self.moveTimes + 1
        if self.pos > 30 then
            self.pos = self.pos - 30
        end
        
		self:moveFunc()
	end))
	self.nodes.Panel_hero:runAction(seq)
end

function UIActivityArtifact:speet(sender)
    if self.isMove  then
        return 
    end
    if sender.index ~= self.index then
        if sender.index == 2 then
            self._actions:play("move_change_red",false)
            self.nodes.Image_red_number_bg:show()
            self.nodes.Image_big_nuamber_bg:hide()
            -- self.nodes.Text_time_huifu:hide()
            self.nodes.Text_time_huifu:setString(g_getStrById(2464))
            -- self.nodes.Text_huifu_time:hide()
            self.nodes.Text_huifu_time:setString(string.format( g_getStrById(2465), self.buyCount.condition[1]- self.buyCount.progress))
            self.nodes.Image_red_bg:hide()
            self.nodes.Image_white_bg:show()
        else
            self._actions:play("move_change_white",false)
            self.nodes.Image_red_number_bg:hide()
            self.nodes.Image_big_nuamber_bg:show()
            -- self.nodes.Text_time_huifu:show()
            self.nodes.Text_time_huifu:setString(g_getStrById(2341))
            -- self.nodes.Text_huifu_time:show()
            self.nodes.Image_white_bg:hide()
            self.nodes.Image_red_bg:show()
        end
    else
        if sender.data.progress <= 0 then
            g_showListTips(2457)
            return 
        end
        if sender.index == 1 then
            local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
            reader.gmid = self.gmid
            reader.index = sender.data.index
            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
        else
            g_openDlgWithName("UIActivityArtifactSelect")
            -- self:buyRedCount()
        end
        
        
        -- self:moveFunc()
    end
    self.index = sender.index
end

function UIActivityArtifact:buyRedCount( ... )
    -- body
    dump(self.buyCount)
    if self.isMove then
        return 
    end
    if self.buyCount.condition[1] <= self.buyCount.progress then
        g_showListTips(891)
        return 
    end
    local price = 0
    price = self.buyCount.condition[3]*(self.buyCount.progress+1)
    if self.buyCount.progress+1 >= 4 then
        price = self.buyCount.condition[5]
    end
    g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(2433),self.buyCount.condition[2],price ) , function( ... )
        if ItemCache.getItemCount(self.buyCount.condition[2]) >= price then
            local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
            reader.gmid = self.gmid
            reader.index = self.buyCount.index
            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
        else
            g_showItemNotEnough(self.buyCount.condition[2])
        end
    end,nil,1)
end

function UIActivityArtifact:redSpeet(speet)
    -- self.dianshu = speet
    local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.gmid
    reader.index = self.Button_red_dice.data.index
    reader.param:append(speet)
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
    self.isred = true
    -- self:moveFunc()
end
function UIActivityArtifact:update()
    if self.index == 1 then
        if self.reTime then
            self.nodes.Text_huifu_time:setString(g_getLeaveTimeH(self.reTime - g_server_time + g_init_zone_time))
        end
    end
    local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_time:setString(str)
    
   
    if self.data.endtime < g_server_time then
        self.nodes.Text_time:setString(g_getStrById(1841))
    end
end
function UIActivityArtifact:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
        printLog(reader)
        self.activityIndex = reader.index
        if reader.award then
            self.szAward = reader
        end
        if reader.returnparam then
            
            self.dianshu = reader.returnparam[1]
            print("=================",self.dianshu)
            if self.dianshu and self.dianshu ~= 0 then
                self.nodes.Image_roll:show()
                self.isMove = true
                local effect  = GameEffect.createEffect(self,4,162,nil,function ()
                    self.isred = false
                    self.nodes.Image_roll:hide()
                    self:moveFunc()

                end,true,false)
                effect:addTo(self.nodes.Panel_roll_effect)
                effect:setPosition(self.nodes.Panel_roll_effect:getContentSize().width/2,self.nodes.Panel_roll_effect :getContentSize().height/2)
                if self.isred then
                    effect:setAnimation(0,"red_"..self.dianshu,false)
                else
                    effect:setAnimation(0,"white_"..self.dianshu,false)    
                end
            end
        end

    end    

end
return UIActivityArtifact