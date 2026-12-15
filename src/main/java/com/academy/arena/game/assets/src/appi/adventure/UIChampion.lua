local UIChampion = class("UIChampion",UIBase)

function UIChampion:onInit()
	self.csbPath = "res/ccs/UIChampion.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))

	if g_main_home then
		g_main_home:hide()
	end
	self.playSpeedScale = {1,1.4,1.8}
	self.playSpeed = 1
	self.ListView_road = g_seekWidgetByName(self._root,"ListView_road")

	self.Panel_pos = g_seekWidgetByName(self._root,"Panel_pos")

	self.Text_title_name = g_seekWidgetByName(self._root,"Text_title_name")
	self.Text_time 		 = g_seekWidgetByName(self._root,"Text_time")
	self.Panel_epicycles = g_seekWidgetByName(self._root,"Panel_epicycles")
	self.Image_wargold   = g_seekWidgetByName(self.Panel_epicycles,"Image_wargold")
	self.Text_wargold    = g_seekWidgetByName(self.Panel_epicycles,"Text_wargold")
	self.Image_coin      = g_seekWidgetByName(self.Panel_epicycles,"Image_coin")
	self.Text_coin       = g_seekWidgetByName(self.Panel_epicycles,"Text_coin")

	self.Button_revive  = g_seekWidgetByName(self._root,"Button_revive",handler(self,self.openRevive))
	self.Button_hero    = g_seekWidgetByName(self._root, "Button_hero",handler(self,self.openMyHeros))
	self.Button_equip   = g_seekWidgetByName(self._root, "Button_equip",handler(self,self.openEquipBag))
	self.Button_shop    = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))

	self.Panel_over2 = g_seekWidgetByName(self._root,"Panel_over2")
	self.Panel_over = g_seekWidgetByName(self._root,"Panel_over",handler(self,self.getBossReward))
	self.Panel_over.Image_lattice = g_seekWidgetByName(self.Panel_over,"Image_lattice")
	self.Panel_over.Image_28 = g_seekWidgetByName(self.Panel_over,"Image_28")

	self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.openHelp))
	self.Panel_ground_effect = g_seekWidgetByName(self._root,"Panel_ground_effect")

	self.Panel_ground_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,70, nil, nil, false, false)
    effect:setPosition(cc.p(self.Panel_ground_effect:getContentSize().width / 2,self.Panel_ground_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation",true)
    effect:addTo(self.Panel_ground_effect)

	g_seekWidgetByName(self._root,"Text_revive")
	g_seekWidgetByName(self._root,"Text_hero")
	g_seekWidgetByName(self._root,"Text_equip")
	g_seekWidgetByName(self._root,"Text_shop")
	g_seekWidgetByName(self._root,"Text_epicycles")

		-- self:initMap()
		-- self:drawMap()
	
	NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_OPEN_REQ)
	
	GameUserDefault.setString('planewar_reddot', 'false')
	self:showReddot()
end


function UIChampion:openShop( ... )
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,1})
	if g_main_home then
		g_main_home:show()
	end
end

function UIChampion:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{19})
end

function UIChampion:getBossReward(sender)
	if not sender.canReward then
		print("呵呵")
		return
	end
	if PlanewarCache.bosreward ~= 0 then
		if PlanewarCache.layer <= 2 then
		-- print("==",PlanewarCache.layer)
			if g_player.tower_process >= 300 and PlanewarCache.layer == 2 then
				g_openDlgWithName("UIChampionDifficulty")
			else
				local reader = planewar_pb.MSG_PLANEWAR_NEXTLAYER_REQ()
				reader.layer = PlanewarCache.layer + 1
				NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_NEXTLAYER_REQ,reader)
			end
		else
		end
	else
		local reader = planewar_pb.MSG_PLANEWAR_GETREWARD_REQ()
		reader.layer = PlanewarCache.layer
		NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_GETREWARD_REQ,reader)
	end
end

function UIChampion:openEquipBag()
	g_openDlgWithName("UIChampionBag")
end

function UIChampion:openMyHeros()
	g_openDlgWithName("UIChampionSpriteBag")
end

function UIChampion:openRevive()
	g_openDlgWithName("UIChampionRevive")
end

function UIChampion:initMap()
	self.panels = {}
	for i=1,19 do
		self.panels[i] = self.Panel_pos:clone()
		self.panels[i].Image_lattice = g_seekWidgetByName(self.panels[i],"Image_lattice")
		self.panels[i].Panel_effect = g_seekWidgetByName(self.panels[i],"Panel_effect")
		self.panels[i].Panel_hero = g_seekWidgetByName(self.panels[i],"Panel_hero")
		self.panels[i].Image_type = g_seekWidgetByName(self.panels[i],"Image_type")
		self.panels[i].Image_type.intPosY = self.panels[i].Image_type:getPositionY()
		self.panels[i].Panel_respond = g_seekWidgetByName(self.panels[i],"Panel_respond",handler(self,self.touchPanel))		
		-- self.panels[i].Panel_respond:setRotation(46)
		self.panels[i].position = i
		self.panels[i].Panel_power = g_seekWidgetByName(self.panels[i],"Panel_power")
		self.panels[i].Text_power = g_seekWidgetByName(self.panels[i],"Text_power")
		self.panels[i].Text_fun_item_name = g_seekWidgetByName(self.panels[i],"Text_fun_item_name")
		self.panels[i].Panel_respond.position = i
		self.panels[i]:setPosition(0,0)
		local Panel_lattice35 = g_seekWidgetByName(self._root,"Panel_lattice"..i)
		Panel_lattice35:removeAllChildren()
		Panel_lattice35:addChild(self.panels[i])
	end	

	for i,v in ipairs(self.panels) do
		self:createMapByInfo(v.position)
	end

	if PlanewarCache.layer == 1 and self.myPos == 1 then
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
	end
end

function UIChampion:getFloorName(  )
	for i,v in ipairs(g_tabSrc("TAB_ConquerMap")) do
		if v.Layer == PlanewarCache.layer then
			return v.s_Show
		end
	end
	return nil
end

function UIChampion:drawMap()
	-- self.Text_title_name:setString(string.format(g_getStrById(360),PlanewarCache.layer))
	self.Text_title_name:setString(self:getFloorName() or string.format(g_getStrById(360),PlanewarCache.layer))
	local str = g_getTimeLoadString(PlanewarCache.resettime + g_server_time)
	print("--------",str)
	-- print("--------",PlanewarCache.resettime)
	self.Text_time:setString(str)

	print("=====================",PlanewarCache.item_1,PlanewarCache.item_2)
	g_loadTextureByCode(self.Image_wargold,"res/icon/Item/item_"..g_tab("TAB_Item",8001,"Icon")..".png",self)
	self.Text_wargold:setString(PlanewarCache.item_1)
	g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",8010,"Icon")..".png",self)
	self.Text_coin:setString(PlanewarCache.item_2)
end

function UIChampion:getMapInfo(position)
	return PlanewarCache.mapData[position]
end

function UIChampion:touchPanel(sender)
	local position = sender.position
	local info = self:getMapInfo(position)
self.g_type = info.gtype
	if info.status == 0 or info.status == 1 or info.status == 2 then
		return
	end
	print('------------',sender.position)
	if info.status == 3 then
		if info.gtype == 0 then --空
		elseif info.gtype == 1 then --对手
			-- if FightCache.battleData[GameConst.FIGHT_TYPE_3002] then
			-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3002) then
			-- 		return
			-- 	end
			-- 	g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_3002,line_type = 8})
			-- 	return
			-- end	
			self.fightPosition = position
			g_openDlgWithName("UIChampionFight",nil,{position})
		elseif info.gtype == 2 then  --雇佣
			g_openDlgWithName("UIChampionHelp",nil,{info})
		elseif info.gtype == 3 then --水池
			
			g_openDlgWithName("UIChampionRecover",nil,{position})
		elseif info.gtype == 4 then --复活
			
			g_openDlgWithName("UIChampionRecover",nil,{position})
		elseif info.gtype == 5 then --遗物
			
			g_openDlgWithName("UIChampionSelect",nil,{position})
		elseif info.gtype == 6 then --商店
			g_openDlgWithName("UIChampionShop",nil,{position})
		elseif info.gtype == 7 then --矿洞
			dump(info)
			self.fightPosition = position
			g_openDlgWithName("UIChampionFight",nil,{position})
		end

	elseif info.status == 4 then
		if info.gtype == 0 then --空
		elseif info.gtype == 1 then --对手
			g_openDlgWithName("UIChampionFight",nil,{position})
		elseif info.gtype == 2 then  --雇佣
			g_openDlgWithName("UIChampionHelp",nil,{info})
		elseif info.gtype == 3 then --水池
			
			g_openDlgWithName("UIChampionRecover",nil,{position})
		elseif info.gtype == 4 then --复活
			
			g_openDlgWithName("UIChampionRecover",nil,{position})
		elseif info.gtype == 5 then --遗物
			
			g_openDlgWithName("UIChampionSelect",nil,{position})
		elseif info.gtype == 6 then --商店
			g_openDlgWithName("UIChampionShop",nil,{position})
		elseif info.gtype == 7 then --矿洞
			g_openDlgWithName("UIChampionFight",nil,{position})
		end
	end
	
end

function UIChampion:animation(event)
	local effect = GameEffect.createEffect(self,4,74, nil,function ( ... )
		event()
	end, false, false)
	    effect:setPosition(cc.p(panel.Panel_effect:getContentSize().width / 2, 0))
	    effect:setAnimation(0,"animation",false)
	    effect:addTo(panel.Panel_effect)
end

function UIChampion:createMapByInfo(position,needRush)
	local panel = self.panels[position]
	panel:show()
	self.Panel_over.canReward = false
	local info = self:getMapInfo(position)
	if not info then
	 	return
	end
	-- if info.g_gtype == 5 then
	-- end
	-- print("-------",info.gs_show,position,info.gtype)
	-- dump(info)
	local path = "icon/UIChampion/champion_%s_%s.png"
	local Iconpath = "res/icon/UIChampion/ui_champion_%s.png"
	local DarkIconpath = "res/icon/UIChampion/ui_champion_dark_%s.png"
	panel.Panel_hero:removeAllChildren()
	if info.status == 0 then --黑色
		panel.Image_type:hide()
		panel.Image_lattice:show()
		panel.Panel_power:hide()
		panel.Text_fun_item_name:hide()
		g_loadTextureByCode(panel.Image_lattice,string.format(path,1,2),self)

		-- local effect = g_playUIeffect(1220)
		-- effect:getAnimation():playWithIndex(0,-1,1)
		-- effect:setPosition(panel.Panel_hero:getContentSize().width/2,panel.Panel_hero:getContentSize().height/2)
		-- panel.Panel_hero:addChild(effect)
	elseif info.status == 1 then --损坏
		panel:hide()
		if needRush then
			local effect = GameEffect.createEffect(self,4,74, nil, nil, false, false)
		    effect:setPosition(cc.p(panel.Panel_effect:getContentSize().width / 2, 0))
		    effect:setAnimation(0,"animation",false)
		    effect:addTo(g_seekWidgetByName(self._root,"Panel_lattice"..position))
		end
	elseif info.status == 2 then --占领
		self.myPos = position
		panel.Panel_power:hide()
		panel.Text_fun_item_name:hide()
		panel.Panel_effect:removeAllChildren()
		panel.Panel_respond:removeAllChildren()

		if info.location == 19 then
			self.Panel_over.Image_28:hide()  --传送门
			self.Panel_over.canReward = true
			self.Panel_over2:removeAllChildren()
				self.Panel_over.Image_lattice:hide()
				self.Panel_over2:show()
				-- print("======-----====----=-=-=-=传送门",PlanewarCache.bosreward)
			if PlanewarCache.bosreward ~= 0 then
				-- print("======-----====----=-=-=-=传送门")
				-- print("======-----====----=-=-=-=传送门")
				-- print("======-----====----=-=-=-=传送门")
				if PlanewarCache.layer <= 2 then
					self.Panel_over:show()
					local effect = GameEffect.createEffect(self,4,71, nil, nil, false, false)
				    effect:setPosition(cc.p(self.Panel_over2:getContentSize().width / 2, 0))
				    effect:setAnimation(0,"animation",true)
				    effect:addTo(self.Panel_over2)
				else
					self.Panel_over2:hide()
				end
			else
				-- self.Panel_over.Image_lattice:hide() --宝箱
				self.Panel_over.Image_28:hide()
				local effect = GameEffect.createEffect(self,4,69, nil, nil, false, false)
			    effect:setPosition(cc.p(self.Panel_over2:getContentSize().width / 2, 0))
			    effect:setAnimation(0,"animation",true)
			    effect:addTo(self.Panel_over2)
			end
		else
			self.Panel_over2:removeAllChildren()
			self.Panel_over2:hide()
			self.Panel_over.Image_lattice:show()
			self.Panel_over.Image_28:hide()
			self.Panel_over:show()
		end
		
		local effect = GameEffect.createEffect(self,0,g_Modelid(g_player.modelid), nil, nil, false, true)
	    effect:setScale(0.3)
	    effect:setPosition(cc.p(panel.Panel_hero:getContentSize().width / 2, 0))
	    effect:setAnimation(0,"holdon",true)
	    effect:addTo(panel.Panel_hero)
		panel.Image_type:hide()
		g_loadTextureByCode(panel.Image_lattice,string.format(path,2,1),self)

		self.ListView_road:jumpToPercentVertical((1 - info.location / 19) *100)
	elseif info.status == 3 then -- 可选
		panel.Image_type:show()
		-- if info.gtype == 1 or info.gtype == 7 then
		-- 	panel.Panel_power:show()
		-- 	panel.Text_fun_item_name:hide()
		-- else
		-- 	panel.Panel_power:hide()
		-- 	panel.Text_fun_item_name:show()
		-- end
		g_loadTextureByCode(panel.Image_lattice,string.format(path,3,1),self)
		if info.gtype == 0 then -- 空
			-- panel.Image_lattice:loadTexture(string.format(path,2,1))
			g_loadTextureByCode(panel.Image_lattice,string.format(path,2,1),self)
		elseif info.gtype == 1 then --对手
			panel.Panel_power:show()
			panel.Text_fun_item_name:hide()
			-- local effect = g_playUIeffect(1210)
			-- effect:setPosition(panel.Panel_hero:getContentSize().width/2,30)
			-- panel.Panel_hero:addChild(effect)
			panel.Text_power:setString(info.rival.power)
			panel.Image_type:show()
			local iconIndex = g_tab("TAB_ConquerRegister",info.configid,"Icon")
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,iconIndex),self)
		elseif info.gtype == 2 then -- 雇佣
			panel.Panel_power:hide()
			panel.Text_fun_item_name:show()
			panel.Image_type:show()
			panel.Text_fun_item_name:setString(g_getStrById(1120))
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,3),self)
		elseif info.gtype == 3 then -- 水池
			panel.Panel_power:hide()
			panel.Text_fun_item_name:show()
			panel.Image_type:show()
			panel.Text_fun_item_name:setString(g_getStrById(1121))
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,7),self)

			panel.Panel_respond:removeAllChildren()
			local effect = GameEffect.createEffect(self,4,75, nil, nil, false, false)
		    effect:setPosition(cc.p(panel.Panel_respond:getContentSize().width / 2,panel.Panel_respond:getContentSize().height/2))
		    effect:setAnimation(0,"animation",true)
		    effect:addTo(panel.Panel_respond)
		elseif info.gtype == 4 then -- 复活
			panel.Panel_power:hide()
			panel.Text_fun_item_name:show()
			panel.Image_type:show()
			panel.Text_fun_item_name:setString(g_getStrById(1122))
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,5),self)
			panel.Image_type:ignoreContentAdaptWithSize(true)

			panel.Panel_respond:removeAllChildren()
			local effect = GameEffect.createEffect(self,4,76, nil, nil, false, false)
		    effect:setPosition(cc.p(panel.Panel_respond:getContentSize().width / 2,panel.Panel_respond:getContentSize().height/2))
		    effect:setAnimation(0,"animation",true)
		    effect:addTo(panel.Panel_respond)
		elseif info.gtype == 5 then -- 遗物
			if needRush then
				self:delayFunc(function ( ... )
					panel.Panel_power:hide()
					panel.Text_fun_item_name:show()
					panel.Image_type:hide()
					local effctId
					local strId
					local SkillIcon = g_tab("TAB_ConquerRegister",info.configid,"Icon")
					if SkillIcon == 1 then
						effctId = 73
						strId = 1579
					else
						effctId = 77
						strId = 1580
					end
					panel.Text_fun_item_name:setString(g_getStrById(strId))
					-- -- print(info.configid)
					-- g_loadTextureByCode(panel.Image_type,string.format(Iconpath,1))
					panel.Panel_respond:removeAllChildren()
					local effect = GameEffect.createEffect(self,4,effctId, nil, nil, false, false)
				    effect:setPosition(cc.p(panel.Panel_respond:getContentSize().width / 2,0))
				    effect:setAnimation(0,"animation",true)
				    effect:addTo(panel.Panel_respond)
				end,0.8)
			else
				panel.Panel_power:hide()
				panel.Text_fun_item_name:show()
				panel.Image_type:hide()
				local effctId
				local strId
				local SkillIcon = g_tab("TAB_ConquerRegister",info.configid,"Icon")
				if SkillIcon == 1 then
					effctId = 73
					strId = 1579
				else
					effctId = 77
					strId = 1580
				end
				panel.Text_fun_item_name:setString(g_getStrById(strId))
				-- -- print(info.configid)
				-- g_loadTextureByCode(panel.Image_type,string.format(Iconpath,1))
				panel.Panel_respond:removeAllChildren()
				local effect = GameEffect.createEffect(self,4,effctId, nil, nil, false, false)
			    effect:setPosition(cc.p(panel.Panel_respond:getContentSize().width / 2,0))
			    effect:setAnimation(0,"animation",true)
			    effect:addTo(panel.Panel_respond)
			end
		elseif info.gtype == 6 then --商店
			panel.Panel_power:hide()
			panel.Text_fun_item_name:show()
			panel.Image_type:show()
			panel.Text_fun_item_name:setString(g_getStrById(1124))
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,6),self)
		elseif info.gtype == 7 then -- 矿洞
			panel.Panel_power:show()
			panel.Text_fun_item_name:hide()
			local bosspower = g_tab("TAB_Monster",g_tab("TAB_ConquerCaveMonster",info.monsterlv,"u_Monster")[1][1]).MonsterFightValue
			panel.Text_power:setString(bosspower)
			panel.Image_type:show()
			local iconIndex = g_tab("TAB_ConquerRegister",info.configid,"Icon")
			g_loadTextureByCode(panel.Image_type,string.format(Iconpath,iconIndex))
		end
		panel.Panel_effect:removeAllChildren()
		local effect = GameEffect.createEffect(self,4,72, nil, nil, false, false)
	    effect:setPosition(cc.p(panel.Panel_effect:getContentSize().width / 2,panel.Panel_effect:getContentSize().height+25))
	    effect:setAnimation(0,"animation",true)
	    effect:addTo(panel.Panel_effect)
	elseif info.status == 4 then -- 显示
		panel.Panel_power:hide()
		panel.Text_fun_item_name:hide()
		panel.Image_type:hide()
		panel.Image_lattice:show()
		g_loadTextureByCode(panel.Image_lattice,string.format(path,3,2),self)
		panel.Image_type:stopAllActions()
		if info.gtype == 0 then -- 空
			-- panel.Image_lattice:loadTexture(string.format(path,1,2))
			g_loadTextureByCode(panel.Image_lattice,string.format(path,1,2),self)
		elseif info.gtype == 1 then --对手
			-- local effect = g_playUIeffect(1210)
			-- effect:setPosition(panel.Panel_hero:getContentSize().width/2,30)
			-- panel.Panel_hero:addChild(effect)
			panel.Image_type:show()
			local iconIndex = g_tab("TAB_ConquerRegister",info.configid,"Icon")
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,iconIndex),self)
		elseif info.gtype == 2 then -- 雇佣
			panel.Image_type:show()
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,3),self)
		elseif info.gtype == 3 then -- 水池
			panel.Image_type:show()
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,7),self)
		elseif info.gtype == 4 then -- 复活
			panel.Image_type:show()
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,5),self)
			panel.Image_type:ignoreContentAdaptWithSize(true)
		elseif info.gtype == 5 then -- 遗物
			panel.Image_type:show()
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,1),self)
		elseif info.gtype == 6 then --商店
			panel.Image_type:show()
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,6),self)
		elseif info.gtype == 7 then -- 矿洞
			panel.Image_type:show()
			local iconIndex = g_tab("TAB_ConquerRegister",info.configid,"Icon")
			g_loadTextureByCode(panel.Image_type,string.format(DarkIconpath,iconIndex),self)
		end
	end
end

function UIChampion:selectAction( position )
	-- local endPos = cc.p(self.Panel_offline_effect:getPositionX(),self.Panel_offline_effect:getPositionY())
	-- for i,Panel_item in ipairs(Panel_items) do
 --    	local movex = math.random(-50,50)
 --    	local movey = math.random(-50,50)
 --    	local move = cc.MoveBy:create(0.2,cc.p(movex,movey))
 --    	local delay = cc.DelayTime:create(0)
 --    	local px1 = movex*2
 --    	local py1 = movey*2
 --    	local besizer = cc.BezierTo:create(1,{cc.p(pos.x + px1,pos.y + py1),cc.p(pos.x + px1 / 2,pos.y + py1/2),endPos})
 --    	local scale = cc.ScaleTo:create(1,0.1)
 --    	local spa = cc.Spawn:create(besizer,scale)
 --    	local seq = nil
 --    	if i == #Panel_items then
 --    		local cal = cc.CallFunc:create(function ()
 --    			for k,v in ipairs(Panel_items) do
	-- 				v:removeFromParent()
 --    			end
 --    		end)
 --    		seq = cc.Sequence:create(move,delay,spa,cal)
 --    	else
 --    		seq = cc.Sequence:create(move,delay,spa)
 --    	end
	-- 	Panel_item:runAction(seq)
 --    end
end

function UIChampion:lizhi( pos ,func)
	if GAME_NAME == "xiyou" then
		func()
		return
	end
	local lisi = g_createLizi("res/slizhi/lianmeng_lizhi_1.plist")
	lisi:addTo(self._root)
	lisi:setGlobalZOrder(1000)
	local x = self.Button_equip:getPositionX()
	local y = self.Button_equip:getPositionY()
	local nowPos = pos
	lisi:setPosition(nowPos)
	
	local move = cc.MoveTo:create(0.4, cc.p(x,y))
	local seq = cc.Sequence:create(move,cc.CallFunc:create(function ( ... )
		lisi:removeFromParent()
		func()
	end))
	lisi:runAction(seq)
end

function UIChampion:onExit( ... )
	if g_main_home then
		g_main_home:show()
	end
end

function UIChampion:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLANEWAR_OPEN_RESP then --1
		if reader.returncode == 0 then
			PlanewarCache.initGridData(reader)
			self:initMap()
			self:drawMap()
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_UPDATE_GRID_RESP then
		if reader.returncode == 0 then
			-- print("==========update======")
			PlanewarCache.updateGridData(reader)
			for i,v in ipairs(reader.grid) do
				self:createMapByInfo(v.location,true)
			end
			self:drawMap()
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_GETREWARD_RESP then
		if reader.returncode == 0 then
			PlanewarCache.bosreward = 1
			-- print("======== PlanewarCache.layer",PlanewarCache.layer)
			if PlanewarCache.layer >= 3 then
				g_openDlgWithName("UIChampionOver")
			end

			-- g_openDlgWithName("UIReward", nil, reader.award)
			g_award(reader)
			self:createMapByInfo(19)

			self:drawMap()
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_NEXTLAYER_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_OPEN_REQ)
			-- self.ListView_road:jumpToBottom()
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_SELETE_RESP then
		if reader.returncode == 0 then
			-- printLog(reader.data)
			if #reader.data.round > 0 then
				local isJump = false
				if GameUserDefault.getString(g_player.id.."ChampionFight") ~= "" and GameUserDefault.getString(g_player.id.."ChampionFight") == "1" then
					isJump = true
				end
				local battleData = UILine:getBattleData(reader)
				if not isJump then
					self:delayFunc(function ( ... )
						FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_3002, battleData.def.name, g_player.name, battleData.def.name, reader.award,{position = self.fightPosition})
						FightCache.setBattleData(battleData,1,1)
						print("_+_+_+___+_++++++++++___________++++++++++++_________",self.g_type)
						g_openDlgWithNameMore("UILine",DlgManager._ui,{g_type = self.g_type,line_type = 8,_type = GameConst.FIGHT_TYPE_3002,rightname = string.format(g_getStrById(1581),PlanewarCache.layer),auto = 1,battleData = battleData,position = self.fightPosition})
						if g_main_home then
							g_main_home:show()
						end
					end,0.8)
				else
					local openclass = ''
					local args = {
						fight_type = GameConst.FIGHT_TYPE_3002,
						battleData = battleData,
						award = reader.award,
						fight_des = battleData.def.name,
						leftName = g_player.name,
						rightName = battleData.def.name,
						fightdata = battleData,
						position = self.fightPosition,
						planewar_g_type = self.g_type
					}
					if reader.data.returncode == 1 then
						openclass = 'UIWin'
					else
						openclass = 'UILose'
					end
					g_openDlgWithName(openclass,nil,args)
				end
			end
			PlanewarCache.item_1 = reader.item_1
			PlanewarCache.item_2 = reader.item_2
			if g_manager:find('UIChampion') then
				g_manager:find('UIChampion'):drawMap()
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_CHANGE_APPEARANCE_RESP then
		if reader.returncode == 0 then
			self:initMap()
		end
	elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP then
 		PlayerCache.initLineup(reader)
	end
end

return UIChampion