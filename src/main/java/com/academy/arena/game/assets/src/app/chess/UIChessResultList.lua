local UIChessResultList = class("UIChessResultList",UIBase)

function UIChessResultList:onInit()
	self.csbPath = "res/ccs/UIChessResultList.csb"
	self:createNode()
	
	g_seekWidgetByName(self._root, 'Panel_touch',handler(self,self.close))


	self.Button_rank = g_seekWidgetByName(self._root, 'Button_rank',handler(self,self.showAddAtt))
	self.Button_first=g_seekWidgetByName(self._root, 'Button_first',handler(self,self.showExc))
	self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")
	self.Text_week = g_seekWidgetByName(self._root,"Text_week")

	self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
	self.Panel_two = g_seekWidgetByName(self._root,"Panel_two")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")

	if #ChessCache.info.exclusives == 0 then
		self.Panel_one:show()
		self.Panel_two:hide()
	else
		self.Panel_one:hide()
		self.Panel_two:show()
	end

	self.Text_tips_3 = g_seekWidgetByName(self._root,"Text_tips_3")
	self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2")
	self.ListView_page_1 = g_seekWidgetByName(self._root,"ListView_page_1")
	self.ListView_page_2 = g_seekWidgetByName(self._root,"ListView_page_2")
	self.ListView_gain = g_seekWidgetByName(self._root,"ListView_gain")

	self.Panel_gain = g_seekWidgetByName(self._root,"Panel_gain")
	local attAdd = {}
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	for i=1,ChessCache.info.block do
		local eventid = floorInfo.u_FloorPara[i]
		local eventInfo = g_tab("TAB_ChessEvent",eventid)
		if eventInfo.EventType == 3 then
			if attAdd[eventid] then
				attAdd[eventid].count = attAdd[eventid].count + 1
			else
				attAdd[eventid] = {}
				attAdd[eventid].count = 1
				attAdd[eventid].att = eventInfo.u_EventPara
			end
		end
	end


	for m=1,ChessCache.info.challenge_count do
		for i=1,17 do
			local eventid = floorInfo.u_FloorPara[i]
			local eventInfo = g_tab("TAB_ChessEvent",eventid)
			if eventInfo.EventType == 3 then
				if attAdd[eventid] then
					attAdd[eventid].count = attAdd[eventid].count + 1
				else
					attAdd[eventid] = {}
					attAdd[eventid].count = 1
					attAdd[eventid].att = eventInfo.u_EventPara
				end
			end
		end
	end

	if #ChessCache.info.exclusives == 0 then
		for k,v in pairs(attAdd) do
			local Panel_gain = self.Panel_gain:clone()
			local Text_up_num = g_seekWidgetByName(Panel_gain,"Text_up_num")
			local Text_num = g_seekWidgetByName(Panel_gain,"Text_num")
			local Image_chess = g_seekWidgetByName(Panel_gain,"Image_chess")
			g_loadTextureByCode(Image_chess,"res/icon/UIChess/chess_".. k .. ".png",self)
			Text_up_num:setString(g_tab("TAB_Attribute",v.att[1][1],"s_Describe").."+".. (v.att[1][2]/100).."%")
			Text_num:setString("X"..v.count)

			self.ListView_gain:pushBackCustomItem(Panel_gain)
		end
		if #self.ListView_gain:getItems() == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end
	else
		for k,v in pairs(attAdd) do
			local Panel_gain = self.Panel_gain:clone()
			local Text_up_num = g_seekWidgetByName(Panel_gain,"Text_up_num")
			local Text_num = g_seekWidgetByName(Panel_gain,"Text_num")
			local Image_chess = g_seekWidgetByName(Panel_gain,"Image_chess")
			g_loadTextureByCode(Image_chess,"res/icon/UIChess/chess_".. k .. ".png",self)
			Text_up_num:setString(g_tab("TAB_Attribute",v.att[1][1],"s_Describe").."+".. (v.att[1][2]/100).."%")
			Text_num:setString("X"..v.count)

			self.ListView_page_1:pushBackCustomItem(Panel_gain)
		end
		if #self.ListView_page_1:getItems() == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end
	end

	self.Panel_unique = g_seekWidgetByName(self._root,"Panel_unique")
	for i,v in ipairs(ChessCache.info.exclusives) do
		local Panel_unique = self.Panel_unique:clone()
		local Panel_hero = g_seekWidgetByName(Panel_unique,"Panel_hero")
		local Image_item_bg = g_seekWidgetByName(Panel_unique,"Image_item_bg")
		local Image_unique = g_seekWidgetByName(Panel_unique,"Image_unique")
		local Text_level = g_seekWidgetByName(Panel_unique,"Text_level")
		local Text_class = g_seekWidgetByName(Panel_unique,"Text_class")
		Text_level:setString(string.format(g_getStrById(361), v.level))
		Text_class:setString(v.grade)
		local qua = g_tab("TAB_ExclusiveGrade",v.configid,"Quality")
		g_loadTextureByCode(Image_unique,"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', v.configid, 'Icon')..".png",self)
	-- 	optional uint64 id				= 1;
	-- optional uint32 configid		= 2;
	-- optional uint64 heroid			= 3;
	-- optional uint32	level			= 4;
	-- optional uint32 grade			= 5;


		local _type = g_tab("TAB_ExclusiveGrade",v.configid,"Type")
		for i,m in ipairs(g_tabSrc("TAB_ExclusiveGrade")) do
			if m.Type == _type and m.Grade == v.grade then
				qua = m.Quality
			end
		end
		Image_item_bg:loadTexture("quality_bg_" .. qua .. ".png",1)

		self:addTouchEventListenerWithType(Image_unique, function()
	        g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = v,look = true})
	    end)
		local heroInfo = HeroCache.getHeroInfo(v.heroid)
		local icon = G_ItemAll:icon({configid = heroInfo.configid, netData = heroInfo})
		Panel_hero:addChild(icon)
		self.ListView_page_2:pushBackCustomItem(Panel_unique)
	end



	self.Button_rank:setBright(false)
	self.Text_rank:setColor(cc.c3b(113,49,11 ))

	self.Button_first:setBright(true)
	self.Text_week:setColor(cc.c3b(242,226,176))
	self.Text_tips_2:show()
	self.Text_tips_3:hide()
	self.ListView_page_2:hide()

end

function UIChessResultList:showAddAtt( ... )
	self.Text_tips_2:show()
	self.Text_tips_3:hide()
	self.ListView_gain:show()
	self.ListView_page_1:show()
	self.ListView_page_2:hide()

	self.Button_rank:setBright(false)
	self.Text_rank:setColor(cc.c3b(113,49,11 ))

	self.Button_first:setBright(true)
	self.Text_week:setColor(cc.c3b(242,226,176))

	if #ChessCache.info.exclusives == 0 then

		if #self.ListView_gain:getItems() == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end
	else
		if #self.ListView_page_1:getItems() == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end
	end


end

function UIChessResultList:showExc( ... )
	self.Text_tips_2:hide()
	self.Text_tips_3:show()
	self.ListView_gain:hide()
	self.ListView_page_1:hide()
	self.ListView_page_2:show()

	self.Button_rank:setBright(true)
	self.Text_rank:setColor(cc.c3b(242,226,176 ))

	self.Button_first:setBright(false)
	self.Text_week:setColor(cc.c3b(113,49,11))
	self.Image_no_list:hide()
end

return UIChessResultList
