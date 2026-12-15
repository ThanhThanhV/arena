local UIGuildNotice = class("UIGuildNotice",UIBase)

function UIGuildNotice:onInit()
	self.csbPath = "res/ccs/UIGuildNotice.csb"
	self:createNode()
	self._type = self._args[1]
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_25.png",self)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_sure")
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureSend))

	g_seekWidgetByName(self._root,"Text_notice")
	g_seekWidgetByName(self._root,"Text_recruit")
	local TextField_notice_des = g_seekWidgetByName(self._root,"TextField_notice_des")

	self._TextField_notice_des = TextField_notice_des:clone()
	self._TextField_notice_des:setTouchEnabled(false)
	self._TextField_notice_des:addTo(TextField_notice_des:getParent())

	self.TextField_notice_des = g_replaceInputFiled(TextField_notice_des, "", TextField_notice_des:getColor(), 20,nil,nil,nil,1)
	self.Panel_notice = g_seekWidgetByName(self._root,"Panel_notice")
	-- self.Panel_recruit = g_seekWidgetByName(self._root,"Panel_recruit")

	-- if self._type == 1 then
		-- self.Panel_notice:show()
		-- self.Panel_recruit:hide()
		local str = GuildCache.myGuildData.notice
		-- str = g_stringSplitName(str, 40)
		if str == "" then
			str = g_getStrById(884)
		end
		self.noticestr = str
		self.TextField_notice_des:setString('')
		self._TextField_notice_des:setString(str)
		self.TextField_notice_des:registerScriptEditBoxHandler(function (eventName)
            if eventName == "began" then
            	self.TextField_notice_des:setString(self.noticestr)
            	self._TextField_notice_des:setString('')
            elseif eventName == "changed" then
            elseif eventName == "return" then
            	self.noticestr = self.TextField_notice_des:getString()
                self._TextField_notice_des:setString(self.noticestr)
                self.TextField_notice_des:setString('')
            end
        end)
	-- else
	-- 	local str = g_getStrById(885)

	-- 	self.Panel_notice:hide()
	-- 	self.Panel_recruit:show()
	-- end
	g_seekWidgetByName(self._root,"Text_close")
end

function UIGuildNotice:sureSend()	
	-- if self._type == 1 then
		if not g_checkDesIsOk(self.TextField_notice_des:getString()) then
			g_showTipsById(494)
			return
		end
	
		local reader = faction_pb.MSG_FACTION_NOTICE_REQ()
		reader.notice = self.noticestr
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_NOTICE_REQ,reader)
		self:close()
	-- else
	-- 	print("--------发布招募")
	-- 	self:sendInviteMsg()
	-- end

end

-- function UIGuildNotice:sendInviteMsg()
-- 	print("sendMsg--------")
-- 	local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
-- 	reader.channel = 6
-- 	reader.context = self.TextField_recruit_des:getString()
-- 	reader.playerid = g_player.id
-- 	if self.TextField_recruit_des:getString() == "" then
-- 		print("--请输入内容")
-- 		g_showTipsById(886)
-- 		return
-- 	end

-- 	if not g_checkDesIsOk(self.TextField_recruit_des:getString()) then
-- 		g_showTipsById(494)
-- 		return
-- 	end
	
-- 	local str = self.TextField_recruit_des:getString()

-- 	local guildInfoStr = "#C(#3CBBF2)".. GuildCache.myGuildData.name .." " .. "#C(#32597A)" ..g_getStrById(5) .."，"
-- 	..g_getStrById(882)..GuildCache.myGuildData.lv.."，"..g_getStrById(883)..GuildCache.myGuildData.curr_member.."/"..GuildCache.myGuildData.max_member
-- 	.."，" ..str
-- 	reader.context = guildInfoStr
-- 	NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
-- 	g_showTipsById(495)
-- 	self:close()
-- end


return UIGuildNotice