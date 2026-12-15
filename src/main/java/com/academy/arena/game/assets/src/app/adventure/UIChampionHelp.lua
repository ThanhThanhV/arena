local UIChampionHelp = class("UIChampionHelp",UIBase)

function UIChampionHelp:onInit()
	self.csbPath = "res/ccs/UIChampionHelp.csb"
	self:createNode()
	self.data = self._args[1]
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_sure")
	
	self.ListView_help_hero = g_seekWidgetByName(self._root,"ListView_help_hero")

	self.Panel_myhero = g_seekWidgetByName(self._root,"Panel_myhero")
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	if self.data.block_state ~= 2 then
		self.Button_sure:hide()
	end
	dump(self.data)
	-- dump(self.data.hirehero)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_82.png",self)
	self.ListView_help_hero:removeAllChildren()
	self.ListView_help_hero:stopAllActions()
	g_createListViewItem(self,self.ListView_help_hero,1,self.data.heroes,self.Panel_myhero,handler(self,self.updateCells))
end

function UIChampionHelp:updateCells(item)
	-- dump(item.data)
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item")
	local Text_hero_name = g_seekWidgetByName(item,"Text_hero_name"):setString(g_tab("TAB_Hero",item.data.configid,"s_Name"))
	local Text_power_num = g_seekWidgetByName(item,"Text_power_num"):setString(item.data.fight)
	local Button_look = g_seekWidgetByName(item,"Button_look",handler(self,self.look)):hide()
	Button_look.data = item.data
	item.CheckBox_find = g_seekWidgetByName(item,"CheckBox_find",handler(self,self.select))
	item.CheckBox_find.id = item.data.id
	item.CheckBox_find.index = item.index
	-- item.CheckBox_find:setSelected(item.CheckBox_find.select)

	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {lv = item.data.lv, star = item.data.star}})
	Panel_myhero_item:addChild(nitem)
end

function UIChampionHelp:sure( )
	if self.id ~= nil then
		print("3333333333333",self.data.block_id,self.id )
		local reader = conquer_pb.MSG_CONQUER_HIRE_REQ()
		reader.block_id = self.data.block_id
		reader.id = self.id
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HIRE_REQ,reader)
	end
end

function UIChampionHelp:look(sender)
	g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
end

function UIChampionHelp:select(sender)
	for i,v in ipairs(self.ListView_help_hero.cells) do
		if v.index == sender.index then
			self.id = sender.id
		end
		v.CheckBox_find:setSelected(false)
	end
end

function UIChampionHelp:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_HIRE_RESP then
		if reader.returncode == 0 then
			-- printLog(reader)
			self:close()
		end
	end
end

return UIChampionHelp