local UIHeroRaceFight = class("UIHeroRaceFight",UIBase)

function UIHeroRaceFight:onInit()
	self.csbPath = "res/ccs/UIHeroRaceFight.csb"
	self:createNode()
	self.data = self._args[1]
	self.teamid = self.data.teamid
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.beginFight))
	self.Button_arra = g_seekWidgetByName(self._root,"Button_array",handler(self,self.openLine))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Image_hook = g_seekWidgetByName(self._root,"Image_hook")
	self.Image_skip = g_seekWidgetByName(self._root,"Image_skip",handler(self,self.skipFight))
	self.skipF = GameUserDefault.getString("team_fight_skip_open") == "open"
	self.Button_replace_1 = g_seekWidgetByName(self._root,"Button_replace_1",handler(self,self.changeLine))
	self.Button_replace_1.index = 2
	self.Button_replace_2 = g_seekWidgetByName(self._root,"Button_replace_2",handler(self,self.changeLine))
	self.Button_replace_2.index = 3
	self.Image_hook:setVisible(self.skipF)
	self:draw()
end

function UIHeroRaceFight:changeLine(sender)
	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		g_showTipsById(2317)
		return
	end

	if sender.index == 2 then
		local playerid = self.playerIds[2]
		self.playerIds[2] = self.playerIds[1]
		self.playerIds[1] = playerid
	elseif sender.index == 3 then
		local playerid = self.playerIds[3]
		self.playerIds[3] = self.playerIds[2]
		self.playerIds[2] = playerid
	end

	local reader = team_pb.MSG_TEAM_SAVE_LINE_REQ()
	for i,v in ipairs(self.playerIds) do
		reader.playerid:append(v)
	end
	reader.hidden = self.hiddenplayerid
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_SAVE_LINE_REQ,reader)
end

function UIHeroRaceFight:skipFight( ... )
	self.skipF = not self.skipF
	self.Image_hook:setVisible(self.skipF)
	if self.skipF then
		GameUserDefault.setString("team_fight_skip_open","open")
	else
		GameUserDefault.setString("team_fight_skip_open","close")
	end
end

function UIHeroRaceFight:draw( ... )
	self:drawMy()
	self:drawOther()
	
end

function UIHeroRaceFight:getHero(heros,id)
	for i,v in ipairs(heros) do
		if v.id == id then
			return v
		end
	end
end

function UIHeroRaceFight:drawMy( ... )
	self.Text_enemy_team = g_seekWidgetByName(self._root,"Text_enemy_team")	
	self.Text_enemy_team:setString(self.data.teamname)

	self.Panel_enemy = g_seekWidgetByName(self._root,"Panel_enemy")
	local Text_integral_num = g_seekWidgetByName(self.Panel_enemy,"Text_integral_num")
	local Text_power = g_seekWidgetByName(self.Panel_enemy,"Text_power")
	Text_integral_num:setString(self.data.score)
	local p = 0
	
	for i,v in ipairs(self.data.teamlist) do
		p = p + v.actor.power
		local Panel_player = g_seekWidgetByName(self.Panel_enemy,"Panel_player_"..i)
		local Text_name = g_seekWidgetByName(Panel_player,"Text_name")
		local Text_power = g_seekWidgetByName(Panel_player,"Text_power")
		local ListView_list = g_seekWidgetByName(Panel_player,"ListView_list")
		ListView_list:removeAllChildren()
		Text_name:setString(v.actor.name)
		Text_power:setString(v.actor.power)
		
		if v.actor.hidden == v.actor.playerid then
			for i=1,5 do
				local Panel_hero = self.Panel_hero:clone()
				local Image_question = g_seekWidgetByName(Panel_hero,"Image_question")
				ListView_list:pushBackCustomItem(Panel_hero)
			end
			Text_power:setString('????')
		else
			for k,m in ipairs(v.lineup.heroid) do
				if m ~= 0 then
					local Panel_hero = self.Panel_hero:clone()
					local hero = self:getHero(v.hero,m)
					-- self:skin(hero)
					local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
				  	Panel_hero:addChild(nitem)
			        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
			            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = v.item,totem = v.totem})
			        end)
					ListView_list:pushBackCustomItem(Panel_hero)
				end
			end
			if v.reliefer and v.reliefer.configid > 0 then
				local Panel_hero = self.Panel_hero:clone()
				local hero = v.reliefer
				-- self:skin(hero)
				local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero, reliefer = true})
			  	Panel_hero:addChild(nitem)
		        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
		            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = v.item,totem = v.totem})
		        end)
				ListView_list:pushBackCustomItem(Panel_hero)
			end
		end

		local Image_enemy_head = g_seekWidgetByName(self._root,"Image_enemy_head_"..i)
		g_setPlayerIcon(self,Image_enemy_head,v.actor.headid,v.actor.frameid,nil,v.actor.lv)

	end
	Text_power:setString(p)
end

function UIHeroRaceFight:getMember(id)
	for i,v in ipairs(TeamCache.myTeamInfo.member) do
		if v.actor.playerid == id then
			return v
		end
	end
end

function UIHeroRaceFight:skin(hero)
	local baseInfo = LocalData.getHeroBaseInfo(hero.configid, g_tab("TAB_Hero",hero.configid,'InitialStar'))
	if g_tab('TAB_Skin', baseInfo.RoleShapesID, 's_ModelId') then
		hero.skinid = baseInfo.RoleShapesID
	end

end

function UIHeroRaceFight:drawOther( ... )
	self.playerIds = {} 
	self.Text_my_team = g_seekWidgetByName(self._root,"Text_my_team")	
	self.Text_my_team:setString(TeamCache.myTeamInfo.name)

	self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team")
	local Text_integral_num = g_seekWidgetByName(self.Panel_my_team,"Text_integral_num")
	local Text_power = g_seekWidgetByName(self.Panel_my_team,"Text_power")

	Text_integral_num:setString(TeamCache.myTeamInfo.score)
	self.hiddenplayerid = 0
	local p = 0
	for i,v in ipairs(TeamCache.myTeamInfo.line.playerid) do
		local member = self:getMember(v)
		p = p + member.actor.power
		local Panel_player = g_seekWidgetByName(self.Panel_my_team,"Panel_player_"..i)
		local Text_name = g_seekWidgetByName(Panel_player,"Text_name")
		local Text_power = g_seekWidgetByName(Panel_player,"Text_power")
		local ListView_list = g_seekWidgetByName(Panel_player,"ListView_list")
		ListView_list:removeAllChildren()
		Text_name:setString(member.actor.name)
		Text_power:setString(member.actor.power)
		table.insert(self.playerIds,v)

		-- local member = TeamCache.myTeamInfo.member[i]

		if TeamCache.myTeamInfo.line.hideid == member.actor.playerid then
			self.hiddenplayerid = member.actor.playerid
		-- 	for i=1,5 do
		-- 		local Panel_hero = self.Panel_hero:clone()
		-- 		local Image_question = g_seekWidgetByName(Panel_hero,"Image_question")
		-- 		ListView_list:pushBackCustomItem(Panel_hero)
		-- 	end
		end
			for k,m in ipairs(member.lineup.heroid) do
				if m ~= 0 then
					local Panel_hero = self.Panel_hero:clone()
					local hero = self:getHero(member.hero,m)
					-- self:skin(hero)
					local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
				  	Panel_hero:addChild(nitem)
			        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
			            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = member.item,totem = member.totem})
			        end)
					ListView_list:pushBackCustomItem(Panel_hero)
				end
			end
			if member.reliefer and member.reliefer.configid > 0 then
				local Panel_hero = self.Panel_hero:clone()
				local hero = member.reliefer
				-- self:skin(hero)
				local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero,reliefer = true})
			  	Panel_hero:addChild(nitem)
		        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
		            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = member.item,totem = member.totem})
		        end)
				ListView_list:pushBackCustomItem(Panel_hero)
			end
		-- end

		local Image_my_head = g_seekWidgetByName(self._root,"Image_my_head_"..i)
		g_setPlayerIcon(self,Image_my_head,member.actor.headid,member.actor.frameid,nil,member.actor.lv)
	end
	Text_power:setString(p)
end

function UIHeroRaceFight:openLine( ... )
	g_openDlgWithNameMore("UILine",nil,{_type = 0,line_type = 15,uifrom = 'UIHeroRaceMain'})
end

function UIHeroRaceFight:beginFight()
-- 	message MSG_TEAM_CHALLENGE_REQ 
-- {
-- 	repeated uint32 playerid = 1;
-- 	optional uint32 hidden   = 2;
-- 	optional uint32 teamid   = 3;
-- }
	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
	else
		g_showTipsById(2317)
		return
	end
	
	if not self.isfighting  then
		local reader = team_pb.MSG_TEAM_CHALLENGE_REQ()
		for i,v in ipairs(self.playerIds) do
			reader.playerid:append(v)
		end
		dump(self.playerIds)
		reader.teamid = self.teamid
		reader.hidden = self.hiddenplayerid
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CHALLENGE_REQ,reader)
	end
	self.isfighting = true
end

function UIHeroRaceFight:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_CHALLENGE_RESP then
		self.isfighting = nil
		if reader.returncode == 0 then
			local result = reader.fightlog[#reader.fightlog].result
			print("result",result)
			if result == 0 then -- 输
			else 
				local reader = team_pb.MSG_TEAM_MATCHING_REQ()
				reader.refresh = 1
				NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_MATCHING_REQ,reader)
			end
			if self.skipF then
				-- UIHeroRaceEnd
				g_closeDlgWithName("UIHeroRaceArray")
				g_closeDlgWithName("UIHeroRaceChoose")
				g_closeDlgWithName("UIHeroRaceFight")
				g_openDlgWithName("UIHeroRaceEnd",nil,{fightlog = reader.fightlog})
			else
				g_team_fightlog = reader.fightlog

				local battleDatas = {}
				for i,v in ipairs(reader.data) do
					table.insert(battleDatas,UILine:getBattleData({data = v}))
				end
				local battleData = battleDatas[1]
				local datalist = battleDatas
				local dataIndex = 1
	            FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_4002,g_getStrById(2418), battleData.atk.name, battleData.def.name, {}, {},datalist,dataIndex)
	    		FightCache.setBattleData(battleData,1,1,datalist,dataIndex)
				g_openDlgWithNameMore("UILine",DlgManager._ui,{
					_type = GameConst.FIGHT_TYPE_7001, 
					line_type = 15,
					rightname = battleData.def.name,
					datalist = datalist,
					dataIndex = dataIndex
				})
				g_closeDlgWithName("UIHeroRaceChoose")
				self:close()
			end
		end
	elseif msgId == msg_pb.MSGID_TEAM_SAVE_LINE_RESP then
		self:drawOther()
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_RESP then
		self:drawOther()
	end

end

--格式化战斗数据 --剥离
function UIHeroRaceFight:getBattleData(reader) 
	local battleData = {}
	battleData.sceneid 	= reader.data.sceneid 	
	battleData.maxround 	= reader.data.maxround 
	battleData.goundid 	= reader.data.goundid 	
	battleData.fighttype = g_tab("TAB_FightGround", reader.data.goundid, 'FightType')
	battleData.round 		= {}
	battleData.atk 		= {}--reader.atk 		
	battleData.def 		= {}--reader.def 		
	battleData.notes 		= {}
	battleData.returncode  = reader.data.returncode

	battleData.atk.id      = reader.data.atk.id
	battleData.atk.etype      = reader.data.atk.etype
	battleData.atk.name      = reader.data.atk.name
	battleData.atk.formationid      = reader.data.atk.formationid
	battleData.atk.warrior = {}


	for k,m in ipairs(reader.data.atk.warrior) do
		local warrior = {}
		warrior.id = m.id
		warrior.wtype = m.wtype
		warrior.configid = m.configid
		warrior.position = m.position
		warrior.level = m.level
		warrior.curr_hp = m.curr_hp
		warrior.max_hp = m.max_hp
		warrior.cooldown = m.cooldown
		warrior.star = m.star
		warrior.reinforcement = m.reinforcement
		warrior.battlepower = m.battlepower
		warrior.skinid = m.skinid
		warrior.skill = {}
		warrior.buffer = {}

		for j,n in ipairs(m.skill) do
			table.insert(warrior.skill,n)
		end

		for j,n in ipairs(m.buffer) do
			local buffer = {}
			buffer.configid = n.configid
			buffer.layers = n.layers
			buffer.id = n.id
			table.insert(warrior.buffer,buffer)
		end
		print('[atk]', 'id:'..m.id, 'wtype:'..m.wtype, 'configid:'..m.configid, 'skinid:'..m.skinid, 'star:'..m.star, 'position:'..m.position, 'reinforcement:'..m.reinforcement, 'curr_hp:'..m.curr_hp, 'max_hp:'..m.max_hp)
		table.insert(battleData.atk.warrior,warrior)
	end


	battleData.def.id      = reader.data.def.id
	battleData.def.etype      = reader.data.def.etype
	battleData.def.name      = reader.data.def.name
	battleData.def.formationid      = reader.data.def.formationid
	battleData.def.warrior = {}


	for k,m in ipairs(reader.data.def.warrior) do
		local warrior = {}
		warrior.id = m.id
		warrior.wtype = m.wtype
		warrior.configid = m.configid
		warrior.position = m.position
		warrior.level = m.level
		warrior.curr_hp = m.curr_hp
		warrior.max_hp = m.max_hp
		warrior.cooldown = m.cooldown
		warrior.star = m.star
		warrior.reinforcement = m.reinforcement
		warrior.battlepower = m.battlepower
		warrior.skinid = m.skinid
		warrior.skill = {}
		warrior.buffer = {}

		for j,n in ipairs(m.skill) do
			table.insert(warrior.skill,n)
		end

		for j,n in ipairs(m.buffer) do
			local buffer = {}
			buffer.configid = n.configid
			buffer.layers = n.layers
			buffer.id = n.id
			table.insert(warrior.buffer,buffer)
		end
		print('[def]', 'id:'..m.id, 'wtype:'..m.wtype, 'configid:'..m.configid, 'skinid:'..m.skinid, 'star:'..m.star, 'position:'..m.position, 'reinforcement:'..m.reinforcement, 'curr_hp:'..m.curr_hp, 'max_hp:'..m.max_hp)
		table.insert(battleData.def.warrior,warrior)
	end


	for i,v in ipairs(reader.data.round) do
		local round = {}
		round.round = v.round
		round.warrior ={}
		round.action = {}
		for k,m in ipairs(v.warrior) do
			local warrior = {}
			warrior.id = m.id
			warrior.wtype = m.wtype
			warrior.configid = m.configid
			warrior.position = m.position
			warrior.level = m.level
			warrior.curr_hp = m.curr_hp
			warrior.max_hp = m.max_hp
			warrior.cooldown = m.cooldown
			warrior.star = m.star
			warrior.battlepower = m.battlepower
			warrior.reinforcement = m.reinforcement
			warrior.skinid = m.skinid
			warrior.skill = {}
			warrior.buffer = {}
			for j,n in ipairs(m.skill) do
				table.insert(warrior.skill,n)
			end
			for j,n in ipairs(m.buffer) do
				local buffer = {}
				buffer.configid = n.configid
				buffer.layers = n.layers
				buffer.id = n.id
				table.insert(warrior.buffer,buffer)
			end
			local bstr = ''
			if #m.buffer > 0 then
				for o,p in ipairs(m.buffer) do
					bstr = bstr..p.configid..'`'..p.layers..'|'
				end
			end	
			print('[warrior]', 'id:'..m.id, 'round:'..v.round, 'wtype:'..m.wtype, 'position:'..m.position, 'curr_hp:'..m.curr_hp, '#buff:'..#m.buffer..' '..bstr)
			table.insert(round.warrior,warrior)
		end
		for k,m in ipairs(v.action) do
			local action = {}
			action.atype 		= m.atype 		
			action.configid 	= m.configid 	
			action.fireindex	= m.fireindex	
			action.skillid		= m.skillid		
			action.byeffectid	= m.byeffectid	
			action.costerid 	= m.costerid 	
			action.position 	= m.position 	
			action.target 		= {}
			local bstr = ''
			for j,n in ipairs(m.target) do
				local target = {}
				target.id = n.id
				target.position = n.position
				target.off_hp = n.off_hp
				target.max_hp = n.max_hp
				target.flag = {}
				target.buffer = {}
				for o,p in ipairs(n.flag) do
					local flag = {}
					flag.flag = p.flag
					flag.value = p.value
					table.insert(target.flag,flag)
				end
				for o,p in ipairs(n.buffer) do
					local buffer = {}
					buffer.configid = p.configid
					buffer.layers = p.layers
					buffer.id = p.id
					table.insert(target.buffer,buffer)
				end
				if #n.buffer > 0 then
					bstr = bstr..' [T]'..n.position..' off_hp:'..n.off_hp..'#'
				else
					bstr = bstr..' [T]'..n.position..' off_hp:'..n.off_hp..''
				end
				if #n.buffer > 0 then
					for o,p in ipairs(n.buffer) do
						if o == #n.buffer then
							bstr = bstr..p.configid
						else
							-- bstr = bstr..p.configid..'|'
							bstr = bstr..p.configid..'`'..p.layers..'|'
						end
					end
				end	
				table.insert(action.target,target)
			end	
			print('[action]', 'id:'..m.costerid, 'round:'..v.round, 'configid:'..m.configid, 'fireindex:'..m.fireindex, 'atype:'..m.atype, 'P[A]:'..m.position, 'by:'..m.byeffectid, bstr)
			table.insert(round.action,action)
		end
		table.insert(battleData.round,round)
	end
	for i,v in ipairs(reader.data.notes) do
		local notes = {}
		notes.id		= v.id		
		notes.configid	= v.configid	
		notes.hurt		= v.hurt		
		notes.cure		= v.cure		
		notes.star		= v.star		
		notes.advancelv	= v.advancelv
		notes.position	= v.position	
		notes.lv		= v.lv	
		notes.wtype		= v.wtype	
		notes.skinid	= v.skinid	
		table.insert(battleData.notes,notes)
	end
	print('战斗场景goundid:', battleData.goundid)
	print('战斗场景sceneid:', battleData.sceneid)
	print('reader.data.atk.name:', reader.data.atk.name)
	print('reader.data.def.name:', reader.data.def.name)
	return battleData
end

return UIHeroRaceFight