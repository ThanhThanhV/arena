local UITempleRecords = class('UITempleRecords', UIBase)

function UITempleRecords:onInit()
	self.csbPath = 'res/ccs/UITempleRecords.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_61.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	if #self._args > 0 then
		self.nodes.Image_no_list:hide()
		table.sort(self._args, function(a, b)
			if a.fighttime ~= b.fighttime then
				return a.fighttime > b.fighttime
			end
		end)
		g_createListViewItem(self, self.nodes.ListView_chapter_reward, 1, self._args, self.nodes.Panel_get_item, handler(self,self.drawItem), #self._args)
	end
end

function UITempleRecords:drawItem(item)
	local Text_player_name = g_seekWidgetByName(item, 'Text_player_name')
	Text_player_name:setString(g_getStrById(714).. item.data.name)
	local Text_power = g_seekWidgetByName(item, 'Text_power')
	Text_power:setString(g_getStrById(715).. item.data.powerval)
	local Text_times = g_seekWidgetByName(item, 'Text_times')
	Text_times:setString(os.date("%Y-%m-%d %H:%M:%S", item.data.fighttime))
	local Text_result = g_seekWidgetByName(item, 'Text_result')
	if item.data.result == 1 then
		Text_result:setString(string.format(g_getStrById(717), item.data.evolutioncount))
	else
		Text_result:setString(string.format(g_getStrById(716), item.data.evolutioncount))
	end
	local Button_video = g_seekWidgetByName(item, 'Button_video', handler(self, self.playBack))
	Button_video.battleid = item.data.battleid
	local Text_array = g_seekWidgetByName(item, 'Text_array')
	Text_array:setString(g_tab('TAB_Arrangment', math.max(1, item.data.linetype), 's_Name'))
	local ListView_hero = g_seekWidgetByName(item, 'ListView_hero')
	local linelist = {}
	for i,v in ipairs(item.data.linelist) do
		if v.configid > 0 and v.lv > 0 then
			table.insert(linelist, v)
		end
	end
	if item.data.reliefer and item.data.reliefer.configid > 0 then
		local reliefer = {}
		reliefer.configid = item.data.reliefer.configid
		reliefer.starlv = item.data.reliefer.starlv
		reliefer.lv = item.data.reliefer.lv
		reliefer.reliefer = true
		table.insert(linelist, reliefer)
	end
	g_createListViewItemWidth(ListView_hero, ListView_hero, 1, linelist, self.nodes.Panel_hero, handler(self,self.drawSprite), #linelist)
end

function UITempleRecords:drawSprite(item)
	local NItem
	if item.data.reliefer then
		NItem = G_ItemAll:icon({configid = item.data.configid, netData = {star = item.data.starlv, lv = item.data.lv}, reliefer = true})
	else
		NItem = G_ItemAll:icon({configid = item.data.configid, netData = {star = item.data.starlv, lv = item.data.lv}})
	end
	item:addChild(NItem)
end

function UITempleRecords:playBack(sender)
	local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
	reader.battleid = sender.battleid
	reader.instance = g_player.instance
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
end

function UITempleRecords:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TEMPLE_PLAY_BACK_RESP and reader.returncode == 0 then
		g_openDlgWithNameMore("UIFight",DlgManager._ui,{battleData = reader.data})
	end
end

return UITempleRecords