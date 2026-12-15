local UIHeroRaceCreate = class("UIHeroRaceCreate",UIBase)

function UIHeroRaceCreate:onInit()
	self.csbPath = "res/ccs/UIHeroRaceCreate.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
	
	g_seekWidgetByName(self._root,"Button_get",handler(self,self.createTeam))
	
	self.TextField_create = g_seekWidgetByName(self._root,"TextField_create")
	self.TextteamName = g_replaceInputFiled(self.TextField_create, nil, self.TextField_create:getColor(), self.TextField_create:getFontSize(),nil,nil,nil,1,g_getStrById(2368))

	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_123.png",self)

	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.openSelectFight))
	self.Button_lv = g_seekWidgetByName(self._root,"Button_lv",handler(self,self.openSelectLv))

	self.Text_condition_fight = g_seekWidgetByName(self._root,"Text_condition_fight")
	self.Text_condition_lv = g_seekWidgetByName(self._root,"Text_condition_lv")
	self.CheckBox_choose = g_seekWidgetByName(self._root,"CheckBox_choose")

	self.Panel_lv_list = g_seekWidgetByName(self._root,"Panel_lv_list"):hide()
	self.Panel_fight_list = g_seekWidgetByName(self._root,"Panel_fight_list"):hide()

	self.Panel_touchFight = g_seekWidgetByName(self._root,"Panel_touchFight",handler(self,self.hideFight))
	self.Panel_touchlv = g_seekWidgetByName(self._root,"Panel_touchlv",handler(self,self.hideLv))
	self.Panel_box = g_seekWidgetByName(self._root,"Panel_box",handler(self,self.setSelectV))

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


	

	self.ListView_lv = g_seekWidgetByName(self._root,"ListView_lv")
	self.ListView_fight = g_seekWidgetByName(self._root,"ListView_fight")

	self.Panel_select = g_seekWidgetByName(self._root,"Panel_select")


	self.verify = 0
	self.needlv = 0
	self.needpower = 0
	self.CheckBox_choose:setSelected(self.verify == 1)
	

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

function UIHeroRaceCreate:hideFight( ... )
	self.Panel_fight_list:hide()
end

function UIHeroRaceCreate:hideLv( ... )
	self.Panel_lv_list:hide()
end

function UIHeroRaceCreate:createTeam( ... )
	if self.TextteamName:getString() == "" then
		-- g_openTips("请输入队伍名字")
		g_showTipsById(2368)
		return
	end
	if not g_checkDesIsOk(self.TextteamName:getString()) then
		g_showTipsById(494)
		return
	end
	if string.find(self.TextteamName:getString()," ") then
		g_showTipsById(494)
		return
	end
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
    	self.weiName,len = g_name_check_Tai(self.TextteamName:getString())
    	if len > 64 then
    		g_showTipsById(3843)
    		return
    	end
    else
	    if filter_spec_chars(self.TextteamName:getString()) then
	    	g_showTipsById(2737)
	    	return
	    end
	end
	local reader = team_pb.MSG_TEAM_CREATE_REQ()
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		reader.name = self.weiName
	else
		reader.name = self.TextteamName:getString()
	end
	reader.needlv    = self.needlv
	reader.needpower = self.needpower
	reader.verify    = self.verify
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CREATE_REQ,reader)
	self:close()
end


function UIHeroRaceCreate:touchSelectFight(sender)
	self.needpower = sender.fight
	if self.needpower == 0 then
		self.Text_condition_fight:setString(g_getStrById(2409))
	else
		self.Text_condition_fight:setString(g_getBigNumString(self.needpower))
	end
	self:drawFightL()
	self.Panel_fight_list:hide()
end

function UIHeroRaceCreate:touchSelectLv(sender)
	self.needlv = sender.lv
	if self.needlv == 0 then
		self.Text_condition_lv:setString(g_getStrById(2409))
	else
		self.Text_condition_lv:setString(g_getBigNumString(self.needlv))
	end
	self:drawLevelL()
	self.Panel_lv_list:hide()
end

function UIHeroRaceCreate:setSelectV()
	if self.verify == 1 then
		self.verify = 0
	else
		self.verify = 1
	end
	self.CheckBox_choose:setSelected(self.verify == 1)

end

function UIHeroRaceCreate:openSelectFight( ... )
	self.Panel_lv_list:hide()
	if self.Panel_fight_list:isVisible() then
		self.Panel_fight_list:hide()
	else
		self.Panel_fight_list:show()
	end
	
	self:drawFightL()
end

function UIHeroRaceCreate:drawFightL( ... )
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

function UIHeroRaceCreate:openSelectLv( ... )
	self.Panel_fight_list:hide()
	if self.Panel_lv_list:isVisible() then
		self.Panel_lv_list:hide()
	else
		self.Panel_lv_list:show()
	end
	self:drawLevelL()
end


function UIHeroRaceCreate:drawLevelL( ... )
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


return UIHeroRaceCreate