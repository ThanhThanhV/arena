local UIFight = class("UIFight",UIBase)

function UIFight:onInit()
	self.csbPath = "res/ccs/UIFight.csb"
	self:createNode()
	self.Button_buff = g_seekWidgetByName(self._root,"Button_buff",handler(self,self.showBuff))
	self.Image_myline = g_seekWidgetByName(self._root,"Image_myline",handler(self,self.openFormationDes))
	self.Image_foeline = g_seekWidgetByName(self._root,"Image_foeline",handler(self,self.openFormationOhterDes))
	self.combat = g_openDlgWithName("UICombat",DlgManager._border, {_type = self._args.battleData.goundid, parentUI = self} )
	self.bigmove = g_openDlgWithName("UIBigMove",DlgManager._border):hide()
	self.bigmovenew = g_openDlgWithName("UIBigMoveNew",DlgManager._border):hide()
	if self._args.battleData.goundid == GameConst.FIGHT_TYPE_12000 then
		local level = self._args.otherdata.level
		local stage = self._args.otherdata.stage
		self.threestar = g_openDlgWithName("UIThreeStar",DlgManager._border, {level = level, stage = stage}):hide()
	end
	self._type = self._args.battleData.goundid
	self.raceFightGround = {
		GameConst.FIGHT_TYPE_2011,
		GameConst.FIGHT_TYPE_2012,
		GameConst.FIGHT_TYPE_2013,
		GameConst.FIGHT_TYPE_2014,
		GameConst.FIGHT_TYPE_2015
	}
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
	self.nodes.Panel_up_effect_layer:setZOrder(999)
	-- self.battleData = self._args.battleData
	self.playSpeedScale = {1,1.2,1.5}
	self.playSpeed = 1
	if GameUserDefault.getString(g_player.id.."fight_speed") == "" then
		self.playSpeed = 1
	else
		self.playSpeed = tonumber(GameUserDefault.getString(g_player.id.."fight_speed")) 
	end
	self.nodes.Panel_help_other_hero.initLocalZOrder = 0
	self.nodes.Panel_help_me_hero.initLocalZOrder = 0
	-- dump(self.battleData)
	self.roundIndex = 1
	self.Text_round_num:setString(self.roundIndex.."/"..g_tab('TAB_FightGround', self._args.battleData.goundid, 'Round'))
	self.fireindex = 1
	self.actionindex = 1
	self.rolereadyState = 0
	self.nodes.Panel_help_me_effect.initPos = cc.p(self.nodes.Panel_help_me_effect:getPosition())
	self.nodes.Panel_help_other_effect.initPos = cc.p(self.nodes.Panel_help_other_effect:getPosition())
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
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			if g_language == 'en' then
				self.nodes.Text_ff:setString('X1 '..g_getStrById(3226))
			elseif g_language == 'fr' or g_language == 'gr' then
				self.nodes.Text_ff:setString('X1')
			end
		else
			self.nodes.Text_ff:setString(g_getStrById(764))
		end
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
		g_seekWidgetByName(v, 'LoadingBar_artifact'):setPercent(0)	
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
	self:initFightDueldisk()
end

--战斗决斗盘
function UIFight:initFightDueldisk()
	if g_is_ios_check then
		return
	end
	self.isinitFightDueldisk = true
	self.dueldisk = {}
	local setduelslill = function(nodes, skill, level)
		for i=1,4 do
			local Panel_duel = g_seekWidgetByName(nodes, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
			local Image_lock = g_seekWidgetByName(Panel_duel, 'Image_lock')
			local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
			local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
			local Panel_duel_use_effect = g_seekWidgetByName(Panel_duel, 'Panel_duel_use_effect')
			local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
			local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
			local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
			Panel_duel.skillid = nil
			Text_last_num:setString('')
			if level >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
				if skill[i] and skill[i] > 0 then
					Panel_duel.skillid = skill[i]
					g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", skill[i], 'Icon')..'.png', self)
					Image_duel_skill:show()
					Image_class:show()
					Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", skill[i], 'Quality') .. ".png",1)
					Text_class_num:setString(g_tab("TAB_Skill", skill[i], 'Level'))
				else
					Image_duel_skill:hide()
				end
				Image_lock:hide()
				Image_black:hide()
			else
				Image_lock:show()
				Image_black:show()
				Image_duel_skill:hide()
			end
		end
	end
	self.nodes.Panel_my_duel:hide()
	self.nodes.Panel_my_duel:setTouchEnabled(false)
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 6 then
			self.dueldisk.my = {}
			self.dueldisk.my.id = v.id
			self.dueldisk.my.dueldisk = Dueldisk:create({isFlipX = 1, fightUI = self, Image_help = self.nodes.Image_help_my, configid = v.configid, round = self.roundIndex })
			self.dueldisk.my.dueldisk:addTo(self.nodes.Image_help_my)
			setduelslill(self.nodes.Panel_my_duel, v.skill, v.level)
			self.nodes.Panel_my_duel:show()
		end
	end
	self.nodes.Panel_enemy_duel:hide()
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 6 then
			self.dueldisk.other = {}
			self.dueldisk.other.id = v.id
			self.dueldisk.other.dueldisk = Dueldisk:create({isFlipX = -1, fightUI = self, Image_help = self.nodes.Image_help_other, configid = v.configid, round = self.roundIndex })
			self.dueldisk.other.dueldisk:addTo(self.nodes.Image_help_other)
			setduelslill(self.nodes.Panel_enemy_duel, v.skill, v.level)
			self.nodes.Panel_enemy_duel:show()
		end
	end
end

function UIFight:initFightReliefer()
	local atkwarrior = nil
	local defwarrior = nil
	local atkMac = nil
	local defMac = nil
	self.atkMacStar = nil
	self.defMacStar = nil
	if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
		self.atkMacStar = 0
		self.defMacStar = 0
	end	
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 5 then
			atkwarrior = v
		end
		if v.wtype == 7 then
			atkMac = v
			self.atkMacStar = v.star
		end
	end
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 5 then
			defwarrior = v
		end
		if v.wtype == 7 then
			defMac = v
			self.defMacStar = v.star
		end
	end
	if atkMac then
		self.atkMacStar = atkMac.star
	end	
	if defMac then
		self.defMacStar = defMac.star
	end
	local clearNodesFunc = function(clearNodes)
		for i,v in ipairs(clearNodes) do
			v:hide()
			v:stopAllActions()
			v:removeAllChildren()
			v.effect = nil
		end
	end
	local setfightModel = function(Panel_hero, isFlipX, warrior, Panel_effect,macData)
		Panel_hero:removeAllChildren()
		if warrior then
			local hero = Hero:create({heroData = warrior,isFlipX = isFlipX,parentPos = cc.p(Panel_hero:getPosition()),initOrder = 0,fightUI = self})
			hero:setPosition(Panel_hero:getContentSize().width/2,0)
			hero:addTo(Panel_hero)
			Panel_hero.hero = hero
			Panel_hero.id = warrior.id
			hero:initFightData({max_hp = warrior.max_hp,curr_hp = warrior.curr_hp,level = warrior.lv,configid = warrior.configid, position = 0})
			hero:hidePanelTitle()
			if g_tab("TAB_Hero", warrior.configid, 'SpecialCase') == 1 then
				hero:helperholdon()
			end
			Panel_hero:setTouchEnabled(false)
			Panel_hero:show()
			Panel_hero:setPosition(Panel_hero.initPos)
			Panel_hero.initLocalZOrder = 0
		end	
		dump(macData)
		if macData or (self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000) then
			local data = nil
			if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
				data = supportVehicleCache.getSupportVehicleReformLv(0)
			else
				data = supportVehicleCache.getSupportVehicleReformLv(macData.star)	
			end
			dump(data)
			local GameEffect = GameEffect.createEffect(self,4,data.ModelID,nil,function(event)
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
			GameEffect:setScaleX(0.4 * isFlipX)
			GameEffect:setScaleY(0.4)
			Panel_effect:setTouchEnabled(false)
			Panel_effect:show()
			-- Panel_effect:setPosition(Panel_effect.initPos)
			Panel_effect.effect = GameEffect
			
		end	
		for i,v in ipairs({Panel_effect, Panel_hero}) do
			v:setScale(1)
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
	if atkwarrior or atkMac  then
		clearNodesFunc({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_me_effect})
		setfightModel(self.nodes.Panel_help_me_hero, 1, atkwarrior, self.nodes.Panel_help_me_effect,atkMac)
		if self.nodes.Panel_help_me_effect.effect and not atkwarrior then
			self:remReddot(self.nodes.Panel_help_me_hero)
			self.nodes.Panel_help_me_hero:hide()
			self.nodes.Panel_help_me_hero:removeAllChildren()
			for i,v in ipairs({self.nodes.Panel_help_me_effect, self.nodes.Panel_help_me_hero}) do
				v:stopAllActions()
			end
			self.nodes.Panel_help_me_effect:runAction(
				cc.Sequence:create(
					cc.MoveTo:create(0.5, cc.p(-100, self.nodes.Panel_help_me_effect.initPos.y)),
					cc.CallFunc:create(function ()
						self.nodes.Panel_help_me_effect.effect = nil
						self.nodes.Panel_help_me_effect:hide()
						self.nodes.Panel_help_me_effect:removeAllChildren()
					end)
				)
			)
		end	
		-- self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my:getPositionX() + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
	end
	if defwarrior or defMac then
		clearNodesFunc({self.nodes.Panel_help_other_hero, self.nodes.Panel_help_other_effect})
		setfightModel(self.nodes.Panel_help_other_hero, -1, defwarrior, self.nodes.Panel_help_other_effect,defMac)
		if self.nodes.Panel_help_other_effect.effect and not defwarrior  then
			self.nodes.Panel_help_other_hero:hide()
			self.nodes.Panel_help_other_hero:removeAllChildren()
			for i,v in ipairs({self.nodes.Panel_help_other_effect, self.nodes.Panel_help_other_hero}) do
				v:stopAllActions()
			end
			self.nodes.Panel_help_other_effect:runAction(
				cc.Sequence:create(
					cc.MoveTo:create(0.5, cc.p(display.width+100, self.nodes.Panel_help_other_effect.initPos.y)),
					cc.CallFunc:create(function ()
						self.nodes.Panel_help_other_effect.effect = nil
						self.nodes.Panel_help_other_effect:hide()
						self.nodes.Panel_help_other_effect:removeAllChildren()
					end)
				)
			)
		end	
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
			print(debug.traceback())
			print(v.configid)
			local showurl = 'res/icon/Support/support_line_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			g_loadTextureByCode(g_seekWidgetByName(self.nodes.Image_help_my,"Image_support"), showurl,self)
			
		end
	end
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 3 then
			self.nodes.Image_help_other:show()
			self.hearten.other = {}
			self.hearten.other.id = v.id
			self.hearten.other.hearten = Hearten:create({isFlipX = -1, fightUI = self, Image_help = self.nodes.Image_help_other, configid = v.configid, round = self.roundIndex })
			self.hearten.other.hearten:addTo(self.nodes.Image_help_other)
			
			local showurl = 'res/icon/Support/support_line_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			g_loadTextureByCode(g_seekWidgetByName(self.nodes.Image_help_other,"Image_support"), showurl,self)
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
	if self.bigmovenew and self.bigmovenew.close then
		self.bigmovenew:close()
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
	local Image_camp_frame = g_seekWidgetByName(self.Image_myline, 'Image_camp_frame')
	if self.left7RaceNum and self.left7RaceNum > 0 then
		Image_camp_frame:show()
		g_loadTextureByCode(self.nodes.Image_foeline_camp, "res/icon/Race/race_frame_" .. self.left7RaceNum .. ".png",self)
	else
		Image_camp_frame:hide()
	end
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	if self.left7RaceNum and self.left7RaceNum > 0 and imageid == 99 then
		imageurl = "res/icon/Race/race_27.png"
	end
	g_loadTextureByCode(self.nodes.Image_my_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_num_', 'Text_line_title_', imageid)
	local imageid = self:getFormationImageOther()
	local Image_camp_frame = g_seekWidgetByName(self.Image_foeline, 'Image_camp_frame')
	if self.right7RaceNum and self.right7RaceNum > 0 then
		Image_camp_frame:show()
		g_loadTextureByCode(self.nodes.Image_foeline_camp, "res/icon/Race/race_frame_" .. self.right7RaceNum .. ".png",self)
	else
		Image_camp_frame:hide()
	end
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	if self.right7RaceNum and self.right7RaceNum > 0 and imageid == 99 then
		imageurl = "res/icon/Race/race_27.png"
	end
	g_loadTextureByCode(self.nodes.Image_foeline_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_other_', 'Text_line_other_', imageid)
	self:drawMessage()
end

function UIFight:drawRaceActiveNum(Image_line_num_, Text_line_title_, imageid)
	local linepos = {}
	self.formationindex = self.formationindex or 1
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
	local defname = ''
	if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") or FAXINGNAME == "xmttw2" or FAXINGNAME == "xmttw" or FAXINGNAME == "obt" then
		if self.battleData.goundid == GameConst.FIGHT_TYPE_10000 then
			for i,v in ipairs(self.battleData.notes) do
				if v.atk == 0 then
					local tabName = "TAB_Monster"
					if table.indexOf(self.raceFightGround,self._type ) then
						tabName = "TAB_MonsterEX"
					end	
					defname = g_tab(tabName,v.configid,"s_Name")
					break
				end
			end
		end
	else
		defname = self.battleData.def.name
	end
	Text_foename:setString(defname)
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
				 if race == 7 then
				 	self.right7RaceNum = raceNum
					raceNum = 0
				end
			else
				 raceNum = self:getRaceNumLift(race)
				 if race == 7 then
				 	self.left7RaceNum = raceNum
					raceNum = 0
				end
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
				local tabName = "TAB_Monster"
				if table.indexOf(self.raceFightGround,self._type ) then
					tabName = "TAB_MonsterEX"
				end	
				HeroRace = g_tab(tabName,v.configid,"HeroRace")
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
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			if g_language == 'en' then
				self.nodes.Text_ff:setString('X1 '..g_getStrById(3226))
			elseif g_language == 'fr' or g_language == 'gr' then
				self.nodes.Text_ff:setString('X1')
			end
		else
			self.nodes.Text_ff:setString(g_getStrById(764))
		end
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
		self:delayFunc(function()
			self:closeUI()
		end,1)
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
		

		local func = function (  )
			self.Panel_fight_black:hide()
			for i=1,18 do
				self.Panel_heros[i] = g_seekWidgetByName(self._root,"Panel_hero_"..i)
				if self.Panel_heros[i].hero and self.Panel_heros[i].hero.addAidEffect then
					self.Panel_heros[i].hero:addAidEffect()
				end
			end
			self:setWeaponRound()
			g_seekWidgetByName(self.nodes.Panel_artifact_my,"LoadingBar_artifact"):show()
			g_seekWidgetByName(self.nodes.Panel_artifact_my,"Image_9"):show()
			if self.nowActiondata.atype == 4 then --血量同步
				self:heroSyncHp()
			else
				self:heroUseSkill()
			end
		end
		local atkMac = self.atkMacStar
		local defMac = self.defMacStar
		dump(defMac)
		dump(atkMac)
		print(defMac,atkMac)
		self.Panel_fight_black:show()
		if atkMac == 0 then
			atkMac = nil
		end	
		if defMac == 0 then
			defMac = nil
		end	
		if atkMac then
			local atkData = supportVehicleCache.getSupportVehicleReformLv(atkMac)
			local defData = {}
			local effect  = GameEffect.createEffect(self,4,241,nil,function (  )
				func()	
			end,true,false)
			effect:addTo(self.nodes.Panel_up_effect_layer, 999)
			effect:setPosition(self.nodes.Panel_up_effect_layer:getContentSize().width/2 - 200,self.nodes.Panel_up_effect_layer:getContentSize().height/2 + 400)
			effect:setAnimation(0,"animation_"..atkData.Animation,false)
		end
		if defMac  then
			defData = supportVehicleCache.getSupportVehicleReformLv(defMac)
			local effect  = GameEffect.createEffect(self,4,241,nil,function (  )
				if not atkMac then
					func()
				end
			end,true,false)
			effect:setScaleX(-1)
			effect:addTo(self.nodes.Panel_up_effect_layer, 999)
			effect:setPosition(self.nodes.Panel_up_effect_layer:getContentSize().width/2 + 200,self.nodes.Panel_up_effect_layer:getContentSize().height/2 + 400)
			effect:setAnimation(0,"animation_"..defData.Animation,false)
		end

		if not defMac and not atkMac then
			func()
		end	
	else
		self:setWeaponRound()
		if self.nowActiondata.atype == 4 then --血量同步
			self:heroSyncHp()
		else
			self:heroUseSkill()
		end	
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
		local num = {3,4,1,2}
		local helps = {self.nodes.Image_help_my, self.nodes.Image_help_other}
		for i,v in ipairs(helps) do
			if v:isVisible() then
				local circle = (self.roundIndex % 4)
				if circle == 0 then
					circle = 4
				end
				local nums = num[circle]
				-- if circle == 1 then
				-- 	nums = 4
				-- else
				-- 	nums = circle - 1
				-- end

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
		self:dueldiskSkilling(true)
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

	if self.warriorType == 2 then --神器
		local round = self.battleData.round[self.roundIndex]
		if round and round.warrior then
			for i,warrior in ipairs(round.warrior) do
				if warrior.id == self.nowActiondata.costerid then
					if warrior.skinid > 0 then
						local IconMini = g_tab("TAB_ArtifactTrans", warrior.skinid).IconMini
						if IconMini then
							name = g_tab("TAB_ArtifactTrans", warrior.skinid).s_TransName
							g_loadTextureByCode(self.Image_skill_icon,"res/icon/Magic/magic_"..IconMini..".png",self)
						end
					else
						local artifact =g_tab("TAB_Artifact", warrior.configid)
						if artifact and artifact.Icon then
							g_loadTextureByCode(self.Image_skill_icon,"res/icon/Magic/magic_"..artifact.Icon..".png",self)	
						end
					end
					break
				end
			end
		end
	elseif self.warriorType == 3 then --美人
		local round = self.battleData.round[self.roundIndex]
		if round and round.warrior then
			for i,warrior in ipairs(round.warrior) do
				if warrior.id == self.nowActiondata.costerid then
					g_loadTextureByCode(self.Image_skill_icon,"res/icon/Support/support_head_"..g_tab('TAB_Hearten', warrior.configid, 'Icon')..".png",self)
					break
				end
			end
		end
	elseif self.warriorType == 6 then --决斗盘
		local localcard = g_tab('TAB_DuelCard', g_tab('TAB_EffectPerfor', self.PerforID, 'CardId'))
		g_loadTextureByCode(self.Image_skill_icon,'res/icon/UIDuelCard/duelcard_role_'..g_tab('TAB_Item', localcard.Item, 'Icon')..'.png', self)
	else
		local Icon = nil
		local heroPosition = self.nowActiondata.position
		local hero = self.Panel_heros[heroPosition].hero
		local round = self.battleData.round[self.roundIndex]
		for i,warrior in ipairs(round.warrior) do
			if warrior.id == self.nowActiondata.costerid then
				if warrior.wtype == 4 then
					local tabName = "TAB_Monster"
					if table.indexOf(self.raceFightGround,self._type ) then
						tabName = "TAB_MonsterEX"
					elseif self._type == GameConst.FIGHT_TYPE_19000 then
						tabName = "TAB_MonsterEX"
					end	
					Icon = g_tab(tabName,hero.heroData.configid,"Icon")
				else
					local baseinfo = LocalData.getHeroBaseInfo(hero.heroData.configid,hero.heroData.star)
					if not baseinfo then
						print('hero.heroData.configid,hero.heroData.star', hero.heroData.configid, hero.heroData.star)
					else
						Icon = baseinfo.Icon
					end
					if hero.heroData.skinid and hero.heroData.skinid > 0 then
						Icon = Icon..g_tab("TAB_Skin", hero.heroData.skinid, 's_ModelId')
					end
				end
			end
		end
		if Icon then
			g_loadTextureByCode(self.Image_skill_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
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
		if hero and hero.syncHp then
			hero:syncHp(v.curr_hp)
		end
		if hero and hero.changeBuff then
			hero:changeBuff(v.buffer,1,1)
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
	if (PerforID == 1001 or PerforID == 1002) and self.Panel_heros[self.nowActiondata.position].hero then   --暴击追击 使用每个英雄各自的普攻

		local configid = self.Panel_heros[self.nowActiondata.position].hero.heroData.configid
		local tempPerforID  = configid .. "010"   
		if table.indexOf(self.Panel_heros[self.nowActiondata.position].hero.specialBuffType, GameConst.BUFFER.TYPE_108) then
			tempPerforID = configid .. "610"
		end
		if g_tab('TAB_EffectPerfor',tonumber(tempPerforID)) then
			PerforID = tonumber(tempPerforID)
		end
	end
	PerforID = tonumber(PerforID)
	self.PerforID = tonumber(PerforID)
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
									hero:changeBuff(m.buffer,1,1)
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
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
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
					print('--needmoveback--', needmoveback)
					if preActiondata ~= nil and preActiondata.position == self.nowActiondata.position and #preActiondata.target > 0 and preActiondata.target[1].position == toPos then --不位移
						local preNeedmove  =  g_tab('TAB_EffectPerfor', g_tab('TAB_Effect', preActiondata.configid, 'PerforID'),"WhetherMove")
						if effectPfoData.WhetherMove == preNeedmove then
							hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
						else
							if hero.isNeedMove == 0 then  
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						end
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
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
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
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
			end
		else
			self:camareMove()
			if self.hearten.my and self.nowActiondata.costerid == self.hearten.my.id then
				self.hearten.my.hearten:attack(g_tab('TAB_EffectPerfor', PerforID, 'ActionType'), false, 0, 0)
			elseif self.hearten.other and self.nowActiondata.costerid == self.hearten.other.id then
				self.hearten.other.hearten:attack(g_tab('TAB_EffectPerfor', PerforID, 'ActionType'), false, 0, 0)
			end
		end
	elseif self.warriorType == 6 then --决斗盘
		print(self.__cname, debug.getinfo(1).currentline, '[Dueldisk]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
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
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
			end
		else
			self:camareMove()
			self:showBigSkillAction()
			local left
			local flipx = 1
			if self.dueldisk.my and self.nowActiondata.costerid == self.dueldisk.my.id then
				left = true
				self.nowAttkCard = self.dueldisk.my.dueldisk --:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
			elseif self.dueldisk.other and self.nowActiondata.costerid == self.dueldisk.other.id then
				self.nowAttkCard = self.dueldisk.other.dueldisk --:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
				flipx = -1
			end
			local Panel_duelcard = self.nodes.Panel_duelcard:clone()
			local localcard = g_tab('TAB_DuelCard', g_tab('TAB_EffectPerfor', self.PerforID, 'CardId'))
			local Image_card_bg = g_seekWidgetByName(Panel_duelcard, 'Image_card_bg')
			local Image_rate = g_seekWidgetByName(Panel_duelcard, 'Image_rate')
			g_loadTextureByCode(Image_rate,"res/icon/UIDuelCard/duelcard_rank_"..localcard.Quality..".png",self)
			g_loadTextureByCode(Image_card_bg, 'res/icon/UIDuelCard/duelcard_'..localcard.Quality..'.png', self)
			local Image_card_role = g_seekWidgetByName(Panel_duelcard, 'Image_card_role')
			g_loadTextureByCode(Image_card_role, 'res/icon/UIDuelCard/duelcard_role_'..g_tab('TAB_Item', localcard.Item, 'Icon')..'.png', self)
			local Text_card_name = g_seekWidgetByName(Panel_duelcard, 'Text_card_name')
			Text_card_name:setString(g_tab('TAB_Item', localcard.Item, 's_Name'))
			if localcard.NameType == 1 then
				Text_card_name:setFontSize(16)
			end
			local Panel_duel_card_effect = g_seekWidgetByName(Panel_duelcard, 'Panel_duel_card_effect')
			if localcard.Quality >= 5 then
			 	-- local effect  = GameEffect.createEffect(self,4,193,nil,nil,false,false)
		   --      effect:addTo(Panel_duel_card_effect)
		   --      effect:setPosition(Panel_duel_card_effect:getContentSize().width/2,Panel_duel_card_effect:getContentSize().height/2 )
		   --      effect:setAnimation(0,"animation_2",true) 
			end
			local Panel_card_star = g_seekWidgetByName(Panel_duelcard, 'Panel_card_star')
			for i,v in ipairs(Panel_card_star:getChildren()) do
				if i <= localcard.Star then
					v:show()
				else
					v:hide()
				end
			end
			local Text_card_des = g_seekWidgetByName(Panel_duelcard, 'Text_card_des')
			Text_card_des:setString(string.format(g_getStrById(3391), localcard.s_Features))
			-- for i,v in ipairs(localcard.u_Skill) do
			-- 	if v[1] == 1 then
			-- 		Text_card_des:setString(g_getStrById(250)..':' ..g_tab("TAB_Skill", v[2], 's_Name'))
			-- 	end
			-- end
			local Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_my_card')
			if not left then
				Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_enemy_card')
			end
			if not Panel_my_card.initpos then
				Panel_my_card.initpos = cc.p(Panel_my_card:getPosition())
			end
			Panel_my_card:removeAllChildren()
			Panel_duelcard:setPosition(cc.p(0,0))
			Panel_my_card:addChild(Panel_duelcard)
			self.nodes.Panel_dueldisk:show()

			local framerates = 24
			local deldiskPlayer = function(_panel_my_card)
				local farame1 = 3
				local sp1 = cc.Spawn:create(
				            cc.ScaleTo:create(farame1/framerates, 0.4),
				            -- cc.SkewTo:create(farame1/60, 120, 120),
				            cc.MoveBy:create(farame1/framerates, cc.p(-13*flipx, 195)) --228:169  215:364  190:750 190:700
				        )
				local farame2 = 5
				local sp2 = cc.Spawn:create(
				            cc.ScaleTo:create(farame2/framerates, 1),
				            -- cc.SkewTo:create(farame2/60, 360, 360), 
				            cc.MoveBy:create(farame2/framerates, cc.p(-25*flipx, 386))
				        )
				local farame3 = 9
				local sp3 = cc.Spawn:create(
				            cc.MoveBy:create(farame3/framerates, cc.p(0, -50))
				        )
				local farame4 = 4
				local sp4 = cc.Spawn:create(
				            cc.ScaleTo:create(farame4/framerates, 0.2),
				            cc.FadeOut:create(farame4/framerates)
				        )
				_panel_my_card:setScale(0.1)
				_panel_my_card:setRotationSkewX(0)
				_panel_my_card:setRotationSkewY(0)
				_panel_my_card:setRotation(0)
				_panel_my_card:setPosition(_panel_my_card.initpos)
				_panel_my_card:runAction(
				    cc.Spawn:create(
				        cc.FadeIn:create((farame1 + farame2)/framerates),
				        cc.Sequence:create(sp1, sp2, sp3, sp4, cc.CallFunc:create(function ()
				        	self.nowAttkCard:attack()
				    	end))
				    )
				)
			end

			deldiskPlayer(Panel_my_card)
			-- if left then
			-- 	print('决斗盘界面动画 my_card_action')
			-- 	self._actions:play("my_card_action",false)
			-- else
			-- 	print('决斗盘界面动画 enemy_card_action')
			-- 	self._actions:play("enemy_card_action",false)
			-- end
			self:dueldiskSkilling(nil, left)
		end
	elseif warriorType == 5 then --援军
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
							location.hero.linkbcontinue = function()
								location.hero:holdon()
								self:nextBegin()
							end
							location.hero:linkb()
							location:show()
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
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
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
				local relieferactor
				for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
					if v.id and v.id == self.nowActiondata.costerid then
						relieferactor = v
					end
				end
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
				elseif relieferactor and g_tab('TAB_Hero', relieferactor.hero.heroData.configid, 'SpecialCase') == 1 then
					relieferactor.hero:helperskill()
					relieferactor.hero.heroData.skinid = skinid
					relieferactor.hero.heroData.wtype  = warriorType
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_2 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				else
					self:nextBegin()
				end
			end
		end
	end
end

--帧事件回调监听 
function UIFight:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
   	if eventName == 'duel_end_1' or eventName == 'duel_end_2' then
		print('决斗盘界面动画 finish')
		self.nowAttkCard:attack()
    end
end

function UIFight:dueldiskSkilling(round, left)
	if g_is_ios_check then
		return
	end
	if not round and self.warriorType == 6 then
		local panel_duel = self.nodes.Panel_enemy_duel
		if left then
			panel_duel = self.nodes.Panel_my_duel
		end
		local skillindex
		for i=1,4 do
			local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
			local Panel_duel_use_effect = g_seekWidgetByName(my_duel, 'Panel_duel_use_effect')
			local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
			if my_duel.skillid and my_duel.skillid == self.nowActiondata.skillid then
				Panel_duel_use_effect:removeAllChildren()
			 	local effect  = GameEffect.createEffect(self,4,39,nil,function()
			 		Image_black:show()
			 		Text_last_num:setString('3')
			 	end)
			 	skillindex = i
		        effect:addTo(Panel_duel_use_effect)
		        effect:setPosition(Panel_duel_use_effect:getContentSize().width/2,Panel_duel_use_effect:getContentSize().height/2 )
	            effect:setAnimation(0,"animation",true)
				Image_black:hide()
				break
			end
		end
		if skillindex then
			for i=1,4 do
				local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
				local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
				local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
				Text_last_num:setString('')
				if my_duel.skillid then
					if i < skillindex then
						if i + (4 - skillindex) - 1 == 0 then
							Image_black:hide()
							Text_last_num:setString('')
						else
							Image_black:show()
							Text_last_num:setString(tostring(i + (4 - skillindex) - 1))
						end
					elseif i == 1 + skillindex then
						Image_black:hide()
						Text_last_num:setString('')
					elseif i > 1 + skillindex then
						if self.roundIndex <= 4 then
							Image_black:hide()
							Text_last_num:setString('')
						else
							Image_black:show()
							Text_last_num:setString(i-skillindex - 1)
						end
					end
					dump(Text_last_num:getString())
				end
			end
		end
	end
	if round then
		for m,panel_duel in ipairs({self.nodes.Panel_my_duel, self.nodes.Panel_enemy_duel}) do
			local curindex = self.roundIndex % 4
			if curindex == 0 then
				curindex = 4
			end
			local skillindex = curindex
			local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..curindex)
			if my_duel.skillid then
			else
				for i=1,4 do
					local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
					local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
					local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
					Text_last_num:setString('')
					if my_duel.skillid then
						if i < skillindex then
							if i + (4 - skillindex) - 1 == 0 then
								Image_black:hide()
								Text_last_num:setString('')
							else
								Image_black:show()
								Text_last_num:setString(tostring(i + (4 - skillindex) - 1))
							end
						elseif i == 1 + skillindex then
							Image_black:hide()
							Text_last_num:setString('')
						elseif i > 1 + skillindex then
							if self.roundIndex <= 4 then
								Image_black:hide()
								Text_last_num:setString('')
							else
								Image_black:show()
								Text_last_num:setString(i-skillindex - 1)
							end
						end
					end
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
			if data.atype ~= 4 and data.configid > 0 and #data.target > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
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
				if data.atype ~= 4 and data.configid > 0 and #data.target > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
					nextdata = fireData[1]
					break
				end
			end
		end
	end
	if nowdata.position == nextdata.position and tonumber( g_tab('TAB_EffectPerfor', g_tab("TAB_Effect", nextdata.configid, 'PerforID'), 'StartEffectType')) == 10  then
		return true
	end
	if nowdata.position == nextdata.position then
		return g_tab('TAB_EffectPerfor', g_tab("TAB_Effect", nextdata.configid, 'PerforID'), 'WhetherMove') ~= 0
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
	if self.warriorType == 5 then
		local helpeffect = {self.nodes.Panel_help_me_effect, self.nodes.Panel_help_other_effect}
		for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
			if v.id and v.id == self.nowActiondata.costerid then
			elseif v.hero then
				if black then
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"open_black",true)
					end
					if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
						v.hero:helperblack()
					else
						v.hero:black()
					end
				else
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"holdon",true)
					end
					if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
						v.hero:helperholdon()
					else
						v.hero:holdon()
					end
				end
			end
		end
	else
		local helpeffect = {self.nodes.Panel_help_me_effect, self.nodes.Panel_help_other_effect}
		for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
			if v.hero and v.hero.heroData then
				if black then
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"open_black",true)
					end
					if v.hero.heroData then
						if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
							v.hero:helperblack()
						else
							v.hero:black()
						end
					end
				else
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"holdon",true)
					end
					if v.hero.heroData then
						if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
							v.hero:helperholdon()
						else
							v.hero:holdon()
						end
					end
				end
			end
		end
	end
end

function UIFight:camareMove( ... )
	self.Panel_heroAll = self.Panel_heroAll or self._root
	local effectpfoid = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	local Camera = g_tab("TAB_EffectPerfor",self.PerforID,"Camera")
	local Dark = g_tab("TAB_EffectPerfor",self.PerforID,"Dark")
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