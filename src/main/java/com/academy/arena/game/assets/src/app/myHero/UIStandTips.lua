local UIStandTips = class("UIStandTips",UIBase)

function UIStandTips:onInit()
	display.loadSpriteFrames(g_getdecode("res/plist/UIMagic.plist"),g_getdecode("res/plist/UIMagic.png"))
	display.removeSpriteFrames(g_getdecode("res/plist/UIStand.plist"),g_getdecode("res/plist/UIStand.png"))
	display.loadSpriteFrames(g_getdecode("res/plist/UIStand.plist"),g_getdecode("res/plist/UIStand.png"))
	self.csbPath = "res/ccs/UIStand.csb"
	self:createNode()
	self.heroStandDate = self._args.heroStandDate
	self.standData = self._args.standData
	self.heroData = self._args.heroData
	self.StandGradeData = g_tabSrc("TAB_StandGrade")
	if self.heroStandDate and  self.heroStandDate.grade then
		self.curgradeInfo = self:getSkillorGradeInfo(self.heroStandDate.grade)
	else
		self.curgradeInfo = self:getSkillorGradeInfo(0)
	end
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_standdevelop = g_seekWidgetByName(self._root,"Button_standdevelop")
	self.Button_standup = g_seekWidgetByName(self._root,"Button_standup")
	self.Button_standinformation = g_seekWidgetByName(self._root,"Button_standinformation",handler(self,self.openEvolutionAtt))
	self.Panel_stand_effect = g_seekWidgetByName(self._root,"Panel_stand_effect")
	self.Panel_item = g_seekWidgetByName(self.nodes.Panel_re,"Panel_item")
	self.Text_name_key = g_seekWidgetByName(self.nodes.Panel_re,"Text_name")
	self.Button_re = g_seekWidgetByName(self.nodes.Panel_re,"Button_re",handler(self,self.reDisc)):hide()
	self.Image_skilllevel = g_seekWidgetByName(self.nodes.Panel_inform,"Image_skilllevel")
	self.Text_standname = g_seekWidgetByName(self.nodes.Panel_re,"Text_standname")
	self.Text_standname:setString(g_getStrById(4401))
	self.Image_skilllevel = g_seekWidgetByName(self.nodes.Panel_inform,"Image_skilllevel")
	self.Panel_inform_click = g_seekWidgetByName(self.nodes.Panel_inform,"Panel_inform_click")
	self.Text_totalup = g_seekWidgetByName(self.nodes.Panel_mun,"Text_totalup")
	self.Text_name = g_seekWidgetByName(self.nodes.Panel_standroot,"Text_name")
	self.Text_totalupnum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_totalupnum")
	self.Image_totalup = g_seekWidgetByName(self.nodes.Panel_mun,"Image_totalup")
	self.Image_attack = g_seekWidgetByName(self.nodes.Panel_mun,"Image_attack")
	self.Text_attacknum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_attacknum")
	self.Image_health = g_seekWidgetByName(self.nodes.Panel_mun,"Image_health")
	self.Text_healthnum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_healthnum")
	self.Image_speed = g_seekWidgetByName(self.nodes.Panel_mun,"Image_speed")
	self.Text_speednum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_speednum")
	self.Panel_effect_hexagon = g_seekWidgetByName(self.nodes.Panel_skilllv,"Panel_effect_hexagon")
	self.ListView_skill_add = g_seekWidgetByName(self.nodes.Image_skill_add,"ListView_skill_add")
	self.Panel_skill_add = g_seekWidgetByName(self.nodes.Image_skill_add,"Panel_skill_add")
	self.Panel_inform_click = g_seekWidgetByName(self.nodes.Panel_inform,"Panel_inform_click",handler(self,self.openAtt))
	self.nodes.Button_question:hide()
	self.nodes.Image_skill_add:hide()
	display.loadSpriteFrames(g_getdecode("res/plist/UIMagic.plist"),g_getdecode("res/plist/UIMagic.png"))
	self:openEvolutionAtt()
end

function UIStandTips:openAtt()
	self.nodes.Image_skill_add:setVisible(not self.nodes.Image_skill_add:isVisible())
end

function UIStandTips:drawPolygonShape(data)
	local poliGroup = {}        
	for i=1,6 do
		local Panel_he = g_seekWidgetByName(self.nodes.Panel_skilllv,"Panel_he_"..i)
		local worldpos = self.Image_skilllevel:convertToWorldSpace(cc.p(Panel_he:getPositionX(),Panel_he:getPositionY()))
		local localpos = self.nodes.Panel_skilllv:convertToNodeSpace(cc.p(worldpos.x,worldpos.y))
		local pos1 = cc.p((localpos.x - self.Image_skilllevel:getPositionX()),(localpos.y - self.Image_skilllevel:getPositionY()))
		local pos2 = cc.p(self.Image_skilllevel:getPositionX(),self.Image_skilllevel:getPositionY())
		local len = cc.pGetLength(pos1) / 6
		local pos = cc.pAdd(pos2,cc.pMul(cc.pNormalize(pos1),data[i][2] * len) ) 
		table.insert(poliGroup,pos)
	end
	local poliNum = #poliGroup                        -- 点数目
	local color = g_3bTo4f(g_convertColor('45E0E3'))
	self.nodes.Panel_skilllv:removeChildByTag(778899)
	self.myDrawNode = cc.DrawNode:create() 
	self.myDrawNode:setTag(778899)
	self.myDrawNode:drawSolidPoly(poliGroup, poliNum, color)
	self.myDrawNode:setOpacity(255)
	self.myDrawNode:setName("DrawNode")
	local ZOrder = 0
	for i,v in ipairs(self.nodes.Panel_skilllv:getChildren()) do
		v:setZOrder(i-1)
		if v:getName() == "Panel_effect_hexagon" then
			ZOrder = i - 1
		end
	end
	self.nodes.Panel_skilllv:addChild(self.myDrawNode, ZOrder)
end

function UIStandTips:openEvolutionAtt()
	self:changeStatus(1)
	self:drawEffect()
		self.Text_name:setString(self.standData.s_Name)
	if self.heroStandDate and  self.heroStandDate.heroid and self.heroStandDate.heroid ~= 0 then
		self.nodes.Image_lvmax:hide()
	else
		self.nodes.Image_lvmax:hide()
	end
	local atts = self:getAtt(self.standData.u_Attr)
	local GradesInfo = self:getSkillQuality(self.standData.u_MaxGrade)
	self:drawPolygonShape(self.standData.u_MaxGrade)
	self.Text_totalupnum:setString(self:getLevelMax())
	self.Text_totalup:setString(g_getStrById(4351))
	if self.heroStandDate and  self.heroStandDate.heroid and self.heroStandDate.heroid ~= 0 then
		if self.heroStandDate.grade == 0 then
			GradesInfo = self:getSkillQuality(self.standData.u_InitialGrade)
			self:drawPolygonShape(self.standData.u_InitialGrade)
			self.Panel_inform_click:hide()
		else
			GradesInfo = self:getSkillQuality(self.curgradeInfo.u_SkillGrade)
			self:drawPolygonShape(self.curgradeInfo.u_SkillGrade)
		end
		self:drawDevelopatt(self.curgradeInfo)
		atts = self:getAtt(self.heroStandDate.attribute)
		self.Text_totalupnum:setString(self.heroStandDate.rushcount)
	end
	self.nodes.Panel_mun:hide()
	if next(atts) then
		self.nodes.Panel_mun:show()
		self:upDataAttNum(atts)
	end
	self:upDataSkill()
	for i,v in ipairs(GradesInfo) do
		local Text_skilllv_1 = g_seekWidgetByName(self.nodes.Panel_skilllv,"Text_skilllv_"..i)
		local Text_atr = g_seekWidgetByName(self.nodes.Panel_skilllv,"Text_atr_"..i)
		Text_atr:setString(v.s_Name)
		Text_skilllv_1:setColor(g_convertColor(g_tab("TAB_Color",v.Level,"s_Color")))
		Text_skilllv_1:setString(v.s_Desc)
	end
	for i,v in ipairs(self.standData.u_ActivateCost) do
		local data = self:getCostInfo(v)
		local nItem = G_ItemAll:icon({configid = data.configid})
		local item = g_seekWidgetByName(self.nodes.Panel_key,"Panel_item_"..i)
		local text = g_seekWidgetByName(self.nodes.Panel_key,"Text_item_"..i)
		text:setString(g_getBigNumString(ItemCache.getItemCount(data.configid)).."/"..g_getBigNumString(data.count))
		if ItemCache.getItemCount(data.configid) >= data.count then
			text:setColor(cc.c3b(0,211,0))
		else
			text:setColor(cc.c3b(255,0,0))
		end
		g_showItemTips(item,data)
		item:addChild(nItem)
	end
	local nItem = G_ItemAll:icon({configid = self.heroData.configid,netData = self.heroData})
	self.Panel_item:addChild(nItem)
	self.Text_name_key:setString(g_tab("TAB_Hero",self.heroData.configid,"s_Name"))
end


function UIStandTips:getAtt(att)
	local attstr = {}
	for i,v in ipairs (att) do
		if next(v) then
			local attData = g_tab("TAB_Attribute",v[1])
			attstr[i] = attstr[i] or {}
			attstr[i].Icon = attData.Icon
			if attData.Percent == 1 then
				attstr[i].str =attData.s_Describe.." ".."+".. v[2]
			else
				attstr[i].str =attData.s_Describe.." ".."+".. v[2]/100 .."%"
			end
		end
	end
	return attstr
end


function UIStandTips:drawDevelopatt(data)
	self.ListView_skill_add:stopAllActions()
	self.ListView_skill_add:removeAllChildren()
	dump(data)
	if data.Grade == 0 then
		self.Panel_inform_click:hide()
	else
		self.Panel_inform_click:show()
	end
	for i,v in ipairs(data.u_Attr) do
		if next(v) then
			local Panel_skill_add = self.Panel_skill_add:clone()
			local Text_skill_name_add = g_seekWidgetByName(Panel_skill_add,"Text_skill_name_add")
			local Text_skill_num_add = g_seekWidgetByName(Panel_skill_add,"Text_skill_num_add")
			local attData = g_tab("TAB_Attribute",v[1])
			Text_skill_name_add:setString(attData.s_Describe)
			if attData.Percent == 1 then
				Text_skill_num_add:setString(v[2])
			else
				Text_skill_num_add:setString(v[2]/100 .."%")
			end

			self.ListView_skill_add:pushBackCustomItem(Panel_skill_add)
		end
	end
end

function UIStandTips:drawEffect()
	self.Panel_stand_effect:stopAllActions()
	self.Panel_stand_effect:removeAllChildren()
	local standEffect = GameEffect.createEffect(self,1, self.standData.Hero, nil, nil, false, true)
   	standEffect:setScale(0.45)
   	standEffect:setPosition(self.Panel_stand_effect:getContentSize().width / 2, 0)
   	standEffect:addTo(self.Panel_stand_effect)
   	standEffect:setAnimation(0, 'holdon', true)
end

function UIStandTips:upDataAttNum(atts)
	g_loadTextureByCode(self.Image_attack,"res/icon/UIAttribute/attribute_"..atts[1].Icon..".png",self)
	self.Text_attacknum:setString(atts[1].str)
	g_loadTextureByCode(self.Image_health,"res/icon/UIAttribute/attribute_"..atts[2].Icon..".png",self)
	self.Text_healthnum:setString(atts[2].str)
	g_loadTextureByCode(self.Image_speed,"res/icon/UIAttribute/attribute_"..atts[3].Icon..".png",self)
	self.Text_speednum:setString(atts[3].str)
end

function UIStandTips:upDataSkill()
	local skills = self:getSkillorGradeInfo()
	for i,v in ipairs(skills) do
		local Image_icon_bg = g_seekWidgetByName(self.nodes.Panel_skilllv,"Image_icon_bg_"..i)
		local Text_level = g_seekWidgetByName(Image_icon_bg,"Text_level"):setString(string.format(g_getStrById(3759),v.skillInfo.Level))
		local Image_skill_icon = g_seekWidgetByName(Image_icon_bg,"Image_skill_icon")
		local Image_lock_bg = g_seekWidgetByName(Image_icon_bg,"Image_lock_bg"):hide()
		if self.heroStandDate and self.heroStandDate.heroid and self.heroStandDate.heroid ~= 0 and self.heroStandDate.grade < i then
			Image_lock_bg:show()
		end
		g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..v.skillInfo.Icon..".png",self)
		UIBase:addTouchEventListenerWithType(Image_icon_bg,function ()
			local args = {}
			args.isOpen = Image_lock_bg:isVisible()
			args.des    = string.format(g_getStrById(4403),i)
			g_openDlgWithName("UITipsSkill",DlgManager._border,{v.skillid,v.skillInfo.Level,nil,nil,true,args,v.s_Desc})
			
		end)
	end
end

function UIStandTips:getCostInfo(cost)
	local data = {}
	data.configid = cost[1]
	data.count = cost[2]
	return data

end


function UIStandTips:changeStatus(index)
	local status = 0
	if self.heroStandDate and self.heroStandDate.heroid ~= 0  then
		status = self.heroStandDate.heroid
	end
	self.Button_standdevelop:hide()
	self.Button_standup:hide()
	self.Button_standinformation:hide()
	if index == 1 then
		self.nodes.Panel_mun:hide()
		-- self.nodes.Panel_inform:show()
		self.nodes.Panel_skilllv:show()
		self.nodes.Panel_standinform:show()
		self.nodes.Panel_standup:hide()
		self.nodes.Panel_standdevelop:hide()
		self.Button_standinformation:setEnabled(false)
		self.Button_standup:setEnabled(true)
		self.Button_standdevelop:setEnabled(true)
		if status and status ~= 0 then
			self.nodes.Panel_key:hide()
			self.nodes.Panel_re:show()
		else
			self.nodes.Panel_key:hide()
			self.nodes.Panel_re:hide()
		end
	elseif index == 2 then
		self.nodes.Panel_standup:show()
		self.nodes.Panel_mun:hide()
		self.nodes.Image_skill_add:hide()
		-- self.nodes.Panel_inform:show()
		self.nodes.Panel_skilllv:hide()
		self.nodes.Panel_standinform:hide()
		self.nodes.Panel_standdevelop:hide()
		self.Button_standinformation:setEnabled(true)
		self.Button_standup:setEnabled(false)
		self.Button_standdevelop:setEnabled(true)
	else
		self.nodes.Panel_mun:hide()
		self.nodes.Panel_standup:hide()
		-- self.nodes.Panel_inform:show()
		self.nodes.Panel_skilllv:show()
		self.nodes.Panel_standinform:hide()
		self.nodes.Panel_standdevelop:show()
		self.Button_standinformation:setEnabled(true)
		self.Button_standup:setEnabled(true)
		self.Button_standdevelop:setEnabled(false)
	end
end

function UIStandTips:getSkillQuality(SkillGrade)
	local gradeInfo = {}
	for i,v in ipairs (SkillGrade) do
		for j,m in ipairs(g_tabSrc("TAB_StandSkillQuality")) do
			if m.Type == v[1] and m.Level == v[2] then
				table.insert(gradeInfo,m)
			end
		end
	end
	return gradeInfo
end

function UIStandTips:getLevelMax()
	local maxLevel = 0
	for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
		if v.LvType == self.standData.LvType then
			if v.Level > maxLevel then
				maxLevel = v.Level
			end
		end
	end

	return maxLevel
end

function UIStandTips:getSkillorGradeInfo(gradeLevel)
	local skills = {}
	for i,v in ipairs(self.StandGradeData) do
		if v.Stand == self.standData.id then
			if gradeLevel and v.Grade == gradeLevel then
				return v
			end
			if v.u_Skill and v.u_Skill[1] then
				local data = {}
				data.skillid = v.u_Skill[1]
				data.skillInfo = g_tab("TAB_Skill",v.u_Skill[1])
				data.s_Desc  = v.s_Desc
				table.insert(skills,data)
			end
		end
	end

	return skills
end


return UIStandTips