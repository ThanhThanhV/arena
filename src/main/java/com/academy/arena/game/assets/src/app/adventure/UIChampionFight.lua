local UIChampionFight = class("UIChampionFight",UIBase)

function UIChampionFight:onInit()
	self.csbPath = "res/ccs/UIChampionFight.csb"
	self:createNode()
	self.position = self._args[1]	
	self.mapData = ConquerCache.blocks[self.position]
	if self.mapData.block_type == 7 then
		-- self.boss = g_tab("TAB_ConquerCaveMonster",self.mapData.data[1],"u_Monster")[1]
		self.boss = g_tab("TAB_ConquerCaveMonster",self.mapData.data[1])
		self.bossData = g_tab("TAB_Monster",self.boss.u_Monster[1][1])
		self.bossData.u_Monster = self.boss.u_Monster
	end
	self.myLineup = ConquerCache.getLineup()
	-- self.mapData.heroes 
	-- self.haveHero = false
	-- for i,v in ipairs(self.myLineup.heroid) do
	-- 	if v ~= 0 then
	-- 		self.haveHero = true
	-- 	end
	-- end
	-- if not self.haveHero then
	-- 	self.myLineup = g_player.lineups[1][1]
	-- end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_85.png",self)
	self.isJump = false
    if GameUserDefault.getString(g_player.id.."ChampionFight") ~= "" and GameUserDefault.getString(g_player.id.."ChampionFight") == "1" then
        self.isJump = true
    end
    self.CheckBox_jump = g_seekWidgetByName(self._root,"CheckBox_jump",handler(self,self.jumpAction))
    self.CheckBox_jump:setSelected(self.isJump)
	if g_player.lv < 40 then
		self.CheckBox_jump:hide()
	else
		self.CheckBox_jump:show()
	end
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item") --奖励

	self.Panel_hero_info = g_seekWidgetByName(self._root,"Panel_hero_info") --左头
	self.Image_my_head = g_seekWidgetByName(self.Panel_hero_info,"Image_my_head")
	self.Text_my_name = g_seekWidgetByName(self.Panel_hero_info,"Text_my_name"):setString(g_player.name)
	self.Text_power_num = g_seekWidgetByName(self.Panel_hero_info,"Text_power_num")
	self.Image_gain = {}
	for i = 1,3 do
		self.Image_gain[i] = g_seekWidgetByName(self.Panel_hero_info,"Image_gain_"..i)
		self.Image_gain[i].Text_have_gain = g_seekWidgetByName(self.Image_gain[i],"Text_have_gain")
	end
	self.Text_combat_value = g_seekWidgetByName(self.Panel_hero_info,"Text_combat_value")

	self.Panel_hero_enemies = g_seekWidgetByName(self._root,"Panel_hero_enemies") --右头
	self.Image_my_head_1 = g_seekWidgetByName(self.Panel_hero_enemies,"Image_my_head")
	self.Text_my_name_1 = g_seekWidgetByName(self.Panel_hero_enemies,"Text_my_name")
	if self.mapData.block_type == 7 then
		self.rightname = self.boss.s_Name
	else
		self.rightname = self.mapData.rival.name
	end
	self.Text_my_name_1:setString(self.rightname)
	self.Text_power_num_1 = g_seekWidgetByName(self.Panel_hero_enemies,"Text_power_num")
	self.Image_gain_1 = {}
	for i = 1,3 do
		self.Image_gain_1[i] = g_seekWidgetByName(self.Panel_hero_enemies,"Image_gain_"..i):hide()
		self.Image_gain_1[i].Text_have_gain = g_seekWidgetByName(self.Image_gain[i],"Text_have_gain")
	end
	self.Text_combat_value_1 = g_seekWidgetByName(self.Panel_hero_enemies,"Text_combat_value")
	-- self.Text_combat_value_1:setString()
	if self.mapData.block_type == 7 then
		self.Text_combat_value_1:setString(string.format(g_getStrById(939),'\n'..100 .. "%"))
	else
		self.Text_combat_value_1:setString(string.format(g_getStrById(939),'\n'..g_tab("TAB_ConquerChallenger",self.mapData.configid,"Coefficient")/100).. "%")
	end

	self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show") --英雄

	self.Panel_my_line = g_seekWidgetByName(self._root,"Panel_my_line") --左
	self.Panel_hero_line = {}
	for i=1,9 do
		self.Panel_hero_line[i] = g_seekWidgetByName(self.Panel_my_line,"Panel_hero_line_"..i)
	end
	self.Panel_pet = {}
	for i=1,4 do
		self.Panel_pet[i] = g_seekWidgetByName(self.Panel_my_line,"Panel_pet_"..i):hide()
		self.Panel_pet[i].Panel_pet_skill = g_seekWidgetByName(self.Panel_my_line,"Panel_pet_skill")
		self.Panel_pet[i].Image_lock = g_seekWidgetByName(self.Panel_my_line,"Image_lock")
	end
	self.Text_totle_lv = g_seekWidgetByName(self.Panel_my_line,"Text_totle_lv"):hide()

	self.Panel_enemies_line = g_seekWidgetByName(self._root,"Panel_enemies_line") --右
	self.Panel_hero_line_1 = {}
	for i=10,18 do
		self.Panel_hero_line_1[i] = g_seekWidgetByName(self.Panel_enemies_line,"Panel_hero_line_"..i)
	end
	self.Panel_enemiespet = {}
	for i=1,4 do
		self.Panel_enemiespet[i] = g_seekWidgetByName(self.Panel_enemies_line,"Panel_enemiespet_"..i):hide()
		self.Panel_enemiespet[i].Panel_pet_skill = g_seekWidgetByName(self.Panel_enemies_line,"Panel_pet_skill")
		self.Panel_enemiespet[i].Image_lock = g_seekWidgetByName(self.Panel_enemies_line,"Image_lock")
	end
	self.Text_enemies_lv = g_seekWidgetByName(self.Panel_enemies_line,"Text_enemies_lv"):hide()

	self.Text_reward = g_seekWidgetByName(self._root,"Text_reward")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Button_form = g_seekWidgetByName(self._root,"Button_form",handler(self,self.goToFight))
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
	if self.mapData.block_state == 2 then
		self.Button_form:show()
		self.Button_challenge:show()
	else
		self.Button_form:hide()
		self.Button_challenge:hide()
	end
	g_seekWidgetByName(self._root,"Text_form")
	g_seekWidgetByName(self._root,"Text_challenge")
	g_seekWidgetByName(self._root,"Text_tips")
	-- self:updateDraw()
	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_SKILL_LIST_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HIRE_LIST_REQ)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_HIREHEROLIST_REQ) --英雄
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_RELICSLIST_REQ)  --遗物
end
function UIChampionFight:jumpAction()
    self.isJump = not self.isJump

    if self.isJump then
        GameUserDefault.setString(g_player.id.."ChampionFight","1")
    else
        GameUserDefault.setString(g_player.id.."ChampionFight","0")    
    end
end
function UIChampionFight:drawReward( item )
	local count = item.data.MinDropNum
	if g_tab("TAB_Item", item.data.DropItemID).ItemType == 8010 and ActivityCache.getActAvailability(ActBase.ACTID1016, 1) then
        count = count + math.floor(count * 0.1)
    end
	local nitem = G_ItemAll:icon({configid = item.data.DropItemID,netData = {count = count}})
    g_showItemTips(item,{configid = item.data.DropItemID})
    item:addChild(nitem)
end

function UIChampionFight:updateDraw()
	-- print(self.position)
	-- dump(self.mapData.rival)
	-- dump(self.myLineup)
	-- dump(PlanewarCache.heroData)
	local Dropid
	if self.mapData.block_type == 7 then
		Dropid = g_tab("TAB_ConquerCave",self.mapData.configid,"Dropid")
	else
		Dropid = g_tab("TAB_ConquerChallenger",self.mapData.configid,"Dropid")
	end
    local reward = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
    	if v.DropID == Dropid then
    		table.insert(reward,v)
    	end
    end
	self.ListView_reward:removeAllChildren()
	g_createListViewItemWidth(self.ListView_reward,self.ListView_reward,1,reward,self.Panel_item,handler(self,self.drawReward))

	g_setPlayerIcon(self,self.Image_my_head,g_player.configid,g_player.head_frame)
	self.myLineupFight = 0
	for i,v in ipairs(self.myLineup.heroid) do
		if v ~= 0 then
			for k,m in pairs(ConquerCache.heros) do
			 	if v == m.id then
			 		printLog("-------------------------",m)
			 		if m.configid == 0 then
			 			dump(m)
			 		end
					local nitem = G_ItemAll:icon({configid = m.configid,netData = m})
					local hero = self.Panel_hero_show:clone()
					local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item",handler(self,self.look))
					Panel_hero_item.data = m
					Panel_hero_item:addChild(nitem)
					local LoadingBar_1 = g_seekWidgetByName(hero,"LoadingBar_1")
					local curr_hp = m.hp_percent or 100
					LoadingBar_1:setPercent(curr_hp)
					hero:setPosition(0,0)
					if curr_hp > 0 then
						self.myLineupFight = self.myLineupFight + m.fight
						-- print("-------------------------------fight",m.fight)
						self.Panel_hero_line[i]:addChild(hero)
					end
			 	end
			end
		end
	end
	local Image_no_hero = g_seekWidgetByName(self.nodes.Panel_my_help, 'Image_no_hero'):show()
	local Panel_help_hero = g_seekWidgetByName(self.nodes.Panel_my_help, 'Panel_help_hero'):hide()
	if self.myLineup.relieferid > 0 then
		local heroData
		for i,v in ipairs(ConquerCache.heros) do
			if v.id == self.myLineup.relieferid then
				heroData = v
				break
			end
		end
		Panel_help_hero:show()
		local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData,reliefer = true})
		local hero = self.Panel_hero_show:clone()
		local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item",handler(self,self.look))
		Panel_hero_item.data = heroData
		Panel_hero_item:addChild(nitem)
		local LoadingBar_1 = g_seekWidgetByName(hero,"LoadingBar_1")
		local curr_hp = heroData.hp_percent or 100
		LoadingBar_1:setPercent(curr_hp)
		hero:setPosition(0,0)
		if curr_hp > 0 then
			self.myLineupFight = self.myLineupFight + heroData.fight
			Image_no_hero:hide()
			Panel_help_hero:addChild(hero)
		end
	else
		Image_no_hero:show()
	end
	self.Text_power_num:setString(self.myLineupFight)
	local Image_no_hero = g_seekWidgetByName(self.nodes.Panel_other_help, 'Image_no_hero'):show()
	local Panel_help_hero = g_seekWidgetByName(self.nodes.Panel_other_help, 'Panel_help_hero'):hide()
	if self.mapData.block_type == 7 then
		g_loadTextureByCode(self.Image_my_head_1,"res/icon/HeroHead/herohead_"..self.bossData.Icon..".png",self)
		self.Text_power_num_1:setString(self.bossData.MonsterFightValue)
		self.mapData.lv = self.mapData.Level
		
		local nitem = G_ItemAll:icon({configid = self.boss.u_Monster[1][1],netData = self.bossData})
		local hero = self.Panel_hero_show:clone()
		local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item",handler(self,self.look))
		Panel_hero_item.data = self.bossData
		Panel_hero_item:addChild(nitem)
		local LoadingBar_1 = g_seekWidgetByName(hero,"LoadingBar_1")
		for i,v in ipairs(self.bossData.u_InitialAttribute) do
			if v[1] == 2 then
				self.boss_max_hp = v[2]
			end
		end
		LoadingBar_1:setPercent(100)
		hero:setPosition(0,0)
		self.Panel_hero_line_1[self.boss.u_Monster[1][2]+9]:addChild(hero)
		
	else
		g_setPlayerIcon(self,self.Image_my_head_1,self.mapData.rival.headid,self.mapData.rival.headframe)
		self.Text_power_num_1:setString(self.mapData.fightpower)
			-- dump(self.mapData.rival)
		for i,v in ipairs(self.mapData.heroes) do  --敌方
				local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
				local hero = self.Panel_hero_show:clone()
				local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item")--,handler(self,self.look)
				local hp_percent = v.hp_percent or 100
				if hp_percent <= 0 then
					if nitem.Image_dead then
						nitem.Image_dead:show()
					end
				else
					if nitem.Image_dead then
						nitem.Image_dead:hide()
					end
				end
				Panel_hero_item.data = v
				Panel_hero_item:addChild(nitem)
				local LoadingBar_1 = g_seekWidgetByName(hero,"LoadingBar_1")
				LoadingBar_1:setPercent(hp_percent)
				hero:setPosition(0,0)
				print("敌方位置 ",v.position)
				self.Panel_hero_line_1[v.position+9]:addChild(hero)
		end
		if self.mapData.reliefer and self.mapData.reliefer.configid then
			local v = self.mapData.reliefer
			Image_no_hero:hide()
			Panel_help_hero:show()
			local nitem = G_ItemAll:icon({configid = v.configid,netData = v, reliefer = true})
			local hero = self.Panel_hero_show:clone()
			local Panel_hero_item = g_seekWidgetByName(hero,"Panel_hero_item")
			local hp_percent = v.hp_percent or 100
			if hp_percent <= 0 then
				if nitem.Image_dead then
					nitem.Image_dead:show()
				end
			else
				if nitem.Image_dead then
					nitem.Image_dead:hide()
				end
			end
			Panel_hero_item.data = v
			nitem:setScale(0.8)
			Panel_hero_item:addChild(nitem)
			local LoadingBar_1 = g_seekWidgetByName(hero,"LoadingBar_1")
			LoadingBar_1:setPercent(hp_percent)
			hero:setPosition(0,0)
			Panel_help_hero:addChild(hero)
		end
	end

end

function UIChampionFight:look(sender)
	dump(sender.data)
	if g_is_ios_check then
	else
		-- g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
	end
end

function UIChampionFight:goToFight( ... )
	-- if self.mapData.block_type == 7 then
		-- g_openDlgWithNameMore("UILine",DlgManager._ui,{g_type = self.mapData.block_type,_type = GameConst.FIGHT_TYPE_3002,line_type = 29,levelData = self.bossData,position = self.position,boss = 1})
		-- g_openDlgWithNameMore("UILine",DlgManager._window,{_type = GameConst.FIGHT_TYPE_3002,line_type = 8,levelData = self.mapData,rightname = self.rightname,boss = 1})
	-- else
	-- if true then
	-- 	local reader = conquer_pb.MSG_CONQUER_CHALLENGE_REQ()
	-- 	reader.block_id = self.position
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_CHALLENGE_REQ,reader)
		-- return
	-- end
	self:addBossData()
		dump(self.mapData)
		-- PlanewarCache.MonsterFightValue = tonumber(self.Text_power_num_1:getString())
		g_openDlgWithNameMore("UILine",DlgManager._ui,{g_type = self.mapData.block_type,_type = GameConst.FIGHT_TYPE_3002,line_type = 29,levelData = self.mapData,rightname = self.rightname,position = self.position,rightpower = self.mapData.rival.fightpower})
		if GAME_NAME == "xiyou" then
		else
			if g_main_home then
				g_main_home:show()
			end
		end
	-- end
	 self:close()
end

function UIChampionFight:saveLine()
	local lineup = self.myLineup
		local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
		readerline.lineuptype = lineup.lineuptype
		readerline.index = 0
		readerline.formationid = lineup.formationid
		readerline.weaponid = lineup.weaponid
		readerline.heartenid = lineup.heartenid
		readerline.relieferid = lineup.relieferid
		for i,v in ipairs(lineup.heroid) do
			readerline.heroid:append(v)
		end
		for i,v in ipairs(g_player.lineups[lineup.lineuptype][1].cards) do --临时阵容无法镶嵌卡片
			readerline.cards:append(v)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
end

function UIChampionFight:challenge( ... )

	local noHp = true
	local heroNum = 0
	local canset = false
	for i,v in ipairs(self.myLineup.heroid) do
		if v ~= 0 then
			if g_tab("TAB_Arrang",self.myLineup.lineuptype,"IsResonance") == 0 then
				local data = HeroCache.getHeroInfo(v)
				if data and ResonanceCache.checkLineSunAndBase(data,self.myLineup) then
					g_showTipsById(4169)
					return 
				end
			end
			canset = true
			heroNum = heroNum + 1
			for k,m in pairs(ConquerCache.heros) do
			 	if v == m.id then
					if m.hp_percent then
						if m.hp_percent > 0 then
							noHp = false
						end
					else
						noHp = false
					end
			 	end
			end
		end
	end
	if noHp then
		g_showTipsById(1695)
		return
	end
	if not canset then
		g_showTipsById(413)
		return
	end
	self:addBossData()
	self:saveLine()
	if heroNum < 5 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(1696),function ()
		    local reader = conquer_pb.MSG_CONQUER_CHALLENGE_REQ()
			reader.block_id = self.mapData.block_id
			NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_CHALLENGE_REQ,reader)
			-- self:close()
	    end,nil)
	else
	    local reader = conquer_pb.MSG_CONQUER_CHALLENGE_REQ()
		reader.block_id = self.mapData.block_id
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_CHALLENGE_REQ,reader)
		-- self:close()
	end

	-- g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_3002,line_type = 8,levelData = self.mapData,rightname = string.format(g_getStrById(1581),PlanewarCache.layer),position = self.position}):changeFunc()

end

function UIChampionFight:addBossData( ... )

		if self.mapData.block_type == 7 then
			self.mapData.heroes = {}
			self.bossData.configid = self.boss.u_Monster[1][1]
			self.bossData.position = self.boss.u_Monster[1][2]
			self.bossData.value ={}
			self.bossData.value[2] = 100
			self.bossData.value[3] = 100
			self.bossData.star = self.bossData.InitialStar
			self.bossData.lv = self.bossData.Level
			table.insert(self.mapData.heroes,self.bossData)
			self.mapData.fightpower = self.bossData.MonsterFightValue
			-- dump(self.boss)
		end
	-- end
end

function UIChampionFight:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_CONQUER_HIRE_LIST_RESP then
		if reader.returncode == 0 then
			-- PlanewarCache.updateHeroData( reader )
			self:updateDraw()
		end
	elseif msgId == msg_pb.MSGID_CONQUER_SKILL_LIST_RESP then
		if reader.returncode == 0 then
			self.skillids = reader.skills_ids
			local type_1 = 0
			local type_2 = 0
			local type_3 = 0
			self.power_add = 0
			for i,v in ipairs(reader.skills_ids) do
				local Quality = g_tab("TAB_ConquerSkill",v,"Quality")
				print("====-=-=-q",v,Quality,g_tab("TAB_ConquerSkill",v,"Quality"))
				if Quality == 2 then
					type_1 = type_1 + 1
				elseif Quality == 3 then
					type_2 = type_2 + 1
				elseif Quality == 4 then
					type_3 = type_3 + 1
				end
				-- self.power_add = self.power_add + g_tab("TAB_ConquerSkill",v,"Power")
				self.power_add = self.power_add + 1
			end
			local types = {type_1,type_2,type_3}
			for i=1,3 do
				print(types[i])
				self.Image_gain[i].Text_have_gain:setString(types[i])
			end
			self.Text_combat_value:setString(string.format(g_getStrById(938),self.power_add))
		end
	end
end

return UIChampionFight