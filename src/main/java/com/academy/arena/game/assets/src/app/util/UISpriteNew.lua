local UISpriteNew = class("UISpriteNew",UIBase)

function UISpriteNew:onInit()
	g_manager:exitGuideDlg()
	self.csbPath = "res/ccs/UISpriteNew.csb"
	self:createNode()

	self._args = self._args or {}
	self.rewardInfo = HistoryCache.showNewHero[1]

	-- dump(HistoryCache.showNewHero)
	self.heroId = self._args[1] or self.rewardInfo.configid
	self.id = self._args[2] or  self.rewardInfo.id
	self.closeFunc = self._args[3]
	-- dump(HistoryCache.showNewHero)
	self.heroData = g_tab("TAB_Hero",self.heroId)
	self.netData = HerosCache.getHeroInfo(self.id) or {}
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	local Text_unluck = g_seekWidgetByName(self._root,"Text_unluck")
	if HistoryCache.haveHero(self.heroId) then
		Text_unluck:hide()
	else
		Text_unluck:show()
	end
	g_seekWidgetByName(self._root,"Text_close")
	g_setHeroSpecailLv(g_seekWidgetByName(self._root,"Image_trait"),self.heroData)
	local spriteName = g_seekWidgetByName(self._root,"Text_hero_name")
	spriteName:setString(self.heroData.s_Name)
	spriteName:setColor(g_getColor(self.heroData.Quality))

	for i=1,2 do
		local Image_attr = g_seekWidgetByName(self._root,"Image_attr_"..i)
		if self.heroData.u_RestraintType[i] then
			Image_attr:show()
			Image_attr:loadTexture("heroatt (" .. self.heroData.u_RestraintType[i] .. ").png",1)
		else
			Image_attr:hide()
		end
	end
	
	g_seekWidgetByName(self._root,"Text_race")
	g_seekWidgetByName(self._root,"Text_nature")

	local ctername = g_tab("TAB_Character",self.netData.character,"s_Name") or ""
	local raceNum = self.netData.raceNum or 0
	if type(ctername)=="table" then
		ctername = ""
	end
	g_seekWidgetByName(self._root,"Text_nature_num"):setString(ctername)
	g_seekWidgetByName(self._root,"Text_race_num"):setString(self.netData.raceNum)

	local skillNowIds = {
		self.heroData.NormalAttID,
		self.heroData.BigTrickID,
		self.heroData.SkillID,
		self.heroData.FeaturesID
		-- self:getSpeSkillId(self.heroData.id)
	}


	-- dump(skillNowIds)
	for i=1,6 do
		local Image_star = g_seekWidgetByName(self._root,"Image_star_"..i)
		if i <= self.heroData.InitialStar then
			Image_star:show()
		else
			Image_star:hide()
		end
	end
	local num = 0
	self.Panel_skills = {}
	for i,v in ipairs(skillNowIds) do
		self.Panel_skills[i] = g_seekWidgetByName(self._root,"Panel_skill_"..i)
		if v == 0 then
		else
			num = num + 1
		end
	end


	if num == 2 then
		skillNowIds = {
			self.heroData.NormalAttID,
			self.heroData.SkillID,
			self.heroData.BigTrickID,
			self.heroData.FeaturesID
			-- self:getSpeSkillId(self.heroData.id)
		}

		for i,v in ipairs(skillNowIds) do
			if v == 0 then
			else
				local Panel_skill = g_seekWidgetByName(self._root,"Panel_skill_"..i)
				if i == 1 then
					Panel_skill = self.Panel_skills[3]
				else
					Panel_skill = self.Panel_skills[2]
				end
				local Image_skill = g_seekWidgetByName(Panel_skill,"Image_skill")
				local Text_name = g_seekWidgetByName(Panel_skill,"Text_name")
				local skillIcon = g_tab("TAB_Skill",v,"Icon")
				local s_Name = g_tab("TAB_Skill",v,"s_Name")
				Text_name:setString(s_Name)
				if skillIcon and skillIcon ~= 0 then
					local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("skill_"..skillIcon..".png")
					if frame then
						Image_skill:loadTexture("skill_"..skillIcon..".png",1)
					end
				end
				self:addShowSkillInfoTouch(Panel_skill,v)
			end
		end
		self.Panel_skills[1]:hide()
		self.Panel_skills[2]:show()
		self.Panel_skills[3]:show()
		self.Panel_skills[4]:hide()
	else
		for i,v in ipairs(skillNowIds) do
			local Panel_skill = g_seekWidgetByName(self._root,"Panel_skill_"..i)
			self.Panel_skills[i] = Panel_skill
			if v == 0 then
				Panel_skill:hide()
			else
				Panel_skill:show()
				local Image_skill = g_seekWidgetByName(Panel_skill,"Image_skill")
				local Text_name = g_seekWidgetByName(Panel_skill,"Text_name")
				local skillIcon = g_tab("TAB_Skill",v,"Icon")
				local s_Name = g_tab("TAB_Skill",v,"s_Name")
				Text_name:setString(s_Name)
				if skillIcon and skillIcon ~= 0 then
					local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("skill_"..skillIcon..".png")
					if frame then
						Image_skill:loadTexture("skill_"..skillIcon..".png",1)
					end
				end
			end
			self:addShowSkillInfoTouch(Panel_skill,v)
		end

	end

	self.Panel_body = g_seekWidgetByName(self._root,"Panel_body")

	self.Panel_body:removeAllChildren(true)
	local size = self.Panel_body:getContentSize()
	local imageView = g_createImage("res/icon/hero/hero_body_".. self.heroData.PictureID .. ".png")
	imageView:setPosition(cc.p(size.width/2,size.height/2))
	self.Panel_body:addChild(imageView)
	
	self:drawEffect()
end

function UISpriteNew:addShowSkillInfoTouch(node,SkillID)
	g_addShowSkillInfoTouch(node,SkillID,true)
end

function UISpriteNew:drawEffect( ... )
	local Panel_shine_effect = g_seekWidgetByName(self._root,"Panel_shine_effect")
	local Panel_get_effect = g_seekWidgetByName(self._root,"Panel_get_effect")
	local effect = g_playUIeffect(1075)
	effect:setPosition(Panel_shine_effect:getContentSize().width/2,Panel_shine_effect:getContentSize().height/2)
	Panel_shine_effect:addChild(effect)

	local effect = g_playUIeffect(1074,nil,nil,false)
	effect:getAnimation():playWithIndex(0,-1,0)
	effect:setPosition(Panel_get_effect:getContentSize().width/2,Panel_get_effect:getContentSize().height/2)
	Panel_get_effect:addChild(effect)
end

function UISpriteNew:getSpeSkillId(id)
	if LocalData.tabAdvanceInfo[id][1] then
		return LocalData.tabAdvanceInfo[id][1].FeaturesID
	end
	return 0 
end

function UISpriteNew:closeUI()
	g_saveAutoGuideIndex(1)
	g_saveAutoGuideIndex(2)
	g_saveAutoGuideIndex(9)
	HistoryCache.addHeroHistory(self.heroId)
	
	-- if g_manager:find("UISpriteGashaponGet") then
	-- 	HistoryCache.showNewHero = {}
	-- else
	-- end
	local closeFunc = self.closeFunc
	table.remove(HistoryCache.showNewHero,1)
	-- dump(HistoryCache.showNewHero)
	if #HistoryCache.showNewHero > 0 then
		g_closeDlgWithName("UISpriteNew")
		g_openDlgWithName("UISpriteNew", DlgManager._border, {nil, nil, closeFunc})
		return
	else
		self:close()	
	end

	if closeFunc then
		closeFunc()
	end

end

return UISpriteNew