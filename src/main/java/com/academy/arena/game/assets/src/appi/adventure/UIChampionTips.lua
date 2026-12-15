local UIChampionTips = class("UIChampionTips",UIBase)

function UIChampionTips:onInit()
	self.csbPath = "res/ccs/UIChampionTips.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.reader = self._args[1]
	self._type = self._args[2]
	if self._type == 1 then
		g_seekWidgetByName(self._root,"Text_des"):setString(g_getStrById(1558))
	elseif self._type == 2 then
		g_seekWidgetByName(self._root,"Text_des"):setString(g_getStrById(1762))
	elseif self._type == 3 then
		g_seekWidgetByName(self._root,"Text_des"):setString(g_getStrById(1781))
	end
	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	self.Text_item = g_seekWidgetByName(self._root,"Text_item")

	local datas = self.reader.award or {}
	for i,v in ipairs(datas) do
		local text = self.Text_item:clone()
		text = g_createRichLabelByCopy(text,"",OUTLINE_FLAG)
		local str = ""
		local data = g_tab("TAB_Item",v.configid)
		str = "#C(#" .. g_tab("TAB_Color",data.Quality,"s_Color") ..")" .. data.s_Name .."#C(#FFFFFF)".."x"..v.count
		text:setString(str)
		text:ignoreContentAdaptWithSize(true)
    	text:formatText()

		self.ListView_item:pushBackCustomItem(text)
	end
end

return UIChampionTips