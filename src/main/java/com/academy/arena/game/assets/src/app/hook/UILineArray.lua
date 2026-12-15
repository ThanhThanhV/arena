local UILineArray = class("UILineArray",UIBase)

function UILineArray:onInit()
	self.csbPath = "res/ccs/UILineArray.csb"
	self:createNode()
	self.line_type = self._args.line_type
	self.line_index = self._args.line_index
	self.parentUI = self._args.parentUI
	self.lineups = self._args.lineups
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_17.png",self)
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.saveFormation))
	self.Panel_array = g_seekWidgetByName(self._root,"Panel_array")
	self.ListView_array = g_seekWidgetByName(self._root,"ListView_array")
	self:drawFromation()
end

function UILineArray:drawFromation( ... )
	self.formationid = self.lineups[self.line_index].formationid
	for i,v in ipairs(g_tabSrc("TAB_Arrangment")) do
		local Panel_array = self.Panel_array:clone()
		local Image_array_show = g_seekWidgetByName(Panel_array,"Image_array_show")
		local Image_array_bg = g_seekWidgetByName(Panel_array,"Image_array_bg")
		local Text_line_name = g_seekWidgetByName(Panel_array,"Text_line_name")
		local Image_select = g_seekWidgetByName(Panel_array,"Image_select")
		local Image_now_select = g_seekWidgetByName(Panel_array,"Image_now_select")
		local Image_lock = g_seekWidgetByName(Panel_array,"Image_lock")
		local Text_lock = g_seekWidgetByName(Panel_array,"Text_lock")
		if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")) then
			Text_lock:setString(g_getStrById(53)..v.NeedLv.. g_getStrById(265))
		else
			Text_lock:setString(v.NeedLv.. g_getStrById(53)..g_getStrById(265))
		end

		Image_array_show:loadTexture("ui_linearray_" .. v.u_IconShow[1] ..".png",1)
		Image_array_bg:loadTexture("ui_linearray_" .. v.u_IconShow[2] ..".png",1)
		if g_player.lv >= v.NeedLv then
			Image_lock:hide()
		else
			Image_lock:show()
		end
		Panel_array.data = v
		Panel_array.Image_select = Image_select
		Panel_array.Image_now_select = Image_now_select
		if v.id == self.formationid then
			Panel_array.Image_select:show()
			Panel_array.Image_now_select:show()
		else
			Panel_array.Image_select:hide()
			Panel_array.Image_now_select:hide()
		end
		Text_line_name:setString(v.s_Name)
		g_setLabelScale(Text_line_name)
		self.ListView_array:pushBackCustomItem(Panel_array)
		Panel_array.formationid = v.id
		Panel_array.NeedLv = v.NeedLv
		UIBase:addTouchEventListenerWithType(Panel_array,handler(self,self.selectLine))
	end
end

function UILineArray:selectLine(sender)
	if sender.NeedLv > g_player.lv then
		g_showTipsById(7,sender.NeedLv)
		return
	end
	for i,v in ipairs(self.ListView_array:getItems()) do
		if v.data.id == self.lineups[self.line_index].formationid then
			v.Image_now_select:show()
			v.Image_select:hide()
		else
			v.Image_select:hide()
			v.Image_now_select:hide()
		end
		
	end
	if sender.data.id == self.lineups[self.line_index].formationid then
		sender.Image_select:show()
	else
		sender.Image_select:show()
		sender.Image_now_select:hide()
	end
	
	self.formationid = sender.formationid

end

function UILineArray:saveFormation()
	local heroids = {}
	for i,v in ipairs(self.lineups[self.line_index].heroid) do
		if v~= 0 then
			table.insert(heroids,v)
		end
	end
	local u_Point = g_tab("TAB_Arrangment",self.formationid,"u_Point")
	self.parentUI:chanegFormation(self.formationid,self.parentUI:gotoBattlePoint(heroids, u_Point))
	self:close()
end

-- function UILineArray:saveFormation()
-- 	local heroids = {}
-- 	for i,v in ipairs(self.lineups[1].heroid) do
-- 		if v~= 0 then
-- 			table.insert(heroids,v)
-- 		end
-- 		self.lineups[1].heroid[i] = 0
-- 	end
-- 	local u_Point = g_tab("TAB_Arrangment",self.formationid,"u_Point")
-- 	for i,v in ipairs(u_Point) do
-- 		if heroids[i] then
-- 			self.lineups[1].heroid[v] = heroids[i]
-- 		end
-- 	end
-- 	local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
-- 	readerline.lineuptype = self.line_type
-- 	readerline.index = 0
-- 	readerline.formationid = self.formationid
-- 	readerline.weaponid = self.lineups[1].weaponid
-- 	for i,v in ipairs(self.lineups[1].heroid) do
-- 		readerline.heroid:append(v)
-- 	end
-- 	NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
-- end

-- function UILineArray:onMessage(msgId,reader)
-- 	if msgId == msg_pb.MSGID_LINEUP_SAVE_RESP then
-- 		self.parentUI:chanegFormation(self.formationid,self.lineups[1].heroid)
-- 		self:close()
-- 	end
-- end

return UILineArray