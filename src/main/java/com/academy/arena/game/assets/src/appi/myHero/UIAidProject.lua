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
	self.Panel_tree = g_seekWidgetByName(self.Panel_life_tree,"Panel_tree")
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
	self.Panel_text = g_seekWidgetByName(self.Panel_life_tree,"Panel_text")
	self.Text_go = g_seekWidgetByName(self.Panel_aid_project,"Text_go",handler(self,self.selectSkill))
	self.Text_tips = g_seekWidgetByName(self.Panel_aid_project,"Text_tips")
	self.Text_use_tips = g_seekWidgetByName(self.Panel_aid_project,"Text_use_tips")
	self.Text_sync = g_seekWidgetByName(self.Panel_aid_project,"Text_sync")
	self.Panel_effects = g_seekWidgetByName(self.Panel_life_tree,"Panel_effects")
	self.Panel_aid_effect = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_effect")
	self.Panel_bg_effect = g_seekWidgetByName(self.Panel_aid_project,"Panel_bg_effect"):hide()
	self.Panel_wing_effect = g_seekWidgetByName(self.Panel_aid_project,"Panel_wing_effect")
	g_seekWidgetByName(self.Panel_life_tree,"Image_a_tree"):hide()
	g_seekWidgetByName(self._root,"Button_ques",handler(self,self.showrule))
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
	
	for i=1,3 do
		self.Panel_lines[i] = g_seekWidgetByName(self.Panel_project,"Panel_line_"..i)
		self.skills[i] = g_seekWidgetByName(self.Panel_skills,"Panel_skill_"..i)
		g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):hide()

		local Panel_aid_skill_1 = g_seekWidgetByName(self.Panel_life_tree,"Panel_aid_skill_"..i)
		table.insert(self.aidSkill,Panel_aid_skill_1)
	end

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
	self:openAid()
	-- dump("starid")
	dump(self.heroData)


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

	if self.heroData.starid ~= 0 and self.heroData.starid % 5 == 0 then
		self.isChangePage = 1
	else
		self.isChangePage = 0

	end
	self.curstarid = self.heroData.starid
	self.Button_aid:setBright(false)
	self.Button_tree:setBright(true)
	self.Panel_aid_project:show()
	self.Panel_life_tree:hide()
	self.enoughHero = nil
	self.starUpNeedHeros = nil
	self.Panel_ps = {}
	self.data = {}
	self.treeSkilldata = {}
	self.round = 0
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if  v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then
			if not self.data[v.LineId] then
				self.data[v.LineId] = {}
			end
			if v.StarId == self.curstarid then
				self.curEvangelionRate = v.EvangelionRate
				self.curLineId = v.LineId
				self.round = v.Round
			end
			if #v.u_Skill >= 1 then
				table.insert(self.treeSkilldata,v.u_Skill)
			end
			table.insert(self.data[v.LineId],v)
		end
	end
	-- dump(self.curLineId,"LineId")
	-- dump(self.round,"round")
	-- dump(self.curEvangelionRate,"curEvangelionRate")
	-- dump(self.isChangePage,"self.isChangePage = 1")
	local curLineId 
	if self.curLineId == 0 then
		curLineId = 1
	else
		curLineId = self.curLineId + self.isChangePage
	end
	for i,v in ipairs(self.Panel_lines) do
		if i == curLineId then
			v:show()
		else
			v:hide()
		end
	end
	if self.data[curLineId] then
		table.sort(self.data[curLineId],function (a,b)
			return a.EvangelionRate < b.EvangelionRate 
		end)
	end
	local index = 0
	for i,v in ipairs(self.data[curLineId]) do
		local Line = g_seekWidgetByName(self.Panel_lines[curLineId],"Panel_p_"..i)
		g_seekWidgetByName(Line,"Image_choose"):hide()
		local Button_tag = g_seekWidgetByName(Line,"Button_tag",handler(self,self.onLine),nil,1.0)
		Button_tag.index = i
		if v.EvangelionRate == self.curEvangelionRate then
			index = i
		end

		if v.EvangelionRate <= self.curEvangelionRate then
			g_seekWidgetByName(Line,"Image_dark"):hide()
			Button_tag:loadTextureNormal('ui_aidproject_9.png',1)
			Button_tag:loadTexturePressed('ui_aidproject_9.png',1)
		end
		-- Button_tag:ignoreContentAdaptWithSize(false)
		table.insert(self.Panel_ps,Line)
	end
	-- dump(index,"index")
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
		if self.round == 3 then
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
	        if g_tab("TAB_Skin",v.configid,"HeroId") == self.heroData.configid then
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
    	self.Panel_wing_effect:removeAllChildren()
	    local effect = GameEffect.createEffect(self,4,187, nil, nil, false, true)
	    effect:setScale(0.5)
	    effect:setPosition(cc.p(self.Panel_wing_effect:getContentSize().width / 2, self.Panel_wing_effect:getContentSize().height / 2 ))
	    effect:setAnimation(0,"level"..self.round.."_loop",true)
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
	local data = self.data[curLineId]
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
	self.Text_tips:setString(string.format(g_getStrById(3312),data[sender.index].s_Name))
	g_seekWidgetByName(self.Panel_ps[sender.index],"Image_choose"):show()
	self.selectItem = sender.index
	if #data[sender.index].u_Skill >= 1 then
		self.nodes.ListView_atts:hide()
		self.Panel_skills:show()
		self.Panel_basic_att:hide()
		for i,v in ipairs(self.skills) do
			v:removeAllChildren()
			local skillIcon =  g_tab("TAB_Skill",data[sender.index].u_Skill[i])
			-- local Icon = g_seekWidgetByName(v,"Image_black"):hide()
			local skill = Skill:create({skillId = skillIcon.GroupID,lv = 1,isHide = 0, isLock = 0,isShowlv = true })
            v:addChild(skill)
			if data[sender.index].EvangelionRate <= self.curEvangelionRate then
				skill.nodes.Image_selected:hide()
				-- g_seekWidgetByName(v,"Image_lock"):hide()
				self.Text_go:show()
				self.Text_use_tips:hide()
			else
				skill.nodes.Image_selected:show()
				self.Text_go:hide()
				self.Text_use_tips:show()
				-- g_seekWidgetByName(v,"Image_lock"):hide()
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
function UIAidProject:openTree()
	self.Button_aid:setBright(true)
	self.Button_tree:setBright(false)
	self.Panel_aid_project:hide()
	self.Panel_life_tree:show()
	-- self.upatt = {}
	g_seekWidgetByName(self.Panel_text,"Text_level"):setString("+"..self.round)
	g_seekWidgetByName(self.Panel_text,"Text_sync_num"):setString(self.curEvangelionRate .."%")
	-- self.treePower = {}
	-- dump(self.isChangePage)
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
	for i = 1,#self.data do
		if i <= curLineId then
			local data = self.data[i]
			line = g_seekWidgetByName(self.Panel_tree,"Panel_line_"..i):show()
			Image_base = g_seekWidgetByName(line,"Image_base")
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
	if self.heroData.starid < 14 then
		self:playEffect(self.heroData.starid + 1)
	end
	dump(self.heroData.starid)
	dump(self.upatt)
	self:treeInfo(self.attData)
end

function UIAidProject:playEffect(index)
	dump(index)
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
	dump(attribute)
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
	for i,v in ipairs(self.aidSkill) do
		for j=1,3 do
			local Text_aid_no
			local Text_aid_skill
			local Panel_skill = g_seekWidgetByName(v,"Panel_skill_"..j)
			Panel_skill:removeAllChildren()
			local skillIcon =  g_tab("TAB_Skill",self.treeSkilldata[i][j])
			local skill = Skill:create({skillId = skillIcon.GroupID,lv = 1,isLock = 0,isHide = 0,isShowlv = true})
            Panel_skill:addChild(skill)
			if self.skillShow and #self.skillShow >= i then
				skill.nodes.Image_selected:hide()
				Text_aid_no = g_seekWidgetByName(v,"Text_aid_no"):hide()
				Text_aid_skill =g_seekWidgetByName(v,"Text_aid_skill"):show()
			else
				skill.nodes.Image_selected:show()
				Text_aid_no = g_seekWidgetByName(v,"Text_aid_no"):show()
				Text_aid_skill = g_seekWidgetByName(v,"Text_aid_skill"):hide()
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
		end
	elseif msgId == msg_pb.MSGID_HERO_AID_ADD_PROPERTY_RESP then
		printLog("++++++++++++++++++++++++++++++属性+++++++++++++++++++++++++++++++")
		printLog(reader)
	end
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