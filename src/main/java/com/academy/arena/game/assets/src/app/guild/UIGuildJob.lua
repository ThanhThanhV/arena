local UIGuildJob = class("UIGuildJob",UIBase)

function UIGuildJob:onInit()
	self.csbPath = "res/ccs/UIGuildJob.csb"
	self:createNode()

	self.memberInfo = self._args[1]
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	local s_AuthName = g_tab("TAB_GuildAuthority",self.memberInfo.authority,"s_AuthName")
	self.Text_lev = g_seekWidgetByName(self._root,"Text_lev"):setString(self.memberInfo.lv)
	self.Text_name = g_seekWidgetByName(self._root,"Text_name"):setString(self.memberInfo.name)
	self.Text_fight_num = g_seekWidgetByName(self._root,"Text_fight_num"):setString(self.memberInfo.battle_power or 0)
	self.Text_guild_name = g_seekWidgetByName(self._root,"Text_guild_name"):setString(GuildCache.myGuildData.name)
	self.Text_job = g_seekWidgetByName(self._root,"Text_job"):setString("【"..s_AuthName.."】")
	self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
	g_setPlayerIcon(self,self.Image_icon,self.memberInfo.configid,self.memberInfo.headframe)
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureChange))
	self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeSub))
	self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeAdd))
	self.Button_del = g_seekWidgetByName(self._root,"Button_del",handler(self,self.deleteMember))
	self.Text_guild_job = g_seekWidgetByName(self._root,"Text_guild_job"):setString(s_AuthName)

	g_seekWidgetByName(self._root,"Text_fight")
	g_seekWidgetByName(self._root,"Text_sure")
	g_seekWidgetByName(self._root,"Text_guild"):setString(g_getStrById(136)..":")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_del")
	
	self.Text_position = g_seekWidgetByName(self._root,"Text_position")

	self.ViceChairman = g_tab("TAB_Guild",GuildCache.myGuildData.lv,"ViceChairman")
	self.EliteLimit = g_tab("TAB_Guild",GuildCache.myGuildData.lv,"EliteLimit")
	
	self.canSetNum = {
		999,
		self.EliteLimit,
		self.ViceChairman,
		1
	}

	self.Text_job:setPositionX(self.Text_name:getPositionX() + self.Text_name:getContentSize().width)

	self.selectAuthority = self.memberInfo.authority

	self:getAuthorityNames()
	self:checkBtnState()
	self:drawAuthorityNum()
	-- dump(self.posInfo)
end

function UIGuildJob:drawAuthorityNum()
	if self.selectAuthority == 1 or self.selectAuthority == 4 then
		self.Text_position:setString("")
		g_disGray(self.Button_sure)
	else
		self.Text_position:setString(GuildCache.getMemberAuthorityNum(self.selectAuthority).."/"..self.canSetNum[self.selectAuthority])	
		if GuildCache.getMemberAuthorityNum(self.selectAuthority) == self.canSetNum[self.selectAuthority] then
			g_gray(self.Button_sure)
		else
			g_disGray(self.Button_sure)
		end
	end
	
end

function UIGuildJob:changeAdd()
	local selectAuthority = self.selectAuthority + 1
	if not self:checkCanChange(selectAuthority) then
		return
	end
	self.selectAuthority = selectAuthority
	local s_AuthName = g_tab("TAB_GuildAuthority",self.selectAuthority,"s_AuthName")
	self.Text_guild_job:setString(s_AuthName)
	self:checkBtnState()
	self:drawAuthorityNum()
end

function UIGuildJob:checkCanChange(selectAuthority)
	for i,v in ipairs(self.posInfo) do
		if v.authority == selectAuthority then
			return true
		end
	end
end

function UIGuildJob:checkBtnState()
	local selectAuthority = self.selectAuthority - 1
	if not self:checkCanChange(selectAuthority) then
		g_gray(self.Button_left)
	else
		g_disGray(self.Button_left)
	end
	selectAuthority = self.selectAuthority + 1
	if not self:checkCanChange(selectAuthority) then
		g_gray(self.Button_right)
	else
		g_disGray(self.Button_right)
	end
	self:drawAuthorityNum()
end

function UIGuildJob:changeSub()
	local selectAuthority = self.selectAuthority - 1
	if not self:checkCanChange(selectAuthority) then
		return
	end
	self.selectAuthority = selectAuthority
	local s_AuthName = g_tab("TAB_GuildAuthority",self.selectAuthority,"s_AuthName")
	self.Text_guild_job:setString(s_AuthName)
	self:checkBtnState()
	self:drawAuthorityNum()
end

function UIGuildJob:sureDeleteMember()
	local reader = faction_pb.MSG_FACTION_CLICK_REQ()
	reader.playerid = self.memberInfo.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_CLICK_REQ,reader)
	self:close()
end

function UIGuildJob:deleteMember()
	g_openDlgWithName("UISureAgainCommon"):setData(g_getStrById(497),handler(self,self.sureDeleteMember))
end

function UIGuildJob:getAuthorityNames()
	self.posInfo = {}
	for i,v in pairs(g_tabSrc("TAB_GuildAuthority")) do
		if v.Authority < GuildCache.myGuildData.authority then
			local data = {}
			data.authority = v.Authority
			data.s_AuthName = v.s_AuthName
			table.insert(self.posInfo,data)
		end
	end
	table.sort( self.posInfo,function (a,b)
		return a.authority < b.authority
	end)
	return self.posInfo
end

function UIGuildJob:sureChange()
	local reader = faction_pb.MSG_FACTION_AUTHORITY_REQ()
	reader.playerid  = self.memberInfo.playerid
	reader.authority = self.selectAuthority
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_AUTHORITY_REQ,reader)
	self:close()
end

return UIGuildJob
