local UIAdventureRebirth = class("UIAdventureRebirth",UIBase)

function UIAdventureRebirth:onInit( ... )
	self.csbPath = 'res/ccs/UIAdventureRebirth.csb'
	self:createNode()
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.times = g_tab("TAB_GlobleValue",10360,"Value")
	self.reTime = g_tab("TAB_GlobleValue",10361,"Value")
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.panels = {}
	self.upStr = g_getStrById(4041)
	for i=1,9 do
		local bossItem = g_seekWidgetByName(self.nodes.Panel_hero_list,"Panel_grid_"..i,handler(self,self.openBossInfo))
		bossItem.Panel_hero_effect = g_seekWidgetByName(bossItem,"Panel_hero_effect")
		bossItem.Text_hero_name = g_seekWidgetByName(bossItem,"Text_hero_name"):hide()
		bossItem.Text_hero_level = g_seekWidgetByName(bossItem,"Text_hero_level"):hide()
	
		bossItem.Text_no_hero = g_seekWidgetByName(bossItem,"Text_no_hero"):hide()
		bossItem.LoadingBar_blood = g_seekWidgetByName(bossItem,"LoadingBar_blood")
		bossItem.Text_blood = g_seekWidgetByName(bossItem,"Text_blood")
		bossItem.Text_my_num = g_seekWidgetByName(bossItem,"Text_my_num"):hide()
		bossItem.Image_name_bg = g_seekWidgetByName(bossItem,"Image_name_bg"):hide()
		bossItem.Image_blood = g_seekWidgetByName(bossItem,"Image_blood"):hide()
		bossItem.Panel_floor_effect = g_seekWidgetByName(bossItem,"Panel_floor_effect")
		bossItem.Panel_top_effect = g_seekWidgetByName(bossItem,"Panel_top_effect")
		bossItem.index = i
		table.insert(self.panels,bossItem)
	end
	self.nodes.Text_all_num:setString("/"..self.times)
	self.isFrits = true
	NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
	-- self:drawUI()		
end

function UIAdventureRebirth:onMessage( msgid,reader )
	if msgid == msg_pb.MSGID_REBORNBOSS_INFO_RESP and reader.returncode == 0 then
		-- print("-----------------")
		printLog(reader)
		-- print(RebirthCache.recovery_time)
		-- printLog(reader.recovery_time)
		RebirthCache.recovery_time = reader.recovery_time
		-- print(RebirthCache.recovery_time  - g_server_time)
		-- print(RebirthCache.recovery_time)
		-- print(debug.traceback())
		RebirthCache.bossInfo = RebirthCache.sortTable(RebirthCache.bossInfo)
		self:drawUI()
	-- elseif msgid == msg_pb.MSGID_REBORNBOSS_CHALLENGE_RESP and returncode == 0 then
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
	end	
end



function UIAdventureRebirth:drawUI(  )
	-- self.ListView_hero:removeAllChildren()
	self.Panel_hero_list = self.nodes.Panel_hero_list
	if self.isFrits then
		local animation = GameEffect.createEffect(self,4,258,nil,nil,true)
		animation:addTo(self.nodes.Panel_move_effect)
		animation:setPosition(self.nodes.Panel_move_effect:getContentSize().width/2,self.nodes.Panel_move_effect:getContentSize().height/2)
		animation:setAnimation(0,"animation",false)
	end
	-- dump(RebirthCache.bossInfo)
	-- table.sort(RebirthCache.bossInfo,function ( a,b )
	-- 	return a.boss_id > b.boss_id
	-- end)
	-- self:sortTable()
	-- table.sort( RebirthCache.bossInfo,function(a,b)
	-- 	return self:sortTable(a,b,{"boss_id"})
	-- end)
	-- self.ListView_hero:pushBackCustomItem(self.Panel_hero_list)
	if not self.updateItem then
		self.updateTime = {}
	end	
	local index = 0
	for i,v in ipairs(RebirthCache.bossInfo) do
		print(i)
		index = index + 1
		local boss = g_tab("TAB_RebornBoss",v.boss_id)
		
		local bossItem = self.panels[index]
		local isDraw = false
		if self.updateItem   then
			if boss == self.updateItem.boss then
				isDraw = true
			end
		else
			if bossItem then
				isDraw = true
			end	
		end	
		if isDraw then
			local Panel_hero_effect = bossItem.Panel_hero_effect
			local Text_hero_name = bossItem.Text_hero_name
			local Text_hero_level = bossItem.Text_hero_level
		
			local Text_no_hero = bossItem.Text_no_hero:hide()
			local LoadingBar_blood = bossItem.LoadingBar_blood
			local Text_blood = bossItem.Text_blood
			local Text_my_num = bossItem.Text_my_num
			local Image_name_bg = bossItem.Image_name_bg
			local Image_blood = bossItem.Image_blood
			local Panel_floor_effect = bossItem.Panel_floor_effect
			local Panel_top_effect = bossItem.Panel_top_effect
			bossItem.data = v
			bossItem.boss = boss
			
			Panel_floor_effect.index = index
			local monsterId =boss.u_Monster[1][1]
			local monsterTabData = g_tab("TAB_Monster",monsterId)
			if  v.current_hp > 0  then
				if self.updateItem then
					Text_hero_level:setString("Lv "..monsterTabData.Level)
					Text_hero_name:setString(monsterTabData.s_Name)
					Text_hero_name:show()
					Text_hero_level:show()
					Image_name_bg:show()
					Image_blood:show()
					Text_my_num:show()
					local animation = GameEffect.createEffect(self,4,211,nil,function (  )
						self:delayFunc(function (  )
							Panel_top_effect:removeAllChildren()
							Panel_hero_effect:removeAllChildren()
							Panel_floor_effect:removeAllChildren()
							local effect = GameEffect.createEffect(self,4,251,nil,function (  )
							-- Text_my_num:show()
							-- Image_name_bg:show()
							end,false)
							effect:addTo(Panel_floor_effect)
							effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
							effect:setAnimation(0,"animation_holdon" ,true)
							local hero = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
							hero:addTo(Panel_hero_effect)
							hero:setScale(0.3)
							hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
							hero:setAnimation(0,"holdon",true)

							-- Panel_hero_effect.hero = hero
						end)
						

					end,true)
					animation:addTo(Panel_top_effect)
					animation:setPosition(Panel_top_effect:getContentSize().width/2,Panel_top_effect:getContentSize().height/2)
					animation:setAnimation(0,"animation_3",false)
					self.updateItem = nil
				else	
					Panel_hero_effect:removeAllChildren()
					Panel_floor_effect:removeAllChildren()
					Panel_top_effect:removeAllChildren()
					local func = function (  )
						local drawSbody = function (  )
							local hero = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
							hero:addTo(Panel_hero_effect)
							hero:setScale(0.3)
							hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
							hero:setAnimation(0,"holdon",true)
							Panel_hero_effect.hero = hero
						end
						Panel_hero_effect.hero = animation
						Text_hero_level:setString("Lv "..monsterTabData.Level)
						Text_hero_name:setString(monsterTabData.s_Name)
						Text_hero_name:show()
						Text_hero_level:show()
						Image_name_bg:show()
						Image_blood:show()
						Text_my_num:show()
						if v.last_challenge_time and v.last_challenge_time ~= 0 then
							local time = boss.ChallengeCD + v.last_challenge_time + g_init_zone_time
							if time > g_server_time then
								Text_hero_name:hide()
								Text_hero_level:hide()
								local animation = GameEffect.createEffect(self,4,257,nil,nil,false)
								animation:addTo(Panel_top_effect)
								animation:setPosition(Panel_top_effect:getContentSize().width/2,Panel_top_effect:getContentSize().height/2)
								animation:setAnimation(0,"animation",true)

								local hero = GameEffect.createEffect(self,3,monsterTabData.RoleShapesID,nil,nil,false)
								hero:addTo(Panel_hero_effect)
								hero:setScale(0.3)
								hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
								hero:setAnimation(0,"black",true)
								Panel_hero_effect.hero = hero
							--  = animation
							else
								drawSbody()
							end	
						else
								drawSbody()
						end	
					end
					if self.isFrits then
						local effect = GameEffect.createEffect(self,4,251,nil,function (  )
							local effect = GameEffect.createEffect(self,4,251,function ( event )
								if event == "hero" then
									
									func()
								end	
							end,function (  )
								local effect = GameEffect.createEffect(self,4,251,nil,function (  )
								end,nil)
								effect:addTo(Panel_floor_effect)
								effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
								effect:setAnimation(0,"animation_holdon",true)
							end,true)
							effect:addTo(Panel_floor_effect)
							effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
							effect:setAnimation(0,"animation_open_"..Panel_floor_effect.index ,false)
						end,true)
						effect:addTo(Panel_floor_effect)
						effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						effect:setAnimation(0,"animation_up_"..index,false)
					else
						func()
						local effect = GameEffect.createEffect(self,4,251,nil,function (  )
						end,nil)
						effect:addTo(Panel_floor_effect)
						effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						effect:setAnimation(0,"animation_holdon",true)
						
						-- if v.last_challenge_time and v.last_challenge_time ~= 0 then
						-- 	local time = boss.ChallengeCD + v.last_challenge_time
						-- 	if time > g_server_time then
						-- 		Text_hero_name:hide()
						-- 		Text_hero_level:hide()
						-- 		local animation = GameEffect.createEffect(self,4,257,nil,nil,false)
						-- 		animation:addTo(Panel_top_effect)
						-- 		animation:setPosition(Panel_top_effect:getContentSize().width/2,Panel_top_effect:getContentSize().height/2)
						-- 		animation:setAnimation(0,"animation",true)

						-- 		local hero = GameEffect.createEffect(self,3,monsterTabData.RoleShapesID,nil,nil,false)
						-- 		hero:addTo(Panel_hero_effect)
						-- 		hero:setScale(0.3)
						-- 		hero:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						-- 		hero:setAnimation(0,"black",true)
						-- 		Panel_hero_effect.hero = hero
							
						-- 	end	
						-- end	
					end		
				end	
			else
				Panel_hero_effect:removeAllChildren()
				Panel_floor_effect:removeAllChildren()
				Panel_top_effect:removeAllChildren()
				-- if not self.isDie then
				-- 	Text_my_num:show()
				-- 	Image_name_bg:show()
				-- else	
					local effect = GameEffect.createEffect(self,4,251,nil,function (  )
						local effect = GameEffect.createEffect(self,4,251,nil,function (  )
							Text_my_num:show()
							Image_name_bg:show()
						end,false)
						effect:addTo(Panel_floor_effect)
						effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
						effect:setAnimation(0,"animation_hold_"..Panel_floor_effect.index ,true)
					end,true)
					effect:addTo(Panel_floor_effect)
					effect:setPosition(Panel_hero_effect:getContentSize().width/2,0)
					effect:setAnimation(0,"animation_up_"..index,false)
				-- end	
			end	
			if not v.rank or v.rank == 0 then
				Text_my_num:setString(g_getStrById(624))
				Text_my_num:setColor(g_convertColor("FFFFFF"))
			else
				Text_my_num:setString(string.format(g_getStrById(2869),v.rank))	
				Text_my_num:setColor(g_convertColor("FFD336"))
			end	
			
			

			-- Text_blood:setString(string.format("%.2f",(v.current_hp/v.hp)*100) .."%")
			Text_blood:setString(g_getBigNumString(v.current_hp))
			LoadingBar_blood:setPercent((v.current_hp/v.hp)*100 )
			if v.current_hp <= 0  then
				Text_no_hero:show()
				Text_hero_name:hide()
				Text_hero_level:hide()
				Image_blood:hide()
			end	
			bossItem.isDie = false
			bossItem.isRef = false
			
			if v.die_time and v.die_time ~= 0 then
				local time = boss.ShowRebornCD + v.die_time + g_init_zone_time
				if time > g_server_time then

					Text_no_hero:show()
					Text_no_hero:setString("[[[[[[[[[[[]]]]]]]]]]]]]]")
					Text_hero_level:hide()
					Text_hero_name:hide()
					bossItem.isDie = true
					table.insert(self.updateTime,bossItem)
				end	
			else	

				if v.last_challenge_time and v.last_challenge_time ~= 0 then

					local time = boss.ChallengeCD + v.last_challenge_time + g_init_zone_time
					if time > g_server_time then
						table.insert(self.updateTime,bossItem)
						
						bossItem.isRef = true
					end	
				end	
			end	

		end	
	end
	dump(#self.updateTime)
	if self.updateTime and next(self.updateTime) then
		for i,v in ipairs(self.updateTime) do
			print(v.data.die_time)
			print(v.isDie)
			if v.data.die_time and v.data.die_time ~= 0 and v.isDie then
				local time = v.boss.ShowRebornCD + v.data.die_time
				v.Text_no_hero:setString(g_getTimeLoadString(time ,nil,true))
				v.Text_no_hero:show()
				print(time ,g_server_time,g_getTimeLoadString(time ,nil,true),time <= g_server_time)
				if time + g_init_zone_time <= g_server_time and v.isDie then
					v.isDie = false
					v.Text_no_hero:hide()
					self:updateBoss(v)
				end	
			else	
				if v.data.last_challenge_time and v.data.last_challenge_time ~= 0 and v.isRef then
					local time = v.boss.ChallengeCD + v.data.last_challenge_time
					v.Text_no_hero:setString(g_getTimeLoadString(time ,nil,true))
					v.Text_no_hero:show()
					if time + g_init_zone_time <= g_server_time and v.isRef then
						v.Text_no_hero:hide()
						v.isRef = false
						self:updateBoss(v)
					end	
				end	
			end	
		end
	end	
	-- if self.updateTime and next(self.updateTime) then
	-- 	for i,v in ipairs(self.updateTime) do
	-- 		dump(v)
	-- 		if v.data.die_time and v.data.die_time ~= 0 and v.isDie then
	-- 			local time = v.boss.ShowRebornCD + v.data.die_time
	-- 			v.Text_no_hero:setString(g_getTimeLoadString(time ,nil,true))
	-- 			if time <= g_server_time then
	-- 				self:updateBoss(v)
	-- 			end	
	-- 		else	
	-- 			if v.data.last_challenge_time and v.data.last_challenge_time ~= 0 and v.isRef then
	-- 				local time = v.boss.ChallengeCD + v.data.last_challenge_time
	-- 				v.Text_no_hero:setString(g_getTimeLoadString(time ,nil,true))
	-- 				v.Text_no_hero:show()
	-- 				if time <= g_server_time then
	-- 					self:updateBoss(v)
	-- 				end	
	-- 			end	
	-- 		end	
	-- 	end
	-- end	

	self:setTimes()
	self.isFrits = false
	print( g_server_time,RebirthCache.recovery_time,"RebirthCache.recovery_time")
	if RebirthCache.recovery_time and RebirthCache.recovery_time ~= 0 and RebirthCache.challenge_num <= self.times then
		self:addTime()
	end	
end

function UIAdventureRebirth:addTime()
	-- local time = (g_server_time - RebirthCache.recovery_time)
	-- if time <= 0 or not RebirthCache.challenge_num or RebirthCache.challenge_num ==0  then
	-- 	self.nodes.Text_last_time_tips:hide()
	-- 	RebirthCache.recovery_time = 0
	-- 	return
	-- end	
	-- local time2 = math.modf((g_server_time - RebirthCache.recovery_time)/self.reTime)
	-- time = (1-(time - time2))*self.reTime
	-- dump(RebirthCache.recovery_time)
	-- dump(self.reTime)

	-- self.currTime = self.reTime + RebirthCache.recovery_time
	-- local time = (g_server_time - RebirthCache.recovery_time)/self.reTime
	-- if time <= 0 or not RebirthCache.challenge_num or RebirthCache.challenge_num ==0  then
	-- 	self.nodes.Text_last_time_tips:hide()
	-- 	RebirthCache.recovery_time = 0
	-- 	return
	-- end	
	-- local time2 = math.modf((g_server_time - RebirthCache.recovery_time)/self.reTime)
	-- time = (1-(time - time2))*self.reTime
	-- self.currTime = time + g_server_time
	self.currTime = RebirthCache.recovery_time 
	print(self.currTime - g_server_time,RebirthCache.recovery_time,"RebirthCache.recovery_time")
end

function UIAdventureRebirth:openBossInfo(sender)
	-- if sender.data.current_hp <= 0  then
	-- 	return
	-- end
	g_openDlgWithName("UIAdventureRebirthFight",nil,{boss = sender.boss,data = sender.data,index = sender.index})
end

function UIAdventureRebirth:update()
	if RebirthCache.recovery_time and RebirthCache.recovery_time ~= 0 and self.currTime and self.currTime  > g_server_time then
		local time = g_getTimeLoadString(self.currTime)
		self.nodes.Text_last_time_tips:setString(string.format(self.upStr,time))
		self.nodes.Text_last_time_tips:show()
		if self.currTime - g_server_time <= 0 then 
			-- RebirthCache.recovery_time = g_server_time + self.reTime
			-- self.currTime = RebirthCache.recovery_time
			-- RebirthCache.challenge_num = RebirthCache.challenge_num -1
			NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
			self:addTime()
			self:setTimes()
		end	 
	else
		self.nodes.Text_last_time_tips:hide()	
	end	
	if self.updateTime and next(self.updateTime) then
		for i,v in ipairs(self.updateTime) do
			if v.data.die_time and v.data.die_time ~= 0 and v.isDie then
				local time = v.boss.ShowRebornCD + v.data.die_time 
				v.Text_no_hero:setString(string.format(g_getStrById(4042),g_getTimeLoadString(time ,nil,true)) )
				v.Text_no_hero:show()
				if time + g_init_zone_time <= g_server_time and v.isDie then
					v.isDie = false
					v.Text_no_hero:hide()
					self.isDie = true
					self:updateBoss(v)
				end	
			else	
				if v.data.last_challenge_time and v.data.last_challenge_time ~= 0 and v.isRef then
					local time = v.boss.ChallengeCD + v.data.last_challenge_time 
					-- v.Text_no_hero:setString(g_getTimeLoadString(time ,nil,true))
					v.Text_no_hero:setString(string.format(g_getStrById(4291),g_getTimeLoadString(time ,nil,true)) )
					v.Text_no_hero:show()
					if time + g_init_zone_time <= g_server_time and v.isRef then
						v.Text_no_hero:hide()
						v.isRef = false
						self.isDie = false
						self:updateBoss(v)
					end	
				end	
			end	
		end
	end	
end

function UIAdventureRebirth:updateBoss( item )
	-- item.isDie = false
	-- item.data.die_time = 0
	-- item.Text_no_hero:show()
	-- item.Text_hero_level:hide()
	-- item.Text_hero_name:hide()
	self.updateItem = item
	table.removebyvalue(self.updateTime,item)
	NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
	-- print(debug.traceback())
end

function UIAdventureRebirth:setTimes()
	self.nodes.Text_last_time_num:setString(self.times - RebirthCache.challenge_num)
	
	if RebirthCache.challenge_num == 0 then
		self.nodes.Text_last_time_tips:hide()
	else
		self.nodes.Text_last_time_tips:show()
	end	
	if g_manager:find("UIAdventureRebirthFight") then
		g_manager:find("UIAdventureRebirthFight"):setTimes(self.times - RebirthCache.challenge_num)
	end	
end

function UIAdventureRebirth:openRule( ... )
	g_openDlgWithName("UIRule",nil,{109}) 
end

return UIAdventureRebirth


--  "boss_id"             = 18
-- [LUA-print] -     "create_time"         = 1676390403
-- [LUA-print] -     "current_hp"          = 250512
-- [LUA-print] -     "die_time"            = 0
-- [LUA-print] -     "hp"                  = 415038
-- [LUA-print] -     "last_challenge_time" = 1676455184
-- [LUA-print] -     "rank"                = 1
-- [LUA-print] -     "resurrection_time"   = 0
-- [LUA-print] -     "server_id"           = 0
-- [LUA-print] -     "total_hurt"          = 164526
-- [LUA-print] -     "update_time"         = 0