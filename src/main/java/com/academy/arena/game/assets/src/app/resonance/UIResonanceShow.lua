local UIResonanceShow = class("UIResonanceShow",UIBase)

function UIResonanceShow:onInit()
	self.csbPath = 'res/ccs/UIResonanceShow.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.heroData = self._args.heroData
	-- dump(self.heroData)
	self._type = self._args._type
	if not self.heroData.id then
		self.baseHeroData = HeroCache.getHeroInfo(self.heroData.hero.heroid)
	else
		self.baseHeroData = HeroCache.getHeroInfo(self.heroData.id)	
	end	
	
	self.hero = nil

	self.Panel_children = g_seekWidgetByName(self._root,"Panel_children")

	self.Panel_parent = g_seekWidgetByName(self._root,"Panel_parent")
	self.Panel_parent:setTouchEnabled(false)
	self.Button_soul = g_seekWidgetByName(self._root,"Button_soul",handler(self,self.soul))
    
	if self._type == 1 then
		self.hero = self.baseHeroData
		self.Panel_children:hide()
		self.Panel_parent_hero = g_seekWidgetByName(self.nodes.Panel_parent,"Panel_parent_hero")
		local nitem = G_ItemAll:icon({configid = self.baseHeroData.configid, netData = self.baseHeroData})
		self.Panel_parent_hero:addChild(nitem)
		self.Text_change = g_seekWidgetByName(self.nodes.Panel_parent,"Text_change",handler(self,self.openHero))
		if g_manager:find("UIMyHero") then
            -- self.Text_change:hide()
            self.Text_change:setString(g_getStrById(4233))
            if self._args.openHeroData.id ~= self.hero.id then
            	self.Text_change:setString(g_getStrById(4143))
            end
            self:addTouchEventListenerWithType(self.Text_change, handler(self, self.openResonance))
		end	
	else

		self.Panel_parent:hide()
		self.sunHeroData = HeroCache.getHeroInfo(self.heroData.sun[self._args.index].heroid)
		self.Panel_parent_hero = g_seekWidgetByName(self.nodes.Panel_children,"Panel_parent_hero")
		local nitem = G_ItemAll:icon({configid = self.baseHeroData.configid, netData = self.baseHeroData})
		self.Panel_parent_hero:addChild(nitem)

		self.Panel_children_hero = g_seekWidgetByName(self.nodes.Panel_children,"Panel_children_hero")
		local nitem = G_ItemAll:icon({configid = self.sunHeroData.configid, netData = self.sunHeroData})
		self.Panel_children_hero:addChild(nitem)
		self.hero = self.sunHeroData
		self.Text_change = g_seekWidgetByName(self.nodes.Panel_children,"Text_change",handler(self,self.openHero))
		if g_manager:find("UIMyHero") then
			-- self.Text_change:hide()
            self.Text_change:setString(g_getStrById(4233))
            self:addTouchEventListenerWithType(self.Text_change, handler(self, self.openResonance))
		end	
	end	
	

	self.Panel_icon = g_seekWidgetByName(self._root,"Panel_icon")
	for i,v in ipairs(ResonanceCache.equipInfo) do
		if v.hero.heroid == self.heroData.hero.heroid then
			-- dump(v)
		end	
	end
	self:drawTreasure()
	self:drawRune()
	self:drawSoul()
	self:drawGift()
	self:drawEquip()
end	

function UIResonanceShow:openHero()
	local hero = self.hero
	g_manager:find("UIMainHome"):touchBtnFunc(g_seekWidgetByName(g_manager:find("UIMainHome"),"Button_btn_func7"))
	g_openDlgWithName("UIMyHero",DlgManager._ui,{allDatas = HeroCache.heroInfo,heroData = hero,selectRaceType = 6})
end

function UIResonanceShow:soul( ... )
   g_openDlgWithName("UIEquipSoul",DlgManager._ui,{heroData = self.hero})
end

function UIResonanceShow:openResonance()
	if self._type == 1 and self._args.openHeroData.id ~= self.hero.id then
		local hero = self.hero
		g_manager:find("UIMyHero"):changeTothisHero(self.hero)
		self:close()
		return
	end
    g_openDlgWithName("UIResonance", DlgManager._ui):changeType()
    self:close()
    g_manager:find("UIMyHero"):close()
end

function UIResonanceShow:addEff(node)
	node:removeAllChildren()
	local effect  = GameEffect.createEffect(self,4,26,nil,nil,false,false)
    effect:addTo(node)
	effect:setPosition(node:getContentSize().width/2,node:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
	effect:setOpacity(255*0.7)
end

function UIResonanceShow:drawEquip()
	local rewardDataNum = #self.hero.equip_hole
    local margin = self.nodes.ListView_1:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_1:getContentSize().width - allMargin - self.Panel_icon:getContentSize().width*rewardDataNum)/2
    local layout = nil
   	
    -- local equipHole = self.heroData.sun[self._args.index].equip_hole
    self.nodes.ListView_1:removeAllChildren()
    for i,v in ipairs(self.hero.equip_hole) do

        local item = self.Panel_icon:clone()
        item.index = i
        item.configid = v
        local Button_change = g_seekWidgetByName(item,"Button_change",handler(self,self.change)):hide()
        if self._type == 2 then
        end	
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local Image_break = g_seekWidgetByName(item,"Image_break"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
        local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
        local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
        Panel_item.index = i
        UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.changeEquip))
        local equipConfigid = v
        if equipConfigid and equipConfigid ~=0 then
			local itemData = g_tab("TAB_Item",equipConfigid)
			Panel_item.configid = equipConfigid
			local data = {}
			data.configid = equipConfigid
			data.star = itemData.Star
			local nitem = G_ItemAll:icon({configid = v, netData = data})
	        Panel_item:addChild(nitem)
	        -- Image_frame:show()
	        if self._args._type == 2 then
				Image_frame:show()
			elseif self._args._type == 1 then
				local needData = g_tab("TAB_ResonanceEquip",1)
				if itemData.Quality >= needData.NeedQuality and itemData.Star >= needData.NeedStar then
                    self:addEff(Panel_item_effect)
                elseif itemData.Quality > needData.NeedQuality then
                	 self:addEff(Panel_item_effect)
                else
                    g_gray(g_seekWidgetByName(nitem,"Image_icon"))
                    g_gray(g_seekWidgetByName(nitem,"Image_bg"))
				end	
			end
	    else
	    	if status == 0 then
	    		Image_break:show()
	    		Image_frame:show()
	    	else
	    		Image_break:hide()	
	    		Image_frame:hide()
	    	end	
	    	-- Image_break:show()   
		end	
       
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_1:getContentSize().width,Panel_item:getContentSize().height)
            self.nodes.ListView_1:addChild(layout)
        end
        local x = (i-1)*(self.Panel_icon:getContentSize().width + margin) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
    end
end

function UIResonanceShow:changeEquip(item)
	print(item.configid)
	if g_manager:find("UIMyHero") then
		g_manager:find("UIMyHero").equipIndex = item.index
	end
	if self._type == 2  then
		self.equipIndex = item.index
		
		local score = 0
		for i,v in ipairs(ItemCache.getItemAllInfo()) do
			local itemData = g_tab("TAB_Item",v.configid)
			if item.configid == v.configid then
				score = v.score
				break
			end
		end
		if not item.configid then
			return
		end	
		g_openDlgWithName("UITipsEquip",nil,{configid =item.configid,score = score ,hero = {equipIndex = item.index,heroData = self.hero,sunData = self.heroData.sun[self._args.index]} })
	else
		print(item.data)
		if not item.configid then
			g_openDlgWithName("UIMyHeroEquip",nil,{equipIndex = item.index,configid = item.configid,heroData = self.hero})
		else
			self.equipIndex = item.index
		
			local score = 0
			for i,v in ipairs(ItemCache.getItemAllInfo()) do
				local itemData = g_tab("TAB_Item",v.configid)
				if item.configid == v.configid then
					score = v.score
					break
				end
			end
			if not item.configid then
				return
			end	
			g_openDlgWithName("UITipsEquip",nil,{configid =item.configid,score = score ,hero = {equipIndex = item.index,heroData = self.hero,sunData = self.heroData.sun[self._args.index]} })
		end	
	end	
end

function UIResonanceShow:drawRune()
	local rewardDataNum = 2
    local margin = self.nodes.ListView_3:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_3:getContentSize().width - allMargin - self.Panel_icon:getContentSize().width*rewardDataNum)/2
    local layout = nil
   	local equiprune = 0
   	if self._args._type == 2 then
    	equiprune = self.heroData.sun[self._args.index].Rune
    end
    dump()
    self.nodes.ListView_3:removeAllChildren()
    local localHeroData = g_tab("TAB_Hero",self.hero.configid)
    for i,v in ipairs(self.hero.rune_hole) do
    	local u_Rune = localHeroData.u_Rune
		local runeType = u_Rune[i][1]
		local needHeroLv = u_Rune[i][2]
		local needHeroStar = u_Rune[i][3]
        local item = self.Panel_icon:clone()
        local Button_change = g_seekWidgetByName(item,"Button_change",handler(self,self.change)):hide()
        if self._args._type == 2 then
        	Button_change:show()
        end	
    	Button_change.index = 3
    	Button_change.pos = i
    	local status = 0
    	if g_isFinishByIndex(equiprune,i) then
    		status = 1
    	end	
    	Button_change.status = status
        item.index = i
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local Image_break = g_seekWidgetByName(item,"Image_break"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Text_lock = g_seekWidgetByName(item,"Text_lock")
        local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
        local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
        local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
        UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.changeRune))
        Panel_item.runeIndex = i
        Panel_item.status = status
        if self.hero.lv < needHeroLv or self.hero.star < needHeroStar then
        	Image_lock:show()
        	Image_break:hide()
        	Image_frame:hide()
        	Button_change:hide()
        	Panel_item:hide()
        	-- Text_lock:setString()
        	if needHeroStar ~= 0 then
				Text_lock:setString(string.format(g_getStrById(23),needHeroStar))
			elseif 	needHeroLv ~= 0 then
				Text_lock:setString(string.format(g_getStrById(7),needHeroLv))
			else
				Text_lock:hide()	
			end
        else
	        if v and v >0 then
	        	local runeConfigid =  ItemCache.getItemInfo(v)
	        	Panel_item.data = v
				local nitem = G_ItemAll:icon({configid = runeConfigid.configid, netData = runeConfigid})
		        Panel_item:addChild(nitem)
		        g_seekWidgetByName(nitem,"Text_num"):hide()
		        if self._args._type == 2 then
					if status == 0 then
		    			Image_frame:show()
		    		end
		    	elseif self._args._type == 1 then
					local needData = g_tab("TAB_ResonanceEquip",3)
					dump(runeConfigid)
					local itemData = g_tab("TAB_Item",runeConfigid.configid)
					if itemData.Quality >= needData.NeedQuality and itemData.Star >= needData.NeedStar then
                        self:addEff(Panel_item_effect)
                    else
                        g_gray(g_seekWidgetByName(nitem,"Image_icon"))
                        g_gray(g_seekWidgetByName(nitem,"Image_bg"))
					end	
				end
		        
		    else
		    	if status == 0 then
		    		Image_break:show()
		    		Image_frame:show()
		    	else
		    		Image_break:hide()
		    		Image_frame:hide()	
		    		Button_add :show()
		    	end	  
		    	if self._args._type == 1 then
		    		Image_break:hide()
		    		Image_frame:hide()
		    		Button_add:show()	
		    	end 
			end	
		end	
       
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_3:getContentSize().width,Panel_item:getContentSize().height)
            self.nodes.ListView_3:addChild(layout)
        end
        local x = (i-1)*(self.Panel_icon:getContentSize().width + margin) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
    end
end

function UIResonanceShow:changeRune(sender)
	print(self._args._type)
	print(sender.status)
	if g_manager:find("UIMyHero") then
		g_manager:find("UIMyHero").runeIndex = sender.runeIndex
	end	
	if self._args._type == 1 then
		self.runeIndex = sender.runeIndex
		if not sender.data or sender.data == 0 then
			g_openDlgWithName("UIMyHeroRune",nil,{runeIndex = sender.runeIndex,heroData = self.hero})
			-- self:close()
		else
			self.runeIndex = sender.runeIndex
			local data =  ItemCache.getItemInfo(sender.data)
			if not data then
				g_showTipsById(161)
			else
				g_openDlgWithName("UITipsRunes",nil,{configid = data.configid, data = data ,hero = {runeIndex = sender.runeIndex,heroData = self.hero} })
				-- self:close()
			end
			
		end	
	else	
		if sender.status == 0 then
			if not sender.data or sender.data == 0 then
				return 
			end
			self.runeIndex = sender.runeIndex
			local data =  ItemCache.getItemInfo(sender.data)
			if not data then
				g_showTipsById(161)
			else
				g_openDlgWithName("UITipsRunes",nil,{configid = data.configid, data = data ,hero = {runeIndex = sender.runeIndex,heroData = self.hero} })
				-- self:close()
			end
		else
			print("11111111111111",sender.status )
			if (not sender.data or sender.data == 0)  then
				
				g_openDlgWithName("UIMyHeroRune",nil,{runeIndex = sender.runeIndex,heroData = self.hero})
				-- self:close()
			else
				local data =  ItemCache.getItemInfo(sender.data)
				if not data then
					g_showTipsById(161)
				else
					g_openDlgWithName("UITipsRunes",nil,{configid = data.configid, data = data ,hero = {runeIndex = sender.runeIndex,heroData = self.hero} })
					-- self:close()
				end
			end 
		end	
	end	
end

function UIResonanceShow:drawSoul( ... )
	dump(self.hero)
	local rewardDataNum = #self.hero.fixed_skill
    local margin = self.nodes.ListView_2:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_2:getContentSize().width - allMargin - self.Panel_icon:getContentSize().width*rewardDataNum)/2
    local layout = nil
    self.nodes.ListView_2:removeAllChildren()
    -- dump(self.hero)
    for i,v in ipairs(self.hero.fixed_skill) do
        local item = self.Panel_icon:clone()
      
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local Image_break = g_seekWidgetByName(item,"Image_break"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
        local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
        local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
        UIBase:addTouchEventListenerWithType(item,handler(self,self.changeEquip))
        item.data = v
        local Button_change = g_seekWidgetByName(item,"Button_change",handler(self,self.change)):hide()
        if v and v ~= 0 then
        	local itemData = nil
        	if self.hero.equip_hole[i] ~= 0 then
				itemData = g_tab("TAB_Item",self.hero.equip_hole[i])
			end
			item.configid = self.hero.equip_hole[1]
			local localHeroData = g_tab("TAB_Hero",self.hero.configid)
			-- local  lv = 3
			-- if self.hero.soul_hole[i] == -1 or self.hero.soul_hole[i] == 0 or self.hero.equip_hole[i] ==0 then
			-- 	if self._type == 2 then
			-- 		lv = HeroCache.getHeroInfo(self.heroData.sun[self._args.index].baseid).fixed_skill[i].lv
			-- 	end	
			-- else
			-- 	lv = lv + self.hero.soul_hole[i]
			-- end	
            if self._args._type == 2 then
				Image_frame:show()
			elseif self._args._type == 1 then
				local needData = g_tab("TAB_ResonanceEquip",1)
				if itemData and itemData.Quality >= needData.NeedQuality and itemData.Star >= needData.NeedStar then
                    self:addEff(Panel_item_effect)
				end		
			end	
			local lv = v.lv
			print("11111111111111",self.hero.soul_hole[i])
			local nitem = Skill:create({skillId = localHeroData.u_SkillID[i],lv =lv ,isHide = false,isLock = 0,leftLv = true})
            Panel_item:addChild(nitem)
	    else
	    	Image_break:show()  
	    	Image_frame:show()
	    	-- if status == 0 then
	    	-- 	Image_break:show()
	    	-- else
	    	-- 	Image_break:hide()	
	    	-- end	 
		end	
       	if self._args._type == 1 then
    		Image_break:hide()	
    		Image_frame:hide()
    	end
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_1:getContentSize().width,Panel_item:getContentSize().height)
            self.nodes.ListView_2:addChild(layout)
        end
        local x = (i-1)*(self.Panel_icon:getContentSize().width + margin) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
    end
end

function UIResonanceShow:drawGift()
	local rewardDataNum = 3
    local margin = self.nodes.ListView_4:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_4:getContentSize().width - allMargin - self.Panel_icon:getContentSize().width*rewardDataNum)/2
    local layout = nil
    self.nodes.ListView_4:removeAllChildren()
    local equipskill= 0
   	if self._args._type == 2 then
    	equipskill = self.heroData.sun[self._args.index].Fixed_skill
    end
    -- dump(equipskill)
    local localHeroData = g_tab("TAB_Hero",self.hero.configid)
    for i=1,3 do
        local item = self.Panel_icon:clone()
      	
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local Image_break = g_seekWidgetByName(item,"Image_break"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Text_lock = g_seekWidgetByName(item,"Text_lock")
        local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
        local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
        local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
        local Button_change = g_seekWidgetByName(item,"Button_change",handler(self,self.change)):hide()
        if self._args._type == 2 then
        	Button_change:show()
        end	
        local u_Talent = localHeroData.u_Talent
        local needHeroStar = u_Talent[i][2]
        Button_change.index = 4
    	Button_change.pos = i
    	local status = 0
    	if g_isFinishByIndex(equipskill,i) then
    		status = 1
    	end	
    	Button_change.status = status
    	Panel_item.status = status
        Panel_item.skillIndex = i
        UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.changeGift))
        -- dump(status)
        if self.hero.star < needHeroStar then
        	Image_lock:show()
        	Image_break:hide()
        	Image_frame:hide()
        	Button_change:hide()
        	Panel_item:hide()
        	-- Text_lock:setString()
        	if needHeroStar ~= 0 then
				Text_lock:setString(string.format(g_getStrById(23),needHeroStar))
			else
				Text_lock:hide()	
			end
        else	
	        if self.hero.learn_skill[i] and self.hero.learn_skill[i] >0 then
	        	local skill = self.hero.learn_skill[i]
	        	if self._args._type == 2 and not g_isFinishByIndex(equipskill,i) then
					skill = ResonanceCache.getChildSkill( self.hero.id,skill )
				end			
				local nitem = Skill:create({skillId = skill ,isHide = true,isLock = 0})
		        Panel_item:addChild(nitem)
		        Panel_item.data = self.hero.learn_skill[i]
		        if self._args._type == 1 or status == 1 then
		        	nitem:settouchenabled(false)
		        end	
		       	if self._args._type == 2 then
					if status == 0 then
		    			Image_frame:show()
		    		end
		    	elseif self._args._type == 1 then
					local needData = g_tab("TAB_ResonanceEquip",4)
					local skill = g_tab("TAB_Skill",skill)
					if skill.Quality >= needData.NeedQuality  then
						self:addEff(Panel_item_effect)
                    else
                        g_gray(g_seekWidgetByName(nitem, "Image_skill_icon"))
                        g_gray(g_seekWidgetByName(nitem, "Image_bg"))

					end		
				end
		    else
		    	-- Image_break:show()   
		    	if status == 0 then
		    		Image_break:show()
		    		Image_frame:show()
		    	else
		    		Image_break:hide()	
		    		Image_frame:hide()
		    		Button_add:show()
		    	end	
			end	
			if self._args._type == 1 then
	    		Image_break:hide()	
	    		Image_frame:hide()
	    		Button_add:show()
	    	end
		end	
		
       	
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_1:getContentSize().width,Panel_item:getContentSize().height)
            self.nodes.ListView_4:addChild(layout)
        end
        local x = (i-1)*(self.Panel_icon:getContentSize().width + margin) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
    end
end

function UIResonanceShow:changeGift( sender )
	if self._args._type == 1 then
		if sender.data then
			g_openDlgWithName("UIMyHeroSkillUp",nil,{hero = self.hero,giftIndex = sender.skillIndex})
		else
			g_openDlgWithName("UIMyHeroGift",nil,{hero = self.hero,index = sender.skillIndex})
		end	
	else
		if sender.status == 1 then
			if sender.data then
				g_openDlgWithName("UIMyHeroSkillUp",nil,{hero = self.hero,giftIndex = sender.skillIndex})
			else
				g_openDlgWithName("UIMyHeroGift",nil,{hero = self.hero,index = sender.skillIndex})
			end	
		else

		end	
	end	
end

function UIResonanceShow:drawTreasure( ... )
	local rewardDataNum = #self.hero.treasure_hole
    local margin = self.nodes.ListView_5:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_5:getContentSize().width - allMargin - self.Panel_icon:getContentSize().width*rewardDataNum)/2
    local layout = nil
    local equipskill = 0
    if self._args._type == 2 then
    	equipskill = self.heroData.sun[self._args.index].Treasure
    end
    self.nodes.ListView_5:removeAllChildren()
   	for i,v in ipairs(self.hero.treasure_hole) do
        local item = self.Panel_icon:clone()
      	
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local Image_break = g_seekWidgetByName(item,"Image_break"):hide()
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
        local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
        local Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect")
        UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.changeTreasure))
        Panel_item.position = i
        local Button_change = g_seekWidgetByName(item,"Button_change",handler(self,self.change)):hide()
        if self._args._type == 2 then
        	Button_change:show()
        end	

        Button_change.index = 5
    	Button_change.pos = i
    	local status = 0
    	if g_isFinishByIndex(equipskill,i) then
    		status = 1
    	end	
    	Button_change.status = status
    	Panel_item.status = status
        if v and v  > 0 then	
        	if self._args._type == 2 then
				if status == 0 then
	    			Image_frame:show()
	    		end
			end		
			local netdata = ItemCache.getItemInfo(v)
			local nitem = G_ItemAll:icon({configid = netdata.configid, netData = netdata})
			Panel_item:addChild(nitem)
			Panel_item.data = v
			if self._args._type == 1 or status == 0 then
				nitem:settouchenabled(false)
				g_showItemTips(Panel_item, {configid = netdata.configid, netData = netdata,heroid = self.hero.id,uiFrom = "UIResonanceShow"})

            end
			if self._args._type == 1 then
				local needData = g_tab("TAB_ResonanceEquip",2)
				local itemData = g_tab("TAB_Item",netdata.configid)
				-- dump(itemData)
				if itemData.Quality >= needData.NeedQuality and itemData.Star >=  needData.NeedStar then
                    self:addEff(Panel_item_effect)
                else
                    g_gray(g_seekWidgetByName(nitem, "Image_icon"))
                    g_gray(g_seekWidgetByName(nitem,"Image_bg"))
                    
				end	
			end		
	    else
	    	-- Image_break:show()   
	    	if status == 0 then
	    		Image_break:show()
	    		Image_frame:show()
	    	else
	    		Image_break:hide()	
	    		Image_frame:hide()
	    		Button_add:show()
	    	end	
		end	
       	if self._args._type == 1 then
    		Image_break:hide()	
    		Image_frame:hide()
    		Button_add:show()
    	end
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_1:getContentSize().width,Panel_item:getContentSize().height)
            self.nodes.ListView_5:addChild(layout)
        end
        local x = (i-1)*(self.Panel_icon:getContentSize().width + margin) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
    end
end

function UIResonanceShow:changeTreasure(sender)
	if self._args._type == 1 then
		if sender.data then

		else
			g_openDlgWithName('UIMyHeroTreasureList', nil, {position = sender.position, heroid = self.hero.id})
		end	
	else
		print(sender.status)
		if sender.status == 1 then
			if not sender.data then
				g_openDlgWithName('UIMyHeroTreasureList', nil, {position = sender.position, heroid = self.hero.id})	
			else
				local netdata = ItemCache.getItemInfo(self.hero.treasure_hole[sender.position])
				g_showItemTips(sender, {configid = netdata.configid, netData = netdata,heroid = self.hero.id,uiFrom = "UIResonanceShow"})	
			end	
		else
		end	
	end	
end

function UIResonanceShow:onMessage(msgid,reader )
	if msgid == msg_pb.MSGID_RESONATE_GETEXTENDS_RESP and reader.returncode == 0 then
		
		self.isChange = false
		for i,v in ipairs(ResonanceCache.equipInfo) do
			if v.hero.heroid == self.heroData.hero.heroid then
				self.heroData = v
			end	
		end
		self.hero = HeroCache.getHeroInfo(self.hero.id)
		self:drawTreasure()
		self:drawRune()
		self:drawSoul()
		self:drawGift()
		self:drawEquip()
		-- dump(self.heroData)
	elseif msgid == msg_pb.MSGID_HERO_UPDATE_RESP and reader.returncode == 0 then
		-- if self._args._type == 1 then
			self.hero = HeroCache.getHeroInfo(self.hero.id)
			self:drawTreasure()
			self:drawRune()
			self:drawSoul()
			self:drawGift()
			self:drawEquip()	
		-- end	
		-- dump(self.hero)
		-- dump(self.heroData)
	elseif msgid == msg_pb.MSGID_TREASURE_EXCHANGE_RESP and reader.returncode == 0 then
		self.isChange = false
		for i,v in ipairs(ResonanceCache.equipInfo) do
			if v.hero.heroid == self.heroData.hero.heroid then
				self.heroData = v
			end	
		end
		self.hero = HeroCache.getHeroInfo(self.hero.id)
		self:drawTreasure()
		-- self:drawRune()
		-- self:drawSoul()
		-- self:drawGift()
		-- self:drawEquip()
		-- dump(self.heroData)	
	end	
end

function UIResonanceShow:change(sender)
	print("333")
	if self.isChange then
		return
	end	
	self.isChange = true
	local reader = resonate_pb.MSG_RESONATE_CHANGE_REQ()
	local hero = reader.hero:add()
	hero.baseid = self.heroData.hero.heroid
	hero.heroid = self.heroData.sun[self._args.index].heroid
	hero.index = sender.pos
	print("sender.status=",sender.status)
	if sender.index == 3 then
		hero.Rune = 1
	elseif sender.index == 4 then
		hero.Fixed_skill = 1
	elseif sender.index == 5 then
		hero.Treasure = 1
	end		
	if sender.status == 1 then
		reader.status = 0 
	else
		reader.status = 1
	end		
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_CHANGE_REQ,reader)
end

return UIResonanceShow