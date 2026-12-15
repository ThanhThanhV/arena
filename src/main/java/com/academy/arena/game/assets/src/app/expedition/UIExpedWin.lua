local UIExpedWin = class("UIExpedWin",UIBase)

function UIExpedWin:onInit()
    self.csbPath = 'res/ccs/UIExpedWin.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.returnUI))
    self:addTouchEventListenerWithType(self.nodes.Button_data, function()
    	g_openDlgWithName("UIFightData",DlgManager._tips,{
    		notes = self._args.battleData.notes,
    		leftName = self._args.leftName,
    		rightName = self._args.rightName,
    		battledata = self._args.battleData
    	})
    	self:close()
	end)
    self.UIExpedition = g_manager:find("UIExpedition")
    if self.UIExpedition then
        self.nodes.Button_back:hide()
    end
	-- local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
 --    effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
 --    effect:setAnimation(0,"animation_2",false)
 --    effect:addTo(self.nodes.Panel_effect)
end

function UIExpedWin:returnUI()
    
    if self.UIExpedition then
    else
        local selectPage = nil
        for i,v in ipairs(g_tabSrc("TAB_ExpeditionLevel")) do
            if v.id == ExpeditionCache.levelid then
                selectPage = v.MapType 
            end 
        end
        if selectPage then
            g_openDlgWithName('UIExpedition', DlgManager._ui, {levelid = ExpeditionCache.levelid,selectPage = selectPage})

        end

    end
    self:close()
end

return UIExpedWin