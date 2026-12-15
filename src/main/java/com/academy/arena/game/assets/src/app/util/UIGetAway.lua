local UIGetAway = class('UIGetAway', UIBase)

function UIGetAway:onInit()
	self.csbPath = 'res/ccs/UIGetAway.csb'
	self:createNode()

	self.itemid = self._args[1]
	self.itemData = self._args[2]    --跳研究所plus --英雄星级
	self.jumpPlus = false
	self.u_SourceID = {}
	for i,v in ipairs(g_tab('TAB_Item', self.itemid, 'u_SourceID')) do
		table.insert(self.u_SourceID,v)
	end
	
	print('获取物品id:', self._args[1],self.u_SourceID)
	self.Panel_touch = g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.close))
	if not self.u_SourceID or #self.u_SourceID == 0 then
		self:closeUI()
		return
	end

	self.ItemType = g_tab('TAB_Item', self.itemid, 'ItemType') -- 19

	if self.ItemType == 5001 and self.itemData and self._args[2].star ~= g_tab('TAB_Item', self.itemid, 'Star') and (self._args[2].star == 5 or self._args[2].star == 6) then
		self.jumpPlus = true
		table.insert(self.u_SourceID,19)
		dump(self.itemData)
		-- dump(self.u_SourceID)
	end
	g_seekWidgetByName(self._root, 'Text_title')

	local Panel_item = g_seekWidgetByName(self._root, 'Panel_item')
	local nitem
	-- if self.itemid == 0000 then
	-- 	nitem = G_ItemAll:icon({configid = 1001, netData = {star = self.itemData}})
	-- 	g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_0.png")
	-- 	nitem.Image_bg:loadTexture("quality_bg_" .. self.itemData .. ".png",1)
	-- else
		nitem = G_ItemAll:icon({configid = self.itemid, netData = {star = g_tab('TAB_Item', self.itemid, 'Star')}})
	-- end
	Panel_item:addChild(nitem)


	local Text_goods_name = g_seekWidgetByName(self._root, 'Text_goods_name')
	Text_goods_name:setString(g_tab('TAB_Item', self.itemid, 's_Name'))
	local Text_goods_des = g_seekWidgetByName(self._root, 'Text_goods_des'):clone()
	if GAME_NAME == "xiyou" then
		Text_goods_name:setColor(g_getColor(g_tab('TAB_Item', self.itemid, 'Quality') + 1))
	end	
	local str = g_tab('TAB_Item', self.itemid, 's_Describe')
	Text_goods_des:setString(str)
	
	Text_goods_des:setContentSize(Text_goods_des:getContentSize().width,self:getTotleFontSize(Text_goods_des,str))
	self.nodes.ListView_des:addChild(Text_goods_des)
	local Text_have_num = g_seekWidgetByName(self._root, 'Text_have_num')
	Text_have_num:setString(string.format(g_getStrById(310), ItemCache.getItemCount(self.itemid)))

	self.ListView_get_away = g_seekWidgetByName(self._root, 'ListView_get_away')
	self.Panel_away_item = g_seekWidgetByName(self._root, 'Panel_away_item'):hide()
	self:drawAwayList()
	print("..............................................",self.jumpPlus)
end

function UIGetAway:getTotleFontSize(Text,str)
	local  lineNum = math.ceil( Text:getContentSize().width /  (Text:getFontSize() + 10))
	local  rowNum = math.ceil( g_getUTFLen(str) / lineNum)
	return rowNum *  Text:getFontSize()
end

function UIGetAway:closeUI( ... )
	print('没有获取途径', self.itemid)
	self:close()
end

function UIGetAway:drawAwayList()
	local alist = {}
	for i,v in ipairs(self.u_SourceID) do
		local state = 0
		local recommend = 0
		local source = g_tab('TAB_Source', v)
		-- if g_getDayOpenServer() <tab.NeedDay   then
		-- 	g_openTips(string.format(g_getStrById(2343), tab.NeedDay) )
		-- 	return
		-- end
		-- if g_player.lv < source.NeedPlayerLv or ChapterCache.MaxLevel ~= nil and ChapterCache.MaxLevel < source.NeedLevel or LoginCache.myGuildData.id < source.NeedGuild then --联盟未定义
		if g_player.lv < source.NeedPlayerLv or (g_player.levelid ~= nil and g_player.levelid < source.NeedLevel) or g_getDayOpenServer() < source.NeedDay then
			state = 0
		else
			state = 1
		end
		if source.Recommend == 1 then
			recommend = 1
		else
			recommend = 0
		end
		local awy = {
			id = v,
			index = i,
			state = state,
			recommend = recommend
		}
		if state ~= 0 then
			table.insert(alist,awy)
		end
	end
	-- dump(alist)
	
	table.sort(alist, function(a, b)
		if a.state ~= b.state then
			return a.state > b.state
		end
		if a.recommend ~= b.recommend then
			return a.recommend > b.recommend
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	for i,v in ipairs(alist) do
		local source = g_tab('TAB_Source', v.id)

		local Panel_away_item = self.Panel_away_item:clone():show()
		local Image_func_icon = g_seekWidgetByName(Panel_away_item, 'Image_func_icon')
		local Text_name = g_seekWidgetByName(Panel_away_item, 'Text_name')
		local Text_des = g_seekWidgetByName(Panel_away_item, 'Text_des')
		local Text_go = g_seekWidgetByName(Panel_away_item, 'Text_go')
		local Button_go = g_seekWidgetByName(Panel_away_item, 'Button_go')
		local Image_2 = g_seekWidgetByName(Panel_away_item, 'Image_2')
		
		Text_name:setString(source.s_Name)
		Text_des:setString(source.s_Describe)
		Text_go:setString(g_getStrById(150))
		Button_go.data = source
		Button_go.id = v.id
		if(source.Recommend == 1) then
			Image_2:show()
		else
			Image_2:hide()
		end
		if v.state == 0 then
			self:setBtnBright(Button_go, false)
		else
			self:setBtnBright(Button_go, true)
		end
		UIBase:addTouchEventListenerWithType(Button_go,handler(self, self.itemTouch))
		g_loadTextureByCode(Image_func_icon, 'icon/UIOpenSystem/open_system_icon_'..source.Icon..'.png',self)

		if source.WhetherGo == 1 then
			Button_go:show()
		else
			Button_go:hide()
		end

		self.ListView_get_away:addChild(Panel_away_item)
	end
end

function UIGetAway:itemTouch(sender)
	local source = sender.data
	if g_getDayOpenServer() <source.NeedDay   then
		g_openTips(string.format(g_getStrById(2343), source.NeedDay) )
		return
	end
	if sender.id == 81 then
		if g_player.tower_process < g_tab("TAB_GlobleValue",10147,"Value") then
			return g_openTips(string.format( g_getStrById(2002),g_tab("TAB_GlobleValue",10147,"Value") ))
		else
			self:close()
			g_openDlgWithName("UITowerPurgatory",DlgManager._ui)
			if g_manager:find('UIMyHero') then
				g_closeDlgWithName('UIMyHero')
				g_closeDlgWithName('UIEquipSoul')
				if not g_manager:find("UICity") then
					g_openDlgWithName("UICity",DlgManager._view)
				end
			end
			return 
        end  
	else
		
		-- if g_player.lv < source.NeedPlayerLv then
		-- 	return g_openTips(string.format(g_getStrById(7), source.NeedPlayerLv))
		-- elseif ChapterCache.MaxLevel ~= nil and ChapterCache.MaxLevel < source.NeedLevel then
		-- 	return g_openTips(string.format(g_getStrById(368), source.NeedLevel))
		-- elseif GuildCache.myGuildData.id < source.NeedGuild then --联盟未定义
		-- 	return g_openTips(string.format(g_getStrById(369), source.NeedGuild))
		-- end
	end
	-- if g_player.lv < source.NeedPlayerLv then
	-- 	return g_openTips(string.format(g_getStrById(7), source.NeedPlayerLv))
	-- elseif ChapterCache.MaxLevel ~= nil and ChapterCache.MaxLevel < source.NeedLevel then
	-- 	return g_openTips(string.format(g_getStrById(368), source.NeedLevel))
	-- -- elseif GuildCache.myGuildData.id < source.NeedGuild then --联盟未定义
	-- -- 	return g_openTips(string.format(g_getStrById(369), source.NeedGuild))
	-- end

	local jumpPlus = self.jumpPlus
	local configid = self.itemid
	local star = 0
	if self.itemData then
		star = self.itemData.star
	end
	
	local jump, open = g_checkCanJump(source)
	if open then
		g_closeActivityView()
		g_closeDlgWithName("UIGetAway")
	end
	if jump then
		g_closeActivityView()
		g_closeDlgWithName("UIGetAway")
		print("!!!!!!!!!!!!!!!!!!!!!!!!!!!",sender.id,jumpPlus)
		if sender.id == 19 and jumpPlus then --跳研究所plus
			for i,v in ipairs(g_manager:find("UIMainHome").btnFuncs) do
                if v:getName() == "Button_btn_func6"  then
                    g_manager:find("UIMainHome"):touchBtnFunc(v)
                    break
                end
            end
			g_openDlgWithName("UIResearch",DlgManager._ui,{configid = configid,star = star})
		else
			g_openUIBySouceType(sender.id)
		end
	end
end

return UIGetAway