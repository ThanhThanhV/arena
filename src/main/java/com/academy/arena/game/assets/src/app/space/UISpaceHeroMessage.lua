local UISpaceHeroMessage = class("UISpaceHeroMessage",UIBase)

function UISpaceHeroMessage:onInit()
    self.csbPath = "res/ccs/UISpaceHeroMessage.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = self._args.heroData
    self.heroData = self.data
    self.hero = g_tab("TAB_Hero",self.data.configid)
    self.Panel_102 = g_seekWidgetByName(self._root,"Panel_102")
    self.Button_culture_mark = g_seekWidgetByName(self._root, "Button_culture_mark", handler(self, self.showMoreBaseInfo))
    self.Button_culture_mark:setLocalZOrder(1)
    self.nodes.Text_aptitude_num:setString(self.hero.s_ShowQuality)
    local nitem = G_ItemAll:icon({configid = self.data.configid,netData = self.data})
    self.Panel_102:addChild(nitem)
    self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
    self.Text_hero_name:setString(self.hero.s_Name)
    self.Text_advanced_des = g_seekWidgetByName(self._root,"Text_advanced_des")
    self.HeroTypes = {
		"common_28.png",
		"common_29.png",
		"common_30.png",
		"common_31.png",
	}
    self.Image_culture_attribute = g_seekWidgetByName(self._root,"Image_culture_attribute")
    self.Image_culture_attribute:loadTexture(self.HeroTypes[self.hero.HeroType],1)

    self.nodes.Image_follow_level:hide()
    self.step = {}
	self.step_bg = {}
	-- dump(self.data.breaklv)
	local elevateStarInfo = LocalData.getElevateStarInfo(self.data.configid,self.data.star)
	local maxBreakLv = elevateStarInfo.MaxBreakLv
    for i=1,6 do
        local step = g_seekWidgetByName(self._root,"Image_step_"..i)
        local step_bg = g_seekWidgetByName(self._root,"Image_step_bg_"..i)
        if self.data.breaklv <i then
            step:hide()
        else
            step_bg:show()    
		end
		if i >maxBreakLv then
			step:hide()
			step_bg:hide()
		end
        table.insert( self.step,step )
        table.insert( self.step_bg,step_bg )
    end

    self.Text_culture_power = g_seekWidgetByName(self._root,"Text_culture_power")
    self.Text_culture_power:setString(self.data.fight)
    self.att = {}

    for i=2,5 do
        local att = g_seekWidgetByName(self._root,"Panel_att_"..i)
        local Image_att_icon = g_seekWidgetByName(att,"Image_att_icon")
        local Text_att_name = g_seekWidgetByName(att,"Text_att_name")
        local Text_att_num = g_seekWidgetByName(att,"Text_att_num")

		
		-- dump(attNum)
        local match = false
		for k,p in ipairs(self.data.attribute) do
            if p.id == i+16 then
            	local attNum = g_tab("TAB_Attribute",p.id)
                Text_att_num:setString(p.value)
                Text_att_name:setString(attNum.s_Describe)
                g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..attNum.Icon..".png",self)
            end    
        end    
        table.insert( self.att,att )
    end

    self.Button_culture_mark = g_seekWidgetByName(self._root,"Button_culture_mark",handler(self,self.mark))
    self.Button_comment = g_seekWidgetByName(self._root,"Button_comment",handler(self,self.comment)):hide()


    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_line = g_seekWidgetByName(self._root,"Panel_line")
    self.Image_3 = g_seekWidgetByName(self._root,"Image_3")
    self.Text_level_num = g_seekWidgetByName(self._root,"Text_level_num")
    self.Text_level_num:setString(self.data.lv)
    self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show")
    self.Panel_skill_1 = g_seekWidgetByName(self._root,"Panel_skill_1")
    local line = self.Panel_line:clone()
    local starMd = LocalData.getHeroBaseInfo(self.data.configid,self.data.star)
    dump(starMd)
    if self.data.skinid > 0 then
		g_loadTextureByCode(self.Image_3,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..g_tab('TAB_Skin', self.data.skinid, 's_ModelId')..".png",self)
	else
		g_loadTextureByCode(self.Image_3,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..".png",self)
	end
	self.raceImgs = {
		"common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
	self.Image_att = g_seekWidgetByName(self._root,"Image_att")
	self.Image_att:loadTexture(self.raceImgs[g_tab("TAB_Hero",self.data.configid).HeroRace],1)
	--技能
    self.skill = {}
    for i=1,4 do
        local skill = g_seekWidgetByName(self.Panel_skill_show,"Image_skill_bg_"..i)
        table.insert( self.skill,skill )

		local skillNetInfo = self.data.fixed_skill[i]
		local Image_skill_icon = g_seekWidgetByName(skill,"Image_skill_icon")
        g_disGray(skill)
		g_disGray(Image_skill_icon)
		if self.hero.u_SkillID[i] and self.hero.u_SkillID[i] ~= 0 and skillNetInfo then
			local nowLv = skillNetInfo.lv
			if nowLv == 0 then
				nowLv = 1
			end
			local skillGroupId = self.hero.u_SkillID[i]
			local skillInfo = LocalData.skillModel[skillGroupId][nowLv]
			local icon = skillInfo.Icon
			local Quality = skillInfo.Quality
			skill:show()
			local Text_skill_lv = g_seekWidgetByName(skill,"Text_skill_lv")
			g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",DlgManager._border,{skillGroupId,nowLv,skillNetInfo.unlock})
			end)
			if GAME_NAME == "xiyou" then
			else
				skill:loadTexture("quality_bg_" .. Quality .. ".png",1)
			end
			Text_skill_lv:setString(nowLv)
			if skillNetInfo.unlock == 0 then
				g_gray(skill)
				g_gray(Image_skill_icon)
			end
		else
			skill:hide()
		end
    end
    -- self.ListView_1:pushBackCustomItem(skillItem)
    -- self.ListView_1:pushBackCustomItem(line)
	
	
	--装备
	self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip")
	local equipItem = self.Panel_equip:clone()
    self.equip = {}
    dump(self.data.soul_hole)
    for i=1,4 do
        local equip = g_seekWidgetByName(equipItem,"Panel_equip_"..i)
        table.insert( self.equip,equip )

        local Button_equ_add = g_seekWidgetByName(equip,"Button_equ_add")
		local Image_equ_bg = g_seekWidgetByName(equip,"Image_equ_bg")
		local Panel_item = g_seekWidgetByName(equip,"Panel_item",handler(self,self.touchEquip))
		Panel_item:removeAllChildren()
		Panel_item.equipIndex = i
		Button_equ_add.equipIndex = i
		local equipConfigid = self.data.equip_hole[i]
		equip.data = self.data.equip_hole[i]
		Panel_item.data = self.data.equip_hole[i]
		if equipConfigid and equipConfigid ~=0 then
			local itemData = g_tab("TAB_Item",equipConfigid)
			local data = {}
			data.configid = equipConfigid
			print("-=-=-=-=-=-=-=-=-=-装备id:",equipConfigid)
			data.star = itemData.Star
		
			Button_equ_add:hide()
			local nitem = G_ItemAll:icon({configid = equipConfigid,netData = { star = g_tab("TAB_Item",equipConfigid,"Star")}})
			 local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
            local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg")
            if self.data.soul_hole[i] and self.data.soul_hole[i] ~= -1 then
                Image_soul_bg:show()
                Text_soul_lv:setString(string.format( g_getStrById(1319),self.data.soul_hole[i]))
            end
			Panel_item:addChild(nitem)
			Button_equ_add:hide()
		else
			Image_equ_bg:loadTexture("quality_bg_0.png",1)
            Button_equ_add:show()
        end    
    end
    

    for i=1,2 do
        local rune = g_seekWidgetByName(equipItem,"Panel_equip_sp_"..i)
        local Button_sp_add = g_seekWidgetByName(rune,"Button_sp_add")
		Button_sp_add.runeIndex = i
		local Image_sp_bg = g_seekWidgetByName(rune,"Image_sp_bg")
		local Image_sp_icon = g_seekWidgetByName(rune,"Image_sp_icon")
		Image_sp_icon:hide()
		Button_sp_add:show()
		local u_Rune = self.hero.u_Rune
		local needHeroLv
		local runeType
		local needHeroStar
		dump(u_Rune[i])
		if u_Rune[i] then
			 runeType = u_Rune[i][1]
			 needHeroLv = u_Rune[i][2]
			 needHeroStar = u_Rune[i][3]
			 rune.data = self.data.rune_hole[i]
			if self.data.lv < needHeroLv or self.data.star < needHeroStar then
				
				-- Image_sp_icon:hide()
				-- Button_sp_add:hide()
			else
				local runeConfigid
				if self._args.item then					
					for k,p in ipairs(self._args.item) do
						if p.id == self.data.rune_hole[i] then
							runeConfigid = p
							break
						end
					end
				elseif self.data.item and #self.data.item > 0 then
					for i_,v_ in ipairs(self.data.item.rune) do
						if v_.id == self.data.rune_hole[i] then
							runeConfigid = v_
							break
						end
					end	
				else
					runeConfigid =  ItemCache.getItemInfo(self.data.rune_hole[i])
				end
				if runeConfigid and runeConfigid ~=0 then
					local itemData = g_tab("TAB_Item",runeConfigid.configid)
					Image_sp_bg:loadTexture("quality_bg_" .. itemData.Quality .. ".png",1)
					g_loadTextureByCode(Image_sp_icon,"res/icon/Item/item_"..itemData.Icon..".png",self)
					local data  = {score = runeConfigid.score, configid = runeConfigid.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = 1,data = runeConfigid,item = self._args.item}
					Image_sp_icon.data = data
					UIBase:addTouchEventListenerWithType(Image_sp_icon,handler(self, self.touchRune))
					Image_sp_icon:show()
					Button_sp_add:hide()
				else
					Image_sp_icon:hide()
					Image_sp_bg:loadTexture("quality_bg_0.png",1)
					Button_sp_add:show()
				end
			end
		end
    end
	self.ListView_1:pushBackCustomItem(equipItem)

	-- 天赋
    self.gifskill = {}
    self.Panel_skill_1 = g_seekWidgetByName(self._root,"Panel_skill_1")
	local talent = self.Panel_skill_1:clone()
    for i=1,3 do
        local gifskill = g_seekWidgetByName(talent,"Image_gifskill_bg_"..i):hide()
        table.insert(self.gifskill,gifskill )
    end
    self.ListView_1:pushBackCustomItem(talent)
	self.Text_296 = g_seekWidgetByName(talent,"Text_296")

	if #self.data.learn_skill ~= 0 then
		self.Text_296:hide()
		for i,v in ipairs(self.gifskill) do
			v:show()
			local Image_gifskill_icon = g_seekWidgetByName(v,"Image_gifskill_icon")
			local Text_gifskill_lv = g_seekWidgetByName(v,"Text_gifskill_lv")
			local Image_frame = g_seekWidgetByName(v,"Image_frame")
			local Button_gifskill = g_seekWidgetByName(v,"Button_gifskill"):hide()
			if Image_frame then
				Image_frame:hide()
			end
			if self.data.learn_skill[i] and self.data.learn_skill[i] > 0 then
				local skillData = g_tab("TAB_Skill",self.data.learn_skill[i])
				if GAME_NAME == "xiyou" then
				else
					v:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
				end
				g_loadTextureByCode(Image_gifskill_icon,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
				Image_gifskill_icon:show()
				Text_gifskill_lv:setString(skillData.Level)
				UIBase:addTouchEventListenerWithType(v,function()
					g_openDlgWithName("UITipsSkill",DlgManager._border,{self.data.learn_skill[i],skillData.Level})
				end)
			else
				Button_gifskill:show()
				Image_gifskill_icon:hide()
				Text_gifskill_lv:setString("")
				if GAME_NAME == "xiyou" then
				else
					v:loadTexture("quality_bg_0.png",1)
				end
			end
		end
	end
	self.Panel_treasure = g_seekWidgetByName(self._root,"Panel_treasure")
	local treasureItem = self.Panel_treasure:clone()
	self.Image_suit_bg_1 = g_seekWidgetByName(treasureItem,"Image_suit_bg_1"):hide()
	self.Image_suit_bg_2 = g_seekWidgetByName(treasureItem,"Image_suit_bg_2"):hide()
	self.Image_tre_suit = g_seekWidgetByName(treasureItem,"Image_tre_suit"):hide()
	self.Image_tre_suit_0 = g_seekWidgetByName(treasureItem,"Image_tre_suit_0"):hide()
	self.Text_tre_suits = g_seekWidgetByName(treasureItem,"Text_tre_suits"):hide()
	self.Text_tre_suits_0 = g_seekWidgetByName(treasureItem,"Text_tre_suits_0"):hide()
	self.Text_nothing = g_seekWidgetByName(treasureItem,"Text_nothing")
	self.Panel_suit_tips = g_seekWidgetByName(treasureItem,"Panel_suit_tips")
	self.Text_active = g_seekWidgetByName(treasureItem,"Text_ active"):hide()
	self.kindof = {}
	local canlook = true
	if self.data.star < 6 then
		canlook = false
		treasureItem:hide()
	end
	local num = 0
	if not self.data.treasure_hole then
		self.data.treasure_hole = {0, 0, 0, 0}
	end
	for i,v in ipairs(self.data.treasure_hole) do
		if v ~= 0 then
			num = num + 1
		end
	end
	
	if num > 0 then
		canlook = true
	end
	if self._args.item then
		for i_,v_ in ipairs(self.data.treasure_hole) do
			if v_ ~= 0 then
				for k,p in ipairs(self._args.item) do
					if v_ == p.id then
						canlook = true
						break
					end
				end
			end
		end	
	elseif self.data.item and #self.data.item > 0 then
		for i_,v_ in ipairs(self.data.treasure_hole) do
			if v_ ~= 0 then
				for k,p in ipairs(self.data.item.trues) do
					if v_ == p.id then
						canlook = true
						break
					end
				end
			end
		end	
	else
		if ItemCache.getItemInfo(self.data.treasure_hole[i]) then
			canlook = true
		end
	end
	dump(canlook)
	print("***********************************")
	if canlook then
		local trecount = {}
		local hastres = false
		for i = 1,4 do
			local Button_equ = g_seekWidgetByName(treasureItem,"Button_equ_"..i,handler(self,self.onBtnEqu))
			local Image_equ = g_seekWidgetByName(treasureItem,"Image_equ_"..i)
			-- Button_equ:removeAllChildren()
			if self.data.treasure_hole[i] and self.data.treasure_hole[i] ~= 0 then
				local treasureData
				if self._args.item then
					for k,p in ipairs(self._args.item) do
						if p.id == self.data.treasure_hole[i] then
							treasureData = p
						end
					end
				elseif self.data.item and #self.data.item > 0 then
					if self.data.treasure_hole[i] ~= 0 then
						for k,p in ipairs(self.data.item.trues) do
							if self.data.treasure_hole[i] == p.id then
								treasureData = p
								break
							end
						end
					end
				else
					treasureData = ItemCache.getItemInfo(self.data.treasure_hole[i])
				end
				-- local tre = g_tab("TAB_Treasure", config)
				if treasureData then
					hastres = true
					local nitem = G_ItemAll:icon({configid = treasureData.configid})
					-- if not trecount[tre.Type] then
						-- trecount[tre.Type] = {}
					-- end
					-- if not trecount[tre.Type][tre.Star] then
						-- trecount[tre.Type][tre.Star] = {}
					-- end
					-- table.insert(trecount[tre.Type][tre.Star], tre)
					Image_equ:addChild(nitem)
					local item = {}
					if self._args.item then
						item = self._args.item
					elseif self.data.item then
						item = self.data.item.trues
					else
						item = nil	
					end
					g_showItemTips(Button_equ,{configid = treasureData.configid,netData = treasureData,heroData = self.data ,item = item})
					-- dump(ItemCache.getItemInfo(self.data.treasure_hole[i]))
				end
			end
		end
		-- dump(trecount)
		-- local count = 0
		-- local star = 0
		-- for i,v in ipairs(g_tabSrc('TAB_TreasureSuitAtt')) do
		-- 	if trecount[1][v.Type] then
		-- 		for k,j in pairs(trecount[v.Type]) do
		-- 			-- dump(j)
		-- 			-- dump(j[k].Star)
		-- 			if  star == 0 or star <= j[k].Star  then
		-- 				star = j[k].Star
		-- 			end
		-- 			count = count + 1
		-- 		end
		-- 		if count / 4 == 4 then
		-- 			self.Text_tre_suits:setString(star..4)
		-- 			break
		-- 		elseif count / 4 >= 2 then
		-- 			
		-- 		end
		-- 	end
		-- end
		if canlook then
			-- self.ListView_1:pushBackCustomItem(self.Panel_line:clone())
			self.ListView_1:pushBackCustomItem(treasureItem)
		end
		--补完
	self.Panel_aid = g_seekWidgetByName(self._root,"Panel_aid")

	local aidskill = self.Panel_aid:clone()
	-- dump(self.data)
	self.Panel_aids = {}
	for i=1,3 do
		local Panel_aid = g_seekWidgetByName(aidskill,"Image_aid_bg_"..i)
		Panel_aid.aidIndex = i
		Panel_aid.starid = 0
		table.insert(self.Panel_aids,Panel_aid)
	end
	local lineId  = 0
	self.skill = {}
	self.rounds = {}
	self.needstarid = {}
	local round = 0
	local selectSkill = self.heroData.aid_skill_index
	if #selectSkill > 0 then
		for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
			if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then
				if self.heroData.starid >= v.StarId and #v.u_Skill >= 1 then
					local data = {}
					data.starid = v.StarId
					if selectSkill[v.StarId] == 0 then
						data.skill = 0
					else
						data.skill = v.u_Skill[selectSkill[v.StarId]]
						
					end
					dump(data)
					table.insert(self.skill,data) 
					
				end

				if self.heroData.starid == v.StarId then
					round = v.Round
				end
				if #v.u_Skill >= 1 then
					table.insert(self.rounds,v.Round)
					table.insert(self.needstarid,v.StarId)
				end
			end
		end
		table.sort(self.skill,function (a,b)
			return a.starid < b.starid
		end)
		if #self.skill > 3 then
			for i,v in ipairs(self.skill) do
				if v.skill ~= 0 and i >3 then
					self.skill[i-3] = v
				end	
			end
		end	
		dump(self.skill)
	end
		for i,v in ipairs(self.Panel_aids) do
			local Image_aid_icon = g_seekWidgetByName(v,"Image_aid_icon"):hide()
			local Text_aid_lv = g_seekWidgetByName(v,"Text_aid_lv"):hide()
			local Image_frame = g_seekWidgetByName(v,"Image_frame")
			local Button_aid = g_seekWidgetByName(v,"Button_aid"):hide()
				if Image_frame then
					Image_frame:hide()
				end
			if self.skill[i] and self.skill[i].skill ~= 0 then
				Image_aid_icon:show()
				local skillIcon =  g_tab("TAB_Skill",self.skill[i].skill)
				self:addTouchEventListenerWithType(v,function()
					g_openDlgWithName("UITipsSkill",DlgManager._border,{self.skill[i].skill,nil,nil,true})
				end)
				g_loadTextureByCode(Image_aid_icon,"res/icon/Skill/skill_"..skillIcon.Icon..".png",self)
			else
				Button_aid:show()
			end
		end
	
	self.ListView_1:pushBackCustomItem(aidskill)
		if hastres then
			local nowsuit =  self:tt()
			local isLock = true
			local list = g_getStrById(3860)
			self.Text_active:setString(g_getStrById(690)..":")
			for i,v in ipairs(g_tabSrc('TAB_TreasureSuitAtt')) do
				for j,k in ipairs(nowsuit) do
					if k[1] == v.Type and k[2] == v.Star then
						self.Text_nothing:hide()
						if k[3] == v.u_SuitAtt[2][1] then
							-- self.Text_tre_suits:setString(4)
							self.Image_suit_bg_1:show()
							self.Text_active:show()
							self.Text_tre_suits:show()
							self.Image_tre_suit:show()
							-- self.Text_tre_suits:setString(v.Star..g_getStrById(2629 + v.Type)..g_getStrById(2776))
							g_loadTextureByCode(self.Image_tre_suit,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
							local suit = g_getStrById(2629 + v.Type)
							dump(list)
							self.Text_tre_suits:setString(string.format(list,v.Star,suit,v.u_SuitAtt[2][1]))
							break

						elseif k[3] >= v.u_SuitAtt[1][1] then
							if isLock then
								self.Image_suit_bg_1:show()
								self.Text_active:show()
								self.Text_tre_suits:show()
								self.Image_tre_suit:show()
								-- self.Text_tre_suits:setString(v.Star..g_getStrById(2629 + v.Type)..g_getStrById(2776))
								g_loadTextureByCode(self.Image_tre_suit,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
								local suit = g_getStrById(2629 + v.Type)
								dump(list)
								self.Text_tre_suits:setString(string.format(list,v.Star,suit,v.u_SuitAtt[1][1]))
								isLock = false
							else

								self.Image_suit_bg_2:show()
								self.Image_tre_suit_0:show()
								self.Text_tre_suits_0:show()
								-- self.Image_tre_suit_0
								local suit1 = g_getStrById(2629 + v.Type)
								self.Text_tre_suits_0:setString(string.format(list,v.Star,suit,v.u_SuitAtt[1][1]))
								g_loadTextureByCode(self.Image_tre_suit_0,"res/icon/UITreasureSuit/treasuresuit_"..v.Type..".png",self)
								self.Text_tre_suits_0:setString(string.format(list,v.Star,suit1,v.u_SuitAtt[1][1]))
							end
							
						end
					end
				end
			end
		end
	else
	end
	if g_is_ios_check then
	else
		self.Panel_card_1 = g_seekWidgetByName(self._root,"Panel_card_1")
		self.Panel_item_card = g_seekWidgetByName(self.Panel_card_1,"Panel_item")
		self.Button_equ_add_card = g_seekWidgetByName(self.Panel_card_1,"Button_equ_add")
		self.Image_level_bg = g_seekWidgetByName(self.Panel_card_1,"Image_level_bg"):hide()
		self.Text_level = g_seekWidgetByName(self.Image_level_bg,"Text_level")
		if self.data.totemid and self.data.totemid ~= 0 then
			self.Image_level_bg:show()
			local totemData = g_tab("TAB_Totem",self.data.totemid)

			if self._args.totem and next(self._args.totem) and #self._args.totem > 0 then
				local data = {}
				for i,v in ipairs(self._args.totem) do
					if v.configid == self.data.totemid then
						data = v
						break
					end
				end
				if data.configid then
					local Quality = 3
					for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
						if v.Type == data.configid and v.Grade == data.grade then
							Quality = v.Quality
							break
						end
					end
					local tData = table.clone(totemData)
					tData.Quality = Quality
					local nitem = G_ItemAll:icon({configid = totemData.Icon,netData =tData })
					self.Panel_item_card:addChild(nitem)
					self.Button_equ_add_card:hide()
					self.Panel_card_1.data = totemData
					self.Text_level:setString(string.format( g_getStrById(361),data.lv ))
					UIBase:addTouchEventListenerWithType(self.Panel_card_1,handler(self,self.showCardTips))
				else
					self.Text_level:hide()
					self.Image_level_bg:hide()
				end
			else
				self.Text_level:setString(string.format( g_getStrById(361),CardCache.getCard(self.data.totemid).lv ))

				local nitem = G_ItemAll:icon({configid = totemData.Icon})
				self.Panel_item_card:addChild(nitem)
				self.Button_equ_add_card:hide()
				self.Panel_card_1.data = totemData
				UIBase:addTouchEventListenerWithType(self.Panel_card_1,handler(self,self.showCardTips))
			end
		end
	end
	if g_is_ios_check then
	else
		self.Panel_unique_1 = g_seekWidgetByName(self._root,"Panel_unique_1")
		self.Image_equ_bg = g_seekWidgetByName(self.Panel_unique_1,"Image_equ_bg")
		self.Panel_item = g_seekWidgetByName(self.Panel_unique_1,"Panel_item")
		self.Button_equ_add = g_seekWidgetByName(self.Panel_unique_1,"Button_equ_add")
		self.Image_level_bg = g_seekWidgetByName(self.Panel_unique_1,"Image_level_bg"):hide()
		self.Image_4 = g_seekWidgetByName(self.Panel_unique_1,"Image_4"):hide()
		self.Panel_force_star = g_seekWidgetByName(self.Panel_unique_1,"Panel_force_star"):hide()
		self.Text_force_level = g_seekWidgetByName(self.Panel_unique_1,"Text_force_level")
		self.Panel_force_star.initx = self.Panel_force_star:getPositionX()

		if  self.data.orbmentid and self.data.orbmentid ~= 0 then
			local orbmentStar = nil
			local orbmentData = nil
			if self._args.linedata and self._args.linedata.orbment and #self._args.linedata.orbment > 0 then
				for _, v in ipairs(self._args.linedata.orbment) do
					for _, id in pairs(v.heroids) do
						if self.data.id == id.value then
							orbmentData = v
							orbmentStar = v.star
							break
						end
					end

					if orbmentStar then
						break
					end
				end
			else
				orbmentData = orbmentCache.info[self.heroData.orbmentid]
				orbmentStar = orbmentCache.info[self.heroData.orbmentid].star
			end
			self.Button_equ_add:hide()
			self.Panel_force_star:show()
			self.Image_level_bg:show()
			local data = g_tab("TAB_Orbment",self.data.orbmentid)
			local nitem = G_ItemAll:icon({configid = data.Icon,netData = {configid = data.Icon,count = 0,star = orbmentStar}})
			self.Panel_item:addChild(nitem)
			local star_1 = g_seekWidgetByName(self.Panel_force_star,"Image_star_1")
			local starData = orbmentCache.getForceAtt(data.StarID)
			for i=1,7 do
		        local star = g_seekWidgetByName(self.Panel_force_star,"Image_star_"..i):hide()
		        if i <= #starData then
		            star:show()
		            if i <= orbmentStar then
		                star:loadTexture("star_1.png",1)
		            else
		                star:loadTexture("star_0.png",1)
		            end
		        end
		    end

			 local getSkill = function(id)
				local lv = 1
				local orbmentData = orbmentCache.getOrbmentByConfigid(tonumber(self.heroData.orbmentid))
				if orbmentData then
				    lv = orbmentData.skill_lv
				end
				local data = g_tabSrc("TAB_OrbmentSkill")
				local skillLevel = 1
				for i, v in ipairs(data) do
				    if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
				        skillLevel = v.SkillGroup*10 + v.Level
				    end
				end
				return skillLevel
			end
		    local skill = getSkill(data.Skill)
		    local skillData = g_tab("TAB_Skill",skill)
		    self.Text_force_level:setString(string.format(g_getStrById(3759), skillData.Level))
			self.Panel_force_star:setPositionX(self.Panel_force_star.initx - (#starData - 1)* 0.9 * (star_1:getContentSize().width - 15) / 2 + ((self.Panel_force_star:getContentSize().width - 25) / 2))
			if orbmentData then
				orbmentData.level = orbmentData.gem_lv
				self:addTouchEventListenerWithType(self.Panel_item, handler(self, function()
					g_openDlgWithName("UITipsForce",DlgManager._border,{id = tonumber(self.data.orbmentid), data = g_tab("TAB_Orbment",tonumber(self.data.orbmentid)), orbmentData = orbmentData})
				end))
			end
		else
			self.Button_equ_add:show()
		end
	end





	if g_is_ios_check then
	else
		self.Panel_stand = g_seekWidgetByName(self._root,"Panel_stand"):show()
		self.Panel_item = g_seekWidgetByName(self.Panel_stand,"Panel_item"):hide()
		-- self.Image_level_bg = g_seekWidgetByName(self.Panel_stand,"Image_level_bg"):hide()
		-- self.Image_4 = g_seekWidgetByName(self.Panel_stand,"Image_4"):hide()
		-- self.Text_level = g_seekWidgetByName(self.Panel_stand,"Text_level")
		-- self.Text_class = g_seekWidgetByName(self.Panel_stand,"Text_class")
		self.Button_stand_add = g_seekWidgetByName(self.Panel_stand,"Button_stand_add"):show()
		local standdata
		if self.data.stand_id and self.data.stand_id ~= 0 then
			if self._args.stand and next(self._args.stand) then
				local data = {}
				for i,v in ipairs(self._args.stand) do
					if v.heroid == self.data.id then
						standdata = v
						break
					end
				end
			else
				standdata = ExclusiveCache.getExclusive(self.data.id)
			end
			local gradecfg
            if standdata == nil or standdata == "" or standdata == {} then 
               return
            end
            dump(standdata)
            for i,v in ipairs(g_tabSrc('TAB_Stand')) do
				if v.Hero == self.data.configid then
					gradecfg = v
				end
			end
			local configid = gradecfg.Icon
			-- local nItem = G_ItemAll:icon({configid = configid})
			-- self.Panel_item:addChild(nItem)
			local localData = g_tab("TAB_Item",configid)
			self.Button_stand_add:loadTextureNormal(g_getdecode("res/icon/Item/item_"..localData.Icon..".png",0))
			self.Button_stand_add:loadTexturePressed(g_getdecode("res/icon/Item/item_"..localData.Icon..".png",0))
			local rot = cc.RotateBy:create(0.5, 15)
			local roteEnd = cc.CallFunc:create(function ()
			
			end)
			local seq = cc.Spawn:create(rot,roteEnd)
		    local action_ = cc.RepeatForever:create(seq)
		    self.Button_stand_add:runAction(action_)
			local func = function()
				g_openDlgWithName("UIStandTips",DlgManager._border,{heroData = self.data,heroStandDate = standdata,standData = gradecfg})
			end
			UIBase:addTouchEventListenerWithType(self.Panel_stand,handler(self,func))
		else
			self.Button_stand_add:hide()
			self.Panel_stand:hide()
		end


		local excldata
		if self.data.exclusive_id and self.data.exclusive_id ~= 0 then
			if self._args.exclusive and next(self._args.exclusive) then
				local data = {}
				for i,v in ipairs(self._args.exclusive) do
					if v.id == self.data.exclusive_id then
						excldata = v
						break
					end
				end
			else
				excldata = ExclusiveCache.getExclusive(self.data.exclusive_id)
			end
			local gradecfg
            if excldata == nil or excldata == "" or excldata == {} then 
               return
            end
 			for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
				if v.Type == excldata.configid and v.Grade == excldata.grade then
					gradecfg = v
				end
			end
			-- if gradecfg then
			-- 	local gitem = g_itemnodes_cp['ItemShow']:clone()
			-- 	gitem:setPosition(cc.p(0,0))
			-- 	for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
			-- 		if v:getName() == 'Image_bg' or v:getName() == 'Image_icon' then
			-- 		else
			-- 			v:hide()
			-- 		end
			-- 	end
			-- 	self.Text_level:setString(string.format(g_getStrById(361), excldata.level))
			-- 	self.Text_class:setString(excldata.grade)
			-- 	self.Image_4:show()
			-- 	self.Image_level_bg:show()
			-- 	g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
				
			-- 	g_loadTextureByCode(g_seekWidgetByName(gitem, 'Image_icon'),"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', excldata.configid, 'Icon')..".png",self)
			-- 	self.Panel_item:addChild(gitem)
			-- 	UIBase:addTouchEventListenerWithType(self.Panel_unique_1,handler(self,self.showExclusiveTips))
			-- end
		end
		self:drawEeleExclusive(excldata,gradecfg)
	end
	self.Image_follow_level = g_seekWidgetByName(self._root,"Image_follow_level"):hide()
	local FollowerRank = RankCache.getFollowerRankbyHeroid(self.data.id,self.data.configid)
	if FollowerRank and FollowerRank.rank <= g_tab("TAB_GlobleValue",10418,"Value")  then
		self.Image_follow_level:show()
		local Text_follow_level_num = g_seekWidgetByName(self.Image_follow_level,"Text_follow_level_num")
		Text_follow_level_num:setString(string.format(g_getStrById(4339), FollowerRank.rank))
	end

end

function UISpaceHeroMessage:showMoreBaseInfo()
	g_openDlgWithName("UIMyHeroAttribute",DlgManager._border,self.heroData)
end

function UISpaceHeroMessage:drawEeleExclusive(excldata,gradecfg)
	local Panel_item = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Panel_unique_item")
	local Image_4 = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_class")
	local Text_class = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_class_num")
	local Image_level_bg = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_level")
	local Text_level = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_unique_num")
	local Image_unique_item = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_item")
	local kok
	for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
		if v.Hero == self.heroData.configid then
			kok = true
		end
	end
	if not kok then
		self.nodes.Panel_hero_unique:hide()
		return
	end
	self.nodes.Panel_hero_unique:show()
	-- if self.heroData.exclusive_id > 0 then
		if self.heroData.star >= g_tab('TAB_GlobleValue', 10296, 'Value') then
			self.nodes.Image_unique_lock:hide()
		end
        local levelcfg
		local getExclsGrade = function(config, grade)
			for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
				if v.Type == config and v.Grade == grade then
                    return v
				end
			end
		end
		local getExclsLevel = function(config, level)
			for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
				if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
					return v
				end
			end
		end
       self.nodes.Panel_unique_bg_effect:removeAllChildren()
       self.nodes.Panel_unique_lock_effect:removeAllChildren()
		print('self.heroData.exclusive_id', self.heroData.exclusive_id)
		if self.heroData.exclusive_id > 0 and excldata.configid then
			-- excldata = excldata
			levelcfg = getExclsLevel(excldata.configid, excldata.level)
			-- gradecfg = getExclsGrade(excldata.configid, excldata.grade)
			Image_4:show()
			Image_level_bg:show()
			g_disGray(self.nodes.Image_unique_item)
			-- g_disGray(g_seekWidgetByName(gitem, 'Image_icon'))

			 local effect = GameEffect.createEffect(self,4, 212, nil, nil, false, true)
			effect:setPosition(cc.p(self.nodes.Panel_unique_bg_effect:getContentSize().width / 2, self.nodes.Panel_unique_bg_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation_1",true)
			effect:addTo(self.nodes.Panel_unique_bg_effect)
			UIBase:addTouchEventListenerWithType(self.nodes.Panel_unique_bg_effect,function ( ... )
				g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = excldata, look = true})
			end)
			self.nodes.Image_unique_lock_bg:hide()
            self.nodes.Image_unique_lock:hide()
			-- g_gray(g_seekWidgetByName(gitem, 'Image_bg'))
			-- g_gray(g_seekWidgetByName(gitem, 'Image_icon'))
		else
			for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
				if v.Hero == self.heroData.configid then
					excldata = ExclusiveCache.getExclusive(0, i)
					levelcfg = getExclsLevel(excldata.configid, excldata.level)
					gradecfg = getExclsGrade(excldata.configid, excldata.grade)
					break
				end
			end
			Image_4:hide()
			Image_level_bg:hide()
			g_gray(self.nodes.Image_unique_item)
			self.nodes.Image_unique_lock_bg:show()
			self.nodes.Image_unique_lock:show()
		end
		self.excldata = excldata
		Text_level:setString(string.format(g_getStrById(361), excldata.level))
		Text_class:setString(excldata.grade)
		if excldata.grade > 0 then
			Image_4:show()
		else
			Image_4:hide()
		end
		-- Panel_item:removeAllChildren()
		-- Panel_item:addChild(gitem)
		-- Panel_item:show()
		-- g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
		if excldata.configid then
			g_loadTextureByCode(self.nodes.Image_unique_item,"res/icon/UIHeroUnique/herounique_r_"..g_tab('TAB_Exclusive', excldata.configid, 'Icon')..".png",self)
		else
			g_gray(self.nodes.Image_unique_item)
		end
	-- else
	-- 	Image_4:hide()
	-- 	Image_level_bg:hide()
	-- 	g_gray(self.nodes.Image_unique_item)
	-- 	self.nodes.Image_unique_lock_bg:show()
	-- 	self.nodes.Image_unique_lock:show()
		-- self.nodes.Panel_hero_unique:hide()
end

function UISpaceHeroMessage:showCardTips( sender )
	if self._args.totem and next(self._args.totem) and #self._args.totem > 0 then
		local data = {}
		for i,v in ipairs(self._args.totem) do
			if v.configid == self.data.totemid then
				data = v
			end
		end
		dump(data)
		g_openDlgWithName("UITipsCard",DlgManager._tips,{data = data})
	else
		g_openDlgWithName("UITipsCard",DlgManager._tips,{data = CardCache.getCard(self.data.totemid)})
	end
end

function UISpaceHeroMessage:showExclusiveTips( sender )
	if self._args.exclusive and next(self._args.exclusive) then
		local data = {}
		for i,v in ipairs(self._args.exclusive) do
			if v.heroid == self.data.id then
				data = v
			end
		end
		dump(data)
		g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = data, look = true})
	else
		g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = ExclusiveCache.getExclusive(self.data.exclusive_id), look = true})
	end
end
	
function UISpaceHeroMessage:tt()
	local a = {}
	for i,v in ipairs(self.data.treasure_hole) do
		if v ~= 0 then
			local treasureData
				if self._args.item then
					for k,p in ipairs(self._args.item) do
						if p.id == v then
							treasureData = p
						end
					end
				elseif self.data.item then
					for i_,v_ in ipairs(self.data.treasure_hole) do
						if v_ ~= 0 then
							for k,p in ipairs(self.data.item.trues) do
								if v_ == p.id then
									treasureData = p
									break
								end
							end
						end
					end	
				else
					treasureData = ItemCache.getItemInfo(v)
				end
			local data = g_tab('TAB_Treasure',treasureData.configid)
			local b = {}
			b[1] = data.Type
			b[2] = data.Star
			b[3] = 1
			table.insert(a,b)
		end	
	end
	a = self:merge(a)
	return a
end	

function UISpaceHeroMessage:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            -- re[2] = re[2] + v[2]
            if re[2] and re[2] > v[2] then
            	re[2] = v[2]
            else
            	re[2] = re[2] or v[2]
            end	

            re[3] = re[3] + v[3]
        else
            table.insert(tempx,{ v[1],v[2],v[3]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end


function UISpaceHeroMessage:onBtnEqu()
	print(123)
	dump(self.data.treasure_hole)

end


function UISpaceHeroMessage:touchRune(sender)
	g_openDlgWithName("UITipsRunes",DlgManager._border,sender.data)
end

function UISpaceHeroMessage:touchEquip(sender)
	local score = 0
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		local itemData = g_tab("TAB_Item",v.configid)
		if sender.data == v.configid then
			score = v.score
			break
		end
	end
	g_openDlgWithName("UITipsEquip",DlgManager._border,{configid =sender.data,score = score ,hero = {equipIndex = sender.equipIndex,heroData = self.data} })
end

function UISpaceHeroMessage:touchEquip(sender)

	local score = 0
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		local itemData = g_tab("TAB_Item",v.configid)
		if sender.data == v.configid then
			score = v.score
			break
		end
	end
	g_openDlgWithName("UITipsEquip",DlgManager._border,{configid =sender.data,score = score ,hero = {equipIndex = sender.equipIndex,heroData = self.data} })
end

function UISpaceHeroMessage:mark( )
	-- g_showTipsById(161)
	g_openDlgWithName("UIMyHeroAttribute",DlgManager._border,{data = self.data, tricklist = self._args.tricklist, hallows = self._args.hallows})

end

function UISpaceHeroMessage:comment( )
	g_showTipsById(161)
end
return UISpaceHeroMessage