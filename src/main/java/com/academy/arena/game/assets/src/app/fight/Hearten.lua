local Hearten = class('Hearten', Hero)

function Hearten:onInit()
	self.isFlipX 				= self._args.isFlipX
	self.fightUI 				= self._args.fightUI
	self.heroScale 				= 0.6
	self.needmoveback 			= false
	self.actionType 			= 1
	self.round 					= self._args.round
	self.Image_help				= self._args.Image_help
	self._root                  = self.Image_help
	self.SkillOffset            = 0
end

function Hearten:attack(actionType,needmoveback,Dark, SkillOffset)
	local PerforID = g_tab("TAB_Effect", self.fightUI.nowActiondata.configid, 'PerforID')
	local u_StartEffect = g_tab("TAB_EffectPerfor", PerforID, 'u_StartEffect')
	local BigMove = g_tab("TAB_EffectPerfor", PerforID, 'BigMove')
	if #u_StartEffect > 0 then
		for i,v in ipairs(u_StartEffect) do
			local animation = GameEffect.createEffect(self.fightUI,1,v[1])
			local order = v[2]
		    animation.effect:registerSpineEventHandler(function(frame)
		    	print('[Hearten] frame:', frame.eventData.name)
		    	if string.find(frame.eventData.name,"faqi") then
		    		local datas = string.split(frame.eventData.name,"_")
					local groupId = datas[2]
					local maxCount = 1
					local count = 1
					local effectPfoId = self:getEffectPfoIdByGroup(groupId)
		    		self:orbEffect(effectPfoId,maxCount,count)
		    		local helps = {self.fightUI.nodes.Image_help_my, self.fightUI.nodes.Image_help_other}
					local node = helps[1]
					if self.isFlipX == -1 then
						node = helps[2]
					end	
						
							for j=1,4 do
								g_seekWidgetByName(node, 'Image_help_anger_'..j):hide()
							end
				elseif string.find(frame.eventData.name,"back") then
					self:camareBack()
					self:figheBegin()
		    	end
		    end, 5)
		    local moveX = self.fightUI.Panel_center:getPositionX()
			local moveY = self.fightUI.Panel_center:getPositionY()
			local startPos = cc.p(moveX, moveY)
			local effectPfoId = self:getEffectPfoIdByGroup()
			local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
			animation:setScale(self.heroScale * 1.5*effectPfoData.StartEffectCorrect/ 100)
			if effectPfoData.Start_Flip == 0 then
				animation:setScaleX(self.heroScale *1.5* effectPfoData.StartEffectCorrect / 100)
			else
				animation:setScaleX(self.heroScale *1.5* effectPfoData.StartEffectCorrect / 100 * self.isFlipX)
			end
			animation:setPosition(startPos)
			if order < 0 then
				animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
			else
				animation:addTo(self.fightUI.nodes.Panel_up_effect_layer, 999)
			end
			animation:setAnimation(0,"animation_0",false)
			animation:setTimeScale(self:getScaleSpeed())
		end
	elseif BigMove == 2 then
		self:camareMove()
		self:showBighero(function()
			self:orbEffect(PerforID,1,1)
			self:figheBegin()
		end)
	end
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

function Hearten:runChufaEffectById(effectPfoId,count,maxCount)
	--overwrite
end

function Hearten:playDribbleNum(maxCount,count,target)
	--overwrite
end

return Hearten