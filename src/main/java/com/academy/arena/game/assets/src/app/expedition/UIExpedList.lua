local UIExpedList = class("UIExpedList",UIBase)

function UIExpedList:onInit()
    self.csbPath = 'res/ccs/UIExpedList.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
 --    self:addTouchEventListenerWithType(self.nodes.Button_get, function()
 --    	g_openDlgWithName('UIExpedCardList')
	-- end)
	self.selectPage = self._args.selectPage or 1
	if not self._args.selectPage then
		for i,v in ipairs(g_tabSrc("TAB_ExpeditionLevel")) do
			if v.id == ExpeditionCache.levelid then
				self.selectPage = v.MapType 
				-- print("TAB_ExpeditionLevel")
			end	
		end
	end	
	self.isFrist = true
	self:drawUI()
	-- g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_167.png",self)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_INIT_REQ)
end

function UIExpedList:drawUI()
	self.ListView_city = nil
	-- if g_player.levelid < g_tab("TAB_GlobleValue", 10283, 'Value') then
	-- 	-- self.nodes.Panel_one:show()
	-- 	-- self.nodes.Panel_two:hide()
	-- 	self.ListView_city = g_seekWidgetByName(self.nodes.Panel_one,"ListView_city")
	-- 	self.nodes.Button_get:hide()
	-- else
		-- self.nodes.Panel_one:hide()
		-- self.nodes.Panel_two:show()
		self.ListView_city = g_seekWidgetByName(self.nodes.Panel_two,"ListView_city")
		self.Button_chapter_1 = g_seekWidgetByName(self._root,"Button_hero",handler(self,self.changeType))
		self.Button_chapter_2 = g_seekWidgetByName(self._root,"Button_support_equip",handler(self,self.changeType))
		self.Button_chapter_3 = g_seekWidgetByName(self._root,"Button_exped",handler(self,self.changeType))
		self.Button_chapter_1.index = 1
		self.Button_chapter_2.index = 2
		self.Button_chapter_3.index = 3
		self.btns = {
			self.Button_chapter_1,self.Button_chapter_2,self.Button_chapter_3
		}
		self.texts = {self.nodes.Text_hero,self.nodes.Text_support_equip,self.nodes.Text_exped}
	-- end
	
	-- self:showLevelList(sender)
end

function UIExpedList:changeType(sender)
	-- if sender.index ~= 1 then
	-- 	for i,v in ipairs(ExpeditionCache.level) do
	-- 		if g_tab('TAB_ExpeditionLevel', v.levelid, 'Order') and g_tab('TAB_ExpeditionLevel', v.levelid, 'MapType') == sender.index-1 then
	-- 			if v.progress ~= 100 then
	-- 				return g_openTips(g_getStrById(3873))
	-- 			end	
	-- 		end
	-- 	end
	-- end
	if self.selectPage == sender.index and not self.isFrist then
		return
	end		
	self.isFrist = false
	self.selectPage = sender.index
	self:updatePageBtns()

	g_loadTextureByCode(self.nodes.Image_big_bg,"res/images/UIExpedList/expedlist_bg_"..self.selectPage..".png",self)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UIExped/exped_page_"..self.selectPage..".png",self)
	-- if sender:getName() == "Button_chapter_1" then

	-- 	sender:setBright(false)
	-- 	g_seekWidgetByName(sender,"Text_chapter_1"):setColor(cc.c3b(255,232,115))
	-- 	self.Button_chapter_2:setBright(true)
	-- 	g_seekWidgetByName(self.Button_chapter_2,"Text_chapter_2"):setColor(cc.c3b(255,255,255))
	-- 	self.nodes.Button_get:hide()
	-- else
	-- 	self.Button_chapter_1:setBright(true)
	-- 	g_seekWidgetByName(self.Button_chapter_1,"Text_chapter_1"):setColor(cc.c3b(255,232,115))
	-- 	sender:setBright(false)
	-- 	g_seekWidgetByName(sender,"Text_chapter_2"):setColor(cc.c3b(255,255,255))	

	-- 	self.nodes.Button_get:show()	
	-- end
	self:showLevelList(sender.index)
end
function UIExpedList:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if v.index == self.selectPage then
			v:setBright(false)
			self.texts[i]:setColor(cc.c3b(255,232,115))
		else
			-- self.selectPage = v.index
			v:setBright(true)
			self.texts[i]:setColor(cc.c3b(255,255,255))
		end
	end
end
function UIExpedList:showLevelList(index)
	self.nodes.ListView_city:removeAllChildren()
	local levels = {}
	local index = index or 1
	for i,v in ipairs(ExpeditionCache.level) do
		if g_tab('TAB_ExpeditionLevel', v.levelid, 'Order') and g_tab('TAB_ExpeditionLevel', v.levelid, 'MapType') == index then
			table.insert(levels, v)
		end
	end
	table.sort(levels, function(a, b)
		if g_tab('TAB_ExpeditionLevel', a.levelid, 'Order') ~= g_tab('TAB_ExpeditionLevel', b.levelid, 'Order') then
			return g_tab('TAB_ExpeditionLevel', a.levelid, 'Order') < g_tab('TAB_ExpeditionLevel', b.levelid, 'Order')
		end
	end)
	local currLevelId = 0
	for i,level in ipairs(levels) do
		local Panel_city = self.nodes.Panel_city:clone()
		local boxnum = 0
		for j,k in ipairs(g_tabSrc('TAB_ExpeditionTreasure')) do
			if k.Level == level.levelid then
				boxnum = boxnum + 1
			end
		end
		local data = g_tab('TAB_ExpeditionLevel', level.levelid)
		Panel_city.uidata = data
		local Image_fight = g_seekWidgetByName(Panel_city, 'Image_fight'):hide()
		local Panel_no = g_seekWidgetByName(Panel_city, 'Panel_no'):hide()
		local Panel_lock = g_seekWidgetByName(Panel_city, 'Panel_lock')
		local Image_item_lock = g_seekWidgetByName(Panel_city,"Image_item_lock")
		local Image_got = g_seekWidgetByName(Panel_city,"Image_got"):hide()
		local Panel_item = g_seekWidgetByName(Panel_city,"Panel_item")
		local Image_bg = g_seekWidgetByName(Panel_city, 'Image_bg')
		local Image_city_bg = g_seekWidgetByName(Panel_city, 'Image_city_bg')
		local Image_fighting = g_seekWidgetByName(Panel_city, 'Image_fighting'):hide()
		local Text_name = g_seekWidgetByName(Panel_city, 'Text_name')
		local itemData = {configid = data.u_TreasureId[1],count = data.u_TreasureId[2]}
		Text_name:setString(data.s_Name)
		local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
		Panel_item:addChild(nitem)
		-- local Text_no = g_seekWidgetByName(Panel_city, 'Text_no'):hide()
		g_loadTextureByCode(Image_city_bg, "res/images/UIExpedCity/expedcity_banner_"..data.Banner..".png",self)
		if self.selectPage ~= 3 then
			g_showItemTips(Panel_item,itemData)
		else
			UIBase:addTouchEventListenerWithType(Panel_item,function ( ... )
				g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", itemData.configid, 'TotemID'),lv = 1,grade = 1}})
			end)
		end	
		-- local Text_name = g_seekWidgetByName(Panel_city, 'Text_name')
		local Text_lock = g_seekWidgetByName(Panel_city, 'Text_lock')
		-- g_loadTextureByCode(Text_name, "res/icon/UIExped/exped_name_"..g_tab('TAB_ExpeditionLevel', level.levelid, 'Map_c')..".png",self)
		local Text_num = g_seekWidgetByName(Panel_city, 'Text_num')
		Text_num:setString(level.progress.."%")
		local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'LoadingBar_2')
		LoadingBar_2:setPercent(level.progress)
		print('level.progress', level.progress)
		if level.progress == 100 then
			Image_got:show()
		end	
		local Panel_fight_effect = g_seekWidgetByName(Panel_city, 'Panel_fight_effect')
		Panel_fight_effect:removeAllChildren()
		if level.levelid == ExpeditionCache.levelid then
			local treeEffect = GameEffect.createEffect(self,4,178,nil, nil, false, true)
	        treeEffect:addTo(Panel_fight_effect)
	        treeEffect:setPosition(Panel_fight_effect:getContentSize().width/2,Panel_fight_effect:getContentSize().height/2)
	        treeEffect:setAnimation(0,"animation",true)
	        Image_fighting:show()
	        currLevelId = i
		else
			if level.progress == 100 then
				Image_fight:show()
				local treeEffect = GameEffect.createEffect(self,4,179,nil, nil, false, true)
		        treeEffect:addTo(Panel_fight_effect)
		        treeEffect:setPosition(Panel_fight_effect:getContentSize().width/2,Panel_fight_effect:getContentSize().height/2)
		        treeEffect:setAnimation(0,"animation",true)
			end
		end
		if g_player.levelid < data.ClearLevel then
			Panel_lock:show()
			Image_item_lock:show()
			LoadingBar_2:hide()
			Text_num:hide()
			Image_fight:hide()
			Text_lock:setString(string.format(g_getStrById(3207), data.ClearLevel))
		else
			Panel_lock:hide()
			Image_item_lock:hide()
			LoadingBar_2:show()
			Text_num:show()
			-- Image_fight:show()
		end
		self.nodes.ListView_city:pushBackCustomItem(Panel_city)
		self:addTouchEventListenerWithType(Panel_city, function()
			if g_player.levelid < data.ClearLevel then
				g_openTips(string.format(g_getStrById(3207), data.ClearLevel))
			else
				g_openDlgWithName('UIExpedCity', DlgManager._ui, {levelid = level.levelid,selectPage = self.selectPage})
			end
		end)
	end
	if currLevelId and currLevelId ~= 0 then
		self.nodes.ListView_city:jumpToItem(currLevelId, cc.p(0.5,0.5), cc.p(0,0))
	end	
	local Panel_city = self.nodes.Panel_city:clone()
	local Image_fight = g_seekWidgetByName(Panel_city, 'Image_fight'):hide()
	local Image_city_bg = g_seekWidgetByName(Panel_city, 'Image_city_bg')
	g_loadTextureByCode(Image_city_bg, "res/images/UIExpedCity/expedcity_banner_"..g_tab('TAB_ExpeditionLevel', #g_tabSrc('TAB_ExpeditionLevel'), 'Banner')..".png",self)
	local Panel_no = g_seekWidgetByName(Panel_city, 'Panel_no'):show()
	local Panel_lock = g_seekWidgetByName(Panel_city, 'Panel_lock'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'LoadingBar_2'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Text_num'):hide()
	local Image_fighting = g_seekWidgetByName(Panel_city, 'Image_fighting'):hide()
	local Text_name = g_seekWidgetByName(Panel_city, 'Text_name'):hide()
	local Image_got = g_seekWidgetByName(Panel_city, 'Image_got'):hide()
	-- local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Text_name'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Image_load_bg'):hide()
	-- self.nodes.ListView_city:pushBackCustomItem(Panel_city)
	if not g_is_ios_check then
		-- self.nodes.ListView_city:pushBackCustomItem(Panel_city)
	end	
end

function UIExpedList:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_EXPEDITION_INIT_RESP and reader.returncode == 0 then
		-- if g_player.levelid < g_tab("TAB_GlobleValue", 10283, 'Value') then
			-- self:showLevelList({index = self.selectPage})
		-- else
			self:changeType({index = self.selectPage})
		-- end		
	elseif msgid == msg_pb.MSGID_EXPEDITION_RESET_LEVEL_RESP and reader.returncode == 0 then
		-- self:showLevelList()
		-- if g_player.levelid < g_tab("TAB_GlobleValue", 10283, 'Value') then
			-- self:showLevelList({index = self.selectPage})
		-- else
		self.isFrist = true
			self:changeType({index = self.selectPage})
		-- end	
	end
end

return UIExpedList