--
-- Author: lxx
-- Date: 2019-02-15 14:03:24
-- 联盟战斗日志
local UIGuildLog = class("UIGuildLog", UIBase)

function UIGuildLog:onInit()
	
	self.csbPath = "res/ccs/UIGuildLog.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_62.png",self)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_date = g_seekWidgetByName(self._root,"Panel_date"):hide()
	self.Panel_log = g_seekWidgetByName(self._root,"Panel_log")
	self.ListView_log = g_seekWidgetByName(self._root,"ListView_log")
	self.Panel_norecord = g_seekWidgetByName(self._root,"Panel_norecord")
	self.Text_norecord = g_seekWidgetByName(self._root,"Text_norecord")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_title")

	self.CheckBox_war = g_seekWidgetByName(self._root,"CheckBox_war",handler(self,self.changeType))
	self.CheckBox_build = g_seekWidgetByName(self._root,"CheckBox_build",handler(self,self.changeType))
	self.CheckBox_copies = g_seekWidgetByName(self._root,"CheckBox_copies",handler(self,self.changeType))
	self.btns = {self.CheckBox_copies,self.CheckBox_copies,self.CheckBox_build,self.CheckBox_war}
	for i,v in ipairs(self.btns) do
		-- v:setSelected(false)
		v.index = i
		g_seekWidgetByName(v,"Image_choose"):hide()
	end
	-- self.select = 1
	-- self.CheckBox_war:setSelected(true)
	-- self.btns[self.select]:setSelected(true)
	-- g_seekWidgetByName(self.btns[self.select],"Image_choose"):show()
	self:drawLog()
end

function UIGuildLog:changeType(sender)
	for i,v in ipairs(self.btns) do
		g_seekWidgetByName(v,"Image_choose"):hide()
	end
	g_seekWidgetByName(self.btns[sender.index],"Image_choose"):show()
	if self.select == sender.index then
		self.select = nil
		g_seekWidgetByName(self.btns[sender.index],"Image_choose"):hide()
		self:drawLog()
	else
		self.select = sender.index
		self:drawLog()
	end
	
end

function UIGuildLog:drawLog()
	local logs = self:getLogData()
	-- dump(newLogs)
	local newLogs = {}
	self.ListView_log:removeAllItems()
	if not self.select then
		newLogs = logs
	else
		for k,v in pairs(logs) do
			if v.type == self.select then  --只要工会消息
				table.insert(newLogs, v)
			end
		end
	end
	
	
	if #newLogs == 0 then
		self.Panel_norecord:show()
		return
	end
	self.Panel_norecord:hide()
	local year = 0
	local month = 0
	local day = 0
	
	for i,v in ipairs(newLogs) do
		if year ~= v.year or month ~= v.month or day ~= v.day then
			local Panel_date = self.Panel_date:clone():show()
			local Text_log_time = g_seekWidgetByName(Panel_date,"Text_log_time")
			local timeStr = string.format("%02d-%02d-%02d",v.year, v.month, v.day)
			Text_log_time:setString(timeStr)
			self.ListView_log:pushBackCustomItem(Panel_date)
			year = v.year
			month = v.month
			day = v.day
		end
		local Panel_log = self.Panel_log:clone():show()
		local Text_log_des = g_seekWidgetByName(Panel_log,"Text_log_des")
		local Text_log_des2 = g_seekWidgetByName(Panel_log,"Text_log_des_2")
		local params = {
	        fontName = Text_log_des2:getFontName(),
	        fontSize = Text_log_des2:getFontSize(),
	        str = "#C(#7C7C7C)".. v.log
	    }
	    if GAME_NAME == "xiyou" then
	    	params.str = "#C(#3D2E15)" .. v.log
	    end
		local width = Text_log_des2:getContentSize().width
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_log_des2,params.str)

		Text_chat_info_content:setContentSize(width,0)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()



		local timeStr = string.format("%02d:%02d",v.hour,v.min)

	   
	    Text_log_des:setString("【"..timeStr .."】")
	    
	    local addHeight = math.max(Text_log_des2:getContentSize().height - 27,0)
	    Text_log_des:setPositionY(Text_log_des:getPositionY() + addHeight)
	    Text_log_des2:setPositionY(Text_log_des2:getPositionY() + addHeight)
	    Panel_log:setContentSize(cc.size(self.ListView_log:getContentSize().width,Panel_log:getContentSize().height + addHeight))
		self.ListView_log:pushBackCustomItem(Panel_log)
	end
end

function UIGuildLog:getLogData()
	local newLogs = table.clone(GuildCache.myGuildData.log)
	dump(newLogs)
	if not newLogs then
		return
	end
	for i,v in ipairs(newLogs) do
		local dateTime = os.date("*t",v.create_time)
		v.year = dateTime.year
		v.month = dateTime.month
		v.day = dateTime.day
		v.hour = dateTime.hour
		v.min = dateTime.min
		v.sec = dateTime.sec
	end

	table.sort( newLogs, function (a,b)
		return a.create_time > b.create_time
	end )
	return newLogs
end

function UIGuildLog:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_LOG_RESP then
		self:drawLog()
	end
end

return UIGuildLog