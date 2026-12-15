local UITheFirst = class("UITheFirst",UIBase)

function UITheFirst:onInit()
	self.csbPath = "res/ccs/UITheFirst.csb"
	self:createNode()
	self.combat = g_openDlgWithNameMore("UICombat",DlgManager._touchLayer, {_type = GameConst.FIGHT_TYPE_1001} )
	self.bigmove = g_openDlgWithNameMore("UIBigMove",DlgManager._touchLayer):hide()
	self.Image_map = g_seekWidgetByName(self._root,"Image_map")
	self.Text_round_num = g_seekWidgetByName(self._root,"Text_round_num")
	-- g_loadTextureByCode(self.Image_map, 'res/images/UITheFirst/fight_bg_'..g_tab('TAB_FightGround', GameConst.FIGHT_TYPE_1001, 'Ground')..'.png')
	g_fight_effect_play = g_fight_effect_play or {}

	self.nodes.Panel_message:hide()
	self.nodes.Button_ff:hide()
	self.nodes.Button_skip:hide()
	self.nodes.Image_round:hide()
	self.nodes.Button_buff:hide()

	self._speedBtn =  ccui.Button:create( g_getdecode("res/icon/UIMain/first_jump.png"),g_getdecode("res/icon/UIMain/first_jump.png"),g_getdecode("res/icon/UIMain/first_jump.png") )
	self._speedBtn:setPosition( display.width - 130 , display.height-100 )
	self._speedBtn:setAnchorPoint(cc.p(0.5,0.5))
	self._speedBtn:setZOrder(100)
	self._speedBtn:addTouchEventListener(function(sender,type)
		self:delayFunc(function ()
			g_sdk_uploadDatasByServer('jump_move')
			self:closeUI()
			g_closeDlgWithName("UILoginMain")
			g_openDlgWithName("UIRole", DlgManager._border)
		end)
	end)
	self._speedBtn:addTo(self.nodes.Panel_root1)
	self._speedBtn:setZOrder(50)
	self._speedBtn:hide()

	for i=1,18 do
		if self.nodes['Image_hero_line_'..i] then
			self.nodes['Image_hero_line_'..i]:hide()
		end
	end
	g_sdk_uploadDatasByServer('start_move')
	for i,v in ipairs(g_tabSrc('TAB_FirstFightPlay')) do
		self.maxBattleId = v.Battle_id
		self.maxStoryGroup_id = v.StoryGroup_id
	end
	self.battleId = self._args.battleId
	self:runView()
	AudioUtils.playMusic('fight')
end

function UITheFirst:runView()
	self.playSpeedScale = {1,1.2,1.5}
	self.playSpeed = 1
	self.roundIndex = 1
	self.fireindex = 1
	self.actionindex = 1
	self._changeround = 1
	self.rolereadyState = 0
	self:formatBattleData()
	self:initHeros()
end

function UITheFirst:formatBattleData()
	self.battleData = {}
	for i,v in ipairs(g_tabSrc('TAB_FirstFightPlay')) do
		if v.Battle_id == self.battleId then
			table.insert(self.battleData, v)
		end
	end
	self.heroData = {}
	for i,v in ipairs(g_tabSrc('TAB_FirstFightHero')) do
		if v.BattleId == self.battleId then
			table.insert(self.heroData, v)
		end
	end
end

function UITheFirst:initHeros( ... )
	self.Panel_enemy_fronts = {
		g_seekWidgetByName(self._root,"Panel_enemy_front_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_front_2"),
	}
	self.Panel_enemy_centers = {
		g_seekWidgetByName(self._root,"Panel_enemy_center_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_center_2")
	}
	self.Panel_center = g_seekWidgetByName(self._root,"Panel_center")
	self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show"):hide()
	self.Panel_skill_stat_effect = g_seekWidgetByName(self._root,"Panel_skill_stat_effect")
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
		self.Panel_heros[i]:removeAllChildren()
		self.Panel_heros[i].hero = nil
		self.Panel_heros[i].Position = i
	end
	self.weapons = {g_seekWidgetByName(self._root,"Panel_artifact_my"), g_seekWidgetByName(self._root,"Panel_artifact_enemies")}
	for i,v in ipairs(self.weapons) do
		g_seekWidgetByName(v, 'Panel_artifact_effect'):removeAllChildren()
		v.weapon = nil
		v:hide()
	end
	local dataindex = 1
	for i,v in ipairs(self.heroData) do
		if v.Position >=1 and v.Position <= 9 then
			local panel = self.Panel_heros[v.Position]
			local hero = UIFirstHero:create({heroData = {position = v.Position, configid = v.ConfigId, star = g_tab('TAB_Hero', v.ConfigId, 'InitialStar'), max_hp = v.HeroHp, curr_hp = v.HeroHp, level = v.HeroLv},isFlipX = 1,parentPos = cc.p(panel:getPosition()),initOrder = v.Position*10,fightUI = self})
			panel.Isinit = v.Isinit
			panel.hero = hero
			hero:setPosition(panel:getContentSize().width/2,0)
			hero:addTo(panel)
			hero.dataindex = dataindex
			if v.Isinit == 0 then
				panel:hide()
				panel:setPositionX(-100)
			end
			dataindex = dataindex + 1
		elseif v.Position >= 10 and v.Position <= 18 then
			local panel = self.Panel_heros[v.Position]
			local hero = UIFirstHero:create({heroData = {position = v.Position, configid = v.ConfigId, star = g_tab('TAB_Hero', v.ConfigId, 'InitialStar'), max_hp = v.HeroHp, curr_hp = v.HeroHp, level = v.HeroLv},isFlipX = -1,parentPos = cc.p(panel:getPosition()),initOrder = (v.Position - 9)*10,fightUI = self})
			panel.Isinit = v.Isinit
			panel.hero = hero
			hero:setPosition(panel:getContentSize().width/2,0)
			hero:addTo(panel)
			hero.dataindex = dataindex
			if v.Isinit == 0 then
				panel:hide()
				panel:setPositionX(self.nodes.Panel_root1:getContentSize().width + 100)
			end
			dataindex = dataindex + 1
		elseif v.Position == 0 then --左神器
			local Panel_artifact = self.nodes.Panel_artifact_my
			local Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
			Panel_artifact_effect:removeAllChildren()
			local weapon = UIFirstWeapon:create({isFlipX = 1, fightUI = self, Panel_artifact = self.nodes.Panel_artifact_my, configid = v.ConfigId, round = self.roundIndex })
			weapon:setPosition(Panel_artifact_effect:getContentSize().width/2,0)
			weapon:addTo(Panel_artifact_effect)
			Panel_artifact:show()
			Panel_artifact.weapon = weapon
			Panel_artifact.Position = v.Position
		elseif v.Position == 100 then --右神器
			local Panel_artifact = self.nodes.Panel_artifact_enemies
			local Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
			Panel_artifact_effect:removeAllChildren()
			local weapon = UIFirstWeapon:create({isFlipX = -1, fightUI = self, Panel_artifact = self.nodes.Panel_artifact_enemies, configid = v.ConfigId, round = self.roundIndex })
			weapon:setPosition(Panel_artifact_effect:getContentSize().width/2,0)
			weapon:addTo(Panel_artifact_effect)
			Panel_artifact:show()
			Panel_artifact.weapon = weapon
			Panel_artifact.Position = v.Position
		end
	end
	local artifact = {self.nodes.Panel_artifact_my, self.nodes.Panel_artifact_enemies}
	for i,v in ipairs(artifact) do
		for i_=1,3 do
			g_seekWidgetByName(v, 'Image_anger_'..i_):hide()
		end
	end
	self.Text_round_num:setString(self.roundIndex.."/"..self.battleData[#self.battleData].Round)
end

function UITheFirst:update()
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
		self.actionindex = 1
		self:heroRuntoScene()
	end
end

function UITheFirst:heroRuntoScene()
	self.endnum = 0
	self.totalnum = 0
	for i=1,18 do
		if self.Panel_heros[i].hero then
			if self.Panel_heros[i].Isinit == 0 then
				self.totalnum = self.totalnum + 1
				self.Panel_heros[i]:show()
				self.Panel_heros[i].hero:runTo(self.Panel_heros[i].Position, function()
					self:heroRuntoEnd()
				end, 0.2 + self.totalnum * 0.01)
			end
		end
	end
	if self.totalnum == 0 then
		self:fightBegin()
	end
end

function UITheFirst:heroRuntoEnd()
	self.endnum = self.endnum + 1
	if self.totalnum == self.endnum then
		self:fightBegin()
	end
end

function UITheFirst:fightBegin()
	self.nowActiondata = self.battleData[self.actionindex]
	if not self.nowActiondata then
		print("战斗结束")
		if self.battleId == self.maxBattleId then
			self:closeUI()
			return
		end
		self.battleId = self.battleId + 1
		self:runView()
		return
	end
	if self.roundIndex ~= self.nowActiondata.Round then
		self.roundIndex = self.nowActiondata.Round
	end
	self.nowSkillId = self.nowActiondata.Skill_id
	self.nowConfigId = self.nowActiondata.Effect_id
	self.Text_round_num:setString(self.roundIndex.."/"..self.battleData[#self.battleData].Round)
	if self.nowActiondata.StoryGroup_id > 0 then
		g_openDlgWithName('UIGuideFirst', DlgManager._border, {StoryType = 2, StoryGroup = self.nowActiondata.StoryGroup_id})
		if self.nowActiondata.StoryGroup_id == self.maxStoryGroup_id then
			g_manager:find('UIGuideFirst'):setBackBlack()
			self:closeUI()
			return
		end
	else
		if self.nowActiondata.Qipao_id > 0 then
			self:showQipao()
		else
			self:setWeaponRound()
			self:heroUseSkill()
		end
	end
	if self.battleId == 3 then
		self._speedBtn:show()
	end
end

function UITheFirst:showQipao()
	print('气跑了')
	local panel
	if self.nowActiondata.Position < 10 then
		panel = self.nodes.Panel_left
	else
		panel = self.nodes.Panel_right
	end
	panel:show()
	panel:setOpacity(255)
	local panelP = cc.p(self.Panel_heros[self.nowActiondata.Position]:getPosition())
	panel:setPosition(cc.p(panelP.x, panelP.y + 100))
	local Text_Event = g_seekWidgetByName(panel, 'Text_Event')
	Text_Event:setString(g_tab('TAB_FirstFightBubble', self.nowActiondata.Qipao_id, 's_Content'))
	local scaleMaxtime 		= 0.1
	local scalemintime 		= 0.1
	local maxScale 			= 1.01
	local minScale 			= 0.3
	local scaleDelaytime 	= 1
	local FadeOuttime 		= 0.1
    local scaleMax 			= cc.ScaleTo:create(scaleMaxtime,maxScale)
    local scaleMin 			= cc.ScaleTo:create(scalemintime,minScale)
    local scaleDelay 		= cc.DelayTime:create(scaleDelaytime)
    local hideCall 			= cc.CallFunc:create(function ()
    	panel:hide()
    	self:setWeaponRound()
		self:heroUseSkill()
	end)
	local seq = cc.Sequence:create(scaleMax,scaleDelay,scaleMin,hideCall)
	
	local scaleDelay1 = cc.DelayTime:create(scaleDelaytime + scaleMaxtime)
	local fadeOutCall 		= cc.CallFunc:create(function ()
		local fadeOut 	= cc.FadeOut:create(FadeOuttime)
		panel:runAction(fadeOut)
	end)
	local seq1 = cc.Sequence:create(scaleMax,scaleDelay,scaleMin,hideCall)

	local spa 	= cc.Spawn:create(seq,seq1)
	panel:runAction(spa)
end

function UITheFirst:setWeaponRound()
	if self._changeround ~= self.roundIndex then
		self._changeround = self.roundIndex
		for i=1,2 do
			if self.weapons[i].weapon then
				self.weapons[i].weapon:setRound(self.roundIndex)
			end
		end
	end
end

function UITheFirst:nextBegin()
	if g_manager:find('UIBuff') then -- 下次出手前更新上次状态
		g_manager:find('UIBuff'):updateAction(self.roundIndex, self.fireindex, self.actionindex)
	end
	self.actionindex = self.actionindex + 1
	self:delayFunc(function ()
		self:fightBegin()
	end,0.1)
end

function UITheFirst:closeUI()
	g_sdk_uploadDatasByServer('end_move')
	self:stopAllActions()
	self:closeView()
	self:close()
	AudioUtils.setMusicVolume(0.7)
end

function UITheFirst:closeView()
	if self.bigmove and self.bigmove.close then
		self.bigmove:close()
		self.bigmove = nil
	end
	if self.combat and self.combat.close then
		self.combat:close()
		self.combat = nil
	end
	if g_manager:find("UIBuff") then
		g_closeDlgWithName("UIBuff")
	end
	if g_manager:find("UIBuffShow") then
		g_closeDlgWithName("UIBuffShow")
	end
end

function UITheFirst:showBigSkillAction()
	local name = g_tab("TAB_Skill",self.nowSkillId,"s_Name")
	local _type = g_tab("TAB_Skill",self.nowSkillId,"Type")
	local Icon = g_tab("TAB_Skill",self.nowSkillId,"Icon")
	--print('[showBigSkillAction] _type:', _type, 'self.nowSkillId:', self.nowSkillId)
	if _type ~= 2 then
		return
	end

	local heroPosition = self.nowActiondata.Position
	local hero = self.Panel_heros[heroPosition].hero
	local Icon = nil
	--print("heroPosition",heroPosition)
	if not g_tab("TAB_Hero",hero.heroData.configid) then
		Icon = g_tab("TAB_Monster",hero.heroData.configid,"Icon")
	else
		Icon = LocalData.getHeroBaseInfo(hero.heroData.configid,hero.heroData.star).Icon
	end


	self.Panel_skill_show:show()
	local effect = GameEffect.createEffect(self,4,24)
	
	effect:setPosition(self.Panel_skill_stat_effect:getContentSize().width/2,self.Panel_skill_stat_effect:getContentSize().height/2)
	
	self.Text_skill_show_name:setString(name)
	effect:addTo(self.Panel_skill_stat_effect)
	local heroPosition = self.nowActiondata.Position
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

function UITheFirst:updateBeforHp()
	local index = 0
	if self.actionindex > 1 then
		local nowActiondata = self.battleData[self.actionindex - 1]
		for i=1,18 do
			local hero = self.Panel_heros[i].hero
			if hero then
				index = index + 1
				-- print(hero.curr_hp, self.nowActiondata.u_Hp[index], 'index:'..index, 'positin:'..i)
				hero.curr_hp = nowActiondata.u_Hp[index] 
			end
		end
	end
end

function UITheFirst:countTargetList()
	self.targetlist = {}
	self:updateBeforHp()
	local index = 0
	for i=1,18 do
		local hero = self.Panel_heros[i].hero
		if hero then
			index = index + 1
			-- print(hero.curr_hp, self.nowActiondata.u_Hp[index], 'index:'..index, 'positin:'..i)
			if hero.curr_hp ~= self.nowActiondata.u_Hp[index] then
				local buffData = {}
				for j,k in ipairs(self.nowActiondata.u_BuffId[index]) do
					local buff = {}
					buff.configid = k
					buff.layers = 1
					table.insert(buffData, buff)
				end
				table.insert(self.targetlist, {
					Position = i, 
					position = i, 
					off_hp = self.nowActiondata.u_Hp[index] - hero.curr_hp,
					strike = self.nowActiondata.u_Strike[index],
					buffer = buffData,
					buffshow = self.nowActiondata.u_BuffShow[index]
				})
			end
			if #self.nowActiondata.u_BuffId[index] > 0 then
				local buffData = {}
				for j,k in ipairs(self.nowActiondata.u_BuffId[index]) do
					local buff = {}
					buff.configid = k
					buff.layers = 1
					table.insert(buffData, buff)
				end
				dump(buffData)
				hero:changeBuff(buffData, 1, 1)
			end
		end
	end
end

function UITheFirst:heroUseSkill( ... )
	-- dump(self.nowActiondata)
	local Position = self.nowActiondata.Position
	local warriorType = 4  --1英雄 2神器 3精灵 4怪物
	if Position == 0 or Position == 100 then
		warriorType = 2
	end
	self:countTargetList()
	self.nowActiondata.target = self.targetlist

	local PerforID = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	print('PerforID:', PerforID, 'self.nowConfigId:', self.nowConfigId)
	if warriorType == 1 or warriorType == 4 then --英雄 怪物
		if PerforID == 0 then --只有跳字
		else
			local effectPfoData = g_tab('TAB_EffectPerfor', PerforID)
			local hero = self.Panel_heros[self.nowActiondata.Position].hero
			if #self.targetlist > 0 then
				local toPos = self.targetlist[1].Position
				hero.isNeedMove  = effectPfoData.WhetherMove  -- 0.原地  1.目标面前  2.敌方队伍前  3.敌方队伍中心  4.屏幕中心  5.己方队伍中心  6.列前方
				self.Panel_heros[self.nowActiondata.Position]:setLocalZOrder(self.Panel_heros[toPos].initLocalZOrder + 30)
				local preActiondata = nil
				if not effectPfoData then
					print('TAB_EffectPerfor 缺配置 id:', PerforID)
					return self:nextBegin()
				else
					print('Hero Attack ActionType:', effectPfoData.ActionType, 'NeedMove:', hero.isNeedMove, 'PreActiondata:', preActiondata)
				end
				if effectPfoData.Dark == 0 then
					self:showBigSkillAction()
				end
				local needmoveback = true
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
						print('技能开始')
						if hero.isNeedMove == 0 then
							hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
						else
							hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
						end
					end
				end
			else
				-- self:nextBegin()
				hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
			end
		end
	elseif warriorType == 2 then --神器
		for i=1,2 do
			if self.nowActiondata.Position == self.weapons[i].Position then
				-- self:showBigSkillAction()
				self.weapons[i].weapon:attack(1, needmoveback, 0, 0)
				break
			end
		end
	end
end

function UITheFirst:isNeedMoveBack()
	local nowdata = self.nowActiondata
	local nextdata = nil
	local actionindex = self.actionindex
	local fireindex = self.fireindex
	local roundIndex = self.roundIndex
	local fireData = self.nowFireData
	while true do
		if actionindex + 1 <= #fireData then
			local data = fireData[actionindex + 1]
			if g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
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
				if g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
					nextdata = fireData[1]
					break
				end
			end
		end
	end
	return nowdata.position ~= nextdata.position
end

function UITheFirst:getFireData(roundIndex , fireIndex)
	local roundData = self.battleData.round[roundIndex]
	local datas = {}
	local buffdatas = {}
	for i,v in ipairs(roundData.action) do
		if v.fireindex == fireIndex and v.atype == 1  then
			table.insert(datas,v)
		elseif v.fireindex == fireIndex and v.atype == 2  then
			table.insert(datas,v)
		end
	end
	return datas
end

function UITheFirst:outFightlistBlack(black)
	local insidelist = {}
	table.insert(insidelist, self.nowActiondata.Position)
	for i,v in ipairs(self.targetlist) do
		table.insert(insidelist, v.Position)
	end
	for i=1,18 do
		local hero = self.Panel_heros[i].hero
		if hero and (not table.indexOf(insidelist, i)) and hero.curr_hp > 0 then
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

function UITheFirst:camareMove( ... )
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
	local heroPosition = self.targetlist[1].Position
	if Camera == 0 then
		return
	elseif Camera == 1 then
		local pos = 5
		if heroPosition > 9 then
			pos = 14
		end
		local position = cc.p(self.Panel_heros[pos]:getPosition())
		local anX = position.x/self.Panel_heros[pos]:getParent():getContentSize().width
		local anY = position.y/self.Panel_heros[pos]:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		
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

function UITheFirst:camareBack( ... )
	self.Panel_fight_black:hide()
	self:outFightlistBlack(false)
end

function UITheFirst:openFormationDes()
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.leftRaceTypes})
end

function UITheFirst:openFormationOhterDes()
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.rightRaceTypes})
end

--刷新阵容激活显示
function UITheFirst:updateFormationActive( ... )
	self.Image_my_camp = self.Image_my_camp or g_seekWidgetByName(self._root,"Image_my_camp")
	self.Image_foeline_camp = self.Image_foeline_camp or g_seekWidgetByName(self._root,"Image_foeline_camp")
	local imageid = self:getFormationImage()
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	g_loadTextureByCode(self.nodes.Image_my_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_num_', 'Text_line_title_', imageid)
	local imageid = self:getFormationImageOther()
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	g_loadTextureByCode(self.nodes.Image_foeline_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_other_', 'Text_line_other_', imageid)
	self:drawMessage()
end

function UITheFirst:drawRaceActiveNum(Image_line_num_, Text_line_title_, imageid)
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
function UITheFirst:drawMessage()
	local Image_myline = g_seekWidgetByName(self.nodes.Panel_message,"Image_myline")
	local Text_myfight_num = g_seekWidgetByName(Image_myline,"Text_fight_num")
	local Text_myname = g_seekWidgetByName(Image_myline,"Text_myname")
	local Image_foeline = g_seekWidgetByName(self.nodes.Panel_message,"Image_foeline")
	local Text_foename = g_seekWidgetByName(Image_foeline,"Text_foename")
	local Text_fight_num = g_seekWidgetByName(Image_foeline,"Text_fight_num")
	Text_myname:setString(self.battleData.atk.name)
	Text_foename:setString(self.battleData.def.name)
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

function UITheFirst:getFormationImage( ... )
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

function UITheFirst:getFormationImageOther( ... )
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


function UITheFirst:iconType(_type)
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

function UITheFirst:getRaceNumRight(race)
	local raceTypes = {}
	for i,v in ipairs(self.battleData.def.warrior) do
		local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
		if not HeroRace then
			 HeroRace = g_tab("TAB_Monster",v.configid,"HeroRace")
		end
		table.insert(raceTypes,HeroRace)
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

function UITheFirst:getRaceNumLift(race)
	local raceTypes = {}
	for i,v in ipairs(self.battleData.atk.warrior) do
		local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
		table.insert(raceTypes,HeroRace)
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

function UITheFirst:showBuff( ... )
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

function UITheFirst:ffHandler()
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
end

function UITheFirst:createSharkActions(data,flipx)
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

function UITheFirst:sharkFight(data,_attackType)
	self._root:stopAllActions()
	local an = self._root:getAnchorPoint()
	self._root:setPosition(an.x*self._root:getContentSize().width,an.y*self._root:getContentSize().height)
	self._root:runAction(self:createSharkActions(data,_attackType))
end

return UITheFirst
