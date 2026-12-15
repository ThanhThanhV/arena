local Dueldisk = class('Dueldisk', Hero)

function Dueldisk:onInit()
	self.isFlipX 				= self._args.isFlipX
	self.fightUI 				= self._args.fightUI
	self.heroScale 				= 0.3
	self.needmoveback 			= false
	self.actionType 			= 1
	self.round 					= self._args.round
	self.Image_help				= self._args.Image_help
	self._root                  = self.Image_help
	self.SkillOffset            = 0
end

function Dueldisk:attack(actionType,needmoveback,Dark, SkillOffset)
	dump(self.fightUI.nowActiondata.configid)
	local PerforID = g_tab("TAB_Effect", self.fightUI.nowActiondata.configid, 'PerforID')
	local u_StartEffects = g_tab("TAB_EffectPerfor", PerforID, 'u_StartEffect')
	dump(u_StartEffects)

	for k,u_StartEffect in ipairs(u_StartEffects) do
	
			local animation = GameEffect.createEffect(self.fightUI,1,u_StartEffect[1])
			local order = u_StartEffect[2]
			local cardid = g_tab("TAB_EffectPerfor", PerforID, 'CardId')
			animation:setSkin("card_"..g_tab("TAB_DuelCard", cardid, 'Quality'))
		    animation.effect:registerSpineEventHandler(function(frame)
		    	print('[Dueldisk] frame:', frame.eventData.name)
		    	if string.find(frame.eventData.name,"faqi") then
		    		local datas = string.split(frame.eventData.name,"_")
					local groupId = datas[2]
					local maxCount = 1
					local count = 1
					local effectPfoId = self:getEffectPfoIdByGroup(groupId)
		    		self:orbEffect(effectPfoId,maxCount,count)
				elseif string.find(frame.eventData.name,"back") then
					self:camareBack()
					self:figheBegin()
		    	end
		    	self:checkShakesEvent(frame.eventData.name,self.isFlipX)
		    end, 5)
		    local moveX = self.fightUI.Panel_center:getPositionX()
			local moveY = self.fightUI.Panel_center:getPositionY()
			local startPos = cc.p(moveX, moveY)
			animation:setScale(self.heroScale * 3)
			animation:setScaleX(self.heroScale*3*self.isFlipX)
			animation:setPosition(startPos)
			if order < 0 then
				animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
			else
				animation:addTo(self.fightUI.nodes.Panel_up_effect_layer, 999)
			end
			animation:setAnimation(0,"animation_"..u_StartEffect[3],false)
			animation:setTimeScale(self:getScaleSpeed())
			local effectPfoId = self:getEffectPfoIdByGroup()
			local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
			if effectPfoData and effectPfoData.StartSound > 0 then
				if g_fight_effect_play['StartSound_Channel'] then
					AudioUtils.stopFightEffect(g_fight_effect_play['StartSound_Channel'])
				end
				local Channel = AudioUtils.playFightEffect('StartSound_'..effectPfoData.StartSound)
				if Channel then
					g_fight_effect_play['StartSound_Channel'] = Channel
				end
			end

			local PerforID = g_tab('TAB_Effect', self.fightUI.nowConfigId, 'PerforID')
			if PerforID then
				local BigSound = g_tab('TAB_EffectPerfor', PerforID, 'BigSound')
				local BigMove = g_tab('TAB_EffectPerfor', PerforID, 'BigMove')
				if tonumber(BigSound) > 0 then
					if g_fight_effect_play['BigSound_Channel'] then
						AudioUtils.stopFightEffect(g_fight_effect_play['BigSound_Channel'])
					end
					local Channel = AudioUtils.playFightEffect(BigSound)
					if Channel then
						g_fight_effect_play['BigSound_Channel'] = Channel
					end
				end
			end
		end
end

function Dueldisk:runChufaEffectById(effectPfoId,count,maxCount)
	--overwrite
end

function Dueldisk:playDribbleNum(maxCount,count,target)
	--overwrite
end

return Dueldisk