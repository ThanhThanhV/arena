local UIPlayerLevelUp = class("UIPlayerLevelUp",UIBase)

function UIPlayerLevelUp:onInit()
	g_manager:exitGuideDlg()
	self.csbPath = "res/ccs/UIPlayerLevelUp.csb"
	self:createNode()
	local Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Image_no_open_end = g_seekWidgetByName(self._root,"Image_no_open_end"):hide()
	self.Panel_have_some_open = g_seekWidgetByName(self._root,"Panel_have_some_open"):hide()
	self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	
	self.Image_end_1 = g_seekWidgetByName(self._root,"Image_end_1")
	self.Text_new_open = g_seekWidgetByName(self._root,"Text_new_open")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Panel_opens = {
	 	g_seekWidgetByName(self._root,"Panel_open_1"),
		g_seekWidgetByName(self._root,"Panel_open_2")
	}
	self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
	self.Panel_effect2 = g_seekWidgetByName(self._root,"Panel_effect2")
	local effect3 = g_playUIeffect(1076)
	effect3:getAnimation():playWithIndex(0,-1,1)
	effect3:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height/2 + 145)
	self.Panel_effect:addChild(effect3)
	if g_is_ios_check then
	else
		local effect2 = g_playUIeffect(1056,nil,nil,false,1)
		effect2:setPosition(0,110)
		self.Panel_effect:addChild(effect2)
	end
	local effect = g_playUIeffect(1054,nil,nil,false,-1)
	effect:getAnimation():playWithIndex(0,-1,0)
	effect:setPosition(self.Panel_effect:getContentSize().width/2,-450)
	self.Panel_effect:addChild(effect)

	if g_is_ios_check then
	else
	end

	g_seekWidgetByName(self._root,"Text_level_des")
	g_seekWidgetByName(self._root,"Text_advance")

	self:updateDraw()
	self._actions:play("window_open",false)

	if device.platform == "android" or device.platform == "ios" then
		sdk_updateUserInfo("LevelUp")
	end

end

function UIPlayerLevelUp:updateDraw()
	local Text_level_front = g_seekWidgetByName(self._root,"Text_level_front")
	Text_level_front:setString(g_player.last_lv)

	local Text_level_next = g_seekWidgetByName(self._root,"Text_level_next")
	Text_level_next:setString(g_player.lv)

	local front_num = g_tab("TAB_RoleExp",g_player.last_lv,"RiskValueLimit")
	local next_num = g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit")


	local Text_adventrue_front = g_seekWidgetByName(self._root,"Text_adventrue_front")
	local Text_adventrue_next = g_seekWidgetByName(self._root,"Text_adventrue_next")
	Text_adventrue_front:setString(front_num)
	Text_adventrue_next:setString(next_num)

	local openDatas = {}
	for i,v in ipairs(g_tabSrc("TAB_OpenFunction")) do
		if v.GradeNum > 0 then -- 等级开启
			if v.GradeNum > g_player.lv and v.GradeNum ~= 999 and v.Icon ~= 0 then
				table.insert(openDatas,v)
			end
		end
	end

	table.sort( openDatas, function (a,b)
		return a.GradeNum < b.GradeNum
	end )


	for i,v in ipairs(self.Panel_opens) do
		if openDatas[i] then
			local Image_open_func = g_seekWidgetByName(v,"Image_open_func")
			local Text_func_name = g_seekWidgetByName(v,"Text_func_name")
			local Text_func_des = g_seekWidgetByName(v,"Text_func_des")
			local Text_open_level = g_seekWidgetByName(v,"Text_open_level")
			Text_func_name:setString(openDatas[i].s_Name)
			Text_open_level:setString(string.format(g_getStrById(107),openDatas[i].GradeNum))
			g_loadTextureByCode(Image_open_func,"res/icon/UIOpenSystem/open_system_icon_"..openDatas[i].Icon ..".png",self)
			Text_func_des:setString(openDatas[i].s_Describe)
			v:show()
		else
			v:hide()
		end
	end

	if #openDatas == 0 then
		self.Image_no_open_end:show()
		self.Panel_have_some_open:hide()
		self.Image_bg:setContentSize(self.Image_bg:getContentSize().width,145)
		self.Image_end_1:hide()
	elseif #openDatas == 1 then
		self.Image_no_open_end:hide()
		self.Panel_have_some_open:show()
		self.Image_bg:setContentSize(self.Image_bg:getContentSize().width,273)
	elseif #openDatas >1 then
		self.Image_no_open_end:hide()
		self.Panel_have_some_open:show()
		-- self.Image_end_1:hide()
	end
end

function UIPlayerLevelUp:closeUI()
	local uiCamp = g_manager:find("UICamp")
	if uiCamp then
		uiCamp:updateActivityBoard()
		if uiCamp.giftListView then
			uiCamp.giftListView:updateActivitygift()
		end
	end

	local uiHook = g_manager:find("UIHook")
	if uiHook then
		if uiHook.giftListView then
			uiHook.giftListView:updateActivitygift()
		end
	end
	self:close()
end

return UIPlayerLevelUp