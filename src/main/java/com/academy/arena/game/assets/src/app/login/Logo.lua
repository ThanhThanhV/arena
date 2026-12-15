local Logo = class("Logo",UIBase)

function Logo:onInit()
	self.healthNotice = ccui.ImageView:create(g_getdecode("res/images/jiankang.png")):hide()
	self.healthNotice:setPosition(cc.p(display.width/2, display.height/2))
	self.healthNotice:setContentSize(display.width, display.height)
	self:addChild(self.healthNotice)
	self:setContentSize(cc.Director:getInstance():getVisibleSize())
	ccui.Helper:doLayout(self.healthNotice)

	if FAXINGNAME == 'moya' and device.platform == 'android' then
		local miui = sdk_getMIUI()
		if miui == '13' and not g_miui_it then
			g_miui_it = true
			self.click = ccui.ImageView:create(g_getdecode("res/images/clickto.png"))
			self.click:setPosition(cc.p(display.width/2, 120))
			self.click:setContentSize(display.width, display.height)
			self:addChild(self.click)
			self:addTouchEventListenerWithType(self.healthNotice, function()
				self.click:hide()
				sdk_beginSyncInitSdk()
			end)
		end
	end

	self:playAcitonHealthy()
end

function Logo:playAcitonHealthyEnd( ... )
	local fadeOut = cc.FadeOut:create(1)
	local callFunc = cc.CallFunc:create(function ( )
		g_getUpdateResHttpInfo()
	end)

	self.healthNotice:runAction(cc.Sequence:create(fadeOut,callFunc))
end


function Logo:playAcitonHealthy()
	self.healthNotice:show()
	local fadeIn = cc.FadeIn:create(1)
	self.healthNotice:runAction(fadeIn)
end

function Logo:playAcitonHealthyEndIOS( ... )
	local fadeOut = cc.FadeOut:create(1)
	local callFunc = cc.CallFunc:create(function ( )
		if device.platform == "ios" or device.platform == "windows" then
			g_openDlgWithName("UILoadResouse")
		elseif FAXINGNAME == "xmt" and device.platform == "android" then
			sdk_getObbPath()
		elseif FAXINGNAME == 'moya' and device.platform == "android" then
			g_openDlgWithName("UILoadResouse")
		elseif FAXINGNAME == 'xmttw2' and device.platform == "android" then
			g_openDlgWithName("UILoadResouse")
		else
			g_getUpdateResHttpInfo()
		end
	end)

	self.healthNotice:runAction(cc.Sequence:create(cc.DelayTime:create(1),fadeOut,callFunc))
end

return Logo