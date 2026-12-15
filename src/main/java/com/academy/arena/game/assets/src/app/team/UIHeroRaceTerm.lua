local UIHeroRaceTerm = class("UIHeroRaceTerm",UIBase)

function UIHeroRaceTerm:onInit()
	self.csbPath = "res/ccs/UIHeroRaceTerm.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_127.png",self)
	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.openSelectFight))
	self.Button_lv = g_seekWidgetByName(self._root,"Button_lv",handler(self,self.openSelectLv))

	self.Text_condition_fight = g_seekWidgetByName(self._root,"Text_condition_fight")
	self.Text_condition_lv = g_seekWidgetByName(self._root,"Text_condition_lv")
	self.CheckBox_choose = g_seekWidgetByName(self._root,"CheckBox_choose")

	self.Panel_lv_list = g_seekWidgetByName(self._root,"Panel_lv_list"):hide()
	self.Panel_fight_list = g_seekWidgetByName(self._root,"Panel_fight_list"):hide()
	self.Panel_box = g_seekWidgetByName(self._root,"Panel_box",handler(self,self.setSelectV))
	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.sureOk))

	self.Panel_lv_close = g_seekWidgetByName(self._root,"Panel_lv_close",handler(self,self.hideLv))
	self.Panel_fight_close = g_seekWidgetByName(self._root,"Panel_fight_close",handler(self,self.hideFight))

	self.fightData = {}
	self.lvData = {}
	for i,v in ipairs(g_tabSrc("TAB_GroupMenu")) do
		if v.Type == 1 then
			table.insert(self.fightData,v.Param)
		end
	end

	for i,v in ipairs(g_tabSrc("TAB_GroupMenu")) do
		if v.Type == 2 then
			table.insert(self.lvData,v.Param)
		end
	end



	self.CheckBox_choose:setSelected(TeamCache.myTeamInfo.verify == 1)
	

	self.ListView_lv = g_seekWidgetByName(self._root,"ListView_lv")
	self.ListView_fight = g_seekWidgetByName(self._root,"ListView_fight")

	self.Panel_select = g_seekWidgetByName(self._root,"Panel_select")


	self.verify = TeamCache.myTeamInfo.verify
	self.needlv = TeamCache.myTeamInfo.needlv
	self.needpower = TeamCache.myTeamInfo.needpower

	if self.needpower == 0 then
		self.Text_condition_fight:setString(g_getStrById(2409))
	else
		self.Text_condition_fight:setString(g_getBigNumString(self.needpower))
	end

	if self.needlv == 0 then
		self.Text_condition_lv:setString(g_getStrById(2409))
	else
		self.Text_condition_lv:setString(g_getBigNumString(self.needlv))
	end
	
	
end

function UIHeroRaceTerm:hideLv( ... )
	self.Panel_lv_list:hide()
end

function UIHeroRaceTerm:hideFight( ... )
	self.Panel_fight_list:hide()
end

function UIHeroRaceTerm:touchSelectFight(sender)
	self.needpower = sender.fight
	if self.needpower == 0 then
		self.Text_condition_fight:setString(g_getStrById(2409))
	else
		self.Text_condition_fight:setString(g_getBigNumString(self.needpower))
	end

	self:drawFightL()
	self.Panel_fight_list:hide()
end

function UIHeroRaceTerm:touchSelectLv(sender)
	self.needlv = sender.lv
	if self.needlv == 0 then
		self.Text_condition_lv:setString(g_getStrById(2409))
	else
		self.Text_condition_lv:setString(g_getBigNumString(self.needlv))
	end


	self:drawLevelL()
	self.Panel_lv_list:hide()
end

function UIHeroRaceTerm:setSelectV()
	if self.verify == 1 then
		self.verify = 0
	else
		self.verify = 1
	end
	self.CheckBox_choose:setSelected(self.verify == 1)

end

function UIHeroRaceTerm:openSelectFight( ... )
	self.Panel_lv_list:hide()
	if self.Panel_fight_list:isVisible() then
		self.Panel_fight_list:hide()
	else
		self.Panel_fight_list:show()
	end
	
	self:drawFightL()
end

function UIHeroRaceTerm:drawFightL( ... )
	self.ListView_fight:removeAllChildren()
	for i,v in ipairs(self.fightData) do
		local Panel_select = self.Panel_select:clone()
		local Text_region_name = g_seekWidgetByName(Panel_select,"Text_region_name")
		local Image_region_select = g_seekWidgetByName(Panel_select,"Image_region_select")
		local Image_touch = g_seekWidgetByName(Panel_select,"Image_touch",handler(self,self.touchSelectFight))
		Image_touch.fight = v
	
		if v == 0 then
			Text_region_name:setString(g_getStrById(2409))
		else
			Text_region_name:setString(g_getBigNumString(v))
		end

		if tonumber(self.needpower) == tonumber(v) then
			Image_region_select:show()
		else
			Image_region_select:hide()
		end
		self.ListView_fight:pushBackCustomItem(Panel_select)
	end
end

function UIHeroRaceTerm:openSelectLv( ... )
	self.Panel_fight_list:hide()
	if self.Panel_lv_list:isVisible() then
		self.Panel_lv_list:hide()
	else
		self.Panel_lv_list:show()
	end
	self:drawLevelL()
end


function UIHeroRaceTerm:drawLevelL( ... )
	self.ListView_lv:removeAllChildren()
	for i,v in ipairs(self.lvData) do
		local Panel_select = self.Panel_select:clone()
		local Text_region_name = g_seekWidgetByName(Panel_select,"Text_region_name")
		local Image_region_select = g_seekWidgetByName(Panel_select,"Image_region_select")
		local Image_touch = g_seekWidgetByName(Panel_select,"Image_touch",handler(self,self.touchSelectLv))
		Image_touch.lv = v

		if v == 0 then
			Text_region_name:setString(g_getStrById(2409))
		else
			Text_region_name:setString(g_getBigNumString(v))
		end

		if tonumber(self.needlv) == tonumber(v) then
			Image_region_select:show()
		else
			Image_region_select:hide()
		end
		self.ListView_lv:pushBackCustomItem(Panel_select)
	end
end

function UIHeroRaceTerm:sureOk( ... )
	local reader = team_pb.MSG_TEAM_CONDITION_REQ()
	reader.needlv = self.needlv
	reader.needpower = self.needpower
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CONDITION_REQ,reader)

	local reader = team_pb.MSG_TEAM_VERIFY_REQ()
	reader.verify = self.verify
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_VERIFY_REQ,reader)
	self:close()
end

return UIHeroRaceTerm