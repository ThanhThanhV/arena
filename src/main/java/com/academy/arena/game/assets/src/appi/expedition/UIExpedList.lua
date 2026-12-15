local UIExpedList = class("UIExpedList",UIBase)

function UIExpedList:onInit()
    self.csbPath = 'res/ccs/UIExpedList.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_get, function()
    	g_openDlgWithName('UIExpedCardList')
	end)
	if g_is_ios_check then
		self.nodes.Button_get:hide()
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_167.png",self)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_INIT_REQ)
end

function UIExpedList:showLevelList()
	self.nodes.ListView_city:removeAllChildren()
	local levels = {}
	for i,v in ipairs(ExpeditionCache.level) do
		if g_tab('TAB_ExpeditionLevel', v.levelid, 'Order') then
			table.insert(levels, v)
		end
	end
	table.sort(levels, function(a, b)
		if g_tab('TAB_ExpeditionLevel', a.levelid, 'Order') ~= g_tab('TAB_ExpeditionLevel', b.levelid, 'Order') then
			return g_tab('TAB_ExpeditionLevel', a.levelid, 'Order') < g_tab('TAB_ExpeditionLevel', b.levelid, 'Order')
		end
	end)
	for i,level in ipairs(levels) do
		local Panel_city = self.nodes.Panel_city:clone()
		local boxnum = 0
		for j,k in ipairs(g_tabSrc('TAB_ExpeditionTreasure')) do
			if k.Level == level.levelid then
				boxnum = boxnum + 1
			end
		end
		local Image_fight = g_seekWidgetByName(Panel_city, 'Image_fight'):hide()
		local Panel_no = g_seekWidgetByName(Panel_city, 'Panel_no'):hide()
		local Panel_lock = g_seekWidgetByName(Panel_city, 'Panel_lock')
		local Image_bg = g_seekWidgetByName(Panel_city, 'Image_bg')
		local Image_fighting = g_seekWidgetByName(Panel_city, 'Image_fighting'):hide()
		local Text_no = g_seekWidgetByName(Panel_city, 'Text_no'):hide()
		g_loadTextureByCode(Image_bg, "res/images/UIExpedCity/expedcity_banner_"..g_tab('TAB_ExpeditionLevel', level.levelid, 'Banner')..".png",self)
		local Text_name = g_seekWidgetByName(Panel_city, 'Text_name')
		local Text_lock = g_seekWidgetByName(Panel_city, 'Text_lock')
		g_loadTextureByCode(Text_name, "res/icon/UIExped/exped_name_"..g_tab('TAB_ExpeditionLevel', level.levelid, 'Map_c')..".png",self)
		local Text_num = g_seekWidgetByName(Panel_city, 'Text_num')
		Text_num:setString(level.progress.."%")
		local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'LoadingBar_2')
		LoadingBar_2:setPercent(level.progress)
		print('level.progress', level.progress)
		local Panel_fight_effect = g_seekWidgetByName(Panel_city, 'Panel_fight_effect')
		if level.levelid == ExpeditionCache.levelid then
			local treeEffect = GameEffect.createEffect(self,4,178,nil, nil, false, true)
	        treeEffect:addTo(Panel_fight_effect)
	        treeEffect:setPosition(Panel_fight_effect:getContentSize().width/2,Panel_fight_effect:getContentSize().height/2)
	        treeEffect:setAnimation(0,"animation",true)
	        Image_fighting:show()
		else
			if level.progress == 100 then
				Image_fight:show()
				local treeEffect = GameEffect.createEffect(self,4,179,nil, nil, false, true)
		        treeEffect:addTo(Panel_fight_effect)
		        treeEffect:setPosition(Panel_fight_effect:getContentSize().width/2,Panel_fight_effect:getContentSize().height/2)
		        treeEffect:setAnimation(0,"animation",true)
			end
		end
		if g_player.levelid < g_tab('TAB_ExpeditionLevel', level.levelid, 'ClearLevel') then
			Panel_lock:show()
			LoadingBar_2:hide()
			Text_num:hide()
			Image_fight:hide()
			Text_lock:setString(string.format(g_getStrById(3207), g_tab('TAB_ExpeditionLevel', level.levelid, 'ClearLevel')))
		else
			Panel_lock:hide()
			LoadingBar_2:show()
			Text_num:show()
			-- Image_fight:show()
		end
		self.nodes.ListView_city:pushBackCustomItem(Panel_city)
		self:addTouchEventListenerWithType(Panel_city, function()
			if g_player.levelid < g_tab('TAB_ExpeditionLevel', level.levelid, 'ClearLevel') then
				g_openTips(string.format(g_getStrById(3207), g_tab('TAB_ExpeditionLevel', level.levelid, 'ClearLevel')))
			else
				g_openDlgWithName('UIExpedCity', DlgManager._ui, {levelid = level.levelid})
			end
		end)
	end
	local Panel_city = self.nodes.Panel_city:clone()
	local Image_fight = g_seekWidgetByName(Panel_city, 'Image_fight'):hide()
	local Image_bg = g_seekWidgetByName(Panel_city, 'Image_bg')
	g_loadTextureByCode(Image_bg, "res/images/UIExpedCity/expedcity_banner_"..g_tab('TAB_ExpeditionLevel', #g_tabSrc('TAB_ExpeditionLevel'), 'Banner')..".png",self)
	local Panel_no = g_seekWidgetByName(Panel_city, 'Panel_no'):show()
	local Panel_lock = g_seekWidgetByName(Panel_city, 'Panel_lock'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'LoadingBar_2'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Text_num'):hide()
	local Image_fighting = g_seekWidgetByName(Panel_city, 'Image_fighting'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Text_name'):hide()
	local LoadingBar_2 = g_seekWidgetByName(Panel_city, 'Image_load_bg'):hide()
	self.nodes.ListView_city:pushBackCustomItem(Panel_city)
end

function UIExpedList:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_EXPEDITION_INIT_RESP and reader.returncode == 0 then
		self:showLevelList()
	elseif msgid == msg_pb.MSGID_EXPEDITION_RESET_LEVEL_RESP and reader.returncode == 0 then
		self:showLevelList()
	end
end

return UIExpedList