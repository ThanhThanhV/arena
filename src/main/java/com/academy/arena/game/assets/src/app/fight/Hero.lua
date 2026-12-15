local Hero = class("Hero",UIBase)

local OrbMoveSpeed = 1500
function Hero:onInit()
	self.csbPath = "res/ccs/Hero.csb"
	self:createNode(nil,false)
	self.needRealease = false
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.buffEffectPosName = {"head","body","foot"}
	self.heroData = self._args.heroData
	self.heroInfo = self._args.heroData
	self.parentPos = self._args.parentPos
	self.parentInitOrder  = self._args.initOrder
	self.heroLocalData = g_tab("TAB_Hero",self.heroData.configid)
	self.isFlipX = self._args.isFlipX
	self.fightUI = self._args.fightUI
	self.reinforcement = self._args.reinforcement
	self.raceFightGround = {
		GameConst.FIGHT_TYPE_2011,
		GameConst.FIGHT_TYPE_2012,
		GameConst.FIGHT_TYPE_2013,
		GameConst.FIGHT_TYPE_2014,
        GameConst.FIGHT_TYPE_2015,
	}
	self.RoleShapesID = self:getResId(self._args._monsterInsts, self.heroData.configid,self.heroData.star, self.heroData.skinid)
	--dump('self.RoleShapesID', self.RoleShapesID)
	self.max_hp = 0
	self.curr_hp = 0
	self.heroScale = 0.3
	if GAME_NAME == "xiyou" then
		self.heroScale = 1
	end
	self.dribblenum = 0
	self.dribblehurt = 0
	self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
	self.Panel_title:hide()
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
        "common_32.png",
        "common_382.png",
	}
	self.specialBuffType = {} --特殊效果
	self.specialBuffList = {} --特殊效果
	self.actionkey = ''
	self:initUI()
	self:setSize()
	self.isRoleready = false
	self:drawHeros()
	self:addRaceEff()
	-- self:addAidEffect()
end

function Hero:setSize()
	-- 150 * 0.3 / 100
	if self._args._monsterInsts then
		local tabName = "TAB_Monster"
		if table.indexOf(self.raceFightGround,self.fightUI._type ) then
			tabName = "TAB_MonsterEX"
		elseif self.fightUI._type == GameConst.FIGHT_TYPE_19000 then
			tabName = "TAB_MonsterEX"
		elseif self.fightUI._type == GameConst.FIGHT_TYPE_5006 then
			tabName = "TAB_MonsterEX"
		end
		local Size = tonumber( g_tab(tabName,self.heroData.configid,"Size"))
		self.heroScale = Size * 0.3 / 100
		dump(self.heroScale)
	end
end

function Hero:initUI( ... )
	self.Text_hero_lv = g_seekWidgetByName(self._root,"Text_hero_lv")
	self.Panel_buff = g_seekWidgetByName(self._root,"Panel_buff"):hide()
	self.LoadingBar_hp_action = g_seekWidgetByName(self._root,"LoadingBar_hp_action")
	self.Image_type = g_seekWidgetByName(self._root,"Image_type")
	self.ListView_buff = g_seekWidgetByName(self._root,"ListView_buff")
	self.LoadingBar_hp = g_seekWidgetByName(self._root,"LoadingBar_hp")
	self.Image_2 = g_seekWidgetByName(self._root,"Image_2")

	self.LoadingBar_hp:setPercent(self.curr_hp*100/self.max_hp)
	self:playPercent(self.LoadingBar_hp_action,self.curr_hp * 100/ self.max_hp)
	self.Text_hero_lv:setString(self.heroData.lv)
end

function Hero:initFightData(heroData, roundIndex, notbuff)
	self.heroData = heroData
	self.heroLocalData = g_tab("TAB_Hero",heroData.configid)
	self.max_hp = heroData.max_hp
	self.curr_hp = heroData.curr_hp
	if g_is_ios_check then
		self.heroData.skinid = 0
	else
		local tabName = "TAB_Monster"
		if table.indexOf(self.raceFightGround,self.fightUI._type ) then
			tabName = "TAB_MonsterEX"
		elseif self.fightUI._type == GameConst.FIGHT_TYPE_19000 then
			tabName = "TAB_MonsterEX"
		elseif self.fightUI._type == GameConst.FIGHT_TYPE_5006 then
			tabName = "TAB_MonsterEX"
		end	
		print("tabName==",tabName)
		if self._args._monsterInsts and heroData.configid and  g_tab(tabName,heroData.configid,"SkinId") > 0 then
			self.heroData.skinid = g_tab(tabName,heroData.configid,"SkinId")
		end
	end
	if self.curr_hp == 0 then
		if self.actionkey == 'death' then
		else
			self.Panel_hero:hide()
			self.Panel_title:hide()
		end
	else
		if notbuff then
		else
			if heroData.buffer then
				self:changeBuff(heroData.buffer, 1, 1)
			end
		end
		self.Panel_hero:show()
		self.Panel_title:show()
		self:showRaceEff()
		self.LoadingBar_hp:setPercent(self.curr_hp*100/self.max_hp)
		self:playPercent(self.LoadingBar_hp_action,self.curr_hp * 100/ self.max_hp)
		self.Text_hero_lv:setString(self.heroData.level)
	end
	if roundIndex and self.buffData then --特殊效果 变身
		self:specialBuffHandler('rbody')
	end
end

function Hero:addRaceEff()
	-- if self:getHeroRace() == 4 then
	-- 	if self.heroData.star >= 6 and self.heroData.star < 10 then
	-- 		self:eff(143,self.nodes.Panel_effect_1)
	-- 	elseif self.heroData.star >= 10 then
	-- 		self:eff(143,self.nodes.Panel_effect_1)
	-- 		self:eff(144,self.nodes.Panel_effect_2)
	-- 	end
	-- elseif self:getHeroRace() == 5 then
	-- 	if self.heroData.star >= 6 and self.heroData.star < 10 then
	-- 		self:eff(140,self.nodes.Panel_effect_1)
	-- 	elseif self.heroData.star >= 10 then
	-- 		self:eff(140,self.nodes.Panel_effect_1)
	-- 		self:eff(141,self.nodes.Panel_effect_2)
	-- 		self:eff(142,self.nodes.Panel_effect_3)
	-- 	end
	-- elseif self:getHeroRace() == 3 or self:getHeroRace() == 2 or self:getHeroRace() == 1 then
	-- 	if self.heroData.star >= 6 and self.heroData.star < 10 then
	-- 		self:eff(145,self.nodes.Panel_effect_1)
	-- 	elseif self.heroData.star >= 10 then
	-- 		self:eff(145,self.nodes.Panel_effect_1)
	-- 		self:eff(146,self.nodes.Panel_effect_2)
	-- 	end
	-- end
end

function Hero:eff(id,node )
	local effect  = GameEffect.createEffect(self,4,id,nil,nil,false,false)
    effect:addTo(node)
	effect:setScale(0.5)
	effect:setPosition(node:getContentSize().width/2,0)
	effect:setAnimation(0,"animation",true)
	effect:setTimeScale(self:getScaleSpeed())
end

function Hero:hideRaceEff()
	-- self.nodes.Panel_effect_1:hide()
	-- self.nodes.Panel_effect_2:hide()
	-- self.nodes.Panel_effect_3:hide()
end	
function Hero:showRaceEff()
	-- self.nodes.Panel_effect_1:show()
	-- self.nodes.Panel_effect_2:show()
	-- self.nodes.Panel_effect_3:show()
end	
function Hero:getResId(_monsterInsts, configid, star, skinid)
	local tabName = "TAB_Monster"
	if table.indexOf(self.raceFightGround,self.fightUI._type ) then
		tabName = "TAB_MonsterEX"
	elseif self.fightUI._type == GameConst.FIGHT_TYPE_19000 then
		tabName = "TAB_MonsterEX"
	elseif self.fightUI._type == GameConst.FIGHT_TYPE_5006 then
		tabName = "TAB_MonsterEX"
	end
	if _monsterInsts == true then
		if not g_tab(tabName,configid,"RoleShapesID") then
			-- print('Monster没有！！！ TAB_Monster', configid)
		end
		if g_tab(tabName,configid,"SkinId") and g_tab(tabName,configid,"SkinId") > 0 then
			self.heroData.skinid = g_tab(tabName,configid,"SkinId")
			return g_tab(tabName,configid,"RoleShapesID")..g_tab('TAB_Skin', g_tab(tabName,configid,"SkinId"), 's_ModelId')
		end
		return g_tab(tabName,configid,"RoleShapesID")
	end
	if not LocalData.getHeroBaseInfo(configid,star) then
		-- print('Hero没有！！！ configid,star', configid,star)
	end
	if skinid and skinid > 0 then
		return LocalData.getHeroBaseInfo(configid,star).RoleShapesID..g_tab("TAB_Skin", skinid, 's_ModelId')
	end
	return LocalData.getHeroBaseInfo(configid,star).RoleShapesID
end

function Hero:getHeroRace()
	local tabName = "TAB_Monster"
	if table.indexOf(self.raceFightGround,self.fightUI._type ) then
		tabName = "TAB_MonsterEX"
	end
	if self.fightUI._type == GameConst.FIGHT_TYPE_19000 then
		tabName = "TAB_MonsterEX"
	elseif self.fightUI._type == GameConst.FIGHT_TYPE_5006 then
		tabName = "TAB_MonsterEX"
	end
	if self._args._monsterInsts == true then
		if not g_tab(tabName,self.heroData.configid,"HeroRace") then
			-- print('Monster没有！！！ TAB_Monster', self.heroData.configid)
		end
		return g_tab(tabName,self.heroData.configid,"HeroRace")
	end
	if not g_tab("TAB_Hero",self.heroData.configid,"HeroRace") then
		-- print('Hero没有！！！ configid', self.heroData.configid)
	end
	return g_tab("TAB_Hero",self.heroData.configid,"HeroRace")
end

function Hero:addAidEffect()
	self.aideffect = nil
	if not self._args._monsterInsts and self.heroData.aidstarid and self.heroData.aidstarid > 0 then
		local AidProject = g_tab("TAB_Hero",self.heroData.configid,"AidProject")
		for i,v in ipairs(g_tabSrc('TAB_AidProject')) do
			if v.Round > 0 and v.GroupId == AidProject and v.StarId == self.heroData.aidstarid then
				self.aideffect = true
				if self.heroInfo.stand_id and self.heroInfo.stand_id ~= 0 then
					self.standeffect = true
				end
				for j=1,v.Round do
					local endfunc
					if j == v.Round then
						endfunc = function()
							-- local func = function()
								self.aideffect = nil
								if self.aidtrackfunc then
									self.aidtrackfunc()
									self.aidtrackfunc = nil
								end
							-- end
							-- if self.standeffect then
							-- 	self:addStandEfeect(func)
							-- 	return
							-- else
							-- 	func()
							-- end
						end
						local id = 187
						local round = v.Round
		    			if v.Round > 3 then
		    				id = 246
		    				round = v.Round - 3
		    			end	
						local effect  = GameEffect.createEffect(self,4,id,nil,endfunc)
					   	effect:setScaleY(self.heroScale)
						effect:setScaleX(self.heroScale*self.isFlipX)
						effect:setPosition(self.Panel_hero:getContentSize().width/2,self.Panel_hero:getContentSize().height/2)
						effect:addTo(self.Panel_hero, -1)
						effect:setAnimation(0,"level"..round..'_start',false)
						effect:setTimeScale(self:getScaleSpeed())
					end
				end
				break
			-- else
			-- 	if self.heroInfo.stand_id and self.heroInfo.stand_id ~= 0 then
			-- 		local func = function()
			-- 			if self.aidtrackfunc then
			-- 				self.aidtrackfunc()
			-- 				self.aidtrackfunc = nil
			-- 			end
			-- 		end
			-- 		self:addStandEfeect(func)
			-- 	end 
			end
		end
	end
end

function Hero:addStandEfeect(endfunc)
	self.standffect = nil
	if self.heroInfo.stand_id and self.heroInfo.stand_id ~= 0 then
		self.standffect = true
		-- local standData = HeroCache.getHeroStandByid(self.heroInfo.id)
		local acName = "animation"
		local effect = GameEffect.createEffect(self,1,self.heroInfo.configid,nil,function()
			if endfunc then
				endfunc()
			end
			if self.standtrackfunc then
				self.standtrackfunc()
				self.standffect = nil
			end
			self.standffect = nil
		end)
	   	effect:setScaleY(self.heroScale)
		effect:setScaleX(self.heroScale*self.isFlipX)
		effect:setPosition(self.Panel_hero:getContentSize().width/2,0)
		effect:setAnimation(0,acName,false)
		effect:addTo(self.Panel_hero)
		effect:setTimeScale(self:getScaleSpeed())
	end
	
end

function Hero:drawHeros()
	self.reinforcement = 1
	if self.reinforcement == 1 or SkeletonCache:iscached(self.RoleShapesID) then
		self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
		self:holdon()
		self.animation:setScaleY(self.heroScale)
		self.animation:setScaleX(self.heroScale*self.isFlipX)
		self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
		self.animation:addTo(self.Panel_hero)
		self.isRoleready = true
	else
		-- SkeletonCache:cacheShapes(self.RoleShapesID)

		-- self.tempeffect = SkeletonCache:getCachebyShapesID(self.RoleShapesID, 'sbody')
		-- self.tempeffect:setAnimation(0,"holdon",true)
		-- self.tempeffect:setTimeScale(self:getScaleSpeed())
		-- self.tempeffect:setScaleY(self.heroScale)
		-- self.tempeffect:setScaleX(self.heroScale*self.isFlipX)
		-- self.tempeffect:setPosition(self.Panel_hero:getContentSize().width/2,0)
		-- self.tempeffect:addTo(self.Panel_hero)

		self.tempeffect = GameEffect.createEffect(self.fightUI,0,self.RoleShapesID,nil,handler(self,self.holdonCompleteCheck),true)
		self.tempeffect:setAnimation(0,"holdon",true)
		self.tempeffect:setTimeScale(self:getScaleSpeed())
		self.tempeffect:setScaleY(self.heroScale)
		self.tempeffect:setScaleX(self.heroScale*self.isFlipX)
		self.tempeffect:setPosition(self.Panel_hero:getContentSize().width/2,0)
		self.tempeffect:addTo(self.Panel_hero)
		-- self.isRoleready = true
		

		-- self.tempeffect.parent = self.Panel_hero
		-- self.tempeffect.animationKey = "sbody".."_"..self.RoleShapesID
		-- table.insert(GameEffect.allEffect,self.tempeffect)


		-- if GAME_NAME == "xiyou" then
		-- 	self.tempeffect.effect:registerSpineEventHandler(handler(self, self.holdonCompleteCheck), sp.EventType.ANIMATION_COMPLETE)
		-- else
		-- 	self.tempeffect:registerSpineEventHandler(handler(self, self.holdonCompleteCheck), sp.EventType.ANIMATION_COMPLETE)
		-- end
	end

	self.Image_type:loadTexture(self.raceImgs[self:getHeroRace()],1)

end

function Hero:holdonCompleteCheck()
	if not self.isRoleready then
		-- if SkeletonCache:iscached(self.RoleShapesID) then
			self.tempeffect.effect:hide()
			self.tempeffect.effect:runAction(cc.RemoveSelf:create())

			self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
			self:holdon()
			self.animation:setScaleY(self.heroScale)
			self.animation:setScaleX(self.heroScale*self.isFlipX)
			self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
			self.animation:addTo(self.Panel_hero)
			self.isRoleready = true
			
			self:checkHeroIsDead()
		-- end
	end
end

function Hero:runTo(toPostion, runCall, delaytime)
	delaytime = delaytime or 0.01
	self:move()
	local delay = cc.DelayTime:create(delaytime)
	local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(self.parentPos.x, self.parentPos.y))
	local attckFunc = cc.CallFunc:create(function ()
		self:holdon()
		if runCall then
			runCall()
		end
	end)
	local seq = cc.Sequence:create(delay,move,attckFunc)
	self.fightUI.Panel_heros[toPostion]:runAction(seq)
end

function Hero:playPercent(loading,percent)
	loading:stopAllActions()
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

function Hero:getScaleSpeed( ... )
	return self.fightUI.playSpeedScale[self.fightUI.playSpeed]
end

function Hero:move()
	print('ani move', self.RoleShapesID)
	self.actionkey = 'move'
	self.animation:setAnimation(0,"move",true)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:death()
	print('ani death', self.RoleShapesID)
	self.actionkey = 'death'
	self.animation:setAnimation(0,"death",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:behit()
	print('ani behit', self.RoleShapesID)
	self.actionkey = 'behit'
	self.animation:setAnimation(0,"behit",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:att()
	release_print('ani att', self.RoleShapesID)
	self.actionkey = 'att'
	self.animation:setAnimation(0,"att",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:skill()
	print('ani skill', self.RoleShapesID)
	self.actionkey = 'skill'
	self.animation:setAnimation(0,"skill",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:holdon()
	print('ani holdon', self.RoleShapesID)
	if self.actionkey ~= 'holdon' then
		self.animation:setTimeScale(self:getScaleSpeed())
		local ishas = false
		if self.buffData and next(self.buffData) then
			for i,v in ipairs(self.buffData) do
				if 140 == g_tab("TAB_Buffer",v.configid,'Type') then
					ishas = true
					break
				end
			end
		end
		if ishas then
			self.actionkey = 'shihua'
			self.animation:setAnimation(0,"shihua",true)
		else
			self.actionkey = 'holdon'
			self.animation:setAnimation(0,"holdon",true)
		end
	end
end

function Hero:ultimateskill()
	print('ani ultimateskill', self.RoleShapesID)
	self.actionkey = 'ultimateskill'
	self.animation:setAnimation(0,"ultimateskill",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill()
	print('ani superskill', self.RoleShapesID)
	self.actionkey = 'superskill'
	self.animation:setAnimation(0,"superskill",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill2()
	print('ani superskill2', self.RoleShapesID)
	self.actionkey = 'superskill2'
	self.animation:setAnimation(0,"superskill2",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill3()
	print('ani superskill3', self.RoleShapesID)
	self.actionkey = 'superskill3'
	self.animation:setAnimation(0,"superskill3",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill4()
	print('ani superskill4', self.RoleShapesID)
	self.actionkey = 'superskill4'
	self.animation:setAnimation(0,"superskill4",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill5()
	print('ani superskill5', self.RoleShapesID)
	self.actionkey = 'superskill5'
	self.animation:setAnimation(0,"superskill5",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:superskill6()
	print('ani superskill6', self.RoleShapesID)
	self.actionkey = 'superskill6'
	self.animation:setAnimation(0,"superskill6",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:go( ... )
	print('ani go', self.RoleShapesID)
	self.actionkey = 'go'
	self.animation:setAnimation(0,"go",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:back( ... )
	print('ani back', self.RoleShapesID)
	self.actionkey = 'back'
	self.animation:setAnimation(0,"back",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:linkg( ... )
	print('ani linkg', self.RoleShapesID)
	self.actionkey = 'linkg'
	self.animation:setAnimation(0,"linkg",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:linkb( ... )
	print('ani linkb', self.RoleShapesID)
	self.actionkey = 'linkb'
	self.animation:setAnimation(0,"linkb",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:black( ... )
	print('ani black', self.RoleShapesID)
	self.actionkey = 'black'
	self.animation:setAnimation(0,"black",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:helperblack( ... )
	print('ani helper_black', self.RoleShapesID)
	self.actionkey = 'helper_black'
	self.animation:setAnimation(0,"helper_black",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:helperskill( ... )
	print('ani helper_skill', self.RoleShapesID)
	self.actionkey = 'helper_skill'
	self.animation:setAnimation(0,"helper_skill",false)
	self.animation:setTimeScale(self:getScaleSpeed())
	self:camareMove()
	self:showBighero()
end

function Hero:helperholdon( ... )
	print('ani helper_holdon', self.RoleShapesID)
	self.actionkey = 'helper_holdon'
	self.animation:setAnimation(0,"helper_holdon",false)
	self.animation:setTimeScale(self:getScaleSpeed())
end

function Hero:setAttack(actionType,tohero,SkillOffset,needmoveback,Dark)
	self.SkillOffset = SkillOffset
	self.needmoveback = needmoveback
	self.tohero = tohero
	self.actionType = actionType
	self.Dark = Dark
	self.isActioning = true
	if self.aideffect then
		self.aidtrackfunc = handler(self, self.linkg)
	-- elseif self.standffect then
	-- 	self.standtrackfunc = handler(self,self.linkg)
	else
		self:linkg()
	end
end

function Hero:attack(actionType,needmoveback,Dark, SkillOffset)
	-- print('-=-=-新出手开始-=-=-新出手开始-=-=-新出手开始-=-=-新出手开始-=-=-=-=：configid', self.heroData.configid)
	if needmoveback then
		self.dribblenum = 0
		self.dribblehurt = 0
	end
	self.SkillOffset = SkillOffset
	self.needmoveback = needmoveback
	self.actionType = actionType
	self.Dark = Dark
	self.isActioning = true
	if self.aideffect then
		self.aidtrackfunc = handler(self, self.attackAction)
	-- elseif self.standffect then
	-- 	self.standtrackfunc = handler(self,self.attackAction)
	else
		self:attackAction()
	end
end

function Hero:attackAction()
	if self.actionType == 0 then
		self:eventfunc("chufa_1_1_1")
	elseif self.actionType == 1 then
		self:att()
		-- print('-=-=-=-=-=-=--='..self.heroData.configid..':1技能')
	elseif self.actionType == 2 then
		self:skill()
		-- print('-=-=-=-=-=-=--='..self.heroData.configid..':2技能')
	elseif self.actionType == 3 then
		self:ultimateskill()
		-- print('-=-=-=-=-=-=--='..self.heroData.configid..':3技能')
	elseif self.actionType == 4 then
		self:superskill()
		-- print('-=-=-=-=-=-=--='..self.heroData.configid..':4技能')
	elseif self.actionType == 5 then
		self:superskill2()
	elseif self.actionType == 6 then
		self:superskill3()
	elseif self.actionType == 7 then
		self:superskill4()
	elseif self.actionType == 8 then
		self:superskill5()
	elseif self.actionType == 9 then
		self:superskill6()
	end
	dump(self.heroData)
	-- if self.heroData.configid == 62504 and self.actionType == 2 or self.actionType == 3 then   --王思聪要求写死
	-- 	if AudioUtils.isOpenMusic then
	-- 		self.isOpenMusic = true
	-- 		GameUserDefault.setMusicSetting()
	-- 	end
	-- end
	self:elementShowOrHide(false)
	self:showBighero()
	if GAME_NAME == "xiyou" then
		self:playActionEffect()
	end

	local effectPfoId = self:getEffectPfoIdByGroup()
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if self._args.skinid and self._args.skinid > 0 and self.heroData.wtype == 2 then
		effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
	end
	-- for temp
	if effectPfoData and effectPfoData.StartSound > 0 then
		if g_fight_effect_play['StartSound_Channel'] then
			AudioUtils.stopFightEffect(g_fight_effect_play['StartSound_Channel'])
		end
		local Channel = AudioUtils.playFightEffect('StartSound_'..effectPfoData.StartSound)
		if Channel then
			g_fight_effect_play['StartSound_Channel'] = Channel
		end
	end
end

function Hero:playActionEffect()
	local effectPfoId = self:getEffectPfoIdByGroup()
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	for i,v in ipairs(effectPfoData.u_ActionEffect) do
			local efId = v[1]
			local efOrder = v[2]
			local animation = GameEffect.createEffect(self,1,efId)
		    animation:setTimeScale(self:getScaleSpeed())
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
			if efOrder < 0 then
				animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, efOrder)
			else
				animation:addTo(self.fightUI.nodes.Panel_up_effect_layer, 990)
			end
			animation:setAnimation(0,"animation_"..v[3],false)
			animation:setTimeScale(self:getScaleSpeed())
			-- animation.effect:setTimeScale(self:getScaleSpeed())
	end
end

function Hero:isAttackActions(name)
	local actions = {"att","skill","ultimateskill","superskill", 'superskill2','superskill3','superskill4','superskill5','superskill6'}
	for i,v in ipairs(actions) do
		if string.find(name, v) then
			return true
		end
	end
end

function Hero:isDeathorHit(name)
	local actions = {"behit","death"}
	for i,v in ipairs(actions) do
		if name == v then
			return true
		end
	end
end

function Hero:reBirth()
	self.Panel_hero:show()
	self.Panel_title:show()
	self:showRaceEff()
end

function Hero:camareMove(hitshake)
	self.fightUI:camareMove(hitshake)
end

function Hero:camareBack( ... )
	self.fightUI:camareBack()
end

function Hero:showBighero(callBack)
	if self.fightUI.nowConfigId then
		local PerforID = self:getEffectPfoIdByGroup()
		if self._args.skinid and self._args.skinid > 0 and self.heroData.wtype == 2 then
			PerforID 		= g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor
		end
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
			if tonumber(BigMove) > 0 then
				if tonumber(BigMove) == 1 and self.fightUI.bigmove and self.fightUI.bigmove.showBigheroByid then
					if self._args._monsterInsts == true then
						local tabName = "TAB_Monster"
						if table.indexOf(self.raceFightGround,self.fightUI._type ) then
							tabName = "TAB_MonsterEX"
						elseif self.fightUI._type == GameConst.FIGHT_TYPE_19000 then
							tabName = "TAB_MonsterEX"
						elseif self.fightUI._type == GameConst.FIGHT_TYPE_5006 then
							tabName = "TAB_MonsterEX"
						end
						local Icon = g_tab(tabName,self.heroData.configid, 'Icon')
						if self.heroData.skinid and self.heroData.skinid > 0 then
							Icon = Icon..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
						end
						self.fightUI.bigmove:showBigheroByid(Icon, self:getScaleSpeed())
					else
						local base = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star)
						local PictureID = base.PictureID
						if self.heroData.skinid and self.heroData.skinid > 0 then
							PictureID = PictureID..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
						end
						self.fightUI.bigmove:showBigheroByid(PictureID, self:getScaleSpeed())
					end
				elseif tonumber(BigMove) == 2 and self.fightUI.bigmovenew and self.fightUI.bigmovenew.showBigheroByid then
					-- if self._args._monsterInsts == true then
					-- 	local Icon = g_tab("TAB_Monster",self.heroData.configid, 'Icon')
					-- 	if self.heroData.skinid and self.heroData.skinid > 0 then
					-- 		Icon = Icon..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
					-- 	end
					-- 	self.fightUI.bigmovenew:showBigheroByid(Icon, self:getScaleSpeed(), self.isFlipX)
					-- else
					-- 	local base = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star)
					-- 	local PictureID = base.PictureID
					-- 	if self.heroData.skinid and self.heroData.skinid > 0 then
					-- 		PictureID = PictureID..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
					-- 	end
						self.fightUI.bigmovenew:showBigheroByid(g_tab('TAB_Hearten', self._args.configid, 'PetIcon'), self:getScaleSpeed(), self.isFlipX, callBack)
					-- end
				end
			end
		end
	end
end

function Hero:elementShowOrHide(bool)
	if self.__cname ~= 'Weapon' and self.__cname ~= 'Hearten' and self.__cname ~= 'UIFirstHero' and self.__cname ~= 'UIFirstWeapon' and self.__cname ~= 'Dueldisk' then
		if bool and self.heroData.position > 0 then
			self.Panel_title:show()
			self:showRaceEff()
		else
			self.Panel_title:hide()
			self:hideRaceEff()
		end
		if self.buffEffects then
			for i,effect in ipairs(self.buffEffects) do
				if bool then
					effect:setOpacity(255)
				else
					effect:setOpacity(0)
				end
			end
		end
	end
end

function Hero:checkActionsEnd(name)
	if name == "behit" then
		if self.isActioning then
		else
			self:holdon()
		end
	elseif name == "death" then
		self.Panel_hero:hide()
		self.Panel_title:hide()
		self:holdon() --复活时立刻显示
		self:hideRaceEff()
		if self.curr_hp and self.curr_hp  > 0 then --连续by死亡，立马复活的情形（此时已复活但death动作还没播完的）
			self.Panel_hero:show()
			self.Panel_title:show()
			self:showRaceEff()
		end
		
	elseif name == "linkg" then
		self:elementShowOrHide(false)
		self:go()
		local isNeedMove = self.isNeedMove
		local tohero = self.tohero
		local toPos = tohero.heroData.position
		local heroPosition = self.heroData.position

		-- print(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>",isNeedMove,self:getEffectPfoIdByGroup(),#g_tab("TAB_EffectPerfor",self:getEffectPfoIdByGroup(),"u_SceneEffectId"))
		-- dump(g_tab("TAB_EffectPerfor",self:getEffectPfoIdByGroup(),"u_SceneEffectId"))
		local moveFunc = cc.CallFunc:create(function ( ... )
			local effectPfoData = g_tab("TAB_EffectPerfor",self:getEffectPfoIdByGroup())
			local sceneId = effectPfoData.u_SceneEffectId
			-- local sceneId = g_tab("TAB_EffectPerfor",42515120,"u_SceneEffectId")

			-- if #sceneId ~= 0  then
			-- 	local eff = GameEffect.createEffect(self.fightUI,1,sceneId[1])
			-- 	eff:setAnimation(0,"animation_"..sceneId[3],false)
			-- 	eff:setPosition(cc.p(display.width/2, display.height/2))
			-- 	eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,sceneId[2] )
			-- 	-- local speeData = g_tab("TAB_Sceneeffect",tonumber(sceneId))
			-- 	-- eff:setTimeScale(speeData.Time/speeData.Playtime)
			-- 	-- self.fightUI:panel_hide()
			-- 	if effectPfoData.SceneReversal == 1 then
			-- 		eff:setScaleX(self.isFlipX)
			-- 	end
			-- 	self.fightUI.Panel_fight_black:hide()
			-- end
		end)
		local attckFunc = cc.CallFunc:create(function ()
			self:camareMove()
			self:attack(self.actionType, self.needmoveback, self.Dark, self.SkillOffset)
		end)
		local SkillOffset = self.SkillOffset
		if isNeedMove == 1 then -- 近战
			local moveX = 0
			local pos = tohero.parentPos
			if self.isFlipX == 1 then
				moveX = pos.x - self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			else
				moveX = pos.x + self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			end
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,pos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 2 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 3 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 4 then
			local moveX = self.fightUI.Panel_center:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_center:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 5 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 1  --左
			else 
				heroAword = 2  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 6 then  		--打一列，列面前
			local colpos = 0
			if toPos > 9 then
				colpos = ((toPos - 10) % 3) + 10
			else
				colpos = (toPos % 3)
				if colpos == 0 then
					colpos = 3
				end
			end
			local colParentpos = cc.p(self.fightUI.Panel_heros[colpos]:getPosition())
			local moveX = 0
			if self.isFlipX == 1 then
				moveX = colParentpos.x - self.fightUI.Panel_heros[colpos]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			else
				moveX = colParentpos.x + self.fightUI.Panel_heros[colpos]:getContentSize().width
				moveX = moveX - SkillOffset*self.isFlipX
			end
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,colParentpos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		elseif isNeedMove == 7 or isNeedMove == 8 then  		--打1排 || 打2排
			local top = 0
			local ttop = 0
			for i,v in ipairs(self.fightUI.nowActiondata.target) do
				top = math.max(top, v.position)
			end
			if top < 10 then
				if top < 4 then
					ttop = 2
				elseif top < 7 then
					ttop = 5
					if isNeedMove == 8 then
						ttop = 2
					end
				else
					ttop = 8
					if isNeedMove == 8 then
						ttop = 5
					end
				end
			else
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
			local move = cc.MoveTo:create(0.15/self:getScaleSpeed(),cc.p(moveX,ttopParentpos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			local seq2 = cc.Sequence:create(delay,moveFunc)
			local spa = cc.Spawn:create(seq2,seq)
			self.fightUI.Panel_heros[heroPosition]:runAction(spa)
		end
	elseif name == "linkb" then	
		if self.linkbcontinue then
			self:linkbcontinue()
			self.linkbcontinue = nil
		else	
			self:holdon()
			self:figheBegin()
			self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
		end
	elseif name == 'back' then
		
	end
	
end

function Hero:endfunc(event)
	self:checkActionsEnd(event.animation)
end


function Hero:getEffectPfoIdByGroup(groupId)
	local PerforID = g_tab("TAB_Effect",self.fightUI.nowActiondata.configid,"PerforID")
	if self.heroData and self.heroData.skinid and self.heroData.skinid > 0 and (self.heroData.wtype == 1 or self.heroData.wtype == 5 or self.heroData.wtype == 4) then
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
	if (PerforID == 1001 or PerforID == 1002) then
		local tempPerforID = self.heroData.configid .. "010"
		if table.indexOf(self.specialBuffType, GameConst.BUFFER.TYPE_108) then
			tempPerforID = self.heroData.configid .. "610"
		end
		if g_tab('TAB_EffectPerfor',tonumber(tempPerforID)) then
			PerforID = tonumber(tempPerforID)
		end
	end
	return tonumber(PerforID)
end

function Hero:getEffectFixvalByGroup(groupId)
	-- groupId = tonumber(groupId)
	-- dump(groupId)
	-- for i,v in ipairs(self.fightUI.nowFireData) do
	-- 	local perforid = g_tab("TAB_Effect",v.configid,"PerforID")
	-- 	local group = g_tab("TAB_EffectPerfor",perforid,"GroupID")
	-- 	if group == groupId then
	-- 		dump(v.configid)
	-- 		-- dump(g_tab("TAB_Effect",v.configid,"FixedValue"))
	-- 		return g_tab("TAB_Effect",v.configid,"FixedValue")
			for i,target in ipairs(self.fightUI.nowActiondata.target) do
				if target.position == self.heroData.position then
					for i,buffer in ipairs(target.buffer) do
						if g_tab('TAB_Buffer', buffer.configid, 'Type') == GameConst.BUFFER.TYPE_108 then
							return  g_tab("TAB_Buffer",buffer.configid,"FixedValue")
						end
					end
				end
			end
			
	-- 	end
	-- end
end

function Hero:getEffectIdByPfoid(pfoid)
	-- pfoid = tonumber(pfoid)
	-- for i,v in ipairs(self.fightUI.nowFireData) do
	-- 	local perforid = g_tab("TAB_Effect",v.configid,"PerforID")
	-- 	if perforid == pfoid then
	-- 		return v.configid
			return self.fightUI.nowActiondata.configid
	-- 	end
	-- end
end

function Hero:eventfunc(eventName)
	release_print(self.__cname, debug.getinfo(1).currentline, 'RoleShapesID'..self.RoleShapesID, "eventfunc.name:"..eventName)
	if eventName == "back" then
		-- if self.heroData.configid == 62504 and self.actionType == 2 or self.actionType == 3 then
		-- 	if self.isOpenMusic then
		-- 		self.isOpenMusic = nil
		-- 		GameUserDefault.setMusicSetting()
		-- 	end
		-- end
		if self.needmoveback then
			self:backFunc()
		else
			release_print(self.__cname, debug.getinfo(1).currentline, 'RoleShapesID'..self.RoleShapesID, "eventfunc.name:"..eventName)
			self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
			self:figheBegin(nil, true)
		end
	elseif string.find(eventName,"faqi") then
		local datas = string.split(eventName,"_")
		for i,v in ipairs(datas) do
			if i ~= 1 then
				local effectPfoId = self:getEffectPfoIdByGroup(v)
				self:effectPfoBegin(effectPfoId,1,1)
			end
		end
	elseif string.find(eventName,"chufa") then
		local datas = string.split(eventName,"_")
		local groupId = datas[2]
		local maxCount = datas[3]
		local count = maxCount - datas[4] + 1
		local effectPfoId = self:getEffectPfoIdByGroup(groupId)
		self:effectPfoBegin(effectPfoId,maxCount,count)
	elseif string.find(eventName,"rbody") then
		-- local animation = self.animation
		-- local datas = string.split(eventName,"_")
		-- local groupId = datas[2]
		-- -- self.heroData.configid = self:getEffectFixvalByGroup(groupId)
		-- -- self.RoleShapesID = self:getResId(self._args._monsterInsts, self.heroData.configid,self.heroData.star)
		-- self.RoleShapesID = self:getEffectFixvalByGroup(groupId)
		-- -- dump(self.RoleShapesID)
		-- self.animation = GameEffect.createEffect(3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
		-- self.actionkey = ''
		-- self:holdon()
		-- self.animation:setScaleY(self.heroScale)
		-- self.animation:setScaleX(self.heroScale*self.isFlipX)
		-- self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
		-- self.animation:addTo(self.Panel_hero)
		-- self.buffEffects = {}
		-- animation.effect:hide()
		-- animation.effect:runAction(cc.RemoveSelf:create())
		-- self:changeBuffEffectPoint()
		-- self:delayFunc(function ()
		-- 	self:figheBegin()
		-- end)
		
		print(' - 变身了 - self.isFlipX', self.isFlipX)
		-- 更新buff
		dump(self.fightUI.nowActiondata.target)
		-- print(self.heroData.position)
		for i,target in ipairs(self.fightUI.nowActiondata.target) do
			if target.position == self.heroData.position then
				self:changeBuff(target.buffer, 1, 1)
				print('self:changeBuff(target.buffer, 1, 1)')
				print(target.buffer)
				break
			end
		end
		self:specialBuffHandler('rbody')
	elseif string.find(eventName,"shakestart") then
		self:checkShakesEvent(eventName,self.isFlipX)
	end
end

function Hero:getNowSkillType()
	local Types = {'att', 'skill', 'ultimateskill', 'superskill', 'superskill2','superskill3','superskill4','superskill5','superskill6'}
	return Types[self.actionType] or 'att'
end

function Hero:getBuffEffectPos(_type,needWorld)
	if needWorld == nil then
		needWorld = true
	end
	local pos = {}
	for i,v in ipairs(g_animation_config[self.RoleShapesID]["holdon"]) do
		if self.buffEffectPosName[_type] == v.eventName then  ----1爆点播放 2脚底 3头顶
			pos = cc.p(v.x,v.y)
		end
	end
	if needWorld then
		pos = self:getToFightUIPos(pos)
	end
	return pos
end


function Hero:drawHeroPoint(pos)
	
end

function Hero:getHeroByPos(pos)
	local hero = self.fightUI.Panel_heros[pos].hero
	if not hero then
		print('位置pos:', pos, 'nil hero')
	end
	return hero
end

function Hero:getEffectPos(effectPfoId)
	local state = self:getNowSkillType()
	if not g_animation_config[self.RoleShapesID] or not g_animation_config[self.RoleShapesID][state] then
		return nil
	end
	if GAME_NAME == "xiyou" then
		for i,v in ipairs(g_animation_config[self.RoleShapesID][state]) do
			-- 'faqi', 'chufa', 'qishou'
			if string.find(v.eventName,"faqi") and tonumber(effectPfoId) == tonumber(v.effectId) then
				return cc.p(v.x,v.y)  
			end
			if string.find(v.eventName,"chufa") and tonumber(effectPfoId) == tonumber(v.effectId) then
				return cc.p(v.x,v.y)
			end
			if string.find(v.eventName,"qishou") and tonumber(effectPfoId) == tonumber(v.effectId) then
				return cc.p(v.x,v.y)
			end
		end
		return cc.p(self.animation:getContentSize().width/2,0)
	end


	for i,v in ipairs(g_animation_config[self.RoleShapesID][state]) do
		-- 'faqi', 'chufa', 'qishou'
		if string.find(v.eventName,"faqi") then
			return cc.p(v.x,v.y)  
		end
		if string.find(v.eventName,"chufa") then
			return cc.p(v.x,v.y)
		end
		if string.find(v.eventName,"qishou") then
			return cc.p(v.x,v.y)
		end
	end
	return nil
end

function Hero:getToFightUIPos(pos)
	if not self.animation.effect then
		return pos
	end
	local wolrdPos = self.animation.effect:convertToWorldSpace(pos)
	wolrdPos = self.fightUI._root:convertToNodeSpace(wolrdPos)
	self:drawHeroPoint(wolrdPos)
	return wolrdPos
end

function Hero:getBeHitPos(effectPfoData)
	local pos = nil
	if effectPfoData.HitEffectType == 1 then  --1爆点播放 2脚底 3头顶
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

function Hero:effectPfoBegin(effectPfoId,maxCount,count) --人物动作
	print('Hero:effectPfoBegin(',effectPfoId,maxCount,count,')')
	effectPfoId = tonumber(effectPfoId)
	print('effectPfoId:', effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if not effectPfoId or not g_tab("TAB_EffectPerfor",effectPfoId,'u_StartEffect') then
		print('TAB_EffectPerfor|没有配置 id:', effectPfoId)
	end

	-- local tarlist = ''
	-- local skillActionData = self:getNowActionData(effectPfoId)
	-- for i,v in ipairs(skillActionData.target) do
	-- 	tarlist = tarlist..' position:'..v.position..' off_hp:'..v.off_hp..' #buffer:'..#v.buffer
	-- end
	-- print('[Hero] [effectPfoBegin.tarlist]'..tarlist)
	if #effectPfoData.u_StartEffect == 0 then
		-- print('-=-=-=effectPfoBegin-=-=-=-=-orb=-=-=-=-=-=-=-configid, effectPfoId:', self.heroData.configid, effectPfoId)
		self:orbEffect(effectPfoId,maxCount,count)
	else
		-- print('-=-=-=effectPfoBegin-=-=-=-=-=start-=-=-=-=-=-=-configid, effectPfoId:', self.heroData.configid, effectPfoId)
		self:startEffect(effectPfoId,maxCount,count)
	end
end

function Hero:getNowActionData(effectPfoId)
	return self.fightUI.nowActiondata
end

function Hero:startEffect(effectPfoId,maxCount,count)
	print('Hero:startEffect(', effectPfoId,maxCount,count, ')')
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)

	local sceneId = effectPfoData.u_SceneEffectId
	if #sceneId ~= 0 and #sceneId[1] ~= 0 then
		local isNeedMove = effectPfoData.SceneEffectWhetherMove
		local SceneEffectIdOffset = effectPfoData.SceneEffectIdOffset
		for i,v in ipairs(sceneId) do
			local eff = GameEffect.createEffect(self.fightUI,1,v[1])
			eff:setAnimation(0,"animation_"..v[3],false)
			eff:setPosition(cc.p(display.width/2, display.height/2))
			if v[2] < 0 then
				eff:addTo(self.fightUI.nodes.Panel_down_effect_layer,v[2])
			else
				eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,v[2])
			end
			eff:setScale(0.3)
			eff:setTimeScale(self:getScaleSpeed())
			if effectPfoData.SceneReversal == 1 then
				eff:setScaleX(0.3 * self.isFlipX)
			end
			local tohero = self.fightUI.Panel_heros[self.fightUI.nowActiondata.target[1].position].hero
			local toPos = tohero.heroData.position
			local heroPosition = self.heroData.position
			if isNeedMove == 3 then
				local heroAword = 0
				if self.isFlipX == 1  then
					heroAword = 2  --左
				else 
					heroAword = 1  --右
				end
				local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SceneEffectIdOffset*self.isFlipX
				local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
				eff:setPosition(cc.p(moveX,moveY))
			elseif isNeedMove == 4 then
				local moveX = self.fightUI.Panel_center:getPositionX() - SceneEffectIdOffset*self.isFlipX
				local moveY = self.fightUI.Panel_center:getPositionY() - self:getParent():getContentSize().height/2
				eff:setPosition(cc.p(moveX,moveY))
			elseif isNeedMove == 5 then
				local heroAword = 0
				if self.isFlipX == 1  then
					heroAword = 1  --左
				else 
					heroAword = 2  --右
				end
				local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SceneEffectIdOffset*self.isFlipX
				local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
				eff:setPosition(cc.p(moveX,moveY))
			elseif isNeedMove == 6 then  		--打一列，列面前
				local colpos = 0
				if toPos > 9 then
					colpos = ((toPos - 10) % 3) + 10
				else
					colpos = (toPos % 3)
					if colpos == 0 then
						colpos = 3
					end
				end
				local colParentpos = cc.p(self.fightUI.Panel_heros[colpos]:getPosition())
				local moveX = 0
				if self.isFlipX == 1 then
					moveX = colParentpos.x - self.fightUI.Panel_heros[colpos]:getContentSize().width
					moveX = moveX - SceneEffectIdOffset*self.isFlipX
				else
					moveX = colParentpos.x + self.fightUI.Panel_heros[colpos]:getContentSize().width
					moveX = moveX - SceneEffectIdOffset*self.isFlipX
				end
				eff:setPosition(cc.p(moveX,colParentpos.y))
			end
		end
	end
	local StartEffectOffset = effectPfoData.StartEffectOffset
	for i,v in ipairs(effectPfoData.u_StartEffect) do
		if #v == 0 then
			return
		end
		local efId = v[1]
		local efOrder = v[2]
		local animation = GameEffect.createEffect(self.fightUI,1,efId)
		if animation.isNoRes then
			g_opendownload_small_packUI("UILine")
			return
		end
	    animation.effect:registerSpineEventHandler(function(frame)
	    	if string.find(frame.eventData.name,"qishou") then
	    		print('[StartEffect]-=-=frame.eventData.name:', frame.eventData.name)
	    		local datas = string.split(frame.eventData.name,"_")
				local groupId = datas[2]
				local maxCount = datas[3]
				local count = maxCount - datas[4] + 1
				local effectPfoId = self:getEffectPfoIdByGroup(groupId)
	    		self:orbEffect(effectPfoId,maxCount,count)
	    	elseif string.find(frame.eventData.name,"back") then
	    		self:eventfunc(frame.eventData.name)
	    	end
	    	self:checkShakesEvent(frame.eventData.name,self.isFlipX)
	    end, 5)
		-- if GAME_NAME == "xiyou" then
	    	animation.effect:setTimeScale(self:getScaleSpeed())
		-- end
		local startPos = cc.p(0, 0)
		if effectPfoData.StartEffectType == 1 then --基于自身打点
			startPos = self:getEffectPos(efId)
			startPos = self:getToFightUIPos(startPos)	
			if StartEffectOffset ~= 0 then
				local heroAword = 0
				if self.isFlipX == 1  then
					heroAword = 1  --左
				else 
					heroAword = 2  --右
				end
				local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - StartEffectOffset*self.isFlipX
				local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
				startPos = cc.p(moveX, moveY)
			end
		elseif effectPfoData.StartEffectType == 2 then --我方阵容中心
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 1  --左
			else 
				heroAword = 2  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - StartEffectOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 3 then --敌方阵容中心
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - StartEffectOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 8 then --屏幕中心
			local moveX = self.fightUI.Panel_center:getPositionX() - StartEffectOffset*self.isFlipX
			local moveY = self.fightUI.Panel_center:getPositionY() - self:getParent():getContentSize().height/2
			startPos = cc.p(moveX, moveY)
		elseif effectPfoData.StartEffectType == 9  then--单体受击对象
			local moveX = 0
			local tohero = self.fightUI.Panel_heros[self.fightUI.nowActiondata.target[1].position].hero
			local toPos = tohero.heroData.position
			local pos = tohero.parentPos
			if self.isFlipX == 1 then
				moveX = pos.x --- self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - StartEffectOffset*self.isFlipX
			else
				moveX = pos.x --+ self.fightUI.Panel_heros[toPos]:getContentSize().width
				moveX = moveX - StartEffectOffset*self.isFlipX
			end
			startPos = cc.p(moveX, pos.y)
			print('self.fightUI.nowActiondata.position', self.fightUI.nowActiondata.target[1].position, 'StartEffectOffset:', StartEffectOffset)
			-- dump(pos)
		elseif effectPfoData.StartEffectType == 10 then
			-- self:camareBack()
			-- local time = time or 0.15/self:getScaleSpeed()
			-- local moveBack = cc.MoveTo:create(time,self.parentPos)
			-- local call = cc.CallFunc:create(function ( ... )
			-- 	self:holdon()
			-- 	self:figheBegin()
			-- end)			
			-- local seq = cc.Sequence:create(moveBack,call)
			-- self:getParent():runAction(seq)
			-- self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
			-- startPos = self
			startPos = self:getToFightUIPos(startPos)
		end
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
			animation:setScale(self.heroScale * effectPfoData.StartEffectCorrect / 100)
			if effectPfoData.Start_Flip == 0 then
				animation:setScaleX(self.heroScale * effectPfoData.StartEffectCorrect / 100)
			else
				animation:setScaleX(self.heroScale * effectPfoData.StartEffectCorrect / 100 * self.isFlipX)
			end
		end
		animation:setPosition(startPos)
		if efOrder < 0 then
			animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, efOrder)
		else
			animation:addTo(self.fightUI.nodes.Panel_up_effect_layer, 990)
		end
		animation:setAnimation(0,"animation_"..v[3],false)
		animation:setTimeScale(self:getScaleSpeed())
		-- animation.effect:setTimeScale(self:getScaleSpeed())
	end
end

function Hero:orbEffect(effectPfoId,maxCount,count)-- 子弹特效
	print(debug.traceback())
	print('Hero:orbEffect(',effectPfoId,maxCount,count,')')
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if self._args.skinid and self._args.skinid > 0 and self.heroData.wtype == 2 then
		effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
	end
	if effectPfoData.OrbSound > 0 then
		if g_fight_effect_play['OrbSound_Channel'] then
			AudioUtils.stopFightEffect(g_fight_effect_play['OrbSound_Channel'])
		end
		local Channel = AudioUtils.playFightEffect('OrbSound_'..effectPfoData.OrbSound)
		if Channel then
			g_fight_effect_play['OrbSound_Channel'] = Channel
		end
	end
	local time = 0.06
	if maxCount == count then
		time = 0
	end
	local de = cc.DelayTime:create(time)
	for i,v in ipairs(self.fightUI.Panel_heros) do
		if v.hero and v.hero.animation then
			-- v.hero.animation:setTimeScale(0)
		end
	end

	local skillActionData = self:getNowActionData(effectPfoId)
	
	self:playDribbleNum(maxCount,count,skillActionData.target)

	local cal = cc.CallFunc:create(function ( ... )
		for i,v in ipairs(self.fightUI.Panel_heros) do
			if v.hero and v.hero.animation then
				v.hero.animation:setTimeScale(self:getScaleSpeed())
			end
		end
		
		if effectPfoData.OrbEffect == 0 then
			for k,v in ipairs(skillActionData.target) do
				local behithero = self:getHeroByPos(v.position)
				self:hitEffect(effectPfoId,maxCount,count,behithero,v,k==#skillActionData.target)
			end
		else
			if effectPfoData.OrbType == 1 then -- 抛物线
				for k,v in ipairs(skillActionData.target) do
					local pos = self:getEffectPos(effectPfoData.OrbEffect)
					pos = self:getToFightUIPos(pos)
					local eff = GameEffect.createEffect(self.fightUI,1,effectPfoData.OrbEffect,nil,nil,false)
					if eff.isNoRes then
						g_opendownload_small_packUI("UILine")
						return
					end
						eff:setAnimation(0,"animation",true)
						eff:setTimeScale(self:getScaleSpeed())
					eff:setPosition(pos)
					eff:setScale(self.heroScale)
					eff:setScaleX(self.heroScale*self.isFlipX)
					eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,self:getParent():getLocalZOrder())

					local behithero = self:getHeroByPos(v.position)
					local beHitPos = behithero:beHitPos(effectPfoData)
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
					
					local move = cc.BezierTo:create(0.2/self:getScaleSpeed(),{cc.p(x,y),posCenter,beHitPos})
					local endFunc = cc.CallFunc:create(function ()
						eff:removeFromParent()	
						self:hitEffect(effectPfoId,maxCount,count,behithero,v,k==#skillActionData.target)
					end)
					local seq = cc.Sequence:create(move,endFunc)
					eff:runAction(seq)
				end
			elseif effectPfoData.OrbType == 2 then -- 直线 -- local effectHanlder = AudioUtils.playFightEffect(effectPfoData.OrbSound,true)
				for k,v in ipairs(skillActionData.target) do
					local pos = self:getEffectPos(effectPfoData.OrbEffect)
					pos = self:getToFightUIPos(pos)
					local eff = GameEffect.createEffect(self.fightUI,1,effectPfoData.OrbEffect,nil,nil,false)
					if eff.isNoRes then
						g_opendownload_small_packUI("UILine")
						return
					end
					eff:setAnimation(0,"animation",true)
					eff:setTimeScale(self:getScaleSpeed())
					eff:setPosition(pos)
					eff:setScale(self.heroScale)
					eff:setScaleX(self.heroScale*self.isFlipX)
					eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,self:getParent():getLocalZOrder())
					local angle = 0

					local behithero = self:getHeroByPos(v.position)
					local beHitPos = behithero:getBeHitPos(effectPfoData)
					local time = math.sqrt((beHitPos.x - pos.x)*(beHitPos.x - pos.x) + (beHitPos.y - pos.y) *(beHitPos.y - pos.y))/OrbMoveSpeed
					local moveX = 0
					moveX = beHitPos.x - pos.x

					if beHitPos.x < pos.x then
						angle = getAngleByPos(beHitPos,pos)
					else
						angle = getAngleByPos(pos,beHitPos)
					end
					eff:setRotation(-angle)
					local moveY = beHitPos.y - pos.y
					local move = cc.MoveBy:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
					-- local move = cc.MoveBy:create(math.sqrt(math.pow((pos.y-beHitPos.y),2)+math.pow((pos.x-beHitPos.x),2)) / 600 /self:getScaleSpeed(),cc.p(moveX,moveY))
					local endFunc = cc.CallFunc:create(function ()
						eff:removeFromParent()	
						self:hitEffect(effectPfoId,maxCount,count,behithero,v,k==#skillActionData.target)
					end)
					local seq = cc.Sequence:create(move,endFunc)
					eff:runAction(seq)
				end
			elseif effectPfoData.OrbType == 3 then --连锁
				-- for k,v in ipairs(process.target) do
					--print("========",k)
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
				local eff = GameEffect.createEffect(self.fightUI,1,effectPfoData.OrbEffect,nil,nil,false)
				if eff.isNoRes then
					g_opendownload_small_packUI("UILine")
					return
				end
				eff:setScale(self.heroScale)
				eff:setScaleX(self.heroScale*self.isFlipX)
				eff:addTo(self.fightUI.nodes.Panel_up_effect_layer,self:getParent():getLocalZOrder())
				local moveXs = {}
				local moveYs = {}
				local pos = nil
				for k,v in ipairs(skillActionData.target) do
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
					-- print("----moveX---",moveX,moveY)
					table.insert(moveXs,moveX)
					table.insert(moveYs,moveY)
					table.insert(angles,angle)
					-- table.insert(moveActions,move)
				end
				self:drawTanshe(1,angles,moveXs,moveYs,eff,effectPfoId,skillActionData)
			end
		end
	end)

	local se = cc.Sequence:create(de,cal)  
	self._root:runAction(se)
end

function Hero:sharkFight(data,_attackType)
	self.fightUI:sharkFight(data,_attackType)
end

--连击，总伤害
function Hero:playDribbleNum(maxCount,count,target)
	if self.fightUI and self.fightUI.combat then
		local bosshurt = 0
		if tonumber(maxCount) == tonumber(count) then
			-- local tgtpos = {}
			for i,tar in ipairs(target) do
				if self.fightUI.nowActiondata.position <= 9 and tar.position >9 or self.fightUI.nowActiondata.position > 9 and tar.position <=9 then
					self.dribblehurt = self.dribblehurt + tar.off_hp
					bosshurt = bosshurt + tar.off_hp
					for i,fg in ipairs(tar.flag) do
						if fg.flag == 3 then --护盾吸收
							-- self.dribblehurt = self.dribblehurt + fg.value
						end
					end
				end
				-- table.insert(tgtpos, tar.position)
			end
			local configid = self:getEffectIdByPfoid(effectPfoId)
			for i,v in ipairs(self.fightUI.nowFireData) do
				if v.byeffectid == configid then
					-- print(self.__cname, debug.getinfo(1).currentline, 'effectPfoId:'..effectPfoId, 'v.byeffectid:'..v.byeffectid)
					for k,m in ipairs(v.target) do
						-- if table.indexOf(tgtpos, m.position) then
						if self.fightUI.nowActiondata.position <= 9 and m.position >9 or self.fightUI.nowActiondata.position > 9 and m.position <=9 then
							self.dribblehurt = self.dribblehurt + m.off_hp
							bosshurt = bosshurt + m.off_hp
							for i,fg in ipairs(m.flag) do
								if fg.flag == 3 then --护盾吸收
									-- self.dribblehurt = self.dribblehurt + fg.value
								end
							end
						end
					end
				end
			end
		end
		self.dribblenum = self.dribblenum + #target --连击数
		local hurt = 0
		if (self.needmoveback or self.heroData.position == 0) and tonumber(maxCount) == tonumber(count) and self.dribblenum > 1 then --连击伤害
			hurt = self.dribblehurt
		end
		if self.heroData.position and self.heroData.position > 9 then --总伤害
			bosshurt = 0
		end
		-- print(self.__cname, debug.getinfo(1).currentline, 'self.needmoveback:', self.needmoveback, '#target:'..#target, 'maxCount == count', maxCount, count, 'self.dribblenum:'..self.dribblenum, 'hurt:'..hurt)
		if self.fightUI.combat.playDribbleNum then
			self.fightUI.combat:playDribbleNum(self.dribblenum, bosshurt, hurt, self:getScaleSpeed(), self.fightUI.roundIndex)
		end
	end
end

function Hero:checkShakesEvent(eventType,_attackType)
	-- print("eventType = ===========    ",eventType,effectPfoId)
	local str = string.split(eventType,"_")
	for i,v in ipairs(str) do
		if "shakestart" == v then
			-- print("准备震屏")
			local id = tonumber(str[i + 1])
			local data = g_tab("TAB_ShakeScreen",id)
			self:sharkFight(data,_attackType)
		end
	end
end

function Hero:drawTanshe(index,angles,moveXs,moveYs,eff,effectPfoId,skillActionData)
	effectPfoId = tonumber(effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	eff:setRotation(-angles[index])
	local endFunc = cc.CallFunc:create(function ()

		if index == #moveXs then
			eff:removeFromParent()	
		end
		local behithero = self:getHeroByPos(skillActionData.target[index].position)
		self:hitEffect(effectPfoId,1,1,behithero,skillActionData.target[index])
		if skillActionData.target[index+1] then
			self:drawTanshe(index + 1,angles,moveXs,moveYs,eff,effectPfoId,skillActionData)
		end

	end)
	local moveX = moveXs[index]
	local moveY = moveYs[index]
	local move = cc.MoveBy:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
	local seq = cc.Sequence:create(move,endFunc)
	eff:runAction(seq)

end

function Hero:hitEffect(effectPfoId,maxCount,count,behithero,target,by)-- 命中
	print('Hero:hitEffect(', effectPfoId,maxCount,count,behithero,target,by, ')')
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
		local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
		if self._args.skinid and self._args.skinid > 0 and self.heroData.wtype == 2 then
			effectPfoData 		= g_tab("TAB_EffectPerfor", g_tab("TAB_ArtifactTrans", self._args.skinid).EffectPerfor)
		end
		if effectPfoData.ActionType ~= 0 then
			behithero:palyHitEft(target.flag, 1, math.abs(target.off_hp / maxCount),count,maxCount,1,1)
		end
		behithero:changeBuff(target.buffer, count, maxCount)
		behithero:missAction(self.fightUI.nowActiondata.position, behithero.heroData.position, behithero)
		effectPfoId = tonumber(effectPfoId)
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
				if animation.isNoRes then
					g_opendownload_small_packUI("UILine")
					return
				end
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
			if animation.isNoRes then
				g_opendownload_small_packUI("UILine")
				return
			end
			animation.effect:registerSpineEventHandler(function(frame)
			-- 	print(effectPfoId, 'u_HitEffect hit')
	    	-- 	if string.find(frame.eventData.name,"hit") then
	    	-- 		local eventName = frame.eventData.name
	    	-- 		local _datas = string.split(eventName,"_")
			-- 		local _groupId = tonumber(_datas[2])
			-- 		local _maxCount = tonumber(_datas[3])
			-- 		local _count = _maxCount - tonumber(_datas[4]) + 1
			-- 		if behithero and behithero.updateHp then --援军上阵移除原模型额，命中特效打击点过长
		    -- 			behithero:updateHp(target,count,maxCount,nil,_count,_maxCount)
			-- 			behithero:changeBuff(target.buffer, count, maxCount)
			-- 		end
			-- 		if by then
			-- 			self:runChufaEffectById(effectPfoId,count,maxCount, _count,_maxCount)
			-- 		end
			-- 	elseif string.find(frame.eventData.name,"shakestart") then
			-- 		--self:camareMove('hitshake')
			-- 		self:checkShakesEvent(frame.eventData.name,self.isFlipX)
	    	-- 	en
		    	if string.find(frame.eventData.name,"back") then
					--self:camareMove('hitshake')
					self:eventfunc(frame.eventData.name)
				elseif string.find(frame.eventData.name,"hit") then
					if effectPfoData.ActionType == 0 then
						behithero:palyHitEft(target.flag, 1, math.abs(target.off_hp / maxCount),count,maxCount,1,1)
					end
				end
	    	end, 5)
	    	animation:setTimeScale(self:getScaleSpeed())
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
			-- animation:setScaleX(self.heroScale*self.isFlipX)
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
			if by then
				self:runChufaEffectById(effectPfoId,count,maxCount,1,1)
			end
		end
	else
		effectPfoId = tonumber(effectPfoId)
		local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
		if self._args.skinid and self._args.skinid > 0 and self.heroData.wtype == 2 then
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
				if animation.isNoRes then
					g_opendownload_small_packUI("UILine")
					return
				end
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
			if animation.isNoRes then
				g_opendownload_small_packUI("UILine")
				return
			end
			animation.effect:registerSpineEventHandler(function(frame)
				print(effectPfoId, 'u_HitEffect hit')
	    		if string.find(frame.eventData.name,"hit") then
	    			local eventName = frame.eventData.name
	    			local _datas = string.split(eventName,"_")
					local _groupId = tonumber(_datas[2])
					local _maxCount = tonumber(_datas[3])
					local _count = _maxCount - tonumber(_datas[4]) + 1
					if behithero and behithero.updateHp then --援军上阵移除原模型额，命中特效打击点过长
		    			behithero:updateHp(target,count,maxCount,nil,_count,_maxCount)
						behithero:changeBuff(target.buffer, count, maxCount)
					end
					if by then
						self:runChufaEffectById(effectPfoId,count,maxCount, _count,_maxCount)
					end
				elseif string.find(frame.eventData.name,"shakestart") then
					--self:camareMove('hitshake')
					self:checkShakesEvent(frame.eventData.name,self.isFlipX)
				elseif string.find(frame.eventData.name,"back") then
					--self:camareMove('hitshake')
					self:eventfunc(frame.eventData.name)
	    		end
	    	end, 5)
	    	animation:setTimeScale(self:getScaleSpeed())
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
			-- animation:setScaleX(self.heroScale*self.isFlipX)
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

function Hero:missAction(position, tPostion, tHero)
	local parentPos = table.clone(tHero.parentPos)
	local targetPos = table.clone(tHero.parentPos)
	if position < tPostion then --右闪避
		targetPos.x = targetPos.x + tHero:getParent():getContentSize().width / 4
	else
		targetPos.x = targetPos.x - tHero:getParent():getContentSize().width / 4
	end
	local frameGo = 4
	local frameBack = 6
	local timeGO = frameGo / 30 / self:getScaleSpeed()
	local timeBack = frameBack / 30 / self:getScaleSpeed()
	local moveTo = cc.MoveTo:create(timeGO,targetPos)
	local call = cc.CallFunc:create(function ( ... )
		local moveBack = cc.MoveTo:create(timeBack,parentPos)
		local movecall = cc.CallFunc:create(function ( ... )
			if tHero.isActioning then
			else
				tHero:holdon()
			end
		end)
		local moveseq = cc.Sequence:create(moveBack,movecall)
		tHero:getParent():runAction(moveseq)
	end)			
	local seq = cc.Sequence:create(moveTo,call)
	tHero:getParent():stopAllActions()
	tHero:back()
	tHero:getParent():runAction(seq)
end

function Hero:runChufaEffectById(effectPfoId,count,maxCount,_count,_maxCount)
	if effectPfoId == self.fightUI.PerforID then  --命中特效帧比back帧晚，下次动作的by重复执行
		local configid = self:getEffectIdByPfoid(effectPfoId)
		for i,v in ipairs(self.fightUI.nowFireData) do
			if v.byeffectid == configid then
				for k,m in ipairs(v.target) do
					local hero = self.fightUI.Panel_heros[m.position].hero
					if hero and hero.updateHp then
						hero:updateHp(m,count,maxCount,nil,_count,_maxCount)
						local SycFlag = g_tab('TAB_Effect', v.configid, 'SycFlag')
						if not SycFlag or SycFlag == 2 then
							hero:changeBuff(m.buffer, count, maxCount)
						end
						print('[Hero] [runChufaEffectById] configid : '..configid)
					end
				end
			end
		end
	end
end

function Hero:figheBegin(time, nextaction)
	if nextaction then
		self.fightUI:nextBegin()
	else
		time = time or 0.2
		local seq = cc.Sequence:create(cc.DelayTime:create(time),cc.CallFunc:create(function ( ... )
			self.fightUI:nextBegin()
		end))
		self:camareBack()
		self:elementShowOrHide(true)
		if self.heroData and self.heroData.position == self.fightUI.nowActiondata.position then
			if self.curr_hp and self.curr_hp <=0 then
				self:death()
			end
		end
		self.isActioning = false
		self:runAction(seq)
	end
end

function Hero:backFunc(time)
	if self.isNeedMove == 0 then
		self:camareBack()
		local time = time or 0.15/self:getScaleSpeed()
		local moveBack = cc.MoveTo:create(time,self.parentPos)
		local call = cc.CallFunc:create(function ( ... )
			self:holdon()
			self:figheBegin()
		end)			
		local seq = cc.Sequence:create(moveBack,call)
		self:getParent():runAction(seq)
		self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
	else
		local time = time or 0.15/self:getScaleSpeed()
		self:camareBack()
		self:back()
		local moveBack = cc.MoveTo:create(time,self.parentPos)
		local call = cc.CallFunc:create(function ( ... )
			self:linkb()
		end)			
		local seq = cc.Sequence:create(moveBack,call)
		self:getParent():runAction(seq)
		
	end
end

function Hero:isBuffChange(id,layers)
	self.buffData = self.buffData or {}
	for i,v in ipairs(self.buffData) do
		if id == v.configid then
			if layers > v.layers then
				return true
			else
				return false
			end
		end
	end
	return true
end

function Hero:changeBuff(buffData, count, maxCount)
	if tonumber(count) ~= 1 then --伤害平分，buff末端表现
		return
	end
	if self.curr_hp <=0 then --死了不飘
		return
	end
	if self.fightUI.nowActiondata then
		local SycFlag = g_tab('TAB_Effect', self.fightUI.nowActiondata.configid, 'SycFlag')
		if not SycFlag or SycFlag == 2 then
		else
			return
		end
	end
	buffData = buffData or {}
	local buffType = {}  --同type只显示一图标
	local isNeedRemove = false
	for i,buff in ipairs(buffData) do
		local bType = g_tab("TAB_Buffer",buff.configid,"Type")
		if not bType then
			print('没有buff的configid:', buff.configid)
		else
			if not buffType[bType] then
				buffType[bType] = {}
			end
			if buff.configid and buff.layers then
				table.insert(buffType[bType], buff)
			end

			if self:isBuffChange(buff.configid,buff.layers) then
				if not isNeedRemove then
					isNeedRemove = true
				end
				local IsShow = g_tab("TAB_Buffer",buff.configid,"IsShow")
				local s_Show = g_tab("TAB_Buffer",buff.configid,"s_Show")
				local Flag = g_tab("TAB_Buffer",buff.configid,"Flag")
				if IsShow == 1 then
					self:delayFunc(function ( )
						self:playBuffActionText(s_Show,Flag)
					end,0.3 * (i - 1))
				end
				self:playBuffImageActions(bType)
			end
		end
	end

	--TODO
	self.ListView_buff:removeAllItems()
	local buffnum = 0
	local bufflsit = {id = {}, num = {}}
	for i,buffer in ipairs(buffData) do
		local buff = g_tab("TAB_Buffer", buffer.configid)
		if not buff then
			print("Buff configid 在buffer表没有",buffer.configid)
		end	
		if not table.indexOf(bufflsit.id, buff.EffectShow) then
			table.insert(bufflsit.id, buff.EffectShow)
			bufflsit.num[#bufflsit.id] = buffer.layers
			local BuffIcon = g_tab("TAB_Buffer",buffer.configid,"BuffIcon")
			local Flagshow = g_tab("TAB_Buffer",buffer.configid,"Flagshow")
			if Flagshow == 1 or Flagshow == 2 then
				if BuffIcon and BuffIcon ~= 0 then
					local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png")
					if not frame then
						display.loadSpriteFrames("res/plist/buff.plist","res/plist/buff.png")
					end
					if not cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png") then
					 	print("[UIBuff] 没有找到buffIcon图片 configid:", buffer.configid)
					else
						if #self.ListView_buff:getItems() < 5 then
							local Panel_buff_item = self.Panel_buff:clone():show()
							local Image_buff = g_seekWidgetByName(Panel_buff_item,"Image_buff_icon")
							local Text_lay = g_seekWidgetByName(Panel_buff_item,"Text_lay")
							local Text_lv = g_seekWidgetByName(Panel_buff_item,"Text_lv")
							Image_buff:loadTexture("buff_" .. BuffIcon .. ".png",1)
							Text_lv:setString(bufflsit.num[#bufflsit.id])
							Text_lay:setString('')
							Panel_buff_item.id = buff.EffectShow
							self.ListView_buff:addChild(Panel_buff_item)
						end
					end
				end
			end
		else
			local index = table.indexOf(bufflsit.id, buff.EffectShow)
			bufflsit.num[index] = bufflsit.num[index] + buffer.layers
			for i,item in ipairs(self.ListView_buff:getItems()) do
				if item.id == buff.EffectShow then
					g_seekWidgetByName(item, 'Text_lv'):setString(bufflsit.num[index])
					break
				end
			end
		end
	end
	self.buffData = buffData
	self:changeBuffEffectPoint()
	self:specialBuffHandler()
end

function Hero:specialBuffHandler(rbody)
	local hasSpiBuff = {}
	local localSpiBuff = table.clone(self.specialBuffType)
	for i,buff in ipairs(self.buffData) do
		local bType = g_tab("TAB_Buffer",buff.configid,"Type")
		if bType then
			for k,v in pairs(GameConst.BUFFER) do
				if bType == v then
					if not table.indexOf(hasSpiBuff, v) then
						table.insert(hasSpiBuff, v)

					end
					break
				end
			end
			if rbody and bType == GameConst.BUFFER.TYPE_108 and not table.indexOf(self.specialBuffType, GameConst.BUFFER.TYPE_108) then
				table.insert(self.specialBuffType, GameConst.BUFFER.TYPE_108)
				table.insert(self.specialBuffList, {configid = buff.configid, bType = bType})
			end
		end
	end

	-- 卡洛特变身效果出现，消失依据所携带变身buff效果处理
	-- 之前有此刻没有了，则变回本身
	-- 之前没有此刻有了，则开始变身

	-- 回身 
	if not table.indexOf(hasSpiBuff, GameConst.BUFFER.TYPE_108) and table.indexOf(self.specialBuffType, GameConst.BUFFER.TYPE_108) then
		local animation = self.animation --保证有引用可用，且前模型能正常移除
		self.RoleShapesID = self:getResId(self._args._monsterInsts, self.heroData.configid,self.heroData.star, self.heroData.skinid)
		self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
		if self.animation.isNoRes then
			g_opendownload_small_packUI("UILine")
			return
		end
		self.actionkey = ''
		self:holdon()
		self.animation:setScaleY(self.heroScale)
		self.animation:setScaleX(self.heroScale*self.isFlipX)
		self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
		self.animation:addTo(self.Panel_hero)
		self.buffEffects = {}
		self:changeBuffEffectPoint()
		if animation then
			animation:hide()
			-- animation.effect:runAction(cc.RemoveSelf:create())
		end
		for i,v in ipairs(self.specialBuffType) do
			if v == GameConst.BUFFER.TYPE_108 then
				table.remove(self.specialBuffType, i)
			end
		end
		for i,v in ipairs(self.specialBuffList) do
			if v.bType == GameConst.BUFFER.TYPE_108 then
				table.remove(self.specialBuffList, i)
			end
		end
		print('此刻回身')
		print('--回身-- self.isFlipX', self.isFlipX)
	-- 变身
	elseif rbody and table.indexOf(hasSpiBuff, GameConst.BUFFER.TYPE_108) and not table.indexOf(localSpiBuff, GameConst.BUFFER.TYPE_108) then
		local buffFixedValue = 0
		for i,v in ipairs(self.specialBuffList) do
			if v.bType == GameConst.BUFFER.TYPE_108 then
				buffFixedValue = g_tab('TAB_Buffer', v.configid, 'FixedValue')
				break
			end
		end
		local animation = self.animation
		if buffFixedValue > 0 then
			if self.heroData.skinid and self.heroData.skinid > 0 then
				self.RoleShapesID = buffFixedValue..g_tab("TAB_Skin", self.heroData.skinid, 's_ModelId')
			else
				self.RoleShapesID = buffFixedValue
			end
			self.animation = GameEffect.createEffect(self.fightUI,3,self.RoleShapesID,handler(self,self.eventfunc),handler(self,self.endfunc),false)
			self.actionkey = ''
			self:holdon()
			self.animation:setScaleY(self.heroScale)
			self.animation:setScaleX(self.heroScale*self.isFlipX)
			self.animation:setPosition(self.Panel_hero:getContentSize().width/2,0)
			self.animation:addTo(self.Panel_hero)
			self.buffEffects = {}
			self:changeBuffEffectPoint()
		end
		if animation then
			animation:hide()
			-- animation.effect:runAction(cc.RemoveSelf:create())
		end
		print('此刻变身')
		print('--变身-- self.isFlipX', self.isFlipX)
	end
end

function Hero:playBuffImageActions(_type)
	local png = "buff_image_".. _type .. ".png"

	local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame(png)
	if not frame then
		display.loadSpriteFrames("res/plist/UIFightText.plist","res/plist/UIFightText.png")
	end

	if not cc.SpriteFrameCache:getInstance():getSpriteFrame(png) then
		print("没有找到buff票字图片")
		return
	end
	local img = ccui.ImageView:create(png,1)
	img:setAnchorPoint(cc.p(0.5,0.5))
	img:setPosition(self.Panel_hero:getContentSize().width/2, self.Panel_hero:getContentSize().height/2 + img:getContentSize().height)
	self.Panel_hero:addChild(img)
	local spa = self:createActions(img,0.8,1.3,0.7)
    img:runAction(spa)
end

function Hero:changeBuffEffectPoint()
	if self.curr_hp <=0 then
		return
	end
	self.buffData = self.buffData or {}
	self.buffEffects = self.buffEffects or {}
	for i,effect in ipairs(self.buffEffects) do
		effect:removeFromParent()
	end
	self.buffEffects = {}
	local buffids = {}
	for i,v in ipairs(self.buffData) do
		if not table.indexof(buffids, v.configid) then
			if v.configid and v.layers then
				table.insert(buffids, v.configid)
				local BuffEffect = g_tab("TAB_Buffer",v.configid,"u_BuffEffect")
				local BuffPoint = g_tab("TAB_Buffer",v.configid,"BuffPoint")
				for i,v in ipairs(BuffEffect) do
					local id = v[1]
					local order = v[2]
					if not id then
						break
					end
					if self.animation and self.animation.effect then
						local effect = GameEffect.createEffect(self.fightUI,2,id,nil,nil,false,1)
						effect:setAnchorPoint(cc.p(0.5, 0.5))
						effect:setAnimation(0,"animation",true)
						effect:setTimeScale(self:getScaleSpeed())
						if BuffPoint ~= 0 then
							effect:setPosition(self:getBuffEffectPos(BuffPoint,false))
							effect:addTo(self.animation.effect, order)
							table.insert(self.buffEffects,effect)
						end
					end
				end
			end
		end
	end
end

function Hero:rebirth(target, count, maxCount, thelast)
	local effectPfoId = self:getEffectPfoIdByGroup()
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if self.curr_hp and self.curr_hp > 0 then
		self:updateHp(target, count, maxCount)
		self:changeBuff(target, count, maxCount)
		if thelast then
			self.fightUI:nextBegin()
		end
	else
		if #effectPfoData.u_HitEffect > 0 then --主命中
			local efId = effectPfoData.u_HitEffect[1]
			local order = effectPfoData.u_HitEffect[2]
			local acName = "animation_"..effectPfoData.u_HitEffect[3]
			local animation = GameEffect.createEffect(self.fightUI,1,efId, nil, function()
				print('-----Hero:updateHp---------重生')
				self:getParent():setPosition(self.parentPos)
				self:updateHp(target, count, maxCount)
				self:changeBuff(target, count, maxCount)
				self.Panel_hero:show()
				self.Panel_title:show()
				if self.isActioning then
				else
					if self.fightUI.nowActiondata and self.heroData.position ~= self.fightUI.nowActiondata.position then
						if not self.animation then  --缓存数据切出手，没正式模型的
						else
							self:holdon()
						end
					end
				end
				if thelast then
					self:figheBegin()
				end
			end)
			if animation.isNoRes then
				g_opendownload_small_packUI("UILine")
				return
			end
		    animation:setAnimation(0,acName,false)
		    animation:setTimeScale(self:getScaleSpeed())
			local pos = self:getBuffEffectPos(3)
			animation:setPosition(pos)
			animation:setScaleY(self.heroScale)
			animation:setScaleX(self.heroScale*self.isFlipX)
			if order < 0 then
				animation:addTo(self.fightUI.nodes.Panel_down_effect_layer, order)
			else
				animation:addTo(self.fightUI.nodes.Panel_up_effect_layer,order)
			end
		end
	end
end

function Hero:checkHeroIsDead()
	if self.curr_hp and self.curr_hp <=0 then
		self.Panel_hero:hide()
		self.Panel_title:hide()
		self:hideRaceEff()
		print('检测阵亡 Dead')
	end
end

function Hero:hidePanelTitle()
	self.Panel_title:hide()
end

-- 效果执行同步血量
function Hero:syncHp(hp)
	self.curr_hp = hp
	self.LoadingBar_hp:setPercent(self.curr_hp * 100/ self.max_hp)
	self:playPercent(self.LoadingBar_hp_action,self.curr_hp * 100/ self.max_hp)
end

function Hero:updateHp(target,count,maxCount,notShowNum,_count,_maxCount)
	_count = _count or 1
	_maxCount = _maxCount or 1
	local _off_hp = target.off_hp/maxCount/_maxCount
	print('[Hero] [updateHp] _off_hp = ', _off_hp)
	print(target,count,maxCount,notShowNum,_count,_maxCount)

	local buff133
	for i,buff in ipairs(target.buffer) do
		local bType = g_tab("TAB_Buffer",buff.configid,"Type")
		if bType == 133 then
			buff133 = true
		end
	end

	if self.curr_hp <= 0 and _off_hp > 0 then
		self:getParent():setPosition(self.parentPos)
		self.Panel_hero:show()
		self.Panel_title:show()
		self:showRaceEff()	end

	self.curr_hp = self.curr_hp + _off_hp
	if target.off_hp > 0 then
		self.curr_hp = math.min(self.curr_hp, self.heroData.max_hp)
	end
	print('self.curr_hp', self.curr_hp, 'self.RoleShapesID', self.RoleShapesID, 'self.isFlipX', self.isFlipX)
	
	if target.off_hp == 0 then
	elseif target.off_hp > 0 then
		if self.curr_hp <= 0 then
			self.curr_hp = 0
		end
	else
		if not self.animation then  --缓存数据切出手，没正式模型的
			if self.curr_hp <= 0 then
				self.curr_hp = 0
			end
		else
			if self.curr_hp <= 0 then
				self.curr_hp = 0
				if notShowNum then
					self:checkHeroIsDead()
				else
					if self.fightUI.nowActiondata.atype == 1 then
						if self.heroData.position ~= self.fightUI.nowActiondata.position then
							if self.isActioning then
							else
								if tonumber(count) == tonumber(maxCount) and tonumber(_count) == tonumber(_maxCount) then
									if buff133 then
									else
										self:death()
									end
								else
									self:behit()
								end
							end
						end
					elseif self.fightUI.nowActiondata.atype == 2 then
						if tonumber(count) == tonumber(maxCount) and tonumber(_count) == tonumber(_maxCount) then
							if buff133 then
							else
								self:death()
							end
						end
					else
						if tonumber(count) == tonumber(maxCount) and tonumber(_count) == tonumber(_maxCount) then
							if buff133 then
							else
								self:death()
							end
						end
					end
				end
			else
				if notShowNum then
				else
					if self.isActioning then
					else
						if self.heroData.position ~= self.fightUI.nowActiondata.position then
							self:behit()
						end
					end
				end
			end
		end
	end

	if notShowNum then
	-- elseif _off_hp == 0 then
	else
		self:playHitNum(_off_hp,nil,target,count,maxCount,_count,_maxCount)
	end

	if self.fightUI.nowActiondata then
		local SycFlag = g_tab('TAB_Effect', self.fightUI.nowActiondata.configid, 'SycFlag')
		if not SycFlag or SycFlag == 2 then
			if buff133 then
				self.Image_type:loadTexture('common_393.png',1)
				g_loadTextureByCode(self.Image_2,"res/icon/UIFight/hp_bg_1.png",self.fightUI)
			else
				self.Image_type:loadTexture(self.raceImgs[self:getHeroRace()],1)
				g_loadTextureByCode(self.Image_2,"res/icon/UIFight/hp_bg.png",self.fightUI)
			end
		end
	end
	if self.fightUI._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.SupportID then
		self.fightUI.combat:setBoosHurt()
	end	
	self.LoadingBar_hp:setPercent(self.curr_hp * 100/ self.max_hp)
	self:playPercent(self.LoadingBar_hp_action,self.curr_hp * 100/ self.max_hp)
end

function Hero:playBuffActionText(des,colorFlag)
	local fontSize = 32
	local fontName = "font/fangzheng.ttf"
	if FAXINGNAME == 'obt' then
		fontName = "fontth/fangzheng.ttf"
	end
	local layout = ccui.Layout:create()
	local background = g_createImage('res/icon/UIFight/atg_bg.png')
	local textAtlas = ccui.Text:create()
	textAtlas:setFontName(fontName)
	textAtlas:setString(des)
	textAtlas:setFontSize(fontSize)
	textAtlas:enableOutline(cc.c3b(0,0,0), 1)
	textAtlas:setAnchorPoint(cc.p(0.5, 0))
	textAtlas:setPosition(cc.p(background:getContentSize().width /2, -4))
	background:setAnchorPoint(cc.p(0.5, 0))
	background:addChild(textAtlas)

	if colorFlag == 0 then --无
		textAtlas:setColor(g_convertColor('e0d853'))
	elseif colorFlag == 1 then --增益
		textAtlas:setColor(g_convertColor('55dd6f'))
	elseif colorFlag == 2 then --减益
		textAtlas:setColor(g_convertColor('cfcfcf'))
	end

    self:setPositionAtlas(layout,background,nil,nil,true)
    local spa = self:createActions(layout,nil,nil,nil)
    layout:runAction(spa)
end


function Hero:playHitNum(num,heroType,target,count,maxCount,_count,_maxCount)
	local _type = heroType or 1
	local isSTRIKE = false
	for i,v in ipairs(target.flag) do
		if v.flag == 2 then --暴击
			isSTRIKE = true
			break
		end
	end
	if math.abs(num) ~= 0 and (not isSTRIKE) then
		local scale = 1.2
		if _type ~= 5 then
			scale = 0.8
			if GAME_NAME == "xiyou" then
				scale = 1
			end
		end
		if num > 0 then
			_type = 6
		end

		local png = "res/fnt/fight_".._type..".fnt"
		-- if _type == 1 then
		-- 	png = "res/fnt/zhenshi.fnt"
		-- end
		
		png = g_getdecode(png)
		local layout = ccui.Layout:create()
		num = math.floor(num)
		local numstr = num..''
		if num > 0 then --加血显示+号
			numstr = '+'..numstr
		end
		local textAtlas = ccui.TextBMFont:create(numstr,png)
		local size = textAtlas:getContentSize()
		-- if _type == 1 then
		-- 	textAtlas:setScale(1.4)
		-- end
		textAtlas:setPosition(size.width / 2, 0)
	
	    self:setPositionAtlas(layout,textAtlas)
	    if num > 0 then
	    	local spa = self:createActions(layout,nil,nil,nil,scale)
	    	layout:runAction(spa)
	    else
	    	local spa = self:createBezierActions(layout,nil,nil,nil,scale)
	    	layout:runAction(spa)
	    end
	end

	if self.fightUI.nowActiondata then --非回放
		self:delayFunc(function ( ... )
			self:palyHitEft(target.flag, 1, math.abs(num),count,maxCount,_count,_maxCount)
		end,  0)
	end
end

function Hero:palyHitEft(flags,index,offnum,count,maxCount,_count,_maxCount)
	local v = flags[index]
	if v ~= nil then
		-- dump(v)
		local flageum = v.flag
		local colorid = g_tab("TAB_Effect", self.fightUI.nowActiondata.configid, 'ColourID') 
		local pngText = nil
		local value = v.value
		if flageum == 1 then
			pngText = Hero:createBuffImage('shanbi.png')
		elseif flageum == 4 then
			pngText = Hero:createBuffImage('mianyi.png')
		elseif flageum == 2 then
			value = math.floor(offnum)  --暴击量走off_hp
			colorid = g_tab('TAB_GlobleValue', 1003, 'Value')
			pngText = Hero:createBuffImage('baoji.png')
			print('[暴击], offnum,value,count,maxCount', offnum,value,count,maxCount)
		elseif flageum == 3 then
			colorid = g_tab('TAB_GlobleValue', 1004, 'Value')
			pngText = Hero:createBuffImage('xishou.png')
			if tonumber(maxCount) > 1 then
				value = math.floor(value / tonumber(maxCount) / tonumber(_maxCount)) --假多段平摊护盾吸收
			end
		end
		if flageum == 1 then
			local layout = ccui.Layout:create()
		    self:setPositionAtlas(layout,nil,pngText,flageum)
		    local spa = self:createActions(layout,nil,nil,nil,scale)
		    layout:runAction(spa)
	   	elseif flageum == 4 then
	   		local layout = ccui.Layout:create()
		    self:setPositionAtlas(layout,nil,pngText,flageum)
		    local spa = self:createActions(layout,nil,nil,nil,scale)
		    layout:runAction(spa)
		elseif value > 0 then
			if flageum == 1 or flageum == 4 then
				local layout = ccui.Layout:create()
			    self:setPositionAtlas(layout,nil,pngText,flageum)
			    local spa = self:createActions(layout,nil,nil,nil,scale)
			    layout:runAction(spa)
			else
				local png = g_getdecode("res/fnt/fight_"..colorid..".fnt")
				local textAtlas = ccui.TextBMFont:create(value,png)
				local layout = ccui.Layout:create()
			    self:setPositionAtlas(layout,textAtlas,pngText,flageum)
			    local spa = self:createBaojiActions(layout,nil,nil,nil,scale)
			    layout:runAction(spa)
			end
		end
	    self:delayFunc(function ( ... )
			self:palyHitEft(flags, index + 1, offnum,count,maxCount,_count,_maxCount)
		end, 0)
	end
end

function Hero:createBuffImage(buffname)
	local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame(buffname)
	if not frame then
		display.loadSpriteFrames("res/plist/UIFightText.plist","res/plist/UIFightText.png")
	end
	if not cc.SpriteFrameCache:getInstance():getSpriteFrame(buffname) then
		-- return print("没有找到buff票字图片")
	end
	return ccui.ImageView:create(buffname,1)
end

function Hero:createBezierActions(layout,_initScale,_maxScale,_endScale,initScale) --平A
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

function Hero:createActions(layout,_initScale,_maxScale,_endScale,initScale) --暴击
	initScale = initScale or 1
	local defaultScale = 0.6
	if GAME_NAME == "xiyou" then
		defaultScale = 1
	end
	local initScale 		= _initScale or defaultScale *initScale
	local maxScale 			= _maxScale or 1.1 *initScale
	local endScale 			= _endScale or 1 *initScale
	layout:setScale(initScale)

	--缩放渐隐
	local scaleMaxtime 		= 0.2
	local scaleDelaytime 	= 0.12
	local scaleEndtime 		= 0.07
	local delaytime 		= 0.1
	local delay2time 		= 0.21
	local FadeOuttime 		= 0.4
    local scaleMax 			= cc.ScaleTo:create(scaleMaxtime,maxScale)
    local scaleDelay 		= cc.DelayTime:create(scaleDelaytime)
    local scaleEnd 			= cc.ScaleTo:create(scaleEndtime,endScale)
    local delay 			= cc.DelayTime:create(delaytime)
    local delay2 			= cc.DelayTime:create(delay2time)
    local fadeOutCall 		= cc.CallFunc:create(function ()
		for i,v in ipairs(layout:getChildren()) do
			local fadeOut = cc.FadeOut:create(FadeOuttime)
			v:runAction(fadeOut)
		end
	end)
    local removeCall = cc.CallFunc:create(function ()
    	layout:removeFromParent()
	end)

    --运动轨迹
    local delay1time = 0.22
    local delay1 	= cc.DelayTime:create(delay1time)
    local mocetime	= scaleMaxtime + scaleDelaytime + scaleEndtime + delaytime + delay2time + FadeOuttime - delay1time
    local move 		= cc.MoveBy:create(mocetime,cc.p(0,150))

    local seq 	= cc.Sequence:create(scaleMax,scaleDelay,scaleEnd,delay,fadeOutCall,delay2,removeCall)
    local seq1 	= cc.Sequence:create(delay1,move)
    local spa 	= cc.Spawn:create(seq,seq1)
    return spa
end

function Hero:setPositionAtlas(layout,textAtlas,pngText,flageum,remheight)
	if textAtlas == nil then
		layout:setContentSize(self.Panel_hero:getContentSize().width,pngText:getContentSize().height)
		pngText:setPosition(layout:getContentSize().width/2,0)
		layout:addChild(pngText)
	elseif pngText == nil then
		layout:setContentSize(self.Panel_hero:getContentSize().width,textAtlas:getContentSize().height)
		textAtlas:setPosition(layout:getContentSize().width/2,0)
		layout:addChild(textAtlas)
	else
		local padwidth = pngText:getContentSize().width - textAtlas:getContentSize().width
		layout:setContentSize(self.Panel_hero:getContentSize().width,math.max(pngText:getContentSize().height, textAtlas:getContentSize().height))
		pngText:setAnchorPoint(cc.p(1,0))
		pngText:setPosition(cc.p(padwidth, 0))
		layout:addChild(pngText)
		textAtlas:setAnchorPoint(cc.p(0,0))
		if flageum == 2 then
			textAtlas:setPosition(cc.p(padwidth, pngText:getContentSize().height / 2 + 10))
		else
			textAtlas:setPosition(cc.p(padwidth, -8))
		end
		layout:addChild(textAtlas)
	end
	local pos = cc.p(self:getParent():getPosition())
	if not remheight then
    	layout:setPosition(pos.x,pos.y + self.Panel_hero:getContentSize().height/2 + layout:getContentSize().height)
    else
    	layout:setPosition(pos.x,pos.y + layout:getContentSize().height / 2)
    end
    layout:setAnchorPoint(cc.p(0.5,0.5))
    self.fightUI._root:addChild(layout,10000000)
end

function Hero:createBaojiActions(layout,_initScale,_maxScale,_endScale,initScale) --暴击
	local pos = cc.p(self:getParent():getPosition())
	local child1 = layout:getChildren()[1]
	local child2 = layout:getChildren()[2]
	layout:setPosition(pos)
    layout:setScale(0.01)
	if self.heroData.position <= 9 then
		child1:setAnchorPoint(cc.p(0, 0))
		child1:setPositionX(0)
		child2:setAnchorPoint(cc.p(0, 0))
		child2:setPositionX(child1:getContentSize().width)
 		layout:setAnchorPoint(cc.p(0,0))
 		layout:setPositionX(layout:getPositionX() - 60 + math.random(10))
 	else
 		child1:setAnchorPoint(cc.p(1, 0))
		child1:setPositionX(-child2:getContentSize().width)
		child2:setAnchorPoint(cc.p(1, 0))
		child2:setPositionX(0)
    	layout:setAnchorPoint(cc.p(1,0))
    	layout:setPositionX(layout:getPositionX() + 90 + math.random(10))
    end
    layout:setPositionY(layout:getPositionY() + self.Panel_hero:getContentSize().height/2)

    local delaytime = cc.DelayTime:create(0.1) --延迟出现
    local delaytime2 = cc.DelayTime:create(0.1) --延迟出现
    local moveto = cc.MoveBy:create(0.01, cc.p(0, 35 + math.random(60)))  --移动时间，移动距离
    local scaleto = cc.ScaleTo:create(0.01, 0.5) --放大时间，放大至倍数
    local scaleback = cc.ScaleTo:create(0.15, 0.45) --回弹时间，回弹至倍数

    local delayout = cc.DelayTime:create(0.5) --停留展示时间

    local fadeOutCall 		= cc.CallFunc:create(function ()
		for i,v in ipairs(layout:getChildren()) do
			local fadeOut = cc.FadeOut:create(0.3) --消失时间
			v:runAction(fadeOut)
		end
	end)
	local delayout2 = cc.DelayTime:create(0.3) --停留展示时间
    local removeCall = cc.CallFunc:create(function ()
    	layout:removeFromParent()
	end)

    local seq = cc.Sequence:create(delaytime, moveto, delayout, fadeOutCall,delayout2, removeCall)
    local seq1 = cc.Sequence:create(delaytime2, scaleto, scaleback)
    local spa 	= cc.Spawn:create(seq,seq1)
    return spa
end

return Hero