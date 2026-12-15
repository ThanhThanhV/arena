local UIResonance = class('UIResonance', UIBase)

function UIResonance:onInit()
	self.csbPath = 'res/ccs/UIResonance.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close ))
	self:addTouchEventListenerWithType(self.nodes.Button_instr, handler(self, self.showrule))
	self.Button_activation = g_seekWidgetByName(self._root,"Button_activation",handler(self,self.activit)):hide()
	
	g_seekWidgetByName(self._root,"Panel_activation_effect",handler(self,self.activit)):hide()
	self.Button_activation:setLocalZOrder(99)
	self.Button_24 = g_seekWidgetByName(self._root,"Button_24",handler(self,self.leveUp))
	self.Button_25 = g_seekWidgetByName(self._root,"Button_25",handler(self,self.goToStar))
	self.Button_begin = g_seekWidgetByName(self._root,"Button_begin",handler(self,self.showLvPanel))
	self.Button_1 = g_seekWidgetByName(self._root,"Button_max",handler(self,self.openActAll)):hide()

	self.Button_level = g_seekWidgetByName(self._root,"Button_level",handler(self,self.changeType))
	self.Button_equip = g_seekWidgetByName(self._root,"Button_equip",handler(self,self.changeType))

	self.Panel_root1 = g_seekWidgetByName(self._root,"Panel_root1")
	self.Panel_root2 = g_seekWidgetByName(self._root,"Panel_root2")
	self.Panel_tip_1 = g_seekWidgetByName(self._root,"Panel_tip_1")

	self.Button_level_up = g_seekWidgetByName(self._root,"Button_level_up",handler(self,self.openLevel)):hide()
	self.Text_equip_tips = g_seekWidgetByName(self._root,"Text_equip_tips")
	self.nodes.Image_223:hide()
	self.nodes.Panel_tips:hide()
	self.refitem = {}
	self.items = {
		self.nodes.Image_96,self.nodes.Image_97,self.nodes.Image_98
	}
	self.addConfigid = {36,37,38,39,40,41}
	self.action_ui_state = 2
	
	self.testTime = g_server_time + 30
	self.nodes.Text_60:getVirtualRenderer():setMaxLineWidth(self.nodes.Text_60:getContentSize().width)
	self.nodes.Text_60:ignoreContentAdaptWithSize(true)
	self.nodes.Text_60:setString(g_getStrById(3935))

	self:changeType(self.Button_level)

	if g_player.lv < g_tab("TAB_GlobleValue",10355,"Value") then
		self.Button_level:hide()
		self.Button_equip:hide()
	end	
end

function UIResonance:changeType(sender )
	if sender == self.Button_level then
		self.selectPage = 1
		self.Panel_root1:show()
		self.Panel_root2:hide()
		self.Panel_tip_1:show()
		self.nodes.Image_37:show()
		self.Button_level:setBright(false)
		self.Button_equip:setBright(true)
		self.Button_level:getChildren()[1]:setColor(cc.c3b(113,49,11))
		self.Button_equip:getChildren()[1]:setColor(cc.c3b(242,226,176 ))
		if not self.hero then
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_INIT_REQ)
		end	
	else
		self.selectPage = 2
		self.Panel_root1:hide()
		self.Panel_root2:show()
		self.Panel_tip_1:hide()
		self.nodes.Image_37:hide()
		self.Button_level:setBright(true)
		self.Button_equip:setBright(false)
		self.Button_equip:getChildren()[1]:setColor(cc.c3b(113,49,11))
		self.Button_level:getChildren()[1]:setColor(cc.c3b(242,226,176 ))
		-- if #ResonanceCache.equipInfo == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_GETEXTENDS_REQ)
		-- else
		-- 	self:drawResonEquip()
		-- end		

		
	end	
end

function UIResonance:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RESONATE_INIT_RESP and reader.returncode == 0 then
		self.hero = ResonanceCache.hero
		self.resonate = ResonanceCache.resonate
		self:addReddot(self.__cname, self.Button_activation, -6, -6, ResonanceCache.reddotAct, 1)
		self:topBossModel()
		self:resonateList()
		if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
			self.nodes.Panel_tips:show()
			self.Button_1:show()
			self.levelData = self:getLevelData()
			self.nodes.Image_223:show()
			self:drawLevel()
			g_loadTextureByCode(self.nodes.Image_caves_bg,"res/images/UIResonance/resonance_bg_2.png",self)
			if self.isAct  then
				self:drawActiviAction()
				self.isAct = false
			else
				self._actions:play("move_off",false)
				self.Button_begin:setScaleX(-1)	
			end	
		end	
	elseif msgid == msg_pb.MSGID_RESONATE_UPDATE_RESP and reader.returncode == 0 then
		self:topBossModel()
		self:resonateList()
		if self.curresonate and self.curresonate.heroid == 0 and self.curresonate.heroid ~= reader.resonate.heroid then
			self.curresonate = nil
			if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
				g_openDlgWithName('UIResonanceSuccess', nil, {baseherolv = self.baseherolv[1], rsMaxLv = ResonanceCache.lv, hero = HeroCache.getHeroInfo(reader.resonate.heroid)})
			else	
				g_openDlgWithName('UIResonanceSuccess', nil, {baseherolv = self.baseherolv[1], rsMaxLv = self.list[#self.list].lv, hero = HeroCache.getHeroInfo(reader.resonate.heroid)})
			end
		end
		self.inherosonate = 0
		for i,v in ipairs(self.resonate) do
			if v.heroid > 0 then
				self.inherosonate = self.inherosonate + 1
			end
		end
		self.nodes.Text_diamond_num:setString(string.format(g_getStrById(1264), self.inherosonate, #self.resonate))
		if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
			self.nodes.Text_diamond_num:setString(string.format(g_getStrById(1264), self.inherosonate+self.addHeroNum, #self.resonate+6))
		end
	elseif msgid == msg_pb.MSGID_RESONATE_UPLV_RESP	and reader.returncode == 0 then
		self:drawLevel()
		-- self:topBossModel()
		-- self:resonateList()
		self:updateHeroLv()
		g_showTipsById(3944)
		-- 

	elseif msgid == msg_pb.MSGID_RESONATE_ADVANCED_RESP and reader.returncode == 0 then	 
		self.nodes.Panel_tips:show()
		self.Button_1:show()
		self.isAct = true
		-- self:drawActiviAction()
	elseif msgid == msg_pb.MSGID_RESONATE_LVCHANGE_RESP and reader.returncode == 0 then
		g_openDlgWithName("UIResonanceBoost",nil,{lastlv = ResonanceCache.maxlv,lv = reader.newlv,list = reader.new_list},9999)
		ResonanceCache.maxlv = reader.newlv
		self:drawLevel()
	elseif msgid == msg_pb.MSGID_RESONATE_GETEXTENDS_RESP and reader.returncode == 0 then
		-- printLog(reader)	
		-- dump(ResonanceCache.equipInfo)
		self:drawResonEquip()
	end
end

function UIResonance:updateHeroLv()
	if not ResonanceCache.lv or ResonanceCache.lv == 0 then
		self.nodes.Text_28:setString(string.format(g_getStrById(1476), self.list[#self.list].lv))
		-- self.Button_activation:show()
		if g_tab("TAB_GlobleValue",10355,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10355,"Value") then
			self.Button_activation:show()
			-- self.Panel_effect_light
			
		end	
	else
		self:resonActiv()
	end		
	if not self.Text_lv1 then 
		self.Text_lv1 = g_createRichLabelByCopy(self.nodes.Text_lv, '',OUTLINE_FLAG, '#400500')
	end
	self.needLvText:setString(string.format(g_getStrById(3973),ResonanceCache.lv,ResonanceCache.maxlv ))
	self.Text_lv1:setString(string.format(g_getStrById(3974),ResonanceCache.lv,ResonanceCache.maxlv ) )
	for i=1,6 do
		if self.listAdd[i] then
			local Panel_hero = self.nodes['Panel_hero_'..i]
			Panel_hero.data = self.listAdd[i]		
			local Text_hero_lv = g_seekWidgetByName(Panel_hero, 'Text_hero_lv'):setString(string.format(g_getStrById(361), ResonanceCache.lv))
		end	
	end

	for i,v in ipairs(self.nodes.ListView_5.cells) do
		if g_seekWidgetByName(v,"Text_lv") then
			 g_seekWidgetByName(v,"Text_lv"):setString(ResonanceCache.lv)
		end	
	end
end

function UIResonance:openActAll(  )
	g_openDlgWithName("UIResonanceIncrease")
end

function UIResonance:goToStar( ... )
	g_openUIBySouceType(54)
end

function UIResonance:showLvPanel( ... )
	if self.action_ui_state == 1 then
		self.action_ui_state = 2
		-- self:outAni()
		self._actions:play("move_off",false)
		self.Button_begin:setScaleX(-1)
	elseif self.action_ui_state == 2 then
		self.action_ui_state = 1
		self._actions:play("move_on",false)
		-- self:inAni()
		self.Button_begin:setScaleX(1)
	end
end

function UIResonance:outAni( )
	-- if self.isAni then
	-- 	return
	-- end	
	-- self.isAni = true
	-- local x = self.nodes.Panel_tips:getPositionX()
	-- local y = self.nodes.Panel_tips:getPositionY()
	-- local move = cc.MoveTo:create(0.2,cc.p(x - 170,y))
	-- local callfun = cc.CallFunc:create(function ()
	-- 	self.isAni = false
	-- end)
	-- local seq = cc.Sequence:create(move,callfun)
	-- self.nodes.Panel_tips:runAction(seq)
end

function UIResonance:inAni( ... )
	-- if self.isAni then
	-- 	return
	-- end	
	-- local x = self.nodes.Panel_tips:getPositionX()
	-- local y = self.nodes.Panel_tips:getPositionY()
	-- local move = cc.MoveTo:create(0.2,cc.p(x + 170,y))
	-- local callfun = cc.CallFunc:create(function ()
	-- 	self.isAni = false
	-- end)
	-- local seq = cc.Sequence:create(move,callfun)
	-- self.nodes.Panel_tips:runAction(seq)
end

function UIResonance:drawLevel( ... )
	print("ResonanceCache.maxlv==",ResonanceCache.maxlv,"ResonanceCache.lv==",ResonanceCache.lv)
	self.levelData = self:getLevelData()
	if ResonanceCache.lv ~= 0 and  ResonanceCache.lv >= ResonanceCache.maxlv then
		self.nodes.Panel_55:hide()
		self.nodes.Panel_star:show()
		local data = g_tabSrc("TAB_ResonanceLevel")
	
		if data[#data].id <= ResonanceCache.lv then
			self.nodes.Text_61:setString(g_getStrById(3975))
			g_gray(self.nodes.Button_25)
		end	
	else	
		self.nodes.Panel_55:show()
		self.nodes.Panel_star:hide()
		for i,v in ipairs(self.levelData.u_Levelup) do
			local panel = self.items[i]
			local icon = g_seekWidgetByName(panel,"Image_67")
			local text = g_seekWidgetByName(panel,"Text_56")
			print(tolua.isnull())
			g_createClickIcon(icon, v[1],self)
			text:setString(g_getBigNumString(ItemCache.getItemCount(v[1])) .."/"..g_getBigNumString(v[2]))

			if ItemCache.getItemCount(v[1]) < v[2] then
				text:setColor(cc.c3b(255,0,0))
			else
				text:setColor(g_convertColor("00D300"))	
			end	
		end	
	end	
end

function UIResonance:leveUp()
	self.lastLv = ResonanceCache.lv
	for i,v in ipairs(self.levelData.u_Levelup) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			return g_showItemNotEnough(v[1])
		end	
	end	
	local reader = resonate_pb.MSG_RESONATE_UPLV_REQ()
	reader.uplv = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_UPLV_REQ,reader)
end

function UIResonance:getLevelData(  )

	for i,v in ipairs(g_tabSrc("TAB_ResonanceLevel")) do
		if v.id == ResonanceCache.lv then
			return v
		end		
	end
	return nil
end

function UIResonance:activit(  )
	for i,v in ipairs(self.list) do
		if v.lv < 340 or v.star <13 then
			return g_showTipsById(3943)
		end	
	end
	
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_ADVANCED_REQ)
end

function UIResonance:drawActiviAction( ... )
	
	self.maskLayout = ccui.Layout:create()
	self.maskLayout:setTouchEnabled(true)
    self.maskLayout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid) --设置颜色
    self.maskLayout:setBackGroundColor(cc.c3b(0,0,0))
    self.maskLayout:setAnchorPoint(0.5, 0.5)
    self.nodes.Panel_black:addChild(self.maskLayout)
    -- self.maskLayout:setZOrder(50)
    self.maskLayout:setContentSize(display.width,display.height)
    self.maskLayout:setPosition(display.width/2,display.height/2)
    
    -- self.nodes.Image_2:hide()
    local ids = {1,3,5,6,4,2}
	for i=1,6 do
		self.nodes['Panel_activation_effect_'..ids[i]]:setZOrder(410000 + ids[i])
		self.nodes['Panel_hero_'..ids[i]]:setZOrder(9999 + ids[i])
	end

	self:footEffect(1)
end

function UIResonance:footEffect( id )
	local ids = {1,3,5,6,4,2}
	print(ids[id])
	self.nodes['Panel_activation_effect_'..ids[id]]:removeAllChildren()
	g_seekWidgetByName(self.nodes['Panel_hero_'..ids[id]],"Text_hero_lv"):setColor(g_convertColor("79BEFE"))
	local effect = GameEffect.createEffect(self,4, 244, nil, function (  )
		if id == 6 then
			self:resonActiv()
			self.nodes.Panel_lucency:setZOrder(9999)
			self.nodes.Image_223:show()
			local fadeOut = cc.FadeOut:create(2)
			local callFunc =cc.CallFunc:create(function (  )
				self.maskLayout:removeFromParent()
				-- self.nodes.Image_223:hide()
				-- self.nodes.Image_2:show()
				-- self._actions:play("hang_on",false)
				g_openDlgWithName("UIUpSuccess",DlgManager._tips,{pic = 3})
				self.nodes.Image_activate:setZOrder(9999999)
				self:delayFunc(function (  )
					self.action_ui_state = 2
					self._actions:play("move_off",false)
					self.Button_begin:setScaleX(-1)
				end,1)
				for i=1,#self.listAdd do
					local Panel_hero = self.nodes['Panel_hero_'..i]
					UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.uploadHero))
					Panel_hero.data = self.listAdd[i]
					local Panel_hero_hold = g_seekWidgetByName(Panel_hero, 'Panel_hero_hold',handler(self,self.uploadHero))
					Panel_hero_hold.data = self.listAdd[i]
				end	
			end)
			local spa 	= cc.Sequence:create(fadeOut, callFunc)
			self.maskLayout:runAction(spa)
		else
			self:footEffect(id+1)
		end		
	end, true, false)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes['Panel_activation_effect_'..ids[id]]:getContentSize().width / 2, self.nodes['Panel_activation_effect_'..ids[id]]:getContentSize().height / 2))
	effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.nodes['Panel_activation_effect_'..ids[id]])
end

function UIResonance:topBossModel()
	self.list = {}
	self.addHeroNum = 0
	--print('=========#self.hero============', #self.hero)
	for i,v in ipairs(self.hero) do
		--print(i, v)
		table.insert(self.list, HeroCache.getHeroInfo(v))
	end
	table.sort(self.list, function(a, b)
		if a.lv ~= b.lv then
			return a.lv > b.lv
		end
	end)
	print(ResonanceCache.lv,"ResonanceCache.lv")
	self.nodes.Panel_activation_effect:removeAllChildren()
	self.nodes.Panel_activation_effect:show()
	local effect = GameEffect.createEffect(self,4, 49, nil, nil, false, true)
	effect:setPosition(cc.p(self.nodes.Panel_activation_effect:getContentSize().width / 2, self.nodes.Panel_activation_effect:getContentSize().height/2 ))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_activation_effect)
	-- if #self.list == 6 then
		if not ResonanceCache.lv or ResonanceCache.lv == 0 then
			self.nodes.Text_28:setString(string.format(g_getStrById(1476), self.list[#self.list].lv))
			-- self.Button_activation:show()
			if g_tab("TAB_GlobleValue",10355,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10355,"Value") then
				self.Button_activation:show()
				-- self.Panel_effect_light
				
			end	
		else
			self:resonActiv()
		end		

		if self.listAdd  then
			self.bosstime = {}
			if not self.isAct then
				for i=1,#self.listAdd do
					local Panel_hero = self.nodes['Panel_hero_'..i]
					UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.uploadHero))
					Panel_hero.data = self.listAdd[i]
					local Panel_hero_show = self.nodes['Panel_hero_show_'..i]:hide()
					Panel_hero_show:setEnabled(false)
					local Panel_hero_hold = g_seekWidgetByName(Panel_hero, 'Panel_hero_hold',handler(self,self.uploadHero))
					Panel_hero_hold.data = self.listAdd[i]
					Panel_hero_hold:removeAllChildren()
					local Text_hero_lv = g_seekWidgetByName(Panel_hero, 'Text_hero_lv'):hide()

					self.nodes['Panel_foot_effect_'..i]:removeAllChildren()
					local effect = GameEffect.createEffect(self,4, 68, nil, nil, false, true)
					effect:setPosition(cc.p(self.nodes['Panel_foot_effect_'..i]:getContentSize().width / 2, 0))
					effect:setAnimation(0,"dizuo",true)
					effect:addTo(self.nodes['Panel_foot_effect_'..i])

					self.nodes['Panel_effect_'..i]:removeAllChildren()
					local effect = GameEffect.createEffect(self,4, 68, nil, nil, false, true)
					effect:setPosition(cc.p(self.nodes['Panel_effect_'..i]:getContentSize().width / 2, 0))
					effect:setAnimation(0,"lujin"..i,true)
					effect:addTo(self.nodes['Panel_effect_'..i])
					if self.listAdd[i].heroid ~= 0 then
						Text_hero_lv:show()
						Text_hero_lv:setString(string.format(g_getStrById(361), ResonanceCache.lv))
						-- print('self.list[i].configid, self.list[i].star', self.list[i].configid, self.list[i].star)
						local heroData = LocalData.getHeroBaseInfo(self.listAdd[i].hero.configid, self.listAdd[i].hero.star)
						local modelid = heroData.RoleShapesID
						local localHeroData = g_tab("TAB_Hero",self.listAdd[i].hero.configid)
						local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID,self.listAdd[i].hero.breaklv)

						local maxLv = math.min(heroData.Level,breakMd.MaxLevel)
						if maxLv < ResonanceCache.lv then
							Text_hero_lv:setString(string.format(g_getStrById(361), self.listAdd[i].hero.lv))
						end	
						for i_,v_ in pairs(SkinCache.skinList) do
							print(g_tab("TAB_Skin",v_.configid,"HeroId"),self.listAdd[i].configid,"]]]]]]")
							if g_tab("TAB_Skin",v_.configid,"HeroId") == self.listAdd[i].hero.configid and self.listAdd[i].hero.skinid == v_.configid then
								modelid = modelid..g_tab("TAB_Skin",v_.configid,"s_ModelId")
								break
							end
						end
						--cc.c3b(30, 116, 202)
						Text_hero_lv:setColor(g_convertColor("79BEFE"))
						local effect = GameEffect:create(self,0, modelid, nil, nil, false, true)
						effect:setScale(0.4)
						effect:setPosition(Panel_hero_hold:getContentSize().width / 2, 0)
						effect:addTo(Panel_hero_hold)
						effect:setAnimation(1, 'holdon', true)

						
					else
						Panel_hero_show:show()
						local add = g_seekWidgetByName(Panel_hero_show,"Button_add_hero",handler(self,self.uploadHero))
						local Image_times = g_seekWidgetByName(Panel_hero_show,"Image_times")
						local Image_lock = g_seekWidgetByName(Panel_hero_show,"Image_lock"):hide()
						Panel_hero_show.data = self.listAdd[i]
						add.data = self.listAdd[i]
						if self.listAdd[i].cooldown == 0 then
							add:show()
							Image_times:hide()
						else
							add:hide()	
							Image_times:show()
							table.insert(self.bosstime,Panel_hero_show)
						end	
						
						Text_hero_lv:setString(g_getStrById(620))

					end
				end
			end	
		else	
			for i=1,#self.list do
				local Panel_hero = self.nodes['Panel_hero_'..i]
				local Panel_hero_show = self.nodes['Panel_hero_show_'..i]:hide()
				local Panel_hero_hold = g_seekWidgetByName(Panel_hero, 'Panel_hero_hold')
				Panel_hero_hold:removeAllChildren()
				local Text_hero_lv = g_seekWidgetByName(Panel_hero, 'Text_hero_lv')
				if i <= #self.list then
					Text_hero_lv:setString(string.format(g_getStrById(361), self.list[i].lv))
					-- print('self.list[i].configid, self.list[i].star', self.list[i].configid, self.list[i].star)
					local modelid = LocalData.getHeroBaseInfo(self.list[i].configid, self.list[i].star).RoleShapesID
					for i_,v_ in pairs(SkinCache.skinList) do
						print(g_tab("TAB_Skin",v_.configid,"HeroId"),self.list[i].configid,"]]]]]]")
						if g_tab("TAB_Skin",v_.configid,"HeroId") == self.list[i].configid and self.list[i].skinid == v_.configid then
							modelid = modelid..g_tab("TAB_Skin",v_.configid,"s_ModelId")
							break
						end
					end
					local effect = GameEffect:create(self,0, modelid, nil, nil, false, true)
					effect:setScale(0.4)
					effect:setPosition(Panel_hero_hold:getContentSize().width / 2, 0)
					effect:addTo(Panel_hero_hold)
					effect:setAnimation(1, 'holdon', true)

					self.nodes['Panel_foot_effect_'..i]:removeAllChildren()
					local effect = GameEffect.createEffect(self,4, 68, nil, nil, false, true)
					effect:setPosition(cc.p(self.nodes['Panel_foot_effect_'..i]:getContentSize().width / 2, 0))
					effect:setAnimation(0,"dizuo",true)
					effect:addTo(self.nodes['Panel_foot_effect_'..i])

					self.nodes['Panel_effect_'..i]:removeAllChildren()
					local effect = GameEffect.createEffect(self,4, 68, nil, nil, false, true)
					effect:setPosition(cc.p(self.nodes['Panel_effect_'..i]:getContentSize().width / 2, 0))
					effect:setAnimation(0,"lujin"..i,true)
					effect:addTo(self.nodes['Panel_effect_'..i])
				else
					Text_hero_lv:setString(g_getStrById(620))
				end
			end
		end	
	-- end
	self.nodes.Panel_effect:removeAllChildren()
	local id = 68
	if  ResonanceCache.lv and  ResonanceCache.lv ~= 0 then 
		id = 240
		local effect = GameEffect.createEffect(self,4, id, nil, nil, false, true)
		effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
		effect:setAnimation(0,"animation",true)
		effect:addTo(self.nodes.Panel_effect)
	else
		local effect = GameEffect.createEffect(self,4, id, nil, nil, false, true)
		effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
		effect:setAnimation(0,"shuijin",true)
		effect:addTo(self.nodes.Panel_effect)	
	end	
	
	-- self.nodes.Panel_effect_light:removeAllChildren()
	if self.nodes.Panel_effect_light.effect then
		self.nodes.Panel_effect_light.effect:removeFromParent()
		self.nodes.Panel_effect_light.effect = nil
	end	
	local effect = GameEffect.createEffect(self,4, 68, nil, nil, false, true)
	effect:setPosition(cc.p(self.nodes.Panel_effect_light:getContentSize().width / 2, 0))
	effect:setAnimation(0,"faguang",true)
	effect:addTo(self.nodes.Panel_effect_light)
	self.nodes.Panel_effect_light.effect = effect
end

function UIResonance:resonActiv()
	if not self.needLvText then 
		self.needLvText = g_createRichLabelByCopy(self.nodes.Text_28, '',OUTLINE_FLAG, '#400500')
	end
	self.needLvText:setString(string.format(g_getStrById(3973),ResonanceCache.lv,ResonanceCache.maxlv ))
	self.Button_activation:hide()
	if not self.Text_lv1 then 
		self.Text_lv1 = g_createRichLabelByCopy(self.nodes.Text_lv, '',OUTLINE_FLAG, '#400500')
	end
	self.needLvText:setString(string.format(g_getStrById(3973),ResonanceCache.lv,ResonanceCache.maxlv ))
	self.Text_lv1:setString(string.format(g_getStrById(3974),ResonanceCache.lv,ResonanceCache.maxlv ) )
	self.list = {}
	self.listAdd = {}
	for k,v in pairs(self.resonate) do

		if tonumber(k) and tonumber(k) >=36 then
			table.insert(self.list, HeroCache.getHeroInfo(v.heroid))
			local data = {}
			data.configid = v.configid
			data.heroid = v.heroid
			data.cooldown = v.cooldown
			if v.heroid ~= 0 then
				self.addHeroNum = self.addHeroNum + 1
				data.hero = HeroCache.getHeroInfo(v.heroid)
			end
			table.insert(self.listAdd,data)
		end	
	end
	table.sort(self.listAdd,function ( a,b )
		return a.configid < b.configid
	end)
end

function UIResonance:uploadHero(sender)
	if not ResonanceCache.lv or ResonanceCache.lv == 0 then
		return
	end
	self:showOprate(sender)	
end

function UIResonance:resonateList()
	self.gridlen = #g_tabSrc('TAB_Resonance')
	self.inherosonate = 0
	self:stopAllActions()
	self.refitem = {}
	
	self.tabdata = {}
	-- dump(#self.resonate)
	-- dump(self.gridlen)
	local data = {}
	for i,v in pairs(self.resonate) do
		if i <= 35 then
			table.insert(data,v)
		end	
	end
	for i=1,self.gridlen do
		if i <= #data then
			print(i)
			if  self.resonate[i].heroid > 0 then
				self.inherosonate = self.inherosonate + 1
			end
			self.tabdata[i] = self.resonate[i]
		else
			self.tabdata[i] = {configid = i}
		end
	end
	-- printLog( self.tabdata)
	-- dump(self.resonate)
	if not self.isFirst then
		self.isFirst = true
		self.nodes.ListView_5:removeAllChildren()
		g_createListViewItem(self, self.nodes.ListView_5, 5, self.tabdata, self.nodes.Panel_hero_show, handler(self, self.updateItem), #self.tabdata)
	else
		for i,v in ipairs(self.nodes.ListView_5.cells) do
			self:remReddot(v)
			v.data = self.tabdata[i]
			v.index = i
			self:updateItem(v)
		end
	end
	
	self.nodes.Text_diamond_num:setString(string.format(g_getStrById(1264), self.inherosonate, #self.resonate))
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		self.nodes.Text_diamond_num:setString(string.format(g_getStrById(1264), self.inherosonate+self.addHeroNum, #self.resonate+6))
	end	

	self:showReddot()
end

function UIResonance:updateItem(Panel_hero_show)
	local data = Panel_hero_show.data
	local Panel_hero_item = g_seekWidgetByName(Panel_hero_show, 'Panel_hero_item'):hide()
	local Button_add_hero = g_seekWidgetByName(Panel_hero_show, 'Button_add_hero'):hide()
	local Image_lock = g_seekWidgetByName(Panel_hero_show, 'Image_lock'):hide()
	local Image_times = g_seekWidgetByName(Panel_hero_show, 'Image_times'):hide()
	local Text_times = g_seekWidgetByName(Panel_hero_show, 'Text_times')
	if data.heroid ~= nil then
		if data.heroid > 0 then
			Panel_hero_item:show()
			Panel_hero_item:removeAllChildren()
			dump(data.heroid)
			print(HeroCache.getHeroInfo(data.heroid).configid)
			Panel_hero_item:addChild(G_ItemAll:icon({configid = HeroCache.getHeroInfo(data.heroid).configid, netData = HeroCache.getHeroInfo(data.heroid)}))
			local text = g_seekWidgetByName(Panel_hero_item,"Text_lv")
			text:enableOutline(cc.c3b(0,0,0), 2)
		elseif data.cooldown > 0 and data.cooldown + g_tab('TAB_Resonance', data.configid, 'ColdDown') * 60 - g_now_time() > 0 then
			Image_times:show()
			Text_times:setString(g_getLeaveTimeH(data.cooldown + g_tab('TAB_Resonance', data.configid, 'ColdDown') - g_server_time))
		else
			Button_add_hero:show()
		end
	else
		if Panel_hero_show.index == #self.resonate + 1 then
			self:addReddot(self.__cname, Panel_hero_show, -6, -6, ResonanceCache.lockItem, 1)
			
		end
		Image_lock:show()
	end
	Panel_hero_show.data = data
	self:addTouchEventListenerWithType(Panel_hero_show, handler(self, self.showOprate))
	if data.cooldown and data.cooldown > 0 then
		self.refitem[data.configid] = Panel_hero_show
	end
end

function UIResonance:update()
	if self.refitem then
		for k,v in pairs(self.refitem) do
			if v then
				g_seekWidgetByName(v, 'Text_times'):setString(g_getLeaveTimeH(v.data.cooldown  + g_tab('TAB_Resonance', v.data.configid, 'ColdDown') * 60 - g_server_time))
				if v.data.cooldown + g_tab('TAB_Resonance',  v.data.configid, 'ColdDown') * 60  - g_server_time <=0 then
					g_seekWidgetByName(v, 'Image_times'):hide()
					g_seekWidgetByName(v,"Button_add_hero"):show()
					table.removebyvalue(self.refitem,v)
				end	
			end
		end
	end

	if self.bosstime and next(self.bosstime) then
		for k,v in ipairs(self.bosstime) do
			if v then
				g_seekWidgetByName(v, 'Text_times'):setString(g_getLeaveTimeH(v.data.cooldown  + g_tab('TAB_Resonance', #g_tabSrc("TAB_Resonance"), 'ColdDown') * 60 - g_server_time))		
				if v.data.cooldown + g_tab('TAB_Resonance', #g_tabSrc("TAB_Resonance"), 'ColdDown') * 60  - g_server_time <=0 then
					g_seekWidgetByName(v, 'Image_times'):hide()
					g_seekWidgetByName(v,"Button_add_hero"):show()
					table.removebyvalue(self.bosstime,v)
				end	
			end
		end
	end	
end

function UIResonance:showOprate(sender)
	local data = {}
	for i,v in pairs(self.resonate) do
		if i <= 35 then
			table.insert(data,v)
		end	
	end
	if sender.data.configid == #data+ 1 then
		g_openDlgWithName('UISureAgainCost', nil, {from = 'UIResonance', u_ClearKey = g_tab('TAB_Resonance', sender.data.configid, 'u_ClearKey'), index = sender.data.configid,_type ==2})
	elseif sender.data.configid > #data + 1 and not table.indexOf(self.addConfigid,sender.data.configid)  then
		g_showTipsById(1477)
	elseif sender.data.heroid > 0 then
		g_openDlgWithName('UIResonanceUnloads', nil, sender.data)
	elseif sender.data.cooldown + (g_tab('TAB_Resonance', sender.data.configid, 'ColdDown') or g_tab('TAB_Resonance', #g_tabSrc("TAB_Resonance"), 'ColdDown')) * 60 - g_now_time() > 0 then
		local u_CdClear = g_tab('TAB_Resonance', sender.data.configid, 'u_CdClear')
		if not u_CdClear then
			u_CdClear = g_tab('TAB_Resonance', #g_tabSrc("TAB_Resonance"), 'u_CdClear')
		end	
		-- dump(u_CdClear)
		-- print(g_getStrById(1478), g_tab('TAB_Item', u_CdClear[1], 'Icon'), u_CdClear[2])
		local desc = string.format(g_getStrById(1478), g_tab('TAB_Item', u_CdClear[1], 'Icon'), u_CdClear[2], sender.data.configid)
		-- local desc = ''
		-- dump(desc)
		g_openDlgWithName("UISureAgain"):setData(desc,function ()
			if g_player.diamond >= u_CdClear[2] then
				local reader = resonate_pb.MSG_RESONATE_CLEAN_CD_REQ()
				reader.configid = sender.data.configid
				NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_CLEAN_CD_REQ,reader)
			else
				if g_is_ios_check then
					return
				end
				g_openDlgWithName("UIGetAway",nil,{u_CdClear[1]})
			end
		end,nil,1)
	else 
		self.baseherolv = {1}
		self.curresonate = table.clone(sender.data)
		if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
			local data = {}
			for i,v in ipairs(self.listAdd) do
				table.insert(data,v)
			end
			for i,v in ipairs(self.tabdata) do
				if v.heroid and v.heroid > 0 then
					table.insert(data,v)
				end
			end
			g_openDlgWithName('UIResonanceSelect', nil, {rootui = self, hero = self.hero, resonate = data,configid = sender.data.configid})
		else	
			g_openDlgWithName('UIResonanceSelect', nil, {rootui = self, hero = self.hero, resonate = self.resonate,configid = sender.data.configid})
		end	
	end
end

function UIResonance:showrule()
	if self.selectPage == 2 then
	 	g_openDlgWithName("UIRule", nil, {108})
	else
		g_openDlgWithName("UIRule", nil, {21})
	end
end

-- 装备共鸣

function UIResonance:drawResonEquip( ... )
	self.equipData = {}
	self.sunData = {}
	local num = 0
	for i,v in ipairs(ResonanceCache.equipInfo) do
		for k,p in ipairs(v.sun) do
			if p.heroid ~= -1 then
				num =num +1
			end	
		end
	end
	self.Text_equip_tips:setString(string.format(g_getStrById(4007),num))

	for i,v in ipairs(g_tabSrc("TAB_ResonanceEquipopen")) do
		if v.OriginPost == 0 then
			table.insert(self.equipData,v)
		end
		if v.OriginPost ~= 0 then
			self.sunData[v.OriginPost] = self.sunData[v.OriginPost] or {}
			self.sunData[v.OriginPost][v.Position] = v
		end	
	end
	self.showLevel = self.equipData[#self.equipData].OpenLv
	if g_player.lv < self.showLevel then
		self.Button_level_up:hide()
	else
		self.Button_level_up:hide()
	end		
	if not self.nodes.ListView_equip.cells then
		self.nodes.ListView_equip:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_equip, -- 列表
		    num = 1, --每行多少列
		    datas = self.equipData, --所有数据
		    item = self.nodes.Panel_equip, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateEquipItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.equipData, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #self.equipData -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	else
		for i,v in ipairs(self.nodes.ListView_equip.cells) do
			if v and v ~= "nil" then
				v.allDatas = self.equipData
				v.data = self.equipData[i]
				self:updateEquipItem(v)
			end
		end
	end
end

function UIResonance:updateEquipItem(item  )
	local data = item.data
	local Panel_hero_effect = g_seekWidgetByName(item,"Panel_hero_effect")
	Panel_hero_effect:stopAllActions()
	Panel_hero_effect:removeAllChildren()
	local Image_level_bg = g_seekWidgetByName(item,"Image_level_bg")
	local Text_level_num = g_seekWidgetByName(item,"Text_level_num")
	local Image_black = g_seekWidgetByName(item,"Image_black")
	local Text_5 = g_seekWidgetByName(item,"Text_5")
	local heroData = ResonanceCache.equipInfo[item.index]
	local Image_camp = g_seekWidgetByName(item,"Image_camp"):hide()
	-- dump(ResonanceCache.equipInfo)
	local Button_move = g_seekWidgetByName(item,"Button_move",handler(self,self.moveHero))
	if g_player.lv >= data.OpenLv then
		Image_black:hide()
		Button_move.data = data
		Button_move.heroData = heroData
		local Button_add_hero = g_seekWidgetByName(item,"Button_add_hero",handler(self,self.addHero))
		Button_add_hero.data = data
		Button_add_hero.heroData = heroData
		for i=1,3 do
			local Image_link_bg = g_seekWidgetByName(item,"Image_link_bg_"..i)
			local Panel_link_hero = g_seekWidgetByName(item,"Panel_link_hero_"..i,handler(self,self.addSunHero))
			Panel_link_hero:removeAllChildren()
			local Image_hero_lock = g_seekWidgetByName(Image_link_bg,"Image_hero_lock")
			local Button_move_sun = g_seekWidgetByName(item,"Button_move_"..i,handler(self,self.moveHero))
			local Button_add = g_seekWidgetByName(Image_link_bg,"Button_add")
			local Image_level_lock = g_seekWidgetByName(Image_link_bg,"Image_level_lock"):hide()
			local Text_level_lock = g_seekWidgetByName(Image_level_lock,"Text_level_lock")
			-- getResonanceEquipXandY
			-- self:addReddot(self.__cname, Image_link_bg, -20, -15, ResonanceCache.getResonanceEquipXandY, 1, {x =item.index,y = i })
			
			Button_move_sun.data = data
			Button_move_sun.heroData = heroData
			Button_move_sun.baseid = heroData.hero.heroid
			Button_move_sun.index = i
			Panel_link_hero.index = i
			Panel_link_hero.data = self.sunData[item.index][i]
			Panel_link_hero.baseid = heroData.hero.heroid
			local sunData = heroData.sun[i]
			Panel_link_hero.sunData = sunData
			Panel_link_hero.heroData = heroData
			if sunData.heroid == -1 then
				Image_link_bg:show()
				Button_move_sun:hide()
				Button_add:hide()
				self:addSingleReddot(Image_link_bg,-6,-13,function ()
					return ResonanceCache.getResonanceEquipXandY({x =item.index,y = i })
				end)
			elseif sunData.heroid == 0 then
				Image_link_bg:show()
				Image_hero_lock:hide()
				Button_move_sun:hide()
				Button_add:show()
			else
				
				Image_link_bg:hide()
				local sunHero = HeroCache.getHeroInfo(sunData.heroid)
				if not sunHero then
					print(sunData.heroid,"sunData.heroid")
				end	
				if sunHero then
					local nitem = G_ItemAll:icon({configid = sunHero.configid, netData = sunHero})
					Panel_link_hero:addChild(nitem)
					Button_move_sun:show()
				end	
			end	
			
			if self.sunData[item.index][i].OpenLv > g_player.lv then
				Image_level_lock:show()
				Image_hero_lock:hide()
				Text_level_lock:setString(string.format( g_getStrById(7),self.sunData[item.index][i].OpenLv))
			end
		end
		if heroData.hero.heroid ~= 0 then
			Image_level_bg:show()
			Text_level_num:show()
			Button_add_hero:hide()
			Image_camp:show()
			Button_move:show()
			local HeroTypes = {
				"common_28.png",
				"common_29.png",
				"common_30.png",
				"common_31.png",
			}
			Button_move.heroData = heroData
			local hero = HeroCache.getHeroInfo(heroData.hero.heroid)
			if hero then
				local HeroType = g_tab("TAB_Hero",hero.configid,"HeroType")
				Image_camp:loadTexture(HeroTypes[HeroType],1)
				Text_level_num:setString("Lv"..hero.lv)
				-- dump(hero)
				local modelid = LocalData.getHeroBaseInfo(hero.configid,hero.star).RoleShapesID
				if hero.skinid > 0 then
					modelid = modelid..g_tab('TAB_Skin', hero.skinid, 's_ModelId')
				end	
				-- print(modelid)
				local effect = GameEffect.createEffect(self,0, modelid, nil, nil, false, true)
	            effect:setScale(0.3)
	            effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
	            effect:setAnimation(0,"holdon",true)
	            effect:addTo(Panel_hero_effect)
	            Panel_hero_effect.heroData = heroData
	            Panel_hero_effect.data = data
	            UIBase:addTouchEventListenerWithType(Panel_hero_effect,handler(self,self.addHero))
	        end    


		else
			Image_level_bg:hide()
			Text_level_num:hide()
			Button_add_hero:show()
			Button_move:hide()
		end	
	else
		Text_5:setString(string.format(g_getStrById(7),data.OpenLv))
		Text_level_num:hide()
		Image_level_bg:hide()
		Button_move:hide()
		for i=1,3 do
			local Image_link_bg = g_seekWidgetByName(item,"Image_link_bg_"..i)
			local Panel_link_hero = g_seekWidgetByName(item,"Panel_link_hero_"..i)
			local Image_hero_lock = g_seekWidgetByName(Image_link_bg,"Image_hero_lock")
			local Button_move_sun = g_seekWidgetByName(item,"Button_move_"..i)
			local Button_add = g_seekWidgetByName(Image_link_bg,"Button_add"):hide()
		end	
	end	
	
end

function UIResonance:openHeroInfo( sender )
	g_openDlgWithName("UIResonanceShow",DlgManager._ui,{data = sender.data,heroData = sender.heroData,_type = 1})
end

function UIResonance:moveHero( sender )
	if not sender.baseid then
		g_openDlgWithName("UISureAgain"):setData( g_getStrById(4159) , function( ... )
	        local reader = resonate_pb.MSG_RESONATE_EXTENDSDOWN_REQ()
			local cost = reader.hero:add() 
			if not sender.baseid then
				cost.baseid = sender.heroData.hero.heroid
				cost.index = sender.data.Position
			else	
				-- cost.baseid = sender.heroData.hero.heroid
				dump(sender.heroData.sun[sender.index].heroid)
				cost.heroid = sender.heroData.sun[sender.index].heroid
				-- cost.index = sender.index
			end	
			
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_EXTENDSDOWN_REQ, reader)
	    end,nil)
	else
		local reader = resonate_pb.MSG_RESONATE_EXTENDSDOWN_REQ()
		local cost = reader.hero:add() 
		if not sender.baseid then
			cost.baseid = sender.heroData.hero.heroid
			cost.index = sender.data.Position
		else	
			-- cost.baseid = sender.heroData.hero.heroid
			dump(sender.heroData.sun[sender.index].heroid)
			cost.heroid = sender.heroData.sun[sender.index].heroid
			-- cost.index = sender.index
		end	
			
		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_EXTENDSDOWN_REQ, reader)    
	end	
	
end
function UIResonance:addHero( sender )
	if sender.heroData.hero.heroid == 0 then
		g_openDlgWithName("UIResonanceHeroSelect",nil,{data = sender.data,_type = 1})
	else	
		g_openDlgWithName("UIResonanceShow",DlgManager._ui,{data = sender.data,heroData = sender.heroData,_type = 1})
	end	
end
function UIResonance:addSunHero( sender )
	if sender.data.OpenLv > g_player.lv then
		-- return g_openTips(string.format(g_getStrById(7),sender.data.OpenLv))
	end
	if sender.sunData.heroid == -1 then

		
		local func = function (  )
			if ItemCache.getItemCount(sender.data.u_OpenNeed[1]) < sender.data.u_OpenNeed[2] then
				return g_showItemNotEnough(sender.data.u_OpenNeed[1])
			end
			local reader = resonate_pb.MSG_RESONATE_OPENBOX_REQ()
			reader.position = sender.data.OriginPost
			reader.index = sender.data.Position
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_OPENBOX_REQ,reader)
		end
		if #sender.data.u_OpenNeed ~= 0 then
			g_openDlgWithName('UISureAgainCost', nil, {from = 'UIResonance', u_ClearKey = sender.data.u_OpenNeed, index = sender.data.Position,func = func,_type ==2 ,OpenLv = sender.data.OpenLv })
		else
			func()
		end		
		dump(sender.data)	
		
	elseif sender.sunData.heroid == 0 then
		if sender.baseid == 0 then
			g_showTipsById(4160)
		else
			
			g_openDlgWithName("UIResonanceHeroSelect",nil,{data = sender.data,baseid = sender.baseid,_type = 2})
			-- g_openDlgWithName("UISureAgain"):setData( g_getStrById(77778) , function( ... )
		 --        local reader = resonate_pb.MSG_RESONATE_EXTENDSDOWN_REQ()
			-- 	local cost = reader.hero:add() 

			-- 	if sender.data.OriginPost == 0 then
			-- 		cost.baseid = sender.heroData.hero.heroid
			-- 	else	
			-- 		cost.baseid = sender.heroData.hero.heroid
			-- 		cost.heroid = sender.heroData.sun[index].heroid
			-- 	end	
			-- 	cost.index = sender.data.Position
			-- NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_EXTENDSDOWN_REQ, reader)
    	-- end,nil)
		end	
	else
		-- g_openDlgWithName("UIResonanceHeroSelect",nil,{data = sender.data,baseid = sender.baseid})
		g_openDlgWithName("UIResonanceShow",DlgManager._ui,{data = sender.data,heroData = sender.heroData,index = sender.index,_type = 2})
	end	
end

function UIResonance:openLevel(  )
	local lock = {}
	local index = 0
	for i,v in ipairs(ResonanceCache.equipInfo) do
		for k,p in ipairs(v.sun) do
			if p.heroid == -1 then
				local data = {}
				data.x = i
				data.y = k
				data.value = p
				table.insert(lock,data)
			else
				index = index + 1	
			end	
		end
	end

	table.sort(lock,function ( a,b )
		if a.y ~= b.y then	
			return a.y <b.y
		end	
		if a.x ~= b.x then
			return a.x <b.x
		end
		
	end)
	if not next(lock) then
		return
	end	
	-- dump(lock)
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_ResonanceEquipopen")) do
		if lock[1].x == v.OriginPost and lock[1].y == v.Position then
			data = v
			break
		end	
	end
	local func = function (  )
		if g_player.lv < data.OpenLv then
			return g_openTips(string.format(g_getStrById(7),data.OpenLv))
		end	
		if ItemCache.getItemCount(data.u_OpenNeed[1]) < data.u_OpenNeed[2] then
			return g_showItemNotEnough(data.u_OpenNeed[1])
		end
		dump(data)	
		local reader = resonate_pb.MSG_RESONATE_OPENBOX_REQ()
		reader.position = lock[1].x
		reader.index = lock[1].y
		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_OPENBOX_REQ,reader)
	end
	g_openDlgWithName('UISureAgainCost', nil, {from = 'UIResonance', u_ClearKey = data.u_OpenNeed, index = index,func = func,_type = 2 })
	-- g_openDlgWithName("UISureAgain"):setData( g_getStrById(77778) , function( ... )
			
	-- 		-- for i,v in ipairs(g_tabSrc("TAB_ResonanceEquipopen")) do
	-- 		-- 	if lock[1].x == v.OriginPost and lock[1].y == v.Position then
	-- 		-- 		data = v
	-- 		-- 		break
	-- 		-- 	end	
	-- 		-- end
			
	-- end,nil)

end

return UIResonance 