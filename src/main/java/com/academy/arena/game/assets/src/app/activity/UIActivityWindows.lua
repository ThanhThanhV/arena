local UIActivityWindows = class("UIActivityWindows",ActBase)

function UIActivityWindows:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityWindows.csb'
	self:createNode()

    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goToLife))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
end

function UIActivityWindows:drawUI(  )
    -- body
end

function UIActivityWindows:goToLife()
    g_openUIBySouceType(self.data.rule[1].condition[3])
end

return UIActivityWindows