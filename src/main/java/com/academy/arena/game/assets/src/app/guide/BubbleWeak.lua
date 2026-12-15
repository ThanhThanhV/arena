local BubbleWeak = class("BubbleWeak",UIBase)

function BubbleWeak:onInit()
    self.csbPath = "res/ccs/BubbleWeak.csb"
    self:createNode(nil,false)
    
    self.guideData = g_tab("TAB_GuideWeak",1)
   
    self.Panel_up = g_seekWidgetByName(self._root,"Panel_up")
    self.Panel_right = g_seekWidgetByName(self._root,"Panel_right")
    self.Panel_down = g_seekWidgetByName(self._root,"Panel_down")
    self.Panel_left = g_seekWidgetByName(self._root,"Panel_left")
    self.panel = {self.Panel_up,self.Panel_down,self.Panel_left,self.Panel_right}
    for i,v in ipairs(self.panel) do
        if self.guideData.BubbleText == i then
            v:show()
            local text = g_seekWidgetByName(v,"Text_Event")
            -- text:setString(self.guideData.u_Dialogue[1][1])
            local width = text:getContentSize().width
            local Text_chat_info_content , calWidth =g_createRichLabelByCopy(text,self.guideData.u_Dialogue[1][1])
            Text_chat_info_content:setContentSize(width,0)
            Text_chat_info_content:ignoreContentAdaptWithSize(false)
            Text_chat_info_content:formatText()
        else
            v:hide()    
        end
    end

end

return BubbleWeak