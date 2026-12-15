local UIMyHeroTreasureRemindElse = class('UIMyHeroTreasureRemindElse', UIBase)

function UIMyHeroTreasureRemindElse:onInit()
	self.csbPath = 'res/ccs/UIMyHeroTreasureRemindElse.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.suitSure))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_today, handler(self, self.noNotice))
	self.nodes.CheckBox_today.select = false
	self.nodes.CheckBox_today:setSelected(false)
	GameUserDefault.setString('tre_remind_else_'..g_player.id, 'false')
	self.nodes.Text_select_num:setString(string.format(g_getStrById(2825), g_tab('TAB_Hero', self._args.herodata.configid, 's_Name')))
	local herodata = {}
	for i,v in ipairs(self._args.otherdatas) do
		table.insert(herodata, HeroCache.getHeroInfo(v.heroid))
	end
	g_centerDrawAward(herodata, self.nodes.ListView_hero, self.nodes.Panel_hero)
	g_centerDrawAward(self._args.otherdatas, self.nodes.ListView_treasure, self.nodes.Panel_item)
end

function UIMyHeroTreasureRemindElse:noNotice()
	self:delayFunc(function ()
		if self.nodes.CheckBox_today.select then
			self.nodes.CheckBox_today:setSelected(false)
			self.nodes.CheckBox_today.select = false
			GameUserDefault.setString('tre_remind_else_'..g_player.id, 'false')
		else
			self.nodes.CheckBox_today:setSelected(true)
			self.nodes.CheckBox_today.select = true
			GameUserDefault.setString('tre_remind_else_'..g_player.id, 'true')
		end
	end)
end

function UIMyHeroTreasureRemindElse:suitSure()
	local sameheroid = {}
	for i,v in ipairs(self._args.otherdatas) do
		if not table.indexOf(sameheroid, v.heroid) then
			table.insert(sameheroid, v.heroid)
		end
	end
	local reader = hero_pb.MSG_HERO_AUTO_DETTACH_TREASURE_REQ()
	reader.heroid = self._args.herodata.id
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_TREASURE_REQ, reader)
	dump(sameheroid)
	if #sameheroid == 1 and #self._args.otherdatas == 4 then
		local reader = hero_pb.MSG_HERO_AUTO_DETTACH_TREASURE_REQ()
		reader.heroid = sameheroid[1]
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_TREASURE_REQ, reader)
	else
		for i,v in ipairs(self._args.otherdatas) do
			local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
			reader.heroid = v.heroid
			reader.index = g_tab("TAB_Treasure", v.configid, 'Position')
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
		end
	end
	local reader = hero_pb.MSG_HERO_AUTO_ATTACH_TREASURE_REQ()
	reader.heroid = self._args.herodata.id
	dump(self._args.herodata.treasure_hole)
	dump(self._args.otherdatas)
	for j,k in ipairs(self._args.scheme.itemid) do
		reader.itemid:append(k)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_ATTACH_TREASURE_REQ, reader)
	self:close()
end

return UIMyHeroTreasureRemindElse