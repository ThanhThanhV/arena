local UIAidProjectSkill = class("UIAidProjectSkill",UIBase)

function UIAidProjectSkill:onInit()
	self.csbPath = "res/ccs/UIAidProjectSkill.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_save",handler(self,self.save))
	self.heroData = self._args.heroData
	self.needstarid = self._args.needstarid
	self.index = self._args.index
	self.Panel_choose_skill = g_seekWidgetByName(self._root,"Panel_choose_skill")
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips",handler(self,self.openAid))
	self.ListView_skills = g_seekWidgetByName(self._root,"ListView_skills")
	self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
	self.Image_skill = g_seekWidgetByName(self.Panel_skill,"Image_skill"):hide()
	self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	dump("技能选择")
	dump(self.heroData.starid)
	dump(self.heroData.aid_skill_index)
	self:drawUI()
end

function UIAidProjectSkill:drawUI()
	self.skills = {}
	self.selectSkill = {}
	self.skillData = {}
	
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") and v.u_Skill[1] and v.StarId <= self.heroData.starid then
			table.insert(self.skillData,v)
		end
	end
	dump(self.skillData)

	if #self.skillData >= 3 then
		self.Text_tips:hide()
	end
	self.ListView_skills:removeAllChildren()
	self.ListView_skills:stopAllActions()
	for i = 1,#self.skillData do
		local item = self.Panel_choose_skill:clone()
		g_seekWidgetByName(item,"Text_level"):setString(string.format(g_getStrById(3298),self.skillData[i].Round))

		if not self.skills[i] then
			self.skills[i] = {}
		end
		self.selectSkill[i] = nil
		for j = 1,3 do
			local skill = g_seekWidgetByName(item,"Panel_skill_"..j,handler(self,self.chooseSkill))
			local Image_skill = g_seekWidgetByName(skill,"Image_skill")
			g_seekWidgetByName(skill,"Image_black"):hide()
			local skillIcon =  g_tab("TAB_Skill",self.skillData[i].u_Skill[j])
			g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon ..".png",self)
			skill.par = i
			skill.index = j
			g_seekWidgetByName(skill,"Image_choose"):hide()
			table.insert(self.skills[i],skill)
		end
		self.ListView_skills:pushBackCustomItem(item)
	end

	self.sureSkill = {}
	for i,v in ipairs(self.heroData.aid_skill_index) do
		if v ~= 0 then
			local data = {}
			data.starid = i
			data.skillIndex = v
			table.insert(self.sureSkill,data)
		end
	end
	dump(self.skills)
	dump(self.sureSkill)
	if #self.sureSkill >= 1 then
		for i,v in ipairs(self.sureSkill) do
			self:chooseSkill{par = i, index = v.skillIndex}
		end
	else
		for i,v in ipairs(self.skillData) do
			local data = {}
			data.starid = i
			data.skillIndex = v
			table.insert(self.sureSkill,data)
			self:chooseSkill({par = i,index = 1})
		end
	end

	for i,v in ipairs(self.sureSkill) do

		-- if true then
		local Panel_skill_effect = g_seekWidgetByName(self.skills[i][v.skillIndex],"Panel_skill_effect")
		-- Panel_skill_effect:removeAllChildren()
		local effect = GameEffect.createEffect(self,4,26,nil,nil,false)
		effect:setPosition(Panel_skill_effect:getContentSize().width/2,Panel_skill_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(Panel_skill_effect)
		-- end

	end


end
function UIAidProjectSkill:chooseSkill(sender)
	dump(self.selectSkill)
	local page = self.selectSkill[sender.par]
	dump(page)
	if page then
		g_seekWidgetByName(self.skills[sender.par][page],"Image_choose"):hide()
	end
	dump(sender.par)
	dump(sender.index)
	dump(page)
	dump(self.index)
	-- if sender.index ~= 0 then
	-- 	if self.sureSkill[sender.par].skillIndex == sender.index then
	-- 		local Panel_skill_effect = g_seekWidgetByName(self.skills[sender.par][sender.index],"Panel_skill_effect")
	-- 		-- Panel_skill_effect:removeAllChildren()
	-- 		local effect = GameEffect.createEffect(self,4,26,nil,nil,false)
	-- 			effect:setPosition(Panel_skill_effect:getContentSize().width/2,Panel_skill_effect:getContentSize().height/2)
	-- 			effect:setAnimation(0,"animation",true)
	-- 			effect:addTo(Panel_skill_effect)
	-- 	end
	-- end
		-- effect:setScale(0.8)

	g_seekWidgetByName(self.skills[sender.par][sender.index],"Image_choose"):show()
	local skillIcon =  g_tab("TAB_Skill",self.skillData[sender.par].u_Skill[sender.index])
	
		self.Image_skill:show()
		g_loadTextureByCode(self.Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon..".png",self)
		self.Text_des:setString(skillIcon.s_Describe)
	-- end
	self.Text_skill_name:setString(skillIcon.s_Name)
	self.selectSkill[sender.par] = sender.index
	if not self.sureSkill[sender.par] then
		self.sureSkill[sender.par] = {}
	end
	self.sureSkill[sender.par].skillIndex = sender.index
	self.sureSkill[sender.par].starid = self.needstarid[sender.par]
	dump(self.sureSkill)
	local isgray = false
	for i,v in ipairs(self.sureSkill) do
		if self.heroData.aid_skill_index[v.starid] ~= v.skillIndex then
			isgray = true
		end
	end

	if isgray then
		g_disGray(self.nodes.Button_save)
	else
		g_gray(self.nodes.Button_save)
	end
	
end

function UIAidProjectSkill:openAid()
	g_openDlgWithName("UIAidProject",DlgManager._ui,{heroData = self.heroData})
	self:close()
end

function UIAidProjectSkill:save()
	dump(self.sureSkill)
	self.count = 0
	for i,v in ipairs(self.sureSkill) do
		if self.heroData.aid_skill_index[v.starid] ~= v.skillIndex then
			local reader = hero_pb.MSG_HERO_AID_SLEECT_SKILL_REQ()
			reader.hero_id = self.heroData.id
			reader.star_id = v.starid
			reader.skill_index = v.skillIndex
			self.count = self.count + 1
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AID_SLEECT_SKILL_REQ,reader)
		end
	end
end

function UIAidProjectSkill:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_AID_SLEECT_SKILL_RESP then
		dump(reader.returncode)
		if reader.returncode == 0 then
			-- printLog(reader)
			self.count = self.count - 1
			self:drawUI()
			g_manager:find("UIMyHero"):drawGiftAid()
			if self.count <= 0 then
				g_openTips(g_getStrById(3322))
				self:close()
			end
		end
	end
	
end

return UIAidProjectSkill