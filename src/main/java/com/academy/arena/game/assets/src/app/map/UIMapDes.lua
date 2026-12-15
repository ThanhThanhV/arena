local UIMapDes = class("UIMapDes",UIBase)

function UIMapDes:onInit()
    self.csbPath = "res/ccs/UIMapDes.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.Text_base = g_seekWidgetByName(self._root,"Text_base")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_go = g_seekWidgetByName(self._root,"Text_go")
    self.Image_detailsbg = g_seekWidgetByName(self._root,"Image_detailsbg")

    self.Text_go:setString(g_getStrById(2056))
    g_loadTextureByCode(self.Image_detailsbg,"res/icon/UIMapDes/ui_mapdes_"..self._args.mapId..".png",self)

    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.btnFun))

    for i,v in ipairs(g_tabSrc("TAB_Chapter")) do
    	if v.MapID == self._args.mapId then
    		self.Text_base:setString(v.s_Name)
    		self.Text_time:setString(v.s_Des)
    	end
    end

	if self._args.needGuide then
    	self.Text_go:setString(g_getStrById(150))
    end
end

function UIMapDes:btnFun(sender)
	if self._args.needGuide then
		-- g_openDlgWithNameMore("UIHook")
		g_manager:findMore("UIMap"):close()
		self:close()
	else
		self:close()
	end
end

return UIMapDes