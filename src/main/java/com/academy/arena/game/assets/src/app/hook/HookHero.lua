local HookHero = class("HookHero",UIBase)

local OrbMoveSpeed = 1500
function HookHero:onInit()
	self.csbPath = "res/ccs/Hero.csb"
	self:createNode(nil,false)
	self.needRealease = false
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.buffEffectPosName = {"head","body","foot"}
	self.heroData = self._args.heroData
	self.parentPos = self._args.parentPos
	self.position = self._args.position
	self.parentInitOrder  = self._args.initOrder
	self.heroLocalData = g_tab("TAB_Hero",self.heroData.configid)
	self.isFlipX = self._args.isFlipX
	self.fightUI = self._args.fightUI
	self.RoleShapesID = self:getResId()
	self.max_hp = 100
	-- dump(self.heroData)
	self.curr_hp = 100
	self.heroScale = 0.3
	if GAME_NAME == "xiyou" then
		self.heroScale = 1
	end
	self:initUI()
	self:drawHeros()
end

function HookHero:initUI( ... )
	self.Text_hero_lv = g_seekWidgetByName(self._root,"Text_hero_lv")
	self.Panel_buff = g_seekWidgetByName(self._root,"Panel_buff"):hide()
	self.Panel_title = g_seekWidgetByName(self._root,"Panel_title"):hide()
	self.LoadingBar_hp_action = g_seekWidgetByName(self._root,"LoadingBar_hp_action")
	self.Image_type = g_seekWidgetByName(self._root,"Image_type")
	self.ListView_buff = g_seekWidgetByName(self._root,"ListView_buff")
	self.LoadingBar_hp = g_seekWidgetByName(self._root,"LoadingBar_hp")

	self.LoadingBar_hp:setPercent(self.curr_hp*100/self.max_hp)
	self.LoadingBar_hp_action:setPercent(self.curr_hp*100/self.max_hp)
	self.Text_hero_lv:setString(self.heroData.lv)
end

function HookHero:getResId()
	if not g_tab("TAB_Hero",self.heroData.configid) then
		return g_tab("TAB_Monster",self.heroData.configid,"RoleShapesID")
	end
	if self.heroData.skinid and self.heroData.skinid > 0 then
		return LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star).RoleShapesID..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
	end
	return LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star).RoleShapesID
end

function HookHero:playAttack()
	local skillGId = g_tab("TAB_Hero",self.heroData.configid,"NormalAttID")
	-- print(skillId,self.heroData.configid)
	local skillId = LocalData.skillModel[skillGId][1].id
	-- dump(u_effectPfoId)
	-- local effectPfoId = u_effectPfoId[1]
	-- self:startEffect(effectPfoId)
	-- dump(skillId)


	local skillData = g_tab("TAB_Skill",skillId)
	if not skillData then
		g_print(self.__cname, debug.getinfo(1).currentline, '没有skillId:', skillId)
	end
	-- print('-=-=-=skillData.s_Script', skillData.s_Script)
	-- local effectID = tonumber(string.split(skillData.s_Script, '#')[2])
	
	local skills = {}
	for v in (string.gmatch(skillData.s_Script,string.rep("%d",8))) do
		table.insert(skills,v)
	end
	local effectID = tonumber( skills[math.random(1,#skills)])
	dump(effectID)
	local PerforID = g_tab('TAB_Effect', effectID, 'PerforID')
	if self.heroData.skinid and self.heroData.skinid > 0 then
		local u_EffectPerforID = g_tab('TAB_Skin', self.heroData.skinid, 'u_EffectPerforID')
		for i,u_eff in ipairs(u_EffectPerforID) do
			if #u_eff > 0 then
				if u_eff[1] == PerforID then
					PerforID = u_eff[2]
					break
				end
			end
		end
	end
	-- print('-=-=-=-=-=-=effectID', effectID)
	local effectPfoData = g_tab('TAB_EffectPerfor', PerforID)
	if not effectPfoData then
		g_print(self.__cname, debug.getinfo(1).currentline, '没有PerforID:', PerforID)
	end
	local isNeedMove = effectPfoData.WhetherMove
	local SkillOffset = effectPfoData.SkillOffset
	self.SkillOffset = SkillOffset
	self.PerforID = PerforID
	if not self.PerforID then
		g_print(self.__cname, debug.getinfo(1).currentline, '没有TAB_Effect:', effectID)
	end

	local heroPosition = self.position
	-- dump(self.attackMonster)
	local toPos = self.attackMonster[1].position
	self.toPos = toPos
	local hero = self
	local tohero = self.fightUI.Panel_heros[toPos].hero
	local rowMe = (self.position % 3)
	if rowMe == 0 then
		rowMe = 3
	end
	local rowTo = (toPos % 3)
	if rowTo == 0 then
		rowTo = 3
	end
	if rowMe < rowTo then
		hero:getParent():setLocalZOrder(rowTo * 10 + 1)
	elseif rowMe == rowTo then
		hero:getParent():setLocalZOrder(rowTo * 10 + 1)
	elseif rowMe > rowTo then
		hero:getParent():setLocalZOrder(rowMe * 10 + 1)
	end
	-- 0.原地
	-- 1.目标面前
	-- 2.敌方队伍前
	-- 3.敌方队伍中心
	-- 4.屏幕中心
	-- 5.己方队伍中心
	local attckFunc = cc.CallFunc:create(function ()
		hero:attack(effectPfoData.ActionType)
	end)
	-- isNeedMove = 1
	if GAME_NAME == "xiyou" then
		isNeedMove = 0
	end
	if isNeedMove == 0 then -- 远程		
		hero:attack(effectPfoData.ActionType)
	elseif isNeedMove == 1 then -- 近战
		local moveX = 0
		local pos = tohero.parentPos
		if hero.isFlipX == 1 then
			moveX = pos.x - tohero:getParent():getContentSize().width
			moveX = moveX - SkillOffset*hero.isFlipX
		else
			moveX = pos.x + tohero:getParent():getContentSize().width
			moveX = moveX - SkillOffset*hero.isFlipX
		end
		local move = cc.MoveTo:create(0.1,cc.p(moveX,pos.y))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 2 then
		local heroAword = 0
		if hero.isFlipX == 1  then
			heroAword = 2  --左
		else 
			heroAword = 1  --右
		end
		local moveX = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionX() - SkillOffset*hero.isFlipX
		local moveY = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionY() - hero:getParent():getContentSize().height/2
		local move = cc.MoveTo:create(0.1,cc.p(moveX,moveY))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 3 then
		local heroAword = 0
		if hero.isFlipX == 1  then
			heroAword = 2  --左
		else 
			heroAword = 1  --右
		end
		local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*hero.isFlipX
		local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - hero:getParent():getContentSize().height/2
		local move = cc.MoveTo:create(0.1,cc.p(moveX,moveY))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 4 then
		local moveX = self.fightUI.Panel_center:getPositionX() - SkillOffset*hero.isFlipX
		local moveY = self.fightUI.Panel_center:getPositionY() - hero:getParent():getContentSize().height/2
		local move = cc.MoveTo:create(0.1,cc.p(moveX,moveY))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 5 then
		local heroAword = 0
		if hero.isFlipX == 1  then
			heroAword = 1  --左
		else 
			heroAword = 2  --右
		end
		local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*hero.isFlipX
		local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - hero:getParent():getContentSize().height/2
		local move = cc.MoveTo:create(0.1,cc.p(moveX,moveY))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 6 then  		--打一列，列面前
		local colpos = 0
		-- dump(toPos)
		if toPos > 9 then
			colpos = ((toPos - 10) % 3) + 10
		else
			colpos = (toPos % 3)
			if colpos == 0 then
				colpos = 3
			end
		end
		-- dump(colpos)
		local colParentpos = self.fightUI.Panel_heros[colpos].initPos
		-- dump(colParentpos)
		local moveX = 0
		if self.isFlipX == 1 then
			moveX = colParentpos.x - self.fightUI.Panel_heros[colpos]:getContentSize().width
			moveX = moveX - SkillOffset*self.isFlipX
		else
			moveX = colParentpos.x + self.fightUI.Panel_heros[colpos]:getContentSize().width
			moveX = moveX - SkillOffset*self.isFlipX
		end
		local move = cc.MoveTo:create(0.1,cc.p(moveX,colParentpos.y))
		local seq = cc.Sequence:create(delay,move,attckFunc)
		self.fightUI.Panel_heros[heroPosition]:runAction(seq)
	elseif isNeedMove == 7 or isNeedMove == 8 then  		--打1排 || 打2排
			local top = 0
			local ttop = 0
			for i,v in ipairs(self.fightUI.monsters) do
				top = math.max(top, v.position)
			end
			if top < 13 then
				ttop = 11
			elseif top < 16 then
				ttop = 14
				if isNeedMove == 8 then
					ttop = 11
				end
			else
				ttop = 17
				if isNeedMove == 8 then
					ttop = 14
				end
			end
			local ttopParentpos = cc.p(self.fightUI.Panel_heros[ttop]:getPosition())
			local moveX = 0
			if self.isFlipX == 1 then
				moveX = ttopParentpos.x - self.fightUI.Panel_heros[ttop]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			else
				moveX = ttopParentpos.x + self.fightUI.Panel_heros[ttop]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			end
			local move = cc.MoveTo:create(0.1,cc.p(moveX,ttopParentpos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		end
	
end

function HookHero:update( ... )
	if GAME_NAME == "xiyou" and self.isFlipX == -1 then
		if self:getParent():getPositionX() <=  display.width/2 + 150 then
			if self.moveEndCall then
				self.moveEndCall(self.position)
				self.moveEndCall = nil
			end
		end
	end
end

function HookHero:moveToFight(call)
	if self.isFlipX == -1 then
		if GAME_NAME == "xiyou" then
			self:getParent():setPositionX(self.parentPos.x + 350)
			local speed = 150
			local time = (self.parentPos.x + 350 - display.width/2)/speed
			local move = cc.MoveTo:create(time,cc.p(display.width/2,self.parentPos.y))
			local seq = move
			self.moveEndCall = call
			self:getParent():runAction(seq)
		else
			if self.isFlipX == -1 then
				self:getParent():setPositionX(self.parentPos.x + 350)
				local move = cc.MoveTo:create(1,self.parentPos)
				local seq = nil
				if call then
					seq = cc.Sequence:create(move,call)
				else
					seq = cc.Sequence:create(move)
				end
				self:getParent():runAction(seq)
			end
		end
	end
end

function HookHero:drawHeros()
	self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
	self:move()
	self.animation:setScale(self.heroScale)
	self.animation:setScaleX(self.heroScale*self.isFlipX)
	self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
	self.animation:addTo(self.Panel_hero)
end

function HookHero:playPercent(loading,percent)
	local lastPercent = loading:getPercent()
	local op = (lastPercent - percent)/20
	local seqs = {}
	for i=1,20 do
		local delay = cc.DelayTime:create(0.01)
		local cal = cc.CallFunc:create(function ()
			loading:setPercent(lastPercent - op*i)
		end)
		table.insert(seqs,delay)
		table.insert(seqs,cal)
	end
	local seq = cc.Sequence:create(seqs)
	loading:runAction(seq)
end


function HookHero:move()
	self.animation:setAnimation(0,"move",true)
end

function HookHero:linkb()
	self.animation:setAnimation(0,"linkb",true)
end

function HookHero:death()
	self.animation:setAnimation(0,"death",false)
end

function HookHero:behit()
	self.animation:setAnimation(0,"behit",false)
end

function HookHero:att()
	self.animation:setAnimation(0,"att",false)
end

function HookHero:skill()
	self.animation:setAnimation(0,"skill",false)
end

function HookHero:holdon()
	if GAME_NAME == "xiyou" then
		self.animation:setAnimation(0,"holdon",true)
	else
		self.animation:setAnimation(0,"holdon",true)
	end
end

function HookHero:ultimateskill()
	self.animation:setAnimation(0,"ultimateskill",false)
end

function HookHero:segultimateskill(seg)
	self.animation:setAnimation(0,"ultimateskill_"..seg,false)
end

function HookHero:attack(actionType)
	if actionType == 1 then
		self:att()
	elseif actionType == 2 then
		self:skill()
	elseif actionType == 3 then
		self:ultimateskill()
	elseif actionType == 4 then
		self:superskill()
	end
	self.actionType = actionType
	if GAME_NAME == "xiyou" then
		self:playActionEffect()
	end
end

function HookHero:superskill()
	self.animation:setAnimation(0,"superskill",false)
end

function HookHero:playActionEffect()
	local effectPfoId = self:getEffectPfoIdByGroup()
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	for i,v in ipairs(effectPfoData.u_ActionEffect) do
			local efId = v[1]
			local efOrder = v[2]
			local animation = GameEffect.createEffect(1,efId)
		    -- animation.effect:setTimeScale(self:getScaleSpeed())
			local startPos = cc.p(0, 0)
			startPos = self:getToFightUIPos(startPos)	
			-- dump(startPos)
			-- startPos = cc.p(355, 633)
			-- dump(startPos)
			if GAME_NAME == "xiyou" then
				if effectPfoData.Start_Flip == 0 then
					animation:setScaleX(self.heroScale)
				else
					animation:setScaleX(self.heroScale*self.isFlipX)
				end
			else
				animation:setScale(self.heroScale * 1.5)
				if effectPfoData.Start_Flip == 0 then
					animation:setScaleX(self.heroScale*1.5)
				else
					animation:setScaleX(self.heroScale*1.5*self.isFlipX)
				end
			end
			animation:setPosition(startPos)
			animation:addTo(self.fightUI._root, 999)
			animation:setAnimation(0,"animation_"..v[3],false)
			-- animation.effect:setTimeScale(self:getScaleSpeed())
	end
end

function HookHero:getEffectPfoIdByGroup(groupId)
	if true then
		return self.PerforID
	end
	groupId = tonumber(groupId)
	for i,v in ipairs(g_tabSrc("TAB_Effect")) do
		local group = g_tab("TAB_EffectPerfor",v.PerforID,"GroupID")
		if group == groupId then
			return v.id
		end
	end
	g_print(self.__cname, 253, 'Not GroupId:'..groupId)
end

function HookHero:eventfunc(eventName)
	if eventName == "back" then
		self:backFunc()
	elseif string.find(eventName,"faqi") then
		local datas = string.split(eventName,"_")
		for i,v in ipairs(datas) do
			if i ~= 1 then
				local perforId = self:getEffectPfoIdByGroup(v)
				self:effectBegin(perforId,1,1)
			end
		end
	elseif string.find(eventName,"chufa") then
		local datas = string.split(eventName,"_")
		local groupId = datas[2]
		local maxCount = datas[3]
		local count = maxCount - datas[4] + 1
		local perforId = self:getEffectPfoIdByGroup(groupId)
		self:effectBegin(perforId,maxCount,count)
	end
end

function HookHero:getNowSkillType()
	local Types = {"att","skill","ultimateskill"}
	return Types[self.actionType] or self:getBuffEffectPos(2)
end

function HookHero:getBuffEffectPos(_type)
	local pos = {}
	for i,v in ipairs(g_animation_config[self.RoleShapesID]["holdon"]) do
		if self.buffEffectPosName[_type] == v.eventName then
			pos = cc.p(v.x,v.y)
		end
	end
	pos = self:getToFightUIPos(pos)
	return pos
end


function HookHero:drawHeroPoint(pos)
	-- self.Panel_buff = g_seekWidgetByName(self._root,"Panel_buff")
	-- local Panel_node = self.Panel_buff:clone():show()
	-- Panel_node:setPosition(pos)
	-- self.fightUI._root:addChild(Panel_node,1000)
end

function HookHero:getHeroByPos(pos)
	if self and self.fightUI and self.fightUI.Panel_heros[pos] then
		return self.fightUI.Panel_heros[pos].hero
	end
end

function HookHero:getEffectPos(effectPfoId)
	-- dump(g_animation_config)
	-- print("开始查找self.RoleShapesID,effectPfoId,eventName",self.RoleShapesID,eventName,effectPfoId,self._state)
	-- local state = self.actionName[self._state]
	local state = self:getNowSkillType()
	if not g_animation_config[self.RoleShapesID] or not g_animation_config[self.RoleShapesID][state] then
		-- print("未找到配置坐标点,x,y:1")
		return nil
	end

	for i,v in ipairs(g_animation_config[self.RoleShapesID][state]) do
		-- print("=====v.effectPfoId == effectPfoId=",v.effectPfoId ,effectPfoId)
		if string.find(v.eventName,"faqi") then -- and tonumber(v.effectPfoId) == tonumber(effectPfoId) then
			-- self:drawHeroPoint(cc.p(v.x,v.y))
			return cc.p(v.x,v.y)
		end
		if string.find(v.eventName,"qishou") then -- and tonumber(v.effectPfoId) == tonumber(effectPfoId) then
			-- self:drawHeroPoint(cc.p(v.x,v.y))
			return cc.p(v.x,v.y)
		end
	end
	-- print("未找到配置坐标点,x,y:2")
	return nil
end

function HookHero:getToFightUIPos(pos)
	local wolrdPos = self.animation.effect:convertToWorldSpace(pos)
	wolrdPos = self.fightUI._root:convertToNodeSpace(wolrdPos)
	self:drawHeroPoint(wolrdPos)
	return wolrdPos
end

function HookHero:getBeHitPos(effectPfoData)
	local pos = nil
	if effectPfoData.HitEffectType == 1 then
		-- x,y = behithero:getBeHitPos()
		pos = self:getBuffEffectPos(2)
	elseif effectPfoData.HitEffectType == 2 then
		pos = self:getBuffEffectPos(3)
	elseif effectPfoData.HitEffectType == 3 then
		pos = self:getBuffEffectPos(1)
	else
		pos = self:getBuffEffectPos(2)
	end
	return pos
end

function HookHero:effectBegin(effectPfoId,maxCount,count) --人物动作
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if #effectPfoData.u_StartEffect == 0 or not effectPfoData.u_StartEffect[1][1]  then
		self:orbEffect(effectPfoId,maxCount,count)
	else
		self:startEffect(effectPfoId,maxCount,count)
	end
end


function HookHero:startEffect(effectPfoId,maxCount,count)
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	for i,v in ipairs(effectPfoData.u_StartEffect) do
		local efId = v[1]
		local efOrder = v[2]
		local animation = GameEffect.createEffect(self,1,efId)

	    animation.effect:registerSpineEventHandler(function(frame)
	    	if string.find(frame.eventData.name,"qishou") then

	    		local datas = string.split(frame.eventData.name,"_")

				local groupId = datas[2]
				local maxCount = datas[3]
				local count = maxCount - datas[4] + 1
				local effectPfoId = self:getEffectPfoIdByGroup(groupId)


	    		self:orbEffect(effectPfoId,maxCount,count)
	    	end
	    	-- self:checkShakesEvent(frame.eventData.name,self.isFlipX)
	    end, 5)
	   local startPos = cc.p(0, 0)
		if effectPfoData.StartEffectType == 1 then --基于自身打点
			startPos = self:getEffectPos(efId)
			startPos = self:getToFightUIPos(startPos)	
		elseif effectPfoData.StartEffectType == 2 then --我方阵容中心
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 1  --左
			else 
				heroAword = 2  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - self.SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 3 then --敌方阵容中心
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - self.SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 8 then --屏幕中心
			local moveX = self.fightUI.Panel_center:getPositionX() - self.SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_center:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 9  then--单体受击对象
			local moveX = 0
			local tohero = self.fightUI.Panel_heros[self.attackMonster[1].position].hero
			local toPos = tohero.heroData.position
			local pos = tohero.parentPos
			if self.isFlipX == 1 then
				moveX = pos.x --- self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - self.SkillOffset*self.isFlipX
			else
				moveX = pos.x --+ self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - self.SkillOffset*self.isFlipX
			end
			startPos = cc.p(moveX, pos.y)
			-- print('self.fightUI.nowActiondata.position', self.fightUI.nowActiondata.target[1].position, 'self.SkillOffsetf:', self.SkillOffset)
			-- dump(pos)
		end
		-- dump(startPos)
		-- startPos = cc.p(355, 633)
		-- dump(startPos)
		if GAME_NAME == "xiyou" then
			animation:setScaleX(self.heroScale*self.isFlipX)
		else
			animation:setScale(self.heroScale)
			animation:setScaleX(self.heroScale*self.isFlipX)
		end
		animation:setPosition(startPos)
		animation:addTo(self.fightUI._root, 999)
		animation:setAnimation(0,"animation_"..v[3],false)
	end
end

function HookHero:orbEffect(effectPfoId,maxCount,count)-- 子弹特效
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	
	if effectPfoData.OrbEffect == 0 then
		-- print("没有子弹")
		-- dump(self.attackMonster)
		for k,v in ipairs(self.attackMonster) do
			local behithero = self:getHeroByPos(v.position)
			if behithero then
				self:hitEffect(effectPfoId,maxCount,count,behithero,v)
			end
		end
	else
		if effectPfoData.OrbType == 1 then -- 抛物线
			-- self:getNowSkillData(effectPfoId)
			for k,v in ipairs(self.attackMonster) do
				local pos = self:getEffectPos(effectPfoData.OrbEffect)
				pos = self:getToFightUIPos(pos)
				local eff = GameEffect.createEffect(self,1,effectPfoData.OrbEffect,nil,nil,false)
				eff:setAnimation(0,"animation",true)
				eff:setPosition(pos)
				eff:setScale(self.heroScale)
				eff:setScaleX(self.heroScale*self.isFlipX)
				eff:addTo(self.fightUI._root,self:getParent():getLocalZOrder())

				local behithero = self:getHeroByPos(v.position)
				if behithero then
					-- return
				end
				local beHitPos = behithero:beHitPos(effectPfoData)
				-- print("===================1111111",v.position,behithero.position,time)
				local h = math.abs(beHitPos.y - pos.y)
				local w = math.abs(beHitPos.x - pos.x)
				local c = math.sqrt(h*h + w*w)
				-- =((两点间距/2)*2/3)*0.5/2
				-- h/c = h2/c2
				-- w/c = w2/c2
				-- h/c = h2/c2
				local c2 = (c/2)*0.75
				local w2 = c2*w/c
				local h2 = c2*h/c
				local posCenter = cc.p((beHitPos.x + pos.x)/2,(beHitPos.y + pos.y)/2)
				if self.isFlipX == 1 then
					posCenter = cc.p(posCenter.x + w2,posCenter.y + h2)
				else
					posCenter = cc.p(posCenter.x - w2,posCenter.y + h2)
				end
				
				local move = cc.BezierTo:create(0.2,{cc.p(x,y),posCenter,beHitPos})
				local endFunc = cc.CallFunc:create(function ()
					eff:removeFromParent()	
					self:hitEffect(effectPfoId,maxCount,count,behithero,v)
				end)
				local seq = cc.Sequence:create(move,endFunc)
				eff:runAction(seq)
			end
		elseif effectPfoData.OrbType == 2 then -- 直线
			-- local effectHanlder = AudioUtils.playFightEffect(effectPfoData.OrbSound,true)
			for k,v in ipairs(self.attackMonster) do

				local pos = self:getEffectPos(effectPfoData.OrbEffect)
				pos = self:getToFightUIPos(pos)
				local eff = GameEffect.createEffect(self,1,effectPfoData.OrbEffect,nil,nil,false)
				eff:setAnimation(0,"animation",true)
				eff:setPosition(pos)
				eff:setScale(self.heroScale)
				eff:setScaleX(self.heroScale*self.isFlipX)
				eff:addTo(self.fightUI._root,self:getParent():getLocalZOrder())
				local angle = 0

				local behithero = self:getHeroByPos(v.position)
				if behithero then
					-- return
				end
				local beHitPos = behithero:getBeHitPos(effectPfoData)
				local time = math.sqrt((beHitPos.x - pos.x)*(beHitPos.x - pos.x) + (beHitPos.y - pos.y) *(beHitPos.y - pos.y))/OrbMoveSpeed
				-- print("===================1111111",v.position,behithero.position,time)
				local moveX = 0
				moveX = beHitPos.x - pos.x

				if beHitPos.x < pos.x then
					angle = getAngleByPos(beHitPos,pos)
				else
					angle = getAngleByPos(pos,beHitPos)
				end
				eff:setRotation(-angle)
				local moveY = beHitPos.y - pos.y
				local move = cc.MoveBy:create(0.2,cc.p(moveX,moveY))
				local endFunc = cc.CallFunc:create(function ()
					eff:removeFromParent()	
					self:hitEffect(effectPfoId,maxCount,count,behithero,v)
				end)
				local seq = cc.Sequence:create(move,endFunc)
				eff:runAction(seq)
			end
		elseif effectPfoData.OrbType == 3 then --连锁
			-- for k,v in ipairs(process.target) do
			-- 	-- print("========",k)
			-- 	if k == 1 then
			-- 		local behithero = self.fightUI.heroPanels[v.position+1].hero
			-- 		behithero._attackHero = self
			-- 		if k == #process.target then
			-- 			behithero.canNext = true
			-- 		else
			-- 			behithero.canNext = false	
			-- 		end
			-- 		local x,y = self:getEffectPos(OrbEffect)
			-- 		local pos = self:getToFightUIPos(x,y)
			-- 		local beHitPos = behithero:getBeHitFightUIPos(effectPfoData)
			-- 		behithero.layCli = self:drawChain(pos,beHitPos,OrbEffect)
			-- 		-- AudioUtils.playFightEffect(effectPfoData.HitSound)
			-- 		self:hitProcess(configid,process,behithero,v)
			-- 	else
			-- 		local lastHero =  self.fightUI.heroPanels[process.target[k-1].position+1].hero
			-- 		local behithero = self.fightUI.heroPanels[v.position+1].hero
			-- 		behithero._attackHero = self
			-- 		if k == #process.target then
			-- 			behithero.canNext = true
			-- 		else
			-- 			behithero.canNext = false	
			-- 		end
			-- 		local lastPos = lastHero:getBeHitFightUIPos(effectPfoData)
			-- 		local beHitPos = behithero:getBeHitFightUIPos(effectPfoData)
			-- 		behithero.layCli = self:drawChain(lastPos,beHitPos,OrbEffect)
			-- 		-- AudioUtils.playFightEffect(effectPfoData.HitSound)
			-- 		self:hitProcess(configid,process,behithero,v)
			-- 	end
			-- end
		elseif effectPfoData.OrbType == 4 then --弹射
			local lastx , lasty = 0,0
			local moveActions = {}
			local angles = {}
			local eff = GameEffect.createEffect(self,1,effectPfoData.OrbEffect,nil,nil,false)
			eff:setScale(self.heroScale)
			eff:setScaleX(self.heroScale*self.isFlipX)
			eff:addTo(self.fightUI._root,self:getParent():getLocalZOrder())
			local moveXs = {}
			local moveYs = {}
			local pos = nil
			for k,v in ipairs(self.attackMonster) do
				local x,y = 0,0
				if k == 1 then
					x,y = self:getEffectPos(effectPfoData.OrbEffect)
					pos = self:getToFightUIPos(x,y)
					eff:setPosition(pos)
				else
					x = lastx
					y = lasty
					pos = cc.p(lastx,lasty)
				end

				
				local behithero = self:getHeroByPos(v.position)
				if behithero then
					return
				end
				local beHitPos = behithero:getBeHitPos(effectPfoData)
				-- local time = math.sqrt((beHitPos.x - pos.x)*(beHitPos.x - pos.x) + (beHitPos.y - pos.y) *(beHitPos.y - pos.y))/OrbMoveSpeed
				-- print("===================1111111",v.position,behithero.position,time)
				local moveX = 0
				moveX = beHitPos.x - pos.x
				if beHitPos.x < pos.x then
					angle = getAngleByPos(beHitPos,pos)
				else
					angle = getAngleByPos(pos,beHitPos)
				end


				lastx = beHitPos.x 
				lasty = beHitPos.y
				-- eff:setRotation(-angle)
				local moveY = beHitPos.y - pos.y
				-- local move = cc.MoveBy:create(2,cc.p(moveX/self.heroScale,moveY/self.heroScale))
				-- print("--------moveX-----",moveX,moveY)
				table.insert(moveXs,moveX)
				table.insert(moveYs,moveY)
				table.insert(angles,angle)
				-- table.insert(moveActions,move)
			end
			self:drawTanshe(1,angles,moveXs,moveYs,eff,effectPfoId,self.attackMonster)

		end
	end
end

function HookHero:drawTanshe(index,angles,moveXs,moveYs,eff,effectPfoId,skillFireData)
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",configid)
	eff:setRotation(-angles[index])
	local endFunc = cc.CallFunc:create(function ()

		if index == #moveXs then
			eff:removeFromParent()	
		end
		local behithero = self:getHeroByPos(self.attackMonster[index].position)
		if behithero then
			return
		end
		self:hitEffect(effectPfoId,1,1,behithero,self.attackMonster[index])
		if self.attackMonster[index+1] then
			self:drawTanshe(index + 1,angles,moveXs,moveYs,eff,effectPfoId,self.attackMonster)
		end

	end)
	local moveX = moveXs[index]
	local moveY = moveYs[index]
	local move = cc.MoveBy:create(0.2,cc.p(moveX,moveY))
	local seq = cc.Sequence:create(move,endFunc)
	eff:runAction(seq)

end

function HookHero:hitEffect(effectPfoId,maxCount,count,behithero,target)-- 命中
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	-- dump(effectPfoData.u_HitEffect,"命中")
	if #effectPfoData.u_HitEffect == 0 then
		behithero:updateHp(target,maxCount,count)
	else
		local efId = effectPfoData.u_HitEffect[1]
		local order = effectPfoData.u_HitEffect[2]
		local acName = "animation_"..effectPfoData.u_HitEffect[3]
		local animation = GameEffect.createEffect(self,1,efId)
	    animation:setAnimation(0,acName,false)
		local pos = {}
		if effectPfoData.HitEffectType == 1 then
			pos = behithero:getBuffEffectPos(2)
		elseif effectPfoData.HitEffectType == 2 then
			pos = behithero:getBuffEffectPos(3)
		elseif effectPfoData.HitEffectType == 3 then
			pos = behithero:getBuffEffectPos(1)
		else
			pos = behithero:getBuffEffectPos(2)
		end
		animation:setPosition(pos)
		animation:setScale(self.heroScale)
		animation:addTo(self.fightUI._root,order)
		behithero:updateHp(target,maxCount,count)
	end
	
end

function HookHero:figheBegin(time)
	time = time or 0
	local seq = cc.Sequence:create(cc.DelayTime:create(time),cc.CallFunc:create(function ( ... )
		-- self.fightUI:nextBegin()
	end))
	self:runAction(seq)
end

function HookHero:backFunc(time)
	time = time or 0.2
	local moveBack = cc.MoveTo:create(time,self.parentPos)
	local call = cc.CallFunc:create(function ( ... )
		if self and self.fightUI then
			self.fightUI:checkNextFight()
		end
	end)			
	local seq = cc.Sequence:create(moveBack,call)
	self:getParent():runAction(seq)
	self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
end

function HookHero:updateHp(target,maxCount,count)
	-- if self.curr_hp == 0 then
	-- 	self.curr_hp = self.max_hp
	-- 	-- self:reBirth()
	-- end
	-- self.curr_hp = self.curr_hp + target.off_hp/maxCount
	-- if target.off_hp == 0 then
	-- 	-- self:figheBegin(0.5)
	-- elseif target.off_hp > 0 then
	-- 	if self.curr_hp <= 0 then
	-- 		self.curr_hp = 0
	-- 		self:playHitNum(target.off_hp/maxCount)
	-- 	else
	-- 		self:playHitNum(target.off_hp/maxCount)
	-- 	end
	-- 	-- self:figheBegin(0.5)
	-- else
	-- 	if self.curr_hp <= 0 then
	-- 		self.curr_hp = 0
	-- 		self:death()
	-- 		self:playHitNum(target.off_hp/maxCount)
	-- 	else
	-- 		self:behit()
	-- 		self:playHitNum(target.off_hp/maxCount)
	-- 	end
	-- end

	-- self.LoadingBar_hp:setPercent(self.curr_hp * 100/ self.max_hp)
	-- self:playPercent(self.LoadingBar_hp_action,self.curr_hp * 100/ self.max_hp)
	-- print("扣血",self.fightUI:getDamage(),count,maxCount)
	maxCount = tonumber(maxCount)
	count	 = tonumber(count)
	if maxCount == count then
		self:playHitNum(self.fightUI:getDamage()/maxCount)
		self:death()
		self.fightUI:playItemGetAction(self.fightUI.Panel_heros[target.position])
	else
		self:playHitNum(self.fightUI:getDamage()/maxCount)
		self:behit()
	end
end

function HookHero:playHitNum(num,heroType)
	local width = 24
	local height = 26
	local _type = heroType or 1


	local scale = 1.2
	if _type ~= 5 then
		scale = 0.8
		if GAME_NAME == "xiyou" then
			scale = 1
		end
	end
	-- local png = "res/fnt/baoji.fnt"
	local png = "res/fnt/fight_".._type..".fnt"
	png = g_getdecode(png)
	local layout = ccui.Layout:create()
	-- num = math.abs(num)
	num = math.floor(num)
	local textAtlas = ccui.TextBMFont:create(num,png)

    self:setPositionAtlas(layout,textAtlas)
    local spa = self:createBezierActions(layout,nil,nil,nil,scale)
    layout:runAction(spa)
end

function HookHero:createBezierActions(layout,_initScale,_maxScale,_endScale,initScale) --平A
	local defaultScale = 0.7
	if GAME_NAME == "xiyou" then
		defaultScale = 1
	end
	initScale 				= initScale  or defaultScale
	local initScale 		= _initScale or defaultScale *initScale
	local maxScale 			= _maxScale  or defaultScale *initScale
	local endScale 			= _endScale  or defaultScale *initScale
	layout:setScale(initScale)

	--缩放渐隐
	local scaleMaxtime 		= 0.1
	local scaleDelaytime 	= 0.12
	local scaleEndtime 		= 0.07
	local delyatime 		= 0.1
	local delay2time 		= 0.21
	local fadeOuttime		= 0.4
    local scaleMax 			= cc.ScaleTo:create(scaleMaxtime,maxScale)
    local scaleDelay 		= cc.DelayTime:create(scaleDelaytime)
    local scaleEnd 			= cc.ScaleTo:create(scaleEndtime,endScale)
    local delay 			= cc.DelayTime:create(delyatime)
    local delay2 			= cc.DelayTime:create(delay2time)
    local fadeOutCall 		= cc.CallFunc:create(function ()
		for i,v in ipairs(layout:getChildren()) do
			local fadeOut = cc.FadeOut:create(fadeOuttime)
			v:runAction(fadeOut)
		end
	end)
    local removeCall = cc.CallFunc:create(function ()
    	layout:removeFromParent()
	end)

    --运动轨迹
    local delay1time 		= 0.22
	local pos 				= cc.p(layout:getPosition())
	local delay1 			= cc.DelayTime:create(delay1time)
	local px1 				= cc.p(0, 100)
	local px2 				= cc.p(100, 100)
	local px3 				= cc.p(100, -200)
	if math.random() > 0.5 then  --随机左右 改变x轴
		px2 = cc.p(-100,100)
		px3 = cc.p(-100,-200)
	end
	local besizertime 		= scaleMaxtime + scaleDelaytime + scaleEndtime + delyatime + delay2time + fadeOuttime - delay1time - 0.2
    local besizer 			= cc.BezierTo:create(besizertime,{cc.p(pos.x + px1.x,pos.y + px1.y),cc.p(pos.x + px2.x,pos.y + px2.y),cc.p(pos.x + px3.x,pos.y + px3.y)})

    local seq 	= cc.Sequence:create(scaleMax,scaleDelay,scaleEnd,delay,fadeOutCall,delay2,removeCall)
    local seq1 	= cc.Sequence:create(delay1,besizer)
    local spa 	= cc.Spawn:create(seq,seq1)
    return spa
end

function HookHero:createActions(layout,_initScale,_maxScale,_endScale,initScale)
	local defaultScale = 0.6
	if GAME_NAME == "xiyou" then
		defaultScale = 1
	end
	local initScale = _initScale or defaultScale *initScale
	local maxScale = _maxScale or 1 *initScale
	local endScale = _endScale or 0.5 *initScale
	layout:setScale(initScale)
	local delay1 = cc.DelayTime:create(0.22)
    local move = cc.MoveBy:create(0.8,cc.p(0,150))
    local scaleMax = cc.ScaleTo:create(0.1,maxScale)
    local scaleDelay = cc.DelayTime:create(0.12)
    local scaleEnd = cc.ScaleTo:create(0.07,endScale)
    local delay = cc.DelayTime:create(0.1)
    local delay2 = cc.DelayTime:create(0.21)

    local fadeOutCall = cc.CallFunc:create(function ()
		for i,v in ipairs(layout:getChildren()) do
			local fadeOut = cc.FadeOut:create(0.4)
			v:runAction(fadeOut)
		end
	end)

    local removeCall = cc.CallFunc:create(function ()
    	layout:removeFromParent()
	end)

    local seq = cc.Sequence:create(scaleMax,scaleDelay,scaleEnd,delay,fadeOutCall,delay2,removeCall)
    local seq1 = cc.Sequence:create(delay1,move)
    local spa = cc.Spawn:create(seq,seq1)
    return spa
end

function HookHero:setPositionAtlas(layout,textAtlas)
	layout:setContentSize(self.Panel_hero:getContentSize().width,textAtlas:getContentSize().height)
	textAtlas:setPosition(layout:getContentSize().width/2,0)
	layout:addChild(textAtlas)
	local pos = cc.p(self:getParent():getPosition())
    layout:setPosition(pos.x,pos.y + self.Panel_hero:getContentSize().height/2 + layout:getContentSize().height)
    layout:setAnchorPoint(0.5,0.5)
    self.fightUI._root:addChild(layout,10000000)
end


function HookHero:isAttackActions(name)
	local actions = {"att","skill","ultimateskill","behit"}
	for i,v in ipairs(actions) do
		if name == v then
			return true
		end
	end
end


function HookHero:checkDeathActionsEnd(name)
	if name == "death" then
		-- self.fightUI:removeMonster(self.position)
		-- self:runAction(cc.Sequence:create(cc.DelayTime:create(0.01),cc.RemoveSelf:create()))
		self:hide()
	elseif name == "linkb" then
		if self.hookcontinue then
			self:hookcontinue()
			self.hookcontinue = nil
		end
		self:move()
	end
end

function HookHero:endfunc(event)
	if self:isAttackActions(event.animation) then
		self:holdon()
	end

	self:checkDeathActionsEnd(event.animation)
end


return HookHero