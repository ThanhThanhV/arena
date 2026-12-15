local UIChessHeroSure = class("UIChessHeroSure",UIBase)

function UIChessHeroSure:onInit()
	self.csbPath = "res/ccs/UIChessHeroSure.csb"
	self:createNode()
	g_seekWidgetByName(self._root, 'Panel_touch',handler(self,self.closeUI))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))
	self.selectHeroId = self._args.selectHeroId
	print("se------",self.selectHeroId)
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	local heroInfo = HeroCache.getHeroInfo(self.selectHeroId)
	local icon = G_ItemAll:icon({configid = heroInfo.configid, netData = heroInfo})
	self.Panel_hero:addChild(icon)

	local configid = 0
	for i,v in ipairs(g_tabSrc("TAB_Exclusive")) do
		print("========",v.Hero , heroInfo.configid)
		if v.Hero == heroInfo.configid then
			configid = v.id
		end
	end

	self.Panel_unique_1 = g_seekWidgetByName(self._root,"Panel_unique_1")
	local exclusive = ExclusiveCache.getExclusive(heroInfo.exclusive_id,configid)
	local Image_item_bg = g_seekWidgetByName(self.Panel_unique_1,"Image_item_bg")
	local Image_unique = g_seekWidgetByName(self.Panel_unique_1,"Image_unique")
	local Text_level = g_seekWidgetByName(self.Panel_unique_1,"Text_level")
	local Text_class = g_seekWidgetByName(self.Panel_unique_1,"Text_class")
	local Image_class_bg = g_seekWidgetByName(self.Panel_unique_1,"Image_class_bg")
	local Image_lock = g_seekWidgetByName(self.Panel_unique_1,"Image_lock")
	local Image_level_bg = g_seekWidgetByName(self.Panel_unique_1,"Image_level_bg")
	if Image_lock then
		Image_lock:hide()
	end
	if exclusive.grade == 0 then
		Image_class_bg:hide()
		Image_level_bg:hide()
		if Image_lock then
			Image_lock:show()
		end
	end	
	local qua = g_tab("TAB_ExclusiveGrade",exclusive.configid,"Quality")
	local _type = g_tab("TAB_ExclusiveGrade",exclusive.configid,"Type")
	for i,v in ipairs(g_tabSrc("TAB_ExclusiveGrade")) do
		if v.Type == _type and v.Grade == exclusive.grade then
			qua = v.Quality
		end
	end
	Image_item_bg:loadTexture("quality_bg_" .. qua .. ".png",1)
	g_loadTextureByCode(Image_unique,"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', exclusive.configid, 'Icon')..".png",self)
	Text_level:setString(string.format(g_getStrById(361), exclusive.level))
	Text_class:setString(exclusive.grade)
	local data = table.clone(exclusive)
	data.heroid = self.selectHeroId
	self:addTouchEventListenerWithType(self.Panel_unique_1, function()
        g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = data,look = true})
    end)

	self.Panel_unique_2 = g_seekWidgetByName(self._root,"Panel_unique_2")
	local exclusive = ExclusiveCache.getExclusive(heroInfo.exclusive_id,configid)
	self.exclusive = exclusive
	local Image_item_bg = g_seekWidgetByName(self.Panel_unique_2,"Image_item_bg")
	local Image_unique = g_seekWidgetByName(self.Panel_unique_2,"Image_unique")
	local Text_level = g_seekWidgetByName(self.Panel_unique_2,"Text_level")
	local Text_class = g_seekWidgetByName(self.Panel_unique_2,"Text_class")
	dump(exclusive)
	local level ,grade = self:getMaxGradeAndLevel(heroInfo)
	local qua = g_tab("TAB_ExclusiveGrade",exclusive.configid,"Quality")

	local _type = g_tab("TAB_ExclusiveGrade",exclusive.configid,"Type")
	for i,v in ipairs(g_tabSrc("TAB_ExclusiveGrade")) do
		if v.Type == _type and v.Grade == grade then
			qua = v.Quality
		end
	end

	Image_item_bg:loadTexture("quality_bg_" .. qua .. ".png",1)
	g_loadTextureByCode(Image_unique,"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', exclusive.configid, 'Icon')..".png",self)
	Text_level:setString(string.format(g_getStrById(361), level))
	Text_class:setString(grade)

	local Image_class_bg = g_seekWidgetByName(self.Panel_unique_2,"Image_class_bg")
	if grade == 0 then
		Image_class_bg:hide()
	end

	local data = table.clone(exclusive)
	data.level = level
	data.grade = grade
	data.heroid = self.selectHeroId

	self.level = level
	self.grade = grade
	self.configid = exclusive.configid
	self.qua = qua

	self:addTouchEventListenerWithType(self.Panel_unique_2, function()
        g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = data,look = true})
    end)

end

function UIChessHeroSure:getMaxGradeAndLevel(heroInfo)
	local _type = g_tab("TAB_ExclusiveGrade",self.exclusive.configid,"Type")
	local MaxLevel = 0
	local Grade = 0
	for i,v in ipairs(g_tabSrc("TAB_ExclusiveGrade")) do
		if _type == v.Type and v.HeroStar == math.min( heroInfo.star + 1,13) then
			MaxLevel = math.max(MaxLevel,v.MaxLevel)
			Grade = math.max(Grade,v.Grade)
		end
	end
	return MaxLevel, Grade
end

function UIChessHeroSure:sure()
	local reader = chessboard_pb.MSG_CHESSBOARD_ACTIVATE_REQ()
	reader.heroid = self.selectHeroId
	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_ACTIVATE_REQ,reader)
	if g_manager:find("UIChess") then
		g_manager:find("UIChess"):playActiviuni({level = self.level,grade = self.grade,configid = self.configid,qua = self.qua})
	end

	self:close()
	if g_manager:find("UIChessHero") then
		g_manager:find("UIChessHero"):setNotAc()
	end
	g_closeDlgWithName("UIChessHero")
end

function UIChessHeroSure:closeUI( ... )
	self:close()
end

return UIChessHeroSure