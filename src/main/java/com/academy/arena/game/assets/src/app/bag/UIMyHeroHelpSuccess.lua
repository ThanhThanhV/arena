local UIMyHeroHelpSuccess = class("UIMyHeroHelpSuccess",UIBase)

function UIMyHeroHelpSuccess:onInit()
	self.csbPath = "res/ccs/UIMyHeroHelpSuccess.csb"
	self:createNode()
	if g_manager:find("UIMainHome") then
		g_manager:find("UIMainHome"):hide()
	end	
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.maskLayout = ccui.Layout:create()
	self.maskLayout:setTouchEnabled(true)
    self.maskLayout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
    self.maskLayout:setBackGroundColor(cc.c3b(0,0,0))
    self.maskLayout:setAnchorPoint(0.5, 0.5)
    self.nodes.Panel_black:addChild(self.maskLayout)
    self.maskLayout:setOpacity(0)
    -- self.maskLayout:setZOrder(50)
    self.maskLayout:setContentSize(display.width,display.height+1000)
    self.maskLayout:setPosition(display.width/2,display.height/2)


    local fadeIn = cc.FadeIn:create(0.8)
	local callFunc =cc.CallFunc:create(function (  )
		local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level)
		local name  = 1
		if self._args.luck then
			name = 2
			data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level -1)
		end	
		local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
		effect:addTo(self.nodes.Panel_help_effect)
		effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
		effect:setAnimation(0,"holdon",true)
		effect:setScale(0.8)
		-- effect:setScale(0.5)

		local effect  = GameEffect.createEffect(self,4,242,function ( event )
			if event == "change" and self._args.luck then
				self.nodes.Panel_help_effect:removeAllChildren()
				local nowData = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level)
				local effect  = GameEffect.createEffect(self,4,nowData.ModelID,nil,nil,false,false)
				effect:addTo(self.nodes.Panel_help_effect)
				effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
				effect:setAnimation(0,"holdon",true)
				-- effect:setScale(0.5)
				effect:setScale(0.8)
			end	
		end,function(  )
			self:delayFunc(function (  )
				if self._args.luck then
					g_openDlgWithName("UIMyHeroHelpUpSuc",nil)
				else
					g_showTipsById(3923)	
				end	
				self:close()
				if g_manager:find("UIMainHome") then
					g_manager:find("UIMainHome"):show()
				end	
				if g_manager:find("UIMyHeroBag") then
					g_manager:find("UIMyHeroBag"):drawHelpMecha()
				end	
			end)
			
		end,true,false)
		effect:addTo(self.nodes.Panel_effect)
		effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
		if self._args.luck then
			effect:setTimeScale(0.58)
		else
			effect:setTimeScale(0.68)
		end	
		effect:setAnimation(0,"animation_"..name,false)
	end)
	local spa 	= cc.Sequence:create(fadeIn, callFunc)
	self.maskLayout:runAction(spa)
	
end

return UIMyHeroHelpSuccess