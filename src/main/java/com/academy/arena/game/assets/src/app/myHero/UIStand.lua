local UIStand = class("UIStand",UIBase)

function UIStand:onInit()
	display.loadSpriteFrames(g_getdecode("res/plist/UIMagic.plist"),g_getdecode("res/plist/UIMagic.png"))
	self.csbPath = "res/ccs/UIStand.csb"
	self:createNode()
	self.heroData = self._args.heroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Panel_standroot",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_question",handler(self,self.openRule))
	self.Button_standdevelop = g_seekWidgetByName(self._root,"Button_standdevelop",handler(self,self.openDevelop))
	self.Button_standinformation = g_seekWidgetByName(self._root,"Button_standinformation",handler(self,self.openEvolutionAtt))
	self.Button_standup = g_seekWidgetByName(self._root,"Button_standup",handler(self,self.openUp))
	self.Panel_stand_effect = g_seekWidgetByName(self._root,"Panel_stand_effect")
	self.Text_name = g_seekWidgetByName(self.nodes.Panel_standroot,"Text_name")
	self.Text_standtitle = g_seekWidgetByName(self.nodes.Panel_standroot,"Text_standtitle")
	self.Text_standtitle:setString(g_getStrById(4380))
	self.Text_totalup = g_seekWidgetByName(self.nodes.Panel_mun,"Text_totalup")
	self.Text_totalupnum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_totalupnum")
	self.Image_totalup = g_seekWidgetByName(self.nodes.Panel_mun,"Image_totalup")
	self.Image_attack = g_seekWidgetByName(self.nodes.Panel_mun,"Image_attack")
	self.Text_attacknum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_attacknum")
	self.Image_health = g_seekWidgetByName(self.nodes.Panel_mun,"Image_health")
	self.Text_healthnum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_healthnum")
	self.Image_speed = g_seekWidgetByName(self.nodes.Panel_mun,"Image_speed")
	self.Text_speednum = g_seekWidgetByName(self.nodes.Panel_mun,"Text_speednum")
	self.Button_key = g_seekWidgetByName(self.nodes.Panel_key,"Button_key",handler(self,self.openDisc))
	self.Panel_item = g_seekWidgetByName(self.nodes.Panel_re,"Panel_item")
	self.Text_name_key = g_seekWidgetByName(self.nodes.Panel_re,"Text_name")
	self.Button_re = g_seekWidgetByName(self.nodes.Panel_re,"Button_re",handler(self,self.reDisc))
	self.Image_skilllevel = g_seekWidgetByName(self.nodes.Panel_inform,"Image_skilllevel")
	self.Text_standname = g_seekWidgetByName(self.nodes.Panel_re,"Text_standname")
	self.Text_standname:setString(g_getStrById(4401))
	self.Panel_price = g_seekWidgetByName(self.nodes.Panel_standup,"Panel_price"):hide()
	self.Text_max = g_seekWidgetByName(self.nodes.Panel_standup,"Text_max"):hide()
	self.Text_maxall = g_seekWidgetByName(self.nodes.Panel_standup,"Text_maxall"):hide()
	self.Text_up = g_seekWidgetByName(self.nodes.Panel_standup,"Text_up")
	self.Text_total = g_seekWidgetByName(self.nodes.Panel_standup,"Text_total")
	self.LoadingBar_attack = g_seekWidgetByName(self.nodes.Panel_standup,"LoadingBar_attack")
	self.Text_attack = g_seekWidgetByName(self.nodes.Panel_standup,"Text_attack")
	self.LoadingBar_health = g_seekWidgetByName(self.nodes.Panel_standup,"LoadingBar_health")
	self.Text_health = g_seekWidgetByName(self.nodes.Panel_standup,"Text_health")
	self.LoadingBar_speed = g_seekWidgetByName(self.nodes.Panel_standup,"LoadingBar_speed")
	self.Text_speed = g_seekWidgetByName(self.nodes.Panel_standup,"Text_speed")
	self.Button_up_grade = g_seekWidgetByName(self.nodes.Panel_standup,"Button_up",handler(self,self.upgrade))
	self.Button_up_grade.index = 1
	self.Button_up_more = g_seekWidgetByName(self.nodes.Panel_standup,"Button_up_more",handler(self,self.upgrade))
	self.Button_up_more.index = 5
	self.Button_up_grade.initposX = self.Button_up_grade:getPositionX()
	self.Button_up_grade.centerPosX = self.Button_up_grade:getPositionX() + ((self.Button_up_more:getPositionX() - self.Button_up_grade:getPositionX()) / 2)
	self.Panel_total_effect = g_seekWidgetByName(self.nodes.Panel_standup,"Panel_total_effect")
	self.Button_up_grade:setName("Button_up_grade")
	
	self.Text_max_up = g_seekWidgetByName(self.nodes.Panel_standdevelop,"Text_max")
	self.Text_develop = g_seekWidgetByName(self.nodes.Panel_standdevelop,"Text_develop")
	self.Button_up = g_seekWidgetByName(self.nodes.Panel_standdevelop,"Button_up",handler(self,self.upDevelop))
	self.Text_buttonup = g_seekWidgetByName(self.Panel_price,"Text_buttonup")
	self.Text_buttonup_more = g_seekWidgetByName(self.Panel_price,"Text_buttonup_more")
	self.Panel_effect_hexagon = g_seekWidgetByName(self.nodes.Panel_skilllv,"Panel_effect_hexagon")
	self.Panel_effect_ring = g_seekWidgetByName(self.nodes.Panel_standup,"Panel_effect_ring")
	self.Panel_total_effect = g_seekWidgetByName(self.nodes.Panel_standup,"Panel_total_effect")
	self.nodes.Image_skill_add:hide()
	self.Panel_skill_add = g_seekWidgetByName(self.nodes.Image_skill_add,"Panel_skill_add")
	self.ListView_skill_add = g_seekWidgetByName(self.nodes.Image_skill_add,"ListView_skill_add")
	self.Panel_inform_click = g_seekWidgetByName(self.nodes.Panel_inform,"Panel_inform_click",handler(self,self.openAtt))

	NetWorkManager.sendMsg(msg_pb.MSGID_STAND_GETINFO_REQ)
	self.nodes.Panel_rise:setPositionY(self.nodes.Panel_rise:getPositionY() + self.nodes.Panel_rise:getContentSize().height / 2   + 100 )
	self:initData()
	self:drawUI()
end

function UIStand:openRule()
	 g_openDlgWithName("UIRule", nil, { 113 })
end

function UIStand:initData( ... )
	self.heroStandDate = HeroCache.getHeroStandByid(self.heroData.id)
	for i,v in ipairs(g_tabSrc("TAB_Stand")) do
		if v.Hero == self.heroData.configid then
			self.standData = v
		end
	end
	-- dump(self.heroStandDate )
	self.StandGradeData = g_tabSrc("TAB_StandGrade")
	if self.heroStandDate and  self.heroStandDate.heroid and self.heroStandDate.heroid ~= 0 then
		self.curStandLevelData = self:getCurLevelInfo()
	end
	if self.heroStandDate and  self.heroStandDate.grade then
		self.curgradeInfo = self:getSkillorGradeInfo(self.heroStandDate.grade)
	else
		self.curgradeInfo = self:getSkillorGradeInfo(0)
	end
	-- dump(self.curgradeInfo)
end

function UIStand:drawUI()
	self:openEvolutionAtt()
end

function UIStand:drawPolygonShape(data)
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

function UIStand:openAtt()
	self.nodes.Image_skill_add:setVisible(not self.nodes.Image_skill_add:isVisible())
end

function UIStand:drawDevelopatt(data)
	self.ListView_skill_add:stopAllActions()
	self.ListView_skill_add:removeAllChildren()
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

--进化
function UIStand:openDevelop()
	self:changeStatus(3)
	self:drawDevelopatt(self.curgradeInfo)
	self.Text_develop:setString(string.format( g_getStrById(4357),self.heroStandDate.grade))
	print("self.curgradeInfo.LevelLimit,self.heroStandDate.rushcount",self.curgradeInfo.LevelLimit,self.heroStandDate.rushcount)
	if next(self.curgradeInfo) and self:getGradeMax().Grade > self.heroStandDate.grade then
		self.Text_max_up:hide()
		-- self.nodes.Panel_develop:show()
		for i,v in ipairs(self.nodes.Panel_develop:getChildren()) do
			if v:getName() == "Image_develop_bg" or v:getName() == "Text_develop" then
			else
				v:show()
			end
		end
		for i=1,2 do
			local Image_use = g_seekWidgetByName(self.nodes.Panel_develop,"Image_use_"..i)
			local Image_item = g_seekWidgetByName(Image_use,"Image_item")
			local Text_num = g_seekWidgetByName(Image_use,"Text_num")
			g_createClickIcon(Image_item,self.curgradeInfo.u_Cost[i][1],self)
			local str = g_getBigNumString(ItemCache.getItemCount(self.curgradeInfo.u_Cost[i][1])).."/"..g_getBigNumString(self.curgradeInfo.u_Cost[i][2])
			Text_num:setString(str)
			if ItemCache.getItemCount(self.curgradeInfo.u_Cost[i][1]) >= self.curgradeInfo.u_Cost[i][2] then
				Text_num:setColor(cc.c3b(0,211,0))
			else
				Text_num:setColor(cc.c3b(255,0,0))
			end
		end
	else
		self.Text_max_up:show()
		for i,v in ipairs(self.nodes.Panel_develop:getChildren()) do
			if v:getName() == "Image_develop_bg" or v:getName() == "Text_develop" then
			else
				v:hide()
			end
		end
	end
	
end

function UIStand:upDevelop(sender)
	for i,v in ipairs(self.curgradeInfo.u_Cost) do
		local data = self:getCostInfo(v)
		if ItemCache.getItemCount(data.configid) < data.count then
			return g_showItemNotEnough(data.configid)
		end
	end
	if self.standuping then
		return
	end
	self.standuping = true
	local reader = stand_pb.MSG_STAND_UPGRADE_REQ()
	reader.heroid = self.heroData.id
	NetWorkManager.sendMsg(msg_pb.MSGID_STAND_UPGRADE_REQ,reader)
end
--增幅
function UIStand:openUp()
	-- self:playQualityaction()

	self:changeStatus(2)
	self.Text_up:setString(string.format(g_getStrById(4349),self.heroStandDate.rushcount))
	self.nodes.Panel_effect_ring:removeAllChildren()
	local effect = GameEffect.createEffect(self,4, 266, nil, nil, false, true)
	effect:setScale(0.6)
	-- effect:setPosition(cc.p(self.nodes.Panel_effect_ring:getContentSize().width / 2,self.nodes.Panel_effect_ring:getContentSize().height / 2))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_effect_ring)
	if self:getLevelMax() <= self.heroStandDate.rushcount then
		self.Text_maxall:show()
		self.Text_max:hide()
		self.nodes.Panel_price:hide()
	else
		if next(self.curgradeInfo) and self.curgradeInfo.LevelLimit <= self.heroStandDate.rushcount then
			self.Text_max:show()
			self.Text_max:setString(string.format( g_getStrById(4402),math.min(self.curgradeInfo.Grade + 1,self:getGradeMax().Grade)))
			self.nodes.Panel_price:hide()
		else
			self.Panel_price:show()
			self.Text_maxall:hide()
			self.Text_max:hide()
			for i=1,2 do
				local Image_use = g_seekWidgetByName(self.Panel_price,"Image_use_"..i)
				local Image_item = g_seekWidgetByName(Image_use,"Image_item")
				local Text_num = g_seekWidgetByName(Image_use,"Text_num")
				g_createClickIcon(Image_item,self.curStandLevelData.u_Cost[i][1],self)
				local str = g_getBigNumString(ItemCache.getItemCount(self.curStandLevelData.u_Cost[i][1])).."/"..g_getBigNumString(self.curStandLevelData.u_Cost[i][2])
				Text_num:setString(str)
				if ItemCache.getItemCount(self.curStandLevelData.u_Cost[i][1]) >= self.curStandLevelData.u_Cost[i][2] then
					Text_num:setColor(cc.c3b(0,211,0))
				else
					Text_num:setColor(cc.c3b(255,0,0))
				end
			end
			local count = 5
			if self.curgradeInfo.LevelLimit - self.heroStandDate.rushcount < 5 then
				count = self.curgradeInfo.LevelLimit - self.heroStandDate.rushcount
			end
			if count == 1 then
				self.Button_up_grade:setPosition(self.Button_up_grade.centerPosX,self.Button_up_grade:getPositionY())
				-- self.Text_buttonup:setPosition(self.Button_up_grade.centerPosX,self.Button_up_grade:getPositionY())
				self.Button_up_more:hide()
				self.Text_buttonup_more:hide()
			else
				self.Button_up_grade:setPosition(cc.p(self.Button_up_grade.initposX,self.Button_up_grade:getPositionY()))
				-- self.Text_buttonup:setPosition(cc.p(self.Button_up_grade.initposX,self.Button_up_grade:getPositionY()))
				self.Button_up_more:show()
				self.Text_buttonup_more:show()
			end
			self.Text_buttonup:setString(string.format( g_getStrById(4455),1))
			self.Text_buttonup_more:setString(string.format( g_getStrById(4455),count))
		end
	end
	local curatt = {}
	if next(self.heroStandDate.attribute) then
		curatt = self.heroStandDate.attribute
	else
		curatt = table.clone( self.standData.u_Attr)
		for i,v in ipairs(curatt) do
			curatt[i][2] = 0
		end
	end
	self.LoadingBar_health:setPercent(curatt[1][2] / self.standData.u_Attr[1][2] * 100)
	self.Text_health:setString(curatt[1][2] .."/"..self.standData.u_Attr[1][2])
	self.LoadingBar_attack:setPercent(curatt[2][2] / self.standData.u_Attr[2][2] * 100)
	self.Text_attack:setString(curatt[2][2] .."/"..self.standData.u_Attr[2][2])
	self.LoadingBar_speed:setPercent(curatt[3][2] / self.standData.u_Attr[3][2] * 100)
	self.Text_speed:setString(self:getAttValue(curatt[3]).str.."/"..self:getAttValue(self.standData.u_Attr[3]).str)
	local isTop = 0
	for i,v in ipairs(self.standData.u_Attr) do
		if curatt[i][2] == v[2] then
			isTop = isTop + 1
		end
	end
	if isTop >= #self.standData.u_Attr then
		self.Text_maxall:show()
		self.Text_max:hide()
		self.nodes.Panel_price:hide()
	end
	-- self.nodes.Panel_mun:hide()
	-- local atts = self:getAtt(self.heroStandDate.attribute)
	-- if next(atts) then
	-- 	self.nodes.Panel_mun:show()
	-- 	self:upDataAttNum(atts)
	-- 	self.Text_totalupnum:setString(self.heroStandDate.rushcount)
	-- end
end

function UIStand:upgrade(sender)
	local count = sender.index
	-- print("self.curgradeInfo.LevelLimit,self.heroStandDate.rushcount",self.curgradeInfo.LevelLimit,self.heroStandDate.rushcount)
	if self.curgradeInfo.LevelLimit - self.heroStandDate.rushcount < sender.index then
		count = self.curgradeInfo.LevelLimit - self.heroStandDate.rushcount
	end
	local cost = self:calManyUpCost(count)
	for i,v in pairs (cost) do
		if ItemCache.getItemCount(v.configid) < v.count then
			return g_showItemNotEnough(v.configid)
		end
	end 
	local reader = stand_pb.MSG_STAND_ADDATT_REQ()
	reader.heroid = self.heroData.id
	reader.count = count
	NetWorkManager.sendMsg(msg_pb.MSGID_STAND_ADDATT_REQ,reader)
end
--属性
function UIStand:openEvolutionAtt()
	self:changeStatus(1)
	self:drawEffect()
	self.Text_name:setString(self.standData.s_Name)
	if self.heroStandDate and  self.heroStandDate.heroid and self.heroStandDate.heroid ~= 0 then
		self.nodes.Image_lvmax:hide()
	else
		self.nodes.Image_lvmax:show()
	end
	local atts = self:getAtt(self.standData.u_Attr)
	local GradesInfo = self:getSkillQuality(self.standData.u_MaxGrade)
	self:drawPolygonShape(self.standData.u_MaxGrade)
	self.Text_totalupnum:setString(self:getLevelMax())
	self.Text_totalup:setString(g_getStrById(4351))
	self:drawDevelopatt(self:getGradeMax())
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

function UIStand:drawEffect()
	self.Panel_stand_effect:stopAllActions()
	self.Panel_stand_effect:removeAllChildren()
	self.isreEffect = nil
	self:addTouchEventListenerWithType(self.Panel_stand_effect,handler(self,self.changeStandEffect))
	self.standEffect = GameEffect.createEffect(self,1, self.standData.Hero, nil, function()
		if self.isreEffect then
			self.isreEffect = false 
			self.standEffect:setAnimation(0, 'holdon', true)
		end
	end, false, true)
   	self.standEffect:setScale(0.45)
   	self.standEffect:setPosition(self.Panel_stand_effect:getContentSize().width / 2, 0)
   	self.standEffect:addTo(self.Panel_stand_effect)
   	self.standEffect:setAnimation(0, 'holdon', true)
end

function UIStand:changeStandEffect()
	if not self.isreEffect then
		self.isreEffect = true
		self.standEffect:setAnimation(0, 'animation_1', false)
	end
end

function UIStand:upDataAttNum(atts)
	g_loadTextureByCode(self.Image_attack,"res/icon/UIAttribute/attribute_"..atts[1].Icon..".png",self)
	self.Text_attacknum:setString(atts[1].str)
	g_loadTextureByCode(self.Image_health,"res/icon/UIAttribute/attribute_"..atts[2].Icon..".png",self)
	self.Text_healthnum:setString(atts[2].str)
	g_loadTextureByCode(self.Image_speed,"res/icon/UIAttribute/attribute_"..atts[3].Icon..".png",self)
	self.Text_speednum:setString(atts[3].str)
end

function UIStand:upDataSkill()
	local skills = self:getSkillorGradeInfo()
	for i,v in ipairs(skills) do
		local Image_icon_bg = g_seekWidgetByName(self.nodes.Panel_skilllv,"Image_icon_bg_"..i)
		local Image_skill_icon = g_seekWidgetByName(Image_icon_bg,"Image_skill_icon")
		local Image_lock_bg = g_seekWidgetByName(Image_icon_bg,"Image_lock_bg"):hide()
		local Text_level = g_seekWidgetByName(Image_icon_bg,"Text_level"):setString(string.format(g_getStrById(3759),v.skillInfo.Level))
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

function UIStand:openDisc()
	for i,v in ipairs(self.standData.u_ActivateCost) do
		local data = self:getCostInfo(v)
		if ItemCache.getItemCount(data.configid) < data.count then
			return g_showItemNotEnough(data.configid)
		end
	end
	local reader = stand_pb.MSG_STAND_ACTIVATE_REQ()
	reader.heroid = self.heroData.id
	NetWorkManager.sendMsg(msg_pb.MSGID_STAND_ACTIVATE_REQ,reader)
	
end

function UIStand:reDisc()
	g_openDlgWithName("UIStandChange",nil,{heroData = self.heroData,curStandLevelData = self.curStandLevelData,StandGradeData = self.StandGradeData})
end

function UIStand:calManyUpCost(index)
	local data = {}
	local maxLevel = self.heroStandDate.rushcount + index
	for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
		if v.LvType == self.standData.LvType and self.heroStandDate.rushcount <= v.Level and maxLevel > v.Level then
			for _i,_v in ipairs (v.u_Cost) do
				data[_v[1]] = data[_v[1]] or {}
				data[_v[1]].configid = _v[1]
				data[_v[1]].count = _v[2] + (data[_v[1]].count or 0)
			end
		end
	end
	local info  = {}
	for i,v in pairs(data) do
		table.insert(info,v)
	end
	return data
end

function UIStand:changeStatus(index)
	local status = 0
	if self.heroStandDate and self.heroStandDate.heroid ~= 0  then
		status = self.heroStandDate.heroid
	end
	if  status and status ~= 0 then
		self.Button_standdevelop:show()
		self.Button_standup:show()
	else
		self.Button_standdevelop:hide()
		self.Button_standup:hide()
	end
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
			self.nodes.Panel_key:show()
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
	if self.standEffect then
		self.isreEffect = nil
		self.standEffect:setAnimation(0, 'holdon', true)
	end
end

function UIStand:getAtt(att)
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

function UIStand:getAttValue(att)
	local attData = g_tab("TAB_Attribute",att[1])
	attstr = {}
	attstr.Icon = attData.Icon
	if attData.Percent == 1 then
		attstr.str = att[2]
	else
		attstr.str = att[2]/100 .."%"
	end
	return attstr
end

function UIStand:getSkillorGradeInfo(gradeLevel)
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

function UIStand:getGradeMax()
	local maxgrade = nil
	local index = 0
	for i,v in ipairs(self.StandGradeData) do
		if v.Stand == self.standData.id then
			if v.Grade > index then
				maxgrade = v
				index = v.Grade
			end
		end
	end
	return maxgrade
end

function UIStand:getLevelMax()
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

function UIStand:getCurLevelInfo()
	for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
		if v.LvType == self.standData.LvType and self.heroStandDate.rushcount == v.Level then
			return v
		end
	end
end

function UIStand:getSkillQuality(SkillGrade)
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


function UIStand:getCostInfo(cost)
	local data = {}
	data.configid = cost[1]
	data.count = cost[2]
	return data

end

function UIStand:getAttQualityData(qualityIds)
	local data = {}
	local info = {}
	for i,v in ipairs(g_tabSrc("TAB_StandAttQuality")) do
		for j,m in ipairs(qualityIds) do
			if i == m then
				table.insert(data,v)
			end
		end
	end
	if next(data) then
		for i,v in ipairs(data) do
			if v.Level == 4 then
				table.insert(info,v)
			end
		end
	end
	return info
end

function UIStand:drawQualityImage(status)
	for i,v in ipairs(self.nodes.Panel_rise:getChildren()) do
		if status == 1 then
			v:show()
			-- v:loadTexture("ui_stand_31.png",1)
		elseif status == 0 then
			v:show()
			-- v:loadTexture("ui_stand_32.png",1)
		else
			v:hide()
		end
		if table.indexOf(isTop,i) then
			v:hide()
		end
	end
end

function UIStand:playQualityaction(info)
	if next(info) then
		for i,v in ipairs(info) do 
		-- for i=1,5 do
			self:delayFunc(function()
				local daly = i / 3
				if #info == 1 then
					daly = 0.6
				end
				local image = self.nodes.Image_health_rise:clone()
				image:setPosition(self.nodes.Panel_rise:getContentSize().width / 2,self.nodes.Panel_rise:getContentSize().height / 2)
				if v.Level == 4 then
					image:loadTexture("ui_stand_31.png",1)
				elseif v.Level == 1 then
					image:loadTexture("ui_stand_32.png",1)
				end
				image:setTag(i*500)
				self.nodes.Panel_rise:addChild(image)
				local ys = cc.DelayTime:create(i*0.1)
				local fadeOut = cc.FadeOut:create(daly)
				local moveby = cc.MoveBy:create(daly,cc.p(0,150 + i * 15))
				local callFunc = cc.CallFunc:create(function ( )
					self.nodes.Panel_rise:removeChildByTag(i*500)
					-- self.nodes.Panel_rise:stopAllActions()
					-- self.nodes.Panel_rise:removeAllChildren()
				end)
				local spa = cc.Spawn:create(moveby)
				image:runAction(cc.Sequence:create(spa,callFunc))
			end,0.15 * i)
		end
	end
end


function UIStand:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_STAND_GETINFO_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self:initData()
		self:drawUI()
		-- self.allHeroStand
	elseif msgId == msg_pb.MSGID_STAND_ACTIVATE_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self:initData()
		self:openEvolutionAtt()
		self.nodes.Image_skill_add:hide()
		g_openDlgWithName("UIStandActive",nil,{standData = self.standData,heroData = self._args.heroData})
		if g_manager:find("UIMyHero") then
			g_manager:find("UIMyHero"):drawStand()
		end
	elseif msgId == msg_pb.MSGID_STAND_RESET_RESP and reader.returncode == 0 then
		local data,index = HeroCache.getHeroStandByid(self.heroData.id)
        if HeroCache.StandData[index] then
            table.remove(HeroCache.StandData,index)
        end
        -- printLog(reader)
		self:initData()
		self:openEvolutionAtt()
		if g_manager:find("UIMyHero") then
			g_manager:find("UIMyHero"):drawStand()
		end
	elseif msgId == msg_pb.MSGID_STAND_UPGRADE_RESP and reader.returncode == 0 then
		local newgradeInfo = self:getSkillorGradeInfo(reader.stand.grade)
		local oldQuality = self:getSkillQuality(self.curgradeInfo.u_SkillGrade)

		if self.heroStandDate.grade == 0 then
			oldQuality = self:getSkillQuality(self.standData.u_InitialGrade)
		end
		self.Panel_stand_effect:removeChildByTag(21100)
		local effect = GameEffect.createEffect(self,4,208,nil,function ( ... )
			self:delayFunc(function()
				g_openDlgWithName("UIStandDevelop",nil,{oldgrade = self.curgradeInfo,newgrade = newgradeInfo,stand = reader.stand, oldQuality = oldQuality,newQuality = self:getSkillQuality(newgradeInfo.u_SkillGrade)})
				self:initData()
				self:openDevelop()
				self:drawPolygonShape(self.curgradeInfo.u_SkillGrade)
				for i,v in ipairs(self:getSkillQuality(newgradeInfo.u_SkillGrade)) do
					local Text_skilllv_1 = g_seekWidgetByName(self.nodes.Panel_skilllv,"Text_skilllv_"..i)
					Text_skilllv_1:setString(v.s_Desc)
					Text_skilllv_1:setColor(g_convertColor(g_tab("TAB_Color",v.Level,"s_Color")))
				end
				self:upDataSkill()
				self.standuping = nil
		AudioUtils.playEffect('ui_getgoodsmall')
				
			end,0.3)
		end,true,false)
		effect:setAnimation(0,"animation",false)
		effect:setPosition(self.Panel_stand_effect:getContentSize().width/2,self.Panel_stand_effect:getContentSize().height/2)
		effect:addTo(self.Panel_stand_effect,100)
		effect:setScale(0.6)
		effect:setOpacity(170)
		effect:setTimeScale(1.7)
		effect:setTag(21100)

	elseif msgId == msg_pb.MSGID_STAND_ADDATT_RESP and reader.returncode == 0 then
		printLog(reader)
		local newatt = {}
		local tempatt = {}
		if next(self.heroStandDate.attribute) then
			tempatt = self.heroStandDate.attribute
		else
			for i,v in ipairs(reader.stand.attrs) do
				local data = {}
				data[1] = v.key
				data[2] = 0
				table.insert(tempatt,data)
			end
		end
		for i,v in ipairs(reader.stand.attrs) do
			for _i,_v in ipairs(tempatt) do
				if v.key == _v[1] then
					local temp = {}
					temp[1] = v.key
					temp[2] = v.value - _v[2]
					if temp[2] ~= 0 then
						table.insert(newatt,temp)
					end
				end
			end
		end
		local str = ""
		for i,v in ipairs(self:getAtt(newatt)) do
			str = str..v.str .. "\n"
		end
		local info = self:getAttQualityData(reader.quality)
		dump(info)
		self:playQualityaction(info)
		self.Text_total:setColor(cc.c3b(0,211,0))
		self.Text_total:setString(str)
		self._actions:play("windows_action1",false)
		self.nodes.Panel_total_effect:removeAllChildren()
		self.nodes.Panel_total_effect:stopAllActions()
		local effect = GameEffect.createEffect(self,4,261,nil,nil,false)
	    effect:setPosition(self.nodes.Panel_total_effect:getContentSize().width/2,self.nodes.Panel_total_effect:getContentSize().height/2)
	    effect:setAnimation(0,"animation",false)
	    effect:addTo(self.nodes.Panel_total_effect)
		self:initData()
		self:openUp()

	end
end

function UIStand:onExit()
	g_closeDlgWithName("UIStandActive")
end

return UIStand