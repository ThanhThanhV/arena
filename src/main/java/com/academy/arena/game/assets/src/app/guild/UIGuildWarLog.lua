--战斗日志
local UIGuildWarLog = class('UIGuildWarLog', UIBase)

function UIGuildWarLog:onInit()
	self.csbPath = 'res/ccs/UIGuildWarLog.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_68.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_warjournal, handler(self, self.touchHandler), nil, 1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_myjournal, handler(self, self.touchHandler), nil, 1.0)
	self.btns = {self.nodes.Button_warjournal, self.nodes.Button_myjournal}
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_RECORD_REQ)
end

function UIGuildWarLog:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_RECORD_RESP and reader.returncode == 0 then
		self.recordlist = reader.recordlist
		for i,v in ipairs(reader.recordlist) do
			print(i,v)
		end
		self:touchHandler(self.nodes.Button_warjournal)
	end
end

function UIGuildWarLog:touchHandler(sender)
	self:updatePageBtns(sender)
	self.RType = 1
	if sender == self.nodes.Button_myjournal then
		self.RType = 2
	end
	self:stopAllActions()
	self.nodes.ListView_journal:removeAllChildren()
	if self.RType == 1 then
		table.sort(self.recordlist, function(a, b)
			if a.createtime ~= b.createtime then
				return a.createtime > b.createtime
			end
		end)
		g_createListViewItem(self,self.nodes.ListView_journal,1,self.recordlist,self.nodes.Panel_list,handler(self,self.updateItem),#self.recordlist)
	else
		local Myrecords = {}
		for i,v in ipairs(self.recordlist) do
			if v.ackid == g_player.id or v.defid == g_player.id then
				table.insert(Myrecords, v)
			end
		end
		table.sort(Myrecords, function(a, b)
			if a.createtime ~= b.createtime then
				return a.createtime > b.createtime
			end
		end)
		g_createListViewItem(self,self.nodes.ListView_journal,1,Myrecords,self.nodes.Panel_list,handler(self,self.updateItem),#Myrecords)
	end
end

function UIGuildWarLog:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIGuildWarLog:updateItem(item)
	print('updateItem(item)', item.index)
	local Text_time = g_seekWidgetByName(item, 'Text_time')
	local timeDa = os.date("*t",item.data.createtime)
	local timeStr = string.format("%d-%d-%0d %0d:%02d:%02d",timeDa.year,timeDa.month,timeDa.day,timeDa.hour,timeDa.min,timeDa.sec)
	Text_time:setString(timeStr)
	local Text_content = g_seekWidgetByName(item, 'Text_content')
	local Str = ''
	local D = item.data
	local G = ''
	if self.RType == 1 then --战场日志
		G = g_getStrById(1244)
	end
	if item.data.rival ~= GuildCache.myGuildData.id then --敌方为攻
		if item.data.ftype == 1 then
			if item.data.result == 1 then
				Str = string.format(g_getStrById(1237 + D.star), D.ackname, D.name, D.record, D.factionname, D.curstar)   --防守/据点/成功
			else
				Str = string.format(g_getStrById(1243), D.ackname, D.name, D.record)   --防守/据点/失败
			end
		else
			if item.data.result == 1 then
				Str = string.format(g_getStrById(1233), D.ackname, D.name, D.addlevel)   --防守/废墟/成功
			else
				Str = string.format(g_getStrById(1234), D.ackname, D.name)   --防守/废墟/失败
			end
		end
	else
		if item.data.ftype == 1 then
			if item.data.result == 1 then
				Str = string.format(g_getStrById(1234 + D.star), G, D.ackname, D.name, D.record, D.factionname, D.curstar)   --攻击/据点/成功
			else
				Str = string.format(g_getStrById(1242), G, D.ackname, D.name, D.record)   --攻击/据点/失败
			end
		else
			if item.data.result == 1 then
				Str = string.format(g_getStrById(1231), G, D.ackname, D.name, D.addlevel)   --攻击/废墟/成功
			else
				Str = string.format(g_getStrById(1232), G, D.ackname, D.name)   --攻击/废墟/失败
			end
		end
	end
	local Text, calWidth = g_createRichLabelByCopy(Text_content, Str)
	local Width = math.min(Text_content:getContentSize().width,calWidth + 20)
	Text:setContentSize(Width,0)
	Text:ignoreContentAdaptWithSize(false)
    Text:formatText()
end

return UIGuildWarLog