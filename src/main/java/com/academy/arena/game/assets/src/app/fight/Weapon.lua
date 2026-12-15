local Weapon = class('Weapon', Hero)

function Weapon:onInit()
	self.isFlipX 				= self._args.isFlipX
	self.fightUI 				= self._args.fightUI
	self.heroScale 				= 0.6
	self.needmoveback 			= false
	self.actionType 			= 1
	self.round 					= self._args.round
	self.Panel_artifact			= self._args.Panel_artifact
	self._root                  = self.Panel_artifact
	self.Panel_artifact_effect 	= g_seekWidgetByName(self.Panel_artifact, 'Panel_artifact_effect')
	self.RoleShapesID 			= g_tab("TAB_Artifact", self._args.configid).RoleShapesID
	self.SkillOffset            = 0
	self.dribblenum 			= 0
	self.dribblehurt 			= 0
	self.heroData               = {}
	self.heroData.position      = 0
	self.heroData.wtype      	= 2
	if self._args.skinid and self._args.skinid > 0 then
		self.RoleShapesID 		= g_tab("TAB_ArtifactTrans", self._args.skinid).RoleShapesID
	end

	self:setRound(self.round)
	self:drawWeapon()
end

function Weapon:drawWeapon()
	self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
	self:holdon()
	self.animation:setScale(self.heroScale)
	self.animation:setScaleX(self.heroScale*self.isFlipX)
	self.animation:setPosition(self.Panel_artifact_effect:getContentSize().width/2,self.Panel_artifact_effect:getContentSize().height/2)
	self.animation:addTo(self.Panel_artifact_effect)
end

function Weapon:att()
	release_print('ani att', self.RoleShapesID)
	self.actionkey = 'att'
	self.animation:setAnimation(0,"att",false)
	self.animation:setTimeScale(self:getScaleSpeed())
	local effectPfoData = g_tab("TAB_EffectPerfor",self.RoleShapesID)
	if self._args.skinid and self._args.skinid > 0 then
		effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
	end
	local sceneId = effectPfoData.u_SceneEffectId
	if #sceneId ~= 0 and #sceneId[1] ~= 0  then
		for i,v in ipairs(sceneId) do
			local eff = GameEffect.createEffect(self.fightUI,1,v[1])
			eff:setAnimation(0,"animation_"..v[3],false)
			eff:setPosition(cc.p(display.width/2, display.height/2))
			eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,999 )
			eff:setTimeScale(self:getScaleSpeed())
			eff:setScale(0.3)
		end
	end
end

function Weapon:setRound(round)
	self.round = round
	local index = (self.round % 3)
	if index == 0 then
		index = 3
	end
	local UITheFirst = g_manager:find("UITheFirst")
	if g_manager:find("UITheFirst") then
		for i=1,3 do
			if i <= index then
				g_seekWidgetByName(self.Panel_artifact, 'Image_anger_'..i):show()

			else
				g_seekWidgetByName(self.Panel_artifact, 'Image_anger_'..i):hide()
			end
		end
	else
		g_seekWidgetByName(self.Panel_artifact, 'LoadingBar_artifact'):setPercent(index/3*100)
	end
	-- if self.isFlipX == -1 then
	-- 	g_seekWidgetByName(self.Panel_artifact, 'LoadingBar_artifact_0'):setPercent(index/3*100)
	-- else	
		
	-- end	
	
end

function Weapon:eventfunc(eventName)
	
	-- if self.isFlipX == -1 then
	-- 	g_seekWidgetByName(self.Panel_artifact, 'LoadingBar_artifact_0'):setPercent(0)
	-- else	
	local UITheFirst = g_manager:find("UITheFirst")
	if g_manager:find("UITheFirst") then
		for i=1,3 do
			g_seekWidgetByName(self.Panel_artifact, 'Image_anger_'..i):hide()
		end
	else
		g_seekWidgetByName(self.Panel_artifact, 'LoadingBar_artifact'):setPercent(0)
	end
	-- end	
	g_print(self.__cname, debug.getinfo(1).currentline, "eventName:"..eventName)
	if string.find(eventName,"faqi") then
		local datas = string.split(eventName,"_")
		-- self.Panel_artifact:hide()
		local fadeOut = cc.FadeOut:create(0.5)
		self.Panel_artifact:runAction(fadeOut)
		local fadeOut2 = cc.FadeOut:create(0.5)
		self.animation:runAction(fadeOut2)
		for i,v in ipairs(datas) do
			if i ~= 1 then
				self:effectPfoBegin(self:getEffectPfoIdByGroup(v),1,1)
			end
		end
	elseif string.find(eventName,"back") then
		local fadeOut = cc.FadeIn:create(0.5)
		self.Panel_artifact:runAction(fadeOut)
		local fadeOut2 = cc.FadeIn:create(0.5)
		self.animation:runAction(fadeOut2)
		self:delayFunc(function ()
			-- self.Panel_artifact:show()
    		self:holdon()
    		self:camareBack()
			self:figheBegin()
		end, 0.2)
	end
	self:checkShakesEvent(eventName,self.isFlipX)
end

function Weapon:startEffect(effectPfoId,maxCount,count)
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if self._args.skinid and self._args.skinid > 0 then
		effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
	end
	for i,v in ipairs(effectPfoData.u_StartEffect) do
		local efId = v[1]
		local efOrder = v[2]
		local animation = GameEffect.createEffect(self.fightUI,1,efId)

	    animation.effect:registerSpineEventHandler(function(frame)
	    	if string.find(frame.eventData.name,"qishou") then
	    		local datas = string.split(frame.eventData.name,"_")
				local groupId = datas[2]
				local maxCount = datas[3]
				local count = maxCount - datas[4] + 1
				local effectPfoId = self:getEffectPfoIdByGroup(groupId)
	    		self:orbEffect(effectPfoId,maxCount,count)
	    	end
	    	self:checkShakesEvent(frame.eventData.name,self.isFlipX)
	    end, 5)
	   local startPos = cc.p(0, 0)
	    -- effectPfoData.StartEffectType  = 3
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
			local tohero = self.fightUI.Panel_heros[self.fightUI.nowActiondata.target[1].position].hero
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
		animation:setScale(self.heroScale *effectPfoData.StartEffectCorrect / 100)
		if effectPfoData.Start_Flip == 0 then
			animation:setScaleX(self.heroScale*effectPfoData.StartEffectCorrect / 100)
		else
			animation:setScaleX(self.heroScale*self.isFlipX*effectPfoData.StartEffectCorrect / 100)
		end
		animation:setPosition(startPos)
		if efOrder < 0 then
			animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
		else
			animation:addTo(self.fightUI.nodes.Panel_up_effect_layer, order)
		end
		animation:setAnimation(0,"animation_"..v[3],false)
		animation:setTimeScale(self:getScaleSpeed())
	end
end

function Weapon:hitEffect(effectPfoId,maxCount,count,behithero,target,by)-- 命中
	local isMISS = false --闪避
	for i,flag in ipairs(target.flag) do
		if flag.flag == 1 then
			isMISS = true
			break
		end
	end
	-- dump(target.flag)
	if isMISS == true then
		release_print('闪避了')
		behithero:palyHitEft(target.flag, 1, math.abs(target.off_hp / maxCount),count,maxCount,1,1)
		behithero:changeBuff(target.buffer, count, maxCount)
		behithero:missAction(self.fightUI.nowActiondata.position, behithero.heroData.position, behithero)
		if by then
			self:runChufaEffectById(effectPfoId,count,maxCount,1,1)
		end
	else
		effectPfoId = tonumber(effectPfoId)
		local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
		if self._args.skinid and self._args.skinid > 0 then
			effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
		end
		if effectPfoData.HitSound > 0 then
			if g_fight_effect_play['HitSound_Channel'] then
				AudioUtils.stopFightEffect(g_fight_effect_play['HitSound_Channel'])
			end
			local Channel = AudioUtils.playFightEffect('HitSound_'..effectPfoData.HitSound)
			if Channel then
				g_fight_effect_play['HitSound_Channel'] = Channel
			end
		end  
		if #effectPfoData.u_AuxiliaryEffect > 0 then --辅命中不参与任何计算，只做表现
			for i,v in ipairs(effectPfoData.u_AuxiliaryEffect) do
				local efId = v[1]
				local order = v[2]
				local acName = "animation_"..v[3]
				local animation = GameEffect.createEffect(self.fightUI,1,efId)
			    animation:setAnimation(0,acName,false)
			    animation:setTimeScale(self:getScaleSpeed())
				local pos = {}
				if effectPfoData.AuxiliaryEffectType == 1 then
					pos = behithero:getBuffEffectPos(2)
				elseif effectPfoData.AuxiliaryEffectType == 2 then
					pos = behithero:getBuffEffectPos(3)
				elseif effectPfoData.AuxiliaryEffectType == 3 then
					pos = behithero:getBuffEffectPos(1)
				else
					pos = behithero:getBuffEffectPos(2)
				end
				animation:setPosition(pos)
				animation:setScaleY(self.heroScale)
				-- animation:setScaleX(self.heroScale*self.isFlipX)
				if effectPfoData.isScaleXAuto == 1 then
					animation:setScaleX(self.heroScale)
				else
					animation:setScaleX(self.heroScale*self.isFlipX)
				end
				if order < 0 then
					animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
				else
					animation:addTo(self.fightUI.nodes.Panel_up_effect_layer,order)
				end
			end
		end
		if #effectPfoData.u_HitEffect > 0 then --主命中
			local efId = effectPfoData.u_HitEffect[1]
			local order = effectPfoData.u_HitEffect[2]
			local acName = "animation_"..effectPfoData.u_HitEffect[3]
			local animation = GameEffect.createEffect(self.fightUI,1,efId)
			animation.effect:registerSpineEventHandler(function(frame)
	    		if string.find(frame.eventData.name,"hit") then
	    			local eventName = frame.eventData.name
	    			local _datas = string.split(eventName,"_")
					local _groupId = tonumber(_datas[2])
					local _maxCount = tonumber(_datas[3])
					local _count = _maxCount - tonumber(_datas[4]) + 1
	    			behithero:updateHp(target,count,maxCount,nil,_count,_maxCount)
					behithero:changeBuff(target.buffer, count, maxCount)
					if by then
						self:runChufaEffectById(effectPfoId,count,maxCount, _count,_maxCount)
					end
				elseif string.find(frame.eventData.name,"shakestart") then
					--self:camareMove('hitshake')
					self:checkShakesEvent(frame.eventData.name,self.isFlipX)
	    		end
	    	end, 5)
		    animation:setAnimation(0,acName,false)
		    animation:setTimeScale(self:getScaleSpeed())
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
			animation:setScaleY(self.heroScale)
			if effectPfoData.isScaleXAuto == 1 then
				animation:setScaleX(self.heroScale*self.isFlipX)
			else
				animation:setScaleX(self.heroScale)
			end
			if order < 0 then
				animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
			else
				animation:addTo(self.fightUI.nodes.Panel_up_effect_layer,order)
			end
		else 
			behithero:updateHp(target,count,maxCount)
			behithero:changeBuff(target.buffer, count, maxCount)
			if by then
				self:runChufaEffectById(effectPfoId,count,maxCount, 1, 1)
			end
		end
	end
end

function Weapon:runChufaEffectById(effectPfoId,count,maxCount)
	--overwrite
end

-- function Weapon:playDribbleNum(maxCount,count,target)
-- 	--overwrite
-- end

return Weapon