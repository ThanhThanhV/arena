local UIThreeWaysChoose = class('UIThreeWaysChoose', UIBase)

function UIThreeWaysChoose:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysChoose.csb'
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.data = self._args.data
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	self.skills = {}
	self.images = {
		-- "guildskill_2.png","guildskill_3.png","guildskill_1.png"
		"ui_threewayschoose_6.png","ui_threewayschoose_8.png","ui_threewayschoose_10.png"
	}
	self.selectImages = {
		"ui_threewayschoose_7.png","ui_threewayschoose_9.png","ui_threewayschoose_11.png"
	}
	for i,v in ipairs(self.data.u_AddBuff) do
        local Panel_button = self.nodes.Panel_button:clone()
        local Button_buff = g_seekWidgetByName(Panel_button, "Button_buff")
        Button_buff:setZOrder(-1)
		self:addTouchEventListenerWithType(Panel_button,handler(self,self.changeType))
        Panel_button.sType = v
        Panel_button.index = i
		local Image_buff_icon = g_seekWidgetByName(Panel_button,"Image_buff_icon")
		-- g_loadTextureByCode(Image_buff_icon,"res/icon/UIGuild/"..images[i])
		Image_buff_icon:loadTexture(self.images[i],1)
		local Text_btn_buff = g_seekWidgetByName(Panel_button,"Text_btn_buff")
		local Image_choose = g_seekWidgetByName(Panel_button,"Image_choose"):hide()
		local Image_choose_sure = g_seekWidgetByName(Panel_button,"Image_choose_sure"):hide()
		for i__,v__ in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
			if v__.AttType == v then
				Text_btn_buff:setString(v__.s_Name)
				break
			end	
		end

		self.nodes.ListView_btn:pushBackCustomItem(Panel_button)
	end
	self.skill = {}
	if self._args.boosSkill and not self._args.isChange then
		self.selectSkill = table.clone(self._args.boosSkill)
	else	
		self.selectSkill = table.clone(ThreeWaysCache.selectSkill)
		print("----")
	end	
	dump(self.selectSkill)
	self.maxCount = self.data.MaxCount
	-- for i,v in ipairs(self.data.u_AddBuff) do
	-- 	local data = {0,0,0}
	-- 	table.insert(self.selectSkill,data)
	-- end
	self.selectPage = 1
	self.star = {0,0,0}
	self:addStar()
	self:changeType(self.nodes.ListView_btn:getItems()[1])
end

function UIThreeWaysChoose:changeType(sender)
	for i,v in ipairs(self.nodes.ListView_btn:getItems()) do
		local Image_buff_icon = g_seekWidgetByName(v,"Image_buff_icon")
		if v == sender then
			self.selectPage = sender.index
			Image_buff_icon:loadTexture(self.selectImages[sender.index],1)
			g_seekWidgetByName(v,"Image_choose"):show()
		else
			Image_buff_icon:loadTexture(self.images[i],1)
			g_seekWidgetByName(v,"Image_choose"):hide()
		end	
	end
	local skill = {}
    for i, v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
        if v.AttType == sender.sType then
            -- for i__,v__ in ipairs(v.u_StarSkill) do
            table.insert(skill, v)
            -- end   
        end
    end
	self.sType = sender.sType
	self.nodes.ListView_skill:removeAllChildren()
	for i,v in ipairs(skill) do
		local item = self.nodes.Panel_list:clone()
		item.data = v
		item.index = i
		self:upDataSkill(item)
		self.nodes.ListView_skill:pushBackCustomItem(item)
	end
	-- dump(self.selectSkill)
end

function UIThreeWaysChoose:upDataSkill(item )
	local data = item.data
	local skills = data.u_StarSkill
	local ListView_describe = g_seekWidgetByName(item,"ListView_describe")
	local Text_buff = g_seekWidgetByName(item,"Text_buff")
	local Image_buff_icon_1 = g_seekWidgetByName(item,"Image_buff_icon_1")
	local des = {
		data.s_Desc
	}
	local hight = 0
    ListView_describe:removeAllChildren()
	for i,v in ipairs(des) do
		local Text_describe = g_seekWidgetByName(item,"Text_describe")
		if string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"xmttw") or string.find(FAXINGNAME,"obt") then
        	Text_describe = Text_describe:clone()
			ListView_describe:pushBackCustomItem(Text_describe)
        end
        Text_describe:getVirtualRenderer():setMaxLineWidth(ListView_describe:getContentSize().width - 10)
        Text_describe:ignoreContentAdaptWithSize(true)
        Text_describe:setString(v)
        hight = Text_describe:getContentSize().height + hight
	end
	-- ListView_describe:setContentSize(ListView_describe:getContentSize().width,hight+5)
	-- local selectStar = self.selectSkill[self.selectPage]
	-- dump(selectStar)
	local skillData = g_tab("TAB_Skill",skills[1][2])
	Text_buff:setString(skillData.s_Name)
	g_loadTextureByCode(Image_buff_icon_1,"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
	local Image_buff_bg = g_seekWidgetByName(item,"Image_buff_bg")
	Image_buff_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
	local ListView_starchoose = g_seekWidgetByName(item,"ListView_starchoose")
	ListView_starchoose:removeAllChildren()
	ListView_starchoose:stopAllActions()
	g_setLabelScale(Text_buff)
	for i=1,4 do
		local Panel_star = g_seekWidgetByName(item,"Panel_star"):clone()
		Panel_star:setName("Panel_star_"..i)
		local star = g_seekWidgetByName(Panel_star,"CheckBox_star_3",handler(self,self.selectStar),nil,1)
		local Text_1 = g_seekWidgetByName(Panel_star,"Text_1"):setString(string.format( g_getStrById(3575),i))
		Text_1:setFontSize(16)
		g_seekWidgetByName(Panel_star,"CheckBox_rune"):hide()
		for i__,v__ in ipairs(self.selectSkill) do
			if skills[i] and skills[i][2] == v__[2] then
				-- star:setSelected(true)
				g_seekWidgetByName(Panel_star,"CheckBox_rune"):show()
				local skillData = g_tab("TAB_Skill",v__[2])
				g_loadTextureByCode(Image_buff_icon_1,"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
				local Image_buff_bg = g_seekWidgetByName(item,"Image_buff_bg")
				Image_buff_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
				Text_buff:setString(skillData.s_Name)
				g_setLabelScale(Text_buff)
				local des = string.split(skillData.s_Describe,"|")
				local ListView_describe = g_seekWidgetByName(item,"ListView_describe")
				ListView_describe:removeAllChildren()
				for i,v in ipairs(des) do
					-- local Panel_describe = g_seekWidgetByName(item,"Panel_describe"):clone()
					local Text_describe = g_seekWidgetByName(item,"Text_describe")
					if string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"xmttw") or string.find(FAXINGNAME,"obt") then
			        	Text_describe = Text_describe:clone()
						ListView_describe:pushBackCustomItem(Text_describe)
			        end
                    Text_describe:getVirtualRenderer():setMaxLineWidth(ListView_describe:getContentSize().width)
                    Text_describe:ignoreContentAdaptWithSize(true)
                    Text_describe:setString(v)
                    --  Panel_describe:setContentSize(Panel_describe:getContentSize().width,Text_describe:getContentSize().height)
					-- ListView_describe:pushBackCustomItem(Panel_describe)
				end
				break
			end	
		end
		dump(skills[i])
		if skills[i] then
			local data = table.clone(skills[i])
			-- data = table.insert(data,self.sType,3)
			data[3] = self.sType
			star.data = data
			star.index = i
			star.lineIndex = item.index
			star.initskill = skills[1][2]
		end
		if not skills[i] then
			Panel_star:hide()
		end	
		ListView_starchoose:pushBackCustomItem(Panel_star)
	end
end

function UIThreeWaysChoose:selectStar( sender )
	local item = self.nodes.ListView_skill:getItems()[sender.lineIndex]
	for i,v in ipairs(self.nodes.ListView_skill:getItems()) do
		for i=1,4 do
			local Panel_star = g_seekWidgetByName(v,"Panel_star_"..i)
			g_seekWidgetByName(Panel_star,"CheckBox_rune"):hide()
		end
		local skillData = g_tab("TAB_Skill",v.data.u_StarSkill[1][2])
		local Image_buff_bg = g_seekWidgetByName(v,"Image_buff_bg")
		Image_buff_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
		g_loadTextureByCode(g_seekWidgetByName(v,"Image_buff_icon_1"),"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
		local Text_buff = g_seekWidgetByName(v,"Text_buff")
		Text_buff:setString(skillData.s_Name)
		g_setLabelScale(Text_buff)
		local des = string.split(v.data.s_Desc,"|")
		local ListView_describe = g_seekWidgetByName(v,"ListView_describe")
		local hight = 0
		ListView_describe:removeAllChildren()
		for _i,_v in ipairs(des) do
			local Text_describe = g_seekWidgetByName(v,"Text_describe")
			if string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"xmttw") or string.find(FAXINGNAME,"obt") then
	        	Text_describe = Text_describe:clone()
				ListView_describe:pushBackCustomItem(Text_describe)
	        end
	        Text_describe:getVirtualRenderer():setMaxLineWidth(ListView_describe:getContentSize().width)
	        Text_describe:ignoreContentAdaptWithSize(true)
	        Text_describe:setString(_v)
	        hight = Text_describe:getContentSize().height + hight
		end
	end
	if self.maxCount <= #self.selectSkill  then
		local stype = {}
		for i,v in ipairs(self.selectSkill) do
			table.insert(stype,v[3])
		end	
		for i,v in ipairs(self.selectSkill) do
			-- table.insert(stype,v[3])
			if v[3] == self.sType and v[2] ~= sender.data[2] then
				g_seekWidgetByName(sender:getParent(),"CheckBox_rune"):hide()
				table.removebyvalue(self.selectSkill,v)
				self:addStar()
				break
			end
			
		end
		if not table.indexOf(stype,self.sType) then
			return g_showTipsById(4379)
		end	
	end	
	local skillData = g_tab("TAB_Skill",sender.data[2])
	local Image_buff_bg = g_seekWidgetByName(item,"Image_buff_bg")
	Image_buff_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
	local Text_buff = g_seekWidgetByName(item,"Text_buff")
	g_loadTextureByCode(g_seekWidgetByName(item,"Image_buff_icon_1"),"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
	Text_buff:setString(skillData.s_Name)
	g_setLabelScale(Text_buff)
	for i,v in ipairs(self.selectSkill) do
		if v[2] == sender.data[2] then
			g_seekWidgetByName(sender:getParent(),"CheckBox_rune"):hide()
			local Image_buff_bg = g_seekWidgetByName(item,"Image_buff_bg")
			local skillData = g_tab("TAB_Skill",sender.initskill)
			Image_buff_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
			local Text_buff = g_seekWidgetByName(item,"Text_buff")
			g_loadTextureByCode(g_seekWidgetByName(item,"Image_buff_icon_1"),"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
			Text_buff:setString(skillData.s_Name)
			g_setLabelScale(Text_buff)
			table.removebyvalue(self.selectSkill,v)
			self:addStar()
			return "111"
		end	
		if v[3] == sender.data[3] then
			table.remove(self.selectSkill,i)
			break
		end	
	end
	g_seekWidgetByName(sender:getParent(),"CheckBox_rune"):show()
	table.insert(self.selectSkill,sender.data)
	local skillData = g_tab("TAB_Skill",sender.data[2])
	local des = string.split(skillData.s_Describe,"|")
	-- dump(des)
	local ListView_describe = g_seekWidgetByName(item,"ListView_describe")
	ListView_describe:removeAllChildren()
	local hight = 0
	for i,v in ipairs(des) do
		local Text_describe = g_seekWidgetByName(item,"Text_describe")
		Text_describe:show()
		if string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"xmttw") or string.find(FAXINGNAME,"obt") then
        	Text_describe = Text_describe:clone()
			ListView_describe:pushBackCustomItem(Text_describe)
        end
        Text_describe:getVirtualRenderer():setMaxLineWidth(ListView_describe:getContentSize().width)
        Text_describe:ignoreContentAdaptWithSize(true)
        Text_describe:setString(v)
        hight = Text_describe:getContentSize().height + hight
	end
	-- ListView_describe:setContentSize(ListView_describe:getContentSize().width)
	self:addStar()
end

function UIThreeWaysChoose:addStar( )
	local star = 0
	local num = 0
	local sType = {}
	for i,v in ipairs(self.selectSkill) do
		star = v[1] + star
		table.insert(sType,v[3])
	end
	dump(self.star)
	local MaxCount = 0
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
		for _i,_v in ipairs(self.data.u_AddBuff) do
			if v.AttType == _v and MaxCount < #v.u_StarSkill then
				MaxCount = #v.u_StarSkill
			end
		end
	end
	self.nodes.Text_last_num:setString(self.maxCount -  #self.selectSkill )	
	self.nodes.Text_star_num:setString("x"..star .."/"..self.maxCount * MaxCount)

	g_manager:find("UIThreeWaysBoss"):setStar(star)
	for i__,v__ in ipairs(self.nodes.ListView_btn:getItems()) do
        local image = g_seekWidgetByName(v__, "Image_choose_sure")
        local Button_buff = g_seekWidgetByName(v__, "Button_buff")
		if  table.indexOf(sType,v__.sType) then
            image:show()
            -- image:setPosition(Button_buff:getContentSize().width-18, Button_buff:getContentSize().height - 18)
            image:setTouchEnabled(false)
		else
            image:hide()
		end	
	end	

end

function UIThreeWaysChoose:sure()
	-- for i,v in ipairs(self.selectSkill) do
	-- 	local data = {}
	-- 	data[1] = v[1]
	-- 	data[2] = v[2]
	-- 	data[3] = v[3]
	-- 	table.insert(ThreeWaysCache.selectSkill,data)
	-- end
	if next(self.selectSkill) then
		table.sort( self.selectSkill, function(a,b)
			return a[3] < b[3]
		end )
	end
	ThreeWaysCache.selectSkill = self.selectSkill
	ThreeWaysCache.allMouldselectSkill[self.data.Module] = self.selectSkill
	 -- = table.clone(self.selectSkill)
	if g_manager:find("UIThreeWaysBoss") then
		g_manager:find("UIThreeWaysBoss"):setSkill()
		g_manager:find("UIThreeWaysBoss"):setChange(true)
	end	
	self:close()
end

return UIThreeWaysChoose	