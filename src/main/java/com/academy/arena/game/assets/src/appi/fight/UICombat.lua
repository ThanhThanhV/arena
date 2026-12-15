local UICombat = class("UICombat",UIBase)

function UICombat:onInit()
	display.loadSpriteFrames(g_getdecode("res/plist/UIFightText.plist"),g_getdecode("res/plist/UIFightText.png"))
	self.csbPath = "res/ccs/UICombat.csb"
	self:createNode()

	self.bosshurt = 0
	self.initAllpos = cc.p(self.nodes.BitmapFontLabel_all:getPosition())
	self.initTreatpos = cc.p(self.nodes.BitmapFontLabel_treat:getPosition())
	self.fightGround = g_tab('TAB_FightGround', self._args._type)
	self.scale = self.nodes.Text_total_num:getScale()

	print('FightGround没找到：', self._args._type)
	if not g_tab('TAB_FightGround', self._args._type, 'ShowDamage') then
		print('FightGround没找到：', self._args._type)
		self:hide()
	end
	if self._args._type == GameConst.FIGHT_TYPE_2000 then
		self.nodes.Text_rewards:setString(g_getStrById(2242))
	end	
	for i,v in ipairs(self._root:getChildren()) do
		v:hide()
	end


end

function UICombat:showElements()
	if self._args._type == GameConst.FIGHT_TYPE_2000 then
		self.nodes.Button_rewards:show()
		self.nodes.Button_rewards._type = GameConst.FIGHT_TYPE_2000
		self:addTouchEventListenerWithType(self.nodes.Button_rewards, handler(self, self.openRank))
		self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, PlayerCache.reddotPlanPass, 1, {tid = 2})
		self:showReddot()
	elseif self._args._type == GameConst.FIGHT_TYPE_10002 then
		self.nodes.Panel_all_hero:show()
	end
end

function UICombat:fightBegin()
	self.nodes.Text_total_num:setString(math.abs(123456))
	-- local scalemax = cc.ScaleTo:create(0.01, 1.11)
	-- local delaytime = cc.DelayTime:create(0.06)
	-- local scalemin = cc.ScaleTo:create(0.01, 0.9)
	-- local seq 	= cc.Sequence:create(scalemax, delaytime, scalemin)
end

function UICombat:setBattleIndex(index, datalist)
	if self._args._type == GameConst.FIGHT_TYPE_10002 then
		if self.battleindex ~= index then
			self.nodes.Text_type_show:hide()
			self.nodes.Text_round:setString(string.format(g_getStrById(2818), index))
			if not self.datalist then
				self.datalist = datalist
				for i=1,5 do
					local Image_round = g_seekWidgetByName(self.nodes.Panel_all_hero, 'Image_round_'..i)
					local Image_win = g_seekWidgetByName(Image_round, 'Image_win'):hide()
					local Image_lose = g_seekWidgetByName(Image_round, 'Image_lose'):hide()
					if i <= #self.datalist then
						Image_round:show()
					else
						Image_round:hide()
					end
					Image_round:setPositionX(Image_round:getPositionX() +  0.5 * (5 - #datalist) * (Image_win:getContentSize().width + 10) + 3)
				end
			end
			for i,v in ipairs(datalist) do
				if i < index then
					local Image_round = g_seekWidgetByName(self.nodes.Panel_all_hero, 'Image_round_'..i)
					local Image_win = g_seekWidgetByName(Image_round, 'Image_win')
					local Image_lose = g_seekWidgetByName(Image_round, 'Image_lose')
					if v.returncode == 1 then
						Image_win:show()
						Image_lose:hide()
					else
						Image_win:hide()
						Image_lose:show()
					end
				end
			end
			self.battleindex = index
		end
		self.nodes.Panel_all_hero:show()
	end
end

function UICombat:openRank(sender)
	if sender._type == GameConst.FIGHT_TYPE_2000 then
		-- g_openDlgWithName("UIChapterRewardBox",DlgManager._ui,{Type = 2})
		g_openDlgWithName("UITowerTarget",DlgManager._window)
	end
end

function UICombat:endFight()
	self:close()
end

function UICombat:playDribbleNum(dribblenum, bosshurt, hurtcount, timescale, round)
	self.bosshurt1 = bosshurt
	print('dribblenum, bosshurt, hurtcount, timescale:',dribblenum, bosshurt, hurtcount, timescale, 'self._args._type:', self._args._type)
	if self.fightGround and self.fightGround.s_Describe ~= '' then
		if round >= self.fightGround.BalanceRound then
			self.nodes.Text_type_show:setString(self.fightGround.s_Describe)
			self.nodes.Text_type_show:show()
		end
	end
	if self.fightGround and bosshurt < 0 then
		if self.fightGround.ShowDamage == 1 then
			-- 
			self.bosshurt = self.bosshurt + bosshurt
			self.nodes.Text_total_num:setString(math.abs(self.bosshurt))
			self.nodes.Panel_total_hurt:show()
			-- self:catActionNew()
			-- local scalemax = cc.ScaleTo:create(0.01, 1.11)
			-- local delaytime = cc.DelayTime:create(0.06)
			-- local scalemin = cc.ScaleTo:create(0.01, 0.9)
			-- local seq 	= cc.Sequence:create(scalemax, delaytime, scalemin)
			-- self.nodes.Text_total_num:runAction(seq)
			-- self.nodes.Panel_total_hurt:show()
		end
	end
	if dribblenum > 1 then
		self.nodes.BitmapFontLabel_punch:stopAllActions()
		self.nodes.BitmapFontLabel_punch:setScale(0.9)
		local scalemax = cc.ScaleTo:create(0.01, 1.11)
		local delaytime = cc.DelayTime:create(0.06)
		local scalemin = cc.ScaleTo:create(0.01, 0.9)
		local seq 	= cc.Sequence:create(scalemax, delaytime, scalemin)
		self.nodes.BitmapFontLabel_punch:setAnchorPoint(cc.p(1, 0))
		self.nodes.BitmapFontLabel_punch:runAction(seq)
		self.nodes.Panel_punch:stopAllActions()
		self.nodes.Panel_punch:show()
		self.nodes.Panel_punch:setOpacity(255)
		self.nodes.BitmapFontLabel_punch:setString(dribblenum)
		self:delayFunc(function ()
			self.nodes.Panel_punch:runAction(cc.FadeOut:create(0.2))
		end, 2 / timescale)
	end
	if hurtcount ~= 0 then
		if hurtcount > 0 then 	--治疗
			self:delayFunc(function ()
				self:catAction(
					self.nodes.Panel_treat,
					self.nodes.BitmapFontLabel_treat,
					self.nodes.BitmapFontLabel_treat_rr,
					self.nodes.Panel_effect_show,
					'show_all',
					'animation_2',
					timescale,
					hurtcount
				) 
			end
			, 0.7 / timescale)
		else
			self:delayFunc(function ()
				self:catAction(
					self.nodes.Panel_all,
					self.nodes.BitmapFontLabel_all,
					self.nodes.BitmapFontLabel_all_rr,
					self.nodes.Panel_effect_all,
					'show_treat',
					'animation_1',
					timescale,
					hurtcount
				)	
			end
			, 0.7 / timescale)
		end
	end
end

function UICombat:catActionNew()
	local actions = {}
	local a = self.bosshurt1
	local count = 3
	for j = 1,count do
		local delay = cc.DelayTime:create(0.1)
		local callFunc = cc.CallFunc:create(function ( ... )
			local add = math.floor(a/count)
			self.nodes.Text_total_num:setString(math.abs(self.bosshurt + add*j))
			self.nodes.Text_total_num:setScale(0.65)
			if j == count then
				self.nodes.Text_total_num:setString(math.abs(self.bosshurt + self.bosshurt1))
				self.nodes.Text_total_num:setScale(self.scale)
			end
		end)
		table.insert( actions, delay)
		table.insert( actions, callFunc)
	end
	
	local seq3 = cc.Sequence:create(actions)
	self.nodes.Text_total_num:runAction(seq3)
end

function UICombat:catAction(Panel_all, BitmapFontLabel_all, BitmapFontLabel_all_move, Panel_effect_all, action, animations_1, timescale, hurtcount)
	BitmapFontLabel_all:setString(hurtcount)
	BitmapFontLabel_all:hide()
	BitmapFontLabel_all_move:setString(hurtcount)
	BitmapFontLabel_all_move:hide()
	Panel_all:stopAllActions()
	Panel_all:setOpacity(255)
	Panel_all:show()
	Panel_effect_all:removeAllChildren()
	local effect58 = GameEffect:create(self,4, 58)
	effect58.effect:registerSpineEventHandler(function(frame)
		if frame.eventData.name == 'show' then
			self.BitmapFontLabel_all = BitmapFontLabel_all
			self.BitmapFontLabel_all_move = BitmapFontLabel_all_move
    		self._actions:play(action,false)
    	else
    		Panel_all:runAction(cc.FadeOut:create(0.18))
    		effect58:runAction(cc.FadeOut:create(0.18))
    	end
    end, 5)
	effect58:setAnimation(0,animations_1,false)
	effect58:setPosition(cc.p(Panel_effect_all:getContentSize().width / 2, 13))
	effect58:setTimeScale(timescale)
	effect58:addTo(Panel_effect_all)
end

function UICombat:actionsCallBackEventBase(frame)
	self.BitmapFontLabel_all:show()
	self.BitmapFontLabel_all_move:show()
end

return UICombat