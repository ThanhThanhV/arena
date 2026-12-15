local UITipsHeadFrame = class("UITipsHeadFrame",UIBase)

function UITipsHeadFrame:onInit()
    self.csbPath = "res/ccs/UITipsHeadFrame.csb"
    self:createNode()
    self.data = self._args.data
    dump(self.data)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Text_times = g_seekWidgetByName(self._root,"Text_times")
    self.Text_activation = g_seekWidgetByName(self._root,"Text_activation")
    self.Panel_headframe = g_seekWidgetByName(self._root,"Panel_headframe")
    self.Image_headframe = g_seekWidgetByName(self._root,"Image_headframe")
    self.Text_headframe_name = g_seekWidgetByName(self._root,"Text_headframe_name")
    self.Text_headframe_name:setString(self.data.s_Name)
    g_loadTextureByCode(self.Image_headframe,"res/icon/HeadFrame/headframe_".. g_tab('TAB_RoleHeadFrame', self.data.id, 'HeadFrameIcon')  ..".png",self)
    self.Text_activation:setString(self.data.s_Describe)
    if self.data.Effective == 0 then
        self.Text_times:setString(g_getStrById(724)..g_getStrById(748))
    else
        if self.data.overtime == 0 then
            self.Text_times:setString(g_getStrById(724)..g_getStrById(748))
        else
            self.Text_times:setString(g_getStrById(724)..self.data.Effective .. g_getStrById(403) )
        end
    end
    

end

function UITipsHeadFrame:update( ... )
    if self.data.overtime ~= 0 and self.data.isLock and self.data.Effective ~= 0 then
        self.Text_times:setString(g_getStrById(724)..g_getTimeLoadString(self.data.overtime, 1, true))
    end
end

return UITipsHeadFrame