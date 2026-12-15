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
	
	self:drawUI()
end

function UIAidProjectSkill:drawUI()
	self.skills = {}
	self.selectSkill = {}
	self.skillData = {}
	self.sureSkill = {}
    local index = 0
    dump(self.heroData.aid_skill_index)
    for i, v in ipairs(self.heroData.aid_skill_index) do
        if v ~= 0 then
            local data = {}
            data.starid = i
            data.skillIndex = v
            -- index = index +1
            if data.starid == 14 or data.starid == 28 then
                index = 3
            end
            if data.starid == 19 or data.starid == 5 then
                index = 1
            end
            if data.starid == 24 or data.starid == 10 then
                index = 2
            end
            data.index = index
            self.sureSkill[i] = data
        end
    end
	dump(self.skills )
	local allSkill = {}
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if  v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") and v.u_Skill[1] and v.Tree == 2 and self.heroData.star >= 23 then
			table.insert(allSkill,v)
		end	
		if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") and v.u_Skill[1] and v.StarId <= self.heroData.starid  then
			if v.StarId == 5 or v.StarId == 19 then
				v.sort = 1
			elseif 	v.StarId == 10 or v.StarId == 24 then
				v.sort = 2
			elseif 	v.StarId == 14 or v.StarId == 28 then
				v.sort = 3
			end	
			table.insert(self.skillData,v)
		end
	end
	if #self.skillData >3 then
		for i=4,#self.skillData do
			self.skillData[i-3] = self.skillData[i]
		end
	end
	table.remove(self.skillData,4)
	table.remove(self.skillData,4)
	table.remove(self.skillData,4)	
	table.sort(self.skillData,function ( a,b )
		return a.sort < b.sort
	end)
	if #self.skillData >= 3 then
		self.Text_tips:hide()
	end
	self.ListView_skills:removeAllChildren()
	self.ListView_skills:stopAllActions()
	for i = 1,#self.skillData do
		local item = self.Panel_choose_skill:clone()
		g_seekWidgetByName(item,"Text_level"):setString(string.format(g_getStrById(3298),i))
		print("self.skillData[i].StarId",self.skillData[i].StarId)
		if not self.skills[self.skillData[i].StarId] then
			self.skills[self.skillData[i].StarId] = {}
		end
		for j=1,4 do
			local skill = g_seekWidgetByName(item,"Panel_skill_"..j,handler(self,self.chooseSkill)):hide()
		end
		-- if self.skillData[i].StarId == 19 then
		-- 	g_seekWidgetByName(item,"Text_level"):setString(string.format(g_getStrById(3298),[i].Round))
		-- end	
		self.selectSkill[self.skillData[i].StarId] = nil
		local k = 3
		if self.heroData.star >=23 then
			k = 4
		end	
		for j = 1,k do
			local skill = g_seekWidgetByName(item,"Panel_skill_"..j,handler(self,self.chooseSkill)):show()
			skill.index = j
			skill.skillIndex = i
			local Image_skill = g_seekWidgetByName(skill,"Image_skill")
			g_seekWidgetByName(skill,"Image_black"):hide()
			if self.skillData[i].u_Skill[j] then	
				local skillIcon =  g_tab("TAB_Skill",self.skillData[i].u_Skill[j])
				g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon ..".png",self)
				skill.par = self.skillData[i].StarId
				
				g_seekWidgetByName(skill,"Image_choose"):hide()
				table.insert(self.skills[self.skillData[i].StarId],skill)
			else
				local Image_black = g_seekWidgetByName(skill,"Image_black")
				Image_black:show()
				g_seekWidgetByName(skill,"Image_choose"):hide()
				g_seekWidgetByName(skill,"Text_4"):hide()
				local skillIcon =  g_tab("TAB_Skill",allSkill[i].u_Skill[j])
				
				g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon ..".png",self)
				if j == 4 then
					local Text_4 = g_seekWidgetByName(skill,"Text_4"):show()	
					Text_4:setString(string.format(g_getStrById(3298),i+3))
				end	
			end		
			
		end
		if #self.ListView_skills:getItems() <3 then
			self.ListView_skills:pushBackCustomItem(item)
		end	
	end

	
	-- dump(self.sureSkill)
	
	-- local ids = {19,24,28}
	-- if #self.sureSkill > 3 then
	-- 	for i=4,#self.sureSkill do
	-- 		self.sureSkill[i-3] = self.sureSkill[i]
	-- 	end
	-- end	
	-- dump(self.sureSkill)
	-- for i,v in ipairs(ids) do
	-- 	if v <= self.heroData.starid and self.sureSkill[i] then
	-- 		self.sureSkill[i].starid = v
	-- 	end	
	-- end
	if next(self.sureSkill) then
		for i,v in pairs(self.sureSkill) do
			self:chooseSkill({par = i,skillIndex = v.index, index = v.skillIndex})
		end
	else
		for i,v in ipairs(self.skillData) do
			local data = {}
			data.starid = v.StarId
			data.skillIndex = i
			table.insert(self.sureSkill,data)
			self:chooseSkill({par = v.StarId,index = 1})
		end
	end
	local index = 0
	for k,v in pairs(self.sureSkill) do
		index = index + 1
	end
	if index > 3 then
		for i=1,index-3  do
			table.remove(self.sureSkill,1)
		end
	end	
	dump(self.index)
	dump(self.sureSkill)
	for i,v in pairs(self.sureSkill) do

		local Panel_skill_effect = g_seekWidgetByName(self.skills[v.starid][v.skillIndex],"Panel_skill_effect")
		local effect = GameEffect.createEffect(self,4,26,nil,nil,false)
		effect:setPosition(Panel_skill_effect:getContentSize().width/2,Panel_skill_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(Panel_skill_effect)
		if v.index and v.index == self.index then
            self.Image_skill:show()
            print(v.index,v.skillIndex)
            dump(self.skillData)
			local skillIcon =  g_tab("TAB_Skill",self.skillData[v.index].u_Skill[v.skillIndex])
			g_loadTextureByCode(self.Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon..".png",self)
			self.Text_des:setString(skillIcon.s_Describe)
			-- end
			self.Text_skill_name:setString(skillIcon.s_Name)
		end
	end
end
function UIAidProjectSkill:chooseSkill(sender)
	if not sender.par then
		if sender.index == 4 then
			-- g_openTips(sender.skillIndex.."")
			g_openTips(string.format(g_getStrById(4040),sender.skillIndex+3))
		end
		return
	end	
	local page = self.selectSkill[sender.par]
	
	if page then
		g_seekWidgetByName(self.skills[sender.par][page],"Image_choose"):hide()
	end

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
	print(sender.index,sender.par,sender.skillIndex)
	g_seekWidgetByName(self.skills[sender.par][sender.index],"Image_choose"):show()
	-- dump(self.skillData)
	-- local skillIcon =  g_tab("TAB_Skill",self.skillData[sender.skillIndex].u_Skill[sender.index])
	local skillIcon = {}
	for i,v in ipairs(self.skillData) do
		if v.StarId == sender.par then
			skillIcon =  g_tab("TAB_Skill",v.u_Skill[sender.index])
			break
		end	
	end
	-- if self.sureSkill[sender.par].index == self.index then
		self.Image_skill:show()
		g_loadTextureByCode(self.Image_skill,"res/icon/Skill/skill_"..skillIcon.Icon..".png",self)
		self.Text_des:setString(skillIcon.s_Describe)
		-- end
		self.Text_skill_name:setString(skillIcon.s_Name)
	-- end
	self.selectSkill[sender.par] = sender.index
	if not self.sureSkill[sender.par] then
		self.sureSkill[sender.par] = {}
	end
	self.sureSkill[sender.par].skillIndex = sender.index
	self.sureSkill[sender.par].starid = sender.par
	local isgray = false
	for i,v in pairs(self.sureSkill) do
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
	self.count = 0
	for i,v in pairs(self.sureSkill) do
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