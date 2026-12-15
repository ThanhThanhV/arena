local UIFastFightingPrivilege = class("UIFastFightingPrivilege",UIBase)

function UIFastFightingPrivilege:onInit()
	self.csbPath = "ccs/UIFastFightingPrivilege.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))


	local Button_privilege = g_seekWidgetByName(self._root,"Button_privilege",handler(self,self.openRecharge))
	
	local Text_privilege = g_seekWidgetByName(self._root,"Text_privilege")

	local data = nil
	for i,v in ipairs(RechargeCache.giftlist) do
		if v.rechargetype == 4 and v.giftid == 22001 then
			data = v
		end
	end

	if not data then
		assert(false,"没有活动数据")
		return
	end

  	local Text_fast_fight_0 = g_seekWidgetByName(self._root,"Text_fast_fight_0")
  	local Text_fast_fight = g_seekWidgetByName(self._root,"Text_fast_fight")
  	local Text_today_fight_num = g_seekWidgetByName(self._root,"Text_today_fight_num")
	if data.buycount == 0 then
		Text_privilege:setString(g_getStrById(167))

	  	Text_fast_fight_0:hide()
	  	Text_fast_fight:hide()
	  	Text_today_fight_num:hide()


	else
		Text_privilege:setString(g_getStrById(690))
		g_gray(Button_privilege)
	  	Text_fast_fight_0:show()
	  	Text_fast_fight:show()
	  	Text_today_fight_num:show()
	  	local leaveday = math.floor((data.surplustime - g_server_time)/ 86400) 
	  	Text_today_fight_num:setString(leaveday)

	end
end

function UIFastFightingPrivilege:openRecharge( ... )
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
	self:close()
end

return UIFastFightingPrivilege