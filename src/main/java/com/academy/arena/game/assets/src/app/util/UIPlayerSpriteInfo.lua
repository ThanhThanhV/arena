local UIPlayerSpriteInfo = class("UIPlayerSpriteInfo",UIBase)

function UIPlayerSpriteInfo:onInit()
	self.csbPath = "res/ccs/UIPlayerSpriteInfo.csb"
	self:createNode()

	local btnName = {"Button_skill","Button_collect","Button_rune","Button_like"}
	local btnDes = {
		g_getStrById(38),
		g_getStrById(1315),
		g_getStrById(37),
		g_getStrById(39),
	}
	self.btns = {}
	for i=1,4 do
		local parms = {
			str1 = btnDes[i],
			str2 = btnDes[i],
			fontName = "font/kuhei.ttf",
			fontColor1 = cc.c3b(49,61,77),
			fontColor2 = cc.c3b(63,177,239),
			fontSize1 = 22,
			fontSize2 = 22,
			isEffect1 = false,
			isEffect2 = true,
			outlineXp2 = 2,
			outline2 = cc.c3b(0,0,0),
		}

		self.btns[i] = g_seekWidgetByName(self._root,btnName[i],handler(self,self.changePages),parms,1)
		self.btns[i].pageIndex = i
	end

	self.panelPages = {
		g_seekWidgetByName(self._root,"Panel_skill"),
		g_seekWidgetByName(self._root,"Panel_collect"),
		g_seekWidgetByName(self._root,"Panel_rune"),
		g_seekWidgetByName(self._root,"Panel_like")
	}
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close)):hide()
	self.Panel_action = g_seekWidgetByName(self._root,"Panel_action")
	self.Panel_attr = g_seekWidgetByName(self._root,"Panel_attr",handler(self,self.hideAttr)):hide()
	self.Panel_sprite_item = g_seekWidgetByName(self._root,"Panel_sprite_item")
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.Text_effe_num = g_seekWidgetByName(self._root,"Text_effe_num")
	self.Panel_skills = {}
	for i=1,4 do
		self.Panel_skills[i] = g_seekWidgetByName(self._root,"Panel_skill_"..i)
	end

	self.Panel_studys = {}
	for i=1,3 do
		self.Panel_studys[i] = g_seekWidgetByName(self._root,"Panel_study_"..i)
	end

	self.Panel_sprite_item_runes = {}
	for i=1,6 do
		self.Panel_sprite_item_runes[i] = g_seekWidgetByName(self._root,"Panel_sprite_item_rune_"..i)
	end
	self.Panel_collect_items = {}
	for i=1,3 do
		self.Panel_collect_items[i] = g_seekWidgetByName(self._root,"Panel_collect_item_"..i)
	end
	self.Image_attrs = {
		g_seekWidgetByName(self._root,"Image_attr_1"),
		g_seekWidgetByName(self._root,"Image_attr_2"),
	}
	g_seekWidgetByName(self._root,"Text_skill_title")
	g_seekWidgetByName(self._root,"Text_study_title")
	g_seekWidgetByName(self._root,"Text_study_title1")
	g_seekWidgetByName(self._root,"Text_attr_title")
	
	self.ListView_attr = g_seekWidgetByName(self._root,"ListView_attr")
	self.Panel_att_des = g_seekWidgetByName(self._root,"Panel_att_des"):hide()

	self.ListView_like = g_seekWidgetByName(self._root,"ListView_like")
	self.Panel_des = g_seekWidgetByName(self._root,"Panel_des"):hide()
	self.Panel_det = g_seekWidgetByName(self._root,"Panel_det",handler(self,self.hideLikeInfo)):hide()
	
	self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.showAttr))
	self.Text_character = g_seekWidgetByName(self._root,"Text_character")
	self:setDatas(self._args)
	self:changePages(self.btns[1])
	if self._type == 1 then
		self.Panel_action:setPositionY(260)
		self.Panel_touch:show()
	else
		self.Panel_touch:hide()
		self._actions:play("move_down",false)
	end
end

function UIPlayerSpriteInfo:hideAttr( ... )
	self.Panel_attr:hide()
end

function UIPlayerSpriteInfo:showAttr()
	self.Panel_attr:show()
end

function UIPlayerSpriteInfo:drawAttr()
	self.ListView_attr:removeAllItems()
	table.sort( self.heroInfo.attribute,function (a,b)
		return a.id < b.id
	end)
	for i,v in ipairs(self.heroInfo.attribute) do
		if v.value ~= 0 then
			local attrData = g_tab("TAB_Attribute",v.id)--,"s_Describe"
			local Panel_att_des = self.Panel_att_des:clone():show()
			local Text_attr_des = g_seekWidgetByName(Panel_att_des,"Text_attr_des")
			local Text_attr_num = g_seekWidgetByName(Panel_att_des,"Text_attr_num")
			Text_attr_des:setString(attrData.s_Describe)
			
			if attrData.Percent == 1 then
				Text_attr_num:setString(v.value)
			else
				num = string.format("%0.1f",v.value /100)
				Text_attr_num:setString(num.."%")
			end

			self.ListView_attr:pushBackCustomItem(Panel_att_des)
		end
	end
end

function UIPlayerSpriteInfo:changePages(sender)
	if self.pageIndex == sender.pageIndex then
		return
	end

	self.pageIndex = sender.pageIndex
	for i,v in ipairs(self.btns) do
		v:setBright(true)
		self:setBtnState1(v)
	end
	sender:setBright(false)
	self:setBtnState2(sender)

	for i,v in ipairs(self.panelPages) do
		if i == self.pageIndex then
			v:show()
		else
			v:hide()
		end
	end
end

function UIPlayerSpriteInfo:checkIsActive(lotId)
	for i,v in ipairs(self.heroInfo.lot) do
		if v == lotId then
			return true
		end
	end
end

function UIPlayerSpriteInfo:openSkillInfo(sender)
	-- g_openDlgWithName("UISpriteSkillUp",nil,{self.heroInfo,sender.skillId,sender.index,true})
	--g_tab("TAB_Skill", sender.skillId)

	local skillId = self.heroInfo.fixed_skill[sender.index]
	if skillId and skillId > 0 then
		local skillInfo = g_tab("TAB_Skill", skillId)
		print("-0----------------",skillId)
		self:showSkillInfo(skillInfo,1)
	end
end

function UIPlayerSpriteInfo:openStudyInfo(sender)
	local skillId = self.heroInfo.learn_skill[sender.index]
	if skillId and skillId > 0 then
		local skillInfo = g_tab("TAB_Skill", skillId)
		print("-1----------------",skillId)
		self:showSkillInfo(skillInfo,2)
	end
end

function UIPlayerSpriteInfo:drawLike()
	self.ListView_like:removeAllItems()
	
	local u_LotID = g_tab("TAB_Hero",self.heroInfo.configid,"u_LotID")
	for i,v in ipairs(u_LotID) do
		local Panel_des = self.Panel_des:clone():show()
		self.ListView_like:pushBackCustomItem(Panel_des)

		local lotData = g_tab("TAB_Lot",v)
		local Text_des = g_seekWidgetByName(Panel_des,"Text_des")
		local Image_actived = g_seekWidgetByName(Panel_des,"Image_actived")
		local Image_not_actived = g_seekWidgetByName(Panel_des,"Image_not_actived")
		local Text_activated = g_seekWidgetByName(Panel_des,"Text_activated")
		local Text_active_not = g_seekWidgetByName(Panel_des,"Text_active_not")
		
		Text_des:setString(lotData.s_Name)
		if self:checkIsActive(v) then -- 激活了
			Image_actived:show()
			Image_not_actived:hide()
		else
			Image_actived:hide()
			Image_not_actived:show()
		end
		Panel_des.lotId = v
		UIBase:addTouchEventListenerWithType(Panel_des,handler(self,self.showLikeInfo))
	end
end

function UIPlayerSpriteInfo:hideLikeInfo()
	self.Panel_det:hide()
end

function UIPlayerSpriteInfo:showLikeInfo(sender)
	self.Panel_det:show()
	local lotId = sender.lotId
	local Text_det_title = g_seekWidgetByName(self.Panel_det,"Text_det_title")
	local Text_det_des = g_seekWidgetByName(self.Panel_det,"Text_det_des")
	-- local Text_det_num = g_seekWidgetByName(self.Panel_det,"Text_det_num")
	
	local lotData = g_tab("TAB_Lot",lotId)
	Text_det_title:setString(lotData.s_Name)

	local attributeId = lotData.u_Attribute[1]
	local num = lotData.u_Attribute[2]

	local attrData = g_tab("TAB_Attribute",attributeId)--,"s_Describe"
	Text_det_des:setString(attrData.s_Describe)

	if attrData.Percent == 1 then
		-- Text_det_num:setString(num)
	else
		num = string.format("%0.1f",num /100).."%"
		-- Text_det_num:setString(num .."%")
	end

	local strName = ""
	for j,heroId in ipairs(lotData.u_NeedHeroID) do
		local s_Name = g_tab("TAB_Hero",heroId,"s_Name")
		if j == #lotData.u_NeedHeroID then
			strName = strName..s_Name
		else
			strName = strName..s_Name .. "、"
		end
	end
	Text_det_des:setString(string.format(g_getStrById(267),strName)..attrData.s_Describe.."+"..num)

end



function UIPlayerSpriteInfo:showSkillInfo(skillInfo, _type)
	local _TYPE = {g_getStrById(337), g_getStrById(338), g_getStrById(339), g_getStrById(340)}
	self.Panel_det:show()

	local Text_det_title = g_seekWidgetByName(self.Panel_det,"Text_det_title")
	local Text_det_des = g_seekWidgetByName(self.Panel_det,"Text_det_des")
	local str 
	if _type == 1 then
		str = string.format("%s Lv%s", skillInfo.s_Name, skillInfo.Level)
	else
		str = string.format("%s ", skillInfo.s_Name)
	end

	Text_det_title:setString(str)
	Text_det_des:setString(skillInfo.s_Describe)

end

function UIPlayerSpriteInfo:getItemInfo(id)
	for i,v in ipairs(self.item) do
		if v.id == id then
			return v
		end
	end
end

function UIPlayerSpriteInfo:openRune(sender)
	if sender.itemData then
		g_openDlgWithName("UIStampTips",nil,{sender.itemData,4})
	end
end

function UIPlayerSpriteInfo:drawRune()
	for i,v in ipairs(self.Panel_sprite_item_runes) do
	    local Image_quality = g_seekWidgetByName(v,"Image_quality")
	    local icon = g_seekWidgetByName(v,"Image_icon")
	    local Image_bg = g_seekWidgetByName(v,"Image_bg")
	    local Panel_star = g_seekWidgetByName(v,"Panel_star")
		local Text_lv = g_seekWidgetByName(v,"Text_lv")
		if self.heroInfo.signet_hole[i] and self.heroInfo.signet_hole[i] ~= 0 then
			local itemData = self:getItemInfo(self.heroInfo.signet_hole[i])
			print("-self.heroInfo.signet_hole[i]-------",self.heroInfo.signet_hole[i],#self.item)
			Panel_star:show()
			v.itemData = itemData
			Text_lv:setString(itemData.lv)
			Text_lv:setString("")
			g_creatItem(nil,v,itemData)
		    icon:show()
		    icon.itemData = itemData
		    icon.index = i
		    icon.heroInfo = self.heroInfo
			UIBase:addTouchEventListenerWithType(icon,handler(self,self.openRune))
		    
		else
			Text_lv:setString("")
		    icon:hide()
		    Image_quality:loadTexture("quality_0.png",1)
	    	Image_bg:loadTexture("quality_bg_0.png",1)
		    icon.itemData = nil
		    Panel_star:hide()
		end
	end
end

function UIPlayerSpriteInfo:drawSkill()
	local fixed_skill = table.clone(self.heroInfo.fixed_skill)
	local advanceData = self:getNowAdvanceData() or {FeaturesID = 0}
	local notActive = false
		-- print("---------advanceData.FeaturesID----",advanceData.FeaturesID)
	if advanceData.FeaturesID == 0 then
		advanceData = self:getNextAdvanceData() or {FeaturesID = 0}
		table.insert(fixed_skill,advanceData.FeaturesID)
		notActive = true
	else
		table.insert(fixed_skill,advanceData.FeaturesID)
	end

	local heroData = g_tab("TAB_Hero",self.heroInfo.configid)
	-- dump(fixed_skill)
	for i,skillId in ipairs(fixed_skill) do
		local Icon = g_tab("TAB_Skill",skillId,"Icon")
		local Level = g_tab("TAB_Skill",skillId,"Level")
		local Type = g_tab("TAB_Skill",skillId,"Type")
		local name = g_tab("TAB_Skill",skillId,"s_Name")
		local panel = self.Panel_skills[i]
		local Text_lv = g_seekWidgetByName(panel,"Text_lv")
		panel.skillId = skillId
		panel.index = i
		local Image_skill_icon = g_seekWidgetByName(panel,"Image_icon")
		if skillId == 0 then
			panel:hide()
			Text_lv:setString("")
		else
			if Icon and Icon ~= 0 then
				Image_skill_icon:loadTexture("skill_"..Icon..".png",1)
			end
			Text_lv:setString(Level)
			if i == 4 then
				if notActive then
					g_gray(Image_skill_icon)
				else
					g_disGray(Image_skill_icon)
				end
			end
			panel:show()
		end
		Image_skill_icon.skillId = skillId
		g_addShowSkillInfoTouch(Image_skill_icon,skillId)
	end

	local imgSkill = {
		"common (163).png",
		"common (162).png",
		"common (164).png",
		"bot (59).png"
	}

	self.levelDes = {
		g_getStrById(337),
		g_getStrById(338),
		g_getStrById(339),
		g_getStrById(340),
	}
	local needHide = false
	-- dump(self.Panel_studys)
	for i,panel in ipairs(self.Panel_studys) do
		local skillId = self.heroInfo.learn_skill[i] or 0

		if not heroData.u_SkillHole[i] then
			panel:hide()
		else
			local Icon = g_tab("TAB_Skill",skillId,"Icon")
			local Level = g_tab("TAB_Skill",skillId,"Level")
			panel.skillId = skillId
			panel.index = i
			local Image_skill_icon = g_seekWidgetByName(panel,"Image_icon")
			local Text_skill_learn_des = g_seekWidgetByName(panel,"Text_perfect")
			local Image_skill_bg = g_seekWidgetByName(panel,"Image_bg_perfect")
			local Image_not_learn = g_seekWidgetByName(panel,"Image_not_learn")
			local Text_not_learn = g_seekWidgetByName(panel,"Text_not_learn")
			local Text_lv = g_seekWidgetByName(panel,"Text_lv")

			if needHide then
				panel:hide()
			else
				panel:show()
				UIBase:addTouchEventListenerWithType(panel, handler(self, self.openStudyInfo))
			end
			if skillId == 0 then
				Text_lv:setString("")
				Image_skill_icon:loadTexture("quality_bg_0.png",1)
				-- Text_skill_learn_des:setString(g_getStrById(347))
				-- needHide = true
				Image_skill_bg:hide()
				Image_not_learn:show()
		    	if self.heroInfo.lv >= heroData.u_SkillHole[i][1] then

		    	else
		    		-- Text_skill_learn_des:setString("")
		    		panel.skillId = -1
		    	end
			else
				Text_lv:setString(Level)
				Image_not_learn:hide()
				if Icon ~= 0 then
					Image_skill_icon:loadTexture("skill_"..Icon..".png",1)
				end
				Image_skill_bg:show()
				-- Image_skill_bg:loadTexture(imgSkill[Level],1)
				-- Text_skill_learn_des:setString(self.levelDes[Level])
			end
		end
		--学习机关闭 
		-- panel:hide()
	end
end

function UIPlayerSpriteInfo:setDatas(datas)
	self.heroInfo = datas[1]
	printLog(self.heroInfo)
	self.item = datas[2]
	print("------",#self.item)
	for i,v in ipairs(self.item) do
		printLog(v)
	end
	self._type = datas[3] or 0
	-- printLog(datas[1])
	local heroData = g_tab("TAB_Hero",self.heroInfo.configid)
	g_creatItem(false,self.Panel_sprite_item,self.heroInfo.configid)
	local Panel_star = g_seekWidgetByName(self._root,"Panel_star")
	local Text_lv = g_seekWidgetByName(self._root,"Text_lv")
	Text_lv:setString(self.heroInfo.lv)
	-- g_setStar(Panel_star,self.heroInfo.star,nil,self.heroInfo.advancelv)
	self.Text_character = g_seekWidgetByName(self._root,"Text_character")
	self.Text_character:setString(g_tab("TAB_Character",self.heroInfo.character,"s_Name"))

	if self.heroInfo.breaklv == 0 then
		self.Text_name:setString(heroData.s_Name)
	else
		self.Text_name:setString(heroData.s_Name .. "+"..self.heroInfo.breaklv)
	end
	self.Text_effe_num:setString(self.heroInfo.fight)

	for i,v in ipairs(self.Image_attrs) do
		if heroData.u_RestraintType[i] then
			v:loadTexture("heroatt (" .. heroData.u_RestraintType[i] .. ").png",1)
			v:show()
		else
			v:hide()
		end
	end
	self.Text_name:setColor(g_getColor(heroData.Quality))
	self:drawSkill()
	self:drawRune()
	self:drawLike()
	self:drawAttr()
	self:drawCollect()
end

function UIPlayerSpriteInfo:drawCollect()
	printLog(self.heroInfo.collectionlist)
	local collectionlist = self.heroInfo.collectionlist
	local u_Collect = g_tab("TAB_Hero",self.heroInfo.configid,"u_Collect")
	for i,v in ipairs(self.Panel_collect_items) do
		if u_Collect[i] then
			local Image_bg = g_seekWidgetByName(v,"Image_bg")
			local Image_icon = g_seekWidgetByName(v,"Image_icon")
			local Image_quality = g_seekWidgetByName(v,"Image_quality")
			local Text_lv = g_seekWidgetByName(v,"Text_lv")
			local Panel_star = g_seekWidgetByName(v,"Panel_star")
			local Text_name = g_seekWidgetByName(v,"Text_name")
			local netData = collectionlist[i]
			local collectId = netData.id
			local collectData = g_tab("TAB_Collect",collectId)
			if netData.lv == 0 then
				Text_lv:setString(netData.lv)
			else
				Text_lv:setString(netData.lv)
			end
			local starQ = 0
			if netData.gradeid == 0 then
				starQ = 0
				Image_quality:loadTexture("quality_" .. netData.gradeid + 1  .. ".png",1)
				Image_bg:loadTexture("quality_bg_" .. netData.gradeid + 1  .. ".png",1)
			else
				starQ = netData.gradeid - 1
				local gradeid = math.floor((netData.gradeid-1)/2+1)
				Image_quality:loadTexture("quality_" .. gradeid  .. ".png",1)
				Image_bg:loadTexture("quality_bg_" .. gradeid  .. ".png",1)
			end
			g_setCollectStar(Panel_star,netData.star,nil,starQ)
			Text_name:setString(collectData.s_CollectName)
			g_loadTextureByCode(Image_icon,"res/icon/UICollect/collect_".. collectData.Icon .. ".png",self)
		else
			v:hide()
		end
	end
end

function UIPlayerSpriteInfo:getNextAdvanceData()
	if not LocalData.tabAdvanceInfo[self.heroInfo.configid] then
		return
	end
	return LocalData.tabAdvanceInfo[self.heroInfo.configid][self.heroInfo.advancelv+1]
end


function UIPlayerSpriteInfo:getNowAdvanceData()
	if not LocalData.tabAdvanceInfo[self.heroInfo.configid] then
		return
	end
	return LocalData.tabAdvanceInfo[self.heroInfo.configid][self.heroInfo.advancelv]
end

return UIPlayerSpriteInfo