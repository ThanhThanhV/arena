local UIMazeHp = class("UIMazeHp",UIBase)

function UIMazeHp:onInit()
	self.csbPath = 'res/ccs/UIMazeHp.csb'
	self:createNode()

	self._type = self._args.type
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_use, handler(self, self.use))
	self.boss_pos = {7,9,17,19,13}


	if self._type == 1 then
		-- dump(MazeCache.MazeData.InterfaceData)
		self.addHpHero = MazeCache.MazeData.selecthero
		for i,v in ipairs(MazeCache.MazeData.herolist) do
			if v.id == self.addHpHero then
				self.chooseHeroHp = v.value[2]
			end
		end
		g_loadTextureByCode(self.nodes.Image_useitem,"res/icon/UIMaze/maze_event_5.png",self)
		self.nodes.Text_item_name:setString(g_getStrById(1651))
		self.nodes.Text_result:setString(g_getStrById(1344))
		self.nodes.Text_residue:setString(string.format(g_getStrById(1339),g_tab("TAB_GlobleValue",10087,"Value")-MazeCache.MazeData.InterfaceData.usehppotion))
		self.nodes.Text_surplus:setString(string.format(g_getStrById(1341),MazeCache.MazeData.InterfaceData.hppotion))
		self:updateList()
		self.nodes.Image_cost:hide()
	else
		g_loadTextureByCode(self.nodes.Image_useitem,"res/icon/UIMaze/maze_event_6.png",self)
		self.nodes.Text_item_name:setString(g_getStrById(1652))
		self.nodes.Text_result:setString(g_getStrById(1343))
		self.nodes.Text_residue:setString(string.format(g_getStrById(1339),g_tab("TAB_GlobleValue",10089,"Value")-MazeCache.MazeData.InterfaceData.useexorcism))
		self.nodes.Text_surplus:setString(string.format(g_getStrById(1340),MazeCache.MazeData.InterfaceData.exorcism))
		if MazeCache.MazeData.InterfaceData.exorcism <= 0 then
			self.nodes.Image_cost:show()
			self.nodes.Text_cost:setString(g_tab("TAB_GlobleValue",10088,"Value"))
		else
			self.nodes.Image_cost:hide()
		end
		
		self:getBossData()
		self.killBoss = 0

		dump(self.boss)
	end
end

function UIMazeHp:getBossData( ... )
	self.boss = {}
	self.deadBossId = {}

	for i,v in ipairs(MazeCache.MazeData.openpos) do
		for k,m in ipairs(self.boss_pos) do
			if v == m then
				table.insert(self.deadBossId,g_tab("TAB_LabyrinthMap",MazeCache.MazeData.curlayer,"u_Monster")[k])
			end
		end
	end
	for i,v in ipairs(g_tab("TAB_LabyrinthMap",MazeCache.MazeData.curlayer,"u_Monster")) do
		local isdead = false
	 	for k,m in ipairs(self.deadBossId) do
	 		if v == m then
	 			isdead = true
	 		end
	 	end
	 	local data = {pos = i,id = v}
	 	if not isdead then
	 		if i == 5 then
	 			if #self.deadBossId == 4 then
	 				table.insert(self.boss,data)
	 			end
	 		else
	 			table.insert(self.boss,data)
	 		end
	 	end
	end

	if #self.boss > 0 then
		self:updateBoss()
	-- else
	-- 	self:hide()
	-- 	g_showTipsById(1667)
	-- 	self:delayFunc(function (  )
	-- 		self:close()
	-- 	end,1)
	end
end

function UIMazeHp:updateList( ... )
	self.nodes.ListView_hero:removeAllChildren()
	g_createListViewItemWidth(self,self.nodes.ListView_hero,5,MazeCache.MazeData.herolist,self.nodes.Panel_hero_show,handler(self,self.DrawMyHero))
end

function UIMazeHp:updateBoss( ... )
	self.nodes.ListView_hero:removeAllChildren()
	local layout = nil
	local boder = 0
	local margin = self.nodes.ListView_hero:getItemsMargin()
	local allMargin = (#self.boss - 1)*margin
	boder = (self.nodes.ListView_hero:getContentSize().width - allMargin - self.nodes.Panel_monster:getContentSize().width*#self.boss)/2
	for i,v in ipairs(self.boss) do
		-- dump(v)
		local cell = self.nodes.Panel_monster:clone()
		local data = {}

		cell.data = v
		self:DrawBoss(cell)

		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(self.nodes.ListView_hero:getContentSize().width,self.nodes.Panel_monster:getContentSize().height)
			self.nodes.ListView_hero:addChild(layout)
		end
		
		local x = (i-1)*(self.nodes.Panel_monster:getContentSize().width + margin ) + boder
		cell:setPosition(cc.p(x,0))
		layout:addChild(cell)
	end	
end

function UIMazeHp:DrawMyHero( item )
	local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
	local LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	-- print("------------",MazeCache.MazeData.selecthero,item.data.id)
	if item.data.id == self.addHpHero then
		nitem:setSelect(true)
	else
		nitem:setSelect(false)
	end

	LoadingBar_hp:setPercent(item.data.value[2]/100)
	if item.data.value[2] > 0 then
		if nitem.Image_dead then
			nitem.Image_dead:hide()
		end
	else
		if nitem.Image_dead then
			nitem.Image_dead:show()
		end
	end
	
	Panel_hero:addChild(nitem)
	Panel_hero.id = item.data.id
	Panel_hero.hp = item.data.value[2]

	UIBase:addTouchEventListenerWithType(Panel_hero, handler(self, self.selectHero))
end

function UIMazeHp:DrawBoss( item )
	local Image_monster_head = g_seekWidgetByName(item,"Image_monster_head")
	local Image_selected = g_seekWidgetByName(item,"Image_selected")
	if item.data.pos == self.killBoss then
		Image_selected:show()
	else
		Image_selected:hide()
	end
	g_loadTextureByCode(Image_monster_head,"res/icon/HeroHead/herohead_"..g_tab("TAB_Monster",item.data.id,"Icon")..".png",self)
	UIBase:addTouchEventListenerWithType(item, handler(self, self.selectBoss))
end

function UIMazeHp:selectHero( sender )
	if sender.hp <= 0 then
		g_showTipsById(1774)
		return
	end
	self.chooseHeroHp = sender.hp
	self.addHpHero = sender.id
		-- print("=====",self.addHpHero)
	for i,v in ipairs(self.nodes.ListView_hero.cells) do
		self:DrawMyHero(v)
	end
end

function UIMazeHp:selectBoss( sender )
	self.killBoss = sender.data.pos
	self:updateBoss()
end

function UIMazeHp:use( sender )
	if self._type == 1 then
		if MazeCache.MazeData.InterfaceData.hppotion < 1 then
			g_openTips(string.format(g_getStrById(1483), g_getStrById(1651)))
			return
		end
		if g_tab("TAB_GlobleValue",10087,"Value")-MazeCache.MazeData.InterfaceData.usehppotion <= 0 then
			g_openTips(string.format(g_getStrById(1465), g_getStrById(1651)))
			return
		end
		if (self.chooseHeroHp / 100) == 100 then
			g_showTipsById(1463)
			return
		end
		local reader = maze_pb.MSG_MAZE_USEHPPOTION_REQ()
		reader.id:append(self.addHpHero)
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_USEHPPOTION_REQ,reader)
	else
		-- if MazeCache.MazeData.InterfaceData.exorcism < 1 then
		-- 	g_openTips(string.format(g_getStrById(1483), g_getStrById(1652)))
		-- 	return
		-- end
		if g_tab("TAB_GlobleValue",10089,"Value")-MazeCache.MazeData.InterfaceData.useexorcism <= 0 then
			g_openTips(string.format(g_getStrById(1465), g_getStrById(1652)))
			return
		end
		if self.killBoss == 0 then
			g_showTipsById(1460)
		else
			if MazeCache.MazeData.InterfaceData.exorcism <= 0 then
				local reader = maze_pb.MSG_MAZE_BUYPOISON_REQ()
				reader.count = 1
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_BUYPOISON_REQ,reader)
			else
				local reader = maze_pb.MSG_MAZE_USEEXORCISM_REQ()
				reader.bossindex:append(self.killBoss)--sender.bossindex
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_USEEXORCISM_REQ,reader)
			end
		end
	end
end

function UIMazeHp:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_MAZE_USEHPPOTION_RESP then
    	-- print("11111111111111111111")
		if reader.returncode == 0 then
			g_openTips(string.format(g_getStrById(1457),g_getStrById(1651)))
			self:close()
		end
	elseif msgId == msg_pb.MSGID_MAZE_USEEXORCISM_RESP then
		-- print("222222222222222222")
		if reader.returncode == 0 then
			g_openTips(string.format(g_getStrById(1457),g_getStrById(1652)))
			self:close()
		end
	elseif msgId == msg_pb.MSGID_MAZE_BUYPOISON_RESP then
		if reader.returncode == 0 then
			-- for i,v in ipairs(self.nodes.ListView_hero.cells) do
				local reader = maze_pb.MSG_MAZE_USEEXORCISM_REQ()
				reader.bossindex:append(self.killBoss)--sender.bossindex
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_USEEXORCISM_REQ,reader)
			-- end
		end
	end
end

return UIMazeHp