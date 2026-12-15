local UIHookReward = class("UIHookReward",UIBase)

function UIHookReward:onInit()
    self.csbPath = "res/ccs/UIHookReward.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.advValue = 0
    self.Text_reward_time = g_seekWidgetByName(self._root,"Text_reward_time")
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Button_drop_show = g_seekWidgetByName(self._root,"Button_drop_show")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.dropId = g_tab("TAB_Level",g_player.levelid,"HangUpReward")
    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.receiveReward))
    self.Button_drop_show = g_seekWidgetByName(self._root,"Button_drop_show",handler(self,self.dropShow))
    self.Panel_effect_action = g_seekWidgetByName(self._root,"Panel_effect_action")
    self.drop = {}
    self.dropid = {}
    self.box = {}
    self.boxId = {}
    self.item = {
        8001,8003,8004,8005
    }
    g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_7.png",self)
    self.BitmapFontLabel_hour_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_1")
    self.BitmapFontLabel_hour_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_2")
    self.BitmapFontLabel_minutes_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_1")
    self.BitmapFontLabel_minutes_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_2")
    self.nodes.Image_no_list:hide()
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
       
        if self.dropId == v.DropID and table.indexOf(self.item,v.DropItemID) then
            self.drop[v.DropItemID] = v
        end
    end
    for i= 1,4 do
        local icon = g_seekWidgetByName(self._root,"Image_icon_"..i)
        
        g_loadTextureByCode(icon,"res/icon/Item/item_"..self.item[i]..".png",self)
        local num = g_seekWidgetByName(self._root,"Text_drop_"..i)
        if  self.drop[self.item[i]]   then
            num:setString(self.drop[self.item[i]].MinDropNum.."/m")
        else
            num:setString(0 .."/m") 
        end
    end

    NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_HANGUP_AWARD_REQ)
end

function UIHookReward:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_CHAPTER_HANGUP_AWARD_RESP then
        
        if reader.returncode == 0 then
            printLog(reader)
            for i,v in ipairs(reader.box) do
                if v.itemid then
                    self.box[i] = {}
                    self.box[i].configid = v.itemid
                    if v.itemid == 8003 then
                        self.advValue = v.itemcount
                    end
                    self.box[i].count = v.itemcount
                    -- table.insert( self.box, v.id)
                end
            end
            -- if not g_box and #self.box ~= 0 then
            --     g_box = self.box
            -- elseif g_box and #self.box ~= 0 then
            --     if  #g_box >= #self.box then
            --         for i,v in ipairs(g_box) do
            --             for k,p in ipairs(self.box) do
            --                 if v.configid == p.configid then
            --                     v.count = v.count + p.count
            --                 end
            --             end
            --         end
            --         self.box = g_box
            --     else
            --         for i,v in ipairs(self.box) do
            --             for k,p in ipairs(g_box) do
            --                 if v.configid == p.configid then
            --                     v.count = v.count + p.count
            --                 end
            --             end
            --         end
            --         g_box = self.box
            --     end
            -- elseif #self.box == 0 and g_box then
            --     self.box = g_box    
            -- end
           
            self:DrawUI()

        end
    elseif msgId == msg_pb.MSGID_BOX_AWARD_RESP then
        if reader.returncode == 0 then
            g_openDlgWithName("UIHangUp",nil,{self.box,self.boxId,2,self.time})
            self.box = {}
            self.boxId = {}
            g_box = {}
            g_player.boxaward_time = g_now_time()
            if g_manager:find("UIHook") then
                g_manager:find("UIHook"):drawBar()
                g_manager:find("UIHook"):updateCatAction()
            end
            if g_is_ios_check and g_manager:find("UIStory") then
                g_manager:find("UIStory"):drawBar()
                g_manager:find("UIStory"):updateCatAction()
            end
            if g_manager:find('UIHookReward') then
                self:close()
            end
            
        end    
    end    
end

function UIHookReward:DrawUI()
    
    if GAME_NAME == "xiyou" then
        self.offline_effect = GameEffect.createEffect(self,4,38)
    else
        self.offline_effect = GameEffect.createEffect(self,4,8)
    end
    self.offline_effect:addTo(self.Panel_effect_action)
    self.offline_effect:setPosition(self.Panel_effect_action:getContentSize().width/2,0)
    self.offline_effect:setAnimation(0,"animation_4",false)
    if #self.box <= 0 then
        self.nodes.Image_no_list:show()
        self.ListView_goods:hide()
    else
        self.ListView_goods:show()
        g_createListViewItem(self,self.ListView_goods,5,self.box,self.Panel_item,handler(self,self.updateItem),#self.box,nil,nil,nil,nil)
    end
end

function UIHookReward:updateItem(item)
    local data = item.data
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    g_showItemTips(item,{configid = data.configid,netData = data})
    item:addChild(nitem)
end

function UIHookReward:update()
    self.vipHookTimeData = {}
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == 30000 then
            table.insert( self.vipHookTimeData,v )
        end
    end
    self.vipHookTime = self.vipHookTimeData[g_player.vipLv+1].u_Configure[1]*60*60
    local time = g_now_time()-g_player.boxaward_time
    if time >= self.vipHookTime then
        time = self.vipHookTime
    end
    self.time = time
    if GAME_NAME == "xiyou" then
        local h,m = self:getLeaveTimeH(time)
        self.BitmapFontLabel_hour_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_1")
        self.BitmapFontLabel_hour_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_2")
        self.BitmapFontLabel_minutes_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_1")
        self.BitmapFontLabel_minutes_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_2")

        local h1 = 0
        local h2 = 0

        local m1 = 0
        local m2 = 0
        if h > 10 then
            h1 = math.floor(h/10)
        end
        h2 = h%10

        if m > 10 then
            m1 = math.floor(m/10)
        end
        m2 = m%10
        
        self.BitmapFontLabel_hour_1:setString(h1)
        self.BitmapFontLabel_hour_2:setString(h2)

        self.BitmapFontLabel_minutes_1:setString(m1)
        self.BitmapFontLabel_minutes_2:setString(m2)


    else
        self.Text_reward_time:setString(self:getLeaveTimeH(time))
    end
    
end



function UIHookReward:getLeaveTimeH(leaveSecond)
    local newHour = math.floor(leaveSecond/3600)
    local newMin = math.floor(leaveSecond%3600/60)
    local newSecond = leaveSecond%60

    if leaveSecond < 0 then
        newHour = 0
        newMin = 0
        newSecond = 0
    end

    if GAME_NAME == "xiyou" then
       return newHour , newMin
    else
        local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
        return str
    end
end

function UIHookReward:receiveReward()
    if ItemCache.getItemCount(8003) +self.advValue > g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit")  then
        g_openDlgWithName("UISureAgain"):setData(g_getStrById(2130),function ()
            NetWorkManager.sendMsg(msg_pb.MSGID_BOX_AWARD_REQ)
        end,nil,2)
    else
        NetWorkManager.sendMsg(msg_pb.MSGID_BOX_AWARD_REQ)
    end
    -- NetWorkManager.sendMsg(msg_pb.MSGID_BOX_AWARD_REQ)
end

function UIHookReward:dropShow()
    g_openDlgWithName("UIHookDropShow")
end

function UIHookReward:closeUI( )
    self:close()
    if g_is_ios_check then
    else
        g_manager:find("UIHook"):updateCatAction()
    end
end

return UIHookReward