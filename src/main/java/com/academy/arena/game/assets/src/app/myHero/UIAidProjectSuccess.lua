local UIAidProjectSuccess = class("UIAidProjectSuccess",UIBase)
function UIAidProjectSuccess:onInit()
	self.csbPath = "res/ccs/UIAidProjectSuccess.csb"
	self:createNode()
	self.Text_1 = g_seekWidgetByName(self._root,"Text_1")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.heroData = self._args.heroData
	-- dump(self.heroData)
	self.skills = {}
	if self.heroData.starid > 14 then
		self.nodes.Panel_four_skill:show()
		self.nodes.Panel_three_skill:hide()
		for i = 1,4 do
			local skill = g_seekWidgetByName(self.nodes.Panel_four_skill,"Panel_skill_"..i)
			table.insert(self.skills,skill)
		end
	else
		self.nodes.Panel_four_skill:hide()
		self.nodes.Panel_three_skill:show()
		for i = 1,3 do
			local skill = g_seekWidgetByName(self.nodes.Panel_three_skill,"Panel_skill_"..i)
			table.insert(self.skills,skill)
		end
	end	
	

	self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
	self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	self.Panel_title_effect = g_seekWidgetByName(self._root,"Panel_title_effect")
	-- self.image = g_seekWidgetByName(self._root,"Image_3"):hide()
	self.Panel_down = g_seekWidgetByName(self._root,"Panel_down"):hide()
	self.Panel_go_effect = g_seekWidgetByName(self._root,"Panel_go_effect")
	

	self:drawUI()
end

function UIAidProjectSuccess:drawUI()

	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") and v.StarId == self.heroData.starid then
			self.skillData = v.u_Skill
			self.round = v.Round
		end
	end
	dump(self.skillData)
	local 	id = 187
	local 	round = 1
	if self.round > 3 then
		id = 246
		round = self.round - 3
	else
		round = self.round
	end	
	local lichang = GameEffect.createEffect(self,4,188, nil,  function(event)
		local brid = GameEffect.createEffect(self,4,id, nil, handler(self,self.loopbrid))
	    brid:setScale(0.5)
	    brid:setPosition(cc.p(self.Panel_effect:getContentSize().width / 2, self.Panel_effect:getContentSize().height / 2 - 40))
	    brid:setAnimation(0,"level"..round.."_start",false)
	    brid:addTo(self.Panel_effect)

		end)
    lichang:setScale(0.5)
    lichang:setPosition(cc.p(self.Panel_go_effect:getContentSize().width / 2, self.Panel_go_effect:getContentSize().height / 2))
    lichang:setAnimation(0,"animation_1",false)
    lichang:addTo(self.Panel_go_effect)
    local modelid
    if self.heroData.skinid ~= 0 then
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
	local effect = GameEffect.createEffect(self,0,modelid, nil,nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_effect)
    self.Text_1:setString(string.format(g_getStrById(3298),self.round))
	for i,v in ipairs(self.skills) do
		local skillIcon =  g_tab("TAB_Skill",self.skillData[i])
		local lv = 1
		if self.round > 3 then
			lv = 2
		end	
		local skill = Skill:create({skillId = skillIcon.GroupID,lv = lv,isHide = true })
        v:addChild(skill)
	end
end


function UIAidProjectSuccess:loopbrid(event)
	-- self.Panel_effect:stopAllActions()
	-- self.Panel_effect:removeAllChildren()
	local 	id = 187
	 local round = self.round
    
	if round > 3 then
		id = 246
		round = self.round - 3
	end	
	local brid = GameEffect.createEffect(self,4,id, nil,handler(self,self.showAll),false,false)
    brid:setScale(0.5)
    brid:setPosition(cc.p(self.Panel_effect:getContentSize().width / 2, self.Panel_effect:getContentSize().height / 2 - 40))
   
    brid:setAnimation(0,"level"..round.."_loop",true)
    brid:addTo(self.Panel_effect)
	self.Panel_down:show()
	if self.heroData.starid > 14 then
		self.nodes.Panel_four_skill:show()
		self.nodes.Panel_three_skill:hide()
	else
		self.nodes.Panel_four_skill:hide()
		self.nodes.Panel_three_skill:show()
	end	
   local effect = GameEffect.createEffect(self,4,188,nil,false,false)
    -- brid:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_title_effect:getContentSize().width / 2, self.Panel_title_effect:getContentSize().height / 2 - 40))
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.Panel_title_effect)
    self._actions:play("open_action",false)


end

function UIAidProjectSuccess:onExit()
	g_manager:find("UIAidProject"):showRewards()
end

function UIAidProjectSuccess:showAll(event)
	 self.Panel_down:show()

end


return UIAidProjectSuccess