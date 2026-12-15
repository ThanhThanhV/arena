local UISupremeFightNum = class("UISupremeFightNum",UIBase)

function UISupremeFightNum:onInit()
	self.csbPath = "res/ccs/UISupremeFightNum.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_110.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_min",handler(self,self.addnum))
	g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.addnum))
	g_seekWidgetByName(self._root,"Button_add",handler(self,self.addnum))
	g_seekWidgetByName(self._root,"Button_max",handler(self,self.addnum))
	g_seekWidgetByName(self._root,"Button_buy",handler(self,self.addnum))
	self.nodes.TextField_number:hide()
	self.chnum = TopCompetitionCache._count
	self.nodes.Text_number:setString(self.chnum)
	self:upstatus()
end

function UISupremeFightNum:addnum(sender)
	if sender == self.nodes.Button_min then
		self.chnum = 1
	elseif sender == self.nodes.Button_reduce then
		if self.chnum > 1 then
			self.chnum = self.chnum - 1
		end
	elseif sender == self.nodes.Button_add then
		if self.chnum < TopCompetitionCache._count then
			self.chnum = self.chnum + 1
		end
	elseif sender == self.nodes.Button_max then
		self.chnum = TopCompetitionCache._count
	elseif sender == self.nodes.Button_buy then
		local reader = topcompetition_pb.MSG_TOPCOMPETITION_AUTOCHALLENGE_REQ()
		reader.num = self.chnum 
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_REQ, reader)
	end
	self.nodes.Text_number:setString(self.chnum)
	self:upstatus()
end

function UISupremeFightNum:upstatus()
	if self.chnum == 1 then
		g_gray(self.nodes.Button_min)
		g_gray(self.nodes.Button_reduce)
	else
		g_disGray(self.nodes.Button_min)
		g_disGray(self.nodes.Button_reduce)
	end
	if self.chnum == TopCompetitionCache._count then
		g_gray(self.nodes.Button_max)
		g_gray(self.nodes.Button_add)
	else
		g_disGray(self.nodes.Button_max)
		g_disGray(self.nodes.Button_add)
	end
end

function UISupremeFightNum:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TOPCOMPETITION_AUTOCHALLENGE_RESP then
		self:close()
	end
end

return UISupremeFightNum