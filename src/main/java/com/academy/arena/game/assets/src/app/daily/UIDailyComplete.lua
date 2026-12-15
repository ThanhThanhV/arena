local UIDailyComplete = class("UIDailyComplete",UIBase)

function UIDailyComplete:onInit()
    self.csbPath = "res/ccs/UIDailyComplete.csb"
    self:createNode()
    -- self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
    self.Panel_logo = g_seekWidgetByName(self._root,"Panel_logo")
    self.Image_board = g_seekWidgetByName(self._root,"Image_board")
    self.Image_below = g_seekWidgetByName(self._root,"Image_below")
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
    self.Text_mission = g_seekWidgetByName(self._root,"Text_mission")
    self.Text_complete = g_seekWidgetByName(self._root,"Text_complete")
    self.Image_28 = g_seekWidgetByName(self._root,"Image_28")
    self.Panel_chick = g_seekWidgetByName(self._root,"Panel_chick",handler(self,self.goTo))
    self.configid = self._args.configid
    self.datatype = self._args.datatype
    self.progress = self._args.progress
    self.data = nil
    
    -- if true then
    --     dump(self._args)
    --     return 
    -- end
    if self.datatype == 1 then
        self.Text_complete:setString(g_getStrById(1604))
        g_loadTextureByCode(self.Image_28,"res/icon/UIOpenSystem/open_system_icon_7.png",self)
        self.data = g_tab("TAB_DailyMission",self.configid)
    elseif self.datatype == 2 then
        self.Text_complete:setString(g_getStrById(1605))
        g_loadTextureByCode(self.Image_28,"res/icon/UIOpenSystem/open_system_icon_8.png",self)
        local data =  g_tab("TAB_Achievement",self.configid)
        local task = {}
        
        self.data = self._args.data
        
    elseif self.datatype == 3 then    
        self.Text_complete:setString(g_getStrById(1606))
        g_loadTextureByCode(self.Image_28,"res/icon/UIOpenSystem/open_system_icon_9.png",self)
        self.data = g_tab("TAB_AdvAchievement",self.configid)
    end
    -- dump(self.data)
    self.Text_mission:setString(self._args.data.s_Name)
    self:delayFunc(function ( ... )
        self._actions:play("close",false)
        -- self._actions:setFrameEventCallFunc(handler(self,self.actionsCallBackEventBase))
    end,1)
    
end

function UIDailyComplete:goTo()
    self.isStop = true
    g_openDlgWithName("UIDaily",DlgManager._border,{selectPage = self.datatype})
end

function UIDailyComplete:actionsCallBackEventBase(frame)
    local eventName = frame:getEvent()  
    -- dump(eventName)
    if eventName == "close" then
        local isStop = self.isStop
        self:close()
        if  not isStop then
            MissionCache.openDailyComplete(true)
        end
    end  
end

return UIDailyComplete