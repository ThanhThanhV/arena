local UIChampionBag = class("UIChampionBag",UIBase)

function UIChampionBag:onInit()
	self.csbPath = "res/ccs/UIChampionBag.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_1_0")
	g_seekWidgetByName(self._root,"Text_no_list_des")
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_86.png",self)

	self.ListView_sys = g_seekWidgetByName(self._root,"ListView_sys")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Panel_info = g_seekWidgetByName(self._root,"Panel_info")

	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self.skillids = {} 
	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_SKILL_LIST_REQ)
	
end

function UIChampionBag:drawBag()
	if #self.skillids <= 0 or not self.skillids then
		self.Image_no_list:show()
		return
	end
	self.ListView_sys:stopAllActions()
	self.ListView_sys:removeAllChildren()
	self.Image_no_list:hide()
	local num = 3
	local boder = 0
	local layout = nil
	local listViewWidth = self.ListView_sys:getContentSize().width
	local hero_bg_width = self.Panel_info:getContentSize().width
	local hero_bg_height = self.Panel_info:getContentSize().height
	self.cells = {}

	
	local skillids = {}
	for i,v in ipairs(self.skillids) do
		local data = {}
		for k,m in ipairs(g_tabSrc("TAB_ConquerSkill")) do
			if v == m.SkillId then
				data = m
			end
		end
		table.insert(skillids,data)
	end
	table.sort( skillids, function (a,b)
		return a.Quality>b.Quality
	end )
	for i,data in ipairs(skillids) do
		dump(data)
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
		
		local Image_quality_item = g_seekWidgetByName(hero,"Image_quality_item")
		local Image_bg = g_seekWidgetByName(hero,"Image_bg")
		local Text_name = g_seekWidgetByName(hero,"Text_name")
		local Text_des = g_seekWidgetByName(hero,"Text_des")
		local Image_nature = g_seekWidgetByName(hero,"Image_nature")

		
		g_loadTextureByCode(Image_quality_item,"res/icon/UIChampion/champion_pro_bg_"..data.Quality..".png",self)
		g_loadTextureByCode(Image_bg,"res/icon/UIChampion/champion_sacred_" .. data.ShowPic .. ".png",self)
		
		if data.u_TargetType[1] == 0 then
			g_loadTextureByCode(Image_nature,"res/icon/UIChampion/champion_state_"..5 ..".png" ,self)
		elseif data.u_TargetType[1] == 1 then
			Image_nature:loadTexture(self.raceImgs[data.u_TargetType[2]],1)
		elseif data.u_TargetType[1] == 2 then
			g_loadTextureByCode(Image_nature,"res/icon/UIChampion/champion_state_"..data.u_TargetType[2] ..".png" ,self)
		elseif data.u_TargetType[1] == 3 then
		end
		
	
		-- Text_name:setColor(g_getColor(data.Quality))
		Text_name:setString(g_tab("TAB_Skill",data.SkillId,"s_Name"))
		g_setLabelScale(Text_name)
		Text_des:setString(g_tab("TAB_Skill",data.SkillId,"s_Describe"))
		table.insert(self.cells,hero)
		hero:setPosition((index-1)*(hero_bg_width+ boder ),0)
		layout:addChild(hero)
		if not layout:getParent() then
			self.ListView_sys:pushBackCustomItem(layout)
		end
		hero.index = i

	end
end

function UIChampionBag:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_SKILL_LIST_RESP then
		printLog(reader)
		self.skillids = reader.skills_ids
		self:drawBag()
	end
end

return UIChampionBag