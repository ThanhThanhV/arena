local UIITreasureSuitName = class('UIITreasureSuitName', UIBase)

function UIITreasureSuitName:onInit()
	self.csbPath = 'res/ccs/UIITreasureSuitName.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.sureFunc))
	self.TextField_2 = g_replaceInputFiled(self.nodes.TextField_name, "", self.nodes.TextField_name:getColor(), self.nodes.TextField_name:getFontSize(),nil,nil,nil,0,g_getStrById(2659))
end

function UIITreasureSuitName:sureFunc()
	local text = self.TextField_2:getString()
    dump(text)
    if text == "" then
        g_showTipsById(2821)
        return 
    end
    if not g_checkDesIsOk(text) then
		g_showTipsById(494)
		return
	end
    local Rellen = g_getUTFLen(text)
    dump(Rellen)
	if Rellen > 6 then
		return g_showTipsById(2659)
    end
    
    if filter_spec_chars(text) then
        g_showTipsById(2737)
        return
    end

	local reader = treasure_pb.MSG_TREASURE_SCHEME_NAME_REQ()
	reader.configid = self._args.configid
	reader.name = text
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_NAME_REQ, reader)
	self:close()
end

return UIITreasureSuitName