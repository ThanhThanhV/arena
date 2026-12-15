local UIFirstWeapon = class('UIFirstWeapon', Weapon)

function UIFirstWeapon:getEffectPfoIdByGroup()
	return g_tab('TAB_Effect', self.fightUI.nowConfigId, 'PerforID')
end

function UIFirstWeapon:showBighero()
end

function UIFirstWeapon:orbEffect(effectPfoId,maxCount,count)-- 子弹特效
	--print('-=-=-=-=-=-=-=-=-==-=-=-=-=-=effectPfoId-=-=-=-=:', self.heroData.configid, effectPfoId)
	local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
	if effectPfoData.OrbSound > 0 then
		AudioUtils.stopEffect()
		AudioUtils.playFightEffect(effectPfoData.OrbSound)
	end
	local time = 0.06
	if maxCount == count then
		time = 0
	end
	local de = cc.DelayTime:create(time)
	for i,v in ipairs(self.fightUI.Panel_heros) do
		if v.hero and v.hero.animation then
			v.hero.animation.effect:setTimeScale(0)
		end
	end

	local skillActionData = self:getNowActionData(effectPfoId)
	local targetlist = self.fightUI.targetlist
	-- dump(targetlist)
	
	self:playDribbleNum(maxCount,count,targetlist)

	local cal = cc.CallFunc:create(function ( ... )
		for i,v in ipairs(self.fightUI.Panel_heros) do
			if v.hero and v.hero.animation then
				v.hero.animation.effect:setTimeScale(self:getScaleSpeed())
			end
		end
		
		if effectPfoData.OrbEffect == 0 then
			for k,v in ipairs(targetlist) do
				local behithero = self:getHeroByPos(v.Position)
				self:hitEffect(effectPfoId,maxCount,count,behithero,v)
			end
		else
			if effectPfoData.OrbType == 1 then -- 抛物线
				
			elseif effectPfoData.OrbType == 2 then 
				for k,v in ipairs(targetlist) do
					local pos = self:getEffectPos(effectPfoData.OrbEffect)
					pos = self:getToFightUIPos(pos)
					local eff = GameEffect.createEffect(self,1,effectPfoData.OrbEffect,nil,nil,false)
					eff:setAnimation(0,"animation",true)
					eff:setPosition(pos)
					eff:setScale(self.heroScale)
					eff:setScaleX(self.heroScale*self.isFlipX)
					eff:addTo(self.fightUI._root,self:getParent():getLocalZOrder())
					local angle = 0

					local behithero = self:getHeroByPos(v.Position)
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
						self:hitEffect(effectPfoId,maxCount,count,behithero,v)
					end)
					local seq = cc.Sequence:create(move,endFunc)
					eff:runAction(seq)
				end
			elseif effectPfoData.OrbType == 3 then --连锁
				
			elseif effectPfoData.OrbType == 4 then --弹射
				
			end
		end
	end)

	local se = cc.Sequence:create(de,cal)  
	self._root:runAction(se)
end

function UIFirstWeapon:hitEffect(effectPfoId,maxCount,count,behithero,target)-- 命中
	--target {Position = i, off_hp = self.nowActiondata.u_Hp[index] - hero.heroData.curr_hp}
	local isMISS = false --闪避
	-- for i,flag in ipairs(target.flag) do
	-- 	if flag.flag == 1 then
	-- 		isMISS = true
	-- 		break
	-- 	end
	-- end
	-- dump(target.flag)
	if isMISS == true then
		print('闪避了')
		-- behithero:palyHitEft(target.flag, 1, math.abs(target.off_hp / maxCount),count,maxCount,1,1)
		-- behithero:changeBuff(target.buffer, count, maxCount)
		-- behithero:missAction(self.fightUI.nowActiondata.position, behithero.heroData.position, behithero)
		-- self:runChufaEffectById(effectPfoId,count,maxCount)
	else
		effectPfoId = tonumber(effectPfoId)
		local effectPfoData = g_tab("TAB_EffectPerfor",effectPfoId)
		-- dump(effectPfoData)
		if effectPfoData.HitSound > 0 then
			AudioUtils.stopEffect()
			AudioUtils.playFightEffect(effectPfoData.HitSound)
		end 
		if #effectPfoData.u_AuxiliaryEffect > 0 then --辅命中不参与任何计算，只做表现
			for i,v in ipairs(effectPfoData.u_AuxiliaryEffect) do
				local efId = v[1]
				local order = v[2]
				local acName = "animation_"..v[3]
				local animation = GameEffect.createEffect(self,1,efId)
			    animation:setAnimation(0,acName,false)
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
				animation:setScale(self.heroScale)
				animation:addTo(self.fightUI._root,order)
			end
		end
		if #effectPfoData.u_HitEffect > 0 then --主命中
			local efId = effectPfoData.u_HitEffect[1]
			local order = effectPfoData.u_HitEffect[2]
			local acName = "animation_"..effectPfoData.u_HitEffect[3]
			local animation = GameEffect.createEffect(self,1,efId)
			animation.effect:registerSpineEventHandler(function(frame)
	    		if string.find(frame.eventData.name,"hit") then
	    			-- print('[hit]', frame.eventData.name)
	    			local eventName = frame.eventData.name
	    			local _datas = string.split(eventName,"_")
					local _groupId = tonumber(_datas[2])
					local _maxCount = tonumber(_datas[3])
					local _count = _maxCount - tonumber(_datas[4]) + 1
	    			behithero:updateHp(target,count,maxCount,nil,_count,_maxCount)
	    			if _count == _maxCount then
						behithero:changeBuff(target.buffer, count, maxCount)
						behithero:buffShow(target.buffshow, count, maxCount)
					end
					self:runChufaEffectById(effectPfoId,count,maxCount)
	    		end
	    	end, 5)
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
		else 
			behithero:updateHp(target,count,maxCount)
			behithero:changeBuff(target.buffer, count, maxCount)
			behithero:buffShow(target.buffshow, count, maxCount)
			self:runChufaEffectById(effectPfoId,count,maxCount)
		end
	end
end

function UIFirstWeapon:checkActionsEnd(name)
	if name == "behit" then
		self:holdon()
	elseif name == "death" then
		self.Panel_hero:hide()
		self.Panel_title:hide()

		if self.fightUI.nowActiondata and self.fightUI.nowActiondata.position == self.heroData.position then --被反击死亡
			self:delayFunc(function ()
				self:figheBegin()
				self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
			end, 0.2/self:getScaleSpeed())
		end

	elseif name == "linkg" then
		self:elementShowOrHide(false)
		self:go()
		local isNeedMove = self.isNeedMove
		local tohero = self.tohero
		local toPos = tohero.heroData.position
		local heroPosition = self.heroData.position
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
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,pos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		elseif isNeedMove == 2 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_fronts[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		elseif isNeedMove == 3 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 2  --左
			else 
				heroAword = 1  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		elseif isNeedMove == 4 then
			local moveX = self.fightUI.Panel_center:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_center:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		elseif isNeedMove == 5 then
			local heroAword = 0
			if self.isFlipX == 1  then
				heroAword = 1  --左
			else 
				heroAword = 2  --右
			end
			local moveX = self.fightUI.Panel_enemy_centers[heroAword]:getPositionX() - SkillOffset*self.isFlipX
			local moveY = self.fightUI.Panel_enemy_centers[heroAword]:getPositionY() - self:getParent():getContentSize().height/2
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,moveY))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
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
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,colParentpos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		elseif isNeedMove == 7 or isNeedMove == 8 then  		--打1排 || 打2排
			local top = 0
			local ttop = 0
			for i,v in ipairs(self.fightUI.targetlist) do
				top = math.max(top, v.Position)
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
			local move = cc.MoveTo:create(0.2/self:getScaleSpeed(),cc.p(moveX,ttopParentpos.y))
			local seq = cc.Sequence:create(delay,move,attckFunc)
			self.fightUI.Panel_heros[heroPosition]:runAction(seq)
		end
	elseif name == "linkb" then		
		self:holdon()
		self:figheBegin()
		self:getParent():setLocalZOrder(self:getParent().initLocalZOrder)
	elseif name == 'back' then
		
	end
	
end

function UIFirstWeapon:buffShow(buffshow, count, maxCount)
	--print('[buffshow]', count, maxCount)
	if tonumber(count) ~= tonumber(maxCount) then --伤害平分，buff末端表现
		return
	end
	if self.curr_hp <=0 then --死了不飘
		return
	end
	for i,v in ipairs(buffshow) do
		self:delayFunc(function ( )
			self:playBuffActionText(v,0)
		end,0.3 * (i - 1))
	end
end

function UIFirstWeapon:changeBuff(buffData, count, maxCount)
	if tonumber(count) ~= tonumber(maxCount) then --伤害平分，buff末端表现
		return
	end
	if self.curr_hp <=0 then --死了不飘
		return
	end

	buffData = buffData or {}
	local buffType = {}  --同type只显示一图标
	for i,buff in ipairs(buffData) do
		local bType = g_tab("TAB_Buffer",buff,"Type")
		if not bType then
			print('没有buff的configid:', buff)
		else
			if not buffType[bType] then
				buffType[bType] = {}
			end
			table.insert(buffType[bType], buff)

			-- if self:isBuffChange(buff.configid,buff.layers) then
			-- 	local IsShow = g_tab("TAB_Buffer",buff.configid,"IsShow")
			-- 	local s_Show = g_tab("TAB_Buffer",buff.configid,"s_Show")
			-- 	local Flag = g_tab("TAB_Buffer",buff.configid,"Flag")
			-- 	if IsShow == 1 then
			-- 		self:delayFunc(function ( )
			-- 			self:playBuffActionText(s_Show,Flag)
			-- 		end,0.3 * (i - 1))
			-- 	end
			-- 	self:playBuffImageActions(bType)
			-- end
		end
	end

	--TODO

	self.ListView_buff:removeAllItems()
	-- dump(buffType)
	for bType,buffers in pairs(buffType) do
		-- print(bType,buffers)
		for index,buff in ipairs(buffers) do
			-- print(index,buff)
			local BuffIcon = g_tab("TAB_Buffer",buff,"BuffIcon")
			if BuffIcon and BuffIcon ~= 0 then
				-- print('==============buff.configid:'..buff.configidm, '================BuffIcon:'..BuffIcon)
				local Panel_buff_item = self.Panel_buff:clone():show()
				local Image_buff = g_seekWidgetByName(Panel_buff_item,"Image_buff_icon")
				local Text_lay = g_seekWidgetByName(Panel_buff_item,"Text_lay")
				local Text_lv = g_seekWidgetByName(Panel_buff_item,"Text_lv")
				local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png")
				if not frame then
					display.loadSpriteFrames("res/plist/buff.plist","res/plist/buff.png")
				end
				if not cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png") then
					return --print("没有找到buffIcon图片")
				end
				Image_buff:loadTexture("buff_" .. BuffIcon .. ".png",1)
				Text_lv:setString(#buffers)
				Text_lay:setString('')
				if #self.ListView_buff:getItems() < 5 then
					self.ListView_buff:addChild(Panel_buff_item)
				end
				break
			end
		end
	end
	self.buffData = buffData
	self:changeBuffEffectPoint()
end

function UIFirstWeapon:changeBuffEffectPoint()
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
		if not table.indexof(buffids, v) then
				table.insert(buffids, v)
				local BuffEffect = g_tab("TAB_Buffer",v,"u_BuffEffect")
				local BuffPoint = g_tab("TAB_Buffer",v,"BuffPoint")
				for i,v in ipairs(BuffEffect) do
					local id = v[1]
					local order = v[2]
					if not id then
						break
					end
					if self.animation and self.animation.effect then
						local effect = GameEffect.createEffect(self,2,id,nil,nil,false,1)
						effect:setAnchorPoint(cc.p(0.5, 0.5))
						effect:setAnimation(0,"animation",true)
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

function UIFirstWeapon:playHitNum(num,heroType,target,count,maxCount,_count,_maxCount)
	local _type = heroType or 1
	local isSTRIKE = false
	-- for i,v in ipairs(target.flag) do
	-- 	if v.flag == 2 then --暴击
	-- 		isSTRIKE = true
	-- 		break
	-- 	end
	-- end
	if target.strike == 1 then
		isSTRIKE = true
	end
	if math.abs(num) ~= 0 and (not isSTRIKE) then
		local scale = 1.2
		if _type ~= 5 then
			scale = 0.8
		end
		if num > 0 then
			_type = 6
		end
		local png = "res/fnt/fight_".._type..".fnt"
		png = g_getdecode(png)
		local layout = ccui.Layout:create()
		num = math.floor(num)
		local numstr = num..''
		if num > 0 then --加血显示+号
			numstr = '+'..numstr
		end
		local textAtlas = ccui.TextBMFont:create(numstr,png)
		local size = textAtlas:getContentSize()
		textAtlas:setPosition(size.width / 2, 0)
	    self:setPositionAtlas(layout,textAtlas)
	    if num > 0 then
	    	local spa = self:createActions(layout,nil,nil,nil,scale)
	    	layout:runAction(spa)
	    else
	    	local spa = self:createBezierActions(layout,nil,nil,nil,scale)
	    	layout:runAction(spa)
	    end
	else
		self:palyHitEft({{flag = 2}}, 1, math.abs(num),count,maxCount,_count,_maxCount)
	end
end

function UIFirstWeapon:palyHitEft(flags,index,offnum,count,maxCount,_count,_maxCount)
	local v = flags[index]
	if v ~= nil then
		-- dump(v)
		local flageum = v.flag
		local colorid = g_tab("TAB_Effect", self.fightUI.nowActiondata.Effect_id, 'ColourID') 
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
			-- print('[暴击], offnum,value,count,maxCount', offnum,value,count,maxCount)
		elseif flageum == 3 then
			colorid = g_tab('TAB_GlobleValue', 1004, 'Value')
			pngText = Hero:createBuffImage('xishou.png')
			if tonumber(maxCount) > 1 then
				value = math.floor(value / tonumber(maxCount) / tonumber(_maxCount)) --假多段平摊护盾吸收
			end
		end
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
		    local spa = self:createActions(layout,nil,nil,nil,scale)
		    layout:runAction(spa)
		end
	    self:delayFunc(function ( ... )
			self:palyHitEft(flags, index + 1, offnum,count,maxCount,_count,_maxCount)
		end, 0)
	end
end

function UIFirstWeapon:playDribbleNum(maxCount,count,target)
	if self.fightUI and self.fightUI.combat then
		local bosshurt = 0
		if tonumber(maxCount) == tonumber(count) then
			for i,tar in ipairs(target) do
				self.dribblehurt = self.dribblehurt + tar.off_hp
				bosshurt = bosshurt + tar.off_hp
			end
		end
		self.dribblenum = self.dribblenum + #target --连击数
		local hurt = 0
		if tonumber(maxCount) == tonumber(count) and self.dribblenum > 1 then --连击伤害
			hurt = self.dribblehurt
		end
		if self.heroData.position and self.heroData.position > 9 then --总伤害
			bosshurt = 0
		end
		-- release_print(self.__cname, debug.getinfo(1).currentline, 'self.needmoveback:', self.needmoveback, '#target:'..#target, 'maxCount == count', maxCount, count, 'self.dribblenum:'..self.dribblenum, 'hurt:'..hurt)
		if self.fightUI.combat.playDribbleNum then
			self.fightUI.combat:playDribbleNum(self.dribblenum, bosshurt, hurt, self:getScaleSpeed(), self.fightUI.roundIndex)
		end
	end
end

return UIFirstWeapon