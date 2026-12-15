local UIActivityBackOff = class("UIActivityBackOff",ActBase)

function UIActivityBackOff:uiInit( ... )
    self.csbPath = "res/ccs/UIActivityBackOff.csb"
    self:createNode()
    self.Button_hero_go = g_seekWidgetByName(self._root,"Button_hero_go",handler(self,self.gotoReturnHero))
    self.Button_hero_go.index = 1
    self.Button_high_go = g_seekWidgetByName(self._root,"Button_high_go",handler(self,self.gotoReturnHero))
    self.Button_high_go.index = 2
    self.Button_box = g_seekWidgetByName(self._root,"Button_box",handler(self,self.openBoxAward))
    self.Text_six_nine = g_seekWidgetByName(self._root,"Text_six_nine")
    
    g_createRichLabelByCopy(self.Text_six_nine,g_getStrById(2452),OUTLINE_FLAG)
    self.Text_over_ten = g_seekWidgetByName(self._root,"Text_over_ten")
    g_createRichLabelByCopy(self.Text_over_ten,g_getStrById(2447),OUTLINE_FLAG)
    local effect  = GameEffect.createEffect(self,4,63,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_box_effect)
    effect:setPosition(self.nodes.Panel_box_effect:getContentSize().width/2,0)
    effect:setAnimation(0,"animation",true) 
    PushManager.push()
end
function UIActivityBackOff:openBoxAward()
    g_openDlgWithName("UIActivityBackGift",DlgManager._window,{data = self.data1035})
end
function UIActivityBackOff:drawUI()
    self.data9017 = {}
    self.data1035 = {}
    
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 9017 then
        else
            table.insert( self.data1035,v )
        end
    end
    if g_manager:find("UIActivityBackGift") then
        g_manager:find("UIActivityBackGift"):initData(self.data1035)
    end
end

function UIActivityBackOff:updateItem(reader)
    if reader.gmid == self.gmid then
        for i,v in ipairs(self.data.rule) do
            if v.index == reader.index then
                v.progress = v.progress + 1
            end
        end
        self.data1035 = {}
        for i,v in ipairs(self.data.rule) do
            if v.ruletype == 9017 then
            else
                table.insert( self.data1035,v )
            end
        end
        if g_manager:find("UIActivityBackGift") then
            g_manager:find("UIActivityBackGift"):initData(self.data1035)
        end
    end
end

function UIActivityBackOff:gotoReturnHero(sender)
    g_closeActivityView()
    if sender.index == 1 then
        g_openUIBySouceType(120)
    else
        g_openUIBySouceType(119)
    end
end

function UIActivityBackOff:update()
    
    local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_time:setString(str )
    
  
    if self.data.endtime < g_server_time then
        self.nodes.Text_time:setString(g_getStrById(1841) )
    end
end

return UIActivityBackOff