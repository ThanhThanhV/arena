local UIGuildMain = class("UIGuildMain",UIBase)

function UIGuildMain:onInit()
	self.csbPath = "res/ccs/UIGuildMain.csb"
	self:createNode()
	-- self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_27.png",self)
	g_seekWidgetByName(self._root,"Text_hall_retreat")
	g_seekWidgetByName(self._root,"Text_hall_apply")
	g_seekWidgetByName(self._root,"Text_send_invite")
	-- g_seekWidgetByName(self._root,"Text_8"):setString(g_getStrById(748))
	-- g_seekWidgetByName(self._root,"Text_8_0"):setString(g_getStrById(1777))
	-- g_seekWidgetByName(self._root,"Text_8_0_0"):setString(g_getStrById(1778))
	-- g_seekWidgetByName(self._root,"Text_8_0_0_0"):setString(g_getStrById(1779))
	self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))

	
	self.Button_main = g_seekWidgetByName(self._root,"Button_main",handler(self,self.drawMain))


	self.Button_adm =g_seekWidgetByName(self._root,"Button_adm",handler(self,self.showAdm))

	self.Panel_hall_item = g_seekWidgetByName(self._root,"Panel_hall_item")
	self.Button_retreat = g_seekWidgetByName(self._root,"Button_retreat",handler(self,self.outGuild))
	self.LoadingBar_myexp = g_seekWidgetByName(self._root,"LoadingBar_myexp")
	self.Text_myexp = g_seekWidgetByName(self._root,"Text_myexp")
	
	g_seekWidgetByName(self._root,"Text_hall_adm_name")
	g_seekWidgetByName(self._root,"Text_hall_adm_badge")
	g_seekWidgetByName(self._root,"Text_hall_adm_notice")
	g_seekWidgetByName(self._root,"Text_hall_adm_term")
	self.Panel_master_btn = g_seekWidgetByName(self._root,"Panel_master_btn")
	self.Button_recruit = g_seekWidgetByName(self._root,"Button_recruit",handler(self,self.openSetJoinNeed))
	self.Button_apply = g_seekWidgetByName(self._root,"Button_apply",handler(self,self.showRequesList))
	self:addReddot(self.__cname, self.Button_apply, -7, -7, GuildCache.reddotApplyList, 3, nil,  3)  --查看申请
	self:showReddot()

	self.Button_dismiss = g_seekWidgetByName(self._root,"Button_dismiss",handler(self,self.dismiss))
	self.authority = GuildCache.myGuildData.authority

	
	local maxExp = g_tab("TAB_Guild",GuildCache.myGuildData.lv,"Exp")
	-- self.Text_myexp:setString(GuildCache.myGuildData.exp.."/"..maxExp)
	-- self.LoadingBar_myexp:setPercent(GuildCache.myGuildData.exp*100/maxExp)
	-- self:updateMaster()
	-- self:drawMain()
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REQUEST_LIST_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_MEMBER_REQ)
end

function UIGuildMain:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{41})
end

function UIGuildMain:updateMaster( ... )
	if GuildCache.myGuildData.authority ~= 1 then
		self.Panel_master_btn:show()
		self.Button_retreat:hide()
		if GuildCache.myGuildData.authority == 2 then
			self.Button_dismiss:hide()
			self.Button_retreat:show()
		else
			self.Button_dismiss:show()
		end
	else
		self.Panel_master_btn:hide()
		self.Button_retreat:show()
	end
end

function UIGuildMain:closeUI()
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
	self:close()
end

function UIGuildMain:showRequesList()
	local Apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Apply")
	if Apply == 0 then
		print("权限不足")
		g_showTipsById(476)
		return
	end

	g_openDlgWithName("UIGuildApplyList")
	-- self:closeUI()
end

function UIGuildMain:sureOutGuild()
	self.ostime = string.split(os.date("%w %H",g_server_time), ' ')
    -- dump(self.ostime)
    if (tonumber(self.ostime[1]) == 1 or tonumber(self.ostime[1]) == 3 or tonumber(self.ostime[1]) == 5) then
        g_showTipsById(1916)
        return
    end
	GuildCache.myGuildData.exitcount = GuildCache.myGuildData.exitcount + 1
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_DESTORY_REQ)
end

function UIGuildMain:sendOut( ... )
	print("===================================================")
	self.ostime = string.split(os.date("%w %H",g_server_time), ' ')
    -- dump(self.ostime)
    if GuildCache.myGuildData.lv > 3 and (tonumber(self.ostime[1]) == 1 or tonumber(self.ostime[1]) == 3 or tonumber(self.ostime[1]) == 5) then
        g_showTipsById(1916)
        return
    end

	g_outGuild = true
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_EXIT_REQ)
end

function UIGuildMain:dismiss( ... )
	if GuildCache.myGuildData.authority == 3 then
		if GuildCache.myGuildData.lv > g_tab("TAB_GlobleValue",10011,"Value") then --公会小于3可解
			g_openTips(string.format(g_getStrById(902),g_tab("TAB_GlobleValue",10011,"Value")))
		-- elseif --公会战匹配进行期间不可
		else
			g_openDlgWithName("UIGuildQuit"):setData(handler(self,self.sureOutGuild),2)
		end
	end
end

function UIGuildMain:outGuild()
	if GuildCache.myGuildData.authority == 3 and #GuildCache.myGuildData.member == 1 then
		g_openDlgWithName("UIGuildQuit"):setData(handler(self,self.sureOutGuild),2)
		return
	end
	g_openDlgWithName("UIGuildQuit"):setData(handler(self,self.sendOut),1)
	-- 
end

function UIGuildMain:showAdm()
	self.Panel_hall_main:hide()
	self.Panel_hall_log:hide()
	self.Panel_hall_adm:show()

	self.Button_main.Text_state1:show()
	self.Button_main.Image_state2:hide()

	self.Button_log.Text_state1:show()
	self.Button_log.Image_state2:hide()

	self.Button_adm.Text_state1:hide()
	self.Button_adm.Image_state2:show()
	-- self:drawAdm()
end

function UIGuildMain:showLog()

	self.Panel_hall_main:hide()
	self.Panel_hall_log:show()
	self.Panel_hall_adm:hide()

	self.Button_main.Text_state1:show()
	self.Button_main.Image_state2:hide()

	self.Button_log.Text_state1:hide()
	self.Button_log.Image_state2:show()

	self.Button_adm.Text_state1:show()
	self.Button_adm.Image_state2:hide()

	-- NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LOG_REQ)
	self:drawLog()
end

function UIGuildMain:drawMain()
	if not self.Image_hero then
		-- self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
		-- self.Text_hall_main_name = g_seekWidgetByName(self._root,"Text_hall_main_name")
		-- self.Text_hall_main_lev = g_seekWidgetByName(self._root,"Text_hall_main_lev")
		-- self.Text_hall_main_lev_num = g_seekWidgetByName(self._root,"Text_hall_main_lev_num")
		self.Text_hall_main_man = g_seekWidgetByName(self._root,"Text_hall_main_man")
		self.Text_master_vice = g_seekWidgetByName(self._root,"Text_master_vice")
		-- self.Text_hall_main_man_num = g_seekWidgetByName(self._root,"Text_hall_main_man_num")
		-- self.Text_hall_main_id = g_seekWidgetByName(self._root,"Text_hall_main_id")
		-- self.Text_hall_main_id_num = g_seekWidgetByName(self._root,"Text_hall_main_id_num")
		-- self.Text_hall_main_des = g_seekWidgetByName(self._root,"Text_hall_main_des")
		-- self.Text_hall_main_act = g_seekWidgetByName(self._root,"Text_hall_main_act")
		-- self.Text_hall_main_act_num = g_seekWidgetByName(self._root,"Text_hall_main_act_num")
		self.ListView_hall_main_item = g_seekWidgetByName(self._root,"ListView_hall_main_item")
		-- self.Button_apply = g_seekWidgetByName(self._root,"Button_apply",handler(self,self.showRequesList))
		-- PushManager.addPush(self.Button_hall_apply,PushManager.checkGuildHaveApplist,nil,nil,nil,"UIGuildMain")
		-- PushManager.checkPushs()
	end
	-- g_loadTextureByCode(self.Image_hero,"res/icon/UIGuild/guild_head_icon_".. GuildCache.myGuildData.icon .. ".png")
	-- self.Text_hall_main_name:setString(GuildCache.myGuildData.name)
	-- self.Text_hall_main_lev_num:setString(GuildCache.myGuildData.lv)
	self.Text_hall_main_man:setString(g_getStrById(419).. #GuildCache.myGuildData.member .. "/" .. GuildCache.myGuildData.max_member) --GuildCache.myGuildData.curr_member
	-- self.Text_hall_main_id_num:setString(GuildCache.myGuildData.id)
	-- self.Text_hall_main_des:setString(GuildCache.myGuildData.notice)
	-- self.Text_hall_main_act_num:setString(GuildCache.myGuildData.enliven .. "/" ..g_tab("TAB_Guild",GuildCache.myGuildData.lv,"Vitality"))
	-- dump(GuildCache.myGuildData)
	self.authority = GuildCache.myGuildData.authority
	local members = GuildCache.myGuildData.member
	dump(members)
	print("==============",self.authority)
	local atMembers = {}
	local noAtMembers = {}
	local firstMember = {}
	local selfMember = {}
	local master_2 = 0
	for i,v in ipairs(members) do
		-- dump(v)
		if v.playerid == g_player.id then
			table.insert(selfMember, v)
		elseif v.off_time == 0 then
			table.insert(atMembers,v)
		else
			if v.authority == 3 and GuildCache.myGuildData.impeach_time > 0 then
				table.insert(firstMember,v)
			else
				table.insert(noAtMembers,v)
			end
		end
		if v.authority == 2 then
			master_2 = master_2 + 1
		end
	end
	self.Text_master_vice:setString(g_getStrById(437)..master_2 .. "/" .. g_tab("TAB_Guild",GuildCache.myGuildData.lv,"ViceChairman"))
	table.sort( atMembers,function (a,b)
		return a.authority > b.authority
	end )
	table.sort( noAtMembers,function (a,b)
		return a.authority > b.authority
	end )
	self.ListView_hall_main_item:removeAllItems()

	for i,v in ipairs(selfMember) do
		local Panel_hall_item = self:drawMember(v, true)
		self.ListView_hall_main_item:pushBackCustomItem(Panel_hall_item)
	end

	for i,v in ipairs(firstMember) do
		local Panel_hall_item = self:drawMember(v)
		self.ListView_hall_main_item:pushBackCustomItem(Panel_hall_item)
	end

	for i,v in ipairs(atMembers) do
		local Panel_hall_item = self:drawMember(v)
		self.ListView_hall_main_item:pushBackCustomItem(Panel_hall_item)
	end
	for i,v in ipairs(noAtMembers) do
		local Panel_hall_item = self:drawMember(v)
		self.ListView_hall_main_item:pushBackCustomItem(Panel_hall_item)
	end
end

function UIGuildMain:touchButtonFunc(sender)
	if sender.touchType == 1 then
		dump(sender.data)
		g_openDlgWithName("UIGuildOperate",DlgManager._ui,sender.data)
	else
		g_openDlgWithName("UIGuildImpeach",DlgManager._ui,sender.data)
	end
end

function UIGuildMain:openPlayerInfo(sender)
	-- local reader = player_pb.MSG_PLAYER_LOOK_REQ()
	-- reader.playerid = sender.id
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_LOOK_REQ,reader)
	dump(sender.data)
	g_look_other_player(sender.data)
end

function UIGuildMain:drawMember(v, me)
	local Panel_hall_item = self.Panel_hall_item:clone():show()
	local Text_job = g_seekWidgetByName(Panel_hall_item,"Text_job")
	local Text_name = g_seekWidgetByName(Panel_hall_item,"Text_name")
	local Text_act = g_seekWidgetByName(Panel_hall_item,"Text_act")
	local Text_act_num = g_seekWidgetByName(Panel_hall_item,"Text_act_num")
	local Image_item_head = g_seekWidgetByName(Panel_hall_item,"Image_item_head",handler(self,self.openPlayerInfo),nil,0.9)
	local Button_func = g_seekWidgetByName(Panel_hall_item,"Button_func",handler(self,self.touchButtonFunc))
	local Image_myselect = g_seekWidgetByName(Panel_hall_item,"Image_myselect")
	if me then
		Image_myselect:show()
	else
		Image_myselect:hide()
	end
	Button_func.data = v
	Button_func.touchType = 1
	-- local Text_func = g_seekWidgetByName(Panel_hall_item,"Text_func")
	local Text_state = g_seekWidgetByName(Panel_hall_item,"Text_time_zuzhang")
	-- local Text_time_zuzhang = g_seekWidgetByName(Panel_hall_item,"Text_time_zuzhang")
	local Text_lv = g_seekWidgetByName(Panel_hall_item,"Text_lv")
	local authName = g_tab("TAB_GuildAuthority",v.authority,"s_AuthName")
	g_seekWidgetByName(Panel_hall_item,"Text_job_0"):setString(authName)
	g_seekWidgetByName(Panel_hall_item,"Text_job_0_0"):setString(v.alldonate)
	g_seekWidgetByName(Panel_hall_item,"Text_act_num_0"):setString(v.todaydonate)

	Text_lv:setString(v.lv):setLocalZOrder(10)
	Text_job:setString(g_getStrById(439))
	Text_name:setString(v.name)
	Text_act_num:setString(v.activelv)
	g_setPlayerIcon(self,Image_item_head,v.configid,v.headframe)
	-- local layout = ccui.Layout:create()
	-- layout:setContentSize(Image_item_head:getContentSize().width,Image_item_head:getContentSize().height)
	-- layout.id = v.playerid
	-- UIBase:addTouchEventListenerWithType(layout,handler(self,self.openPlayerInfo))
	Image_item_head.data = v
	if self.authority ~= 1 and v.authority < self.authority then
		Button_func:show()
	else
		Button_func:hide()
	end
	-- Text_time_zuzhang:setString("")
	-- 4	不在线成员标识为：刚刚，X分钟前（大于5分钟），X小时前，X天前（最多3天），具体日期		
	local off_time = v.off_time 
	local authority = v.authority
	if off_time == 0 then
		Text_state:setString(g_getStrById(278)) -- "在线")
		Text_state:setColor(cc.c3b(20,203,93))
	else
		Text_state:setColor(cc.c3b(191,191,191))
		local nowTime = g_server_time
		local passSecond = nowTime - off_time
		if passSecond < 5*60 then
			Text_state:setString(g_getStrById(319)) -- "刚刚"
		elseif passSecond < 60*60 then
			local min = math.floor(passSecond/60)
			Text_state:setString(min .. g_getStrById(320)) -- 分钟前
		elseif passSecond < 60*60*24 then
			local hour = math.floor(passSecond/3600)
			Text_state:setString(hour .. g_getStrById(279)) -- 小时前
		-- elseif passSecond < 60*60*24*2 then
		-- 	local day = math.floor(passSecond/(3600*24))
		-- 	Text_state:setString(day .. g_getStrById(166)) -- 天前
		elseif passSecond < 60*60*24*3 then
			local day = math.floor(passSecond/(3600*24))
			Text_state:setString(day .. g_getStrById(280)) -- 天前
		elseif passSecond >= 60*60*24*3 then
			local date = os.date("*t",off_time)
			Text_state:setString(date.year.."-"..date.month.."-"..date.day)
		end
		if authority == 3 then
			if GuildCache.myGuildData.impeach_time > 0 then -- 看继承
				-- Text_func:setString(g_getStrById(399))
				local leaveSec = GuildCache.myGuildData.impeach_time + 24*60*60 - nowTime
				local newHour = math.floor(leaveSec/3600)
				local newDay = math.floor(leaveSec/24/3600)
				local newMin = math.floor(leaveSec%3600/60)
				if leaveSec < 0 then
					newHour = 0
					newMin = 0
				end
				local str = ""
				if newHour > 0 then
					if newDay > 0 then
						str = newDay..g_getStrById(403).. (newHour % 24) .. g_getStrById(1801)--"小时后弹劾生效"
					else
						str = newHour .. g_getStrById(1801)--"小时后弹劾生效"
					end
				else
					str = newMin .. g_getStrById(1802) --"分钟后弹劾生效"
				end
				if str == "" then
					-- Button_func.touchType = 1
					-- Button_func:show()
				else
					-- Button_func:hide()
				end
				-- Text_time_zuzhang:setString(str)
				Text_state:setString(str)
			else
				local day = g_tab("TAB_GlobleValue", 10006, 'Value')
				if GuildCache.myGuildData.authority == 2 then
					day = g_tab("TAB_GlobleValue", 10005, 'Value')
				end
				local leaveSec = off_time + 60*60*24*day - nowTime
				if leaveSec < 60*60*24 then
					local leaveHour = math.floor(leaveSec/3600)
					local leaveday = math.floor(leaveSec/24/3600)
					local leaveMin = math.floor((leaveSec%3600)/60)
					local str = ""
					if leaveHour > 0 then
						if leaveday > 0 then
							str = leaveday..g_getStrById(403)..(leaveHour % 24)..g_getStrById(1799) --小时后弹劾
						else
							str = leaveHour..g_getStrById(1799) --小时后弹劾
						end
						-- Text_time_zuzhang:setString(leaveHour..g_getStrById(440))
					else
						str = leaveMin..g_getStrById(1800) --分钟后弹劾
						-- Text_time_zuzhang:setString(leaveMin..g_getStrById(441))
					end
					Text_state:setString(str)
					dump(leaveSec)
					if leaveSec <= 0 then
						Text_state:setString('')
						Button_func.touchType = 2
						Button_func:show()
					end
				end
			end
		end
	end
	
	return Panel_hall_item
end

function UIGuildMain:setNotice(sender)
	if sender._type == 1 then
		local apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Notice")
		if apply == 0 then
			print("权限不足")
			g_showTipsById(476)
			return
		end
		g_openDlgWithName("UIGuildNotice",nil,{sender._type})
	else
		local apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Enlist")
		if apply == 0 then
			print("权限不足")
			g_showTipsById(476)
			return
		end
		g_openDlgWithName("UIGuildNotice",nil,{sender._type})
	end
	
end

function UIGuildMain:openSetJoinNeed()
	local apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Condition")
	if apply == 0 then
		print("权限不足")
		g_showTipsById(476)
		return
	end
	g_openDlgWithName("UIGuildSetJoinNeed")
end

function UIGuildMain:changeGuildIcon()
	local apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Icon")
	if apply == 0 then
		print("权限不足")
		g_showTipsById(476)
		return
	end
	g_openDlgWithName("UIGuildSelectIcon",nil,{2,self})
end

function UIGuildMain:touchManager(sender)
	if GuildCache.myGuildData.authority == 1 or GuildCache.myGuildData.authority == 2 then
		-- g_showTipsById(476)
		return
	end

	if GuildCache.myGuildData.authority == 3 and sender.data.authority == 3 then
		g_openDlgWithName("UIGuildMemberInfo")
		return
	end

	if GuildCache.myGuildData.authority <= sender.data.authority then
		g_showTipsById(476)
		return
	end
	g_openDlgWithName("UIGuildJob",nil,{sender.data})

end

function UIGuildMain:changeGuildName()
	if g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Name") == 0 then
		print("权限不够")
		g_showTipsById(476)
		return
	end

	g_openDlgWithName("UIGuildRename")
end


function UIGuildMain:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_EXIT_RESP then
		if reader.returncode == 0 then
			self:close()
		end
	elseif msgId == msg_pb.MSGID_FACTION_DESTORY_RESP then
		if reader.returncode == 0 then
			self:close()
		end
	elseif msgId == msg_pb.MSGID_FACTION_DELETE_MEMBER_RESP then
		-- self:drawAdm()
		self:drawMain()
	elseif msgId == msg_pb.MSGID_FACTION_CREATE_MEMBER_RESP then
		self:drawMain()
		-- self:drawAdm()
		g_openTips(string.format(g_getStrById(919),reader.member.name))
	elseif msgId == msg_pb.MSGID_FACTION_UPDATE_MEMBER_RESP then
		self:drawMain()
		-- self:drawAdm()
	elseif msgId == msg_pb.MSGID_FACTION_AUTHORITY_RESP then
		self:updateMaster()
		self:drawMain()
	elseif msgId == msg_pb.MSGID_FACTION_UPATE_BASE_RESP then
		self:drawMain()
	elseif msgId == msg_pb.MSGID_FACTION_MEMBER_RESP then
		if reader.returncode == 0 then
			self:updateMaster()
			self:drawMain()
		end
	elseif msgId == msg_pb.MSGID_FACTION_IMPEACH_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_MEMBER_REQ)
	end
end

return UIGuildMain