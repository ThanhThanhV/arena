local UIAidProject = class("UIAidProject",UIBase)

function UIAidProject:onInit()
	self.csbPath = "res/ccs/UIAidProject.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_aid = g_seekWidgetByName(self._root,"Button_aid",handler(self,self.openAid))
	self.Button_tree = g_seekWidgetByName(self._root,"Button_tree",handler(self,self.openTree))
	self.Button_jihuo = g_seekWidgetByName(self._root,"Button_jihuo",handler(self,self.jihuo))
	self.Panel_aid_project = g_seekWidgetByName(self._root,"Panel_aid_project")
	self.Panel_life_tree = g_seekWidgetByName(self._root,"Panel_life_tree")
	self.Panel_project = g_seekWidgetByName(self.Panel_aid_project,"Panel_project")
	
	self.Panel_skills = g_seekWidgetByName(self._root,"Panel_skills")
	self.Panel_jihuo = g_seekWidgetByName(self._root,"Panel_jihuo")
	self.Panel_yijihuo = g_seekWidgetByName(self._root,"Panel_yijihuo")
	self.Text_notice = g_seekWidgetByName(self._root,"Text_notice")
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.Image_camp = g_seekWidgetByName(self._root,"Image_camp")
	self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	self.Panel_star = g_seekWidgetByName(self._root,"Panel_star")
	self.Panel_star_high = g_seekWidgetByName(self._root,"Panel_star_high")
	self.Text_words = g_seekWidgetByName(self.Panel_yijihuo,"Text_words")
	self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
	self.Text_level = g_seekWidgetByName(self.Panel_aid_project,"Text_level")

	self.Text_go = g_seekWidgetByName(self.Panel_aid_project,"Text_go",handler(self,self.selectSkill))
	self.Text_tips = g_seekWidgetByName(self.Panel_aid_project,"Text_tips")
	self.Text_use_tips = g_seekWidgetByName(self.Panel_aid_project,"Text_use_tips")
	self.Text_sync = g_seekWidgetByName(self.Panel_aid_project,"Text_sync")
	self.Panel_effects = g_seekWidgetByName(self.Panel_life_tree,"Panel_effects")
	self.Panel_aid_effect = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_effect")
	self.Panel_text = g_seekWidgetByName(self.Panel_life_tree,"Panel_text")
	self.Panel_tree = g_seekWidgetByName(self.Panel_life_tree,"Panel_tree")
	self.Panel_bg_effect = g_seekWidgetByName(self.Panel_aid_project,"Panel_bg_effect"):hide()
	self.Panel_wing_effect = g_seekWidgetByName(self.Panel_aid_project,"Panel_wing_effect")
	g_seekWidgetByName(self.Panel_life_tree,"Image_a_tree"):hide()
	g_seekWidgetByName(self._root,"Button_ques",handler(self,self.showrule))
	self.nodes.Panel_hell_skills:hide()
	local Panel_item_2 = g_seekWidgetByName(self.Panel_jihuo,"Panel_item_2")
	local Text_num_2 = g_seekWidgetByName(self.Panel_jihuo,"Text_num_2")
	self.item_Text_2 = Text_num_2:getPositionX()
	self.item_2 = Panel_item_2:getPositionX()
	self.heroData = self._args.heroData
	self.needstarid = self._args.needstarid
	self.aidIndex= self._args.aidIndex
	self.raceImgs = { 
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self.imagebase = {
		"ui_aidproject_48.png",
		"ui_aidproject_46.png",
		"ui_aidproject_47.png",
	}
	self.Panel_lines = {}
	self.skills = {}
	self.richtext = {}
	self.aidSkill = {}
	
	

	self.Text_nums = {}
	for i = 1,4 do
		local Text_num = g_seekWidgetByName(self.Panel_life_tree,"Text_num_"..i)
		table.insert(self.Text_nums,Text_num)

	end
	self.treeEffect = {}
	for i = 1,10 do
		local effect = g_seekWidgetByName(self.Panel_effects,"Panel_get_effect_"..i)
		table.insert(self.treeEffect,effect)

	end
	dump(self.heroData.id)
	for i=1,3 do
		self.Panel_lines[i] = g_seekWidgetByName(self.Panel_project,"Panel_line_"..i)
		self.skills[i] = g_seekWidgetByName(self.Panel_skills,"Panel_skill_"..i)
		g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):hide()

		local Panel_aid_skill_1 = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_skill_"..i)
		table.insert(self.aidSkill,Panel_aid_skill_1)
	end
	-- 
	self.Panel_hell_tree = g_seekWidgetByName(self._root,"Panel_hell_tree"):hide()
	self.Button_hell = g_seekWidgetByName(self._root,"Button_hell",handler(self,self.openTree)):hide()
	g_seekWidgetByName(self.Panel_hell_tree,"Image_a_tree"):hide()
	self.isOpenHell = false
	
	-- if self.heroData.starid >= 14 and self.heroData.star >= g_tab("TAB_GlobleValue",10388,"Value") then
	if self:isChangePageType() then
		self.Button_hell:show()
		self.index = 2
		self:chnageTree()
	end	
	self:openAid()
	-- dump("starid")
	-- dump(self.heroData)


end

function UIAidProject:chnageTree( ... )
	for i,v in ipairs(self.richtext) do
		v:removeFromParent()
	end
	if self.index == 2 then
		
		self.isOpenHell = true
		self.Panel_effects = g_seekWidgetByName(self.Panel_hell_tree,"Panel_effects")
		self.Panel_aid_effect = g_seekWidgetByName(self.Panel_hell_tree,"Panel_aid_effect")
		self.Panel_text = g_seekWidgetByName(self.Panel_hell_tree,"Panel_text")
		self.Panel_tree = g_seekWidgetByName(self.Panel_hell_tree,"Panel_tree")
		self.imagebase = {
			"ui_aidproject_53.png",
			"ui_aidproject_52.png",
			"ui_aidproject_54.png",
		}
		self.richtext = {}
		self.Text_nums = {}
		for i = 1,4 do
			local Text_num = g_seekWidgetByName(self.Panel_hell_tree,"Text_num_"..i)
			table.insert(self.Text_nums,Text_num)
		end
		self.skills = {}
		self.aidSkill = {}
		for i=1,3 do
			-- self.Panel_lines[i] = g_seekWidgetByName(self.Panel_project,"Panel_line_"..i)

			
			g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):hide()

			local Panel_aid_skill_1 = g_seekWidgetByName(self.Panel_hell_tree,"Panel_aid_skill_"..i)
			table.insert(self.aidSkill,Panel_aid_skill_1)
		end
		for i=1,4 do
			print("11111111111111[][][][]")
			self.skills[i] = g_seekWidgetByName(self.nodes.Panel_hell_skills,"Panel_skill_"..i)
		end
		self.treeEffect = {}
		for i = 1,10 do
			local effect = g_seekWidgetByName(self.Panel_effects,"Panel_get_effect_"..i)
			table.insert(self.treeEffect,effect)

		end
		self.Text_use_tips = g_seekWidgetByName	(self.nodes.Panel_hell_skills,"Text_use_tips")
		self.Text_go = g_seekWidgetByName(self.nodes.Panel_hell_skills,"Text_go",handler(self,self.selectSkill))
	else
		self.richtext = {}
		self.Panel_effects = g_seekWidgetByName(self.Panel_life_tree,"Panel_effects")
		self.Panel_aid_effect = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_effect")
		self.Panel_text = g_seekWidgetByName(self.Panel_life_tree,"Panel_text")
		self.Panel_tree = g_seekWidgetByName(self.Panel_life_tree,"Panel_tree")
		self.imagebase = {
			"ui_aidproject_48.png",
			"ui_aidproject_46.png",
			"ui_aidproject_47.png",
		}
		self.treeEffect = {}
		for i = 1,10 do
			local effect = g_seekWidgetByName(self.Panel_effects,"Panel_get_effect_"..i)
			table.insert(self.treeEffect,effect)

		end
		self.Text_nums = {}
		for i = 1,4 do
			local Text_num = g_seekWidgetByName(self.Panel_life_tree,"Text_num_"..i)
			table.insert(self.Text_nums,Text_num)
		end
		self.skills = {}
		self.aidSkill = {}
		for i=1,3 do
			-- self.Panel_lines[i] = g_seekWidgetByName(self.Panel_project,"Panel_line_"..i)

			
			g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):hide()

			local Panel_aid_skill_1 = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_skill_"..i)
			table.insert(self.aidSkill,Panel_aid_skill_1)
		end
		for i=1,3 do
			self.skills[i] = g_seekWidgetByName(self.nodes.Panel_skills,"Panel_skill_"..i)
		end
		self.Text_use_tips = g_seekWidgetByName	(self.nodes.Panel_skills,"Text_use_tips")
		self.Text_go = g_seekWidgetByName(self.nodes.Panel_skills,"Text_go",handler(self,self.selectSkill))	
	end	
	
end

function UIAidProject:showrule()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,g_tab("TAB_Describe",3324,"s_Describe_cn")})
end

-- 补完计划
function UIAidProject:openAid()
	dump("刷新数据")
	dump(self.heroData.starid)
	self.curLineId =  0
	self.curEvangelionRate = 0
	-- self.heroData = HeroCache.getHeroInfo(self.heroData.id)
	if self.heroData.starid < 14 then
		if self.heroData.starid ~= 0 and self.heroData.starid % 5 == 0 then
			self.isChangePage = 1
		else
			self.isChangePage = 0

		end
	else
		local stage = self.heroData.starid - 14
		if stage == 0 or stage % 5 == 0 then
			self.isChangePage = 1
		else
			self.isChangePage = 0

		end
	end	
			
	self.curstarid = self.heroData.starid
	-- if self.curstarid == 14 then
	-- 	self.curstarid = 14
	-- end	
	self.Button_aid:setBright(false)
	self.Button_tree:setBright(true)
	if self.isOpenHell then
		self.Button_hell:setBright(true)
	end
	self.Panel_aid_project:show()
	self.Panel_life_tree:hide()
	self.Panel_hell_tree:hide()
	self.enoughHero = nil
	self.starUpNeedHeros = nil
	self.Panel_ps = {}
	self.data = {}
	local index = 1
	if self:isChangePageType() then
		index = 2
	end	
	self.treeSkilldata = {}
	self.round = 0
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if index == v.Tree then
			if  v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then
				if not self.data[v.LineId] then
					self.data[v.LineId] = {}
				end
				
				if #v.u_Skill >= 1 then
					table.insert(self.treeSkilldata,v.u_Skill)
				end
				table.insert(self.data[v.LineId],v)
			end
		end	
		if v.StarId == self.curstarid then
			self.curEvangelionRate = v.EvangelionRate
			self.curLineId = v.LineId
			self.round = v.Round
		end
	end
	-- dump(self.data)
	-- print(g_tab("TAB_Hero",self.heroData.configid,"AidProject"))
	-- dump(self.curstarid,"curstarid")
	-- dump(self.round,"round")
	-- dump(self.curEvangelionRate,"curEvangelionRate")
	-- dump(self.isChangePage,"self.isChangePage = 1")
	if self.heroData.starid == 14 and self:isChangePageType() then
		self.curLineId = 0
	end	

	local curLineId 
	if self.curLineId == 0 then
		curLineId = 1
	else
		curLineId = self.curLineId + self.isChangePage
	end
	if self.heroData.starid == 14 and not self:isChangePageType() then
		curLineId = 3
	end	
	for i,v in ipairs(self.Panel_lines) do
		if i == curLineId then
			v:show()
		else
			v:hide()
		end
	end
	dump(curLineId)
	print("curLineId--------------",curLineId,self.curLineId)
	if self.data[curLineId] then
		table.sort(self.data[curLineId],function (a,b)
			return a.EvangelionRate < b.EvangelionRate 
		end)
	end
	local index = 0

	for i,v in ipairs(self.data[curLineId]) do
		local Line = g_seekWidgetByName(self.Panel_lines[curLineId],"Panel_p_"..i)
		local image_hall = g_seekWidgetByName(Line,"Image_hell"):hide()
		g_seekWidgetByName(Line,"Image_choose"):hide()
		local Button_tag = g_seekWidgetByName(Line,"Button_tag",handler(self,self.onLine),nil,1.0)
		Button_tag.index = i
		if self.heroData.starid == 14 then
			-- self.curEvangelionRate = self.curEvangelionRate - 1
			-- index = 1
			-- image_hall:show()
			index = 4
			if self:isChangePageType() then
				index = 0
			end
		else
			if v.EvangelionRate == self.curEvangelionRate then
				index = i	
			end
			
		end
		Button_tag:loadTextureNormal('ui_aidproject_8.png',1)
		Button_tag:loadTexturePressed('ui_aidproject_8.png',1)
		g_seekWidgetByName(Line,"Image_dark"):show()
		local Text_tag = g_seekWidgetByName(Line,"Text_tag")
		Text_tag:setString(v.s_Name)
		if v.EvangelionRate <= self.curEvangelionRate then
			g_seekWidgetByName(Line,"Image_dark"):hide()
			Button_tag:loadTextureNormal('ui_aidproject_9.png',1)
			Button_tag:loadTexturePressed('ui_aidproject_9.png',1)
			if self.heroData.starid > 14 then
				Button_tag:loadTextureNormal('ui_aidproject_56.png',1)
				Button_tag:loadTexturePressed('ui_aidproject_56.png',1)
				image_hall:show()
			end	
		end
		-- Button_tag:ignoreContentAdaptWithSize(false)
		table.insert(self.Panel_ps,Line)
	end
	print(index,"index------")
	-- dump(#self.data[curLineId])
	if index == #self.data[curLineId] - 1 then
		self.isSuccess = true
	else
		self.isSuccess = false
	end
		
	if index ~= #self.data[curLineId] then
		self:onLine({index = index + 1})
	else
		-- 每个阶段最后一个已激活
		if self.round == 3 or  self.round == 6 then
			self:onLine({index = index})
		end	

	end
	-- dump(self.isSuccess)
	local race = g_tab("TAB_Hero",self.heroData.configid,"HeroRace")
	self.Text_name:setString(g_tab("TAB_Hero",self.heroData.configid,"s_Name"))
	self.Image_camp:loadTexture(self.raceImgs[race],1)
	g_seekWidgetByName(self.Panel_aid_project,"Text_level"):setString("+"..self.round)
	g_seekWidgetByName(self.Panel_aid_project,"Text_sync_num"):setString(self.curEvangelionRate.."%")
	g_setStar(self.Panel_star,self.Panel_star_high,self.heroData.star)
	local modelid
	if self.heroData.skinid ~= 0 then
		-- skinid
		local skinid = g_tab("TAB_Skin",self.heroData.skinid,"s_ModelId")
	    modelid = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star).RoleShapesID
	    for i,v in pairs(SkinCache.skinList) do
	        if g_tab("TAB_Skin",v.configid,"HeroId") == self.heroData.configid and self.heroData.skinid == v.configid then
	            modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
	        end
	    end
	else
		local RoleShapesID = LocalData.getHeroBaseInfo(self.heroData.configid, g_tab("TAB_Hero",self.heroData.configid, 'InitialStar')).RoleShapesID
		modelid = RoleShapesID
    end
	self.Panel_hero_effect:removeAllChildren()
	self.Panel_hero_effect:stopAllActions()
	local effect = GameEffect.createEffect(self,0,modelid, nil, nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_effect)
    if self.round ~= 0 then
    	local id = 187
    	local 	round = self.round
    	if self.round	> 3 then
    		id = 246
    		round = self.round -3
    	end	

    	self.Panel_wing_effect:removeAllChildren()
	    local effect = GameEffect.createEffect(self,4,id, nil, nil, false, true)
	    effect:setScale(0.5)
	    effect:setPosition(cc.p(self.Panel_wing_effect:getContentSize().width / 2, self.Panel_wing_effect:getContentSize().height / 2 ))
	    effect:setAnimation(0,"level"..round.."_loop",true)
	    effect:addTo(self.Panel_wing_effect)
	end
end

function UIAidProject:onLine(sender)
	local curLineId 
	if self.curLineId == 0 then
		curLineId = 1
	else
		curLineId = self.curLineId + self.isChangePage
	end
	if self.heroData.starid == 14 and not self:isChangePageType() then
		curLineId = 3
	end	
	local data = self.data[curLineId]
	dump(self.curLineId )
	if self.Panel_ps[self.selectItem] then
		g_seekWidgetByName(self.Panel_ps[self.selectItem],"Image_choose"):hide()
	end
	-- self.Text_tips:setString(string.format(g_getStrById(3312),data[sender.index].s_Name))
	-- self.destip 
	-- if self.destip then
	-- 	self.destip:setString(string.format(g_getStrById(3312),data[sender.index].s_Name))
	-- else
	-- 	self.destip = g_createRichLabelByCopy(self.Text_tips,string.format(g_getStrById(3312),data[sender.index].s_Name))
	-- end
	self.Panel_skills:hide()
	self.nodes.Panel_hell_skills:hide()
	self.Text_tips:setString(string.format(g_getStrById(3312),data[sender.index].s_Name))
	g_seekWidgetByName(self.Panel_ps[sender.index],"Image_choose"):show()
	self.selectItem = sender.index
	dump(data[sender.index].u_Skill)
	if #data[sender.index].u_Skill >= 1 then
		self.nodes.ListView_atts:hide()
		self.Panel_skills:show()
		self.nodes.Panel_hell_skills:hide()
		if self:isChangePageType() then
			self.Panel_skills:hide()
			self.nodes.Panel_hell_skills:show()
		end	
		self.Panel_basic_att:hide()
		for i,v in ipairs(self.skills) do
			for m,n in ipairs(v:getChildren())do
				if n:getName() ~= "Image_new" then
					n:hide()
				else
		            if i == 4 and self.curstarid >= 18 then 
		            	n:show()
					    n:setZOrder(9)
                    else
                       n:hide()
			        end 
					
				end
			end
			-- v:removeAllChildren()
			local skillIcon =  g_tab("TAB_Skill",data[sender.index].u_Skill[i])
			-- local Icon = g_seekWidgetByName(v,"Image_black"):hide()
			local lv = 1
			-- if self.heroData.starid > 14 and  data[sender.index].EvangelionRate <= self.curEvangelionRate  then
			-- 	lv = 2
			-- end	
			if self.index == 2 then
				lv = 2
			end
			local skill = Skill:create({skillId = skillIcon.GroupID,lv = lv,isHide = 0, isLock = isLock,isShowlv = true })

            v:addChild(skill)

			if data[sender.index].EvangelionRate <= self.curEvangelionRate then
				skill.Image_selected:hide()
				-- g_seekWidgetByName(v,"Image_lock"):hide()
				self.Text_go:show()
				self.Text_use_tips:hide()
			else
				skill.Image_selected:show()
				self.Text_go:hide()
				self.Text_use_tips:show()
				-- g_seekWidgetByName(v,"Image_lock"):hide()
			end
			print(self.curEvangelionRate,"self.curEvangelionRate",data[sender.index].EvangelionRate)
			if self.heroData.starid > 14 then
				if i == 4 then
					if data[sender.index].EvangelionRate < self.curEvangelionRate then
		            	skill.Image_selected:show()
		            else
		            	skill.Image_selected:hide()
		            end	
	            else
	            	skill.Image_selected:hide()	
	            end	
			end	
		end
	else
		self.nodes.ListView_atts:show()
		self.nodes.ListView_atts:removeAllChildren()
		self.nodes.ListView_atts:stopAllActions()
		self.Panel_skills:hide()
		self.Panel_basic_att:show()
		for i,v in ipairs(data[sender.index].u_Attribute) do
			local att = self.Panel_basic_att:clone()
			local Text_basic_name = g_seekWidgetByName(att,"Text_basic_name")
			Text_basic_name:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
			local Text_basic_num = g_seekWidgetByName(att,"Text_basic_num"):hide()
			local attstr = 0
			if g_tab("TAB_Attribute",v[1],"Percent")  == 1 then
			 	if v[1] == 22 then
					attstr = (v[2] / 10000) * (self:getElevateStar().RacialLifeMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().LifeMultiple / 10000)
				elseif v[1] == 23 then
					attstr = (v[2] / 10000)* (self:getElevateStar().RacialAttMultiple / 10000 ) * self.heroData.lv * (self:getBreakThrough().AtkMultiple / 10000)
				else
					attstr = (v[2] / 10000) * self.heroData.lv
				end
			end

			-- g_createRichLabelByCopy(Text_basic_name,string.format(g_getStrById(3303 + v[1] - 21),g_getBigNumString(self:getAttribute(17 +  v[1] - 21)),g_getBigNumString(math.floor(attstr))))
			g_createRichLabelByCopy(Text_basic_name,string.format(g_getStrById(3303 + v[1] - 21),(math.floor(v[2])) ,(math.floor(attstr))))
			local att_icon = g_seekWidgetByName(att,"Image_att_type")
			local sizewidth = Text_basic_num:getContentSize().width + Text_basic_name:getContentSize().width + att_icon:getContentSize().width
			att:setContentSize(sizewidth,att:getContentSize().height)
			g_loadTextureByCode(att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
			self.nodes.ListView_atts:pushBackCustomItem(att)
		end
	end
	-- if self.heroData.starid == 14 then
	-- 	self.curstarid = self.curstarid - 1
	-- end	
	dump(self.curstarid)
	print(data[sender.index].StarId)
	-- dump(data[sender.index])
	print( data[sender.index].StarId , (self.curstarid or 0) + 1)
	print(data[sender.index].EvangelionRate,self.curEvangelionRate)
	if  data[sender.index].StarId ==  (self.curstarid or 0) + 1 then
		self.Panel_jihuo:show()
		self.Panel_yijihuo:hide()
		self.Text_notice:hide()
		local hero = {}
		local Panel_item1 = g_seekWidgetByName(self.Panel_jihuo,"Panel_item_1"):hide()
		self.Text_num_1 = g_seekWidgetByName(self.Panel_jihuo,"Text_num_1")
		local item1 = data[sender.index].u_Consume1[1]
		-- local nitem1 = nil
		local nitem2 = nil
		self.nitem1 = nil
		if item1 then
			Panel_item1:show()
			self.nitem1 = G_ItemAll:icon({configid = self.heroData.configid, netData = {star = item1[2]}})
			self.nitem1.needNum = item1[3]
		    Panel_item1:addChild(self.nitem1)
		    Panel_item1.needRace = item1[1]
		    Panel_item1.star = item1[2]
		    Panel_item1.needNum = item1[3]
		    self.Text_num_1.needNum = item1[3]
		    self.nitem1:setGray()
		    -- HeroCache.aidreddot, 1, self.heroData
		    self:addReddot(self.__cname, Panel_item1, -10, -6, HeroCache.aidreddot, 1,  self.heroData)
			self:showReddot()
		    UIBase:addTouchEventListenerWithType(Panel_item1,handler(self,self.selectHero))
	    else
	    	self:remReddot(Panel_item1)
	    end
    	self.prop = {}
		local Panel_item2 = g_seekWidgetByName(self.Panel_jihuo,"Panel_item_2")
		self.Text_num_2 = g_seekWidgetByName(self.Panel_jihuo,"Text_num_2")
		local item2 =  data[sender.index].u_Consume2[1]
		if item2 then
			nitem2 = G_ItemAll:icon({configid = item2[1],netData = {configid = item2[1]}})
		    Panel_item2:addChild(nitem2)
		    g_showItemTips(Panel_item2,{configid =  item2[1]})
		    self.prop.configid = item2[1]
	    	self.prop.count = item2[2]
	    end
	    -- g_gray(self.Button_jihuo)
	    
	    self.Itemenough = self:isItemenough(self.prop,self.Text_num_2)
	    self:drawStarHeroNum()
	    if not Panel_item1:isVisible() then
	    	self.Text_num_1:hide()
    		Panel_item2:setPositionX(self.item_2 - Panel_item2:getContentSize().width / 2)
    		self.Text_num_2:setPositionX(self.item_Text_2 - Panel_item2:getContentSize().width / 2)
    	else
    		Panel_item2:setPositionX(self.item_2)
    		self.Text_num_2:setPositionX(self.item_Text_2)
    		self.Text_num_1:show()
    	end

    	
	elseif data[sender.index].EvangelionRate <= self.curEvangelionRate then
		self.Panel_jihuo:hide()
		self.Panel_yijihuo:show()
		self.Text_notice:hide()
		self.Text_words:setString(data[sender.index].s_Des)
	else
		-- self.Panel_skills:hide()
		self.Panel_jihuo:hide()
		self.Panel_yijihuo:hide()
		self.Text_notice:show()
		
		-- self.Text_words:setFontSize(20)
	end

end
function UIAidProject:setStarUpNeedHeros(data)
	self.starUpNeedHeros = data
	dump(data)
end

function UIAidProject:drawStarHeroNum(sender)
	if self.nitem1 then
		if self.starUpNeedHeros and self.enoughHero and self.enoughHero == #self.starUpNeedHeros[1] then
			self.nitem1:setdisGray()
			self.isHeroenough = true
			self.Text_num_1:setColor(cc.c3b(255,255,255))
		else
			self.nitem1:setGray()
			self.isHeroenough = false
			self.Text_num_1:setColor(cc.c3b(255,0,0))
		end
		if self.starUpNeedHeros then
			self.Text_num_1:setString(g_getBigNumString(#self.starUpNeedHeros[1] or 0)  .. "/".. g_getBigNumString(self.nitem1.needNum))
		else
			self.Text_num_1:setString(g_getBigNumString( 0)  .. "/".. g_getBigNumString(self.nitem1.needNum))
		end
	else
		self.isHeroenough = true
	end
	
	if self.isHeroenough and self.Itemenough  then
		g_disGray(self.Button_jihuo)
	else
		g_gray(self.Button_jihuo)
	end
end

function UIAidProject:selectHero(sender)
	self.enoughHero = sender.needNum
	local race = g_tab("TAB_Hero",self.heroData.configid,"HeroRace")
	local heroData = {}
	heroData[1] = {}
	if self.starUpNeedHeros and self.starUpNeedHeros[1] then
		heroData[1] = self.starUpNeedHeros[1]

	end
	g_openDlgWithName("UIMyHeroUp",nil,{needRace = sender.needRace,needStar = sender.star,needNum = sender.needNum,heroData = self.heroData,index = 1,selectDatas = heroData,from = "UIAidProject"})
end

function UIAidProject:selectSkill()
	g_openDlgWithName("UIAidProjectSkill",DlgManager._tips,{heroData = self.heroData,needstarid = self.needstarid, index = self.aidIndex})
end

function UIAidProject:jihuo()
	g_gray(self.Button_jihuo)
	local reader = hero_pb.MSG_HERO_AID_REQ()
	reader.hero_id =  self.heroData.id
	dump(self.nitem1)
	if  self.nitem1 then
		local cost = reader.cost:add()
		for i,v in ipairs(self.starUpNeedHeros[1]) do
			local costdata = cost.costdata:add()
			costdata.ctype = 1
			costdata.id = v.id
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AID_REQ,reader)
end

function UIAidProject:isItemenough(needItem,text)
	local count = ItemCache.getItemCount(needItem.configid)
	text:setString(g_getBigNumString(count) .. "/".. g_getBigNumString(needItem.count))
	if count >= needItem.count then
		text:setColor(cc.c3b(255,255,255))
		return true
	else
		text:setColor(cc.c3b(255,0,0))
		return false
	end
end

-- 生命之树
function UIAidProject:openTree(sender)
	local index = 1
	if sender == self.Button_tree then
		self.Button_aid:setBright(true)
		self.Button_tree:setBright(false)
		self.Button_hell:setBright(true)
		self.Panel_aid_project:hide()
		self.Panel_life_tree:show()
		self.Panel_hell_tree:hide()
		self.isOpenHell = false
	else
		self.isOpenHell = true
		self.Panel_aid_project:hide()
		self.Button_aid:setBright(true)
		self.Button_tree:setBright(true)
		self.Button_hell:setBright(false)
		self.Panel_life_tree:hide()
		self.Panel_hell_tree:show()
		index = 2
	end	
	self.index = index
	self:chnageTree()
	self.data = {}
	
	self.treeSkilldata = {}
	self.round = 0
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if index == v.Tree then
			if  v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then
				if not self.data[v.LineId] then
					self.data[v.LineId] = {}
				end
				
				if #v.u_Skill >= 1 then
					table.insert(self.treeSkilldata,v.u_Skill)
				end
				table.insert(self.data[v.LineId],v)
			end
		end	
		if self:isChangePageType() and self.index == 1 then
			if v.StarId == 14 then
				self.curEvangelionRate = v.EvangelionRate
				self.curLineId = v.LineId
				self.round = v.Round
			end
		else	
			if v.StarId == self.curstarid then
				self.curEvangelionRate = v.EvangelionRate
				self.curLineId = v.LineId
				self.round = v.Round
			end
		end	
	end
	if self.heroData.starid ==14 and index == 2 then
		self.curLineId = 0 
	end	
	-- if self.isOpenHell then
	-- 	self.Button_hell:setBright(false)
	-- 	self.Panel_life_tree:hide()
	-- 	self.Panel_hell_tree:show()
	-- end	
	
	-- self.upatt = {}
	g_seekWidgetByName(self.Panel_text,"Text_level"):setString("+"..self.round)
	g_seekWidgetByName(self.Panel_text,"Text_sync_num"):setString(self.curEvangelionRate .."%")
	-- self.treePower = {}
	-- dump(self.isChangePage)
	-- print(debug.track)
	print(self.curEvangelionRate,self.curstarid,self.curLineId,"self.curEvangelionRate")
	self.Panel_aid_effect:removeAllChildren()
	self.Panel_aid_effect:stopAllActions()
	local effect  = GameEffect.createEffect(self,4,185,nil,nil,false,false)
    effect:addTo(self.Panel_aid_effect)
	effect:setPosition(self.Panel_aid_effect:getContentSize().width -32 ,self.Panel_aid_effect:getContentSize().height + 24)
	effect.effect:setAnimation(0,"animation2",false)
	dump(self.curLineId + self.isChangePage)
	-- if self.curLineId + self.isChangePage ~= 0 then
		-- self:drawTree()
	-- else
		self:drawTree()
		-- self:treeInfo({0,0,0,0})
		-- self:playEffect(1)
	-- end
end

function UIAidProject:drawTree()
	dump("drawtree")
	local line
	local Image_base
	local att = 0
	local def = 0
	self.skillShow = {}

	self.attData = {}
	self.upatt = {}
	self.playindex = {1,2,3,4,5,1,6,7,8,5,1,9,10,5}
	local curLineId = self.curLineId
	dump(curLineId)

	-- for i=1,3 do
	-- 	local line = g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):hide()
	-- 	g_seekWidgetByName(line,"Image_base"):hide()
	-- end
	for i = 1,#self.data do
		if i <= curLineId then
			local data = self.data[i]
			local line = g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):show()
			local Image_base = g_seekWidgetByName(line,"Image_base")
			Image_base:loadTexture(self.imagebase[i],1)			
			self:computAttr(data[1].u_Attribute)
			for j = 2,#self.data[i] do
				if i < curLineId then
					local jihuo = g_seekWidgetByName(line,"Panel_jihuo_"..(j - 1)):show()
					if j == #data then
						local Image_light = g_seekWidgetByName(jihuo,"Image_light")
						Image_light:loadTexture(self.imagebase[i],1)
						table.insert(self.skillShow,true)
					end
					self:computAttr(data[j].u_Attribute)
				elseif i == curLineId and data[j].EvangelionRate <= self.curEvangelionRate then
					local jihuo = g_seekWidgetByName(line,"Panel_jihuo_"..(j-1)):show()
					if j == #data then
						-- dump("点亮")
						local Image_light = g_seekWidgetByName(jihuo,"Image_light")
						Image_light:loadTexture(self.imagebase[i],1)
						table.insert(self.skillShow,true)
					end
					self:computAttr(data[j].u_Attribute)			
				else
					g_seekWidgetByName(line,"Panel_jihuo_"..(j - 1)):hide()
				end
			end
		end
	end
	if self.heroData.starid < 14 and self.index == 1 then
		self:playEffect(self.heroData.starid + 1)
	end
	if self:isChangePageType() and self.heroData.starid <28 and self.index == 2 then
		self:playEffect(self.heroData.starid -14 + 1)
		-- print()
		print("11111111111111")
	end
	self:treeInfo(self.attData)
end

function UIAidProject:playEffect(index)
	dump(index,self.playindex[index])
	print(debug.traceback())
	if index >= 2 then
		self.treeEffect[self.playindex[index - 1]]:removeAllChildren()
	end
	self.treeEffect[self.playindex[index]]:removeAllChildren()
	self:stopAllActions()
	local effect  = GameEffect.createEffect(self,4,185,nil,nil,false,false)
    effect:addTo(self.treeEffect[self.playindex[index]])
	effect:setPosition(self.treeEffect[self.playindex[index]]:getContentSize().width/2,self.treeEffect[self.playindex[index]]:getContentSize().height/2)
	effect.effect:setAnimation(0,"animation",true)


end

function UIAidProject:computAttr(attribute)
	-- dump(starid)
	-- dump(attribute)
	for i,v in ipairs(attribute) do
		local att = g_tab('TAB_Attribute', v[1])
		if not self.attData[v[1] - 21] then
			self.attData[v[1] - 21] = 0
		end
		if not self.upatt[v[1]-21] then
			self.upatt[v[1] - 21] = 0
		end
		if att.Percent == 1 then
			if v[1] == 22 then
				self.upatt[v[1] - 21] = v[2] + self.upatt[v[1] - 21]
				-- self.attData[v[1] - 21] = (v[2] / 10000) * (self:getElevateStar().RacialLifeMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().LifeMultiple / 10000) + self.attData[v[1] - 21]
			elseif v[1] == 23 then
				-- self.attData[v[1] - 21] = (v[2] / 10000)  * (self:getElevateStar().RacialAttMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().AtkMultiple / 10000 ) + self.attData[v[1] - 21]
				self.upatt[v[1] - 21] = v[2] + self.upatt[v[1] - 21]
			else
				-- self.attData[v[1] - 21] = (v[2] / 10000) * self.heroData.lv + self.attData[v[1] - 21]
				self.upatt[v[1] - 21] = v[2] + self.upatt[v[1] - 21]
			end
		end
	end
end

function UIAidProject:getElevateStar()
	for i,v in ipairs(g_tabSrc("TAB_ElevateStar")) do
		if g_tab("TAB_Hero",self.heroData.configid,"StarID") == v.StarID and self.heroData.star == v.StarLevel then
			return v
		end
	end
end

function UIAidProject:getBreakThrough()
	for i,v in ipairs(g_tabSrc("TAB_BreakThrough")) do
		if g_tab("TAB_Hero",self.heroData.configid,"BreakID") and v.BreakLv == self.heroData.breaklv then
			return v
		end
	end
end

function UIAidProject:treeInfo(treePower)
	dump(self.upatt)
	for i,v in ipairs(self.Text_nums) do
		-- local curatt = g_getBigNumString(math.floor(treePower[i] or 0))
		-- dump(self.upatt[i]) 
		-- dump(self:getElevateStar().RacialLifeMultiple)
		-- dump(self:getBreakThrough().LifeMultiple)
		v:hide()
		local curatt
		if i == 1 then
			curatt = ((self.upatt[i] or 0) / 10000) * (self:getElevateStar().RacialLifeMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().LifeMultiple / 10000 ) 
		elseif i == 2 then
			curatt = ((self.upatt[i] or 0)/ 10000) * (self:getElevateStar().RacialAttMultiple / 10000) * self.heroData.lv * (self:getBreakThrough().AtkMultiple / 10000 ) 
		else
			curatt = ((self.upatt[i] or 0) / 10000) * self.heroData.lv
		end
		if not self.richtext[i] then
			self.richtext[i] = g_createRichLabelByCopy(v,string.format(g_getStrById(3303 + i),( math.floor(self.upatt[i] or 0) ),(math.floor(curatt)) ))
		else
			self.richtext[i]:setString(string.format(g_getStrById(3303 + i),( math.floor(self.upatt[i] or 0) ),math.floor(curatt) ))
		end
	end
	local k = 3
	if self.index == 2 then
		k = 4
	end	
	-- print(self.heroData.starid,"self.heroData.starid")
	for i,v in ipairs(self.aidSkill) do
		for j=1,k do
			local Text_aid_no
			local Text_aid_skill
			local Panel_skill = g_seekWidgetByName(v,"Panel_skill_"..j)
			Panel_skill:removeAllChildren()
			local skillIcon =  g_tab("TAB_Skill",self.treeSkilldata[i][j])
			local isLock = 0
			if self:isChangePageType() and j<= 3 then
				-- isLock = 0
			end
			local lv = 1
			-- if self.heroData.starid > 14 and self.skillShow and #self.skillShow >= i  then
			-- 	lv = 2
			-- end	
			if self.index == 2 then
				lv = 2
			end
			local skill = Skill:create({skillId = skillIcon.GroupID,lv = lv,isLock = isLock,isHide = 0,isShowlv = true})
            Panel_skill:addChild(skill)
			if self.skillShow and #self.skillShow >= i then
				skill.Image_selected:hide()
				Text_aid_no = g_seekWidgetByName(v,"Text_aid_no"):hide()
				Text_aid_skill =g_seekWidgetByName(v,"Text_aid_skill"):show()
			else
				skill.Image_selected:show()
				Text_aid_no = g_seekWidgetByName(v,"Text_aid_no"):show()
				Text_aid_skill = g_seekWidgetByName(v,"Text_aid_skill"):hide()
			end
			if self:isChangePageType() and j<= 3 then
				g_seekWidgetByName(Panel_skill,"Image_selected"):hide()
			end
			
			Text_aid_no:setString(string.format(g_getStrById(3302),i))
			Text_aid_skill:setString(string.format(g_getStrById(3301),i))

		end
	end
end

function UIAidProject:getAttribute(id)
	for i,v in ipairs(self.heroData.attribute) do
		if v.id == id then
			return v.value
		end
	end
end

function UIAidProject:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_AID_RESP then
		dump("++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++")
		printLog(reader)
		if reader.returncode == 0 then
			if self:isChangePageType() then
				self.Button_hell:show()
				self.index = 2
			end	
			self:chnageTree()

			if self.isSuccess then
				g_openDlgWithName("UIAidProjectSuccess",DlgManager._border,{heroData = self.heroData})
				g_manager:find("UIMyHero"):drawGiftAid()
				g_disGray(self.Button_jihuo)
				self.award = reader
				self:openAid()
			else
				self:drawTree()
				local effect = GameEffect.createEffect(self,4,184,nil,handler(self,self.palyer_yijihuo),false,true)
				effect:setScale(1.2)
			    effect:setPosition(cc.p(self.Panel_wing_effect:getContentSize().width / 2, self.Panel_wing_effect:getContentSize().height / 2 + 25))
			    effect:setAnimation(0,"animation",false)
			    effect:addTo(self.Panel_wing_effect)
			end

			-- if self.heroData.starid >= 14 and self.heroData.star >= g_tab("TAB_GlobleValue",10388,"Value") then
			
		end
	elseif msgId == msg_pb.MSGID_HERO_AID_ADD_PROPERTY_RESP then
		printLog("++++++++++++++++++++++++++++++属性+++++++++++++++++++++++++++++++")
		printLog(reader)
	end
end

function UIAidProject:isChangePageType( ... )
	return self.heroData.starid >= 14 and self.heroData.star >= g_tab("TAB_GlobleValue",10388,"Value")
end

function UIAidProject:showRewards()
	if self.award.award and #self.award.award >= 1 then
		g_award(self.award)
	end
	self.award = nil
end

function UIAidProject:palyer_yijihuo()
	g_disGray(self.Button_jihuo)
	g_openDlgWithName("UIAidProjectWin",DlgManager._ui,{heroData = self.heroData})
	self:delayFunc(function ()
		self:openAid()
	end)
end




return UIAidProject