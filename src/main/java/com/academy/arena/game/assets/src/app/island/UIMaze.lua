local UIMaze = class("UIMaze",UIBase)

function UIMaze:onInit()
	self.csbPath = 'res/ccs/UIMaze.csb'
	self:createNode()

	self.mazeData = MazeCache.MazeData

	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_reward,handler(self,self.openReward))
	self:addTouchEventListenerWithType(self.nodes.Panel_reward_effect,handler(self,self.openReward))
	self:addTouchEventListenerWithType(self.nodes.Button_hp,handler(self,self.addHp))
	self.nodes.Button_hp.type = 1
	self:addTouchEventListenerWithType(self.nodes.Button_kill,handler(self,self.addHp))
	self.nodes.Button_kill.type = 2
	self:addTouchEventListenerWithType(self.nodes.Button_fast_shop,handler(self,self.openStore))
	self:addTouchEventListenerWithType(self.nodes.Button_shop,handler(self,self.openShop))
	self:addTouchEventListenerWithType(self.nodes.Button_raiding,handler(self,self.raiding))
	self:addTouchEventListenerWithType(self.nodes.Button_att_add,handler(self,self.showAtt))
	self:addTouchEventListenerWithType(self.nodes.Panel_buff,handler(self,self.hideAtt))
	self:addTouchEventListenerWithType(self.nodes.Button_rank_show,handler(self,self.showRank))
	self:addTouchEventListenerWithType(self.nodes.Button_tips,handler(self,self.showRule))
	self.nodes.Text_aut:setString(g_getStrById(3862))
	self.CheckBox_aut = g_seekWidgetByName(self._root,"CheckBox_aut",handler(self,self.selectAuto))
	if g_player.fightpower >=  g_tab("TAB_GlobleValue",10342,"Value") then
		self.CheckBox_aut:show()
	else
		self.CheckBox_aut:hide()
	end
	self.select_auto_quest = GameUserDefault.getString(g_player.id .."auto_request","false") == "true"
	print("self.select_auto_quest",self.select_auto_quest,GameUserDefault.getString(g_player.id .."auto_request","false"))

	self.CheckBox_aut:setSelected(self.select_auto_quest)

	self.nodes.Text_activity_add:hide()
	self.mazeUpdate = true

	self.boss = {7,9,17,19,13}
	self.deadBossId = {}
-- dump(MazeCache.MazeData)
	local falseHero = true
	for i,v in ipairs(self.mazeData.herolist) do
		if v.id == self.mazeData.selecthero then
			falseHero = false
		end
	end
	if self.mazeData.selecthero == 0 or falseHero then
		local reader = maze_pb.MSG_MAZE_SELECEHERO_REQ()
		reader.id = self.mazeData.herolist[1].id
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECEHERO_REQ,reader)
	end
	-- dump(self.mazeData.herolist[1])

	self.AutoGet = {}

	self:hideAtt()
	self:drawMaze()
end

function UIMaze:selectAuto( ... )
	if self.CheckBox_aut:isSelected() then
		print("-----1-")
		-- self.CheckBox_aut:setSelected(true)
		GameUserDefault.setString(g_player.id .."auto_request","false")
		self.select_auto_quest = false
	else
		print("-----2-")
		-- self.CheckBox_aut:setSelected(false)
		GameUserDefault.setString(g_player.id .."auto_request","true")
		self.select_auto_quest = true
	end
end

function UIMaze:openReward( sender )
	if sender.can == 1 then
		if self.totalData.killnum >= self.rewardNum then
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_GETKILLREWARD_REQ)
		else
			g_openDlgWithName("UIMazeReward",nil,{index = self.totalData.rewardindex,killnum = self.totalData.killnum})
		end
	else
		g_openDlgWithName("UIMazeReward",nil,{index = self.totalData.rewardindex,killnum = self.totalData.killnum})
	end
end

function UIMaze:addHp(sender)
	if g_manager:find("UIMazeHp") then
		return
	end

	local over = true
	if sender.type == 1 then
		for i,v in ipairs(MazeCache.MazeData.herolist) do
			if v.value[2] > 0 then
				over = false
			end
		end
		if over then
			g_showTipsById(1466)
		else
			g_openDlgWithName("UIMazeHp",DlgManager._border,{type = sender.type})
		end
	else
		if #self.deadBossId >= 5 then
			g_showTipsById(1667)
		else
			g_openDlgWithName("UIMazeHp",DlgManager._border,{type = sender.type})
		end
	end
end

function UIMaze:openStore( ... )
	if self.totalData.summon <= 0 then
		g_showTipsById(1484)
		return
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_USESUMMON_REQ)
end

function UIMaze:openShop( ... )
	g_openDlgWithName("UIMazeShop")
end

function UIMaze:raiding( ... )
	print("=-=-=-=self.mazeData.autonum",self.raidingNum - self.mazeData.autonum)
	if self.raidingNum - self.mazeData.autonum <= 0 then
		g_showTipsById(1455)
		return
	end
	if #self.deadBossId >= 5 then
		g_showTipsById(1355)
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(3282),function ()
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_AUTOCHENALL_REQ)
	    end,nil,1)
	end
end

function UIMaze:showAtt( ... )
	local activityAvb = ActivityCache.getActAvailability(ActBase.ACTID1015, 1)
	if activityAvb then
		self.nodes.Panel_act_limit:show()
		self.nodes.ListView_buff:setContentSize(self.nodes.ListView_buff:getContentSize().width, 40)
		local Panel_buff_show = self.nodes.Panel_buff_show:clone()
		Panel_buff_show.data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1015, 1) 
		local item = Panel_buff_show
		local Image_42 = g_seekWidgetByName(item,"Image_42")
		local Text_buff_des = g_seekWidgetByName(item,"Text_buff_des")
		local value = item.data.parameters[2]
		local Percent = g_tab("TAB_Attribute",item.data.parameters[1],"Percent")
		if Percent == 2 then
			value = value / 100
		elseif Percent == 1 then
			value = value
		end
		g_loadTextureByCode(Image_42,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data.parameters[1],"Icon")..".png",self)
		Text_buff_des:setString(g_tab("TAB_Attribute",item.data.parameters[1],"s_Describe")..'+'..value..'%')
		self.nodes.ListView_buff_activity:pushBackCustomItem(Panel_buff_show)
	else
		self.nodes.Panel_act_limit:hide()
		self.nodes.ListView_buff:setContentSize(self.nodes.ListView_buff:getContentSize().width, 95)
	end
	self.nodes.ListView_buff:removeAllChildren()
	local buffData = {}
	for i,v in ipairs(self.mazeData.bufflist) do
		local add = true
		for a,b in ipairs(buffData) do
			if b.buffId == v then
				add = false
				b.value = b.value + g_tab("TAB_LabyrinthBuff",v,"u_Attribute")[2]
			end
		end
		if add then
		 	local data = {}
		 	data.buffId = v
		 	data.value = g_tab("TAB_LabyrinthBuff",v,"u_Attribute")[2]
		 	table.insert(buffData,data)
		end
	end
	if #buffData > 0 or activityAvb then
		self.nodes.Text_no_buff:hide()
		if #buffData > 0 then
			g_createListViewItem(self,self.nodes.ListView_buff,2,buffData,self.nodes.Panel_buff_show,handler(self,self.updateBuff))
		end
	else
		self.nodes.Text_no_buff:show()
	end
	self.nodes.Panel_buff:show()
end

function UIMaze:updateBuff(item)
	dump(item.data)
	local Image_42 = g_seekWidgetByName(item,"Image_42")
	local Text_buff_des = g_seekWidgetByName(item,"Text_buff_des")
	local value = item.data.value
	local u_Attribute = g_tab("TAB_LabyrinthBuff",item.data.buffId,"u_Attribute")
	local Percent = g_tab("TAB_Attribute",u_Attribute[1],"Percent")
	if Percent == 2 then
		value = item.data.value / 100
	elseif Percent == 1 then
		value = item.data.value
	end
	g_loadTextureByCode(Image_42,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",u_Attribute[1],"Icon")..".png",self)
	Text_buff_des:setString(g_tab("TAB_Attribute",u_Attribute[1],"s_Describe")..'+'..value..'%')
end

function UIMaze:hideAtt( ... )
	self.nodes.Panel_buff:hide()
end

function UIMaze:showRank( ... )
	local reader = ranking_pb.MSG_RANKING_INFO_REQ()
	reader.rank = 15
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
end

function UIMaze:showRule( ... )
	g_openDlgWithName("UIRule",nil,{20})
end

function UIMaze:update( ... )
	local time = string.format(g_getStrById(1348),g_getLeaveTimeH(self.mazeData.resettime-g_server_time + g_init_zone_time))
	-- self.nodes.Text_reset:setString(time)
	
	if self.time then
		self.time:setString(time)
	else
		self.time = g_createRichLabelByCopy(self.nodes.Text_reset,time,OUTLINE_FLAG)
	end
	-- print("-=-=-=-=-",self.mazeData.resettime,g_server_time)
	if self.mazeData.resettime-g_server_time == 0 and self.mazeUpdate then
		self.mazeUpdate = false
		self:delayFunc(function ()
			g_showTipsById(2121)
			self:close()
			g_openDlgWithName('UIIsland')
		end)
		-- NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
	end
end

function UIMaze:drawMaze()
	self.moudleData = {}
	dump(self.mazeData.mould)
	for i,v in ipairs(g_tabSrc("TAB_LabyrinthMould")) do
		if v.Mould == self.mazeData.mould then
			-- dump(v)
			table.insert(self.moudleData,v)
		end
	end
	for i=1,25 do
		self:createMapByInfo(i)
	end
	self:AutoAnimation()

	self.totalData = self.mazeData.InterfaceData
	-- self:stopAllActions()
	self.nodes.ListView_hero:removeAllChildren()
	for i,v in ipairs(self.mazeData.herolist) do
		local item = self.nodes.Panel_hero_show:clone()

		item.data = v
		item.index = i
		self:DrawMyHero(item)
		self.nodes.ListView_hero:pushBackCustomItem(item)
	end

	-- g_createListViewItemWidth(self,self.nodes.ListView_hero,1,self.mazeData.herolist,self.nodes.Panel_hero_show,handler(self,self.DrawMyHero))
	self:updateNum()
end

function UIMaze:changeHero()
	-- self:stopAllActions()
	for i,v in ipairs(self.nodes.ListView_hero:getItems()) do
		self:DrawMyHero(v)
	end
end

function UIMaze:DrawMyHero( item )
	local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
	local LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	-- print("------------",MazeCache.MazeData.selecthero,item.data.id,item.data.value[2])
	if item.data.id == MazeCache.MazeData.selecthero then
		if item.data.value[2] <= 0 then
			local reader = maze_pb.MSG_MAZE_SELECEHERO_REQ()
			local hero = {}
			for i,v in ipairs(self.mazeData.herolist) do
				if v.value[2] > 0 then
					table.insert(hero,v)
				end
			end
			if #hero > 0 then
				table.sort( hero, function ( a,b )
					return a.power > b.power
				end )
				reader.id = hero[1].id
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECEHERO_REQ,reader)
			end
		end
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

function UIMaze:selectHero( sender )
	if sender.hp <= 0 then
		g_showTipsById(1653)
		return
	end
	local reader = maze_pb.MSG_MAZE_SELECEHERO_REQ()
	reader.id = sender.id
	-- print(sender.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECEHERO_REQ,reader)
end

function UIMaze:updateNum( ... )
	self.nodes.Text_title:setString(string.format(g_getStrById(1347),self.mazeData.curlayer))
	self.nodes.Text_hp_num:setString(self.totalData.hppotion)
	self.nodes.Text_kill_num:setString(self.totalData.exorcism)
	self.nodes.Text_fast_shop_num:setString(self.totalData.summon)
	local index = self.totalData.rewardindex + 1
	print("------------------updateNum-----------------",self.totalData.rewardindex,self.totalData.killnum,#g_tabSrc("TAB_LabyrinthGoal"))

	self.nodes.Panel_reward_effect:removeAllChildren()
	self.nodes.Panel_reward_effect:hide()
	self.nodes.Button_reward:show()
	self:remReddot(self.nodes.Panel_reward_effect)
	self:remReddot(self.nodes.Button_raiding)

	if index > #g_tabSrc("TAB_LabyrinthGoal") then
		self.nodes.Button_reward.can = 0
		self.nodes.Text_reward_num:setString(g_getStrById(846))
		self.rewardNum = g_tab("TAB_LabyrinthGoal",self.totalData.rewardindex,"Number")
	else
		self.nodes.Button_reward.can = 1
		self.rewardNum = g_tab("TAB_LabyrinthGoal",index,"Number")

		if self.totalData.killnum >= self.rewardNum then
			self.nodes.Panel_reward_effect.can = 1
			self.nodes.Button_reward:hide()
			self.nodes.Panel_reward_effect:show()
			local eff2 = GameEffect.createEffect(self,4,97,nil,nil,false,true)
			eff2:addTo(self.nodes.Panel_reward_effect)
			eff2:setPosition(self.nodes.Panel_reward_effect:getContentSize().width/2,self.nodes.Panel_reward_effect:getContentSize().height/2)
			eff2.effect:setAnimation(0,"box_1",true)
			-- self:addReddot(self.__cname, self.nodes.Panel_reward_effect, -17, -17, MazeCache.awardBoxRot, 1)
			-- self:showReddot()
		else
			self.nodes.Button_reward:show()
			self.nodes.Text_reward_num:setString(string.format("(%s/%s)",self.totalData.killnum,self.rewardNum))
		end

	end
	if self.totalData.killnum > g_tab("TAB_LabyrinthGoal",#g_tab("TAB_LabyrinthGoal"),"Number") then
		self.totalData.killnum = g_tab("TAB_LabyrinthGoal",#g_tab("TAB_LabyrinthGoal"),"Number")
	end

	if g_player.fightpower >= g_tab("TAB_GlobleValue",10084,"Value") then
		self.nodes.Button_raiding:show()
		self.nodes.Text_raiding_num:show()
		self.raidingNum = g_tab("TAB_GlobleValue",10085,"Value")
		if self.raidingNum - self.mazeData.autonum <= 0 then
			self.nodes.Button_raiding:setBright(false)
		else
			self.nodes.Button_raiding:setBright(true)
		end
		if self.richtext then
			self.richtext:removeFromParent()
		end
		self:addReddot(self.__cname, self.nodes.Button_raiding, -17, -17, MazeCache.changeRot, 1)
		self:showReddot()
		self.richtext = g_createRichLabelByCopy(self.nodes.Text_raiding_num,string.format(g_getStrById(1349),self.raidingNum - self.mazeData.autonum,g_tab("TAB_GlobleValue",10085,"Value")))
	else
		-- self.nodes.Button_raiding:show()
		-- self.nodes.Text_raiding_num:show()
		-- self.raidingNum = g_tab("TAB_GlobleValue",10085,"Value")
		-- self.richtext = g_createRichLabelByCopy(self.nodes.Text_raiding_num,string.format(g_getStrById(1349),self.raidingNum - self.mazeData.autonum,g_tab("TAB_GlobleValue",10085,"Value")))
		self.nodes.Button_raiding:hide()
		self.nodes.Text_raiding_num:hide()
	end

end

function UIMaze:createMapByInfo( pos,needHide)
	local masPos = {7,9,17,19}
	local PanelEvent
	if not self.nodes['Panel_box_'..pos].PanelEvent then
		PanelEvent = self.nodes.Panel_pos:clone()
		self.nodes['Panel_box_'..pos]:addChild(PanelEvent)
		self.nodes['Panel_box_'..pos].PanelEvent = PanelEvent
	else
		PanelEvent = self.nodes['Panel_box_'..pos].PanelEvent
	end
	local Image_type = g_seekWidgetByName(PanelEvent,"Image_type")
	local Panel_monster_hp = g_seekWidgetByName(PanelEvent,"Panel_monster_hp")
	local LoadingBar_hp_monster = g_seekWidgetByName(PanelEvent,"LoadingBar_hp_monster")
	local Image_monster = g_seekWidgetByName(PanelEvent,"Image_monster")
	local Panel_hero = g_seekWidgetByName(PanelEvent,"Panel_hero")
	local Panel_respond = g_seekWidgetByName(PanelEvent,"Panel_respond",handler(self,self.touchMap))
	local Panel_effect = g_seekWidgetByName(PanelEvent,"Panel_effect")
	Panel_effect:removeAllChildren()
	Panel_hero:removeAllChildren()
	Panel_respond.pos = pos
	PanelEvent:setPosition(0,0)
	PanelEvent:show()
	local modules
	for k,m in ipairs(self.moudleData) do
		if m.Place == pos then
			modules = m
		end
	end

	local isopen = false
	-- dump(self.mazeData.openpos)
	for i,v in ipairs(self.mazeData.openpos) do
		if pos == v then
			for k,m in ipairs(self.moudleData) do
				if m.Place == pos then
					isopen = true
					break
				end
			end
			break
		end
	end

	-- dump(#g_tabSrc("TAB_LabyrinthMap"))

	if isopen then
		 -- #g_tabSrc("TAB_LabyrinthGoal")
		if pos == 13 and self.mazeData.curlayer ~= #g_tabSrc("TAB_LabyrinthMap") then
			Panel_respond.EventType = 888
			Panel_monster_hp:hide()
			-- Image_type:hide()
			PanelEvent:show()
			Panel_respond.opened = true
			local effect = GameEffect.createEffect(self,4,66, nil, nil, false, false)
		    effect:setPosition(cc.p(Panel_effect:getContentSize().width / 2,- Panel_effect:getContentSize().height/3))
		    effect:setAnimation(0,"animation",true)
		    effect:addTo(Panel_effect)
			effect:setScale(0.8)
		else
			if modules.EventType == 9 then
				Panel_monster_hp:hide()
				Panel_respond.EventType = modules.EventType
				local path = "icon/UIMaze/maze_event_%s.png"
				Image_type:show()
				g_loadTextureByCode(Image_type,string.format(path,modules.EventType),self)
			else
				PanelEvent:hide()
				-- dump(modules)
			end
			if self.nodes['Image_box_'..pos] then
				self.nodes['Image_box_'..pos]:hide()
			end
		end
		-- print("return",pos)
		if pos == 13 and self.mazeData.curlayer == #g_tabSrc("TAB_LabyrinthMap") and self.lastHero then
			g_openDlgWithName("UIChampionOver",DlgManager._border)
			self.lastHero = false
		end
		
		return
	end

	self.deadBossId = {}
	local deadNum = 0
	for i,v in ipairs(self.mazeData.openpos) do
		for k,m in ipairs(self.boss) do
			if v == m then
				deadNum = deadNum + 1
				table.insert(self.deadBossId,g_tab("TAB_LabyrinthMap",self.mazeData.curlayer,"u_Monster")[k])
			end
		end
	end

	for i,v in ipairs(self.boss) do
		if pos == v then
			if pos == 13 and deadNum < 4 then
				Panel_monster_hp:hide()
				Image_type:show()
				Panel_respond.opened = false
				g_loadTextureByCode(Image_type,"icon/UIMaze/maze_event_11.png",self)
			else
				Image_type:hide()
				Panel_respond.EventType = 11
				Panel_respond.bossId = i
				Panel_respond.bossData = g_tab("TAB_LabyrinthMap",self.mazeData.curlayer,"u_Monster")
				Panel_monster_hp:show()
				-- dump(self.mazeData.bosslist)
				LoadingBar_hp_monster:setPercent(self.mazeData.bosslist[i].curhp/100)
				local monsterMouldId = g_tab("TAB_Monster",g_tab("TAB_LabyrinthMap",self.mazeData.curlayer,"u_Monster")[i],"RoleShapesID")
				local effect = GameEffect.createEffect(self,0,monsterMouldId, nil, nil, false, true)
			    effect:setScale(0.3)
			    effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
			    effect:setAnimation(0,"holdon",true)
			    effect:addTo(Panel_hero)
				if pos == 17 then
					Image_monster:loadTexture("monster_1.png",1)
				elseif pos == 7 then
					Image_monster:loadTexture("monster_2.png",1)
				elseif pos == 9 then
					Image_monster:loadTexture("monster_3.png",1)
				elseif pos == 19 then
					Image_monster:loadTexture("monster_4.png",1)
				elseif pos == 13 then
					Image_monster:loadTexture("monster_5.png",1)			
				end
			end
		end
	end
	for i,v in ipairs(g_tabSrc("TAB_LabyrinthMonster")) do
		if v.Place == pos then
			local deadBoss = {}
			for k,m in ipairs(v.u_Monster) do
				-- print("++++",m)
				for a,b in ipairs(self.mazeData.openpos) do
					if b == self.boss[m] then
						table.insert(deadBoss,b)
					end
				end
			end
			-- print("====",#deadBoss,#v.u_Monster)
			if #deadBoss == #v.u_Monster then
					-- print("++++bbboss",pos,self.mazeData.mould)
					-- dump(self.moudleData)
				self.nodes['Image_box_'..pos]:hide()
				for k,m in ipairs(self.moudleData) do
					local path = "icon/UIMaze/maze_event_%s.png"
					if m.Place == pos then
						Panel_monster_hp:hide()
						if needHide and m.Auto == 1 then
							if m.EventType ~= 9 and m.EventType ~= 1 and m.EventType ~= 10 then
								PanelEvent:hide()
							end
							-- dump(modules)
							if m.EventType ~= 1 and m.EventType ~= 10 then
								local reader = maze_pb.MSG_MAZE_AUTOSELECTPOS_REQ()
								-- print("==================================auto",m.Mould,pos)
								reader.openpos:append(pos)
								Panel_respond.parm = m.EventParam
								NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_AUTOSELECTPOS_REQ,reader)
							end
							local name = "物品名字"
							local str
							if m.EventType == 4 then -- buff
								local value = g_tab("TAB_LabyrinthBuff",m.EventParam,"u_Attribute")[2]
								local Percent = g_tab("TAB_Attribute",g_tab("TAB_LabyrinthBuff",m.EventParam,"u_Attribute")[1],"Percent")
								if Percent == 2 then
									value = g_tab("TAB_LabyrinthBuff",m.EventParam,"u_Attribute")[2] / 100
								elseif Percent == 1 then
									value = g_tab("TAB_LabyrinthBuff",m.EventParam,"u_Attribute")[2]
								end
								name = string.format(g_tab("TAB_LabyrinthBuff",m.EventParam,"s_AttrDes"),value..'%')
								str = string.format(g_getStrById(1645),name)
								print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-buff",str)
								g_openDlgWithName("UITipsList"):addMsg(str)
							elseif m.EventType == 3 then --金币/材料

							elseif m.EventType == 9 then --商店
						    elseif m.EventType == 10 then 
                                if self.select_auto_quest and g_player.gold >= 50000 then
                                   local valNum = 1
                                   if g_player.diamond >= 200 then
                                       valNum = 4
                                   elseif g_player.diamond >= 50 then  
                                       valNum = 3
                                   elseif g_player.gold >= 200000 then 
                                       valNum = 2
                                   else
                                   end
								      local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
									  reader.openpos = pos
									  reader.val = valNum
									  NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
								end
							elseif m.EventType == 1 then
								if self.select_auto_quest then
									local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
									reader.openpos = pos
									reader.val = 1
									NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
								end
							else
								if m.EventType == 5 then --回复药
									name = g_getStrById(1651)
								elseif m.EventType == 6 then --毒药
									name = g_getStrById(1652)
								elseif m.EventType == 7 then --召唤商人
									name = g_getStrById(1748)
								end
								str = string.format(g_getStrById(1648),name)
								if name ~= "物品名字" then
									print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-祝福",str)
									g_openDlgWithName("UITipsList"):addMsg(str)
								end
							end
							-- print("-=-=-=-=str",str,m.EventType,m.EventParam)
							
						else
							PanelEvent:show()
							Panel_respond.EventType = m.EventType
							Panel_respond.parm = m.EventParam
							if m.EventType ~= 0 then
								Image_type:show()
								g_loadTextureByCode(Image_type,string.format(path,m.EventType),self)
							else
								Image_type:hide()
							end

							Panel_effect:removeAllChildren()
							if m.Effect > 0 then
								-- print("-=-=-=-=-=-=-=-=-",m.Effect,pos)
								local effect = GameEffect.createEffect(self,4,m.Effect, nil, nil, false, false)
							    effect:setPosition(cc.p(Panel_effect:getContentSize().width / 2,0))
							    effect:setAnimation(0,"animation",true)
							    effect:addTo(Panel_effect)
							end
							if m.Auto == 1 then
								local data = {}
								data.pos = pos
								-- data.parm = m.EventParam
								table.insert(self.AutoGet,data)
							end
						end
					end
				end
			else
				-- dump(modules)
				PanelEvent:hide()
				self:addTouchEventListenerWithType(self.nodes['Image_box_'..pos],handler(self,self.floor))
				self.nodes['Image_box_'..pos]:show()
			end
		end
	end


	
end

function UIMaze:floor( ... )
	g_showTipsById(1467)
end

function UIMaze:AutoAnimation( ... )
	if #self.AutoGet > 0 then
		-- dump(self.AutoGet)
		self:delayFunc(function ( ... )
			for i,v in ipairs(self.AutoGet) do
				self:createMapByInfo(v.pos,true)
			end
			self.AutoGet = {}
		end,1.5)
	end
end

function UIMaze:touchMap( sender )
	-- print("type++++++++++++++++++",sender.EventType)
	if sender.EventType == 1 then
		if self.select_auto_quest then
			local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
			reader.openpos = sender.pos
			reader.val = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
		else
			g_openDlgWithName("UIMazeEvent",nil,{pos = sender.pos,parm = sender.parm})
		end
		
	elseif sender.EventType == 2 then
		g_openDlgWithName("UIMazeOpenBox",nil,{pos = sender.pos,parm = sender.parm})
	elseif sender.EventType == 8 then --钥匙
		local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
		reader.openpos = sender.pos
		reader.val = sender.parm
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
		g_openDlgWithName("UITipsList"):addMsg(g_getStrById(1650))
	elseif sender.EventType == 9 then --商店
		-- self.EventType = 9
		g_openDlgWithName("UIMazeRiddles",nil,{pos = sender.pos,parm = sender.parm})
		-- local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
		-- reader.openpos = sender.pos
		-- reader.val = sender.parm
		-- NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
	elseif sender.EventType == 10 then --占卜
	    if self.select_auto_quest then 

	    else 
		   g_openDlgWithName("UIMazeDivine",nil,{pos = sender.pos})
           
	    end
	elseif sender.EventType == 11 then
		self.EventType = 11
		self.NowFightBoss = sender.bossId
		local over = true
		for i,v in ipairs(MazeCache.MazeData.herolist) do
			if v.value[2] > 0 then
				over = false
			end
		end
		if over then
			g_showTipsById(1466)
		else
			self.lastHero = true
			g_openDlgWithName("UIMazeFight",nil,{bossId = sender.bossId,bossData = sender.bossData,myhero = self.mazeData.herolist,pos = sender.pos,otherdata = {isMaze = self._args.maze}})
		end
	elseif sender.EventType == 888 then
		if sender.opened then
			g_openDlgWithName("UISureAgain"):setData(g_getStrById(1350),function ()
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_NEXTLAYER_REQ)
		    end,nil)
		end
	end
end

function UIMaze:onMessage(msgId,reader)
	-- print("_+_+_+_+_+_+_+_+_+",msgId)
	if msgId == msg_pb.MSGID_MAZE_AUTOSELECTPOS_RESP then
		if reader.returncode == 0 then
			self.totalData.hppotion = reader.info.hppotion
			self.totalData.exorcism = reader.info.exorcism
			self.totalData.summon = reader.info.summon
			self.totalData.killnum = reader.info.killnum
			self.totalData.rewardindex = reader.info.rewardindex
			self.totalData.keynum = reader.info.keynum
			self.totalData.usehppotion = reader.info.usehppotion
			self.totalData.useexorcism = reader.info.useexorcism
			self.mazeData.openpos = reader.openpos
			self.mazeData.bufflist = reader.bufflist
			print("-=-=-=-=-=-=-=-+++++++++++++++++++++++++++++buff",#reader.bufflist)
			-- printLog(reader.award)
			if #reader.award > 0 then
				for i,v in ipairs(reader.award) do
					local goods = g_tab("TAB_Item",v.configid)
					local str
					if v.configid == 8001 then
						str = string.format(g_getStrById(1647),v.count)
					else
						str = string.format(g_getStrById(1646),goods.s_Name,v.count)
					end
					print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-材料",str)
					g_openDlgWithName("UITipsList"):addMsg(str,nil,0)
				end
			end
			self:updateNum()
		end
	elseif msgId == msg_pb.MSGID_MAZE_USESUMMON_RESP then
		if reader.returncode == 0 then
			g_showTipsById(1464)
			self.totalData.summon = self.totalData.summon - 1
			self:updateNum()
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
			g_openDlgWithName("UIMazeStore",nil,{goods = reader.shoplist})
		end
	elseif msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP then
		if reader.returncode == 0 then
			if #reader.award > 0 then
				-- if g_manager:find('UIMazeEvent') then
					for i,v in ipairs(reader.award) do
						local goods = g_tab("TAB_Item",v.configid)
						local str
						if v.configid == 8001 then
							str = string.format(g_getStrById(1647),v.count)
						else
							str = string.format(g_getStrById(1646),goods.s_Name,v.count)
						end
						print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-材料",str)
						g_openDlgWithName("UITipsList"):addMsg(str,nil,0)
					end
				-- else
				-- 	self:delayFunc(function ()
				-- 		g_award(reader)
				-- 	end, 0.8)
				-- end
			end
			--dump(self.EventType)
			if self.EventType == 11 and GameUserDefault.getString('MazeJump'..g_player.id) ~= "true" then
				self.EventType = 0
	        else
				NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
			end
		end
	elseif msgId == msg_pb.MSGID_MAZE_NEXTLAYER_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			g_openDlgWithName("UIMazeGet",nil,{reward = reader.list})
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		end
	elseif msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		if reader.returncode == 0 then
			self:drawMaze()
		end
	elseif msgId == msg_pb.MSGID_MAZE_SELECEHERO_RESP then
		if reader.returncode == 0 then
			-- printLog(reader)
			MazeCache.MazeData.selecthero = reader.id
			self:changeHero()
		end
	elseif msgId == msg_pb.MSGID_MAZE_GETKILLREWARD_RESP then
		if reader.returncode == 0 then
			g_openDlgWithName("UIReward",nil,reader.award)
			self.totalData.hppotion = reader.data.hppotion
			self.totalData.exorcism = reader.data.exorcism
			self.totalData.summon = reader.data.summon
			self.totalData.killnum = reader.data.killnum
			self.totalData.rewardindex = reader.data.rewardindex
			self:updateNum()
		end
	elseif msgId == msg_pb.MSGID_RANKING_INFO_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			if #reader.ranker > 0 then
				g_openDlgWithName('UIMazeRank', nil, {loglist = reader.ranker})
			else
				g_openDlgWithName('UIMazeRank', nil, {loglist = nil})
			end
		end
	elseif msgId == msg_pb.MSGID_MAZE_USEEXORCISM_RESP or msgId == msg_pb.MSGID_MAZE_AUTOCHENALL_RESP or msgId == msg_pb.MSGID_MAZE_USEHPPOTION_RESP or msgId == msg_pb.MSGID_MAZE_USEHPPOTION_RESP
	or msgId == msg_pb.MSGID_MAZE_BUYSHOP_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		end
	end
end

return UIMaze