local UIUpSuccess = class("UIUpSuccess",UIBase)

function UIUpSuccess:onInit()
	self.csbPath = "res/ccs/UIUpSuccess.csb"
	self:createNode()
	dump(self._args.pic)
	g_loadTextureByCode(self.nodes.Image_up,"res/icon/UIUpSuccess/upsuccess_"..self._args.pic ..".png")

end

function UIUpSuccess:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "end" then
    	self:close()
    end	
end
return UIUpSuccess