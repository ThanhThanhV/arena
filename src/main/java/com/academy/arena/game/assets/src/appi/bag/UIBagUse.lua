local UIBagUse = class('UIBagUse', UIBase)

function UIBagUse:onInit()
	self.csbPath = 'res/ccs/UIBagUse.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_reduce, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_buy, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_max, handler(self, self.touchHandler))
	self.itemData = self._args.itemData

	self.nodes.Panel_item:addChild(G_ItemAll:icon({configid = self.itemData.configid, netData = self.itemData}))
	g_showItemTips(self.nodes.Panel_item, {configid = self.itemData.configid, netData = self.itemData})
	self.nodes.Text_item_name:setString(g_tab("TAB_Item", self.itemData.configid, 's_Name'))
	self.nodes.Text_item_name:setColor(g_getColor(g_tab("TAB_Item", self.itemData.configid, 'Quality')))
	self.nodes.Text_buy_num:setString(self.itemData.count)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_112.png",self)
	self.usenum = 1
	self.nodes.Text_number:setString(self.usenum)
	self.nodes.TextField_number:setString('')
	self.nodes.TextField_number:addEventListener(function(sender, eventType)
        local event = {}
        if eventType == 0 then
            self.nodes.Text_number:hide()
        elseif eventType == 1 then
            self.nodes.Text_number:show()
            self:checkNum()
        end
    end)
end

function UIBagUse:checkNum()
 	self.num = self.nodes.TextField_number:getString()
    self.nodes.TextField_number:setString("")
    local strlen = string.len(self.num)
    for i=1,strlen do
        local _b = string.byte(self.num, i)
        if _b < 48 or _b > 58 then
            self.usenum = 1
            self.nodes.Text_number:setString(self.usenum)
            return g_showListTips(904) --请输入数字
        end
    end
    if g_isHaveSpecialCharacters(self.num) then
        return 
    end
    if tonumber(self.num) and tonumber(self.num) == 0 then
       	self.usenum = 1
        self.nodes.Text_number:setString(self.usenum)
        return g_showTipsById(1100) --购买数量不能为0
    end
    if tonumber(self.num) then
        self.num = tonumber(self.num)
        if self.num > self.itemData.count then
            self.num = self.itemData.count
            g_showTipsById(1101)
        end
    else
        self.num = 1  
    end
    self.usenum = self.num
    self.nodes.Text_number:setString(self.usenum)
end

function UIBagUse:touchHandler(sender)
	if sender == self.nodes.Button_reduce then
		if self.usenum > 1 then
			self.usenum = self.usenum - 1
			self.nodes.Text_number:setString(self.usenum)
		end
	elseif sender == self.nodes.Button_add then
		if self.usenum < self.itemData.count then
			self.usenum = self.usenum + 1
			self.nodes.Text_number:setString(self.usenum)
		end
	elseif sender == self.nodes.Button_buy then
		dump(self.itemData)
		local reader = item_pb.MSG_ITEM_USE_REQ()
        reader.item_id = self.itemData.data.id
        reader.num = self.usenum
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_USE_REQ,reader)
    elseif sender == self.nodes.Button_max then
        self.usenum = self.itemData.count
        self.nodes.Text_number:setString(self.usenum)
	end
end

function UIBagUse:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_ITEM_USE_RESP and reader.returncode == 0 then
        g_award(reader)
        self:close()
    end
end

return UIBagUse