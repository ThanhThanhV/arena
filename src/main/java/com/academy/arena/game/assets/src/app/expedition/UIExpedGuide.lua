local UIExpedGuide = class("UIExpedGuide",UIBase)

function UIExpedGuide:onInit()
    self.csbPath = 'res/ccs/UIExpedGuide.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch_2, handler(self, self.playStory ))
    self.storys = {}
    self.storylist = {}
    for i,v in ipairs(g_tabSrc('TAB_ExpeditionStory')) do
    	if v.EventGroup == self._args.groupid then
    		table.insert(self.storys, v)
    	end
    end
    self:playStory()
end

function UIExpedGuide:playStory()
	if #self.storys > 0 then
        if self.nowstory then
            self.storylist = {}
            table.insert(self.storylist, self.nowstory)
        end 
        self.nowstory = table.remove(self.storys, 1)
        if self.nowstory.RoleDrawing == 1 then
            g_loadTextureByCode(self.nodes.Image_2, 'res/icon/HeroSee/herosee_'..self.nowstory.RoleDrawing..'.png', self)
        else
            g_loadTextureByCode(self.nodes.Image_2, 'res/icon/HeroSee/herosee_'..self.nowstory.RoleDrawing..'.png', self)
        end
        local Text_guide_name = g_seekWidgetByName(self.nodes.Panel_main, 'Text_guide_name')
        Text_guide_name:setString(self.nowstory.s_RoleName)
        local Text_guide_des = g_seekWidgetByName(self.nodes.Panel_main, 'Text_guide_des')
        Text_guide_des:setString(self.nowstory .s_Story)
        self:playedStory()
	else
		self:close()
	end
end

function UIExpedGuide:playedStory()
    self.nodes.ListView_history:removeAllChildren()
    for i,v in ipairs(self.storylist) do
        local d = self.storylist[#self.storylist - i + 1]
        local Panel_main_history = self.nodes.Panel_main_history:clone()
        local Text_guide_name = g_seekWidgetByName(Panel_main_history, 'Text_guide_name')
        Text_guide_name:setString(d.s_RoleName)
        local Text_guide_des = g_seekWidgetByName(Panel_main_history, 'Text_guide_des')
        Text_guide_des:setString(d.s_Story)
        self.nodes.ListView_history:pushBackCustomItem(Panel_main_history)
    end
end

return UIExpedGuide