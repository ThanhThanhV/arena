local UIMyHeroNextSelect = class("UIMyHeroNextSelect",UIBase)

function UIMyHeroNextSelect:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroNextSelect.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.heroData = self._args.heroData
	self._type = self._args._type
	self.index = self._args.index
	self.notShowChange = self._args.notShowChange
	dump(self.heroData.star)
	self.data = LocalData.getElevateStarInfo(self.heroData.configid,self.heroData.star,1)
	for i,v in ipairs(self.data.u_Rune) do
		if v  == self.heroData.shapeid then
			self.selectSkillIndex = i
		end	
	end
	if self.heroData.configid == 61503 then
		self.isChangepng = true
		self.nodes.Text_tips:setString(g_getStrById(4223))
	end
	-- if 
	print(self.heroData.shapeid,"self.heroData.shapeid")
	self.isChange1 = false
	if self.selectSkillIndex == 2 then
		self.isChange1 = true
		self.nodes.Button_next_skill_1:hide()
		self.nodes.Button_next_skill_2:hide()
	else
		self.nodes.Button_next_skill_1:show()
		self.nodes.Button_next_skill_2:show()
		self.nodes.Button_next_skill_3:hide()
		self.nodes.Button_next_skill_4:hide()	
	end	
	self.isFrist = true
	if self._args.skillIndex then
		self.selectSkillIndex = self._args.skillIndex
		if self._args.skillIndex == 1 then
			-- self._actions:play("change_red",false)
		else
			self.isFrist = false	
		end
		if self.selectSkillIndex == 2 then
			-- self.isChange1 = true
			self.nodes.Button_next_skill_1:hide()
			self.nodes.Button_next_skill_2:hide()
			self.nodes.Button_next_skill_3:show()
			self.nodes.Button_next_skill_4:show()	

		else
			self.nodes.Button_next_skill_1:show()
			self.nodes.Button_next_skill_2:show()
			self.nodes.Button_next_skill_3:hide()
			self.nodes.Button_next_skill_4:hide()	
		end	
		if self.isChangepng then
			self.nodes.Button_next_skill_2:loadTextureNormal('common_402.png',1)
			self.nodes.Button_next_skill_2:loadTexturePressed('common_402.png',1)
			self.nodes.Button_next_skill_3:loadTextureNormal('common_402.png',1)
			self.nodes.Button_next_skill_3:loadTexturePressed('common_402.png',1)
		end
		self.nodes.Button_next_skill_2:hide()
		self.nodes.Button_next_skill_4:hide()
		self.nodes.Image_change:hide()
	else	
		g_seekWidgetByName(self._root,"Button_next_skill_1",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_1:getScale(),self.nodes.Button_next_skill_1:getScale())
		self.Button_next_skill_2 =  g_seekWidgetByName(self._root,"Button_next_skill_2",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_2:getScale(),self.nodes.Button_next_skill_2:getScale())
		self.Button_next_skill_3 =  g_seekWidgetByName(self._root,"Button_next_skill_3",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_3:getScale(),self.nodes.Button_next_skill_3:getScale())
		if self.isChangepng then
			self.Button_next_skill_2:loadTextureNormal('common_402.png',1)
			self.Button_next_skill_2:loadTexturePressed('common_402.png',1)
			self.Button_next_skill_3:loadTextureNormal('common_402.png',1)
			self.Button_next_skill_3:loadTexturePressed('common_402.png',1)
		end
		g_seekWidgetByName(self._root,"Button_next_skill_4",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_4:getScale(),self.nodes.Button_next_skill_4:getScale())
		if self.selectSkillIndex == 1 then
			-- self._actions:play("change_red",false)
		else
			self.isFrist = false	
		end
	end		
	self.listWidth = {
		self.nodes["ListView_1"]:getPositionY(),
		self.nodes["ListView_2"]:getPositionY(),
	}
	dump(self.data.u_Rune)

	self:showSkill()
	-- g_seekWidgetByName(self._root,"Button_save",handler(self,self.changeSkill))
end

function UIMyHeroNextSelect:showSkill()
	-- if self.heroData.star == 13 then
	-- 	self.data = LocalData.getElevateStarInfo(self.heroData.configid,23,1)
	-- 	self.u_Rune = self.data.u_Rune
	-- 	dump(self.u_Rune)
	-- else
		self.u_Rune = {}
		-- if self.heroData.star < 18 then
			-- if self.selectSkillIndex == 1 then
			table.insert(self.u_Rune,LocalData.getElevateStarInfo(self.heroData.configid,18,1).u_Rune[self.selectSkillIndex])
			-- else	
			-- 	table.insert(self.u_Rune,self.data.u_Rune[self.selectSkillIndex])
			-- end	
			table.insert(self.u_Rune,LocalData.getElevateStarInfo(self.heroData.configid,23,1).u_Rune[self.selectSkillIndex])
		-- end	
	-- end	
	self.nodes["ListView_1"]:removeAllChildren()
	self.nodes["ListView_2"]:removeAllChildren()
	for i,v in ipairs(self.u_Rune) do
		-- if v  == self.heroData.shapeid then
		-- 	self.selectSkillIndex = i
		-- end	
		local Text_skill = self.nodes["Text_skill_"..i]:clone()
		local skill = g_tab("TAB_Skill",v)
		if self.heroData.star < 23 and i == 2 then
			Text_skill:setColor(g_convertColor("#4D4D4D"))
		else
			Text_skill:setColor(g_convertColor("#964B12"))
		end	
		if skill then
			Text_skill:setString(skill.s_Describe)
		end	
		Text_skill:setContentSize(self.nodes["ListView_"..i]:getContentSize().width,self:getTotleFontSize(Text_skill,skill.s_Describe) )
		self.nodes["ListView_"..i]:jumpToTop()
		self.nodes["ListView_"..i]:pushBackCustomItem(Text_skill)
	end
end

function UIMyHeroNextSelect:getTotleFontSize(Text,str)
	local  lineNum = math.ceil( Text:getContentSize().width /  (Text:getFontSize() + 10))
	local  rowNum = math.ceil( g_getUTFLen(str) / lineNum)
	return rowNum *  Text:getFontSize()
end

function UIMyHeroNextSelect:choseSkill( sender )
	if self._args.skillIndex then
		return
	end	
	-- print("11111111111111",self.selectSkillIndex)
	-- if self.selectSkillIndex == 1 and sender == g_seekWidgetByName(self._root,"Button_next_skill_1") then
	-- 	-- sender:setScale(0.6)
	-- 	return
	-- end
	-- if self.selectSkillIndex == 2 and sender == g_seekWidgetByName(self._root,"Button_next_skill_2") then
	-- 	-- sender:setScale(0.6)
	-- 	return
	-- end	
	if self.isChange1 then
		self.isFrist = false
		if self.selectSkillIndex == 2 then
			self.selectSkillIndex = 1
			self._actions:play("change_red_1",false)
		else
			self.selectSkillIndex = 2
			self._actions:play("change_blue_1",false)
		end	
	else	
		self.isFrist = false
		if self.selectSkillIndex == 2 then
			self.selectSkillIndex = 1
			self._actions:play("change_red",false)
		else
			self.selectSkillIndex = 2
			self._actions:play("change_blue",false)
		end	
	end	
	
end

function UIMyHeroNextSelect:actionsCallBackEventBase(frame)
	print(frame:getEvent())
	-- self.isFrist = false
	print(debug.traceback())
	if frame:getEvent() == "blue" then
		self:changeSkill()
		if not self._args.skillIndex  then
			if self.isChangepng then
				g_showTipsById(4215)
			else
				g_showTipsById(4158)
			end
		end	
	elseif frame:getEvent() == "red" then
		self:changeSkill()
		if not self._args.skillIndex and not self.notShowChange then
			g_showTipsById(4157)
		end	
		self.notShowChange = false
	end		
	if frame:getEvent() == "blue_1" then
		self:changeSkill()
		if not self._args.skillIndex  then
			if self.isChangepng then
				g_showTipsById(4215)
			else
				g_showTipsById(4158)
			end
		end	
	elseif frame:getEvent() == "red_1" then
		self:changeSkill()
		print()
		if not self._args.skillIndex  then
			g_showTipsById(4157)
		end	
		self.notShowChange = false
	end		
	self:showSkill()
end

function UIMyHeroNextSelect:changeSkill()
	if self._args.skillIndex then
		print("11111111111111")
		return
	end	


	if self.isFrist then
		print("111111111111112")
		return
	end

	self.isFrist = false	
	local reader = hero_pb.MSG_HERO_STAR_SHAPE_REQ()
	reader.hero_id = self.heroData.id
	reader.shapeid = self.data.u_Rune[self.selectSkillIndex]
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_STAR_SHAPE_REQ,reader)
	if not self._args.skillIndex then
		print(self.nodes.Button_next_skill_1:getScale(),"self.nodes.Button_next_skill_1:getScale()")
		g_seekWidgetByName(self._root,"Button_next_skill_1",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_1:getScale())
		g_seekWidgetByName(self._root,"Button_next_skill_2",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_2:getScale())
		g_seekWidgetByName(self._root,"Button_next_skill_3",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_3:getScale())
		g_seekWidgetByName(self._root,"Button_next_skill_4",handler(self,self.choseSkill),nil,self.nodes.Button_next_skill_4:getScale())
	end	

	if self.isChangepng then
		self.Button_next_skill_2:loadTextureNormal('common_402.png',1)
		self.Button_next_skill_2:loadTexturePressed('common_402.png',1)
		self.Button_next_skill_3:loadTextureNormal('common_402.png',1)
		self.Button_next_skill_3:loadTexturePressed('common_402.png',1)
	end
	-- end		
end

return UIMyHeroNextSelect