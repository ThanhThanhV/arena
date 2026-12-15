local BubbleText = class("BubbleText",UIBase)

function BubbleText:onInit()
    self.csbPath = "res/ccs/BubbleText.csb"
    self:createNode(nil,false)
    if self._args.view  then
        self.guideData = g_tab("TAB_GuideTask",g_main_task_id)
    else
        self.guideData = g_tab("TAB_Guide",g_learn_id)
    end
    
    
    self.Panel_up = g_seekWidgetByName(self._root,"Panel_up")
    self.Panel_right = g_seekWidgetByName(self._root,"Panel_right")
    self.Panel_down = g_seekWidgetByName(self._root,"Panel_down")
    self.Panel_left = g_seekWidgetByName(self._root,"Panel_left")
    self.panel = {self.Panel_up,self.Panel_down,self.Panel_left,self.Panel_right}
    for i,v in ipairs(self.panel) do
        if self.guideData.BubbleText == i then
            v:show()
            local text = g_seekWidgetByName(v,"Text_Event")
            text:setString(self.guideData.u_Dialogue[1][1])
        else
            v:hide()    
        end
    end
    -- if self.guideData.BubbleText then
        
    -- end
end

return BubbleText