local UIChampionSelect = class("UIChampionSelect",UIBase)

function UIChampionSelect:onInit()
	self.csbPath = "res/ccs/UIChampionSelect.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Text_title")
	-- g_seekWidgetByName(self._root,"Text_close"):setString(g_getStrById(73))
	g_seekWidgetByName(self._root,"Text_sure"):setString(g_getStrById(73))
	self.position = self._args[1]
	self.mapData = ConquerCache.blocks[self.position]
	dump(self.mapData)
	self.ListView_sys = g_seekWidgetByName(self._root,"ListView_sys")
	self.Panel_info = g_seekWidgetByName(self._root,"Panel_info")

	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))

		self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self:drawSelect()
end

function UIChampionSelect:closeUI( ... )
	if self.flying then
		return
	end
	if g_manager:find("UIChampion") then
		-- g_manager:find("UIChampion"):setUserEffectPosition()
	end
	self:close()
end

function UIChampionSelect:drawSelect()
	local num = 3
	local boder = 0
	local layout = nil
	local listViewWidth = self.ListView_sys:getContentSize().width
	local hero_bg_width = self.Panel_info:getContentSize().width
	local hero_bg_height = self.Panel_info:getContentSize().height
	self.cells = {}

	if #self.mapData.data <= 0 then
		self.Button_sure:show()
	else
		self.Button_sure:hide()
	end

	for i,v in ipairs(self.mapData.data) do
		local data = {}
		for k,m in ipairs(g_tabSrc("TAB_ConquerSkill")) do
			if v == m.SkillId then
				data = m
			end
		end
		dump(data)
		--{'u_Floor', 'Quality', 'Skillid', 'Pic', 'Weight'}
		local hero = self.Panel_info:clone()
		if boder == 0 then
			boder = (listViewWidth - num*hero_bg_width) / (num - 1)
		end
		if i % num  == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(listViewWidth,hero_bg_height)
		end
		local index = i%num
		if i % num == 0 then
			index = num
		end
		hero.Image_bg_get = g_seekWidgetByName(hero,"Image_bg_get")
		if GAME_NAME == "xiyou" then
		else
			hero.Image_bg_select = g_seekWidgetByName(hero,"Image_bg_select"):hide()
		end

		hero.id = v
		hero.index = i
		table.insert(self.cells,hero)
		if GAME_NAME == "xiyou" then
			hero:setPosition((index-1)*(hero_bg_width+ boder ) + hero:getContentSize().width/2,hero:getContentSize().height/2)
		else
			hero:setPosition((index-1)*(hero_bg_width+ boder ),0)
		end
		layout:addChild(hero)
		if not layout:getParent() then
			self.ListView_sys:pushBackCustomItem(layout)
		end
		self:drawImage(hero,data)
		-- self:drawImage(hero.Image_bg_select,data)
		UIBase:addTouchEventListenerWithType(hero,handler(self,self.selectItem))
	end
end

function UIChampionSelect:drawImage(image,data)
	if not data.SkillId then
		return
	end
	local Text_name = g_seekWidgetByName(image,"Text_name")
	
	local Image_bg = g_seekWidgetByName(image,"Image_bg")

	local Text_des = g_seekWidgetByName(image,"Text_des")

	local Image_quality_item = g_seekWidgetByName(image,"Image_quality_item")
	local Image_nature = g_seekWidgetByName(image,"Image_nature")
print("----========color",data.Quality)
	-- Text_name:setColor(g_getColor(data.Quality))

	g_loadTextureByCode(Image_bg,"res/icon/UIChampion/champion_sacred_" .. data.ShowPic .. ".png",self)
	g_loadTextureByCode(Image_quality_item,"res/icon/UIChampion/champion_pro_bg_"..data.Quality..".png",self)

	if data.u_TargetType[1] == 0 then
		g_loadTextureByCode(Image_nature,"res/icon/UIChampion/champion_state_"..5 ..".png" )
	elseif data.u_TargetType[1] == 1 then
		Image_nature:loadTexture(self.raceImgs[data.u_TargetType[2]],1)
	elseif data.u_TargetType[1] == 2 then
		g_loadTextureByCode(Image_nature,"res/icon/UIChampion/champion_state_"..data.u_TargetType[2] ..".png" ,self)
	elseif data.u_TargetType[1] == 3 then
	end

	if not g_tab("TAB_Skill",data.SkillId,"s_Name") then
		print("-=-=-=-=-=-=-=-=-=-=-=无对应技能id",data.SkillId)
	end
	print("_+_+_+_+_+_+_",data.SkillId)
	Text_name:setString(g_tab("TAB_Skill",data.SkillId,"s_Name"))
	g_setLabelScale(Text_name)
	Text_des:setString(g_tab("TAB_Skill",data.SkillId,"s_Describe"))
	

end

function UIChampionSelect:selectItem(sender)
	for i,v in ipairs(self.cells) do
		if v.index == sender.index then
			self.index = v.index
			if v.Image_bg_select then
				v.Image_bg_select:show()
			end
			self.id = sender.id
			-- v.Button_select:show()
			
			self.Item = sender
		else
			if v.Image_bg_select then
				v.Image_bg_select:hide()
			end
			-- v.Button_select:hide()
			-- self.Item = nil
		end
		if GAME_NAME == "xiyou" then
			v:setScale(1)
		end
	end
	if GAME_NAME == "xiyou" then
		sender:setScale(1.1)
	end
	dump("=====",self.id)
	if self.id then
		self.Button_sure:show()
		if GAME_NAME == "xiyou" then
			
		else
			self.Button_sure:setPositionX(sender:getPositionX() + sender:getContentSize().width / 2 - self.Button_sure:getContentSize().width/2)
		end
	else
		self.Button_sure:hide()
	end

end

-- function UIChampionSelect:selectBuff(sender)
-- 	local reader = planewar_pb.MSG_PLANEWAR_SELETE_REQ()
-- 	reader.selectpos = self.mapData.location
-- 	reader.param = 
-- 	NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_SELETE_REQ,reader)
-- 	self:close()
-- end

function UIChampionSelect:sure(sender)
	sender:hide()
	for i,v in ipairs(self.cells) do
		if v.index == self.Item.index then
		else
			v:hide()
		end
	end
	self.flying = true
	-- g_manager:find("UIChampion"):lizhi(self.Item:convertToWorldSpace(cc.p(self.Item:getContentSize().width/2,self.Item:getContentSize().width/2)),function ( ... )
		-- local reader = planewar_pb.MSG_PLANEWAR_SELETE_REQ()
		-- reader.selectpos = self.mapData.location
		-- reader.param = self.id or 0
		-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_SELETE_REQ,reader)
		dump(self.id)
		local reader = conquer_pb.MSG_CONQUER_SELECT_SKILL_REQ()
		reader.block_id = self.mapData.block_id
		reader.skillid = self.id
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_SELECT_SKILL_REQ,reader)
		self:close()
	-- end)
	
end

return UIChampionSelect