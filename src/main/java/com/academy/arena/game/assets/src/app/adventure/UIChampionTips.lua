local UIChampionTips = class("UIChampionTips",UIBase)

function UIChampionTips:onInit()
	self.csbPath = "res/ccs/UIChampionTips.csb"
	self:createNode()
	UIBase:addTouchEventListenerWithType(self.nodes.Panel_touth,function ()
		self:close()
	end)
	-- self.nodes.Text_des:hide()
	g_loadTextureByCode(self.nodes.Image_level,"res/icon/UIChampion/ui_champion_level_"..math.floor(ConquerCache.floor / 100)..".png",self)

	-- self.reader = self._args[1]
	-- self._type = self._args[2]
	-- if self._type == 1 then
	-- 	self.nodes.Text_des:setString(g_getStrById(1558))
	-- elseif self._type == 2 then
	-- 	self.nodes.Text_des:setString(g_getStrById(1762))
	-- elseif self._type == 3 then
	local str = g_getStrById(517)
	for i,v in ipairs(g_tabSrc("TAB_ConquerMap")) do
		if v.Layer == ConquerCache.last_record then
			str = v.s_Show
		end
	end
	if ConquerCache.auto_challenge == 1 then
		self.nodes.Text_des:setString(string.format( g_getStrById(4062),str))
	else

		self.nodes.Text_des:setString(string.format( g_getStrById(4063),str,ConquerCache.last_record % 100))
	end
	-- end
	-- self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	-- self.Text_item = g_seekWidgetByName(self._root,"Text_item")

	-- local datas = self.reader.award or {}
	-- for i,v in ipairs(datas) do
	-- 	local text = self.Text_item:clone()
	-- 	text = g_createRichLabelByCopy(text,"",OUTLINE_FLAG)
	-- 	local str = ""
	-- 	local data = g_tab("TAB_Item",v.configid)
	-- 	str = "#C(#" .. g_tab("TAB_Color",data.Quality,"s_Color") ..")" .. data.s_Name .."#C(#FFFFFF)".."x"..v.count
	-- 	text:setString(str)
	-- 	text:ignoreContentAdaptWithSize(true)
 --    	text:formatText()

	-- 	self.ListView_item:pushBackCustomItem(text)
	-- end
end

function UIChampionTips:onExit()
	GameUserDefault.setString("UIChampionTips_"..g_player.id,ConquerCache.start_time)
	if g_tab("TAB_GlobleValue",10358,"Value") <= g_player.vipLv then
		g_openDlgWithName("UIChampionSkip")
	end
	
end

return UIChampionTips