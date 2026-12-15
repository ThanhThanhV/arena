local UITipsHelp = class("UITipsHelp",UIBase)

function UITipsHelp:onInit()
	self.csbPath = "ccs/UITipsHelp.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")

	self.Panel_open_buff = g_seekWidgetByName(self._root,"Panel_open_buff")

	for i,v in ipairs(g_tabSrc("TAB_SupportAtt")) do
		if v.s_BuffDes ~= "" then
			local star = v.id
			local Panel_open_buff = self.Panel_open_buff:clone():show()
			local Text_item_num_have = g_seekWidgetByName(Panel_open_buff,"Text_item_num_have")
			local t = g_createRichLabelByCopy(Text_item_num_have,"")
			t:setString("#C(#CBB799)"..v.s_BuffDes)
			self.ListView_1:pushBackCustomItem(Panel_open_buff)
		end

		-- #CBB799 ，激活后文本颜色#26FF6E
	end


end

return UITipsHelp