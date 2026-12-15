local UIMainHome = class("UIMainHome",UIBase)

function UIMainHome:onInit()
	self.csbPath = "res/ccs/UIMainHome.csb"
	self.btnFuncs = {}
	self:createNode()
	self:updateSysOpen()
end

function UIMainHome:updateSysOpen()
	for i,v in ipairs(g_tabSrc("TAB_OpenShow")) do
		if v.Type == 3 then
			local btn = g_seekWidgetByName(self._root,v.s_BtnName,handler(self,self.touchBtnFunc))	
			if btn then
				btn.data = v
				local Text_openlv = g_seekWidgetByName(btn,"Text_openlv"):hide()
				local Text_func_name = g_seekWidgetByName(btn,"Text_func_name")
				if Text_func_name then
					Text_func_name:setString(v.s_Name)
				end
				btn.Text_openlv = Text_openlv
				Text_openlv:setString(string.format(g_getStrById(7),v.u_OpenParms[1]))
				table.insert(self.btnFuncs,btn)
				if g_player.lv >= v.u_OpenParms[1] then
					Text_openlv:hide()
					btn:setTouchEnabled(true)
				else
					Text_openlv:show()
					btn:setTouchEnabled(false)
				end
				dump(v)
			end
		end
	end
end

function UIMainHome:updateMainHomeShowOpenLv()
	for i,v in ipairs(self.btnFuncs) do
		if v.data.OpenType == 1 then
			if g_player.lv >= v.data.u_OpenParms[1] then
				v.Text_openlv:hide()
				v:setTouchEnabled(true)
			else
				v.Text_openlv:show()
				v:setTouchEnabled(false)
			end
		end
	end
end

function UIMainHome:touchBtnFunc(sender)
	for i,v in ipairs(self.btnFuncs) do
		v:setBright(true)
		if v.btnEffect then
			v.btnEffect.effect:setVisible(false)
		end
	end
	if sender.btnEffect then
		sender.btnEffect.effect:setVisible(true)
	end
	sender:setBright(false)
	if sender.data.u_OpenParms[1] > g_player.lv then
		g_showTipsById(7,sender.data.u_OpenParms[1])
		return
	end
	if not table.indexOf(g_manager.uiTables,"UIMainHomeTitle") then
		g_openDlgWithName("UIMainHomeTitle")
	end
	if sender.data.s_UiName ~= "UIHook" then
		g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_1001)
	end
	g_closeDlgWithName('UILine')
	g_closeMoreDlgWithName("UILine",0) --英雄背包布阵

	g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_2000)
	g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_3001)
	for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
		if v.id == GameConst.FIGHT_TYPE_1001 then
		else
			if g_manager:findMore("UILine",v.id) then
				g_closeMoreDlgWithName("UILine",v.id)
			end
		end
	end
	for i,v in pairs(g_manager.uiTables) do
		if i == 'UICityActivity' or i== "UILuckyReward" or i == "UIMainHomeTitle" or i == "UIGuildTask" or i == "UICityActivity" or i == "UIMainHome" or i == "UIMainHomeChat" or i == sender.data.s_UiName  then
		else
			if sender.data.s_UiName == "UIHook" and "UIHookFunction" == i then
			else
				if i == "UILine" then
				else
					print("[UIMainHome] close ====== ",i)
					if v.releaseView then
						v:releaseChildren()
					end
					if g_main_task_id and g_main_task_id ~= 0 and i == "UIWeakGuide" then
					else
						g_closeDlgWithName(i)
					end
				end	
			end
		end
	end
	if func then
		if sender:getName() == "Button_btn_func9" then
			g_jump_UIHook_check_cache()
		else
			func()
		end
	else
		if sender.data.s_UiName == "UIHook" then
			g_jump_UIHook_check_cache()
		elseif sender.data.s_UiName == "UIBag" then
			g_openDlgWithName("UIBag",DlgManager._view,{selectPage = 2})
		elseif sender.data.s_UiName == "UIGuildHall" then
			if GuildCache.myGuildData.id == 0 or not GuildCache.myGuildData.id then
				g_openDlgWithName("UIGuildCreate",DlgManager._view)
			else
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
				g_openDlgWithName("UIGuildHall",DlgManager._view)
			end
		else
			g_openDlgWithName(sender.data.s_UiName,DlgManager._view)
		end
		if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
			if g_manager:find("UIMainHomeChat") then
				g_manager:find("UIMainHomeChat"):hide()
			end
		else
			if g_manager:find("UIMainHomeChat") then
				g_manager:find("UIMainHomeChat"):show()
			end
		end
		if sender:getName() == "Button_btn_func6" and g_main_task_id and  (g_main_task_id == 5074 or g_tab("TAB_GuideTask",g_main_task_id,"Type" ) == 12 ) then
			g_checkWeakGuideOver(true)
		end
		if sender:getName() == "Button_btn_func6" and g_manager:find("UIGuildTask")  and (g_tab("TAB_Guide",g_learn_id,"Type" ) == 4 or g_tab("TAB_Guide",g_learn_id,"Type" ) == 12)  then
			g_checkLearnTaskEnd(true)
		end
	end
end

function UIMainHome:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_PLAYER_UPDATE_RESP and reader.returncode == 0 then --刷新按钮开启状态
		self:updateMainHomeShowOpenLv()
	end
end

return UIMainHome