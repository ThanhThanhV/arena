local UIHangUp = class("UIHangUp",UIBase)

function UIHangUp:onInit()
    self.csbPath = "res/ccs/UIHangUp.csb"
    self:createNode()
    
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.Text_hangup_time = g_seekWidgetByName(self._root,"Text_hangup_time")
    self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
    self.Image_head = g_seekWidgetByName(self._root,"Image_head")
    g_setPlayerIcon(self,self.Image_head,g_player.configid,g_player.head_frame)
    self.Text_my_lv = g_seekWidgetByName(self._root,"Text_my_lv")
    self.Text_exp_num = g_seekWidgetByName(self._root,"Text_exp_num")

    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_hangup_effect = g_seekWidgetByName(self._root,"Panel_hangup_effect")
    
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")

    self.Text_hangup_time = g_seekWidgetByName(self._root,"Text_hangup_time")

    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.BitmapFontLabel_hour_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_1")
    self.BitmapFontLabel_hour_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_hour_2")
    self.BitmapFontLabel_minutes_1 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_1")
    self.BitmapFontLabel_minutes_2 = g_seekWidgetByName(self._root,"BitmapFontLabel_minutes_2")
    self.box = self._args[1]
    self.boxId = self._args[2]
    -- self.exp = g_tab("TAB_RoleExp",g_player.lv,"Exp")
    -- NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_FAST_REQ)

    if self._args[3] == 1 then
        self.Text_hangup_time:setString("02:00:00")
    else
        -- self.vipHookTimeData = {}
        -- for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        --     if v.VIPType == 30000 then
        --         table.insert( self.vipHookTimeData,v )
        --     end
        -- end
        -- self.vipHookTime = self.vipHookTimeData[g_player.vipLv+1].u_Configure[1]*60*60
        -- local time = os.time() - g_player.boxaward_time
        -- if time >= self.vipHookTime then
        --     time = self.vipHookTime
        -- end
        -- dump(time)


            if GAME_NAME == "xiyou" then
                local h,m = self:getLeaveTimeH(self._args[4])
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
                self.Text_hangup_time:setString(self:getLeaveTimeH(self._args[4]))
            end
    
    end
   self.times = 0
   self.Text_my_lv:setString("Lv "..g_player.lv )

   if g_player.vipLv > 0 then
        self.nodes.Text_vip:setColor(g_convertColor("#5caf19"))
   else
        self.nodes.Text_vip:setColor(g_convertColor("#D6D6D6"))
   end
   self:DrawUI()
end

function UIHangUp:closeUI( ... )
    self:close()
    g_closeWeekGuide()
    if not g_manager:find("UILevelUp") then
        g_checkWeakGuideOver()
    end
end

function UIHangUp:getLeaveTimeH(leaveSecond)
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

function UIHangUp:ExpBarAction(exp,isNext)
    local delay = cc.DelayTime:create(0.001)
    local cal = cc.CallFunc:create(function ()
        -- local expPercentage = 
        self.Text_exp_num:setString(math.floor( self.exp ).."/"..g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp"))
        exp = exp + g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp")/100 *2
        self.LoadingBar_exp:setPercent(100*exp/g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp"))

        if not isNext and exp >self.allExp then
            return 
        end
        if exp >g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp") then
            self.times = self.times + 1
            exp = 0
            if self.times >self.lv then
                self:ExpBarAction(exp,false)
            else
                if exp > self.allExp then
                    return 
                end
                self:ExpBarAction(exp,true)   
            end
        else
            self:ExpBarAction(exp,isNext)     
        end
    end)
    local seq = cc.Sequence:create(delay,cal)
    self._root:runAction(seq)
end

function UIHangUp:DrawUI()
    local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
    if GAME_NAME == "xiyou" then
        effect = GameEffect.createEffect(self,4,6,nil,nil,false)
    end
	effect:addTo(self.Panel_hangup_effect)
    effect:setPosition(self.Panel_hangup_effect:getContentSize().width/2,self.Panel_hangup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    if #self.box >4 and #self.box <= 8 then
        self:delayFunc(function (  )
            -- self.ListView_reward:scrollToBottom(0.3,false)
            self:delayFunc(function (  )
                self.ListView_reward:scrollToBottom(0.3,false)
            end,0.2)
		end,0.2)
	elseif #self.box > 8 then
		self:delayFunc(function (  )
			self.ListView_reward:scrollToBottom(0.3,false)
		end,0.5)
	end
    g_createListViewItem(self,self.ListView_reward,4,self.box,self.Panel_goods,handler(self,self.updateItem),#self.box,nil,nil,nil,nil)
    for i,v in ipairs(self.box) do
        if v.configid == 8004 then
            self:levelUpTimes(v.count)
            AudioUtils.playEffect("ui_getgoodsmall")
        end
    end

    
    
    -- self.exp = g_player.exp
    self.LoadingBar_exp:setPercent(100*g_player.exp/g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp"))
    self.Text_exp_num:setString(math.floor( g_player.exp ).."/"..g_tab("TAB_RoleExp",g_player.lv + self.times,"Exp"))

    dump(self.exp)
    -- self:ExpBarAction(g_player.exp,true)


end

function UIHangUp:lvup(lv,exp)
    local needExp = g_tab("TAB_RoleExp",lv).Exp
    if exp >= needExp then
        self.exp = exp - needExp
        self.lv = lv + 1
        if lv >=#g_tab("TAB_RoleExp") then
            self.lv = lv
            self.exp = exp
            return 
        end
        
        return self:lvup(self.lv,self.exp) 
    else
       
        self.lv = lv
        self.exp = exp
    end
end

function UIHangUp:levelUpTimes(exp)
    if exp == 0 then
       self.lv = 0
       self.exp = g_player.exp 
       return 
    end
    local heroData  = g_tab("TAB_RoleExp",g_player.lv)
    local needExp = g_tab("TAB_RoleExp",g_player.lv ).Exp
    
    local d = {}
    local allExp = exp + g_player.exp
    self.allExp = allExp
    local exp 
    local lv
    if allExp >= needExp  then
        lv =  g_player.lv + 1
        if lv <= #g_tab("TAB_RoleExp") then
            needExp = g_tab("TAB_RoleExp",  lv + 1).Exp
            exp = allExp - heroData.Exp
            if exp >= 0 then
                return self:lvup(lv ,exp,needExp)
            else
                self.lv = lv
                self.exp = exp
                self.allExp = exp
            end
        else    
            self.lv = lv
        end
    else
       self.lv = 0
       self.exp = allExp - g_player.exp
    end
    
    
end

function UIHangUp:updateItem(item)
    local data = item.data

    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    
    local name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    Panel_item:addChild(nitem)
    g_showItemTips(item,{configid = data.configid,netData = data})
    name:setString(g_tab("TAB_Item",data.configid,"s_Name"))
    g_setLabelScale(name)
end

-- function UIHangUp:onMessage(msgId, reader)
--     printLog(reader)
--     if msgId == msg_pb.MSGID_CHAPTER_HANGUP_AWARD_RESP then
        
--         if reader.returncode == 0 then
--             for i,v in ipairs(reader.box) do
--                 if v.itemid then
--                     self.box[i] = {}
--                     self.box[i].configid = v.itemid
--                     self.box[i].count = v.itemcount
--                 end
--             end
--             self:DrawUI()
--             dump(self.box)
--         else
--             g_showTipsById(reader.returncode)     
--         end
--     end    
-- end

function UIHangUp:onExit()
    g_checkLevelUp()
end

return UIHangUp
