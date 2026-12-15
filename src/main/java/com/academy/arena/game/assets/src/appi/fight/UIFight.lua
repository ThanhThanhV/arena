local UIFight = class("UIFight",UIBase)

function UIFight:onInit()
	self.csbPath = "res/ccs/UIFight.csb"
	self:createNode()
	self.Button_buff = g_seekWidgetByName(self._root,"Button_buff",handler(self,self.showBuff))
	self.Image_myline = g_seekWidgetByName(self._root,"Image_myline",handler(self,self.openFormationDes))
	self.Image_foeline = g_seekWidgetByName(self._root,"Image_foeline",handler(self,self.openFormationOhterDes))
	self.combat = g_openDlgWithName("UICombat",DlgManager._border, {_type = self._args.battleData.goundid} )
	self.bigmove = g_openDlgWithName("UIBigMove",DlgManager._border):hide()
	if self._args.battleData.goundid == GameConst.FIGHT_TYPE_12000 then
		local level = self._args.otherdata.level
		local stage = self._args.otherdata.stage
		self.threestar = g_openDlgWithName("UIThreeStar",DlgManager._border, {level = level, stage = stage}):hide()
	end
	self.Image_map = g_seekWidgetByName(self._root,"Image_map")
	self.Text_round_num = g_seekWidgetByName(self._root,"Text_round_num")
	if g_tab('TAB_FightGround', self._args.battleData.goundid, 'Ground') then
		g_loadTextureByCode(self.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', self._args.battleData.goundid, 'Ground')..'.png',self)
	else
		print('战斗配置id不存在 goundid = ', self._args.battleData.goundid)
	end
	g_fight_effect_play = g_fight_effect_play or {}

	for i=1,18 do
		if self.nodes['Image_hero_line_'..i] then
			self.nodes['Image_hero_line_'..i]:hide()
		end
	end

	self.battleData = UILine:getBattleData({data = self._args.battleData})

	-- self.battleData = self._args.battleData
	self.playSpeedScale = {1,1.2,1.5}
	self.playSpeed = 1
	if GameUserDefault.getString(g_player.id.."fight_speed") == "" then
		self.playSpeed = 1
	else
		self.playSpeed = tonumber(GameUserDefault.getString(g_player.id.."fight_speed")) 
	end
	-- dump(self.battleData)
	self.roundIndex = 1
	self.Text_round_num:setString(self.roundIndex.."/"..g_tab('TAB_FightGround', self._args.battleData.goundid, 'Round'))
	self.fireindex = 1
	self.actionindex = 1
	self.rolereadyState = 0
	self:initHeros()
	self:updateFormationActive()
	-- self:fightBegin()
	AudioUtils.playMusic('fight')
end

function UIFight:onEnter( ... )
	
end

function UIFight:onExit( )
	if g_manager:find("UIChat") then
		g_manager:find("UIChat"):show()
	end
	if g_manager:find("UIVideoShareTips") then
		g_manager:find("UIVideoShareTips"):show()
	end
	if	g_manager:find("UIHook") then
		AudioUtils.playMusic('afk')
	else
		AudioUtils.playMusic('pick')
	end
end

function UIFight:createSharkActions(data,flipx)
	local subx = data.NumX
	local suby = data.NumY
	local Loop = data.NumLoop
	local subtime = data.NumSpeed
	local sharks = {}
	local flips = flipx
	-- if _attackType == 2 then
	-- 	flips = -1 
	-- end
	subx = subx * flips

	for n=1,Loop do
		for i,v in ipairs(data.u_ShakeMode) do
			local time = v[1]
			local x = v[2]
			local y = v[3]
			x = flips*x
			time = time - subtime*(n-1)
			if x > 0 then
				x = x - subx*(n - 1)
			else
				x = x + subx*(n - 1)
			end
			
			if y > 0 then
				y = y - suby*(n - 1)
			else
				y = y + suby*(n - 1)
			end
			local sk = cc.MoveBy:create(time/1000,cc.p(x,y))
			table.insert(sharks,sk)
		end
	end
	local seq = cc.Sequence:create(sharks)
	return seq
end

function UIFight:sharkFight(data,_attackType)
	self._root:stopAllActions()
	local an = self._root:getAnchorPoint()
	self._root:setPosition(an.x*self._root:getContentSize().width,an.y*self._root:getContentSize().height)
	self._root:runAction(self:createSharkActions(data,_attackType))
end

function UIFight:initHeros( ... )
	self.Panel_enemy_fronts = {
		g_seekWidgetByName(self._root,"Panel_enemy_front_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_front_2"),
	}
	self.Panel_enemy_centers = {
		g_seekWidgetByName(self._root,"Panel_enemy_center_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_center_2")
	}
	self.Panel_center = g_seekWidgetByName(self._root,"Panel_center")
	self.Button_fight_close = g_seekWidgetByName(self._root,"Button_fight_close",handler(self,self.closeUI))
	self.Button_ff = g_seekWidgetByName(self._root,"Button_ff",handler(self,self.ffHandler))
	if self.playSpeed == 1 then
		self.nodes.Text_ff:setString(g_getStrById(764))
	else
		self.nodes.Text_ff:setString(g_getStrById(1790))
	end
	self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show"):hide()
	self.Panel_skill_stat_effect = g_seekWidgetByName(self._root,"Panel_skill_stat_effect")

	self:addTouchEventListenerWithType(self.nodes.Button_skip, handler(self, self.closeUI))

	self.Text_skill_show_name = g_seekWidgetByName(self._root,"Text_skill_show_name")
	self.Text_skill_show_name.initPos = cc.p(self.Text_skill_show_name:getPosition())
	self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
	self.Image_skill_icon.initPos = cc.p(self.Image_skill_icon:getPosition())
	self.Panel_fight_black = g_seekWidgetByName(self._root,"Panel_fight_black"):hide()
	self.Panel_heros = {}
	for i=1,18 do
		self.Panel_heros[i] = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		local order = (i%3)
		if order == 0 then
			order = 3
		end
		order = order*10
		self.Panel_heros[i].initLocalZOrder = order

		self.Panel_heros[i]:setLocalZOrder(order)
		self.Panel_heros[i].initLocalZOrder = order
	end
	self.myPanelHeros 		= {}
	for i=1,9 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		table.insert(self.myPanelHeros,Panel_hero)
	end
	for i,v in ipairs(self.battleData.atk.warrior) do
		local panel = self.Panel_heros[v.position]
		-- dump(v.position)
		if panel then
			local _monsterInsts = false
			if v.wtype == 4 then
				_monsterInsts = true
			end
			local hero = Hero:create({reinforcement = 1, _monsterInsts = _monsterInsts, heroData = v,isFlipX = 1,parentPos = cc.p(panel:getPosition()),initOrder = i*10,fightUI = self})
			hero:initFightData(v, nil, true)
			panel.hero = hero
			hero:setPosition(panel:getContentSize().width/2,0)
			hero:addTo(panel)
		end
		
	end

	for i,v in ipairs(self.battleData.def.warrior) do
		if v.position > 0 then
			local _monsterInsts = false
			if v.wtype == 4 then
				_monsterInsts = true
			end
			local panel = self.Panel_heros[v.position]
			local hero = Hero:create({reinforcement = 1, _monsterInsts = _monsterInsts, heroData = v,isFlipX = -1,parentPos = cc.p(panel:getPosition()),initOrder = i*10,fightUI = self})
			hero:initFightData(v, nil, true)
			panel.hero = hero
			hero:setPosition(panel:getContentSize().width/2,0)
			hero:addTo(panel)
		end
		
	end

	self.weapons = {g_seekWidgetByName(self._root,"Panel_artifact_my"), g_seekWidgetByName(self._root,"Panel_artifact_enemies")}
	local artifact = {self.nodes.Panel_artifact_my, self.nodes.Panel_artifact_enemies}
	for i,v in ipairs(artifact) do
		for i_=1,3 do
			g_seekWidgetByName(v, 'Image_anger_'..i_):hide()
		end
	end

	local warrior = {self.battleData.atk.warrior, self.battleData.def.warrior}
	local isFlipX = {1, -1}
	for i_,v_ in ipairs(warrior) do
		local Panel_artifact = self.weapons[i_]
		Panel_artifact.weapon = nil
		Panel_artifact:hide()
		local Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
		Panel_artifact_effect:removeAllChildren()
		for i,v in ipairs(v_) do
			if v.wtype == 2 then
				local weapon = Weapon:create({isFlipX = isFlipX[i_], fightUI = self, Panel_artifact = Panel_artifact, configid = v.configid, round = self.roundIndex, skinid = v.skinid })
				weapon:setPosition(Panel_artifact_effect:getContentSize().width/2,0)
				weapon:addTo(Panel_artifact_effect)
				Panel_artifact:show()
				Panel_artifact.weapon = weapon
				Panel_artifact.id = v.id
				break
			end
		end
	end

	self:initFightHearten()
	self:initFightReliefer()
end

function UIFight:initFightReliefer()
	local atkwarrior = nil
	local defwarrior = nil
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 5 then
			atkwarrior = v
		end
	end
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 5 then
			defwarrior = v
		end
	end
	local clearNodesFunc = function(clearNodes)
		for i,v in ipairs(clearNodes) do
			v:hide()
			v:removeAllChildren()
			v.effect = nil
		end
	end
	local setfightModel = function(Panel_hero, isFlipX, warrior, Panel_effect)
		Panel_hero:removeAllChildren()
		local hero = Hero:create({heroData = warrior,isFlipX = isFlipX,parentPos = cc.p(Panel_hero:getPosition()),initOrder = 0,fightUI = self})
		hero:setPosition(Panel_hero:getContentSize().width/2,0)
		hero:addTo(Panel_hero)
		Panel_hero.hero = hero
		hero:initFightData({max_hp = warrior.max_hp,curr_hp = warrior.curr_hp,level = warrior.lv})
		hero:hidePanelTitle()
		Panel_hero:setTouchEnabled(false)
		Panel_hero:show()
		Panel_hero:setPosition(Panel_hero.initPos)
		local GameEffect = GameEffect.createEffect(self,4,160,nil,function(event)
			if event.animation == 'out' then
				self:delayFunc(function()
					Panel_effect.effect = nil
					Panel_effect:hide()
					Panel_effect:removeAllChildren()
				end)
			end
		end,false,true)
		GameEffect:setPosition(cc.p(Panel_effect:getContentSize().width/2,0))
		GameEffect:setAnimation(0,"holdon",true)
		GameEffect:addTo(Panel_effect)
		GameEffect:setScaleX(0.3 * isFlipX)
		GameEffect:setScaleY(0.3)
		Panel_effect:setTouchEnabled(false)
		Panel_effect:show()
		Panel_effect.effect = GameEffect
		for i,v in ipairs({Panel_effect, Panel_hero}) do
			local MoveBy = cc.MoveBy:create(0.3, cc.p(0,-7))
			local CallFunc = cc.CallFunc:create(function ()
				local RepeatForever = cc.RepeatForever:create(
					cc.Sequence:create(
						cc.MoveBy:create(0.6, cc.p(0,14)),
						cc.MoveBy:create(0.6, cc.p(0,-14))
					)
				)
				v:runAction(RepeatForever)
			end)
			v:runAction(cc.Sequence:create(MoveBy, CallFunc))
			local ScaleBy = cc.ScaleBy:create(0.80, 0.90)
			v:runAction(ScaleBy)
		end
	end
	self.nodes.Panel_help_me_hero.initPos = cc.p(self.nodes.Panel_help_me_hero:getPosition())
	self.nodes.Panel_help_other_hero.initPos = cc.p(self.nodes.Panel_help_other_hero:getPosition())
	if atkwarrior then
		clearNodesFunc({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_me_effect})
		setfightModel(self.nodes.Panel_help_me_hero, 1, atkwarrior, self.nodes.Panel_help_me_effect)
		-- self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my:getPositionX() + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
	end
	if defwarrior then
		clearNodesFunc({self.nodes.Panel_help_other_hero, self.nodes.Panel_help_other_effect})
		setfightModel(self.nodes.Panel_help_other_hero, -1, defwarrior, self.nodes.Panel_help_other_effect)
		-- self.nodes.Panel_artifact_enemies:setPositionX(self.nodes.Panel_artifact_enemies:getPositionX() - self.nodes.Panel_help_other_hero:getContentSize().width - 50)
	end
end

function UIFight:initFightHearten()
	self.hearten = {}
	self.nodes.Image_help_my:hide()
	self.nodes.Image_help_other:hide()
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 3 then
			self.nodes.Image_help_my:show()
			self.hearten.my = {}
			self.hearten.my.id = v.id
			self.hearten.my.hearten = Hearten:create({isFlipX = 1, fightUI = self, Image_help = self.nodes.Image_help_my, configid = v.configid, round = self.roundIndex })
			self.hearten.my.hearten:addTo(self.nodes.Image_help_my)

			local showurl = 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			g_loadTextureByCode(self.nodes.Image_help_my_bg, showurl,self)
		end
	end
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 3 then
			self.nodes.Image_help_other:show()
			self.hearten.other = {}
			self.hearten.other.id = v.id
			self.hearten.other.hearten = Hearten:create({isFlipX = -1, fightUI = self, Image_help = self.nodes.Image_help_other, configid = v.configid, round = self.roundIndex })
			self.hearten.other.hearten:addTo(self.nodes.Image_help_other)
			
			local showurl = 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			g_loadTextureByCode(self.nodes.Image_help_other_bg, showurl,self)
		end
	end
end

function UIFight:closeUI()
	if self._args.battleData.goundid == GameConst.FIGHT_TYPE_3002 then
		if g_main_home then
			g_main_home:hide()
		end
	end
	if self.combat and self.combat.close then
		self.combat:close()
	end
	if self.bigmove and self.bigmove.close then
		self.bigmove:close()
	end
	if self.threestar and self.threestar.close then
		self.threestar:close()
	end
	local _args = self._args
	self:close()
	if g_manager:find("UIBuff") then
		g_closeDlgWithName("UIBuff")
	end
	if g_manager:find("UIBuffShow") then
		g_closeDlgWithName("UIBuffShow")
	end
	if _args and _args.uifrom then
		g_openDlgWithName(_args.uifrom._cname, nil, _args.uifrom._args)
	end
	if g_video_args and g_video_args.__cname then
		g_openDlgWithName(g_video_args.__cname, g_video_args.zorder, {_type = g_video_args._type})
	end
	-- g_checkHaveLevelLearn()

end

function UIFight:openFormationDes()
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.leftRaceTypes})
end

function UIFight:openFormationOhterDes()
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.rightRaceTypes})
end

--刷新阵容激活显示
function UIFight:updateFormationActive( ... )
	self.Image_my_camp = self.Image_my_camp or g_seekWidgetByName(self._root,"Image_my_camp")
	self.Image_foeline_camp = self.Image_foeline_camp or g_seekWidgetByName(self._root,"Image_foeline_camp")
	local imageid = self:getFormationImage()
	if g_is_ios_check then
		imageid = 99
	end
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	g_loadTextureByCode(self.nodes.Image_my_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_num_', 'Text_line_title_', imageid)
	local imageid = self:getFormationImageOther()
	if g_is_ios_check then
		imageid = 99
	end
	if g_is_ios_check then
		self.Image_myline:setTouchEnabled(false)
		self.Image_foeline:setTouchEnabled(false)
	end
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	g_loadTextureByCode(self.nodes.Image_foeline_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_other_', 'Text_line_other_', imageid)
	self:drawMessage()
end

function UIFight:drawRaceActiveNum(Image_line_num_, Text_line_title_, imageid)
	local linepos = {}
	local tabformation = g_tab('TAB_Formation', self.formationindex)
	if imageid < 26 then
		table.sort(self.activeNum, function(a, b)
			return a > b
		end)
		if #tabformation.u_Race >= 3 then
			linepos = {1, 3, 4}
		elseif #tabformation.u_Race >= 2 then
			linepos = {1, 2}
		elseif #tabformation.u_Race >= 1 then
			linepos = {1}
		end
	end
	local indexrace = 0
	for i=1,4 do
		if #self.activeNum == 5 then
			self.nodes[Text_line_title_..i]:setString('')
			self.nodes[Image_line_num_..i]:hide()
		else
			local index = table.indexof(linepos, i)
			if not index then
				self.nodes[Image_line_num_..i]:hide()
				self.nodes[Text_line_title_..i]:setString('')
			else
				indexrace = indexrace + 1
				self.nodes[Image_line_num_..i]:show()
				self.nodes[Text_line_title_..i]:setString(self.activeRaceNum[tabformation.u_Race[indexrace]])
			end
		end
	end
end

--绘制界面下方信息
function UIFight:drawMessage()
	local Image_myline = g_seekWidgetByName(self.nodes.Panel_message,"Image_myline")
	local Text_myfight_num = g_seekWidgetByName(Image_myline,"Text_fight_num")
	local Text_myname = g_seekWidgetByName(Image_myline,"Text_myname")
	local Image_foeline = g_seekWidgetByName(self.nodes.Panel_message,"Image_foeline")
	local Text_foename = g_seekWidgetByName(Image_foeline,"Text_foename")
	local Text_fight_num = g_seekWidgetByName(Image_foeline,"Text_fight_num")
	Text_myname:setString(self.battleData.atk.name)
	g_setLabelScale(Text_myname)
	Text_foename:setString(self.battleData.def.name)
	g_setLabelScale(Text_foename)
	local power = 0
	for i,v in ipairs(self.battleData.atk.warrior) do
		power = power + v.battlepower
	end
	Text_myfight_num:setString(power)
	local power = 0
	for i,v in ipairs(self.battleData.def.warrior) do
		power = power + v.battlepower
	end
	Text_fight_num:setString(power)
end

function UIFight:getFormationImage( ... )
	-- local datas = self:getFormationActiveTab()
	local datas = self:iconType("lift")
	local formationids = {}
	for k,v in pairs(datas) do
		table.insert(formationids,v.GroupId)
	end
	for i,v in ipairs(g_tabSrc("TAB_Formation")) do
		if #v.u_Race == #formationids then
			local allHave = true
			for k,m in ipairs(formationids) do
				if not table.indexof(v.u_Race,m) then
					allHave = false
				end
			end
			if allHave then
				self.formationindex = i
				return v.Icon
			end
		end
	end
	return 0
end

function UIFight:getFormationImageOther( ... )
	local datas = self:iconType("right")
	local formationids = {}
	for k,v in pairs(datas) do
		table.insert(formationids,v.GroupId)
	end
	for i,v in ipairs(g_tabSrc("TAB_Formation")) do
		if #v.u_Race == #formationids then
			local allHave = true
			for k,m in ipairs(formationids) do
				if not table.indexof(v.u_Race,m) then
					allHave = false
				end
			end
			if allHave then
				self.formationindex = i
				return v.Icon
			end
		end
	end
	return 0
end


function UIFight:iconType(_type)
	self.activeTab = {}
	local activeNum = {}
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local active = true
		for k,m in ipairs(v.u_RaceGroup) do
			local race = m[1]
			local num = m[2]
			local raceNum 
			if _type == "right" then
				 raceNum = self:getRaceNumRight(race)
			else
				 raceNum = self:getRaceNumLift(race)
			end
			if raceNum >= num then
				activeNum[race] = raceNum
			else
				active = false
			end
		end
		if active then
			if v.Priority == 2 then
				self.activeTab = {}
			end
			
			self.activeTab[v.GroupId] = v
		end
	end
	self.activeNum = {}
	self.activeRaceNum = activeNum
	for k,v in pairs(activeNum) do
		table.insert(self.activeNum,v)
	end
	return self.activeTab
end

function UIFight:getRaceNumRight(race)
	local raceTypes = {}
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 1 or v.wtype == 4 then
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			if not HeroRace then
				 HeroRace = g_tab("TAB_Monster",v.configid,"HeroRace")
			end
			table.insert(raceTypes,HeroRace)
		end
	end
	self.rightRaceTypes = raceTypes
	local num = 0
	for i,v in ipairs(raceTypes) do
		if v == race then
			num = num +  1
		end
	end
	return num
end

function UIFight:getRaceNumLift(race)
	local raceTypes = {}
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 1 or v.wtype == 4 then
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			table.insert(raceTypes,HeroRace)
		end
	end
	self.leftRaceTypes = raceTypes
	local num = 0
	for i,v in ipairs(raceTypes) do
		if v == race then
			num = num +  1
		end
	end
	return num
end

function UIFight:showBuff( ... )
	if self.battleData.def.etype == 1 then
		self._monsterInsts = true
	end
	g_openDlgWithName('UIBuff', nil, {
		battleData = self.battleData, 
		leftName = self.nodes.Text_myname:getString(), 
		rightName = self.nodes.Text_foename:getString(),
		roundIndex = self.roundIndex or 1,
		fireIndex = self.fireindex or 1,
		actionIndex = self.actionindex or 1,
		_monsterInsts = self._monsterInsts
	})
end

function UIFight:ffHandler()
	if self.playSpeed == 1 then
		self.playSpeed = 3
	else
		self.playSpeed = 1
	end
	if self.playSpeed == 1 then
		self.nodes.Text_ff:setString(g_getStrById(764))
	else
		self.nodes.Text_ff:setString(g_getStrById(1790))
	end
	GameUserDefault.setString(g_player.id.."fight_speed",tostring(self.playSpeed))
end

function UIFight:update()
	if self.rolereadyState == 0 then
		local reday = 1
		for i,v in ipairs(self.Panel_heros) do
			if v ~= nil and v.hero ~= nil then
				if not v.hero.isRoleready then
					reday = 0
					break
				end
			end
		end
		self.rolereadyState = reday
	elseif self.rolereadyState == 1 then
		self.rolereadyState = 2
		self:fightBegin()
	end
end

function UIFight:fightBegin()
	local roundData = self.battleData.round[self.roundIndex]
	-- print("self.battleData.round",#self.battleData.round,self.roundIndex)
	if not roundData then
		print("战斗结束")
		-- self.roundIndex = 1
		-- self.fireindex = 1
		-- self:fightBegin()
		self:closeUI()
		return
	end


	if not self.nowFireData or self.actionindex > #self.nowFireData then
		if not self.nowFireData then
			self.nowFireData = self:getFireData(self.roundIndex , self.fireindex)
			self.nowActiondata = self.nowFireData[self.actionindex]
		else
			self.fireindex = self.fireindex + 1
			self.actionindex = 1
			self.nowFireData = self:getFireData(self.roundIndex , self.fireindex)
			if #self.nowFireData == 0 then
				self.roundIndex = self.roundIndex + 1
				self.fireindex = 1
				if self.roundIndex <= #self.battleData.round then
					self.nowFireData = self:getFireData(self.roundIndex , self.fireindex)
					self.actionindex = 1
				end
				return self:fightBegin()
			else
				self.nowActiondata = self.nowFireData[self.actionindex]
			end
		end
	else
		self.nowActiondata = self.nowFireData[self.actionindex]
	end

	self.nowSyncData = nil
	for i,v in ipairs(self.nowFireData) do
		if v.atype == 4 and self.nowActiondata.configid == v.configid then
			self.nowSyncData = v
			break
		end
	end

	-- self.nowHero = self.Panel_heros[self.nowActiondata.position].hero --weapon无postion
	self.nowSkillId = self.nowActiondata.skillid
	self.nowConfigId = self.nowActiondata.configid
	self.Text_round_num:setString(self.roundIndex.."/"..g_tab('TAB_FightGround', self._args.battleData.goundid, 'Round'))
	
	if self.roundIndex == 1 and self.fireindex == 1 and self.actionindex == 1 then
		for i=1,18 do
			self.Panel_heros[i] = g_seekWidgetByName(self._root,"Panel_hero_"..i)
			if self.Panel_heros[i].hero and self.Panel_heros[i].hero.addAidEffect then
				self.Panel_heros[i].hero:addAidEffect()
			end
		end
	end

	self:setWeaponRound()
	if self.nowActiondata.atype == 4 then --血量同步
		self:heroSyncHp()
	else
		self:heroUseSkill()
	end
end

function UIFight:setWeaponRound()
	if self._changeround ~= self.roundIndex then
		self._changeround = self.roundIndex
		for i=1,2 do
			if self.weapons[i].weapon then
				self.weapons[i].weapon:setRound(self.roundIndex)
			end
		end
		local helps = {self.nodes.Image_help_my, self.nodes.Image_help_other}
		for i,v in ipairs(helps) do
			if v:isVisible() then
				local circle = (self.roundIndex % 4)
				if circle == 0 then
					circle = 4
				end
				local nums = 0
				if circle == 1 then
					nums = 4
				else
					nums = circle - 1
				end
				for j=1,4 do
					if j <= nums then
						g_seekWidgetByName(v, 'Image_help_anger_'..j):show()
					else
						g_seekWidgetByName(v, 'Image_help_anger_'..j):hide()
					end
				end
			end
		end
		for i,v in ipairs(self.battleData.round[self.roundIndex].warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v, self.roundIndex)
			end
		end
	end
end

function UIFight:nextBegin()
	if g_manager:find('UIBuff') then -- 下次出手前更新上次状态
		--print('[UIBuff]', self.roundIndex, self.fireindex, self.actionindex)
		g_manager:find('UIBuff'):updateAction(self.roundIndex, self.fireindex, self.actionindex)
	end
	if g_manager:find('UIThreeStar') and self._args.battleData.goundid == GameConst.FIGHT_TYPE_12000 then
		g_manager:find('UIThreeStar'):updateAction(self.roundIndex, self.myPanelHeros)
	end
	self.actionindex = self.actionindex + 1
	self:fightBegin()
end

function UIFight:allHeroOrderAdd(target)
	
end

function UIFight:allHeroOrderSub(target)

end


function UIFight:showBigSkillAction()
	local name = g_tab("TAB_Skill",self.nowSkillId,"s_Name")
	local _type = g_tab("TAB_Skill",self.nowSkillId,"Type")
	local Icon = g_tab("TAB_Skill",self.nowSkillId,"Icon")
	if _type ~= 2 then
		return
	end

	local heroPosition = self.nowActiondata.position
	local hero = self.Panel_heros[heroPosition].hero
	local Icon = nil
	--print("heroPosition",heroPosition)
	local round = self.battleData.round[self.roundIndex]
	for i,warrior in ipairs(round.warrior) do
		if warrior.id == self.nowActiondata.costerid then
			if warrior.wtype == 4 then
				Icon = g_tab("TAB_Monster",hero.heroData.configid,"Icon")
			else
				Icon = LocalData.getHeroBaseInfo(hero.heroData.configid,hero.heroData.star).Icon
			end
		end
	end


	self.Panel_skill_show:show()
	local effect = GameEffect.createEffect(self,4,24)
	
	effect:setPosition(self.Panel_skill_stat_effect:getContentSize().width/2,self.Panel_skill_stat_effect:getContentSize().height/2)
	
	self.Text_skill_show_name:setString(name)
	effect:addTo(self.Panel_skill_stat_effect)
	local heroPosition = self.nowActiondata.position
	if heroPosition <= 9 then
		effect:setAnimation(0,"blue",false)
	else
		effect:setAnimation(0,"red",false)
	end

	g_loadTextureByCode(self.Image_skill_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
	
	local moveAction = cc.MoveTo:create(0.2,self.Text_skill_show_name.initPos)
	local fadeAction = cc.FadeIn:create(0.2)
	self.Text_skill_show_name:setPosition(self.Text_skill_show_name.initPos.x + 100,self.Text_skill_show_name.initPos.y)
	self.Text_skill_show_name:setOpacity(0)
	local spa = cc.Spawn:create(moveAction,fadeAction)
	local actionEnd = cc.CallFunc:create(function ( ... )
		self.Panel_skill_show:hide()
	end)
	local delaytime = cc.DelayTime:create(0.5)
	local seq = cc.Sequence:create(spa,delaytime,actionEnd)
	self.Text_skill_show_name:runAction(seq)


	local moveAction = cc.MoveTo:create(0.2,self.Image_skill_icon.initPos)
	local fadeAction = cc.FadeIn:create(0.2)
	self.Image_skill_icon:setPosition(self.Image_skill_icon.initPos.x + 100,self.Image_skill_icon.initPos.y)
	self.Image_skill_icon:setOpacity(0)
	local spa = cc.Spawn:create(moveAction,fadeAction)
	local actionEnd = cc.CallFunc:create(function ( ... )
		self.Panel_skill_show:hide()
	end)
	local delaytime = cc.DelayTime:create(0.5)
	local seq = cc.Sequence:create(spa,delaytime,actionEnd)
	self.Image_skill_icon:runAction(seq)
end

-- 同步血量
function UIFight:heroSyncHp()
	for i,v in ipairs(self.nowActiondata.target) do
		local hero = self.Panel_heros[v.position].hero
		if hero then
			hero:syncHp(v.curr_hp)
		end
	end
	self:nextBegin()
end

function UIFight:heroUseSkill( ... )
	local warriorType = 1  --1英雄 2神器 3精灵
	local skinid = 0
	for i,v in ipairs(self.battleData.round[self.roundIndex].warrior) do
		if self.nowActiondata.costerid == v.id then
			warriorType = v.wtype
			skinid = v.skinid
			self.warriorType = warriorType
			self.atkPosition = v.position
			self.skinid = v.skinid
			break
		end
	end

	local PerforID = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	self.PerforID = PerforID
	if warriorType == 1 or warriorType == 4 then --英雄 怪物
		if skinid > 0 then
			local u_EffectPerforID = g_tab('TAB_Skin', skinid, 'u_EffectPerforID')
			for i,u_eff in ipairs(u_EffectPerforID) do
				if #u_eff > 0 then
					if u_eff[1] == PerforID then
						PerforID = u_eff[2]
						self.PerforID = PerforID
						break
					end
				end
			end
		end
		if self.Panel_heros[self.nowActiondata.position] then
			if not PerforID then
				print("TAB_EffectPerfor|缺配置:",'PerforID:', PerforID, "TAB_Effect id:", self.nowConfigId, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
			else
				g_print(self.__cname, debug.getinfo(1).currentline, 'wType:'..warriorType, 'position:'..self.nowActiondata.position, 'Ecfgid:'..self.nowConfigId, 'PerforID:'..PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
			end
		else
			print("----hero没有位置:",self.nowActiondata.position)
		end
		if PerforID == 0 then --只有跳字
			if self.nowActiondata.atype == 1 then --1skill  2buff
				for k,m in ipairs(self.nowActiondata.target) do
					if self.Panel_heros[m.position] then
						local hero = self.Panel_heros[m.position].hero
						hero:updateHp(m,1,1)
						hero:changeBuff(m.buffer, 1, 1)
					end
				end
				for i,v in ipairs(self.nowFireData) do
					if v.byeffectid == self.nowConfigId then
						for k,m in ipairs(v.target) do
							if self.Panel_heros[m.position] then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								local SycFlag = g_tab('TAB_Effect', v.configid, 'SycFlag')
								if not SycFlag or SycFlag == 2 then
									hero:changeBuff(m,1,1)
								end
							end
						end
					end
				end
			else
				if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] then
							local hero = self.Panel_heros[m.position].hero
							hero:updateHp(m,1,1)
							hero:changeBuff(m.buffer, 1, 1)
						end
					end
				end
			end
			self:nextBegin()
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 then
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] then
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
		else
			if #self.nowActiondata.target > 0 then
				local effectPfoData = g_tab('TAB_EffectPerfor', PerforID)
				local toPos = self.nowActiondata.target[1].position
				local hero = self.Panel_heros[self.nowActiondata.position].hero
				if hero then
					hero.isNeedMove  = effectPfoData.WhetherMove  -- 0.原地  1.目标面前  2.敌方队伍前  3.敌方队伍中心  4.屏幕中心  5.己方队伍中心  6.列前方
					self.Panel_heros[self.nowActiondata.position]:setLocalZOrder(self.Panel_heros[toPos].initLocalZOrder + 30)
					local preActiondata = nil
					if self.actionindex > 1 then
						preActiondata = self.nowFireData[self.actionindex - 1]
					end
					if not effectPfoData then
						print('TAB_EffectPerfor 缺配置 id:', PerforID)
						return self:nextBegin()
					else
						print('Hero Attack ActionType:', effectPfoData.ActionType, 'NeedMove:', hero.isNeedMove, 'PreActiondata:', preActiondata)
					end
					if effectPfoData.Dark == 0 then
						self:showBigSkillAction()
					end
					local needmoveback = self:isNeedMoveBack()  --是否需要返回原地
					if preActiondata ~= nil and preActiondata.position == self.nowActiondata.position and preActiondata.target[1].position == toPos then --不位移
						hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
					else
						if not preActiondata then
							if hero.isNeedMove == 0 then  
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
								self:camareMove()
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						else
							if hero.isNeedMove == 0 then
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						end
					end
				else
					print("----位置无hero实例:",self.nowActiondata.position)
					self:nextBegin()
				end
			else
				g_print(self.__cname, debug.getinfo(1).currentline, '目标不存在，#tar=0', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..PerforID)
				self:nextBegin()
			end
		end
	elseif warriorType == 2 then --神器
		g_print(self.__cname, debug.getinfo(1).currentline, '[Weapon]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
		for i=1,2 do
			if self.nowActiondata.costerid == self.weapons[i].id then
				if PerforID == 0 then
					if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					end
					self:nextBegin()
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 then
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] then
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
				else
					self.weapons[i].weapon:attack(g_tab('TAB_EffectPerfor', PerforID, 'ActionType'), false, 0, 0)
				end
				break
			end
		end
	elseif warriorType == 3 then --美人
		-- release_print(self.__cname, debug.getinfo(1).currentline, '[Hearten]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
		if PerforID == 0 then
			if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
				for k,m in ipairs(self.nowActiondata.target) do
					if self.Panel_heros[m.position] then
						local hero = self.Panel_heros[m.position].hero
						hero:updateHp(m,1,1)
						hero:changeBuff(m.buffer, 1, 1)
					end
				end
			end
			self:nextBegin()
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 then
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] then
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
		else
			self:camareMove()
			if self.hearten.my and self.nowActiondata.costerid == self.hearten.my.id then
				self.hearten.my.hearten:attack(g_tab('TAB_EffectPerfor', PerforID, 'ActionType'), false, 0, 0)
			elseif self.hearten.other and self.nowActiondata.costerid == self.hearten.other.id then
				self.hearten.other.hearten:attack(g_tab('TAB_EffectPerfor', PerforID, 'ActionType'), false, 0, 0)
			end
		end
	elseif warriorType == 5 then --援军
		if self.nowActiondata.atype == 3 then -- 上阵
			print('')
			print('援军上阵')
			print('')
			self.relieferOnline = self.relieferOnline or {}
			local warriorinfo
			for i,warrior in ipairs(self.battleData.round[self.roundIndex].warrior) do
				if warrior.id == self.nowActiondata.costerid then
					warriorinfo = warrior
					break
				end
			end
			local initorder
			local rposition = self.nowActiondata.target[1].position
			local location
			local helpeffect
			local helplocation
			if rposition <= 9 then
				location = self.Panel_heros[rposition]
				initorder = rposition
				helplocation = self.nodes.Panel_help_me_hero
				helpeffect = self.nodes.Panel_help_me_effect.effect
				for i,v in ipairs({self.nodes.Panel_help_me_effect, self.nodes.Panel_help_me_hero}) do
					v:stopAllActions()
				end
			else
				location = self.Panel_heros[rposition]
				initorder = rposition - 9
				helplocation = self.nodes.Panel_help_other_hero
				helpeffect = self.nodes.Panel_help_other_effect.effect
				for i,v in ipairs({self.nodes.Panel_help_other_effect, self.nodes.Panel_help_other_hero}) do
					v:stopAllActions()
				end
			end
			location:hide()
			location:removeAllChildren()
			local isFlipX = 1
			if rposition <= 9 then
			else
				isFlipX = -1
			end
			local heroidata = {}
			heroidata.id = warriorinfo.id
			heroidata.wtype = warriorinfo.wtype
			heroidata.configid = warriorinfo.configid
			heroidata.position = rposition
			heroidata.level = warriorinfo.level
			heroidata.curr_hp = warriorinfo.curr_hp
			heroidata.max_hp = warriorinfo.max_hp
			heroidata.star = warriorinfo.star
			heroidata.skinid = warriorinfo.skinid
			heroidata.battlepower = warriorinfo.battlepower
			heroidata.reinforcement = warriorinfo.reinforcement
			heroidata.buffer = {}
			for i,v in ipairs(warriorinfo.buffer) do
				local buff = {}
				buff.configid = v.configid
				buff.layers = v.layers
				buff.id = v.id
				table.insert(heroidata.buffer, buff)
			end
			local heroLocalData = LocalData.getHeroBaseInfo(heroidata.configid,heroidata.star)
			local RoleShapesID = heroLocalData.RoleShapesID
			local hero = Hero:create({heroData = heroidata,isFlipX = isFlipX,reinforcement = 1, parentPos = cc.p(location:getPosition()),initOrder = initorder*10,fightUI = self})
			hero:setPosition(location:getContentSize().width/2,0)
			hero:addTo(location)
			hero:initFightData(heroidata)
			location.hero = hero
			self.relieferOnline[rposition] = location
			-- 正常战斗序列跳下来
			if helpeffect then
				helpeffect:setAnimation(0, "out", false)
				helplocation:runAction(
					cc.Sequence:create(
						cc.MoveBy:create(0.2, cc.p(50*isFlipX, 85)),
						cc.DelayTime:create(0.1),
						cc.MoveTo:create(0.3, cc.p(location:getPosition())),
						cc.CallFunc:create(function ()
							helplocation:hide()
							helplocation.hero = nil
							helplocation:removeAllChildren()
							location:show()
							self:nextBegin()
						end)
					)
				)
			end
		else
			if self.relieferOnline and self.relieferOnline[self.nowActiondata.position] then
				local location = self.relieferOnline[self.nowActiondata.position]
				if location.hero then
					if not self.PerforID then
						print("TAB_EffectPerfor|缺配置:",'PerforID:', self.PerforID, "TAB_Effect id:", self.nowConfigId, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
					else
						print(self.__cname, debug.getinfo(1).currentline, 'wType:'..self.warriorType, 'shapesId:'..self.Panel_heros[self.nowActiondata.position].hero.RoleShapesID, 'position:'..self.nowActiondata.position, 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
					end
				else
					print("----hero没有位置:",self.nowActiondata.position)
				end
				if self.PerforID == 0 then --只有跳字
					if self.nowActiondata.atype == 1 then --1skill  2buff
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					else
						if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
							for k,m in ipairs(self.nowActiondata.target) do
								if self.Panel_heros[m.position] then
									local hero = self.Panel_heros[m.position].hero
									hero:updateHp(m,1,1)
									hero:changeBuff(m.buffer, 1, 1)
								end
							end
						end
					end
					self:nextBegin()
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 then
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] then
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
				else
					if #self.nowActiondata.target > 0 then
						local effectPfoData = g_tab('TAB_EffectPerfor', self.PerforID)
						if not effectPfoData then
							print('TAB_EffectPerfor 缺配置, id:', self.PerforID)
						end
						local toPos = self.nowActiondata.target[1].position
						local hero = location.hero
						hero.isNeedMove  = effectPfoData.WhetherMove  -- 0.原地  1.目标面前  2.敌方队伍前  3.敌方队伍中心  4.屏幕中心  5.己方队伍中心  6.列前方
						location:setLocalZOrder(self.Panel_heros[toPos].initLocalZOrder + 30)
						local preActiondata = nil
						if self.actionindex > 1 then
							preActiondata = self.nowFireData[self.actionindex - 1]
						end
						if not effectPfoData then
							print('TAB_EffectPerfor 缺配置 id:', self.PerforID)
							return self:nextBegin()
						else
							print('Hero Attack ActionType:', effectPfoData.ActionType, 'NeedMove:', hero.isNeedMove, 'PreActiondata:', preActiondata)
						end
						if effectPfoData.Dark == 0 then
							self:showBigSkillAction()
						end
						self:camareMove()
						local needmoveback = self:isNeedMoveBack()  --是否需要返回原地
						if preActiondata ~= nil and preActiondata.position == self.nowActiondata.position and #preActiondata.target > 0 and preActiondata.target[1].position == toPos then --不位移
							hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
						else
							if not preActiondata then
								if hero.isNeedMove == 0 then  
									hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
								else
									hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
								end
							else
								if hero.isNeedMove == 0 then
									hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
								else
									hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
								end
							end
						end
					else
						print(self.__cname, debug.getinfo(1).currentline, '目标不存在，#tar=0', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID)
						self:nextBegin()
					end
				end
			else
				if self.PerforID == 0 then
					if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					end
					self:nextBegin()
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 then
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] then
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
				else
					self:nextBegin()
				end
			end
		end
	end
end

function UIFight:isNeedMoveBack()
	local nowdata = self.nowActiondata
	local nextdata = nil
	local actionindex = self.actionindex
	local fireindex = self.fireindex
	local roundIndex = self.roundIndex
	local fireData = self.nowFireData
	while true do
		if actionindex + 1 <= #fireData then
			local data = fireData[actionindex + 1]
			if data.configid > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
				nextdata = data
				break
			end
			actionindex = actionindex + 1
		else
			actionindex = 1
			fireindex = fireindex + 1
			fireData = self:getFireData(roundIndex, fireindex)
			if #fireData == 0 then
				return true
			else
				local data = fireData[1]
				if data.configid > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
					nextdata = fireData[1]
					break
				end
			end
		end
	end
	return nowdata.position ~= nextdata.position
end

function UIFight:getFireData(roundIndex , fireIndex)
	local roundData = self.battleData.round[roundIndex]
	local datas = {}
	local buffdatas = {}
	for i,v in ipairs(roundData.action) do
		if v.fireindex == fireIndex and v.atype == 1  then
			table.insert(datas,v)
		elseif v.fireindex == fireIndex and v.atype == 2  then
			table.insert(datas,v)
		elseif v.fireindex == fireIndex and v.atype == 3  then
			table.insert(datas,v)
		elseif v.fireindex == fireIndex and v.atype == 4  then
			table.insert(datas,v)
		end
	end
	return datas
end

function UIFight:outFightlistBlack(black)
	local insidelist = {}
	table.insert(insidelist, self.nowActiondata.position)
	for i,v in ipairs(self.nowActiondata.target) do
		table.insert(insidelist, v.position)
	end
	for i=1,18 do
		local hero = self.Panel_heros[i].hero
		if not table.indexOf(insidelist, i) and hero and hero.curr_hp > 0 then
			if black then
				hero:black()
				hero:elementShowOrHide(false)
			else
				hero:holdon()
				hero:elementShowOrHide(true)
			end
		end
	end
end

function UIFight:camareMove( ... )
	self.Panel_heroAll = self.Panel_heroAll or self._root
	local effectpfoid = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	local Camera = g_tab("TAB_EffectPerfor",effectpfoid,"Camera")
	local Dark = g_tab("TAB_EffectPerfor",effectpfoid,"Dark")
	if Dark == 1 then
		self.Panel_fight_black:show()
		self:outFightlistBlack(true)
	else
		self.Panel_fight_black:hide()
	end
	local heroPosition = self.nowFireData[1].position
	if Camera == 0 then
		return
	elseif Camera == 1 then
		local pos = 5
		-- local pos2 = 14
		if heroPosition > 9 then
			pos = 14
		end
		local position = cc.p(self.Panel_heros[pos]:getPosition())
		local anX = position.x/self.Panel_heros[pos]:getParent():getContentSize().width
		local anY = position.y/self.Panel_heros[pos]:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		-- local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大

		local delay = cc.DelayTime:create(0.5) -- 
		local scaleTo4 = cc.ScaleTo:create(0.1,1.18)
		local scaleTo5 = cc.ScaleTo:create(0.1,1.05)
		local scaleTo6 = cc.ScaleTo:create(0.1,1)
		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,scaleTo4,scaleTo5,scaleTo6)
		self.Panel_heroAll:runAction(seq)
	elseif Camera == 2 then
		local pos = 5
		local pos2 = 14
		local flipx = 1
		if heroPosition > 9 then
			pos = 14
			pos2 = 5
			flipx = 1
		end
		local position = cc.p(self.Panel_heros[pos]:getPosition())
		local anX = position.x/self.Panel_heros[pos]:getParent():getContentSize().width
		local anY = position.y/self.Panel_heros[pos]:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大

		local delay = cc.DelayTime:create(0.5) -- 
		local move1 = cc.MoveBy:create(0.13,cc.p(-45*flipx,0))--镜头移动
		local move2 = cc.MoveBy:create(0.14,cc.p(-90*flipx,0))--镜头移动
		local move3 = cc.MoveBy:create(0.13,cc.p(-25*flipx,0))--镜头移动

		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,move1,move2,move3)
		self.Panel_heroAll:runAction(seq)
	elseif Camera == 3 then
		local pos2 = 14
		local flipx = 1
		if heroPosition > 9 then
			pos2 = 5
			flipx = 1
		end
		local position = cc.p(self.Panel_center:getPosition())
		local anX = position.x/self.Panel_center:getParent():getContentSize().width
		local anY = position.y/self.Panel_center:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大

		local delay = cc.DelayTime:create(0.5) -- 
		local move1 = cc.MoveBy:create(0.13,cc.p(-45*flipx,0))--镜头移动
		local move2 = cc.MoveBy:create(0.14,cc.p(-90*flipx,0))--镜头移动
		local move3 = cc.MoveBy:create(0.13,cc.p(-25*flipx,0))--镜头移动

		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,move1,move2,move3)
		self.Panel_heroAll:runAction(seq)
	end
end

function UIFight:camareBack( ... )
	self.Panel_fight_black:hide()
	self:outFightlistBlack(false)
	-- self.Panel_heroAll = self.Panel_heroAll or self._root
	-- local Camera = g_tab("TAB_Skill",self.nowSkillId,"Camera")
	-- local heroPosition = self.nowFireData[1].position
	-- if Camera == 0 then
	-- 	return
	-- elseif Camera == 1 then
	-- 	local scaleTo4 = cc.ScaleTo:create(0.1,1.18)
	-- 	local scaleTo5 = cc.ScaleTo:create(0.1,1.05)
	-- 	local scaleTo6 = cc.ScaleTo:create(0.1,1)
	-- 	local seq = cc.Sequence:create(scaleTo4,scaleTo5,scaleTo6)
	-- 	self.Panel_heroAll:runAction(seq)
	-- elseif Camera == 2 then
	-- 	local pos = 5
	-- 	local pos2 = 14
	-- 	local flipx = 1
	-- 	if heroPosition > 9 then
	-- 		pos = 14
	-- 		pos2 = 5
	-- 		flipx = 1
	-- 	end
	-- 	local position = cc.p(self.Panel_heros[pos]:getPosition())
	-- 	local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
	-- 	local back1 = cc.MoveBy:create(0.1,cc.p(45*flipx,0)) --还原
	-- 	local back2 = cc.MoveBy:create(0.1,cc.p(90*flipx,0)) --还原
	-- 	local back3 = cc.MoveBy:create(0.1,cc.p(25*flipx,0)) --还原

	-- 	local scaleTo4 = cc.ScaleTo:create(0.1,1.18)
	-- 	local scaleTo5 = cc.ScaleTo:create(0.1,1.05)
	-- 	local scaleTo6 = cc.ScaleTo:create(0.1,1)
	-- 	local seq1 = cc.Sequence:create(back1,back2,back3)
	-- 	local seq2 = cc.Sequence:create(scaleTo4,scaleTo5,scaleTo6)
	-- 	local spa = cc.Spawn:create(seq1,seq2)
	-- 	self.Panel_heroAll:runAction(spa)
	-- elseif Camera == 3 then
	-- 	local pos2 = 14
	-- 	local flipx = 1
	-- 	if heroPosition > 9 then
	-- 		pos2 = 5
	-- 		flipx = 1
	-- 	end
	-- 	local position = cc.p(self.Panel_center:getPosition())
	-- 	local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
	-- 	local back1 = cc.MoveBy:create(0.1,cc.p(45*flipx,0)) --还原
	-- 	local back2 = cc.MoveBy:create(0.1,cc.p(90*flipx,0)) --还原
	-- 	local back3 = cc.MoveBy:create(0.1,cc.p(25*flipx,0)) --还原

	-- 	local scaleTo4 = cc.ScaleTo:create(0.1,1.18)
	-- 	local scaleTo5 = cc.ScaleTo:create(0.1,1.05)
	-- 	local scaleTo6 = cc.ScaleTo:create(0.1,1)
	-- 	local seq1 = cc.Sequence:create(back1,back2,back3)
	-- 	local seq2 = cc.Sequence:create(scaleTo4,scaleTo5,scaleTo6)
	-- 	local spa = cc.Spawn:create(seq1,seq2)
	-- 	self.Panel_heroAll:runAction(spa)
	-- end
end

return UIFight