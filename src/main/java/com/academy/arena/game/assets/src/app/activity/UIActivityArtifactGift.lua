local UIActivityArtifactGift = class("UIActivityArtifactGift",ActBase)

function UIActivityArtifactGift:uiInit( )
    self.csbPath = "res/ccs/UIActivityArtifactGift.csb"
    self:createNode()
    self.Button_once = g_seekWidgetByName(self._root,"Button_once",handler(self,self.getAward))
    self.Button_once.index = 1
    self.Button_five_times = g_seekWidgetByName(self._root,"Button_five_times",handler(self,self.getAward))
    self.Button_five_times.index = 5
    self.Button_reset = g_seekWidgetByName(self._root,"Button_reset",handler(self,self.reset))

    self.Image_tubiao = g_seekWidgetByName(self._root,"Image_tubiao")
    self.Text_score = g_seekWidgetByName(self._root,"Text_score")
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addItem))
    self.Text_must = g_seekWidgetByName(self._root,"Text_must")
    self.Image_item_bg = g_seekWidgetByName(self._root,"Image_item_bg",handler(self,self.choseItems))
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openRule))
    self.Image_33 = g_seekWidgetByName(self._root,"Image_33"):hide()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/ActivityArtifact/activityartifact_gift_1037_1.png",self)
    self.effect  = GameEffect.createEffect(self,4,161,nil,nil,false,false)
    self.effect:addTo(self.nodes.Panel_box_effect)
	self.effect:setPosition(self.nodes.Panel_box_effect:getContentSize().width/2,self.nodes.Panel_box_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation_1",true)
end
function UIActivityArtifactGift:drawUI( )
    self.nodes.ListView_things:removeAllChildren()
    self.choseItems = {}
    self.currBigAward = {}
    self.award = {}
    self.resetData = {}
    self.currBigIndex = 0
    self.bigIndex = 0
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 9012 then
            self.currBigIndex = v.progress
            self.bigIndex = v.index
        end
        if v.ruletype == 9011 then
            if v.condition[5] == 1 then
                self.Button_once.data = v
            else
                self.Button_five_times.data = v
            end
        end
        if v.ruletype == 9005 and v.condition[3] == 1 then
            table.insert( self.choseItems,v )
        end
        if v.ruletype == 9005 and v.condition[3] == 0 and v.progress == 0 then
            local award = table.clone(v.award[1])
            award.isBig = false
            table.insert( self.award,award )
        end
        if v.ruletype == 9016 then
            self.resetData = v
        end
        if v.ruletype == 9015 then
            
            self.Text_must:setString(string.format( g_getStrById(2376),v.condition[1] - v.progress ))
        end
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/ActivityArtifact/activityartifact_gift_"..self.data.activityid..'_'..self.data.picture..".png",self)

    g_loadTextureByCode(self.nodes.Image_tubiao,"res/icon/Item/item_"..g_tab("TAB_Item",self.Button_once.data.condition[2],"Icon")..".png",self)
    self.nodes.Text_score:setString(g_getBigNumString(ItemCache.getItemCount(self.Button_once.data.condition[2])))
    g_showItemTips(self.nodes.Image_tubiao,{configid =self.Button_once.data.condition[2] })
    
    g_loadTextureByCode(self.nodes.Image_ball,"res/icon/Item/item_"..g_tab("TAB_Item",self.Button_once.data.condition[2],"Icon")..".png",self)
    self.nodes.Text_once:setString(g_getStrById(2378))
    g_loadTextureByCode(self.nodes.Image_ball_five,"res/icon/Item/item_"..g_tab("TAB_Item",self.Button_once.data.condition[2],"Icon")..".png",self)
    self.nodes.Text_five_times:setString(g_getStrById(2379))
    -- g_loadTextureByCode(self.nodes.Image_title,"")
    self.Image_item_bg:setEnabled(true)
    if self.currBigIndex ~= 0 then
        for i,v in ipairs(self.choseItems) do
            if v.index == self.currBigIndex  then
                if v.progress == 0 then
                    self.currBigAward = table.clone(v.award[1])
                    self.currBigAward.isBig = true
                end
                
                
                self:drawChoseItem(v.award[1])
                break
            end
        end
    else
        self.nodes.Panel_item_show:removeAllChildren()
        self.nodes.Button_add_chose:show()
    end
    if next( self.currBigAward) then
        table.insert( self.award, 1 ,self.currBigAward )
    end
    self.Image_33:hide()
    self.isGetBigAward = false
    if self.currBigIndex == 0 then
        self.Text_must:setString( g_getStrById(2436))
    elseif    self.currBigIndex ~= 0 and not next( self.currBigAward) then
        self.Text_must:setString( g_getStrById(2442))
        self.Image_33:show()
        self.Image_item_bg:setEnabled(false)
        self.isGetBigAward = true
    end
    g_disGray(self.Button_five_times)    
    if #self.award < self.Button_five_times.data.condition[5] then
        g_gray(self.Button_five_times)
    end
    -- if #self.award == 0 then
    --     self.Image_item_bg:setEnabled(true)
    -- end
    self:stopAllActions()
    g_createListViewItem(self, self.nodes.ListView_things, 5, self.award, self.nodes.Panel_item, handler(self, self.drawItem), #self.award)

end

function UIActivityArtifactGift:openRule()
    g_openDlgWithName("UIActivityArtifactGiftShow",DlgManager._window,{data = self.data})
end

function UIActivityArtifactGift:getAward(sender)
    if self.isAction  then
        return 
    end
    if #self.award < sender.data.condition[5]   then
        return 
    end
    if self.currBigIndex == 0 then
        g_showTipsById(2435)
        return 
    end

    if ItemCache.getItemCount(sender.data.condition[2]) < sender.data.condition[4]then
        g_showItemNotEnough(sender.data.condition[2])
        return 
    end
    local func = function()
        self.isAction = true
        local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
        reader.gmid = self.gmid
        reader.index = sender.data.index
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
    end
    if self.isGetBigAward then
        g_openDlgWithName("UISureAgain"):setData( g_getStrById(2438) , function( ... )
            func()
        end,nil,2)
    else
        func()    
    end
    
    
    
   
end

function UIActivityArtifactGift:addItem( ... )
    g_showItemNotEnough(self.Button_once.data.condition[2])
end

function UIActivityArtifactGift:reset( ... )
    g_openDlgWithName("UISureAgain"):setData( g_getStrById(2437) , function( ... )
        local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
        reader.gmid = self.gmid
        reader.index = self.resetData.index
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
    end,nil,2)
    
end

function UIActivityArtifactGift:drawItem(item)
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
    -- nitem:setScale(0.8)
    local Image_reward = g_seekWidgetByName(item,"Image_reward"):hide()
    local Panel_1 = g_seekWidgetByName(item,"Panel_reward")
    if item.data.isBig then
        Image_reward:show()
    end
    Panel_1:addChild(nitem)
    g_showItemTips(Panel_1,{configid = item.data.configid})
end


function UIActivityArtifactGift:choseItems(  )
    g_openDlgWithName("UIActivityArtifactChoose",DlgManager._window,{data = self.choseItems ,currBigIndex = self.currBigIndex})
end

function UIActivityArtifactGift:drawChoseItem(item)
    if not item then
        return 
    end
    self.nodes.Panel_item_show:removeAllChildren()
    local nitem = G_ItemAll:icon({configid = item.configid,netData = item})
    self.nodes.Panel_item_show:addChild(nitem)
    self.nodes.Button_add_chose:hide()
    
end

function UIActivityArtifactGift:ChoseItem(index)
    if index == 0 then
        return 
    end
    self.nodes.Panel_box_effect:removeAllChildren()
    self.effect  = GameEffect.createEffect(self,4,161,nil,function ()
        self.effect:setAnimation(0,"animation_1",true)
    end,false,false)
    self.effect:addTo(self.nodes.Panel_box_effect)
	self.effect:setPosition(self.nodes.Panel_box_effect:getContentSize().width/2,self.nodes.Panel_box_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation_4",false)
    local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.gmid
    reader.index = self.bigIndex
    reader.param:append(index)
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
end

function UIActivityArtifactGift:update()
    local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_last_time:setString(str)
end

function UIActivityArtifactGift:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
        printLog(reader)
        if reader.award then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count =  v.count
                table.insert( award,data )
            end
            self.caward = award
            dump(award)
            if #self.caward ~= 0 then
                self.nodes.Panel_box_effect:removeAllChildren()
                self.effect  = GameEffect.createEffect(self,4,161,nil,function ()
                    self.effect:setAnimation(0,"animation_1",true)
                    
                end,false,false)
                
                self.effect:addTo(self.nodes.Panel_box_effect)
                self.effect:setPosition(self.nodes.Panel_box_effect:getContentSize().width/2,self.nodes.Panel_box_effect:getContentSize().height/2)
                self.effect:setAnimation(0,"animation_2",false)
                g_delayTrigger(1,function (  )
                    dump("=============")
                    self.isAction = false
                    g_award(reader)
                end)
            end
            
        end
        
    end    

end

function UIActivityArtifactGift:onTuichu( ... )
    if self.isAction and #self.caward ~= 0 then
        -- g_award(self.award)
        if  #self.caward >= 10 then
            g_openDlgWithName("UIRewardNew",DlgManager._border,self.caward)
        else
            g_openDlgWithName("UIReward",DlgManager._border,self.caward)
        end 
    end
end

return UIActivityArtifactGift