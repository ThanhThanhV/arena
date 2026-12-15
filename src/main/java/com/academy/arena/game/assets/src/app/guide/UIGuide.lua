local UIGuide = class("UIGuide",UIBase)

function UIGuide:onInit()
	self.csbPath = "res/ccs/UIGuide.csb"
    self:createNode()
    self.closing = true
    g_seekWidgetByName(self._root,"Panel_touch_2",handler(self,self.closeUI))
    self.Panel_main = g_seekWidgetByName(self._root,"Panel_main")
    self.Text_guide_des = g_seekWidgetByName(self.Panel_main,"Text_guide_des")
    self.Text_guide_name = g_seekWidgetByName(self.Panel_main,"Text_guide_name")
    if self._args.magicGuide then
        self.Text_guide_des:setString(g_getStrById(1767))
        self.Text_guide_name:setString(g_getStrById(1884))
    elseif self._args.mapGuide then
        self.Text_guide_des:setString(g_getStrById(1883))
        self.Text_guide_name:setString(g_getStrById(1884))
    elseif self._args.view then
        self.guideData = g_tab("TAB_GuideTask",g_main_task_id)
        AudioUtils.stopEffect()
        if self.guideData.u_Sound[1] then
            AudioUtils.playGuideEffect(self.guideData.u_Sound[1])
        end

        
        self.Text_guide_des:setString(self.guideData.u_Dialogue[1][3])
        if self.guideData.u_Dialogue[1][1] == "npc" then
            self.Text_guide_name:setString(self.guideData.u_Dialogue[1][2])
        else
            self.Text_guide_name:setString(g_player.name)
        end
    else
        self.guideData = g_tab("TAB_Guide",g_learn_id)
        AudioUtils.stopEffect()
        if self.guideData.u_Sound[1] then
            AudioUtils.playGuideEffect(self.guideData.u_Sound[1])
        end

      
        self.Text_guide_des:setString(self.guideData.u_Dialogue[1][3])
        if self.guideData.u_Dialogue[1][1] == "npc" then
            self.Text_guide_name:setString(self.guideData.u_Dialogue[1][2])
        else
            self.Text_guide_name:setString(g_player.name)
        end
    end
    self.index = 1
    self.ListView_history = g_seekWidgetByName(self._root,"ListView_history")
    self.Panel_main_history = g_seekWidgetByName(self._root,"Panel_main_history")
    self.Text_next = g_seekWidgetByName(self._root,"Text_next")
    self.Image_1 = g_seekWidgetByName(self._root,"Image_1")
    self:drawUI()
end

function UIGuide:drawUI()
    if self._args.magicGuide then
        self:delayFunc(function (  )
            g_seekWidgetByName(self._root,"Panel_touch_2",handler(self,self.closeUI))
        end,0.5)
    elseif self._args.mapGuide then
        self:delayFunc(function (  )
            g_seekWidgetByName(self._root,"Panel_touch_2",handler(self,self.closeUI))
        end,0.5)
    else
        self:delayFunc(function (  )
            g_isReader = true
            self.index = self.index + 1
            if self.index > #self.guideData.u_Dialogue then
               
                return 
            end
            if  self.guideData.u_Sound[self.index] then
                AudioUtils.stopEffect()
                AudioUtils.playGuideEffect(self.guideData.u_Sound[self.index])
            end    
            self.Text_guide_des:setString(self.guideData.u_Dialogue[self.index][3])
            if self.guideData.u_Dialogue[self.index][1] == "npc" then
                self.Text_guide_name:setString(self.guideData.u_Dialogue[self.index][2])
            else
                self.Text_guide_name:setString(g_player.name)
            end
            self:upDateList()
        end,1.0)
    end
end

function UIGuide:closeUI()
    self:stopAllActions()
    if self._args.magicGuide then
        g_openDlgWithName("UIGuildTask",DlgManager._study,{magicGuide = true})
        self:close()
    elseif self._args.mapGuide then
        self:close()
    elseif self._args.view then
        self:close()
        local guideData = g_tab("TAB_GuideTask",g_main_task_id)
        
        g_main_task_id = guideData.JumpId
        g_cheackNeedWeekGuide()
    else
        if not self.closing then
            return 
        end
        self.closing = false
        self:close()

        local guideData = g_tab("TAB_Guide",g_learn_id)
        local reader = player_pb.MSG_PLAYER_GUIDID_REQ()
        reader.guidid2 = 0
        reader.guidid = guideData.JumpId
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GUIDID_REQ,reader)
        local isGuide = false 
        if #guideData.u_Factor == 3 and ((g_player.lv == guideData.u_Factor[1] and g_player.worldLv >= guideData.u_Factor[1]) or g_player.lv == guideData.u_Factor[3]) then
            isGuide = true
        elseif    g_player.lv == guideData.u_Factor[1]   then
            isGuide = true
        end   
        if isGuide then
            
            g_learn_id = guideData.JumpId
            g_checkNeedGuildTask()
        else
            if g_manager:find("UIGuildTask") then
                g_scheduleNodeAction(g_manager, function (  )
                    g_closeDlgWithName("UIGuildTask")
                end,0.5,nil, 456)
                
            end    
        end
    end
    g_isReader = false
end

function UIGuide:onExit( ... )
    AudioUtils.stopEffect()
end

function UIGuide:upDateList()
    for i=1,self.index - 1 do
        local item = self.Panel_main_history:clone()
        local fadeTo = cc.FadeTo:create(0.2, 255)
        item:setOpacity(100)
        item:runAction(fadeTo)
        local Text_guide_des = g_seekWidgetByName(item,"Text_guide_des")
        local Text_guide_name = g_seekWidgetByName(item,"Text_guide_name")
        Text_guide_des:setString(self.guideData.u_Dialogue[self.index - i][3])
        if self.guideData.u_Dialogue[self.index-i][1] == "npc" then
            Text_guide_name:setString(self.guideData.u_Dialogue[self.index-1][2])
        else
            Text_guide_name:setString(g_player.name)
        end
        self.ListView_history:pushBackCustomItem(item)
    end
    self:drawUI()
end

return UIGuide