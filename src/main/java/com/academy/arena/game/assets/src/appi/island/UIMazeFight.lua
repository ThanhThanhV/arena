local UIMazeFight = class("UIMazeFight",UIBase)

function UIMazeFight:onInit()
	self.csbPath = 'res/ccs/UIMazeFight.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_94.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self,self.close))

	self.bossId = self._args.bossId
	self.bossData = self._args.bossData
	self.fightnum = 0

	print("_+_+_+_++_+_+_+_+_+_+_==-==-=-==_+_+self.bossId",self.bossId)

	self.Panel_hero_my = g_seekWidgetByName(self._root,"Panel_hero_my")
	self.left = g_seekWidgetByName(self.Panel_hero_my,"Panel_hero")
	self.LoadingBar_hp_left = g_seekWidgetByName(self.Panel_hero_my,"LoadingBar_hp") 
	self.Panel_hero_enemy = g_seekWidgetByName(self._root,"Panel_hero_enemy")
	self.right = g_seekWidgetByName(self.Panel_hero_enemy,"Panel_hero")
	self.LoadingBar_hp_right = g_seekWidgetByName(self.Panel_hero_enemy,"LoadingBar_hp") 
	self:addTouchEventListenerWithType(self.nodes.CheckBox_jump,handler(self,self.setjump))
	if GameUserDefault.getString('MazeJump'..g_player.id) == 'true' then
		self.mazeJump = 'true'
	else
		self.mazeJump = 'false'
	end
	print("_+_+_+_+_+_+_+_+mazeJump",self.mazeJump)

	--MazeCache.MazeData.maxlayer = 999
	if MazeCache.MazeData.maxlayer > g_tab("TAB_GlobleValue",10100,"Value") or MazeCache.MazeData.curlayer > g_tab("TAB_GlobleValue",10100,"Value") then
		self.nodes.CheckBox_jump:show()
		if self.mazeJump == "true" then
			self.nodes.CheckBox_jump:setSelected(true)
		else
			self.nodes.CheckBox_jump:setSelected(false)
		end
		GameUserDefault.setString('MazeJump'..g_player.id, self.mazeJump)
	else
		self.nodes.CheckBox_jump:hide()
		GameUserDefault.setString('MazeJump'..g_player.id, "false")
	end

	self.myHeroData = {}
	local power = 0
	for i,v in ipairs(self._args.myhero) do 
	 	if v.id == MazeCache.MazeData.selecthero then
	 		self.myHeroData = v
	 		power = v.power
	 	end
	 end

	 self.chooseBoss = {}
	 for i,v in ipairs(MazeCache.MazeData.bosslist) do
	 	if v.pos == self.bossId then
	 		self.chooseBoss = v
	 	end
	 end

	self.nodes.Text_power:setString(power)
	local nitem = G_ItemAll:icon({configid = self.myHeroData.configid,netData = self.myHeroData})
	self.left:addChild(nitem)
	self.LoadingBar_hp_left:setPercent(self.myHeroData.value[2]/100)

	local netsData = table.clone(g_tab("TAB_Monster",self.bossData[self.bossId]))
	netsData.star = netsData.InitialStar
	local bossnitem = G_ItemAll:icon({configid = self.bossData[self.bossId],netData = netsData})
	self.right:addChild(bossnitem)
	self.LoadingBar_hp_right:setPercent(self.chooseBoss.curhp/100)

	self:addTouchEventListenerWithType(self.nodes.Button_fight, handler(self, self.fight))
	-- self.nodes.Text_fight:setString(g_getStrById())
	self.nodes.Text_enemy_name:setString(g_tab("TAB_Monster",self.bossData[self.bossId],"s_Name"))
	MazeCache.MazeData.enemy_name = g_tab("TAB_Monster",self.bossData[self.bossId],"s_Name")

	self.nodes.ListView_all_hero:removeAllChildren()
	g_createListViewItemWidth(self,self.nodes.ListView_all_hero,1,MazeCache.MazeData.herolist,self.nodes.Panel_hero_show,handler(self,self.DrawMyHero))
end

function UIMazeFight:setjump( ... )
	if self.mazeJump == "true" then
		self.mazeJump = "false"
	else
		self.mazeJump = "true"
	end
	print("++++++++++=========self.mazeJump",self.mazeJump)
	GameUserDefault.setString('MazeJump'..g_player.id, self.mazeJump)
end

function UIMazeFight:DrawMyHero( item )
	local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
	Panel_hero:removeAllChildren()
	local LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	print("------------",MazeCache.MazeData.selecthero,item.data.id)
	if item.data.id == MazeCache.MazeData.selecthero then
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
			nitem:setSelect(false)
		end
	end
	
	Panel_hero:addChild(nitem)
	Panel_hero.id = item.data.id
	Panel_hero.hp = item.data.value[2]

	UIBase:addTouchEventListenerWithType(Panel_hero, handler(self, self.selectHero))
end

function UIMazeFight:selectHero( sender )
	if sender.hp <= 0 then
		g_showTipsById(1653)
		return
	end
	local reader = maze_pb.MSG_MAZE_SELECEHERO_REQ()
	reader.id = sender.id
	self.nowHeroId = sender.id
	print('sender.id', sender.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECEHERO_REQ,reader)
	MazeCache.MazeData.challengeCount = 0
end

function UIMazeFight:fight( ... )
	-- g_openDlgWithNameMore("UILine",DlgManager._window,{_type = GameConst.FIGHT_TYPE_4000,maze = true,val = self.bossId,pos = self._args.pos}):changeFunc()
	dump(self._args.pos)
	dump(self.bossId)
	if not MazeCache.MazeData.selectbossid or MazeCache.MazeData.selectbossid ~= self.bossId then
		MazeCache.MazeData.selectbossid = self.bossId
		MazeCache.MazeData.challengeCount = 0
	end
	self.fightnum = 0
	dump(MazeCache.MazeData.challengeCount)
	local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
	reader.openpos = self._args.pos
	reader.val = self.bossId
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
end

function UIMazeFight:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_SELECEHERO_RESP then --换人
		if reader.returncode == 0 then
			-- printLog(reader)
			print('reader.id', reader.id)
			MazeCache.MazeData.selecthero = reader.id
			for i,v in ipairs(self.nodes.ListView_all_hero.cells) do
				self:DrawMyHero(v)
			end
			local power = 0
			for i,v in ipairs(self._args.myhero) do
			 	if v.id == MazeCache.MazeData.selecthero then
			 		self.myHeroData = v
			 		power = v.power
			 	end
			 end
			self.nodes.Text_power:setString(power)
			self.left:removeAllChildren()
			local nitem = G_ItemAll:icon({configid = self.myHeroData.configid,netData = self.myHeroData})
			self.left:addChild(nitem)
			self.LoadingBar_hp_left:setPercent(self.myHeroData.value[2]/100)
		end
	elseif msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP and reader.returncode == 0 then --挑战
		if reader.data and reader.data.sceneid and reader.data.sceneid > 0 then
			MazeCache.MazeData.challengeCount = MazeCache.MazeData.challengeCount + 1
			if self.mazeJump == "true" then
				self.fightnum = self.fightnum + 1
				if self.fightnum < 5 then
					if reader.data.returncode == 1 then
						NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
						self:close()
					else
						local alivehp = 0
				        for i,v in ipairs(MazeCache.MazeData.herolist) do
				            if v.id == MazeCache.MazeData.selecthero then
				                alivehp = v.value[2]
				            end
				        end
				        if alivehp > 0 then
				        	local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
							reader.openpos = self._args.pos
							reader.val = self.bossId
							NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
				        else
							local args = {
								fight_type = GameConst.FIGHT_TYPE_9000,
								battleData = UILine:getBattleData(reader),
								award = reader.award,
								fight_des = MazeCache.MazeData.enemy_name,
								leftName = g_player.name,
								rightName = MazeCache.MazeData.enemy_name,
								bossId = self._args.bossId,
								openpos = self._args.pos
							}
							g_openDlgWithNameMore("UILose",nil,args)
							NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
							self:close()
						end
					end
				else
					if reader.data.returncode ~= 1 then
						local args = {
							fight_type = GameConst.FIGHT_TYPE_9000,
							battleData = UILine:getBattleData(reader),
							award = reader.award,
							fight_des = MazeCache.MazeData.enemy_name,
							leftName = g_player.name,
							rightName = MazeCache.MazeData.enemy_name,
							bossId = self._args.bossId,
							openpos = self._args.pos
						}
						g_openDlgWithNameMore("UILose",nil,args)
					end
					NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
					self:close()
				end
			else
				local battleData = UILine:getBattleData(reader)
				self._args.otherdata = self._args.otherdata or {}
				self._args.otherdata.bossId = self._args.bossId
				self._args.otherdata.openpos = self._args.pos
				FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_9000, battleData.def.name, g_player.name, MazeCache.MazeData.enemy_name, reader.award, self._args.otherdata)
	            FightCache.setBattleData(battleData,1,1)
	            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_9000,rightname = MazeCache.MazeData.enemy_name,battleData = battleData,bossId = self._args.bossId,openpos = self._args.pos})
				self:close()
			end
		end
	end
end

function UIMazeFight:setOtherAlive()
	local deaed = false
	for i,v in ipairs(self.nodes.ListView_all_hero.cells) do
		v.data = MazeCache.MazeData.herolist[i]
		if v.data.id == MazeCache.MazeData.selecthero then
			if v.data.value[2] > 0 then
			else
				deaed = true
			end
		end
		self:DrawMyHero(v)
	end
	if deaed then
		for i,v in ipairs(MazeCache.MazeData.herolist) do
			if v.value[2] > 0 then
				self.nowHeroId = v.id
				break
			end
		end
	end
	if self.nowHeroId then
		local reader = maze_pb.MSG_MAZE_SELECEHERO_REQ()
		reader.id = self.nowHeroId
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECEHERO_REQ,reader)
	end
end

return UIMazeFight