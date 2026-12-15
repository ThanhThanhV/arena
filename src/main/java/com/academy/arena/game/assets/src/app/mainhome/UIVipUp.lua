local UIVipUp = class("UIVipUp",UIBase)

function UIVipUp:onInit()
	self.csbPath = "res/ccs/UIVipUp.csb"
	self:createNode()
	self.lv = g_getPlayerVipLevel()
	self.nodes.Image_vip:hide()
	self.nodes.Image_vip_icon:hide()
	self.nodes.Text_lv:hide()
	self.nodes.Text_goto:hide()
	self.nodes.Image_vip:loadTexture('ui_vipup_1.png',1)
    self.nodes.Image_vip_icon:loadTexture('ui_vipup_3.png',1)
	if self.lv - g_tab("TAB_GlobleValue",10393,"Value") > 0 then
		self.lv = self.lv - g_tab("TAB_GlobleValue",10393,"Value")
        self.nodes.Image_vip:loadTexture('ui_vipup_2.png',1)
        self.nodes.Image_vip_icon:loadTexture('ui_vipup_4.png',1)
	end
    self.nodes.Text_lv:setString(self.lv)
	self.Text_goto = g_seekWidgetByName(self._root,"Text_goto"):setString(string.format(g_getStrById(4792),self.lv))
	-- self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.nodes.Panel_effect:setAnchorPoint(0,0)
	local effect = GameEffect.createEffect(self,4, 291, nil, function()
	    -- self.nodes.Panel_effect:removeAllChildren()
     --    self:close()
	end, false, true)
	effect:setPosition(0, 0)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.nodes.Panel_effect)
    effect.effect:registerSpineEventHandler(function(frame)
	    if string.find(frame.eventData.name,"in") then
	        self._actions:play("going",false)
           	self.nodes.Image_vip:show()
			self.nodes.Image_vip_icon:show()
			self.nodes.Text_lv:show()
			self.nodes.Text_goto:show()
	    end   
	     if string.find(frame.eventData.name,"out") then
	     	self.nodes.Image_vip:hide()
			self.nodes.Image_vip_icon:hide()
			self.nodes.Text_lv:hide()
			self.nodes.Text_goto:hide()
	       	self:delayFunc(function () 
	       		self.nodes.Panel_effect:removeAllChildren()
              self:close()
            end)   
	    end 
	end, 5)
	--  effect.effect:registerSpineEventHandler(function(frame)
	--    self:delayFunc(function () 
 --            self:close()
 --       end)   
	-- end, 3)
end


return UIVipUp