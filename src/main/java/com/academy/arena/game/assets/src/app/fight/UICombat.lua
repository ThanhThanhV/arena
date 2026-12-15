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
	self.gbosshurt = GuildCache.wboostoldemage
	self.fightUI = self._args.parentUI

	print('FightGround没找到：', self._args._type)
	if not g_tab('TAB_FightGround', self._args._type, 'ShowDamage') then
		print('FightGround没找到：', self._args._type)
		self:hide()
	end
	if self._args._type == GameConst.FIGHT_TYPE_2000 then
		self.nodes.Text_rewards:setString(g_getStrById(2242))
	end	
	if self._args._type == GameConst.FIGHT_TYPE_4003 then
		self.bosshurt = GuildCache.wbooscurdemage
	end
	for i,v in ipairs(self._root:getChildren()) do
		v:hide()
	end

	self.nodes.Panel_threeway_boss:hide()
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
	elseif self._args._type == GameConst.FIGHT_TYPE_17000 then
		self.nodes.Panel_all_hero:show()
	elseif self._args._type == GameConst.FIGHT_TYPE_5004 then
		self.nodes.Panel_all_hero:show()
	elseif self._args._type == GameConst.FIGHT_TYPE_2004 then
		self.nodes.Panel_all_hero:show()
	elseif self._args._type == GameConst.FIGHT_TYPE_4003 then
		local maxdemage = g_tabSrc('TAB_GuildBossReward')[#g_tabSrc('TAB_GuildBossReward')].u_Damage
		for i,v in ipairs(g_tabSrc('TAB_GuildBossReward')) do
			if self.gbosshurt <= v.u_Damage then
				maxdemage = v.u_Damage
				break
			end
		end
		local _ghurt =  self.gbosshurt
		self.lastmaxdemage = maxdemage
		self.nodes.LoadingBar_blood_2:setPercent(math.min(100, _ghurt/maxdemage*100))
		self.nodes.LoadingBar_blood_1:setPercent(math.min(100, _ghurt /maxdemage*100))
		self.nodes.Text_blood:setString(self.gbosshurt)
		self.nodes.Panel_guild_boss:show()
	elseif self._args._type == GameConst.FIGHT_TYPE_2003 then
		self.nodes.Button_hunter_shop:show()
		self.nodes.Panel_time:show()
		UIBase:addTouchEventListenerWithType(self.nodes.Button_hunter_shop,function ()
			g_openDlgWithName('UIHookHunterShop')
		end)
		self:addTouchEventListenerWithType(self.nodes.Button_fund, function()
			g_openUIBySouceType(256)
		end)
		local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 31)
		if data then
			self.nodes.Button_fund:hide()
			for k,m in ipairs(data.rule) do
				if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
					self.nodes.Button_fund:show()
					break
				end
			end
		end
		self:addReddot(self.__cname, self.nodes.Button_fund, -16, -24, ActivityCache.reddotHookhunterFund, 1)
		self:addReddot(self.__cname, self.nodes.Button_hunter_shop, -16, -24, ActivityCache.reddotHookhunterGift, 1)
		self:showReddot()
		self.nodes.Text_time_num:setColor(cc.c3b(0,255,5))
		self.nodes.Text_time_num:setString((g_tab("TAB_GlobleValue", 10334, 'Value') - PlayerCache.htrialRecord.challenge_count)..'/'..g_tab("TAB_GlobleValue", 10334, 'Value'))
		self.nodes.Text_time_tips:setString(string.format(g_getStrById(3774), g_tab("TAB_GlobleValue", 10335, 'Value')))
		if g_tab("TAB_GlobleValue", 10334, 'Value') <= PlayerCache.htrialRecord.challenge_count then
			self.nodes.Text_time_num:setColor(g_convertColor('#FF221D'))
		end
		self._floor = math.min(PlayerCache.htrialRecord.floor, #g_tabSrc('TAB_HunterTrial'))
		if self._floor > g_tab('TAB_GlobleValue', 10335, 'Value') then
			self.nodes.Panel_time:hide()
		end
	elseif self._args._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.SupportID then
		self.nodes.Panel_threeway_boss:show()
		local star = 0
		for i,v in ipairs(ThreeWaysCache.selectSkill) do
			star = star + v[1]
		-- 	local item = g_seekWidgetByName(self._root,"Panel_skill_"..i)
		-- 	-- local skillData = g_tab("TAB_Skill",v[2])
		-- 	local skill = Skill:create({skillId = v[2],isHide = true,isLock = 0})
		-- 	item:addChild(skill)
		end
		self.nodes.Text_star_num:setString("X"..star)
		self:setBoosHurt()	
	end
end

function UICombat:setBoosHurt()
	local battleData = self._args.parentUI.battleData
	if battleData then
		local currHp = 0
		local maxHp = 0
		-- for i,v in ipairs(battleData.def.warrior) do
		-- 	maxHp = maxHp + v.max_hp
		-- 	currHp = currHp + v.curr_hp
		-- end
		for i,v in ipairs(self.fightUI.Panel_heros) do
			if i > 9 and v.hero then
				maxHp = maxHp + v.hero.max_hp
				currHp = currHp + v.hero.curr_hp
			end
		end
		self.nodes.LoadingBar_blood_1:setPercent(currHp/maxHp*100)
		self.maxHp_19000 = maxHp
	else
		self.nodes.LoadingBar_blood_1:setPercent(100)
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
	elseif self._args._type == GameConst.FIGHT_TYPE_17000 then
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
			dump(#datalist)
			-- while true do

			-- end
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
	elseif self._args._type == GameConst.FIGHT_TYPE_5004 or self._args._type == GameConst.FIGHT_TYPE_2004 or self._args._type == GameConst.FIGHT_TYPE_5006 then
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
			dump(#datalist)
			-- while true do

			-- end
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
		if self._args._type == GameConst.FIGHT_TYPE_4003 then
			GuildCache.wbooscurdemage = self.bosshurt
		end
	end
	if self.fightGround.ShowTotalDamage == 1 then
		if self._args._type == GameConst.FIGHT_TYPE_4003 then
			self.gbosshurt = self.gbosshurt - bosshurt
			GuildCache.wboostoldemage = self.gbosshurt
			print('self.gbosshurt', self.gbosshurt)
			local lastlevel = 0
			local boxdata = 0
			local maxdemage = g_tabSrc('TAB_GuildBossReward')[#g_tabSrc('TAB_GuildBossReward')].u_Damage
			for i,v in ipairs(g_tabSrc('TAB_GuildBossReward')) do
				if self.gbosshurt <= v.u_Damage then
					maxdemage = v.u_Damage
					break
				end
				boxdata = v
				lastlevel = v.u_Damage
			end
			print('maxdemage', maxdemage)
			print('lastlevel', lastlevel)
			print('self.lastmaxdemage', self.lastmaxdemage)
			dump(boxdata)
			local curtotle = maxdemage - lastlevel
			local _ghurt =  self.gbosshurt - lastlevel
			self.nodes.LoadingBar_blood_2:setPercent(math.min(100, _ghurt/curtotle*100))
			if self.lastmaxdemage ~= maxdemage then
				self.nodes.LoadingBar_blood_1:setPercent(0)
				if not table.indexOf(GuildCache.wboosdropbox, boxdata) then
					table.insert(GuildCache.wboosdropbox, boxdata)
					self:dropBossBox(boxdata)
				end
			else
				
			end
			self:loadingBarAction(self.nodes.LoadingBar_blood_1, _ghurt /curtotle*100)
			self.lastmaxdemage = maxdemage
			self.nodes.Text_blood:setString(self.gbosshurt)
		elseif self._args._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.SupportID then
			-- self.currHp_19000 = (self.currHp_19000 or 0) + bosshurt
			-- release_print('=========================>',self.currHp_19000,self.maxHp_19000)
			-- self.nodes.LoadingBar_blood_2:setPercent(math.min(100, (self.maxHp_19000 + self.currHp_19000 )/self.maxHp_19000*100))
			-- self:loadingBarAction(self.nodes.LoadingBar_blood_1, (self.maxHp_19000 + self.currHp_19000 ) /self.maxHp_19000*100)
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

function UICombat:dropBossBox(boxdata)
	for i=1,boxdata.Box do
		local box = self.nodes.Panel_box:clone()
		local Panel_item_effect = g_seekWidgetByName(box, 'Panel_item_effect')
		local Image_box = g_seekWidgetByName(box, 'Image_box')
		box.data = g_getRewardByDropId(boxdata.DamageDrop)
		box:setScale(0.8)
		box:setPosition(cc.p(self.fightUI.nodes.Panel_hero_14:getPosition()))
		box:runAction(cc.Sequence:create(
			cc.MoveTo:create(0.3 + math.random(5)/10, cc.p(350 + math.random(600) * (0.5-math.random()), 400 + math.random(200) * (0.5-math.random()))),
			cc.DelayTime:create(2),
			cc.CallFunc:create(function ()
				self:clickBox(box)
			end)
		))
		local effect58 = GameEffect:create(self,4, 13,nil,nil,false,true)
		effect58:setAnimation(0,'animation',false)
		effect58:setPosition(cc.p(Panel_item_effect:getContentSize().width / 2, Panel_item_effect:getContentSize().height /2))
		effect58:addTo(Panel_item_effect)
		box:show()
		self:addTouchEventListenerWithType(box, handler(self, self.clickBox))
		self.fightUI.nodes.Panel_heros:addChild(box)
	end
end

function UICombat:clickBox(sender)
	local reaward
	for i,v in ipairs(sender.data) do
		if not reaward then
			reaward = v.itemId
		else
			if g_tab("TAB_Item", v.itemId, 'Quality') > g_tab("TAB_Item", reaward, 'Quality') then
				reaward = v.itemId
			end
		end
	end
	local item = G_ItemAll:icon({configid = reaward})
	item:setPosition(sender:getPosition())
	-- item:setScale(0.8)
	item:runAction(cc.Spawn:create(
		cc.Sequence:create(
			cc.MoveTo:create(0.5, cc.p(g_manager:find('UIMainHome').nodes.Button_btn_func8:getPosition())),
			cc.CallFunc:create(function ()
				item:removeFromParent()
			end)
		),
		cc.ScaleTo:create(0.5, 0.4),
		cc.FadeOut:create(0.5)
	))
	sender:stopAllActions()
	sender:removeFromParent()
	self.fightUI.nodes.Panel_heros:addChild(item)
end

function UICombat:loadingBarAction(loading,percent)
	local lastPercent = loading:getPercent()
	local op = (lastPercent - percent)/20
	local seqs = {}
	for i=1,20 do
		local delay = cc.DelayTime:create(0.015)
		local cal = cc.CallFunc:create(function ()
			loading:setPercent(lastPercent - op*i)
		end)
		table.insert(seqs,delay)
		table.insert(seqs,cal)
	end
	local seq = cc.Sequence:create(seqs)
	loading:runAction(seq)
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