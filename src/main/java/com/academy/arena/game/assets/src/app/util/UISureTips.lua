local UISureTips = class("UISureTips",UIBase)

function UISureTips:onInit()
	self.csbPath = "res/ccs/UISureTips.csb"	
	self:createNode()
	self.deses = self._args[1]
	self.callBack = self._args[2]

	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_sure")
	g_seekWidgetByName(self._root,"Text_cancle")
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureOk))
	self.Panel_des = g_seekWidgetByName(self._root,"Panel_des")
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	local desType = {}
	desType[999] = g_getStrById(1286)
	desType[1] = g_getStrById(1287)
	desType[13] = g_getStrById(1288)
	desType[10] = g_getStrById(1289)
	local strs = {}
	-- dump(self.deses)
	for i,v in ipairs(self.deses) do
		local color = "#C(#"..g_tab("TAB_Color",v.Quality,"s_Color")..")"
		if not strs[v._type] then
			strs[v._type] = {}
			strs[v._type].str = color .. v.name .. "#C(#3F3F3F)"
		else
			strs[v._type].str = strs[v._type].str.. ","..color..v.name .."#C(#3F3F3F)"
		end
	end
	-- dump(strs)
	for k,v in pairs(strs) do
		local Panel_des = self.Panel_des:clone()
		local Text_des = g_seekWidgetByName(Panel_des,"Text_des")
		local width = Text_des:getContentSize().width
		Text_des = g_createRichLabelByCopy(Text_des,"")
		Text_des:setContentSize(width, 0)
		Text_des:ignoreContentAdaptWithSize(false)
		Text_des:formatText()

		Text_des:setString("#C(#3F3F3F)"..string.format(desType[k],v.str))
		self.ListView_1:addChild(Panel_des)
	end
end

function UISureTips:sureOk( ... )
	if self.callBack then
		self.callBack()
	end
	self:close()
end

return UISureTips