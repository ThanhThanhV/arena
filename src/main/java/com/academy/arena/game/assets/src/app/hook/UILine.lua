local UILine = class("UILine",UIBase)

function UILine:onInit()
	self.csbPath = "res/ccs/UILine.csb"
	self:createNode()
	if GAME_NAME == "xiyou" then
		g_manager:find("UIMainHome"):hide()
		self.Image_fight_up_1 = g_seekWidgetByName(self._root,"Image_fight_up_1")
		self.Image_fight_up_2 = g_seekWidgetByName(self._root,"Image_fight_up_2")
		
		self.Image_fight_down_1 = g_seekWidgetByName(self._root,"Image_fight_down_1")
		self.Image_fight_down_2 = g_seekWidgetByName(self._root,"Image_fight_down_2")
		self.Image_fight_down_1:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
		self.Image_fight_down_2:getVirtualRenderer():getTexture():setAntiAliasTexParameters()
	end
	g_bossData = self._args.bossData
	-- g_bossData = self.bossData
	self.needRealease = false
	self.moreUIType = self._args._type
	self.line_index = 1
	self.line_type = self._args.line_type
	if not self._args.back then
		self.planewar_levelData = self._args.levelData
		self.planewar_rightname = self._args.rightname
		self.planewar_position = self._args.position
		self.planewar_auto = self._args.auto
	end
	self.raceFightGround = {
		GameConst.FIGHT_TYPE_2011,
		GameConst.FIGHT_TYPE_2012,
		GameConst.FIGHT_TYPE_2013,
		GameConst.FIGHT_TYPE_2014,
		GameConst.FIGHT_TYPE_2015,
	}
	print("阵容类型：",self.line_type)
	print("战斗类型类型：",self._args._type)
	if self.line_type == GameConst.FIGHT_TYPE_3002 then
		-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_HIREHEROLIST_REQ)
	end
	if self._args._type == GameConst.FIGHT_TYPE_14001 then
	else
		g_closeDlgWithName('UIHookFunction')
	end
	if self.line_type == GameConst.FIGHT_TYPE_1001 then
		if g_is_ios_check then
		else
			g_openDlgWithName("UIHookFunction",DlgManager._ui):hide():artifactHide()
		end
	end

	self._type = self._args._type
	if self._type == GameConst.FIGHT_TYPE_17000 then
		self.award = self._args.award
		self.score = self._args.score
		self.death  = self._args.death
	    self.round = self._args.round
		self.result = self._args.result
		self.complete = self._args.complete
	end
	g_seekWidgetByName(self.nodes.Panel_artifact_my,"LoadingBar_artifact"):hide()
	g_seekWidgetByName(self.nodes.Panel_artifact_my,"Image_9"):hide()
	g_fight_effect_play = g_fight_effect_play or {}
	-- dump(self._args)
	self.guild				= {}										--公会副本
	self.guild.leveleid 	= self._args.leveleid  						--公会副本挑战历史level
	self.lineups = {}
	self.fightGround        = g_tab('TAB_FightGround', self._type)
	if self.fightGround then 
    	local teamtext = g_tab("TAB_Arrang",self.line_type,"IsResonance")
	    if teamtext == 1 then 
	        self.nodes.Text_team:setString(g_getStrById(4697))
	    else
	        self.nodes.Text_team:setString(g_getStrById(4698))
	    end 
		if self.fightGround.Pvep == 2 then 
	        self.nodes.Text_mode:setString(g_getStrById(4700))
		else
	        self.nodes.Text_mode:setString(g_getStrById(4699))
	    end 
	else
         self.nodes.Panel_show:hide()
	end 

 --    self.Text_team = g_seekWidgetByName(self._root,"Text_team"):setString("1")
	-- self.Text_mode = g_seekWidgetByName(self._root,"Text_mode"):setString("2")
	if g_player.lv <=  g_tab('TAB_GlobleValue', 10383, 'Value') then 
           self.nodes.Text_team:hide()
	       self.nodes.Text_mode:hide()
	       self.nodes.Image_show_bg:hide()
	end 
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	self.Panel_hero_item = g_seekWidgetByName(self._root,"Panel_hero_item")
	self.Panel_hero_fight = g_seekWidgetByName(self._root,"Panel_hero_fight")
	self.Button_one = g_seekWidgetByName(self._root,"Button_one",handler(self,self.updatelinupList)):show()
	self.Button_one.index = 1
	self.Button_more = g_seekWidgetByName(self._root,"Button_more",handler(self,self.updatelinupList)):show()
	self.Button_more.index = 2
	self.selectRace = 6
	self.Button_types = {}
	for i=1,7 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectRaceTypeFunc))
		self.Button_types[i].raceType = i
		self.Button_types[i].Image_select = g_seekWidgetByName(self.Button_types[i],"Image_select")
		if g_is_ios_check then
			self.Button_types[i]:hide()
		end
		if self._args.race and g_raceTower and g_raceTower[self._args.race] then
			if  i+1 ~=  g_raceTower[self._args.race].Type and i ~=6 and i ~= 7 then
				self.Button_types[i]:getVirtualRenderer():setState(1)
				self.Button_types[i].isShowRaceTips = true
			end
		end
		if ThreeWaysCache.battleData.Limit and self._type ==GameConst.FIGHT_TYPE_19000 then
			local limtData = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit,"u_HeroRace")
			if limtData[1] ~= 0 and not table.indexOf(limtData,i) and i ~=6 and i ~= 7  then
				self.Button_types[i]:getVirtualRenderer():setState(1)
				self.Button_types[i].isShowRaceTips = true
			end	
		end	
	end
	if not g_racetype_seven_open() then
		self.Button_types[7]:hide()
	end
	self.rolereadyState 	= 0  	--正式动作是否到位
	self.fightbeginState 	= 0    	--战斗动画播完||缓存数据处理完成
	self.roundIndex 		= 1
	self.fireindex 			= 1
	self.actionindex 		= 1
	self.myPanelHeros 		= {}
	self.otherPanelHeros 	= {}
	for i=1,9 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero.index = i
		table.insert(self.myPanelHeros,Panel_hero)
		Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		Panel_hero:addTouchEventListener(handler(self,self.touchHeroPanels))
	end
	self.Panel_heroAll = g_seekWidgetByName(self._root,"Panel_heros")
	for i=10,18 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		table.insert(self.otherPanelHeros,Panel_hero)
	end
	self.Image_hero_lines = {}
	for i=1,18 do
		self.Image_hero_lines[i] = g_seekWidgetByName(self._root,"Image_hero_line_"..i)
		if FightCache.battleData[self._type] then
			self.Image_hero_lines[i]:hide()
		end
	end
	self.nodes.Panel_up_effect_layer:setZOrder(999)
	self.Text_round_des = g_seekWidgetByName(self._root,"Text_round_des")
	self.Text_round_num = g_seekWidgetByName(self._root,'Text_round_num')
	self.Button_skip = g_seekWidgetByName(self._root,"Button_skip",handler(self,self.fightEnd))
	self.Button_buff = g_seekWidgetByName(self._root,"Button_buff",handler(self,self.showBuff))
	self.Image_formation = g_seekWidgetByName(self._root,"Image_formation")
	self.Text_formation = g_seekWidgetByName(self._root,"Text_formation")
	self.Panel_sort = g_seekWidgetByName(self._root,"Panel_sort"):hide()
	self.Panel_change = g_seekWidgetByName(self._root,"Panel_change"):hide()
	self.Panel_message = g_seekWidgetByName(self._root,"Panel_message")
	self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.changeFunc))
	self.Button_formation = g_seekWidgetByName(self._root,"Button_formation",handler(self,self.showFormation))
	self:addTouchEventListenerWithType(self.nodes.Image_center_formation,handler(self,self.showFormation))
	self.Button_battle = g_seekWidgetByName(self._root,"Button_battle",handler(self,self.oneKeyLineup))
	self.Text_challenge = g_seekWidgetByName(self._root,"Text_challenge")
	self.Image_myline = g_seekWidgetByName(self._root,"Image_myline",handler(self,self.openFormationDes))
	self.Image_foeline = g_seekWidgetByName(self._root,"Image_foeline",handler(self,self.openFormationOhterDes))
	self.Panel_fight_black = g_seekWidgetByName(self._root,"Panel_fight_black"):hide()  	
	self.Text_fight_close = g_seekWidgetByName(self._root,"Text_fight_close")
	self.Text_lineon_num = g_seekWidgetByName(self._root,"Text_lineon_num")
	self.Button_restrain = g_seekWidgetByName(self._root,"Button_restrain",handler(self,self.showForHelpTips))
	self.Button_formation_tips = g_seekWidgetByName(self._root,"Button_formation_tips",handler(self,self.openRestrain))
	self.Panel_enemy_support_duel = g_seekWidgetByName(self._root,"Panel_enemy_support_duel")
	if not g_is_ios_check then
		if self._type > 0 and  self.fightGround.ShowJump and (g_player.lv >= self.fightGround.ShowJump or g_player.vipLv >= self.fightGround.ShowJumpVip) then
			self.Button_skip:show() 
		else
			self.Button_skip:hide() 
		end
	else
		if self._type > 0 and  self.fightGround.ShowJump and g_player.lv >= self.fightGround.ShowJump then
			self.Button_skip:show() 
		else
			self.Button_skip:hide() 
		end	
	end
	self.Image_fight_num = g_seekWidgetByName(self.nodes.Image_map,"Image_fight_num")
	self.nodes.Button_update:hide()
	self.nodes.Button_update_2:hide()
	if self._args._type == GameConst.FIGHT_TYPE_5004  then
		if self._args.iskingwar then
			self.nodes.Button_update:show()
			self.Button_looks = {}
			self.kingwarLineHide =  CrosspvpCache.myInfo.final_hide
			for i=1,3 do
				local Button_look = g_seekWidgetByName(self.Panel_change,"Button_look_"..i,handler(self,self.hideLines))
				Button_look.index = i
				if g_isFinishByIndex(self.kingwarLineHide,i) then
					Button_look:loadTextureNormal(g_getdecode('ui_line_28.png'), 1)
		    		Button_look:loadTexturePressed(g_getdecode('ui_line_28.png'), 1)
				else
					Button_look:loadTextureNormal(g_getdecode('ui_line_27.png'), 1)
		    		Button_look:loadTexturePressed(g_getdecode('ui_line_27.png'), 1)
				end
				table.insert(self.Button_looks,Button_look)
			end
			self.Image_fight_num:show()
			g_loadTextureByCode(self.Image_fight_num,"res/icon/UIFight/fight_num_6.png",self)
			UIBase:addTouchEventListenerWithType(self.nodes.Button_update,function()
				self:changeFunc()
				self.isSynLineups = true
				self.nodes.Button_update.isSyn = true
				CrosspvpCache.synLineups()
			end)
		else
			self.nodes.Button_update_2:show()
			for i=1,3 do
				local Button_look = g_seekWidgetByName(self.Panel_change,"Button_look_"..i,handler(self,self.hideLines)):hide()
			end
			g_seekWidgetByName(self.Panel_change,"Text_1"):hide()
			g_seekWidgetByName(self.Panel_change,"Image_4_0_0"):hide()
			self.Image_fight_num:show()
			g_loadTextureByCode(self.Image_fight_num,"res/icon/UIFight/fight_num_"..CrosspvpCache.heroNum.. ".png",self)
			UIBase:addTouchEventListenerWithType(self.nodes.Button_update_2,function()
				self:changeFunc()
				self.nodes.Button_update_2.isSyn = true
				CrosspvpCache.synLineups()
			end)
		end
	else
		for i=1,3 do
			local Button_look = g_seekWidgetByName(self.Panel_change,"Button_look_"..i,handler(self,self.hideLines)):hide()
		end
		g_seekWidgetByName(self.Panel_change,"Text_1"):hide()
		g_seekWidgetByName(self.Panel_change,"Image_4_0_0"):hide()
		self.Image_fight_num:hide()
	end
	-- 初始化参数值
	self:initArgsData()
	self.nodes.Image_help_my:hide()
	self.nodes.Image_help_other:hide()
	self.nodes.Image_round:hide()
	self.nodes.Button_back_1:hide()
	UIBase:addTouchEventListenerWithType(self.nodes.Button_back_1,function ()
			local UIHookHunter = g_manager:find("UIHookHunter")
			if UIHookHunter then
				UIHookHunter:close()
			end
			if self.combat then
				self.combat:close()
			end
			if FightCache.battleData[GameConst.FIGHT_TYPE_2003] and g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2003) then
	            g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_2003)
	        end
			if FightCache.battleData[GameConst.FIGHT_TYPE_1001] then
		        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_1001) then
		            return
		        end
		        g_openDlgWithNameMore("UILine",DlgManager._view,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1})
		    else
		        g_openDlgWithName("UIHook",DlgManager._view)
		        g_main_home_title:show()
		    end 
	end)
	self.Panel_enemy_fronts = {
		g_seekWidgetByName(self._root,"Panel_enemy_front_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_front_2"),
	}
	self.Panel_enemy_centers = {
		g_seekWidgetByName(self._root,"Panel_enemy_center_1"),
		g_seekWidgetByName(self._root,"Panel_enemy_center_2")
	}
	self.Panel_center = g_seekWidgetByName(self._root,"Panel_center")
	self.Panel_heros = {}
	for i=1,18 do
		self.Panel_heros[i] = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		self.Panel_heros[i].index = i
		local order = (i%3)
		if order == 0 then
			order = 3
		end
		order = order*10
		self.Panel_heros[i].initLocalZOrder = order
		self.Panel_heros[i]:setLocalZOrder(order)
	end
	self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show"):hide()
	self.Panel_skill_stat_effect = g_seekWidgetByName(self._root,"Panel_skill_stat_effect")
	self.Button_ff = g_seekWidgetByName(self._root,"Button_ff",handler(self,self.changeSpeed))
	self.Text_ff = g_seekWidgetByName(self._root,"Text_ff")
	self.playSpeedScale = {1,1.2,1.5}
	if GameUserDefault.getString(g_player.id.."fight_speed") == "" then
		self.playSpeed = 1
	else
		self.playSpeed = tonumber(GameUserDefault.getString(g_player.id.."fight_speed")) 
	end
	
	if self.playSpeed == 1 then
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			if g_language == 'en' then
				self.Text_ff:setString('X1 '..g_getStrById(3226))
			elseif g_language == 'fr' or g_language == 'gr' then
				self.Text_ff:setString('X1')
			end
		else
			self.Text_ff:setString(g_getStrById(764))
		end
	else
		self.Text_ff:setString(g_getStrById(1790))
	end

	self.Text_skill_show_name = g_seekWidgetByName(self._root,"Text_skill_show_name")
	self.Text_skill_show_name.initPos = cc.p(self.Text_skill_show_name:getPosition())
	self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
	self.Image_skill_icon.initPos = cc.p(self.Image_skill_icon:getPosition())
	self.Panel_fight_btn = g_seekWidgetByName(self._root,"Panel_fight_btn")
	self.isHaveFightCache = self:checkHaveFightCache()
	if not MissionCache.isRelieferOpen() then
		self.nodes.Button_help_tips:hide()
	else
		self.nodes.Button_help_tips:show()	
	end	
	self:initTempLineups()
	self:initLineupData()
	g_seekWidgetByName(self._root,"Image_vs"):hide()
	if self.isHaveFightCache then
		if GAME_NAME == "xiyou" then
			g_manager:find("UIMainHome"):show()
		end
		self.Panel_fight_btn:show()
		self.Button_formation:hide()
		self.nodes.Button_update:hide()
		self.nodes.Button_update_2:hide()
		self.nodes.Image_center_formation:hide()
		g_seekWidgetByName(self._root,"Image_vs"):show()
		self.nodes.Panel_support:hide()
		self.nodes.Image_round:show()

		if self._type == GameConst.FIGHT_TYPE_3001 then
			self.trial.returncode = self.battleData.returncode
			self.Button_fight_close:show()
			self:countAdventureReward()
		end
		if self._type == GameConst.FIGHT_TYPE_1001 then
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', g_tab("TAB_Level",g_player.levelid + 1,"FightGround"), 'Ground')..'.png',self)
		else
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', self.battleData.goundid, 'Ground')..'.png',self)
		end
		if self._type ==  GameConst.FIGHT_TYPE_2003 then
			self.nodes.Button_back_1:show()
		end

	elseif self._args.nextlevel == true then
		self.Panel_fight_btn:show()
		self.Button_formation:hide()
		self.nodes.Image_center_formation:hide()
		self.nodes.Image_center_formation:hide()
		g_seekWidgetByName(self._root,"Image_vs"):show()
		self.nodes.Panel_support:hide()
		if self._type == GameConst.FIGHT_TYPE_1001 then
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', g_tab("TAB_Level",g_player.levelid + 1,"FightGround"), 'Ground')..'.png',self)
		else
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', self._type, 'Ground')..'.png',self)
		end
	else
		self:drawHeros()
		self.Panel_fight_btn:hide()
		self._actions:play("up_action",false)
		-- if g_manager:find("UIGuildTask") then
		-- 	g_manager:find("UIGuildTask"):drawStencilNode()
		-- 	-- g_closeDlgWithName("UIGuildTask")
		-- 	-- g_openDlgWithName("UIGuildTask")
		-- 	-- g_checkLearnTaskEnd()
		-- end
		if self._type == 0 then
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', GameConst.FIGHT_TYPE_1001, 'Ground')..'.png',self)
		elseif self._type == GameConst.FIGHT_TYPE_1001 then
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', g_tab("TAB_Level",g_player.levelid + 1,"FightGround"), 'Ground')..'.png',self)
		elseif self._type == GameConst.FIGHT_TYPE_14001 then
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', g_tab('TAB_ExpeditionMonster', self._args.Monsterid, 'FightGround'), 'Ground')..'.png',self)
		else
			g_loadTextureByCode(self.nodes.Image_map, 'res/images/UIFight/fight_bg_'..g_tab('TAB_FightGround', self._type, 'Ground')..'.png',self)
		end
	end
	self._operaImplantStage = nil
	self:checkOperaPlay(g_hook_req_level)
	self:updatePageBtns()
	self:getFightCachelAliveHero()
	self:drawLineup()
	self:drawDefenseLineup()
	self:updateFormationActive()
	if self._type == 0 then
		self:updatelinupList({index = 1})
	else
		self:drawSetFormation()
	end
	
	-- self.nodes.Text_des10:hide()
	-- if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
	-- else
	-- 	self:addReddot(self.__cname, self.nodes.Panel_artifact_my, -17, -17, ArtifactCache.reddotArtifactLines, 1, self.line_type)
	-- 	self:showReddot()
	-- end
	AudioUtils.playMusic('fight')

	if GAME_NAME == "xiyou" then

		if not g_tab("TAB_Level",g_player.levelid + 1,"ChapterId") then
			self.currMap = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid,"ChapterId"), 'MapID')
		else
			self.currMap = g_tab('TAB_Chapter', g_tab("TAB_Level",g_player.levelid + 1,"ChapterId"), 'MapID')
		end
		-- print("============",g_tab("TAB_Level",g_player.levelid,"ChapterId"),g_player.levelid)
		g_loadTextureByCode(self.nodes.Image_fight_front,"res/map/map_front_" .. self.currMap ..".png")

		g_loadTextureByCode(self.Image_fight_up_1,"res/map/map_up_" .. self.currMap ..".png")
		g_loadTextureByCode(self.Image_fight_up_2,"res/map/map_up_" .. self.currMap ..".png")
		
		g_loadTextureByCode(self.Image_fight_down_1,"res/map/map_down_" .. self.currMap ..".png")
		g_loadTextureByCode(self.Image_fight_down_2,"res/map/map_down_" .. self.currMap ..".png")

		self:bgActions()
		self:bgupActions()
	end

	self.nodes.Image_three_way:hide()
	if self._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.Limit then
		self.nodes.Image_three_way:show()
        self.nodes.Image_three_way:setPositionX(580)
		self.nodes.Text_three_way_tips:setString(g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit,"s_Des"))
        if self:checkIsAcc(self.lineups[1]) then
            self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
        else	
            self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
        end
    elseif self._type == GameConst.FIGHT_TYPE_2001 then
    	self.nodes.Image_three_way:show()
    	self.nodes.Image_three_way:setPositionX(580)
    	local data = g_tab("TAB_PurgatoryTower",self._args.layer)
    	local str = ''
    	self.checkLineData = {}
    	if data.u_StarType and next(data.u_StarType) then
	    	for i,v in ipairs(data.u_StarType) do
				local info = g_tab('TAB_PurgatoryTask', v)
				if info.Show ~= 0 then
					str = str .. string.format(info.s_Describe,info.Progress)
					table.insert(self.checkLineData,info)
					if 0 ~= g_tab('TAB_PurgatoryTask', data.u_StarType[math.min(i+1,#data.u_StarType)],"Show") then
						str = str .. "\n"
					end
				end
			end
		end
		self.nodes.Text_three_way_tips:setString(str)
    	if self:getcheckIsLineUp() then
			self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
        else	
            self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
    	end
    	if #self.checkLineData == 0 then
    		self.nodes.Image_three_way:hide()
    	end
    elseif self._type == GameConst.FIGHT_TYPE_12000  then
    	self.nodes.Image_three_way:show()
    	self.nodes.Image_three_way:setPositionX(580)
    	local data = nil
		local str = ''
		self.checkLineData = {}
		local level = self._args.level
		local stage = self._args.stage
		if self.isHaveFightCache then
			level = self.battleData.otherData.level
			stage = self.battleData.otherData.stage
		end
		dump(stage)
    	if TreasureCache.mapdata[stage] then
			for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
				if v.Stage == stage and v.Level == level then
					data = v
					break
				end
			end
		end
		for i,v in ipairs(data.u_StarType) do
			local info = g_tab('TAB_PurgatoryTask', v)
			if info.Show ~= 0 then
				str = str .. string.format(info.s_Describe,info.Progress)
				table.insert(self.checkLineData,info)
				if 0 ~= g_tab('TAB_PurgatoryTask', data.u_StarType[math.min(i+1,#data.u_StarType)],"Show") then
					str = str .. "\n"
				end
			end
		end
		self.nodes.Text_three_way_tips:setString(str)
    	if self:getcheckIsLineUp() then
			self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
        else	
            self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
    	end
	end	
end

function UILine:updatelinupList(sender)
	self.Text_more_team = self.Text_more_team or g_seekWidgetByName(self.Button_more,"Text_more_team")
	self.Text_one_team = self.Text_one_team or g_seekWidgetByName(self.Button_one,"Text_one_team")
	if sender.index == 1 then
		self.Button_one:setBright(false)
		-- self.Button_one:settouchenabled(true)
		self.Button_more:setBright(true)
		self.Text_one_team:setColor(cc.c3b(113,49,11 ))
		self.Text_more_team:setColor(cc.c3b(242,226,176 ))
		self.isShowManyLineup = false
	else
		self.Button_one:setBright(true)
		self.Button_more:setBright(false)
		self.Text_one_team:setColor(cc.c3b(242,226,176 ))
		self.Text_more_team:setColor(cc.c3b(113,49,11 ))
		self.isShowManyLineup = true
	end
	self:drawSetFormation()
end


function UILine:bgupActions()
	local move0 = cc.MoveTo:create(60,cc.p(-2180,self.Image_fight_up_1:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_up_1:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_1:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_up_1:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_up_1:runAction(seq)


	local move0 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_2:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_up_2:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(120,cc.p(-2180,self.Image_fight_up_2:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_up_2:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_up_2:runAction(seq)

end

function UILine:bgActions()
	local move0 = cc.MoveTo:create(12,cc.p(-2180,self.Image_fight_down_1:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_down_1:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_1:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_down_1:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_down_1:runAction(seq)


	local move0 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_2:getPositionY()))
	local cal = cc.CallFunc:create(function ( ... )
		local setposCall1 = cc.CallFunc:create(function ( ... )
			self.Image_fight_down_2:setPositionX(2180)
		end)
		local move2 = cc.MoveTo:create(24,cc.p(-2180,self.Image_fight_down_2:getPositionY()))

		local seq = cc.Sequence:create(setposCall1,move2)
		local reapeat = cc.RepeatForever:create(seq)
		self.Image_fight_down_2:runAction(reapeat)
	end)
	local seq = cc.Sequence:create(move0,cal)
	self.Image_fight_down_2:runAction(seq)
end

function UILine:hideLines(sender)
	local num = 0
	for i,v in ipairs(self.Button_looks) do
		if i == sender.index then
			local temp = 0
			if g_getFinishByIndex(self.kingwarLineHide, i) == 0 then
				temp = 1
			end
			num = num + temp*2^(i-1)
		else
			num = num + g_getFinishByIndex(self.kingwarLineHide, i)*2^(i-1)
		end
	end
	if num > 6 then
		g_showTipsById(4599)
		return
	end
	if not g_isFinishByIndex(self.kingwarLineHide,sender.index) then
		sender:loadTextureNormal(g_getdecode('ui_line_28.png'), 1)
		sender:loadTexturePressed(g_getdecode('ui_line_28.png'), 1)
	else
		sender:loadTextureNormal(g_getdecode('ui_line_27.png'), 1)
		sender:loadTexturePressed(g_getdecode('ui_line_27.png'), 1)
	end
	self.kingwarLineHide = num
end

function UILine:showForHelpTips( ... )
	g_openDlgWithName("UIMyHeroSubdue")
	-- g_openDlgWithName("UIMyHeroHelpUp")
end

function UILine:openRestrain( ... )

	-- local raceTypes = {}
	-- local lineup = self:getLineupByIndex()
	-- local fight = 0
	-- local num = 0
	-- for i,v in ipairs(lineup.heroid) do
	-- 	if v ~= 0 then
	-- 		num = num + 1
	-- 		local hero
	-- 		if GameConst.FIGHT_TYPE_3002 == self._type then
	-- 			hero = PlanewarCache.getHeroInfo(v)
	-- 		else
	-- 			if self._args.leasehero and self._args.leasehero.id == v then
	-- 				hero = self._args.leasehero
	-- 			else
	-- 				hero = HeroCache.getHeroInfo(v)
	-- 			end
	-- 		end
	-- 		if hero then
	-- 			local HeroRace = g_tab("TAB_Hero",hero.configid,"HeroRace")
	-- 			table.insert(raceTypes,HeroRace)
	-- 		end
	-- 	end
	-- end

	-- g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = raceTypes})
	g_openDlgWithName("UITipsHelp")
end

function UILine:initArgsData()
	-- dump(self._args)
	if self._type == 0 then
		self.Text_challenge:setString(g_getStrById(242))
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		self.line_index = 1
		if self._args.linein then
			g_player.lineups[18] = CompetitionCache.def_line
			self.Text_challenge:setString(g_getStrById(242))
		else
			g_player.lineups[18] = CompetitionCache.def_line
		end
		self.rightName = self._args.rightname
		if FightCache.battleData[self._type] then
			local battleData = FightCache.battleData[self._type]
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData
		end
	elseif self._type == GameConst.FIGHT_TYPE_5005 then
		self.line_index = 1
		self.challengeText = g_getStrById(242)
		self.Text_challenge:setString(g_getStrById(242))
	elseif FightCache.battleData[self._type] then
		local battleData = FightCache.battleData[self._type]
		self.rightName = battleData.rightName
		if self._type == GameConst.FIGHT_TYPE_3000 then    	--日常副本
			self.difficulty = self._args.difficulty
			self.instancetype = self._args.instancetype
		elseif self._type == GameConst.FIGHT_TYPE_6001 then    	--混沌之境
			self.race = self._args.race
			self.level = self._args.level
			self.rightName = LocalData.chaosData[self.race][self.level].s_Name
		elseif self._type == GameConst.FIGHT_TYPE_3001 then		--无尽试炼
			local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()
			self.trial  			= {}										--无尽试炼
			self.trial.first 		= first
			self.trial.ctype 		= ctype  							--无尽试炼ctypeTrial
			self.trial.curchapterid = battleData.otherData.curchapterid  		--无尽试炼curTrialchapterid
			if not self.trial.curchapterid then
				self.trial.curchapterid = curchapterid - 1
				self.rightName = LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid).s_Name
				battleData.rightName = self.rightName
			end
			self.trial.maxchapterid = maxchapterid  					--无尽试炼maxTrialchapterid
			self.trial.initchapterid = initchapterid  					--无尽试炼maxTrialchapterid
			if first == 0 then
				self.trial.reset 		= 1 							--无尽试炼重置
			else
				self.trial.reset 		= 0
			end
			self.trial.ishigherpk 	= false 				 					--无尽试炼续关标识
			self.trial.ChoseCd 		= g_tab('TAB_EndlessChose', 1, 'ChoseCd')   --选技能每隔关数
			self:initAdventureUI()						--无尽试炼
			self.nodes.Button_skip:hide()
		elseif self._type == GameConst.FIGHT_TYPE_10000 then		--跨服试炼
			self.otherData = battleData.otherData
		elseif self._type == GameConst.FIGHT_TYPE_9000 then			--幻境迷宫
			self._args.bossId = battleData.otherData.bossId
			self._args.openpos = battleData.otherData.openpos
		elseif self._type == GameConst.FIGHT_TYPE_7001 then			--组队赛
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
		elseif self._type == GameConst.FIGHT_TYPE_12000 then		--祁山之战
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData
		elseif self._type == GameConst.FIGHT_TYPE_5006 then 		--艾恩葛朗特
			self._args.datalist = battleData.datalist
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData	
		elseif self._type == GameConst.FIGHT_TYPE_10002 then		--全民竞技场
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData
		elseif self._type == GameConst.FIGHT_TYPE_17000 then
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData
		elseif self._type == GameConst.FIGHT_TYPE_13002 then  --段位赛预赛
			self.otherData = battleData.otherData
			self._args.changeRivaldata = battleData.otherData.changeRivaldata
		elseif self._type == GameConst.FIGHT_TYPE_5004 then
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.otherData = battleData.otherData
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			self._args.datalist = battleData.datalist			
			self._args.dataIndex = battleData.dataIndex
			self.rightName = self._args.rightname
			self.otherData = battleData.otherData
		end
	else
		if self._type == GameConst.FIGHT_TYPE_1001 then
			self.rightName = g_tab("TAB_Level",g_player.levelid + 1,"s_Name")
		elseif self._type == GameConst.FIGHT_TYPE_2000 then
			self.rightName = g_tab("TAB_ClimbTower",g_player.tower_process+1,"s_Name")
		-- elseif table.indexOf(self.raceFightGround,self._type) then	
        elseif self._type == GameConst.FIGHT_TYPE_19000 then --石之海
            self.rightName = ThreeWaysCache.battleData.s_Name
		elseif table.indexOf(self.raceFightGround,self._type) then
			self.rightName = g_raceTower[self._args.race].s_Name	
		elseif self._type == GameConst.FIGHT_TYPE_2003 then
			self.rightName = g_tab("TAB_HunterTrial",PlayerCache.htrialRecord.floor,"s_Name")
		elseif self._type == GameConst.FIGHT_TYPE_2001 then
			self.rightName = g_tab("TAB_PurgatoryTower",self._args.layer,"s_Name")
		elseif self._type == GameConst.FIGHT_TYPE_3000 then    	--日常副本
			self.difficulty = self._args.difficulty
			self.instancetype = self._args.instancetype
			self.rightName = LocalData.instanceData[self.instancetype][self.difficulty].s_Name
		elseif self._type == GameConst.FIGHT_TYPE_6001 then    	--混沌之境
			self.race = self._args.race
			self.level = self._args.level
			self.rightName = LocalData.chaosData[self.race][self.level].s_Name
		elseif self._type == GameConst.FIGHT_TYPE_4000 then		--公会副本
			self.rightName = g_tab("TAB_GuildLevel", GuildCache.myGuildData.curLevel,"s_Name")
		elseif self._type == GameConst.FIGHT_TYPE_3001 then		--无尽试炼
			local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()
			self.trial  			= {}										--无尽试炼
			self.trial.first 		= first
			self.trial.ctype 		= ctype  						    --无尽试炼ctypeTrial
			self.trial.curchapterid = curchapterid  					--无尽试炼curTrialchapterid
			self.trial.maxchapterid = maxchapterid  					--无尽试炼maxTrialchapterid
			self.trial.initchapterid = initchapterid  					--无尽试炼maxTrialchapterid
			if first == 0 then
				self.trial.reset 		= 1 							--无尽试炼重置
			else
				self.trial.reset 		= 0
			end
			self.trial.ishigherpk 	= false 				 					--无尽试炼续关标识
			self.trial.ChoseCd 		= g_tab('TAB_EndlessChose', 1, 'ChoseCd')   --选技能每隔关数
			self:initAdventureUI()						--无尽试炼
			self.nodes.Button_skip:hide()
			self.rightName = LocalData.getEndlessLevelData(self.trial.ctype, initchapterid).s_Name
		elseif self._type == GameConst.FIGHT_TYPE_5000 then		--竞技场
			self.battleData = self._args.battleData or FightCache.battleData[5000]
			self.rightName = self.battleData.def.name
		elseif self._type == GameConst.FIGHT_TYPE_100 then		--切磋
			self.battleData = self._args.battleData
			self.rightName = self.battleData.def.name	
		elseif self._type == GameConst.FIGHT_TYPE_3002 then		--位面
			if self.planewar_auto then
				self.rightName = self.planewar_rightname
			else
				self.battleData = self._args.battleData
				self.rightName = self.planewar_rightname
			end
			self.nodes.Text_des10:hide()
		elseif self._type == GameConst.FIGHT_TYPE_3003 then		--星河神殿
			self.rightName = g_tab('TAB_Temple', self._args.args.pos,'s_DefName')
		elseif self._type == GameConst.FIGHT_TYPE_4002 then		--公会战
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_9000 then 	--幻境迷宫
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_6002 then		--次元逆袭
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_8000 then		--觉醒试炼
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_10001 then		--神器活动挑战
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_10002 then		--全名竞技
			self.rightName = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_10000 then		--跨服试炼
			for i,v in ipairs(g_tabSrc('TAB_Trial')) do
				if v.GroupId == self._args.trialact.groupid and v.Difficulty == self._args.trialact.difficulty + 1 then
					self.rightName = g_tab('TAB_Monster', v.u_MonsterId[1][1], 's_Name')
					break
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_12000 then  --祁山之战
			self.rightname = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_13001 then  --祁山之战
			self.rightname = self._args.rightname	
		elseif self._type == GameConst.FIGHT_TYPE_5002 then
			if self._args.battleData then
				self.battleData = self._args.battleData
				self.rightName = self.battleData.def.name
			else
				self.rightName = self._args.rightName
			end
		elseif self._type == GameConst.FIGHT_TYPE_13002 then  --段位赛预赛
			if self._args.battleData then
				self.battleData = self._args.battleData
				self.rightName = self.battleData.def.name
			elseif self._args.rightname then
				self.rightname = self._args.rightname	
			else
				self.rightName = self._args.changeRivaldata.actor.name
			end
		elseif self._type == GameConst.FIGHT_TYPE_14001 then  --远征
			self.rightName = g_tab('TAB_ExpeditionMonster', self._args.Monsterid, 's_Name')
		elseif self._type == GameConst.FIGHT_TYPE_5004 then
			self.Text_challenge:setString(g_getStrById(242))
			self.rightname = self._args.rightname
			self.rightName = self._args.rightName
			self.line_index = self._args.line_index
		elseif self._type == GameConst.FIGHT_TYPE_5005 then
			self.rightname = self._args.rightname
		elseif self._type == GameConst.FIGHT_TYPE_5006 then
			self.rightname = self._args.rightname	
			self.rightName = self._args.rightname	
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			self.Text_challenge:setString(g_getStrById(242))
			self.rightname = self._args.rightname
			self.rightName = self._args.rightName
			self.line_index = self._args.line_index
		else
			self.rightname = self._args.rightname
			self.rightName = self._args.rightname
		end
	end
end

function UILine:onEnter( ... )
	
	if self._type ~= 0 and self._type ~= GameConst.FIGHT_TYPE_1001 then
		self.combat = g_openDlgWithName("UICombat",DlgManager._ui, {_type = self._type, parentUI = self} )
		self.bigmove = g_openDlgWithName("UIBigMove",DlgManager._ui):hide()
		self.bigmovenew = g_openDlgWithName("UIBigMoveNew",DlgManager._ui):hide()
		if self._type == GameConst.FIGHT_TYPE_12000 then
			local level = self._args.level
			local stage = self._args.stage
			if self.isHaveFightCache then
				level = self.battleData.otherData.level
				stage = self.battleData.otherData.stage
			end
			self.threestar = g_openDlgWithName("UIThreeStar",DlgManager._ui, {lineups = self.lineups, level = level, stage = stage}):hide()
		end
	end
	
end

function UILine:openArtifact()
	if not self:ishasHero() then
		g_openTips(g_getStrById(413))
		return
	end
	if self.battleData == nil then
		g_openDlgWithName("UIMagicChange",nil,{line_type = self.line_type, _type = self._type, uiline = self, lineups = self.lineups, line_index = self.line_index})
	end
end

-- 用定时器控制，如果所有角色绘制完毕了 开始判断是否有缓存战斗
function UILine:update( ... )
	if self.HeroDrawEnd and self.defenseHeroDrawEnd then
		self.HeroDrawEnd = false
		self.defenseHeroDrawEnd = false
		self.allHeroDrawEnd = true
		if self._type == GameConst.FIGHT_TYPE_3001 and self.trial.ishigherpk then
			for i,v in ipairs(self.Image_hero_lines) do
				v:hide()
			end
			self:initFightData()
		elseif self._type == GameConst.FIGHT_TYPE_7001 then
			for i,v in ipairs(self.Image_hero_lines) do
				v:hide()
			end
			self:initFightData()
		elseif self._type == GameConst.FIGHT_TYPE_12000 then
			if self.isHaveFightCache then
				for i,v in ipairs(self.Image_hero_lines) do
					v:hide()
				end
				self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
			elseif self._args.dataIndex and self._args.dataIndex > 1 then
				self:initFightData()
			end
		elseif self._type == GameConst.FIGHT_TYPE_10002 then
			if self.isHaveFightCache then
				for i,v in ipairs(self.Image_hero_lines) do
					v:hide()
				end
				self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
			elseif self._args.dataIndex and self._args.dataIndex > 1 then
				self:initFightData()
			end
		elseif self._type == GameConst.FIGHT_TYPE_17000 then
			if self.isHaveFightCache then
				for i,v in ipairs(self.Image_hero_lines) do
					v:hide()
				end
				self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
			elseif self._args.dataIndex and self._args.dataIndex > 1 then
				self:initFightData()
			end
		elseif self._type == GameConst.FIGHT_TYPE_5004 then
			if self.isHaveFightCache then
				for i,v in ipairs(self.Image_hero_lines) do
					v:hide()
				end
				self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
			elseif self._args.dataIndex and self._args.dataIndex > 1 then
				self:initFightData()
			end
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			if self.isHaveFightCache then
				for i,v in ipairs(self.Image_hero_lines) do
					v:hide()
				end
				self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
			elseif self._args.dataIndex and self._args.dataIndex > 1 then
				self:initFightData()
			end
		else
			self:initFightDataByCache(self.lastRoundIndex,self.lastFireindex)
		end
		if self.isHaveFightCache then
			if (self._type == GameConst.FIGHT_TYPE_2000 or self._type == GameConst.FIGHT_TYPE_4003 ) and self.combat and self.combat.showElements then
				self.combat:showElements()
				
			end
			if self._type == GameConst.FIGHT_TYPE_10002 and self.combat and self.combat.setBattleIndex then
				self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
			end

			if self._type == GameConst.FIGHT_TYPE_17000 and self.combat and self.combat.setBattleIndex then
				self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			end
			if self._type == GameConst.FIGHT_TYPE_5004 and self.combat and self.combat.setBattleIndex  then
				self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			end
			if self._type == GameConst.FIGHT_TYPE_5006 and self.combat and self.combat.setBattleIndex  then
				self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			end
			if self._type == GameConst.FIGHT_TYPE_2004 and self.combat and self.combat.setBattleIndex  then
				self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			end
			if self._type == GameConst.FIGHT_TYPE_2003 and self.combat and self.combat.showElements then
				self.combat:showElements()
			end
			if self._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.SupportID and self.combat and self.combat.showElements then
				self.combat:showElements()
			end
		end
	end

	if self.allHeroDrawEnd and self.rolereadyState == 0 then
		local reday = 1
		for i,v in ipairs(self.myPanelHeros) do
			if v ~= nil and v.hero ~= nil then
				if not v.hero.isRoleready then
					reday = 0
					break
				end
			end
		end
		for i,v in ipairs(self.otherPanelHeros) do
			if v ~= nil and v.hero ~= nil then
				if not v.hero.isRoleready then
					reday = 0
					break
				end
			end
		end
		self.rolereadyState = reday
	end
	
	if self.rolereadyState == 1 and self.fightbeginState == 1 then
		self.fightbeginState = 2
		self.rolereadyState  = 2
		if self._type == GameConst.FIGHT_TYPE_1001 then
			if g_manager:find("UIHookFunction") then
				g_manager:find("UIHookFunction"):show()
			end
		end
		self:fightBegin()
		if self.combat and self.combat.fightBegin then
			self.combat:fightBegin()
		end
	end
	if self.touchTime and g_now_time() - self.touchTime > 1 then
		self.touchTime = nil
		if g_is_ios_check then
		else
			if self._type == GameConst.FIGHT_TYPE_10002 then
				local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
			    reader.heroid = self.touchTarget.data.configid
			    reader.score = CompetitionCache.score
			    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
			else
				if self._type == GameConst.FIGHT_TYPE_14001 then
					g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = self.touchTarget.data, item = self.touchTarget.data.item})
				elseif self._type == GameConst.FIGHT_TYPE_17000 then
					-- dump("查看英雄属性")
					local reader = duelking_pb.MSG_DUELKING_LOOK_HERO_INFO_REQ()
					reader.heroid = self.touchTarget.data.configid
					reader.floorid = self._args.curLevel
					NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LOOK_HERO_INFO_REQ,reader)
				elseif self._type == GameConst.FIGHT_TYPE_3002 then
				elseif self._type == GameConst.FIGHT_TYPE_2004 then
					g_openDlgWithName("UIHeroMessage",nil,{heroData = self.touchTarget.data})
				elseif self._type == GameConst.FIGHT_TYPE_19000 then
					if self.touchTarget.data.reliefer then
					else
						g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = self.touchTarget.data})
					end
				else
					g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = self.touchTarget.data})
				end
			end
		end
	end
end

function UILine:getHeroNode()
		local guildData = g_tab("TAB_Guide",g_learn_id)
		local  heroId = guildData.u_ExecuteScript[1] 
		
		for i,v in ipairs(HeroCache.heroInfo) do
			-- dump(heroId == v.configid)
			if heroId == v.configid then
				-- dump()
				for i,v in ipairs(self.ListView_hero.cells) do
					if v.data.configid == heroId then
						return v
					end
				end
				
			end
		end
end
function UILine:getWeekItemNode()
	local guildData = g_tab("TAB_GuideTask",g_main_task_id)
	local  heroId = guildData.u_ExecuteScript[1] 
	
	for i,v in ipairs(HeroCache.heroInfo) do
		print(heroId , v.configid)
		if heroId == v.configid then
			for i,v in ipairs(self.ListView_hero.cells) do
				if v.data.configid == heroId then
					return v
				end
			end
			
		end
	end
end
function UILine:getPanelHero()
	
end
--阵型临时阵容
function UILine:initTempLineups()
	if self._type == 0 then
		self.tempLineups = {}
		if #GameConst.GameLineTypeCK ~= #GameConst.GameLineTypeCKR then
			print('请检查GameConst!!!')
		end
		local formTypes = {}
		local openId = {}
		if g_player.lv >= g_tab('TAB_Source', 1, 'NeedPlayerLv') then
			openId[1] = true
		end
		if g_player.lv >= g_tab('TAB_Source', 8, 'NeedPlayerLv') then
			openId[2] = true
			openId[3] = true
		end
		if g_player.lv >= g_tab('TAB_GlobleValue', 10075, 'Value') then
			openId[4] = true
		end
		if self.line_type == 11 then --跨服天梯-跨服天梯冠军赛，采用跨服天梯防守阵容
			openId[5] = true
		end

		if g_player.lv >= g_tab('TAB_GlobleValue', 10166, 'Value') then
			openId[6] = true
		end
		if g_player.lv >=g_tab("TAB_GlobleValue",10215,"Value") and g_player.svropenday  > g_tab("TAB_GlobleValue",10216,"Value") then
			openId[7] = true
		end
		if g_player.lv >=g_tab("TAB_GlobleValue",10245,"Value")  then
			--and g_player.worldLv  >= g_tab("TAB_GlobleValue",10246,"Value")
			openId[8] = true
		end
		if g_player.lv >=g_tab("TAB_GlobleValue",10245,"Value")  then
			--and g_player.worldLv  >= g_tab("TAB_GlobleValue",10246,"Value")
			openId[9] = true
		end
		if g_player.lv >=g_tab("TAB_GlobleValue",10245,"Value")  then
			--and g_player.worldLv  >= g_tab("TAB_GlobleValue",10246,"Value")
			openId[10] = true
		end
		if g_player.lv >= g_tab("TAB_GlobleValue",10367,"Value") and g_player.svropenday  >= g_tab("TAB_GlobleValue",10366,"Value") and CrosspvpCache.world_level then
			openId[12] = true
		end
		openId[14] = true
		if g_is_ios_check then
			for i=4,10 do
				openId[i] = false
			end
		end
		-- 309,  --主线战斗
		-- 1020, --竞技场防守
		-- 1112, --冠军赛防守阵容
		-- 1027, --天梯赛防守
		-- 1523  --跨服冠军赛防守
		for i,v in ipairs(GameConst.GameLineTypeCK) do
			if openId[i] then
				if v == 1 or v == 35 then
					sort = 1
				else
					sort = v
				end
				table.insert(formTypes, {line_type = v,str = g_getStrById(GameConst.GameLineTypeCKR[i]),sort = sort})
			end
		end
		table.sort(formTypes , function ( a,b )
			return a.sort < b.sort
		end )
		if self._args.line_type == 1 then
			self.formationTypes = formTypes
		else
			for i,v in ipairs(formTypes) do
				if v.line_type == self.line_type then
					self.formationTypes = {}
					table.insert(self.formationTypes,v)
					break
				end
			end
		end
		for i,v in ipairs(self.formationTypes) do
			if #g_player.lineups[v.line_type] == 0 then
				self.tempLineups[v.line_type] = {
					{
						lineuptype	= v.line_type,
						index		= 0,
						formationid	= 1,
						weaponid	= 0,
						heartenid	= 0,
						relieferid	= 0,
						heroid		= {
							0,0,0,0,0,0,0,0,0
						},
						cards		= {
							0,0,0,0
						}
					}
				}
			else
				self.tempLineups[v.line_type] = table.clone(g_player.lineups[v.line_type])
			end
		end
		if self.line_type == 32 then
			self.line_index = 1
			self.tempLineups = {}
			self.tempLineups[self.line_type] = table.clone(g_player.lineups[self.line_type])
		end
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		self.line_index = 1
		self.tempLineups = {}
		self.tempLineups[18] = table.clone(g_player.lineups[18])
	elseif self._type == GameConst.FIGHT_TYPE_5005 then
		self.line_index = 1
		self.tempLineups = {}
		self.tempLineups[self.line_type] = table.clone(g_player.lineups[self.line_type])
	elseif self._type == GameConst.FIGHT_TYPE_5004  then
		self.line_index = self.line_index or 1
		self.tempLineups = {}
		self.tempLineups[self.line_type] = table.clone(g_player.lineups[self.line_type])
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		self.line_index = self._args.line_index or 1
		self.tempLineups = {}
		self.tempLineups[self.line_type] = table.clone(g_player.lineups[self.line_type])
	end
end

--阵容是否改变
function UILine:checkTempLineupChange(line_type)
	if #self.allLineups[line_type] == 0 then
		return true
	end
	local line_index = 1
	if self._type == 0 and line_type ~= 32 then
		line_index = 1
	else
		line_index = self.line_index
	end
	local tempLine = self.tempLineups[line_type][line_index]
	local realLine = self.allLineups[line_type][line_index]
	if tempLine.formationid ~= realLine.formationid then
		return true
	elseif tempLine.weaponid ~= realLine.weaponid then
		return true
	elseif tempLine.heartenid ~= realLine.heartenid then
		return true
	elseif tempLine.relieferid ~= realLine.relieferid then
		return true
	else
		for i,v in ipairs(tempLine.heroid) do
			if realLine.heroid[i] ~= v then
				return true
			end
		end
	end
	return false
end

--设置神器
function UILine:setTempLineupWeapon(configid)
	if self._type == 0 then
		self.tempLineups[self.line_type][self.line_index].weaponid = configid
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		self.tempLineups[self.line_type][self.line_index].weaponid = configid
	elseif self._type == GameConst.FIGHT_TYPE_5004 then
		self.tempLineups[self.line_type][self.line_index].weaponid = configid
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		self.tempLineups[self.line_type][self.line_index].weaponid = configid
	end
	self.lineups[self.line_index].weaponid = configid
	ArtifactCache.unsaveLine = self.lineups 
	self:initWeapon()
	self:drawFormationPoint()
	self:showReddot()
end



--设置美人
function UILine:setTempLineupHearten(configid)
	if self._type == 0 then
		self.tempLineups[self.line_type][self.line_index].heartenid = configid
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		self.tempLineups[self.line_type][self.line_index].heartenid = configid
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		self.tempLineups[self.line_type][self.line_index].heartenid = configid
	else
		self.lineups[self.line_index].heartenid = configid
	end
	if self._type == GameConst.FIGHT_TYPE_2000 or table.indexOf(self.raceFightGround,self._type) then

		g_player.lineups[self.line_type][1].heartenid = configid
	end
	
	self:initHearten()
	self:drawFormationPoint()
end

function UILine:setTempLineupduel(hole)
	if self._type == 0 then
		self.tempLineups[self.line_type][self.line_index].cards = hole
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		self.tempLineups[self.line_type][self.line_index].cards = hole
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		self.tempLineups[self.line_type][self.line_index].cards = hole
	end
	self.lineups[self.line_index].cards = hole
	self:initDueldisk()
	self:drawFormationPoint()
end

--防守阵容设置标签
function UILine:drawSetFormation()
	if self._type == 0  then
		-- dump("--防守阵容设置标签")
		self.ListView_sort = self.ListView_sort or g_seekWidgetByName(self._root,"ListView_sort")
		self.Button_sort = self.Button_sort  or g_seekWidgetByName(self._root,"Button_sort")
		self.Image_vs = self.Image_vs or g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
		self.Panel_change:hide()
		local noLs = {}
		for i,v in ipairs(GameConst.GameLineTypeCK) do
			if not self.isShowManyLineup then
				if not GameConst.GameLineNeedShow[i] or table.indexOf(GameConst.GameManyLinetype,v) then
					table.insert(noLs,v)
				end
			else
				if not table.indexOf(GameConst.GameManyLinetype,v) then
					table.insert(noLs,v)
				end
			end
		end
		self.ListView_sort:stopAllActions()
		self.ListView_sort:removeAllChildren()
		local isHave = false
		for i,v in ipairs(self.formationTypes) do
			if not table.indexof(noLs,v.line_type) then
				local Button_sort = self.Button_sort:clone()
				UIBase:addTouchEventListenerWithType(Button_sort,handler(self,self.chanegFormationType))
				Button_sort.data = v
				g_seekWidgetByName(Button_sort,"Image_change_show"):hide()
				local Text_sort = g_seekWidgetByName(Button_sort,"Text_sort")
				Text_sort:setString(v.str)
				self.ListView_sort:pushBackCustomItem(Button_sort)
			end
			
		end
		for i,v in ipairs(self.formationTypes) do
			if table.indexOf(GameConst.GameManyLinetype,v.line_type) then
				self.Button_one:show()
				self.Button_more:show()
				break
			else
				self.Button_one:hide()
				self.Button_more:hide()
			end
		end
		if #self.ListView_sort:getItems() == 0 then
			self.Panel_sort:hide()
		else
			self.Panel_sort:show()
		end
		if self.ListView_sort:getItems()[1] then
			self:chanegFormationType(self.ListView_sort:getItems()[1])
		end
		for k,v in pairs(self.ListView_sort:getItems()) do
			if v.data.line_type == self.line_type then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
		if table.indexOf(GameConst.GameManyLinetype,self.line_type) then
			self.Panel_change:show()
			self.Image_vs:hide()
			-- self.nodes.Panel_support:hide()
			self.line_index = self._args.line_index or 1
			if not self.formationChange then
				self.formationChange = {}
				for i=1,3 do
					local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i, handler(self, self.chanegFormationIndex))
					Button_change.index = i
					table.insert(self.formationChange, Button_change)
				end
			end
			self:drawFormationPoint()
		end
	elseif self._type == GameConst.FIGHT_TYPE_10002 and not self.isHaveFightCache then
		self.Panel_change:show()
		self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
		self.nodes.Panel_support:hide()
		self.line_index = 1
		if not self.formationChange then
			self.formationChange = {}
			for i=1,3 do
				local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i, handler(self, self.chanegFormationIndex))
				Button_change.index = i
				table.insert(self.formationChange, Button_change)
			end
		end
		local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
		for i=NationalArena.TeamNum + 1,3 do
			self.formationChange[i]:hide()
		end
		-- for i,v in ipairs(self.Image_hero_lines) do
		-- 	if i > 9 then
		-- 		v:hide()
		-- 	end
		-- end
		self:drawFormationPoint()
	elseif self._type == GameConst.FIGHT_TYPE_17000 and not self.isHaveFightCache then
		
		self.Panel_change:show()
		self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
		self.nodes.Panel_support:hide()
		self.line_index = 1
		if self._args.monsterNum <= 1 then
			self.Panel_change:hide()
			return
		end
		if not self.formationChange then
			self.formationChange = {}
			for i=1,3 do
				local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i, handler(self, self.chanegFormationIndex))
				Button_change.index = i
				table.insert(self.formationChange, Button_change)
			end
		end
		for i=self._args.monsterNum + 1,3 do
			self.formationChange[i]:hide()
		end
		self:drawFormationPoint()
	elseif (self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32) and not self.isHaveFightCache then
		self.Panel_change:show()
		self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
		-- self.nodes.Panel_support:hide()
		self.line_index = self._args.line_index or 1
		if not self.formationChange then
			self.formationChange = {}
			for i=1,3 do
				local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i, handler(self, self.chanegFormationIndex))
				Button_change.index = i
				table.insert(self.formationChange, Button_change)
			end
		end
		self:drawFormationPoint()
	elseif self._type == GameConst.FIGHT_TYPE_2004 and not self.isHaveFightCache then
		self.Panel_change:show()
		self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
		-- self.nodes.Panel_support:hide()
		self.line_index = self._args.line_index or 1
		if not self.formationChange then
			self.formationChange = {}
			for i=1,3 do
				local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i, handler(self, self.chanegFormationIndex))
				Button_change.index = i
				table.insert(self.formationChange, Button_change)
			end
		end
		self:drawFormationPoint()
	elseif not self.isHaveFightCache then
		self.Image_vs = g_seekWidgetByName(self._root,"Image_vs")
		self.Image_vs:hide()
	end
end

--切换防守阵容标签
function UILine:chanegFormationIndex(sender)
	if self:getchallengeButtonEnable() then
	else
		self.line_index = sender.index
		for i=1,3 do
			local Button_change = g_seekWidgetByName(self.Panel_change, 'Button_change_'..i)
			if sender.index == Button_change.index then
				Button_change:setBright(false)
			else
				Button_change:setBright(true)
			end
		end
		if self._type == GameConst.FIGHT_TYPE_17000 then
			self:drawHeros()
		elseif self._type == GameConst.FIGHT_TYPE_10002 then
			self:saveLine10002()
		end
		self:initLineupData()
		self:drawLineup()
		self:drawDefenseLineup()
		self:updateFormationActive()
		self:updateAllHeroItem()
	end
end

function UILine:saveLine10002()
	local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
	for i,v in ipairs(self.lineups) do
		if i <= NationalArena.TeamNum then
			local atknum = 0
			for j,k in ipairs(v.heroid) do
				if k > 0 then
					atknum = atknum + 1
				end
			end
			if atknum == 0  then
				self._changeFunc_done = nil
				return 
			end
		end
	end
	for j,lineup in ipairs(self.lineups) do
		if j <= NationalArena.TeamNum then
			local reader = competition_pb.MSG_COMPETITION_SAVELINE_REQ()
			for i,v in ipairs(lineup.heroid) do
				reader.lines.heroid:append(math.floor(v / 10000))
			end
			reader.lines.formationid = lineup.formationid
			reader.lines.reliefer = math.floor(lineup.relieferid / 10000)
			reader.lines.index = lineup.index
			reader.lines.artifactid = lineup.weaponid
			reader.lines.linetype = 0  --0防守 1进攻
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELINE_REQ, reader)
		end
	end
end

--切换防守阵容标签
function UILine:chanegFormationType(sender)
	self.line_type = sender.data.line_type
	-- self.Panel_change:hide()
	self.line_index = 1
	self:drawFormationPoint()
	self:initLineupData()
	self:drawLineup()
	self:updateFormationActive()
	self:updateAllHeroItem()
	-- if self.line_type == 32 then
	-- 	self:drawSetFormation()
	-- 	self:chanegFormationIndex({index = self.line_index})
	-- end
end

--显示阵容标签
function UILine:drawFormationPoint()
	if self._type == 0 then
		for k,v in pairs(self.ListView_sort:getItems()) do
			if self:checkTempLineupChange(v.data.line_type) then
				g_seekWidgetByName(v,"Image_change_show"):show()
			else
				g_seekWidgetByName(v,"Image_change_show"):hide()
			end
			if v.data.line_type == self.line_type then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
		if table.indexOf(GameConst.GameManyLinetype,self.line_type) and self.formationChange then
			for k,v in ipairs(self.formationChange) do
				if v.index == self.line_index then
					v:setBright(false)
				else
					v:setBright(true)
				end
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_10002 and self.formationChange then
		for k,v in ipairs(self.formationChange) do
			if v.index == self.line_index then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_17000 and self.formationChange then
		for k,v in ipairs(self.formationChange) do
			if v.index == self.line_index then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_5004 and self.formationChange  then
		for k,v in ipairs(self.formationChange) do
			if v.index == self.line_index then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_2004 and self.formationChange then
		for k,v in ipairs(self.formationChange) do
			if v.index == self.line_index then
				v:setBright(false)
			else
				v:setBright(true)
			end
		end
	end
end

--初始化缓存的战斗数据
function UILine:initFightDataByCache(roundIndex,fireindex)
	print('initFightDataByCache', 'roundIndex,fireindex = ', roundIndex,fireindex)
	if not self.battleData then
		return
	end
	if not self.battleData.round[roundIndex] then
		self:delayFunc(function ( ... )
			if self._type == GameConst.FIGHT_TYPE_3001 and self.trial.curchapterid <= AdventureCache.getcmaxchapterid() then 	--无尽试炼闯关下一关--
				self.trial.ishigherpk = true
				if self.trial.returncode == 1 then
					if ((self.trial.curchapterid + 1 - self.trial.initchapterid) % self.trial.ChoseCd) == 0 then  --无尽试炼buff
						--print('Initbycache -- open:UIAdventureTrialSelect')
						g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = false})
					else
						if self.trial.curchapterid == AdventureCache.getcmaxchapterid() then
							FightCache.removeBattleData(GameConst.FIGHT_TYPE_3001)
							self:closeUI()
							g_showTipsById(2214)
							g_openDlgWithName("UIAdventureTrial")
							return
						else
							local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
							reader.reset = 0
							reader.ctype = self.trial.ctype
							NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader)	
						end
					end
				else
					--print('ByCache----UILINE END')
					if self.award and #self.award > 0 then
						g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = self.battleData.notes, award = self.award})
					end
					self:delayFunc(function()
						FightCache.removeBattleData(self.battleData.fighttype)
						self:closeUI()
					end,0.5)
				end
			else
				self:fightEnd()
			end
		end)
		return
	end
	for i,v in ipairs(self.battleData.round[roundIndex].warrior) do
		local panel = self.Panel_heros[v.position]
		if panel and panel.hero then
			panel.hero:initFightData(v)
		end
	end
	self.roundIndex = roundIndex
	self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
	self:initFightWeapon()
	self:initFightHearten()
	self:initFightReliefer()
	self:initFightDueldisk()
	self:runFireIndexWithNoAction(roundIndex,1,fireindex)
	self.nodes.Image_round:show()
end

--刷新英雄血量 检查英雄是否死亡
function UILine:updateHeroState( ... )
	for i=1,9 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		if Panel_hero.hero then
			Panel_hero.hero:checkHeroIsDead()
		end
	end

	for i=10,18 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		if Panel_hero.hero then
			Panel_hero.hero:checkHeroIsDead()
		end
	end
	for i,v in ipairs(self.Image_hero_lines) do
		v:hide()
	end
end

--执行到缓存到的回合
function UILine:runFireIndexWithNoAction(roundIndex,fireindex,lastFireindex)
	if fireindex == lastFireindex then
		self.fireindex = fireindex
		-- self._changeround = roundIndex
		self:actionOverFightStart()
		self:dueldiskSkilling(true)
		self:updateHeroState()
		return
	end

	local nowFireData = self:getFireData(roundIndex , fireindex)
	local costerids = {}
	for i,v in ipairs(self.battleData.round[roundIndex].warrior) do
		costerids[v.id] = v.wtype
	end
	local helpUpline
	for i,v in ipairs(nowFireData) do
		if costerids[v.costerid] == 5 and v.atype == 3 then -- 援军上阵
			helpUpline = true
			self.relieferOnline = self.relieferOnline or {}
			local warriorinfo
			for i,warrior in ipairs(self.battleData.round[roundIndex].warrior) do
				if warrior.id == v.costerid then
					warriorinfo = warrior
					break
				end
			end
			local initorder
			local rposition = v.target[1].position
			local location
			local helpeffect
			local helplocation
			if rposition <= 9 then
				location = self.myPanelHeros[rposition]
				initorder = rposition
				helplocation = self.nodes.Panel_help_me_hero
				helpeffect = self.nodes.Panel_help_me_effect.effect
			else
				location = self.otherPanelHeros[rposition - 9]
				initorder = rposition - 9
				helplocation = self.nodes.Panel_help_other_hero
				helpeffect = self.nodes.Panel_help_other_effect.effect
			end
			location:hide()
			location:removeAllChildren()
			local isFlipX = 1
			if rposition > 9 then
				isFlipX = -1
			end
			local heroidata = table.clone(warriorinfo)
			heroidata.position = rposition
			local heroLocalData = LocalData.getHeroBaseInfo(heroidata.configid,heroidata.star)
			local RoleShapesID = heroLocalData.RoleShapesID
			local hero = Hero:create({heroData = heroidata,isFlipX = isFlipX,reinforcement = 1, parentPos = cc.p(location:getPosition()),initOrder = initorder*10,fightUI = self})
			hero:setPosition(location:getContentSize().width/2,0)
			hero:addTo(location)
			hero:initFightData(heroidata)
			location.hero = hero
			-- 跳buff时的上阵
			self.relieferOnline[rposition] = location
			print(debug.traceback())
			if helpeffect then
				helpeffect:setAnimation(0, "out", false)
				helplocation:runAction(
					cc.Sequence:create(
						cc.MoveBy:create(0.2, cc.p(50*isFlipX, 85)),
						cc.DelayTime:create(0.1),
						cc.MoveTo:create(0.3, cc.p(location:getPosition())),
						cc.CallFunc:create(function ()
							helplocation:hide()
							helplocation.hero = nil
							helplocation:removeAllChildren()
							location:show()
							self:nextBegin()
						end)
					)
				)
			end
		else
			for k,m in ipairs(v.target) do
				local hero = self.Panel_heros[m.position].hero
				if not hero then
					--print("位置",m.position..":英雄")
					-- break
				else
					print('[RunFireIndex]', 'roundIndex:', roundIndex, 'fireindex:', fireindex, 'position:', m.position, 'max_hp:', m.max_hp, 'off_hp:', m.off_hp)
					hero:updateHp(m,1,1,true)
					-- if fireindex + 1 == lastFireindex then
						hero:changeBuff(m.buffer, 1, 1)
					-- end
				end
			end
		end
	end
	if not helpUpline then
		self:delayFunc(function ()
			self:runFireIndexWithNoAction(roundIndex,fireindex + 1,lastFireindex)
		end,0.5)
	end
end
--检查是否有缓存数据 有的话 格式化好
function UILine:checkHaveFightCache( ... )
	if FightCache.battleData[self._type] then
		if self._type == GameConst.FIGHT_TYPE_1001 then
			if g_is_ios_check then
			else
				g_openDlgWithName("UIHookFunction",DlgManager._ui):show():artifactHide()
			end
		end
		self.fightIsBegin = true
		self.battleData = FightCache.battleData[self._type]
		print("-----------FightCache.battleData[data.fighttype].dataIndex------------------------------", self._type, self.battleData.dataIndex)
		--print("有战斗数据",self._type,self.battleData.fighttype,FightCache.battleData[self.battleData.fighttype].changeTime)
		self.award = self.battleData.award
		if self.battleData.otherData ~= nil then
			self.levelid = self.battleData.otherData.levelid
			self.tower_process = self.battleData.otherData.tower_process
			self.instancetype = self.battleData.otherData.instancetype
			self.difficulty = self.battleData.otherData.difficulty
		end
		self.rightName = self.battleData.rightName
		self.leftName = self.battleData.leftName
		self.fight_des = self.battleData.fight_des

		local lastOutTime = FightCache.battleData[self.battleData.fighttype].changeTime
		if not lastOutTime then
			lastOutTime = os.time()
		end
		local nowTime = os.time()
		local longTime = nowTime - lastOutTime



		local lastRoundIndex = FightCache.battleData[self.battleData.fighttype].lastoutRoundIndex
		local lastFireindex = FightCache.battleData[self.battleData.fighttype].lastoutFireIndex
		if self._type == GameConst.FIGHT_TYPE_5004 then
			self.battleData = self.battleData.datalist[self.battleData.dataIndex]
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			self.battleData = self.battleData.datalist[self.battleData.dataIndex]
		end
		print('longTime, lastRoundIndex, lastFireindex:', longTime, lastRoundIndex, lastFireindex)
		local _round = self.battleData.round
		if _round then
			local _action = _round[#_round].action
			if _action and #_action > 0 then
				print('#round, #fire', #_round, _action[#_action].fireindex)
			end
		end
		while longTime > 0 do
			local curound = self.battleData.round[lastRoundIndex]
			if not curound then
				lastRoundIndex = #self.battleData.round
				lastFireindex = 1
				break
			else
				for actindex,action in ipairs(curound.action) do
					print('longTime:', longTime, 'actindex:', actindex, 'lastRoundIndex:', lastRoundIndex, 'lastFireindex:', lastFireindex)
					if longTime > 0 then
						if action.fireindex >= lastFireindex then
							if action.atype == 1 then
								longTime = longTime - g_tab("TAB_GlobleValue", 10127, 'Value') / self.playSpeedScale[self.playSpeed] / 1000
							elseif action.atype == 2 then
								longTime = longTime - g_tab("TAB_GlobleValue", 10126, 'Value') / self.playSpeedScale[self.playSpeed] / 1000
							end
							if action.fireindex > lastFireindex then
								lastFireindex = action.fireindex
							end
							print('longTime:', longTime)
						end
					else
						break
					end
				end
				if longTime > 0 then
					lastFireindex = 1
					lastRoundIndex = lastRoundIndex + 1
				end
			end
		end
		for i=1,lastRoundIndex - 1 do
			for ii,action in ipairs(self.battleData.round[i].action) do
				if action.atype == 3 then -- 上阵
					print('援军意外上阵')
					self.relieferOnline = self.relieferOnline or {}
					local warriorinfo
					for i,warrior in ipairs(self.battleData.round[i].warrior) do
						if warrior.id == action.costerid then
							warriorinfo = warrior
							break
						end
					end
					local rposition = action.target[1].position
					local location
					if rposition <= 9 then
						location = self.myPanelHeros[rposition]
					else
						location = self.otherPanelHeros[rposition - 9]
					end
					self.relieferOnline[rposition] = location
				end
			end
		end
		self.lastRoundIndex = lastRoundIndex
		self.lastFireindex = lastFireindex
		print('self.lastRoundIndex, self.lastFireindex:', self.lastRoundIndex, self.lastFireindex)
		return true
	end
end

--上阵美人
function UILine:initHearten()
	if self._type == GameConst.FIGHT_TYPE_17000 then
		return
	end
	local lineindex = 1
	if self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		lineindex = self.line_index
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		lineindex = self.line_index
	end
	if not self.isinitFightHearten then
		if self.lineups[lineindex].heartenid == 0 then
			g_seekWidgetByName(self.nodes.Panel_support, 'Image_support_head'):hide()
			g_seekWidgetByName(self.nodes.Panel_support, 'Button_support_change'):show()
			g_seekWidgetByName(self.nodes.Panel_support, 'Text_support'):show()
		else
			local Image_support_head = g_seekWidgetByName(self.nodes.Panel_support, 'Image_support_head')
			local showurl = 'res/icon/Support/support_line_'..g_tab('TAB_Hearten', self.lineups[lineindex].heartenid, 'Icon')..'.png'
			g_loadTextureByCode(Image_support_head, showurl,self)
			g_seekWidgetByName(self.nodes.Panel_support, 'Image_support_head'):show()
			g_seekWidgetByName(self.nodes.Panel_support, 'Button_support_change'):hide()
			g_seekWidgetByName(self.nodes.Panel_support, 'Text_support'):hide()
		end
		self:addTouchEventListenerWithType(self.nodes.Panel_support, handler(self, self.openHearten))

		if HeartenCache.heartennum == 0 then
			self.nodes.Panel_support:hide()
		end
	end

	local helps = {self.nodes.Image_help_my, self.nodes.Image_help_other}
	for i,v in ipairs(helps) do
		if v:isVisible() then
			for j=1,4 do
				g_seekWidgetByName(v, 'Image_help_anger_'..j):hide()
			end
		end
	end
end

function UILine:openHearten()
	if not self:ishasHero() then
		g_openTips(g_getStrById(413))
		return
	end
	if self.battleData == nil then
		g_openDlgWithName('UISupportLine', nil, {lineroot = self, heartenid = self.lineups[self.line_index].heartenid})
	end
end

function UILine:changeChnanllgeState()
	if not self:ishasHero() then
		self.Button_challenge:getVirtualRenderer():setState(1)
		self.Button_challenge:loadTextureNormal('common_11.png',1)
		self.Button_challenge:loadTexturePressed('common_11.png',1)
	else
		self.Button_challenge:getVirtualRenderer():setState(0)
		self.Button_challenge:loadTextureNormal('common_9.png',1)
		self.Button_challenge:loadTexturePressed('common_9.png',1)
	end
end

function UILine:ishasHero()
	-- if table.indexOf( GameConst.GameManyLinetype,self.line_type) then
	-- 	return true
	-- end
	local hasone = false
	for i,v in ipairs(self.lineups[self.line_index].heroid) do
		if v ~= 0 then
			hasone = true
			break
		end
	end
	return hasone
end

--上阵神器
function UILine:initWeapon()
	if not self.isinitFightWeapon then
		self.weapons 		  = {}
		table.insert(self.weapons, g_seekWidgetByName(self._root,"Panel_artifact_my"))
		table.insert(self.weapons, g_seekWidgetByName(self._root,"Panel_artifact_enemies"))
		
		self.nodes.Panel_artifact_my:show()
		self.nodes.Panel_artifact_enemies:hide()
		local lineindex = 1
		if self._type == GameConst.FIGHT_TYPE_10002 then
			lineindex = self.line_index
		elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
			lineindex = self.line_index
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			lineindex = self.line_index
		end

		local Panel_artifact_effect = g_seekWidgetByName(self.nodes.Panel_artifact_my,"Panel_artifact_effect", handler(self,self.openArtifact))
		Panel_artifact_effect:removeAllChildren()
		if self.lineups[lineindex].weaponid and self.lineups[lineindex].weaponid ~= 0 then
			local RoleShapesID = g_tab('TAB_Artifact', self.lineups[lineindex].weaponid, 'RoleShapesID')
			if self._type == GameConst.FIGHT_TYPE_10002 then
			else
				for i,v in ipairs(ArtifactCache.artifact) do
					if v.configid == self.lineups[lineindex].weaponid then
						if v.skinid > 0 then
							RoleShapesID = g_tab("TAB_ArtifactTrans", v.skinid).RoleShapesID
						end
						break
					end
				end
			end
			local Panel_model_effect = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false,false)
			Panel_model_effect:addTo(Panel_artifact_effect)
			Panel_model_effect:setPosition(Panel_artifact_effect:getContentSize().width/2, Panel_artifact_effect:getContentSize().height/2)
			Panel_model_effect:setAnimation(0,"holdon",true)
			Panel_model_effect:setScale(0.5)
			self.nodes.Image_add_artfact:hide()
			self.nodes.Text_artifact_change:hide()
		else
			self.nodes.Image_add_artfact:show()
			self.nodes.Text_artifact_change:show()
		end
		if #ArtifactCache.artifact == 0 then
			self.nodes.Panel_artifact_my:hide()
			self.nodes.Text_artifact_change:hide()
		end
		if self.isHaveFightCache then
			self.nodes.Text_artifact_change:hide()
		end
		if self._type == GameConst.FIGHT_TYPE_10002 then
			self.nodes.Panel_artifact_my:show()
		elseif self._type == GameConst.FIGHT_TYPE_17000 then
			self.nodes.Panel_artifact_my:hide()
		end
		local artifact = {self.nodes.Panel_artifact_my, self.nodes.Panel_artifact_enemies}
		for i,v in ipairs(artifact) do
			
			-- if i == 2 then
			-- 	g_seekWidgetByName(v, 'LoadingBar_artifact_0'):setPercent(0)
			-- else
				g_seekWidgetByName(v, 'LoadingBar_artifact'):setPercent(0)	
			-- end	
		end

	end
end

--战斗美人
function UILine:initFightHearten()
	self.isinitFightHearten = true
	self.hearten = {}
	self.nodes.Image_help_my:hide()
	self.nodes.Image_help_other:hide()
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 3 then
			self.nodes.Image_help_my:show()
			self.hearten.my = {}
			self.hearten.my.id = v.id
			self.hearten.my.hearten = Hearten:create({isFlipX = 1, fightUI = self, Image_help = self.nodes.Image_help_my, configid = v.configid, round = self.roundIndex })
			self.hearten.my.hearten:addTo(self.nodes.Image_help_my)
			local showurl = 'res/icon/Support/support_line_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			local Image_support = g_seekWidgetByName(self.nodes.Image_help_my,"Image_support")
			g_loadTextureByCode(Image_support, showurl,self)
		end
	end
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 3 then
			self.nodes.Image_help_other:show()
			self.hearten.other = {}
			self.hearten.other.id = v.id
			self.hearten.other.hearten = Hearten:create({isFlipX = -1, fightUI = self, Image_help = self.nodes.Image_help_other, configid = v.configid, round = self.roundIndex })
			self.hearten.other.hearten:addTo(self.nodes.Image_help_other)
			local showurl = 'res/icon/Support/support_line_'..g_tab('TAB_Hearten', v.configid, 'Icon')..'.png'
			local Image_support = g_seekWidgetByName(self.nodes.Image_help_other,"Image_support")
			g_loadTextureByCode(Image_support, showurl,self)
		end
	end
end

-- 布阵决斗盘
function UILine:initDueldisk()
	if g_is_ios_check then
		self.nodes.Panel_enemy_duel:hide()
		self.nodes.Panel_my_duel:hide()
	end
	if g_is_ios_check then
		return
	end
	if self.isinitFightDueldisk then
		return
	end
	if self._type == GameConst.FIGHT_TYPE_10002 then
		self.nodes.Panel_enemy_duel:hide()
		self.nodes.Panel_my_duel:hide()
		return
	end
	self.nodes.Panel_enemy_duel:hide()
	local dueopen = true
	for i,v in ipairs(MissionCache.duedisk) do
		if v.status == 0 then
			dueopen = false
			break
		end
	end
	-- dump(self.line_type)
	-- dump(#MissionCache.duedisk)
	-- dump(g_player.lineups[self.line_type])
	if self._type == GameConst.FIGHT_TYPE_17000 then
		self.nodes.Panel_my_duel:show()
		for i=1,4 do
			local Panel_duel = g_seekWidgetByName(self.nodes.Panel_my_duel, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
			local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
			local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
			local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
			local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
			local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
			Text_last_num:setString('')
			Panel_duel:setTouchEnabled(false)
			Image_duel_bg:loadTexture("quality_bg_0.png",1)
			if  #DuelkingCache.duelking[self._args.curLevel].hole > 0 and #DuelkingCache.duelking[self._args.curLevel].hole >= i  then
				-- dump(DuelkingCache.duelking[self._args.curLevel].hole[i])
				local cardid = g_tab("TAB_Item",DuelkingCache.duelking[self._args.curLevel].hole[i],"CardId")
				Panel_duel.configid = cardid

				for j,v in ipairs(g_tab('TAB_DuelCard',cardid, 'u_Skill')) do
					if v[1] == 1 then
						g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", v[2], 'Icon')..'.png', self)
						Text_class_num:setString(g_tab("TAB_Skill", v[2], 'Level'))
						Image_class:show()
						Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", v[2], 'Quality') .. ".png",1)

					end
				end
				Image_duel_skill:show()
				Image_black:hide()
			else
				Image_duel_skill:hide()
				Image_black:show()
			end
			UIBase:addTouchEventListenerWithType(Panel_duel, function(sender)
				if sender.configid then
					g_openDlgWithName('UIDuelCard', nil, {data = sender,})
				end
			end)
		end
		return
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		local lineindex = self.line_index
		if  #MissionCache.duedisk > 0 and dueopen then
			-- dump("设置决斗盘")
			for i=1,4 do
				local Panel_duel = g_seekWidgetByName(self.nodes.Panel_my_duel, 'Panel_duel_'..i)
				local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
				local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
				local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
				local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
				local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
				local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
				Text_last_num:setString('')
				Panel_duel:setTouchEnabled(false)
				Image_duel_bg:loadTexture("quality_bg_0.png",1)
				if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
					if self.lineups[lineindex].cards[i] and self.lineups[lineindex].cards[i] > 0 then
						for i,v in ipairs(g_tab('TAB_DuelCard', self.lineups[lineindex].cards[i], 'u_Skill')) do
							if v[1] == 1 then
								g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", v[2], 'Icon')..'.png', self)
								Text_class_num:setString(g_tab("TAB_Skill", v[2], 'Level'))
								Image_class:show()
								Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", v[2], 'Quality') .. ".png",1)
							end
						end
						Image_duel_skill:show()
					else
						Image_duel_skill:hide()
					end
					Image_black:hide()
				else
					Image_duel_skill:hide()
					Image_black:show()
				end
			end
			self:addTouchEventListenerWithType(self.nodes.Panel_my_duel, function(sender)

				g_openDlgWithName('UIDuelCardSkill', nil, {linetype = self.line_type,_type = self._type,uiline = self})
			end)
		else
			self.nodes.Panel_my_duel:hide()
		end
		return
	elseif self._type == GameConst.FIGHT_TYPE_2004 or self._type == GameConst.FIGHT_TYPE_19000 then
		local lineindex = self.line_index
		if  #MissionCache.duedisk > 0 and dueopen then
			-- dump("设置决斗盘")
			for i=1,4 do
				local Panel_duel = g_seekWidgetByName(self.nodes.Panel_my_duel, 'Panel_duel_'..i)
				local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
				local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
				local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
				local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
				local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
				local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
				Text_last_num:setString('')
				Panel_duel:setTouchEnabled(false)
				Image_duel_bg:loadTexture("quality_bg_0.png",1)
				if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
					if self.lineups[lineindex].cards[i] and self.lineups[lineindex].cards[i] > 0 then
						for i,v in ipairs(g_tab('TAB_DuelCard', self.lineups[lineindex].cards[i], 'u_Skill')) do
							if v[1] == 1 then
								g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", v[2], 'Icon')..'.png', self)
								Text_class_num:setString(g_tab("TAB_Skill", v[2], 'Level'))
								Image_class:show()
								Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", v[2], 'Quality') .. ".png",1)
							end
						end
						Image_duel_skill:show()
					else
						Image_duel_skill:hide()
					end
					Image_black:hide()
				else
					Image_duel_skill:hide()
					Image_black:show()
				end
			end
			self:addTouchEventListenerWithType(self.nodes.Panel_my_duel, function(sender)

				g_openDlgWithName('UIDuelCardSkill', nil, {linetype = self.line_type,_type = self._type,uiline = self})
			end)
		else
			self.nodes.Panel_my_duel:hide()
		end
		return
	end
	if #MissionCache.duedisk > 0 and dueopen then
		for i=1,4 do
			local Panel_duel = g_seekWidgetByName(self.nodes.Panel_my_duel, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
			local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
			local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
			local Image_duel_bg = g_seekWidgetByName(Panel_duel, 'Image_duel_bg')
			local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
			local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
			Text_last_num:setString('')
			Panel_duel:setTouchEnabled(false)
			Image_duel_bg:loadTexture("quality_bg_0.png",1)
			if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
				if g_player.lineups[self.line_type][1].cards[i] and g_player.lineups[self.line_type][1].cards[i] > 0 then
					for i,v in ipairs(g_tab('TAB_DuelCard', g_player.lineups[self.line_type][1].cards[i], 'u_Skill')) do
						if v[1] == 1 then
							g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", v[2], 'Icon')..'.png', self)
							Text_class_num:setString(g_tab("TAB_Skill", v[2], 'Level'))
							Image_class:show()
							Image_duel_bg:loadTexture("quality_bg_" .. g_tab("TAB_Skill", v[2], 'Quality') .. ".png",1)
						end
					end
					Image_duel_skill:show()
				else
					Image_duel_skill:hide()
				end
				Image_black:hide()
			else
				Image_duel_skill:hide()
				Image_black:show()
			end
		end
		self:addTouchEventListenerWithType(self.nodes.Panel_my_duel, function(sender)
			if not self:ishasHero() then
				g_openTips(g_getStrById(413))
				return
			end
			g_openDlgWithName('UIDuelCardSkill', nil, {linetype = self.line_type,_type = self._type,uiline = self})
		end)
	else
		self.nodes.Panel_my_duel:hide()
	end
end

--战斗决斗盘
function UILine:initFightDueldisk()
	if g_is_ios_check then
		self.nodes.Panel_enemy_duel:hide()
		self.nodes.Panel_my_duel:hide()
		return
	end
	self.isinitFightDueldisk = true
	self.dueldisk = {}
	local setduelslill = function(nodes, skill, level)
		-- dump(skill)
		for i=1,4 do
			local Panel_duel = g_seekWidgetByName(nodes, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(Panel_duel, 'Image_black')
			local Image_lock = g_seekWidgetByName(Panel_duel, 'Image_lock')
			local Text_last_num = g_seekWidgetByName(Panel_duel, 'Text_last_num')
			local Image_duel_skill = g_seekWidgetByName(Panel_duel, 'Image_duel_skill')
			local Panel_duel_use_effect = g_seekWidgetByName(Panel_duel, 'Panel_duel_use_effect')
			local Image_class = g_seekWidgetByName(Panel_duel, 'Image_class'):hide()
			local Text_class_num = g_seekWidgetByName(Panel_duel, 'Text_class_num')
			Panel_duel.skillid = nil
			Text_last_num:setString('')
			if level >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
				if skill[i] and skill[i] > 0 then
					Panel_duel.skillid = skill[i]
					g_loadTextureByCode(Image_duel_skill, 'res/icon/Skill/skill_'..g_tab("TAB_Skill", skill[i], 'Icon')..'.png', self)
					Image_duel_skill:show()
					Image_class:show()
					Text_class_num:setString(g_tab("TAB_Skill", skill[i], 'Level'))
				else
					Image_duel_skill:hide()
				end
				Image_lock:hide()
				Image_black:hide()
			else
				Image_lock:show()
				Image_black:show()
				Image_duel_skill:hide()
			end
		end
	end
	self.nodes.Panel_my_duel:hide()
	self.nodes.Panel_my_duel:setTouchEnabled(false)
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 6 then
			self.dueldisk.my = {}
			self.dueldisk.my.id = v.id
			self.dueldisk.my.dueldisk = Dueldisk:create({isFlipX = 1, fightUI = self, Image_help = self.nodes.Image_help_my, configid = v.configid, round = self.roundIndex })
			self.dueldisk.my.dueldisk:addTo(self.nodes.Image_help_my)
			setduelslill(self.nodes.Panel_my_duel, v.skill, v.level)
			self.nodes.Panel_my_duel:show()
		end
	end
	self.nodes.Panel_enemy_duel:hide()
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 6 then
			self.dueldisk.other = {}
			self.dueldisk.other.id = v.id
			self.dueldisk.other.dueldisk = Dueldisk:create({isFlipX = -1, fightUI = self, Image_help = self.nodes.Image_help_other, configid = v.configid, round = self.roundIndex })
			self.dueldisk.other.dueldisk:addTo(self.nodes.Image_help_other)
			setduelslill(self.nodes.Panel_enemy_duel, v.skill, v.level)
			self.nodes.Panel_enemy_duel:show()
		end
	end
end

function UILine:dueldiskSkilling(round, left)
	if g_is_ios_check then
		return
	end
	if not round and self.warriorType == 6 then
		local panel_duel = self.nodes.Panel_enemy_duel
		if left then
			panel_duel = self.nodes.Panel_my_duel
		end
		local skillindex
		for i=1,4 do
			local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
			local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
			local Panel_duel_use_effect = g_seekWidgetByName(my_duel, 'Panel_duel_use_effect')
			local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
			if my_duel.skillid and my_duel.skillid == self.nowActiondata.skillid then
				Panel_duel_use_effect:removeAllChildren()
			 	local effect  = GameEffect.createEffect(self,4,39,nil,function()
			 		Image_black:show()
			 		Text_last_num:setString('3')
			 	end)
			 	skillindex = i
		        effect:addTo(Panel_duel_use_effect)
		        effect:setPosition(Panel_duel_use_effect:getContentSize().width/2,Panel_duel_use_effect:getContentSize().height/2 )
	            effect:setAnimation(0,"animation",true)
				Image_black:hide()
				break
			end
		end
		if skillindex then
			for i=1,4 do
				local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
				local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
				local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
				Text_last_num:setString('')
				if my_duel.skillid then
					if i < skillindex then
						if i + (4 - skillindex) - 1 == 0 then
							Image_black:hide()
							Text_last_num:setString('')
						else
							Image_black:show()
							Text_last_num:setString(tostring(i + (4 - skillindex) - 1))
						end
					elseif i == 1 + skillindex then
						Image_black:hide()
						Text_last_num:setString('')
					elseif i > 1 + skillindex then
						if self.roundIndex <= 4 then
							Image_black:hide()
							Text_last_num:setString('')
						else
							Image_black:show()
							Text_last_num:setString(i-skillindex - 1)
						end
					end
				end
			end
		end
	end
	if round then
		for m,panel_duel in ipairs({self.nodes.Panel_my_duel, self.nodes.Panel_enemy_duel}) do
			local curindex = self.roundIndex % 4
			if curindex == 0 then
				curindex = 4
			end
			local skillindex = curindex
			local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..curindex)
			if my_duel.skillid then
			else
				for i=1,4 do
					local my_duel = g_seekWidgetByName(panel_duel, 'Panel_duel_'..i)
					local Image_black = g_seekWidgetByName(my_duel, 'Image_black')
					local Text_last_num = g_seekWidgetByName(my_duel, 'Text_last_num')
					Text_last_num:setString('')
					if my_duel.skillid then
						if i < skillindex then
							if i + (4 - skillindex) - 1 == 0 then
								Image_black:hide()
								Text_last_num:setString('')
							else
								Image_black:show()
								Text_last_num:setString(tostring(i + (4 - skillindex) - 1))
							end
						elseif i == 1 + skillindex then
							Image_black:hide()
							Text_last_num:setString('')
						elseif i > 1 + skillindex then
							if self.roundIndex <= 4 then
								Image_black:hide()
								Text_last_num:setString('')
							else
								Image_black:show()
								Text_last_num:setString(i-skillindex - 1)
							end
						end
					end
				end
			end
		end
	end
end

--战斗神器
function UILine:initFightWeapon()
	self.isinitFightWeapon = true
	local Panel_artifact = self.weapons[1]
	Panel_artifact.weapon = nil
	Panel_artifact:hide()
	local Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
	local Image_add_artfact = g_seekWidgetByName(Panel_artifact, 'Image_add_artfact')
	Panel_artifact_effect:removeAllChildren()
	for i,v in ipairs(self.battleData.atk.warrior) do
		if v.wtype == 2 then
			local weapon = Weapon:create({isFlipX = 1, fightUI = self, Panel_artifact = Panel_artifact, configid = v.configid, round = self.roundIndex, skinid = v.skinid })
			weapon:setPosition(Panel_artifact_effect:getContentSize().width/2,0)
			weapon:addTo(Panel_artifact_effect) 
			Panel_artifact_effect:setEnabled(false)
			Panel_artifact:show()
			Panel_artifact.weapon = weapon
			Panel_artifact.id = v.id
			Image_add_artfact:hide()
			isEquipWeapon = true
			break
		end
	end
	Panel_artifact = self.weapons[2]
	Panel_artifact.weapon = nil
	Panel_artifact:hide()
	Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
	Panel_artifact_effect:removeAllChildren()
	for i,v in ipairs(self.battleData.def.warrior) do
		if v.wtype == 2 then
			local weapon = Weapon:create({isFlipX = -1, fightUI = self, Panel_artifact = Panel_artifact, configid = v.configid, round = self.roundIndex, skinid = v.skinid })
			weapon:setPosition(Panel_artifact_effect:getContentSize().width/2,0)
			weapon:addTo(Panel_artifact_effect)
			Panel_artifact:show()
			Panel_artifact.weapon = weapon
			Panel_artifact.id = v.id
			isEquipWeapon = true
			break
		end
	end
	self:remReddot(self.nodes.Panel_artifact_my)
end

function UILine:getHelpLocationPos()
	if self.nodes.Panel_help_me_hero.initPos then
		return self.nodes.Panel_help_me_hero.initPos
	end
	return cc.p(self.nodes.Panel_help_me_hero:getPosition())
end

function UILine:initReliefer()
	local isHide = false
	if self._type == GameConst.FIGHT_TYPE_19000 then
		self.initreliefers = true
		self.nodes.Panel_help_activie:hide()
		if not ThreeWaysCache.battleData.SupportID then
			isHide = true
			self.isinitFightReliefer = true
		else
			-- self.lineups[self.line_index].relieferid = g_tab("TAB_StoneOceanSupport",ThreeWaysCache.battleData.SupportID,"Hero")*10000	
		end
	end		
	if  self._type == GameConst.FIGHT_TYPE_3001 or g_is_ios_check or self._type == GameConst.FIGHT_TYPE_17000 or table.indexOf(self.raceFightGround,self._type) or isHide  then
		self.initreliefers = true
		self.isRelieferOpen = false
		self.nodes.Button_help_tips:hide()
		self.nodes.Panel_help_activie:hide()
		self.nodes.Panel_help_me_effect:hide()
		self.nodes.Panel_help_me_hero:hide()
		self.nodes.Panel_artifact_my.initPos = cc.p(self.nodes.Panel_artifact_my:getPosition())
		self.nodes.Panel_artifact_enemies.initPos = cc.p(self.nodes.Panel_artifact_enemies:getPosition())
		self.nodes.Panel_support.initPos = cc.p(self.nodes.Panel_support:getPosition())
		return
	end
	if not self.isinitFightReliefer then
		--援军位
		self.initreliefers = true
		self.isRelieferOpen = MissionCache.isRelieferOpen() or (self._type == GameConst.FIGHT_TYPE_10002) 
		
		if not self.nodes.Panel_help_me_hero.initPos then
			self.nodes.Panel_help_me_hero.index = 0
			self.nodes.Panel_help_me_hero.initPos = cc.p(self.nodes.Panel_help_me_hero:getPosition())
			self.nodes.Panel_help_me_hero.initLocalZOrder = 0
			self.nodes.Panel_help_me_effect.initPos = cc.p(self.nodes.Panel_help_me_effect:getPosition())
			self.nodes.Panel_help_other_hero.initPos = cc.p(self.nodes.Panel_help_other_hero:getPosition())
			self.nodes.Panel_help_other_effect.initPos = cc.p(self.nodes.Panel_help_other_effect:getPosition())
			self.nodes.Panel_artifact_my.initPos = cc.p(self.nodes.Panel_artifact_my:getPosition())
			self.nodes.Panel_artifact_enemies.initPos = cc.p(self.nodes.Panel_artifact_enemies:getPosition())
			self.nodes.Panel_support.initPos = cc.p(self.nodes.Panel_support:getPosition())
		end
		self:remReddot(self.nodes.Panel_help_me_effect)
		self.nodes.Button_help_tips:setZOrder(99)
		self:addTouchEventListenerWithType(self.nodes.Button_help_tips, function()
			-- g_openDlgWithName("UIRule",nil,{70})
			g_openDlgWithName("UIMyHeroHelpUp")
		end)
		local clearNodes = {self.nodes.Panel_help_me_effect, self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_effect, self.nodes.Panel_help_other_hero}
		for i,v in ipairs(clearNodes) do
			v.light = nil
			v.effect = nil
			v:hide()
			v:stopAllActions()
			v:removeAllChildren()
		end
		local RelieferArr = {}
		table.insert(RelieferArr, {
			relieferid = self.lineups[self.line_index].relieferid,
			Panel_help_me_effect = self.nodes.Panel_help_me_effect,
			Panel_help_me_hero = self.nodes.Panel_help_me_hero,
			isFlipX = 1,
			star = supportVehicleCache.info.reform_level
		})
		if self._type == GameConst.FIGHT_TYPE_10002 and self._args.fightin then
			local delline = CompetitionCache.RivalInfo.lineup[self.line_index]
			local relieferid = 0
			if delline and delline.reliefer > 0 then
				relieferid = 10000 * delline.reliefer + CompetitionCache.getMyRank(CompetitionCache.RivalInfo.info.score) 
			end
			table.insert(RelieferArr, {
				relieferid = relieferid,
				Panel_help_me_effect = self.nodes.Panel_help_other_effect,
				Panel_help_me_hero = self.nodes.Panel_help_other_hero,
				isFlipX = -1,
				star = 0
			})
			self.Button_formation.initPos = self.Button_formation.initPos or cc.p(self.Button_formation:getPosition())
			if self._type == GameConst.FIGHT_TYPE_10002 then
				self.Button_formation:setPositionX(self.Button_formation.initPos.x - 120)
			end
		end
		-- if self._type == GameConst.FIGHT_TYPE_19000 and ThreeWaysCache.battleData.SupportID  then
		-- 	local relieferid = 0
		-- 	-- if delline and delline.reliefer > 0 then
		-- 		relieferid = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
		-- 	-- end
		-- 	RelieferArr[1].relieferid = relieferid
		-- 	-- table.insert(RelieferArr, {
		-- 	-- 	relieferid = relieferid,
		-- 	-- 	Panel_help_me_effect = self.nodes.Panel_help_other_effect,
		-- 	-- 	Panel_help_me_hero = self.nodes.Panel_help_other_hero,
		-- 	-- 	isFlipX = -1,
		-- 	-- 	star = 0
		-- 	-- })
		-- 	self.Button_formation.initPos = self.Button_formation.initPos or cc.p(self.Button_formation:getPosition())
		-- 	if self._type == GameConst.FIGHT_TYPE_10002 then
		-- 		self.Button_formation:setPositionX(self.Button_formation.initPos.x - 120)
		-- 	end
		-- end

		if self._type == GameConst.FIGHT_TYPE_3002 and self._args.levelData and self._args.levelData.reliefer and self._args.levelData.reliefer.configid then
			local delline = self._args.levelData.reliefer
			local relieferid = 0
			if delline and delline.configid > 0 then
				relieferid = delline.id
			end
			table.insert(RelieferArr, {
				relieferid = relieferid,
				Panel_help_me_effect = self.nodes.Panel_help_other_effect,
				Panel_help_me_hero = self.nodes.Panel_help_other_hero,
				isFlipX = -1,
				star = self._args.levelData.support.star
			})
			self.Button_formation.initPos = self.Button_formation.initPos or cc.p(self.Button_formation:getPosition())

		end
		local setRelieferModel = function(relieferid, Panel_help_me_effect, Panel_help_me_hero, isFlipX,star)
			if not star then
				star = 0
			end	
			local data = supportVehicleCache.getSupportVehicleReformLv(star)
			if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
				data = supportVehicleCache.getSupportVehicleReformLv(0)
			end
			--supportVehicleCache.info.reform_level
			local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
			-- local effect = GameEffect.createEffect(self,4,160,nil,nil,false,true)
			effect:setPosition(cc.p(Panel_help_me_effect:getContentSize().width/2,0))
			effect:addTo(Panel_help_me_effect)
			effect:setScaleY(0.3)
			effect:setScaleX(0.3 * isFlipX)
			Panel_help_me_effect.effect = effect
			Panel_help_me_effect:show()
			local location = Panel_help_me_hero
			location.hero = nil
			location.heroid = 0
			location.id = 0
			if self.isRelieferOpen then
				if relieferid > 0 then --开启且上阵援军
					local relieferdata = HeroCache.getHeroInfo(relieferid, self._type)
					if self._type == GameConst.FIGHT_TYPE_3001 then
						if self._args.leasehero ~= nil and self._args.leasehero.id == self.lineups[self.line_index].relieferid then
							relieferdata = self._args.leasehero
						end
					elseif self._type == GameConst.FIGHT_TYPE_3002 then
						if isFlipX == 1 then
							relieferdata = ConquerCache.getHeroInfo(self.lineups[self.line_index].relieferid)
						end
						if self._args.levelData and self._args.levelData.reliefer and self._args.levelData.reliefer.configid and isFlipX == -1 then
							relieferdata = self._args.levelData.reliefer
						end
					elseif self._type == GameConst.FIGHT_TYPE_19000 then
						if not relieferdata then
							if not hero then
					        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
							    relieferdata = HeroCache.getHeroInfo(heroId, self._type,true)
							end
						end
					end
					dump(relieferdata)
					location:removeAllChildren()
					local hero = Hero:create({reinforcement = 1, heroData = relieferdata,isFlipX = isFlipX,parentPos = cc.p(location:getPosition()),initOrder = 100,fightUI = self})
					hero:setPosition(location:getContentSize().width/2,0)
					hero:addTo(location)
					if g_tab("TAB_Hero", relieferdata.configid, 'SpecialCase') == 1 then
						hero:helperholdon()
					end
					hero:initFightData({max_hp = 100,curr_hp = 100,level = relieferdata.lv})
					hero:hidePanelTitle()
					location.hero = hero
					location.heroid = relieferid
					location.id = relieferid
					Panel_help_me_hero:setOpacity(0)
					if not self.relieFrist then
						self.relieFrist = true
						Panel_help_me_hero:setPositionY(display.height)
					end
					Panel_help_me_hero:show()
					Panel_help_me_hero:runAction(
						cc.Spawn:create(
							cc.MoveTo:create(0.2, Panel_help_me_hero.initPos),
							cc.FadeIn:create(0.2)
						)
					)
				else
					local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level or 0)
					if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 or GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_2004 then
						data = supportVehicleCache.getSupportVehicleReformLv(0)
					end
					local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
					-- local effect = GameEffect.createEffect(self,4,160,nil,nil,false,true)
					effect:setPosition(cc.p(Panel_help_me_effect:getContentSize().width/2,0))
					effect:setAnimation(0,"light",true)
					effect:addTo(Panel_help_me_effect)
					effect:setScale(0.5)
					Panel_help_me_effect.light = effect
					Panel_help_me_hero:show()
				end
				Panel_help_me_effect:setPosition(Panel_help_me_effect.initPos)
				Panel_help_me_effect.effect:setAnimation(0, "holdon", true)
				-- Panel_help_me_effect.effect:setScale(0.4)
				Panel_help_me_effect.effect:setScaleY(0.29)
				Panel_help_me_effect.effect:setScaleX(0.29 * isFlipX)
				if isFlipX == 1 then
					Panel_help_me_hero:addTouchEventListener(handler(self,self.touchHeroPanels))
					self.nodes.Panel_help_activie:hide()
				end
				for i,v in ipairs({Panel_help_me_effect, Panel_help_me_hero}) do
					local MoveBy = cc.MoveBy:create(0.6, cc.p(0,-7))
					local CallFunc = cc.CallFunc:create(function ()
						local RepeatForever = cc.RepeatForever:create(
							cc.Sequence:create(
								cc.MoveBy:create(1.2, cc.p(0,14)),
								cc.MoveBy:create(1.2, cc.p(0,-14))
							)
						)
						v:runAction(RepeatForever)
					end)
					v:runAction(cc.Sequence:create(MoveBy, CallFunc))
				end
			else
				effect:setAnimation(0, "black", true)
				effect:setScaleY(0.29)
				effect:setScaleX(0.29 * isFlipX)
				local sketch = GameEffect.createEffect(self,3,100000,nil,nil,false,true)
				sketch:setPosition(cc.p(self.nodes.Panel_help_me_hero:getContentSize().width/2,0))
				sketch:setAnimation(0,"holdon",true)
				sketch:addTo(self.nodes.Panel_help_me_hero)
				sketch:setScale(0.3)
				self.nodes.Panel_help_me_hero:show()
				self:addTouchEventListenerWithType(self.nodes.Panel_help_me_hero, function()
					g_openDlgWithName("UIHelpTask")
				end)
				self:addTouchEventListenerWithType(self.nodes.Panel_help_me_effect, function()
					if not self.nodes.Panel_help_me_effect.light  then
						g_openDlgWithName("UIHelpTask")
					end
				end)
				self.nodes.Panel_help_activie:show()
			end
		end
		self.nodes.Button_help_tips:hide()
		self.nodes.Panel_help_activie:hide()
		if g_player.lv >= g_tab("TAB_Source",114,"NeedPlayerLv") or self._type == GameConst.FIGHT_TYPE_10002 then
			for i,v in ipairs(RelieferArr) do
				setRelieferModel(v.relieferid, v.Panel_help_me_effect, v.Panel_help_me_hero, v.isFlipX,v.star)
			end
			self.nodes.Button_help_tips:show()
			if table.indexOf(self.raceFightGround,self._type) then
				self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my.initPos.x)
			else	
				self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my.initPos.x + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
			end	
			-- self.nodes.Panel_support:setPositionX(self.nodes.Panel_support.initPos.x + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
		end
		-- if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_19000 then
		-- else
			self:addReddot(self.__cname, self.nodes.Panel_help_me_hero, 10, -85, MissionCache.reddotRelieferTask, 1)
			self:showReddot()
		-- end
	end
end

function UILine:initFightReliefer()
	self.isinitFightReliefer = true
	local atkwarrior = nil
	local defwarrior = nil
	local atkMac = nil
	local defMac = nil
	self.atkMacStar = nil
	self.defMacStar = nil
	if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 or self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_2004 then
		self.atkMacStar = 0
		self.defMacStar = 0
	end	
	if self._type == GameConst.FIGHT_TYPE_19000 then
		if not ThreeWaysCache.battleData.SupportID then
			return
		end
	end
	if self.battleData and self.lastRoundIndex then
		local atkcosterid = {}
		for i,v in ipairs(self.battleData.atk.warrior) do
			table.insert(atkcosterid, v.id)
		end
		for i,v in ipairs(self.battleData.round[self.lastRoundIndex].warrior) do
			if v.wtype == 5 and v.position == 0 then
				if table.indexOf(atkcosterid, v.id) then
					atkwarrior = v
				else
					defwarrior = v
				end

			end
			if v.wtype == 7  then
				if table.indexOf(atkcosterid, v.id) then
					atkMac = v
					self.atkMacStar = v.star
				else
					defMac = v
					self.defMacStar = v.star
				end
			end
		end
	else
		for i,v in ipairs(self.battleData.atk.warrior) do
			if v.wtype == 5 then
				atkwarrior = v
			end
			print("v.wtype",v.wtype)
			if v.wtype == 7 then
				atkMac = v
			end
		end
		for i,v in ipairs(self.battleData.def.warrior) do
			if v.wtype == 5 then
				defwarrior = v
				self.atkMacStar = v.star
			end
			print("v.wtype",v.wtype)
			if v.wtype == 7 then
				defMac = v
				self.defMacStar = v.star
			end
		end
	end
	local clearNodesFunc = function(clearNodes)
		for i,v in ipairs(clearNodes) do
			v:hide()
			v:stopAllActions()
			v:removeAllChildren()
			v.effect = nil
		end
	end
	if atkMac then
		self.atkMacStar = atkMac.star
	end	
	if defMac then
		self.defMacStar = defMac.star
	end
	-- 进入战场
	local setfightModel = function(Panel_hero, isFlipX, warrior, Panel_effect,macData)
		Panel_hero:removeAllChildren()
		if warrior then
			local hero = Hero:create({heroData = warrior,isFlipX = isFlipX,parentPos = cc.p(Panel_hero:getPosition()),initOrder = 0,fightUI = self})
			hero:setPosition(Panel_hero:getContentSize().width/2,0)
			hero:addTo(Panel_hero)
			Panel_hero.hero = hero
			Panel_hero.id = warrior.id
			hero:initFightData({max_hp = warrior.max_hp,curr_hp = warrior.curr_hp,level = warrior.lv,configid = warrior.configid, position = 0})
			hero:hidePanelTitle()
			if g_tab("TAB_Hero", warrior.configid, 'SpecialCase') == 1 then
				hero:helperholdon()
			end
			Panel_hero:setTouchEnabled(false)
			Panel_hero:show()
			Panel_hero:setPosition(Panel_hero.initPos)
			Panel_hero.initLocalZOrder = 0
		end	
		-- dump(macData)
		if macData or (self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 or self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_2004) then
			if table.indexOf(self.raceFightGround,self._type) then
				return
			end	
			local data = nil
			if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
				data = supportVehicleCache.getSupportVehicleReformLv(0)
			else
				data = supportVehicleCache.getSupportVehicleReformLv(macData.star)	
			end
			-- dump(data)
			local GameEffect = GameEffect.createEffect(self,4,data.ModelID,nil,function(event)
				if event.animation == 'out' then
					self:delayFunc(function()
						Panel_effect.effect = nil
						Panel_effect:hide()
						Panel_effect:removeAllChildren()
					end)
				end
			end,false,true)
			GameEffect:setPosition(cc.p(Panel_effect:getContentSize().width/2,0))
			GameEffect:setAnimation(0,"holdon",true)
			GameEffect:addTo(Panel_effect)
			GameEffect:setScaleX(0.4 * isFlipX)
			GameEffect:setScaleY(0.4)
			Panel_effect:setTouchEnabled(false)
			Panel_effect:show()
			Panel_effect:setPosition(Panel_effect.initPos)
			Panel_effect.effect = GameEffect
			
		end	
		for i,v in ipairs({Panel_effect, Panel_hero}) do
			v:setScale(1)
			local MoveBy = cc.MoveBy:create(0.3, cc.p(0,-7))
			local CallFunc = cc.CallFunc:create(function ()
				local RepeatForever = cc.RepeatForever:create(
					cc.Sequence:create(
						cc.MoveBy:create(0.6, cc.p(0,14)),
						cc.MoveBy:create(0.6, cc.p(0,-14))
					)
				)
				v:runAction(RepeatForever)
			end)
			v:runAction(cc.Sequence:create(MoveBy, CallFunc))
			local ScaleBy = cc.ScaleBy:create(0.80, 0.90)
			v:runAction(ScaleBy)
		end
	end
	self.nodes.Button_help_tips:hide()
	self.nodes.Panel_help_activie:hide()
	if atkwarrior or atkMac then
		clearNodesFunc({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_me_effect})
		setfightModel(self.nodes.Panel_help_me_hero, 1, atkwarrior, self.nodes.Panel_help_me_effect,atkMac)
		if table.indexOf(self.raceFightGround,self._type) then
			self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my.initPos.x )
		else
			self.nodes.Panel_artifact_my:setPositionX(self.nodes.Panel_artifact_my.initPos.x + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
		end
		self.nodes.Panel_support:setPositionX(self.nodes.Panel_support.initPos.x + self.nodes.Panel_help_me_hero:getContentSize().width + 50)
		if self.nodes.Panel_help_me_effect.effect and not atkwarrior then
			self:remReddot(self.nodes.Panel_help_me_hero)
			self.nodes.Panel_help_me_hero:hide()
			self.nodes.Panel_help_me_hero:removeAllChildren()
			for i,v in ipairs({self.nodes.Panel_help_me_effect, self.nodes.Panel_help_me_hero}) do
				v:stopAllActions()
			end
			self.nodes.Panel_help_me_effect:runAction(
				cc.Sequence:create(
					cc.MoveTo:create(0.5, cc.p(-100, self.nodes.Panel_help_me_effect.initPos.y)),
					cc.CallFunc:create(function ()
						self.nodes.Panel_help_me_effect.effect = nil
						self.nodes.Panel_help_me_effect:hide()
						self.nodes.Panel_help_me_effect:removeAllChildren()
					end)
				)
			)
		end	
	else
		clearNodesFunc({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_me_effect})
	end
	if defwarrior or defMac then
		if table.indexOf(self.raceFightGround,self._type) then
			-- self.nodes.Panel_artifact_enemies:setPositionX(self.nodes.Panel_artifact_enemies.initPos.x )
		else
			self.nodes.Panel_artifact_enemies:setPositionX(self.nodes.Panel_artifact_enemies.initPos.x - 50)
		end
		clearNodesFunc({self.nodes.Panel_help_other_hero, self.nodes.Panel_help_other_effect})
		setfightModel(self.nodes.Panel_help_other_hero, -1, defwarrior, self.nodes.Panel_help_other_effect,defMac)

		if self.nodes.Panel_help_other_effect.effect and not defwarrior  then
			self.nodes.Panel_help_other_hero:hide()
			self.nodes.Panel_help_other_hero:removeAllChildren()
			for i,v in ipairs({self.nodes.Panel_help_other_effect, self.nodes.Panel_help_other_hero}) do
				v:stopAllActions()
			end
			self.nodes.Panel_help_other_effect:runAction(
				cc.Sequence:create(
					cc.MoveTo:create(0.5, cc.p(display.width+100, self.nodes.Panel_help_other_effect.initPos.y)),
					cc.CallFunc:create(function ()
						self.nodes.Panel_help_other_effect.effect = nil
						self.nodes.Panel_help_other_effect:hide()
						self.nodes.Panel_help_other_effect:removeAllChildren()
					end)
				)
			)
		end	
	else
		clearNodesFunc({self.nodes.Panel_help_other_hero, self.nodes.Panel_help_other_effect})
	end
end

function UILine:setWeaponRound()
	if self._changeround ~= self.roundIndex then
		self._changeround = self.roundIndex
		for i=1,2 do
			if self.weapons[i].weapon then
				self.weapons[i].weapon:setRound(self.roundIndex)
			end

		end
		local num = {3,4,1,2}
		local helps = {self.nodes.Image_help_my, self.nodes.Image_help_other}
		for i,v in ipairs(helps) do
			if v:isVisible() then
				local circle = (self.roundIndex % 4)
				if circle == 0 then
					circle = 4
				end
				local nums = num[circle]
				-- if circle == 1 then
				-- 	nums = 4
				-- else
				-- 	nums = circle - 1
				-- end

				for j=1,4 do
					if j <= nums then
						g_seekWidgetByName(v, 'Image_help_anger_'..j):show()
					else
						g_seekWidgetByName(v, 'Image_help_anger_'..j):hide()
					end
				end
			end
		end
		for i,v in ipairs(self.battleData.round[self.roundIndex].warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v, self.roundIndex)
			end
		end
		self:dueldiskSkilling(true)
	end
end

--改变战斗速度
function UILine:changeSpeed( ... )
	if self.playSpeed == 1 then
		if g_player.lv < g_tab('TAB_GlobleValue', 10149, 'Value') and g_player.vipLv < g_tab('TAB_GlobleValue', 10150, 'Value') then
			return g_openTips(string.format(g_getStrById(2163), g_tab('TAB_GlobleValue', 10149, 'Value'), g_tab('TAB_GlobleValue', 10150, 'Value')))
		end
		self.playSpeed = 3
	else
		self.playSpeed = 1
	end
	if self.playSpeed == 1 then
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			if g_language == 'en' then
				self.Text_ff:setString('X1 '..g_getStrById(3226))
			elseif g_language == 'fr' or g_language == 'gr' then
				self.Text_ff:setString('X1')
			end
		else
			self.Text_ff:setString(g_getStrById(764))
		end
	else
		self.Text_ff:setString(g_getStrById(1790))
	end
	GameUserDefault.setString(g_player.id.."fight_speed",tostring(self.playSpeed))
end

--大招飘字
function UILine:showBigSkillAction()
	local name = g_tab("TAB_Skill",self.nowSkillId,"s_Name")
	local _type = g_tab("TAB_Skill",self.nowSkillId,"Type")
	local Icon = g_tab("TAB_Skill",self.nowSkillId,"Icon")
	if _type ~= 2 then
		return
	end

	if self.warriorType == 2 then --神器
		local round = self.battleData.round[self.roundIndex]
		if round and round.warrior then
			for i,warrior in ipairs(round.warrior) do
				if warrior.id == self.nowActiondata.costerid then
					if warrior.skinid > 0 then
						local IconMini = g_tab("TAB_ArtifactTrans", warrior.skinid).IconMini
						if IconMini then
							name = g_tab("TAB_ArtifactTrans", warrior.skinid).s_TransName
							g_loadTextureByCode(self.Image_skill_icon,"res/icon/Magic/magic_"..IconMini..".png",self)
						end
					else
						local artifact =g_tab("TAB_Artifact", warrior.configid)
						if artifact and artifact.Icon then
							g_loadTextureByCode(self.Image_skill_icon,"res/icon/Magic/magic_"..artifact.Icon..".png",self)	
						end
					end
					break
				end
			end
		end
	elseif self.warriorType == 3 then --美人
		local round = self.battleData.round[self.roundIndex]
		if round and round.warrior then
			for i,warrior in ipairs(round.warrior) do
				if warrior.id == self.nowActiondata.costerid then
					g_loadTextureByCode(self.Image_skill_icon,"res/icon/Support/support_head_"..g_tab('TAB_Hearten', warrior.configid, 'Icon')..".png",self)
					break
				end
			end
		end
	elseif self.warriorType == 6 then --决斗盘
		local localcard = g_tab('TAB_DuelCard', g_tab('TAB_EffectPerfor', self.PerforID, 'CardId'))
		g_loadTextureByCode(self.Image_skill_icon,'res/icon/UIDuelCard/duelcard_role_'..g_tab('TAB_Item', localcard.Item, 'Icon')..'.png', self)
	else
		local Icon = nil
		local heroPosition = self.nowActiondata.position
		local hero = self.Panel_heros[heroPosition].hero
		local round = self.battleData.round[self.roundIndex]
		for i,warrior in ipairs(round.warrior) do
			if warrior.id == self.nowActiondata.costerid then
				if warrior.wtype == 4 then
					Icon = g_tab("TAB_Monster",hero.heroData.configid,"Icon")
					if table.indexOf(self.raceFightGround,self._type) then
						Icon = g_tab("TAB_MonsterEX",hero.heroData.configid,"Icon")
					elseif self._type == GameConst.FIGHT_TYPE_19000 then
						Icon = g_tab("TAB_MonsterEX",hero.heroData.configid,"Icon")
					elseif self._type == GameConst.FIGHT_TYPE_5006 then
						Icon = g_tab("TAB_MonsterEX",hero.heroData.configid,"Icon")
					end	
				else
					local baseinfo = LocalData.getHeroBaseInfo(hero.heroData.configid,hero.heroData.star)
					if not baseinfo then
						print('hero.heroData.configid,hero.heroData.star', hero.heroData.configid, hero.heroData.star)
					else
						Icon = baseinfo.Icon
					end
					if hero.heroData.skinid and hero.heroData.skinid > 0 then
						Icon = Icon..g_tab("TAB_Skin", hero.heroData.skinid, 's_ModelId')
					end
				end
			end
		end
		
		if Icon then
			g_loadTextureByCode(self.Image_skill_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
		end
	end

	self.Panel_skill_show:show()
	local effect = GameEffect.createEffect(self,4,24)
	
	effect:setPosition(self.Panel_skill_stat_effect:getContentSize().width/2,self.Panel_skill_stat_effect:getContentSize().height/2)
	
	self.Text_skill_show_name:setString(name)
	effect:addTo(self.Panel_skill_stat_effect)
	local heroPosition = self.nowActiondata.position
	if heroPosition <= 9 then
		effect:setAnimation(0,"blue",false)
	else
		effect:setAnimation(0,"red",false)
	end
	
	local moveAction = cc.MoveTo:create(0.2,self.Text_skill_show_name.initPos)
	local fadeAction = cc.FadeIn:create(0.2)
	self.Text_skill_show_name:setPosition(self.Text_skill_show_name.initPos.x + 100,self.Text_skill_show_name.initPos.y)
	self.Text_skill_show_name:setOpacity(0)
	local spa = cc.Spawn:create(moveAction,fadeAction)
	local actionEnd = cc.CallFunc:create(function ( ... )
		self.Panel_skill_show:hide()
	end)
	local delaytime = cc.DelayTime:create(0.5)
	local seq = cc.Sequence:create(spa,delaytime,actionEnd)
	self.Text_skill_show_name:runAction(seq)

	local moveAction = cc.MoveTo:create(0.2,self.Image_skill_icon.initPos)
	local fadeAction = cc.FadeIn:create(0.2)
	self.Image_skill_icon:setPosition(self.Image_skill_icon.initPos.x + 100,self.Image_skill_icon.initPos.y)
	self.Image_skill_icon:setOpacity(0)
	local spa = cc.Spawn:create(moveAction,fadeAction)
	local actionEnd = cc.CallFunc:create(function ( ... )
		self.Panel_skill_show:hide()
	end)
	local delaytime = cc.DelayTime:create(0.5)
	local seq = cc.Sequence:create(spa,delaytime,actionEnd)
	self.Image_skill_icon:runAction(seq)

end

--查看buff
function UILine:showBuff( ... )
	g_openDlgWithName('UIBuff', nil, {
		battleData = self.battleData, 
		leftName = self.nodes.Text_myname:getString(), 
		rightName = self.nodes.Text_foename:getString(),
		roundIndex = self.roundIndex or 1,
		fireIndex = self.fireindex or 1,
		actionIndex = self.actionindex or 1,
		_monsterInsts = self._monsterInsts
	})
end

--战斗结束了 打开胜利或者失败
function UILine:openFightEndUI()
	if g_is_ios_check then
		return
	end
	if self._type == GameConst.FIGHT_TYPE_1001  or 
		self._type == GameConst.FIGHT_TYPE_2000 or 
		self._type == GameConst.FIGHT_TYPE_2003 or 
		self._type == GameConst.FIGHT_TYPE_2001 or
		self._type == GameConst.FIGHT_TYPE_5002 or 
		self._type == GameConst.FIGHT_TYPE_3000 or
		self._type == GameConst.FIGHT_TYPE_6001 or 
		self._type == GameConst.FIGHT_TYPE_3003 or 
		self._type == GameConst.FIGHT_TYPE_100 or 
		self._type == GameConst.FIGHT_TYPE_4002 or 
		self._type == GameConst.FIGHT_TYPE_2002 or 
		self._type == GameConst.FIGHT_TYPE_14001 or 
		self._type == GameConst.FIGHT_TYPE_19000 or
		table.indexOf(self.raceFightGround,self._type) or
		self._type == GameConst.FIGHT_TYPE_3002 then
		local fight_des = ''
		if self.battleData.fight_des then
			fight_des = self.battleData.fight_des
		else
			if self._type == GameConst.FIGHT_TYPE_1001 then
				fight_des = string.format(g_getStrById(179),g_getStrById(309))
			elseif self._type == GameConst.FIGHT_TYPE_2003 then
				fight_des = g_tab("TAB_HunterTrial",PlayerCache.htrialRecord.floor,"s_Name")
			elseif self._type == GameConst.FIGHT_TYPE_2000 then
				fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360),g_player.tower_process))
			elseif table.indexOf(self.raceFightGround,self._type) then
				fight_des = string.format(g_getStrById(179),g_raceTower[self._args.race].s_Name)	
			elseif self._type == GameConst.FIGHT_TYPE_2001 then
				fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360),TowerPurgatoryCache.curlayer+1))
			elseif self._type == GameConst.FIGHT_TYPE_3000 then
				fight_des = string.format(g_getStrById(179),LocalData.instanceData[self.instancetype][self.difficulty].s_Name)
			elseif self._type == GameConst.FIGHT_TYPE_6001 then
				fight_des = string.format(g_getStrById(179),LocalData.chaosData[self.race][self.level].s_Name)
			elseif self._type == GameConst.FIGHT_TYPE_3003 then
				fight_des = g_tab('TAB_Temple', self._args.args.pos,'s_DefName')
			elseif self._type == GameConst.FIGHT_TYPE_8000 then
				fight_des = self._args.rightname
			elseif self._type == GameConst.FIGHT_TYPE_10001 then		--神器活动挑战
				fight_des = self._args.rightname
			elseif self._type == GameConst.FIGHT_TYPE_3002 and not self.planewar_auto then
				fight_des = string.format(g_getStrById(179),self.planewar_rightname)
			elseif self._type == GameConst.FIGHT_TYPE_4002 then
				fight_des = self.battleData.def.name
			elseif self._type == GameConst.FIGHT_TYPE_14001 then		--远征
				fight_des = self._args.rightName
			elseif self._type == GameConst.FIGHT_TYPE_19000 then  --石之海
				fight_des = self.battleData.def.name	
			end

		end
		fight_des = string.format(g_getStrById(179),g_tab("TAB_Arrang",self.line_type,"s_Explain"))
		local openclass = ''
		local args = {
			fight_type = self._type,
			battleData = self.battleData,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = self.rightName,
			appearanceData = self.appearanceData,
			fightdata = self._args.fightdata,
			position = self.planewar_position,
			planewar_g_type = self._args.g_type,
			syslink = self._args.syslink
		}
		if self._type == GameConst.FIGHT_TYPE_3002 and not self.planewar_auto then
		end
		if self._type == GameConst.FIGHT_TYPE_2002 then
			args.leftName = self.leftName
		end
		if self.battleData.returncode == 1 then -- 胜利
			if self._type == GameConst.FIGHT_TYPE_2000  then
				openclass = "UITowerEnd"
			elseif table.indexOf(self.raceFightGround,self._type) then
				if  table.indexOf(self.raceFightGround,self._type) and g_manager:find("UITowerRun") then
					return
				end
				openclass = "UIRaceTowerEnd"
				args.award = self.award
				args.layer = g_raceTower[self._args.race].id
				args.raceTower = table.clone(g_raceTower[self._args.race])
				g_openDlgWithName(openclass,nil,args)
				print(debug.traceback())
				return 
			elseif self._type == GameConst.FIGHT_TYPE_2001 then
				args.award = self.award
				args.startype = self.startype
				args.layer = self._args.layer
				openclass = "UITowerPurWin"
			elseif self._type == GameConst.FIGHT_TYPE_4002 then
				openclass = "UIGuildWarWin"
			elseif self._type == GameConst.FIGHT_TYPE_5000 then
				openclass = "UIArenaEnd"
			elseif self._type == GameConst.FIGHT_TYPE_13001 then  --至尊段位赛
				openclass = "UISupremeFightWin"		
			elseif self._type == GameConst.FIGHT_TYPE_5002 then	
				args.award = self._args.award
				openclass = "UIMartialArtsWin"
			elseif self._type == GameConst.FIGHT_TYPE_14001 then	
				openclass = "UIExpedWin"
			elseif self._type == GameConst.FIGHT_TYPE_19000 then
				openclass = "UIThreeWaysWin"
			else
				openclass = "UIWin"
				print("UIWIN========================================================================================")
			end
		else
			if self._type == GameConst.FIGHT_TYPE_4002 then
				args = self.award
				openclass = "UIReward"
			elseif self._type == GameConst.FIGHT_TYPE_5000 then
				openclass = "UIArenaEnd"
			elseif self._type == GameConst.FIGHT_TYPE_13001 then  --至尊段位赛
				openclass = "UISupremeFightWin"			
			elseif self._type == GameConst.FIGHT_TYPE_5002 then	
				-- args = self.award
				args.award = self._args.award
				openclass = "UIMartialArtsWin"	
			else
				print("UILose========================================================================================")

				openclass = "UILose"	
			end
			
		end
		if (self._type == GameConst.FIGHT_TYPE_2000 or self._type == GameConst.FIGHT_TYPE_2001) and g_manager:find('UITowerRun') then --怪物逃跑了
			return
		end
		if args.syslink and args.syslink == 'dueldisk' then
			if self.battleData.returncode == 1 then
				openclass = "UIWin"
			else
				openclass = "UILose"
			end
		end
		if openclass == "UIWin" or openclass == "UILose" then
			if openclass == "UILose" and (g_manager:find("UIWeakGuide") or g_manager:find("UIGuide")) then
			else
				-- dump(args)
				print(g_player.name)
				g_openDlgWithNameMore(openclass,nil,args)
			end
		else
			g_openDlgWithName(openclass,nil,args)
		end
	elseif self._type == GameConst.FIGHT_TYPE_4000 then 	--公会副本
		g_openDlgWithName("UIGuildCopiesEnd", nil, {battleData = self.battleData, notes = self.battleData.notes, award = self.award, leveleid = self.guild.leveleid})
	elseif self._type == GameConst.FIGHT_TYPE_3001 then	 	--无尽试炼
		if self.award and #self.award > 0 then
			g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = self.battleData.notes, award = self.award})
		else
			g_openDlgWithName('UIAdventureTrial', DlgManager._view)
		end
	elseif self._type == GameConst.FIGHT_TYPE_5000 then	 	--竞技场
		g_openDlgWithName("UIArenaEnd", nil, {
			fight_type = self._type,
			battleData = self.battleData,
			win = self.battleData.returncode,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = self.battleData.def.name
		})
	elseif self._type == GameConst.FIGHT_TYPE_13001 then  --至尊段位赛
		g_openDlgWithName("UISupremeFightWin", nil, {
			fight_type = self._type,
			battleData = self.battleData,
			win = self.battleData.returncode,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = self.battleData.def.name
		})		
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		if self.result == 1 then
			-- dump(DuelkingCache.ispasslevel(self._args.curLevel))
			print(self.complete)
			if self.complete == 1 then
				g_openDlgWithName("UIDuelKingdomWin", nil, {
				fight_type = self._type,
				battleData = self.battleData,
				win = self.battleData.returncode,
				award = self.award,
				score = self.score,
				death  = self.death,
			    round = self.round,
				result = self.result,
				curLevel = self._args.curLevel,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.battleData.def.name
			})
			else
				g_openDlgWithName("UIDuelKingWin", nil, {
				fight_type = self._type,
				battleData = self.battleData,
				win = self.battleData.returncode,
				award = self.award,
				score = self.score,
				death  = self.death,
				curLevel = self._args.curLevel,
			    round = self.round,
				result = self.result,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.battleData.def.name
			})
			end
		else
			g_openDlgWithName("UIDuelKingLose", nil, {
				fight_type = self._type,
				battleData = self.battleData,
				win = self.battleData.returncode,
				award = self.award,
				curIndex = self._args.curIndex,
				death  = self.death,
			    round = self.round,
			    score = self.score,
			    curLevel = self._args.curLevel,
			    result = self.result,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.battleData.def.name
			})
		end
	elseif self._type == GameConst.FIGHT_TYPE_5004 then
		if self._args.islookVideo then
			return
		end
		g_openDlgWithName("UISupremacyFight", DlgManager._ui, {
			fight_type = self._type,
			battleData = self._args.datalist,
			win = self.battleData.returncode,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rivaldata = self._args.changeRivaldata,
			rightName = self.battleData.def.name,
			heroData = self._args.heroData,
		})	
	elseif self._type == GameConst.FIGHT_TYPE_5006 then
		if self._args.islookVideo then
			g_closeMoreDlgWithName("UILine",data.fighttype)
			return
		end
		if self._args.datalist[#self._args.datalist].returncode == 1 then
			local args = {
				fight_type = self._type,
				battleData = self._args.datalist[1],
				award = self.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.rightName,
				datalist = self._args.datalist,
				otherdata = self.otherData,
			}
			openUI = g_openDlgWithName("UIMagicWishFightWin", DlgManager._ui, args)
		else
			local args = {
				fight_type = self._type,
				battleData = self._args.datalist[1],
				award = self.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName =  self.rightName,
				datalist = self._args.datalist,
				otherdata = self.otherData,
			}
			openUI = g_openDlgWithName("UIMagicWishFightLose", nil, args)
		end
	elseif self._type == GameConst.FIGHT_TYPE_13002 then  --至尊段位赛
		g_openDlgWithName("UISupremeHeatsWin", nil, {
			fight_type = self._type,
			battleData = self.battleData,
			win = self.battleData.returncode,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rivaldata = self._args.changeRivaldata,
			rightName = self.battleData.def.name
		})	
	elseif self._type == GameConst.FIGHT_TYPE_2001 then
			g_openDlgWithName("UITowerPurWin", nil, {
				fight_type = self._type,
				battleData = self.battleData,
				win = self.battleData.returncode,
				award = self.award,
				fight_des = fight_des,
				startype = self.startype,
				leftName = g_player.name,
				layer = self._args.layer,
				rightName = self.battleData.def.name
			})	
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		local args = {
			fight_type = self._type,
			battleData = self._args.datalist,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = self.rightName,
			appearanceData = self.appearanceData,
			fightdata = self._args.fightdata,
			position = self.planewar_position,
			planewar_g_type = self._args.g_type,
			syslink = self._args.syslink,
			isMangLine = true,
		}
		local wincount = 0
		for i,v in ipairs(self._args.datalist) do
			if v.returncode == 1 then
				wincount = wincount + 1
			end
		end
		local openclass = "UIWin"
		if wincount >= 3 then
		else
			openclass = "UILose"
		end
		g_openDlgWithName(openclass, nil,args)
	elseif self._type == GameConst.FIGHT_TYPE_9000 then
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		if g_manager:find("UIMaze") then
			if self.battleData.returncode == 1 then
				if self._args.bossId == 5 then
					g_openDlgWithName("UITipsList"):addMsg(g_getStrById(1773))
				else
					g_openDlgWithName("UITipsList"):addMsg(g_getStrById(1666))
				end
			else
				local args = {
					fight_type = self._type,
					battleData = self.battleData,
					award = self.award,
					fight_des = fight_des,
					leftName = g_player.name,
					rightName = self.rightName,
					appearanceData = self.appearanceData,
					bossId = self._args.bossId,
					openpos = self._args.openpos,
					fightdata = self._args.fightdata
				}
				g_openDlgWithNameMore("UILose",nil,args)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_5002 then
		g_openDlgWithName("UIMartialArtsWin", nil, {
			fight_type = self._type,
			battleData = self.battleData,
			win = self.battleData.returncode,
			award = self.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = self.battleData.def.name,
			fightdata = self._args.fightdata
		})
	elseif self._type == GameConst.FIGHT_TYPE_6002 then
		local rank = self.bossrank
		local curhurt = self.bosscurhurt
		local sumhurt = self.bosssumhurt
		if self.battleData.otherData then
			rank = self.battleData.otherData.bossrank
			curhurt = self.battleData.otherData.bosscurhurt
			sumhurt = self.battleData.otherData.bosssumhurt
		end
		g_openDlgWithName("UIReverseEnd", nil, {
			award = self.award,
			leftName = g_player.name,
			notes = self.battleData.notes,
			rank = rank,
			curhurt = curhurt,
			sumhurt = sumhurt,
			rightName = self.battleData.def.name,
			battledata = self.battleData
		})
	elseif self._type == GameConst.FIGHT_TYPE_4003 then
		local facbosshurt = self.facbosshurt
		if self.battleData.otherData then
			facbosshurt = self.battleData.otherData.facbosshurt
		end
		g_openDlgWithName("UIGuildBossWin", nil, {
			leftName = g_player.name,
			notes = self.battleData.notes,
			facbosshurt = facbosshurt,
			rightName = self.rightName,
			battledata = self.battleData
		})
	elseif self._type == GameConst.FIGHT_TYPE_3004 then
		local facbosshurt = self.facbosshurt
		if self.battleData.otherData then
			facbosshurt = self.battleData.otherData.facbosshurt
		end
		g_openDlgWithName("UIAdventureRebirthWin", nil, {
			leftName = g_player.name,
			notes = self.battleData.notes,
			facbosshurt = facbosshurt,
			rightName = self.rightName,
			battledata = self.battleData,
			boss_id = g_bossData.boss_id,
			award = self.award,
			challenge_award = self.challenge_award,
		})	
	elseif self._type == GameConst.FIGHT_TYPE_8000 then
		if self.battleData.returncode == 1 then -- 胜利
			g_openDlgWithName("UIReward", DlgManager._border, self.award)
		else
			local args = {
				fight_type = self._type,
				battleData = self.battleData,
				award = self.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.rightName,
				appearanceData = self.appearanceData,
				fightdata = self._args.fightdata
			}
			g_openDlgWithNameMore('UILose',nil,args)
		end
		g_closeDlgWithName('UIRechargeTitle')
		g_openDlgWithName(self._args.aviewbase.__cname)
	elseif self._type == GameConst.FIGHT_TYPE_10001 then		--神器活动挑战
		if self.battleData.returncode == 1 then -- 胜利
			g_openDlgWithName("UIReward", DlgManager._border, self.award)
		else
			local args = {
				fight_type = self._type,
				battleData = self.battleData,
				award = self.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = self.rightName,
				appearanceData = self.appearanceData,
				fightdata = self._args.fightdata
			}
			g_openDlgWithNameMore('UILose',nil,args)
		end
		-- g_closeDlgWithName('UIRechargeTitle')
		-- g_openDlgWithName(self._args.aviewbase.__cname)
	elseif self._type == GameConst.FIGHT_TYPE_18000 then
		if self.battleData.returncode == 1 then -- 胜利	
			g_openDlgWithName("UIReward", DlgManager._border, self.award)
		end
	elseif self._type == GameConst.FIGHT_TYPE_10000 then
		g_openDlgWithName("UIActivityTitleFightEnd", nil, self.otherData)
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		g_openDlgWithName("UIAllHeroWin", nil, {fight_type = self._type, battleData = CompetitionCache.battleData, award = self.otherData.award})
	elseif self._type == GameConst.FIGHT_TYPE_12000 then
		local level
		for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
			if v.Stage == self.otherData.stage and v.Level == self.otherData.level then
				level = v
				break
			end
		end
		if #self._args.datalist == 1 then
			if self._args.datalist[1].returncode == 1 then
				g_openDlgWithName("UIWarEnd", nil, self.otherData)
			else
				g_openDlgWithNameMore("UILose",nil,{
					fight_type = self._type,
					battleData = self.battleData,
					award = self.award,
					fight_des = fight_des,
					leftName = g_player.name,
					rightName = self.rightName,
					datalist = self._args.datalist,
					otherdata = self.otherData,
					level = level
				})
			end
		else
			if self._args.datalist[2].returncode == 1 then
				g_openDlgWithName("UIWarEnd", nil, self.otherData)
			else
				g_openDlgWithNameMore("UILose",nil,{
					fight_type = self._type,
					battleData = self.battleData,
					award = self.award,
					fight_des = fight_des,
					leftName = g_player.name,
					rightName = self.rightName,
					datalist = self._args.datalist,
					otherdata = self.otherData,
					level = level
				})
			end
		end
		
	end
end

--关闭战斗 从缓存中移除战斗数据
function UILine:fightEnd(sender)
	if sender and self.fightGround then
		if not g_is_ios_check then
			if g_player.lv >= self.fightGround.JumpLv or g_player.vipLv >= self.fightGround.JumpVipLv then
			else
				if g_player.lv >= self.fightGround.ShowJump then
					return g_openTips(string.format(g_getStrById(4288), self.fightGround.JumpLv))
				end
				return g_openTips(string.format(g_getStrById(4289), self.fightGround.JumpVipLv))
			end
		else
			if g_player.lv >= self.fightGround.JumpLv  then
			else
				return g_openTips(string.format(g_getStrById(1946), self.fightGround.JumpLv))
			end
		end
		
	end
	if self._type == GameConst.FIGHT_TYPE_5000 then
		local jump = GameUserDefault.getString(g_player.id.."arenajumpFight")
		if ArenaCache.battlejump == 1 then
			if jump == "" then
				jump = 1
			end
		end
		if  g_player.rank_atk_count >= 20 or tonumber(jump) == 1 or ArenaCache.battlejump == 1 then
		else
			if g_player.rank_atk_count < 20 then
				g_showTipsById(1105)
			end	
			return 
		end
	end
	if  self._type == GameConst.FIGHT_TYPE_13001 then  --至尊段位赛 
		--跳过
	end
	if self._type == GameConst.FIGHT_TYPE_2000 then
		-- if self:getMyLineFight() >= (1 + g_tab("TAB_GlobleValue", 10202, 'Value') /100) * tonumber(self.defText_fight_num:getString()) then
		-- else
		-- 	return g_openTips(string.format(g_getStrById(2370), g_tab("TAB_GlobleValue", 10202, 'Value')..'%'))
		-- end
	end
	if self._type == GameConst.FIGHT_TYPE_10002 then 	--全民竞技场
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			g_fighttype_10002_report = 2
			g_fightVideo(self._args.datalist[self._args.dataIndex + 1])
		end
		return
	end

	if self._type == GameConst.FIGHT_TYPE_17000 then
		if self._args.dataIndex == #self._args.datalist then
			-- dump("战斗数据播放完毕")
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self:initFightDueldisk()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)

			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end
		-- if self._args.dataIndex == #self._args.datalist then
		-- 	FightCache.removeBattleData(self.battleData.fighttype)
		-- 	self:openFightEndUI()
		-- 	self:closeUI()
		-- else
		-- 	g_fightVideo(self._args.datalist[self._args.dataIndex + 1])
		-- end
		return
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_5006 then
		if self._args.dataIndex == #self._args.datalist then
			-- dump("战斗数据播放完毕")
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			-- dump(#self._args.datalist)
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self:initFightDueldisk()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			
			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end
		return
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		if self._args.dataIndex == #self._args.datalist then
			-- dump("战斗数据播放完毕")
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			-- dump(#self._args.datalist)
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self:initFightDueldisk()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			
			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end
		return
	end
	if self._type == GameConst.FIGHT_TYPE_7001 then 	--组队赛
		if self._args.dataIndex == #self._args.datalist then
			g_openDlgWithName("UIHeroRaceEnd",nil,{fightlog = g_team_fightlog})
			FightCache.removeBattleData(GameConst.FIGHT_TYPE_7001)
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil

			self.leftName = self.battleData.atk.name
			self.rightname =self.battleData.def.name


			-- for i,v in ipairs(self.battleData.def.warrior) do
			-- 	local panel = self.Panel_heros[v.position]
			-- 	if panel and panel.hero then
			-- 		panel.hero:initFightData(v)
			-- 	end
			-- end
			-- for i,v in ipairs(self.battleData.atk.warrior) do
			-- 	local panel = self.Panel_heros[v.position]
			-- 	if panel and panel.hero then
			-- 		panel.hero:initFightData(v)
			-- 	end
			-- end
			-- self:drawMessage()
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self:initFightDueldisk()
		end
		return
	end
	if self._type == GameConst.FIGHT_TYPE_3001 then
		self:delayFunc(function()
			self:closeUI()
		end,0.5)
	elseif self._type == GameConst.FIGHT_TYPE_7001 then
		print("========ddddddddddddddddddddddddddd",self._args.dataIndex , #self._args.datalist)
		g_openDlgWithName("UIHeroRaceEnd",nil,{fightlog = g_team_fightlog})
		FightCache.removeBattleData(GameConst.FIGHT_TYPE_7001)
		self:closeUI()
		-- if self._args.dataIndex == #self._args.datalist then
			
		-- else
		-- 	self.battleData = self._args.datalist[self._args.dataIndex + 1]
		-- 	for i,v in ipairs(self.battleData.def.warrior) do
		-- 		local panel = self.Panel_heros[v.position]
		-- 		if panel and panel.hero then
		-- 			panel.hero:initFightData(v)
		-- 		end
		-- 	end
		-- 	for i,v in ipairs(self.battleData.atk.warrior) do
		-- 		local panel = self.Panel_heros[v.position]
		-- 		if panel and panel.hero then
		-- 			panel.hero:initFightData(v)
		-- 		end
		-- 	end
		-- 	self._args.dataIndex = self._args.dataIndex + 1
		-- 	self.roundIndex = 1
		-- 	self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		-- 	self.leftName = self.battleData.atk.name
		-- 	self.rightname = self.battleData.def.rightname
		-- 	self:drawMessage()
		-- 	self:initFightWeapon()
		-- 	self:initFightHearten()
		-- 	self:initFightReliefer()
		-- self:initFightDueldisk()
		-- 	self:fightBegin()
		-- end
	else
		self.fightIsEnd = true
		FightCache.removeBattleData(self.battleData.fighttype)
		self:openFightEndUI()
			self:closeUI()
		
		-- self:delayFunc(function()
			
			
		-- end,0.5)
	end
end

--无尽试炼结束挑战
function UILine:exitFight()
	local sure = g_openDlgWithName("UISureAgain")
	sure.Text_close:setString(g_getStrById(606))
	sure.Text_sure:setString(g_getStrById(607))
	sure:setData(g_getStrById(605),function ()
		local reader = infinitetrial_pb.MSG_INFINITETRIAL_CANCElCHALLENGE_REQ()
		reader.ctype = AdventureCache.openData.ctype
		NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_REQ,reader)
	end, nil, 1)
end

--设置参战者名字，并做缓存
function UILine:initFighterNameAndCache()
	self.nodes.Image_center_formation:hide()
	g_seekWidgetByName(self._root,"Image_vs"):show()
	local fight_des = ""
	local leftName = g_player.name
	if self._type == GameConst.FIGHT_TYPE_1001 then
		fight_des = string.format(g_getStrById(179),g_getStrById(309))
	elseif self._type == GameConst.FIGHT_TYPE_2003 then
		fight_des = g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor - 1, 's_Name')
	elseif self._type == GameConst.FIGHT_TYPE_2000 then
		fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360),g_player.tower_process+1))
	elseif self._type == GameConst.FIGHT_TYPE_5006 then
		fight_des = self._args.rightName	
	elseif table.indexOf(self.raceFightGround,self._type) then
		-- local raceData = RaceTowerCache.getRaceInfoByType(self._type)
		fight_des = string.format(g_getStrById(179),g_raceTower[self._args.race].s_Name)	
	elseif self._type == GameConst.FIGHT_TYPE_2001 then	
		-- print(TowerPurgatoryCache)
		-- dump(TowerPurgatoryCache.curlayer)
		fight_des = string.format(g_getStrById(179),string.format(g_getStrById(360), TowerPurgatoryCache.curlayer+1))
	elseif self._type == GameConst.FIGHT_TYPE_3000 then
		fight_des = string.format(g_getStrById(179),LocalData.instanceData[self.instancetype][self.difficulty].s_Name)
	elseif self._type == GameConst.FIGHT_TYPE_6001 then
		fight_des = string.format(g_getStrById(179),LocalData.chaosData[self.race][self.level].s_Name)
	elseif self._type == GameConst.FIGHT_TYPE_4000 then 	--公会副本
		fight_des = string.format(g_getStrById(179), g_tab('TAB_GuildLevel', GuildCache.myGuildData.curLevel,'s_Name'))
	elseif self._type == GameConst.FIGHT_TYPE_3001 then 	--无尽试炼
		fight_des = string.format(g_getStrById(179), LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid).s_Name)
	elseif self._type == GameConst.FIGHT_TYPE_5000 then 	--竞技场挑战
	elseif self._type == GameConst.FIGHT_TYPE_4002 then 	--公会战
		fight_des = self.battleData.def.name
	elseif self._type == GameConst.FIGHT_TYPE_9000 then
		fight_des = self.battleData.def.name
	elseif self._type == GameConst.FIGHT_TYPE_3002 and self.planewar_auto then 	--位面
		fight_des = self.planewar_rightname
	elseif self._type == GameConst.FIGHT_TYPE_6002 then 	--次元逆袭
	elseif self._type == GameConst.FIGHT_TYPE_3003 then 	--星河神殿
		fight_des = self._args.args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_8000 then 	--星河神殿
		fight_des = self._args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_10001 then 	--神器挑战活动
		fight_des = self.battleData.def.name
	elseif self._type == GameConst.FIGHT_TYPE_12000 then 	--祁山之战挑战
		fight_des = self._args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_4003 then 	--公会boss
		fight_des = self._args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_3004 then
		fight_des = self._args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_5002 then
		if self._args.args then
			fight_des = self._args.args.rightname	
		else
			fight_des = self.battleData.def.name
		end
	elseif self._type == GameConst.FIGHT_TYPE_13002 then
		if self._args.changeRivaldata then
			fight_des = self._args.changeRivaldata.actor.name	
			self.otherData = self.otherData or {}
			self.otherData.changeRivaldata = self._args.changeRivaldata
		else
			fight_des = self.battleData.def.name
		end
	elseif self._type == GameConst.FIGHT_TYPE_13001 then
		fight_des = self._args.args.rightname		
	elseif self._type == GameConst.FIGHT_TYPE_13002 then
		fight_des = self._args.args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_4003 then
		fight_des = self._args.rightName
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		fight_des = self._args.rightname
	elseif self._type == GameConst.FIGHT_TYPE_18000 then
		fight_des = g_tab("TAB_Island",2,"s_Name")
	elseif self._type == GameConst.FIGHT_TYPE_19000 then
		fight_des = ThreeWaysCache.battleData.s_Name
	else
		fight_des = self._args.rightname
	end
	self.fight_des = fight_des

	FightCache.calFightTimes(self.battleData,self._type,self.fight_des,g_player.name,self.rightName,self.award,self.otherData,self._args.datalist,self._args.dataIndex)
end

--通过拿到的战斗数据 实例化双方阵容
function UILine:initFightData()
	       self.nodes.Text_team:hide()
	       self.nodes.Text_mode:hide()
	       self.nodes.Image_show_bg:hide()
	if self._type == GameConst.FIGHT_TYPE_3001 and self.trial.ishigherpk then  --无尽试炼循环推
		for i,v in ipairs(self.battleData.def.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel and panel.hero then
				panel.hero:initFightData(v)
			end
		end
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		self:fightBegin()

		self.Panel_wave_times = g_seekWidgetByName(self._root, 'Panel_wave_times')
		self.Panel_wave_effect = g_seekWidgetByName(self._root,"Panel_wave_effect")
		local Text_wave_num = g_seekWidgetByName(self.Panel_wave_times, 'Text_wave_num')
		Text_wave_num:setString(self.trial.curchapterid)
		self.Panel_wave_times:show()
		local effect = GameEffect.createEffect(self,4,44)
		effect:setPosition(self.Panel_wave_effect:getContentSize().width/2,self.Panel_wave_effect:getContentSize().height/2)
		
		effect:addTo(self.Panel_wave_effect)
		effect.effect:setAnimation(0,"animation",false)
		local scale = cc.ScaleTo:create(0.13,1.2)--
		local delay = cc.DelayTime:create(0.5) -- 
		local actionEnd = cc.CallFunc:create(function ( ... )
			self.Panel_wave_times:hide()
		end)
		
		local seq = cc.Sequence:create(scale,delay,actionEnd)
		self.Panel_wave_times:runAction(seq)
	elseif self._type == GameConst.FIGHT_TYPE_7001 then  --组队赛
		for i,v in ipairs(self.battleData.def.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel and panel.hero then
				panel.hero:initFightData(v)
			end
		end
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		self:fightBegin()


		local effect = GameEffect.createEffect(self,4,15)
		effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
		effect:setAnimation(0,"animation",false)
		effect:addTo(self._root)
	elseif self._type == GameConst.FIGHT_TYPE_12000 then  --岐山之战
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		if self._args.dataIndex > 1 or self.isHaveFightCache then
			local effect = GameEffect.createEffect(self,4,15)
			effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(self._root)
			self:fightBegin()
		else
			self:fightBeginAction()
		end
	elseif self._type == GameConst.FIGHT_TYPE_5006 then  --凤凰矿洞
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		if self._args.dataIndex > 1 or self.isHaveFightCache then
			self:fightBegin()
		else
			self:fightBeginAction()
		end	
	elseif self._type == GameConst.FIGHT_TYPE_10002 then  --全民竞技场
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()

		if self._args.dataIndex > 1 or self.isHaveFightCache then
			local effect = GameEffect.createEffect(self,4,171)
			effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(self._root)
			self:fightBegin()
		else
			self:fightBeginAction()
		end
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()

		if self._args.dataIndex > 1 or self.isHaveFightCache then
			local effect = GameEffect.createEffect(self,4,15)
			effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(self._root)
			self:fightBegin()
		else
			self:fightBeginAction()
		end
	elseif self._type == GameConst.FIGHT_TYPE_5004 then
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()

		if self._args.dataIndex > 1 or self.isHaveFightCache then
			local effect = GameEffect.createEffect(self,4,15)
			effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(self._root)
			self:fightBegin()
		else
			self:fightBeginAction()
		end
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()

		if self._args.dataIndex > 1 or self.isHaveFightCache then
			local effect = GameEffect.createEffect(self,4,15)
			effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(self._root)
			self:fightBegin()
		else
			self:fightBeginAction()
		end
	elseif self._type == GameConst.FIGHT_TYPE_3002 then
		for i,v in ipairs(self.battleData.atk.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v)
			end
		end

		for i,v in ipairs(self.battleData.def.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v)
			end
		end
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		if self._args.nextlevel == true then
			self:actionOverFightStart()
		else
			self:fightBeginAction()
		end
	else
		for i,v in ipairs(self.battleData.atk.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v)
			end
		end

		for i,v in ipairs(self.battleData.def.warrior) do
			local panel = self.Panel_heros[v.position]
			if panel ~= nil and panel.hero ~= nil then
				panel.hero:initFightData(v)
			end
		end
		self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
		self:initFightWeapon()
		self:initFightHearten()
		self:initFightReliefer()
		self:initFightDueldisk()
		if self._args.nextlevel == true then
			self:actionOverFightStart()
		else
			self:fightBeginAction()
		end
	end
	if self.defText_fight_num and self.defText_fight_num:getString() == '???' then
		local power = 0
		for i,v in ipairs(self.battleData.def.warrior) do
			power = power + v.battlepower
		end
		self.defText_fight_num:setString(power)
		self.defText_fight_num:setPositionX(self.nodes.Image_foeline_camp:getPositionX() - self.nodes.Image_foeline_camp:getContentSize().width / 2 - self.defText_fight_num:getContentSize().width)
		local Image_fight = g_seekWidgetByName(self.nodes.Image_foeline, 'Image_fight')
		Image_fight:setPositionX(self.defText_fight_num:getPositionX() - Image_fight:getContentSize().width/2 + 5)
	end
	self.nodes.Image_round:show()
end

-- 插入剧情 0等待剧情 1前置剧情 2后置剧情
function UILine:setOperaImplantStage(stage)
	self._operaImplantStage = stage
	if self._operaImplantStage == 1 then
		if self.isHaveFightCache then
			self:fightBegin()
		else
			local location, position = self:drawHelpHero()
			if location then
				location:show()
				location.hero:runTo(position, function()
					self:fightBegin()
				end)
			end
			-- 重设时间
			FightCache.calFightTimes(self.battleData,self._type,self.fight_des,g_player.name,self.rightName,self.award,self.otherData)
		end
	elseif self._operaImplantStage == 2 then
		if not self.fightIsEnd then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			-- self:delayFunc(function () 
				self:closeUI()
			-- end,0.5)
		end	
	end

	-- g_manager:findMore('UILine', GameConst.FIGHT_TYPE_1001):setOperaImplantStage(1)
end

-- 剧情
function UILine:checkOperaPlay(levelid)
	if GAME_NAME == "xiyou" then -- 西游暂时屏蔽援军
		return
	end
	if self._type == GameConst.FIGHT_TYPE_1001 and self.battleData and not self._operaImplantStage then
		-- return
		for i,v in ipairs(g_tabSrc('TAB_MainStory')) do
			if v.StoryLevel == levelid + 1 then
				-- g_mianstory_fightground = true
				self._operaImplantStage = 0
				g_openDlgWithName('UIGuideFirst', DlgManager._window, {StoryType = 1, StoryLevel = v.StoryLevel, StoryGroup = v.StoryGroup})
				break
				-- print('g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})-=-=-=g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})-=-=-=-=g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})')
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_2001 and self._args.syslink then
		for i,v in ipairs(g_tabSrc('TAB_DueldiskStory')) do
			if v.StoryGroup == 1 then
				self._operaImplantStage = 0
				g_openDlgWithName('UIGuideFirst', DlgManager._window, {StoryType = 3, StoryGroup = v.StoryGroup})
				break
			end
		end
	end
end

function UILine:drawHelpHero()
	if self._type == GameConst.FIGHT_TYPE_1001 and self.battleData then
		for i,warrior in ipairs(self.battleData.atk.warrior) do
			if warrior.reinforcement == 1 then
				local v = self.myPanelHeros[warrior.position]
				v:removeAllChildren()
				v.hero = nil
				local heroLocalData = LocalData.getHeroBaseInfo(warrior.configid,warrior.star)
				local RoleShapesID = heroLocalData.RoleShapesID
				local hero = Hero:create({heroData = warrior,isFlipX = 1,reinforcement = 1, parentPos = cc.p(v:getPosition()),initOrder = warrior.position*10,fightUI = self})
				hero:setPosition(v:getContentSize().width/2,0)
				hero:addTo(v)
				v:hide()
				v:setPositionX(-100)
				hero:initFightData(warrior)
				v.hero = hero
				return v,warrior.position
			end
		end
	end
end

function UILine:resetAllFightElement()
	for i=1,9 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero:stopAllActions()
		if Panel_hero.hero then
			Panel_hero.hero:stopAllActions()
			Panel_hero.hero._root:stopAllActions()
			Panel_hero.hero = nil
		end
		Panel_hero:setPosition(Panel_hero.initPos)
		Panel_hero:removeAllChildren()
	end
	for i=10,18 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero:stopAllActions()
		if Panel_hero.hero then
			Panel_hero.hero:stopAllActions()
			Panel_hero.hero._root:stopAllActions()
			Panel_hero.hero = nil
		end
		Panel_hero:setPosition(Panel_hero.initPos)
		Panel_hero:removeAllChildren()
	end

	self.nodes.Panel_down_effect_layer:stopAllActions()
	self.nodes.Panel_down_effect_layer:removeAllChildren()
	self.nodes.Panel_up_effect_layer:stopAllActions()
	self.nodes.Panel_up_effect_layer:removeAllChildren()

	if self.weapons then
		for i,Panel_artifact in ipairs(self.weapons) do
			local Panel_artifact_effect = g_seekWidgetByName(Panel_artifact, 'Panel_artifact_effect')
			if Panel_artifact_effect.weapon then
				Panel_artifact_effect.weapon:stopAllActions()
			end
			Panel_artifact_effect:stopAllActions()
			Panel_artifact_effect:removeAllChildren()
		end
	end

	self.nodes.Image_help_my:stopAllActions()
	self.nodes.Image_help_other:stopAllActions()
	if self.hearten and self.hearten.my and self.hearten.my.hearten then
		self.hearten.my.hearten:stopAllActions()
	end
	if self.hearten and self.hearten.other and self.hearten.other.hearten then
		self.hearten.other.hearten:stopAllActions()
	end

	for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_me_effect, self.nodes.Panel_help_other_hero, self.nodes.Panel_help_other_effect}) do
		v:hide()
		v:removeAllChildren()
		v:stopAllActions()
		v.hero = nil
		v.effect = nil
	end

	local Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_my_card')
	Panel_my_card:stopAllActions()
	Panel_my_card:removeAllChildren()
	if Panel_my_card.initpos then
		Panel_my_card:setPosition(Panel_my_card.initpos)
	end
	Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_enemy_card')
	Panel_my_card:stopAllActions()
	Panel_my_card:removeAllChildren()
	if Panel_my_card.initpos then
		Panel_my_card:setPosition(Panel_my_card.initpos)
	end
end

--每个战斗回合的开始
function UILine:fightBegin()
	-- print("=====self.fightbeginState=",self.fightbeginState)
	if self.fightbeginState == 0 then
		print("return1")
		self.fightbeginState = 1
		return
	end

	if self._operaImplantStage == 0 then
		print("return2")
		return 
	end
	if not self.battleData then
		print("return3")
		return
	end
	local roundData = self.battleData.round[self.roundIndex]
	if not roundData or #roundData.action == 0 then
		print('1 not datas')
		self:delayFunc(function()
			self:fightEndNoData()
		end,1)
		return
	end
	if not self.nowFireData then
		self.nowFireData = self:getFireData(self.roundIndex , self.fireindex)
		if #self.nowFireData < 1 then
			print('2 not datas')
			self:fightEndNoData()
			return
		else
			self.nowActiondata = self.nowFireData[self.actionindex]
		end
	else
		if self.actionindex > #self.nowFireData then
			local FireData = self:getFireData(self.roundIndex , self.fireindex + 1)
			if #FireData > 0 then
				self.fireindex = self.fireindex + 1
				self.nowFireData = FireData
				self.actionindex = 1
				self.nowActiondata = self.nowFireData[self.actionindex]
				-- release_print('self.fireindex = self.fireindex + 1', 'self.fireindex = ', self.fireindex)
				-- dump(self.nowActiondata.target)
			else
				if self.roundIndex + 1 <= #self.battleData.round then
					local FireData = self:getFireData(self.roundIndex + 1, 1)
					if #FireData > 0 then
						self.roundIndex = self.roundIndex + 1
						self.fireindex = 1
						self.nowFireData = FireData
						self.actionindex = 1
						self.nowActiondata = self.nowFireData[self.actionindex]
						print('self.roundIndex = self.roundIndex + 1', 'self.roundIndex = ', self.roundIndex)
					else
						local isover = true
						for i=self.roundIndex,#self.battleData.round do
							local data = self:getFireData(i + 1, 1)
							if #data > 0 then
								self.roundIndex = i + 1
								self.fireindex = 1
								self.nowFireData = data
								self.actionindex = 1
								self.nowActiondata = self.nowFireData[self.actionindex]
								isover = false
								break
							end
						end
						if isover then
							self:fightEndNoData()
							print('3 not datas')
							return
						end
						
					end
				else
					print('4 not datas')
					self:fightEndNoData()
					return
				end
			end
		else
			self.nowActiondata = self.nowFireData[self.actionindex]
		end
	end

	if not self.nowActiondata then
		print('not action', 'self.roundIndex, self.fireindex, self.actionindex = ', self.roundIndex, self.fireindex, self.actionindex)
		print('5 not datas')
		self:fightEndNoData()
		return
	end

	self.nowSyncData = nil
	for i,v in ipairs(self.nowFireData) do
		if v.atype == 4 and self.nowActiondata.configid == v.configid then
			self.nowSyncData = v
			break
		end
	end
	-- self.nowHero = self.Panel_heros[self.nowActiondata.position].hero --weapon无postion
	self.roundData = roundData --崩溃上报
	self.nowSkillId = self.nowActiondata.skillid
	self.nowConfigId = self.nowActiondata.configid
	self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
	if self.roundIndex == 1 and self.fireindex == 1 and self.actionindex == 1 then
		local func = function (  )
			self.Panel_fight_black:hide()
			for i=1,18 do
				local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)

				if Panel_hero and Panel_hero.hero and Panel_hero.hero.addAidEffect then
					Panel_hero.hero:addAidEffect()
					-- if Panel_hero.hero.heroData.aidstarid and Panel_hero.hero.heroData.aidstarid > 0 then
					-- else
					-- 	Panel_hero.hero:addStandEfeect()
					-- end
				end
			end
			self:setWeaponRound()
			g_seekWidgetByName(self.nodes.Panel_artifact_my,"LoadingBar_artifact"):show()
			g_seekWidgetByName(self.nodes.Panel_artifact_my,"Image_9"):show()
			if self.nowActiondata.atype == 4 then --血量同步
				self:heroSyncHp()
			else
				self:heroUseSkill()
			end
		end
		local atkMac = self.atkMacStar
		local defMac = self.defMacStar
		-- dump(defMac)
		-- dump(atkMac)
		-- print(defMac,atkMac)
		self.Panel_fight_black:show()
		if atkMac == 0 then
			atkMac = nil
		end	
		if defMac == 0 then
			defMac = nil
		end	
		if atkMac then
			local atkData = supportVehicleCache.getSupportVehicleReformLv(atkMac)
			local defData = {}
			local effect  = GameEffect.createEffect(self,4,241,nil,function (  )
				func()	
			end,true,false)
			effect:addTo(self.nodes.Panel_up_effect_layer, 999)
			effect:setPosition(self.nodes.Panel_up_effect_layer:getContentSize().width/2 - 200,self.nodes.Panel_up_effect_layer:getContentSize().height/2 + 400)
			effect:setAnimation(0,"animation_"..atkData.Animation,false)
		end
		if defMac  then
			defData = supportVehicleCache.getSupportVehicleReformLv(defMac)
			local effect  = GameEffect.createEffect(self,4,241,nil,function (  )
				if not atkMac then
					func()
				end
			end,true,false)
			effect:setScaleX(-1)
			effect:addTo(self.nodes.Panel_up_effect_layer, 999)
			effect:setPosition(self.nodes.Panel_up_effect_layer:getContentSize().width/2 + 200,self.nodes.Panel_up_effect_layer:getContentSize().height/2 + 400)
			effect:setAnimation(0,"animation_"..defData.Animation,false)
		end

		if not defMac and not atkMac then
			func()
		end	
		if self._type == GameConst.FIGHT_TYPE_2004 then
			self:delayFunc(function()
				self.bigmovenew:showBigheroByid("ant_"..self._args.dataIndex, self.playSpeedScale[self.playSpeed], -1, nil)
			end,0.5)
		end
	else
		self:setWeaponRound()
		g_seekWidgetByName(self.nodes.Panel_artifact_my,"LoadingBar_artifact"):show()
		g_seekWidgetByName(self.nodes.Panel_artifact_my,"Image_9"):show()
		if self.nowActiondata.atype == 4 then --血量同步
			self:heroSyncHp()
		else
			self:heroUseSkill()
		end			
	end

end

-- 战报播完，退出战斗
function UILine:fightEndNoData()
	if self._type == GameConst.FIGHT_TYPE_3001 then 	--无尽试炼闯关下一关--
		if AdventureCache.openData.midnightRefresh and AdventureCache.openData.midnightRefresh == 1 then
			AdventureCache.openData.midnightRefresh = nil
			if self.award and #self.award > 0 then
				g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = self.battleData.notes, award = self.award})
			end
			self:delayFunc(function()
				FightCache.removeBattleData(self.battleData.fighttype)
				self:closeUI()
			end,0.5)
		elseif self.trial.curchapterid <= AdventureCache.getcmaxchapterid() then
			self.trial.ishigherpk = true
			if self.trial.returncode == 1 then
				print('-=-=-=-=UILine:fightBegin()-=-=-self.trial.curchapterid, self.trial.initchapterid, self.trial.ChoseCd', self.trial.curchapterid, self.trial.initchapterid, self.trial.ChoseCd)
				if ((self.trial.curchapterid + 1 - self.trial.initchapterid) % self.trial.ChoseCd) == 0 then  --无尽试炼buff
					g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = false})
				else
					if self.trial.curchapterid == AdventureCache.getcmaxchapterid() then
						FightCache.removeBattleData(GameConst.FIGHT_TYPE_3001)
						self:closeUI()
						g_showTipsById(2214)
						g_openDlgWithName("UIAdventureTrial")
						return
					else
						local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
						reader.reset = 0
						reader.ctype = self.trial.ctype
						NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader)	
					end
				end
			else
				if self.award and #self.award > 0 then
					g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = self.battleData.notes, award = self.award})
				end
				self:delayFunc(function()
					FightCache.removeBattleData(self.battleData.fighttype)
					self:closeUI()
				end,0.5)
			end
		end
		return
	elseif self._type == GameConst.FIGHT_TYPE_7001 then 	--组队赛
		print("========ddddddddddddddddddddddddddd",self._args.dataIndex , #self._args.datalist)
		if self._args.dataIndex == #self._args.datalist then
			g_openDlgWithName("UIHeroRaceEnd",nil,{fightlog = g_team_fightlog})
			FightCache.removeBattleData(GameConst.FIGHT_TYPE_7001)
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil

			self.leftName = self.battleData.atk.name
			self.rightname =self.battleData.def.name


			-- for i,v in ipairs(self.battleData.def.warrior) do
			-- 	local panel = self.Panel_heros[v.position]
			-- 	if panel and panel.hero then
			-- 		panel.hero:initFightData(v)
			-- 	end
			-- end
			-- for i,v in ipairs(self.battleData.atk.warrior) do
			-- 	local panel = self.Panel_heros[v.position]
			-- 	if panel and panel.hero then
			-- 		panel.hero:initFightData(v)
			-- 	end
			-- end
			-- self:drawMessage()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()

			-- self.Text_round_num:setString(self.roundIndex.."/"..self.battleData.maxround)
			-- self.leftName = self.battleData.atk.name
			-- self.rightname = self.battleData.def.rightname
			-- self:initFightWeapon()
			-- self:initFightHearten()
			-- self:initFightReliefer()
			-- self:initFightDueldisk()

			-- local ca = cc.CallFunc:create(function ( ... )
			-- 	local effect = GameEffect.createEffect(self,4,15,nil,handler(self,self.fightBegin))
			-- 	effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
			-- 	effect:setAnimation(0,"animation",false)
			-- 	effect:addTo(self._root)
			-- 	self.fightbeginState = 1
			-- end)

			-- local seq = cc.Sequence:create(cc.DelayTime:create(0.3),ca)
			-- self._root:runAction(seq)

			-- self:fightBegin()
		end
	elseif self._type == GameConst.FIGHT_TYPE_12000 then 	--岐山之战
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
		end
	elseif self._type == GameConst.FIGHT_TYPE_10002 then 	--全民竞技场
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			g_fighttype_10002_report = 2
			g_fightVideo(self._args.datalist[self._args.dataIndex + 1])
		end
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			
			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_5006 then
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			
			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		if self._args.dataIndex == #self._args.datalist then
			FightCache.removeBattleData(self.battleData.fighttype)
			self:openFightEndUI()
			self:closeUI()
		else
			self.battleData = self._args.datalist[self._args.dataIndex + 1]
			self.lastRoundIndex = 1
			self.roundIndex = 1
			self.fireindex = 1
			self.actionindex = 1
			self._args.dataIndex = self._args.dataIndex + 1
			self.nowFireData = nil
			self.leftName = self.battleData.atk.name
			self:resetAllFightElement()
			self:updateFormationActive()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self.combat:setBattleIndex(self._args.dataIndex,self._args.datalist)
			
			-- g_fightVideo(self._args.battleids[self._args.dataIndex + 1])
		end

	else
		if not self.fightIsEnd then
			if self._type == GameConst.FIGHT_TYPE_1001 and self._operaImplantStage == 1 then
				local story
				for i,v in ipairs(g_tabSrc('TAB_MainStory')) do
					if v.StoryLevel == g_player.levelid and v.StoryGroup == 2 then
						story = v
					end
				end
				if story then
					g_openDlgWithName('UIGuideFirst', DlgManager._window, {StoryType = 1, StoryLevel = story.StoryLevel, StoryGroup = story.StoryGroup})
				else
					FightCache.removeBattleData(self.battleData.fighttype)
					self:openFightEndUI()
					-- self:delayFunc(function () 
						self:closeUI()
					-- end,0.5)
				end
				-- print('g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})-=-=-=g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})-=-=-=-=g_openDlgWithName(MainStory, DlgManager._window, {StoryGroup = 1})')
			elseif self._type == GameConst.FIGHT_TYPE_2001 and self._operaImplantStage == 1 then
				local story
				for i,v in ipairs(g_tabSrc('TAB_DueldiskStory')) do
					if v.StoryGroup == 2 then
						story = v
					end
				end
				if story and self.battleData.returncode == 1 then
					g_openDlgWithName('UIGuideFirst', DlgManager._window, {StoryType = 3, StoryGroup = story.StoryGroup})
				else
					FightCache.removeBattleData(self.battleData.fighttype)
					self:openFightEndUI()
					-- self:delayFunc(function () 
						self:closeUI()
					-- end,0.5)
				end
			else
				FightCache.removeBattleData(self.battleData.fighttype)
				self:openFightEndUI()
				
				self:delayFunc(function () 
					--利姆露与决斗盘战斗结束导致闪退--提交延时
					self:closeUI()
				end,0.01)
			end
		end	
		return
	end
end

-- 下一回合
function UILine:nextBegin()
	print('-=-nextBegin=--=')
	if g_manager:find('UIBuff') then -- 下次出手前更新上次状态
		--print('[UIBuff]', self.roundIndex, self.fireindex, self.actionindex)
		g_manager:find('UIBuff'):updateAction(self.roundIndex, self.fireindex, self.actionindex)
	end
	if g_manager:find('UIThreeStar') and self._type == GameConst.FIGHT_TYPE_12000 then
		local roundIndex = self.roundIndex
		if self._args.dataIndex == 2 then
			roundIndex = #self._args.datalist[1].round + roundIndex
		elseif self._args.dataIndex == 3 then
			roundIndex = #self._args.datalist[1].round + #self._args.datalist[2].round + roundIndex
		end
		g_manager:find('UIThreeStar'):updateAction(roundIndex, self.myPanelHeros)
	end

	self.actionindex = self.actionindex + 1
	self:fightBegin()
end

function UILine:allHeroOrderAdd(target)
	
end

function UILine:allHeroOrderSub(target)

end

--镜头移动 大招蒙灰也在这里
function UILine:camareMove(hitshake)
	local effectpfoid = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	local Camera = g_tab("TAB_EffectPerfor",self.PerforID,"Camera")
	local Dark = g_tab("TAB_EffectPerfor",self.PerforID,"Dark")
	if Dark == 1 then
		self.Panel_fight_black:show()
		self:outFightlistBlack(true)
	else
		self.Panel_fight_black:hide()
		self:outFightlistBlack(false)
	end
	if Camera > 0 and hitshake then --受击震屏同时存在一个
		if self.hitshake then
			return
		end
		self.hitshake = true
	end
	local heroPosition = self.nowActiondata.position
	if Camera == 0 then
		return
	elseif Camera == 1 then
		local pos = 5
		-- local pos2 = 14
		if heroPosition > 9 then
			pos = 14
		end
		local position = cc.p(self.Panel_heros[pos]:getPosition())
		local anX = position.x/self.Panel_heros[pos]:getParent():getContentSize().width
		local anY = position.y/self.Panel_heros[pos]:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		-- local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大
		local delay = cc.DelayTime:create(0.5) -- 
		local scaleTo4 = cc.ScaleTo:create(0.1,1.18)
		local scaleTo5 = cc.ScaleTo:create(0.1,1.05)
		local scaleTo6 = cc.ScaleTo:create(0.1,1)
		local callfun = cc.CallFunc:create(function ()
			self.hitshake = nil
		end)
		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,scaleTo4,scaleTo5,scaleTo6,callfun)
		self.Panel_heroAll:runAction(seq)
	elseif Camera == 2 then
		local pos = 5
		local pos2 = 14
		local flipx = 1
		if heroPosition > 9 then
			pos = 14
			pos2 = 5
			flipx = 1
		end
		local position = cc.p(self.Panel_heros[pos]:getPosition())
		local anX = position.x/self.Panel_heros[pos]:getParent():getContentSize().width
		local anY = position.y/self.Panel_heros[pos]:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大

		local delay = cc.DelayTime:create(0.5) -- 
		local move1 = cc.MoveBy:create(0.13,cc.p(-45*flipx,0))--镜头移动
		local move2 = cc.MoveBy:create(0.14,cc.p(-90*flipx,0))--镜头移动
		local move3 = cc.MoveBy:create(0.13,cc.p(-25*flipx,0))--镜头移动
		local callfun = cc.CallFunc:create(function ()
			self.hitshake = nil
		end)
		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,move1,move2,move3,callfun)
		self.Panel_heroAll:runAction(seq)
	elseif Camera == 3 then
		local pos2 = 14
		local flipx = 1
		if heroPosition > 9 then
			pos2 = 5
			flipx = 1
		end
		local position = cc.p(self.Panel_center:getPosition())
		local anX = position.x/self.Panel_center:getParent():getContentSize().width
		local anY = position.y/self.Panel_center:getParent():getContentSize().height
		self.Panel_heroAll:setAnchorPoint(anX,anY)
		self.Panel_heroAll:setPosition(anX*self.Panel_heroAll:getContentSize().width,anY*self.Panel_heroAll:getContentSize().height)
		local position2 = cc.p(self.Panel_heros[pos2]:getPosition())
		
		local scaleTo1 = cc.ScaleTo:create(0.1,1.07) --放大
		local scaleTo2 = cc.ScaleTo:create(0.1,1.19) --放大
		local scaleTo3 = cc.ScaleTo:create(0.1,1.25) --放大

		local delay = cc.DelayTime:create(0.5) -- 
		local move1 = cc.MoveBy:create(0.13,cc.p(-45*flipx,0))--镜头移动
		local move2 = cc.MoveBy:create(0.14,cc.p(-90*flipx,0))--镜头移动
		local move3 = cc.MoveBy:create(0.13,cc.p(-25*flipx,0))--镜头移动
		local callfun = cc.CallFunc:create(function ()
			self.hitshake = nil
		end)
		local seq = cc.Sequence:create(scaleTo1,scaleTo2,scaleTo3,delay,move1,move2,move3,callfun)
		self.Panel_heroAll:runAction(seq)
	end
end

--镜头还原 大招蒙灰也在这里
function UILine:camareBack( ... )
	self.Panel_fight_black:hide()
	self:outFightlistBlack(false)
end

--未参战黑化
function UILine:outFightlistBlack(black)
	local insidelist = {}
	table.insert(insidelist, self.nowActiondata.position)
	for i,v in ipairs(self.nowActiondata.target) do
		table.insert(insidelist, v.position)
	end
	for i=1,18 do
		local hero = self.Panel_heros[i].hero
		-- dump(i,"===========================")
		if not table.indexOf(insidelist, i) and hero and hero.curr_hp > 0 then
			if black then
				hero:black()
				hero:elementShowOrHide(false)
			else
				hero:holdon()
				hero:elementShowOrHide(true)
			end
		elseif hero and hero.curr_hp > 0 then
			hero:holdon()
			hero:elementShowOrHide(true)

		end
	end
	if self.warriorType == 2 then
		for i=1,2 do
			if self.nowActiondata.costerid == self.weapons[i].id then
			else
				if self.weapons[i] and self.weapons[i].weapon then
					if black then
						self.weapons[i].weapon:black()
					else
						self.weapons[i].weapon:holdon()
					end
				end
			end
		end
	else
		for i=1,2 do
			if self.weapons[i] and self.weapons[i].weapon then
				if black then
					self.weapons[i].weapon:black()
				else
					self.weapons[i].weapon:holdon()
				end
			end
		end
	end
	if self.warriorType == 5 then
		local helpeffect = {self.nodes.Panel_help_me_effect, self.nodes.Panel_help_other_effect}
		for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
			if v.id and v.id == self.nowActiondata.costerid then
			elseif v.hero and v.hero.heroData then
				if black then
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"open_black",true)
					end
					if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
						v.hero:helperblack()
					else
						v.hero:black()
					end
				else
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"holdon",true)
					end
					if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
						v.hero:helperholdon()
					else
						v.hero:holdon()
					end
				end
			end
		end
	else
		local helpeffect = {self.nodes.Panel_help_me_effect, self.nodes.Panel_help_other_effect}
		for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
			if v.hero then
				if black then
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"open_black",true)
					end
					if v.hero.heroData then
						if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
							v.hero:helperblack()
						else
							v.hero:black()
						end
					end
				else
					if helpeffect[i].effect then
						helpeffect[i].effect:setAnimation(0,"holdon",true)
					end
					if v.hero.heroData then
						if g_tab('TAB_Hero', v.hero.heroData.configid, 'SpecialCase') == 1 then
							v.hero:helperholdon()
						else
							v.hero:holdon()
						end
					end
				end
			end
		end
	end
end

--当前action是否需要返回
function UILine:isNeedMoveBack()
	local nowdata = self.nowActiondata
	local nextdata = nil
	local actionindex = self.actionindex
	local fireindex = self.fireindex
	local roundIndex = self.roundIndex
	local fireData = self.nowFireData
	while true do
		if actionindex + 1 <= #fireData then
			local data = fireData[actionindex + 1]
			if data.atype ~= 4 and data.configid > 0 and #data.target > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
				nextdata = data
				break
			end
			actionindex = actionindex + 1
		else
			actionindex = 1
			fireindex = fireindex + 1
			fireData = self:getFireData(roundIndex, fireindex)
			if #fireData == 0 then
				return true
			else
				local data = fireData[1]
				if data.atype ~= 4 and data.configid > 0 and #data.target > 0 and g_tab('TAB_Effect', data.configid, 'PerforID') > 0 then
					nextdata = fireData[1]
					break
				end
			end
		end
	end
	if nowdata.position == nextdata.position and tonumber( g_tab('TAB_EffectPerfor', g_tab("TAB_Effect", nextdata.configid, 'PerforID'), 'StartEffectType')) == 10  then
		return true
	end
	if nowdata.position == nextdata.position then
		return g_tab('TAB_EffectPerfor', g_tab("TAB_Effect", nextdata.configid, 'PerforID'), 'WhetherMove') ~= 0
	end
	return nowdata.position ~= nextdata.position
end

-- 同步血量
function UILine:heroSyncHp()
	for i,v in ipairs(self.nowActiondata.target) do
		local hero = self.Panel_heros[v.position].hero
		if hero and hero.syncHp then
			hero:syncHp(v.curr_hp)
		end
		if hero and hero.changeBuff then
			hero:changeBuff(v.buffer,1,1)
		end
	end
	self:nextBegin()
end

--开始使用技能
function UILine:heroUseSkill( ... )
	local warriorType = 1  --1英雄 2神器 3美人 4怪物 5援军 6决斗盘
	local skinid = 0
	for i,v in ipairs(self.battleData.round[self.roundIndex].warrior) do
		if self.nowActiondata.costerid == v.id then
			warriorType = v.wtype
			skinid = v.skinid
			self.warriorType = warriorType
			self.atkPosition = v.position
			self.skinid = v.skinid
			break
		end
	end
	local tarlist = ''
	for i,v in ipairs(self.nowActiondata.target) do
		tarlist = tarlist..' position:'..v.position..' off_hp:'..v.off_hp..' #buffer:'..#v.buffer
	end
	print('[UILine] [heroUseSkill.tarlist]'..tarlist)
	local PerforID = g_tab('TAB_Effect', self.nowConfigId, 'PerforID')
	if (PerforID == 1001 or PerforID == 1002) and self.Panel_heros[self.nowActiondata.position].hero then   --暴击追击 使用每个英雄各自的普攻
		local configid = self.Panel_heros[self.nowActiondata.position].hero.heroData.configid
		local tempPerforID  = configid .. "010"   
		if table.indexOf(self.Panel_heros[self.nowActiondata.position].hero.specialBuffType, GameConst.BUFFER.TYPE_108) then
			tempPerforID = configid .. "610"
		end
		if g_tab('TAB_EffectPerfor',tonumber(tempPerforID)) then
			PerforID = tonumber(tempPerforID)
		end
	end
	self.PerforID = tonumber(PerforID)
	if self.warriorType == 1 or self.warriorType == 4 then --英雄 怪物
		if skinid > 0 then
			local u_EffectPerforID = g_tab('TAB_Skin', skinid, 'u_EffectPerforID')
			for i,u_eff in ipairs(u_EffectPerforID) do
				if #u_eff > 0 then
					if u_eff[1] == PerforID then
						PerforID = u_eff[2]
						self.PerforID = PerforID
						break
					end
				end
			end
		end
		if self.Panel_heros[self.nowActiondata.position] then
			if not self.PerforID then
				print("TAB_EffectPerfor|缺配置:",'PerforID:', self.PerforID, "TAB_Effect id:", self.nowConfigId, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
			else
				print('[UILine]', debug.getinfo(1).currentline, 'wType:'..self.warriorType, 'position:'..self.nowActiondata.position, 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
			end
		else
			print("----hero没有位置:",self.nowActiondata.position)
		end
		if self.PerforID == 0 then --只有跳字
			if self.nowActiondata.atype == 1 then --1skill  2buff
				for k,m in ipairs(self.nowActiondata.target) do
					if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
						local hero = self.Panel_heros[m.position].hero
						hero:updateHp(m,1,1)
						hero:changeBuff(m.buffer, 1, 1)
					end
				end
				for i,v in ipairs(self.nowFireData) do
					if v.byeffectid == self.nowConfigId  then
						for k,m in ipairs(v.target) do
							if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero and not v.isHsaby then
								local hero = self.Panel_heros[m.position].hero
								v.isHsaby = true
								hero:updateHp(m,1,1)
								local SycFlag = g_tab('TAB_Effect', v.configid, 'SycFlag')
								if not SycFlag or SycFlag == 2 then
									hero:changeBuff(m.buffer,1,1)
								end
							end
						end
					end
				end
			else
				if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							local hero = self.Panel_heros[m.position].hero
							hero:updateHp(m,1,1)
							hero:changeBuff(m.buffer, 1, 1)
						end
					end
				end
			end
			self:nextBegin()
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
			end
		else
			if #self.nowActiondata.target > 0 then
				local effectPfoData = g_tab('TAB_EffectPerfor', self.PerforID)
				if not effectPfoData then
					print('TAB_EffectPerfor 缺配置, id:', self.PerforID)
				end
				local toPos = self.nowActiondata.target[1].position
				local tposition = self.Panel_heros[self.nowActiondata.position]
				if tposition and tposition.hero then
					local hero = tposition.hero
					hero.isNeedMove  = effectPfoData.WhetherMove  -- 0.原地  1.目标面前  2.敌方队伍前  3.敌方队伍中心  4.屏幕中心  5.己方队伍中心  6.列前方
					self.Panel_heros[self.nowActiondata.position]:setLocalZOrder(self.Panel_heros[toPos].initLocalZOrder + 30)
					local preActiondata = nil
					if self.actionindex > 1 then
						preActiondata = self.nowFireData[self.actionindex - 1]
					end
					if not effectPfoData then
						print('TAB_EffectPerfor 缺配置 id:', self.PerforID)
						return self:nextBegin()
					else
						print('Hero Attack ActionType:', effectPfoData.ActionType, 'NeedMove:', hero.isNeedMove, 'PreActiondata:', preActiondata)
					end
					if effectPfoData.Dark == 0 then
						self:showBigSkillAction()
					end
					self:camareMove()
					local needmoveback = self:isNeedMoveBack()  --是否需要返回原地
					if preActiondata ~= nil and preActiondata.position == self.nowActiondata.position and #preActiondata.target > 0 and preActiondata.target[1].position == toPos then --不位移
						local preNeedmove  =  g_tab('TAB_EffectPerfor', g_tab('TAB_Effect', preActiondata.configid, 'PerforID'),"WhetherMove")
						if effectPfoData.WhetherMove == preNeedmove then
							hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
						else
							if hero.isNeedMove == 0 then  
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						end
					else
						if not preActiondata then
							if hero.isNeedMove == 0 then  
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						else
							if hero.isNeedMove == 0 then
								hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
							else
								hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
							end
						end
					end
				else
					print("----位置无hero实例:",self.nowActiondata.position)
					self:nextBegin()
				end
			else
				print(self.__cname, debug.getinfo(1).currentline, '目标不存在，#tar=0', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID)
				self:nextBegin()
			end
		end
	elseif self.warriorType == 2 then --神器
		print(self.__cname, debug.getinfo(1).currentline, '[Weapon]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
		for i=1,2 do
			if self.nowActiondata.costerid == self.weapons[i].id then
				if self.PerforID == 0 then
					if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					end
					self:nextBegin()
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				else
					self:camareMove()
					self:showBigSkillAction()
					self.weapons[i].weapon:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
				end
				break
			end
		end
	elseif self.warriorType == 3 then --美人
		print(self.__cname, debug.getinfo(1).currentline, '[Hearten]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
		if self.PerforID == 0 then
			if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
				for k,m in ipairs(self.nowActiondata.target) do
					if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
						local hero = self.Panel_heros[m.position].hero
						hero:updateHp(m,1,1)
						hero:changeBuff(m.buffer, 1, 1)
					end
				end
			end
			self:nextBegin()
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
			end
		else
			self:camareMove()
			self:showBigSkillAction()
			if self.hearten.my and self.nowActiondata.costerid == self.hearten.my.id then
				self.hearten.my.hearten:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
			elseif self.hearten.other and self.nowActiondata.costerid == self.hearten.other.id then
				self.hearten.other.hearten:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
			end
		end
	elseif self.warriorType == 6 then --决斗盘
		print(self.__cname, debug.getinfo(1).currentline, '[Dueldisk]', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
		if self.PerforID == 0 then
			if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
				for k,m in ipairs(self.nowActiondata.target) do
					if self.Panel_heros[m.position] then
						local hero = self.Panel_heros[m.position].hero
						hero:updateHp(m,1,1)
						hero:changeBuff(m.buffer, 1, 1)
					end
				end
			end
			self:nextBegin()
		elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
			local rebirth
			for k,m in ipairs(self.nowActiondata.target) do
				if self.Panel_heros[m.position] then
					rebirth = true
					local hero = self.Panel_heros[m.position].hero
					hero:rebirth(m,1,1, k==#self.nowActiondata.target)
				end
			end
			if not rebirth then
				self:nextBegin()
			end
		else
			self:camareMove()
			self:showBigSkillAction()
			local left
			local flipx = 1
			if self.dueldisk.my and self.nowActiondata.costerid == self.dueldisk.my.id then
				left = true
				self.nowAttkCard = self.dueldisk.my.dueldisk --:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
			elseif self.dueldisk.other and self.nowActiondata.costerid == self.dueldisk.other.id then
				self.nowAttkCard = self.dueldisk.other.dueldisk --:attack(g_tab('TAB_EffectPerfor', self.PerforID, 'ActionType'), needmoveback, 0, 0)
				flipx = -1
			end
			local Panel_duelcard = self.nodes.Panel_duelcard:clone()
			local localcard = g_tab('TAB_DuelCard', g_tab('TAB_EffectPerfor', self.PerforID, 'CardId'))
			local Image_card_bg = g_seekWidgetByName(Panel_duelcard, 'Image_card_bg')
			local Image_rate = g_seekWidgetByName(Panel_duelcard, 'Image_rate')
			g_loadTextureByCode(Image_rate,"res/icon/UIDuelCard/duelcard_rank_"..localcard.Quality..".png",self)
			g_loadTextureByCode(Image_card_bg, 'res/icon/UIDuelCard/duelcard_'..localcard.Quality..'.png', self)
			local Image_card_role = g_seekWidgetByName(Panel_duelcard, 'Image_card_role')
			g_loadTextureByCode(Image_card_role, 'res/icon/UIDuelCard/duelcard_role_'..g_tab('TAB_Item', localcard.Item, 'Icon')..'.png', self)
			local Text_card_name = g_seekWidgetByName(Panel_duelcard, 'Text_card_name')
			Text_card_name:setString(g_tab('TAB_Item', localcard.Item, 's_Name'))
			g_setLabelScale(Text_card_name)
			if localcard.NameType == 1 then
				Text_card_name:setFontSize(16)
			end
			local Panel_duel_card_effect = g_seekWidgetByName(Panel_duelcard, 'Panel_duel_card_effect')
			if localcard.Quality >= 5 then
			 	-- local effect  = GameEffect.createEffect(self,4,193,nil,nil,false,false)
		   --      effect:addTo(Panel_duel_card_effect)
		   --      effect:setPosition(Panel_duel_card_effect:getContentSize().width/2,Panel_duel_card_effect:getContentSize().height/2 )
		   --      effect:setAnimation(0,"animation_2",true) 
			end
			local Panel_card_star = g_seekWidgetByName(Panel_duelcard, 'Panel_card_star')
			for i,v in ipairs(Panel_card_star:getChildren()) do
				if i <= localcard.Star then
					v:show()
				else
					v:hide()
				end
			end
			local Text_card_des = g_seekWidgetByName(Panel_duelcard, 'Text_card_des')
			Text_card_des:setString(string.format(g_getStrById(3391), localcard.s_Features))
			g_setLabelScale(Text_card_des)
			-- for i,v in ipairs(localcard.u_Skill) do
			-- 	if v[1] == 1 then
			-- 		Text_card_des:setString(g_getStrById(250)..':' ..g_tab("TAB_Skill", v[2], 's_Name'))
			-- 	end
			-- end
			local Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_my_card')
			if not left then
				Panel_my_card = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_enemy_card')
			end
			if not Panel_my_card.initpos then
				Panel_my_card.initpos = cc.p(Panel_my_card:getPosition())
			end
			Panel_my_card:removeAllChildren()
			Panel_duelcard:setPosition(cc.p(0,0))
			Panel_my_card:addChild(Panel_duelcard)
			self.nodes.Panel_dueldisk:show()

			local framerates = 24
			local deldiskPlayer = function(_panel_my_card)
				local farame1 = 3
				local sp1 = cc.Spawn:create(
				            cc.ScaleTo:create(farame1/framerates, 0.4),
				            -- cc.SkewTo:create(farame1/60, 120, 120),
				            cc.MoveBy:create(farame1/framerates, cc.p(-13*flipx, 195)) --228:169  215:364  190:750 190:700  190:733   --502:169 512:364 534:750 533:700 534:730
				        )
				local farame2 = 5
				local sp2 = cc.Spawn:create(
				            cc.ScaleTo:create(farame2/framerates, 1),
				            -- cc.SkewTo:create(farame2/60, 360, 360), 
				            cc.MoveBy:create(farame2/framerates, cc.p(-25*flipx, 386))
				        )
				local farame3 = 9
				local sp3 = cc.Spawn:create(
				            cc.MoveBy:create(farame3/framerates, cc.p(0, -50))
				        )
				local farame4 = 4
				local sp4 = cc.Spawn:create(
				            cc.ScaleTo:create(farame4/framerates, 0.4),
				            cc.FadeOut:create(farame4/framerates)
				        )
				_panel_my_card:setScale(0.1)
				_panel_my_card:setRotationSkewX(0)
				_panel_my_card:setRotationSkewY(0)
				_panel_my_card:setRotation(0)
				_panel_my_card:setPosition(_panel_my_card.initpos)
				-- dump(cc.p(_panel_my_card:getPosition()))
				_panel_my_card:runAction(
				    cc.Spawn:create(
				        cc.FadeIn:create((farame1 + farame2)/framerates),
				        cc.Sequence:create(sp1, sp2, sp3, sp4, cc.CallFunc:create(function ()
				        	self.nowAttkCard:attack()
				    	end))
				    )
				)
			end

			deldiskPlayer(Panel_my_card)
			-- if left then
			-- 	print('决斗盘界面动画 my_card_action')
			-- 	self._actions:play("my_card_action",false)
			-- else
			-- 	print('决斗盘界面动画 enemy_card_action')
			-- 	self._actions:play("enemy_card_action",false)
			-- end
			self:dueldiskSkilling(nil, left)
		end
	elseif self.warriorType == 5 then --援军
		if skinid > 0 then
			local u_EffectPerforID = g_tab('TAB_Skin', skinid, 'u_EffectPerforID')
			for i,u_eff in ipairs(u_EffectPerforID) do
				if #u_eff > 0 then
					if u_eff[1] == PerforID then
						PerforID = u_eff[2]
						self.PerforID = PerforID
						break
					end
				end
			end
		end
		if self.nowActiondata.atype == 3 then -- 上阵
			print('')
			print('援军上阵')
			print('')
			self.relieferOnline = self.relieferOnline or {}
			local warriorinfo
			for i,warrior in ipairs(self.battleData.round[self.roundIndex].warrior) do
				if warrior.id == self.nowActiondata.costerid then
					warriorinfo = warrior
					break
				end
			end
			local initorder
			local rposition = self.nowActiondata.target[1].position
			local location
			local helpeffect
			local helplocation
			if rposition <= 9 then
				location = self.myPanelHeros[rposition]
				initorder = rposition
				helplocation = self.nodes.Panel_help_me_hero
				helpeffect = self.nodes.Panel_help_me_effect.effect
				for i,v in ipairs({self.nodes.Panel_help_me_effect, self.nodes.Panel_help_me_hero}) do
					v:stopAllActions()
				end
			else
				location = self.otherPanelHeros[rposition - 9]
				initorder = rposition - 9
				helplocation = self.nodes.Panel_help_other_hero
				helpeffect = self.nodes.Panel_help_other_effect.effect
				for i,v in ipairs({self.nodes.Panel_help_other_effect, self.nodes.Panel_help_other_hero}) do
					v:stopAllActions()
				end
			end
			location:hide()
			location:removeAllChildren()
			local isFlipX = 1
			if rposition <= 9 then
			else
				isFlipX = -1
			end
			local heroidata = table.clone(warriorinfo) --改变position,回放异常
			heroidata.position = rposition
			local heroLocalData = LocalData.getHeroBaseInfo(heroidata.configid,heroidata.star)
			local RoleShapesID = heroLocalData.RoleShapesID
			local hero = Hero:create({heroData = heroidata,isFlipX = isFlipX,reinforcement = 1, parentPos = cc.p(location:getPosition()),initOrder = initorder*10,fightUI = self})
			hero:setPosition(location:getContentSize().width/2,0)
			hero:addTo(location)
			hero:initFightData(heroidata)
			location.hero = hero
			self.relieferOnline[rposition] = location
			-- 跳下来
			if helpeffect then
				helpeffect:setAnimation(0, "out", false)
				helplocation:runAction(
					cc.Sequence:create(
						cc.MoveBy:create(0.2, cc.p(50*isFlipX, 85)),
						cc.DelayTime:create(0.1),
						cc.MoveTo:create(0.3, cc.p(location:getPosition())),
						cc.CallFunc:create(function ()
							helplocation:hide()
							helplocation.hero = nil
							helplocation:removeAllChildren()
							location.hero.linkbcontinue = function()
								location.hero:holdon()
								self:nextBegin()
							end
							location.hero:linkb()
							location:show()
						end)
					)
				)
			end
		else
			if self.relieferOnline and self.relieferOnline[self.nowActiondata.position] then
				local location = self.relieferOnline[self.nowActiondata.position]
				if location.hero then
					if not self.PerforID then
						print("TAB_EffectPerfor|缺配置:",'PerforID:', self.PerforID, "TAB_Effect id:", self.nowConfigId, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
					else
						print(self.__cname, debug.getinfo(1).currentline, 'wType:'..self.warriorType, 'shapesId:'..self.Panel_heros[self.nowActiondata.position].hero.RoleShapesID, 'position:'..self.nowActiondata.position, 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID, 'atype:'..self.nowActiondata.atype, 'costerid:'..self.nowActiondata.costerid, '#tar'..#self.nowActiondata.target, 'bye:'..self.nowActiondata.byeffectid, 'actionindex:'..self.actionindex, 'fireindex:'..self.fireindex, 'roundIndex:'..self.roundIndex)
					end
				else
					print("----hero没有位置:",self.nowActiondata.position)
				end
				if self.PerforID == 0 then --只有跳字
					if self.nowActiondata.atype == 1 then --1skill  2buff
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					else
						if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
							for k,m in ipairs(self.nowActiondata.target) do
								if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
									local hero = self.Panel_heros[m.position].hero
									hero:updateHp(m,1,1)
									hero:changeBuff(m.buffer, 1, 1)
								end
							end
						end
					end
					self:nextBegin()
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				else
					if #self.nowActiondata.target > 0 then
						local effectPfoData = g_tab('TAB_EffectPerfor', self.PerforID)
						if not effectPfoData then
							print('TAB_EffectPerfor 缺配置, id:', self.PerforID)
						end
						local toPos = self.nowActiondata.target[1].position
						local hero = location.hero
						hero.isNeedMove  = effectPfoData.WhetherMove  -- 0.原地  1.目标面前  2.敌方队伍前  3.敌方队伍中心  4.屏幕中心  5.己方队伍中心  6.列前方
						location:setLocalZOrder(self.Panel_heros[toPos].initLocalZOrder + 30)
						local preActiondata = nil
						if self.actionindex > 1 then
							preActiondata = self.nowFireData[self.actionindex - 1]
						end
						if not effectPfoData then
							print('TAB_EffectPerfor 缺配置 id:', self.PerforID)
							return self:nextBegin()
						else
							print('Hero Attack ActionType:', effectPfoData.ActionType, 'NeedMove:', hero.isNeedMove, 'PreActiondata:', preActiondata)
						end
						if effectPfoData.Dark == 0 then
							self:showBigSkillAction()
						end
						self:camareMove()
						local needmoveback = self:isNeedMoveBack()  --是否需要返回原地
						if preActiondata ~= nil and preActiondata.position == self.nowActiondata.position and #preActiondata.target > 0 and preActiondata.target[1].position == toPos then --不位移
							hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
						else
							if not preActiondata then
								if hero.isNeedMove == 0 then  
									hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
								else
									hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
								end
							else
								if hero.isNeedMove == 0 then
									hero:attack(effectPfoData.ActionType, needmoveback, effectPfoData.Dark, effectPfoData.SkillOffset)
								else
									hero:setAttack(effectPfoData.ActionType,self.Panel_heros[toPos].hero,effectPfoData.SkillOffset, needmoveback, effectPfoData.Dark)
								end
							end
						end
					else
						print(self.__cname, debug.getinfo(1).currentline, '目标不存在，#tar=0', 'Ecfgid:'..self.nowConfigId, 'PerforID:'..self.PerforID)
						self:nextBegin()
					end
				end
			else
				local relieferactor
				for i,v in ipairs({self.nodes.Panel_help_me_hero, self.nodes.Panel_help_other_hero}) do
					if v.id and v.id == self.nowActiondata.costerid then
						relieferactor = v
					end
				end
				if self.PerforID == 0 then
					if self.nowActiondata.byeffectid == 0 then  --大于0 by被挂载，不处理
						for k,m in ipairs(self.nowActiondata.target) do
							if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
								local hero = self.Panel_heros[m.position].hero
								hero:updateHp(m,1,1)
								hero:changeBuff(m.buffer, 1, 1)
							end
						end
					end
					self:nextBegin()
				elseif relieferactor and relieferactor.hero and relieferactor.hero.heroData and g_tab('TAB_Hero', relieferactor.hero.heroData.configid, 'SpecialCase') == 1 then
					relieferactor.hero:helperskill()
					relieferactor.hero.heroData.skinid = skinid
					relieferactor.hero.heroData.wtype  = self.warriorType
					
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_96 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				elseif g_tab('TAB_Effect', self.nowConfigId, 'Type') == GameConst.EFFECT.TYPE_2 and g_tab('TAB_EffectPerfor', self.PerforID) and g_tab('TAB_EffectPerfor', self.PerforID).ActionType == 0 then
					local rebirth
					for k,m in ipairs(self.nowActiondata.target) do
						if self.Panel_heros[m.position] and self.Panel_heros[m.position].hero then
							rebirth = true
							local hero = self.Panel_heros[m.position].hero
							hero:rebirth(m,1,1, k==#self.nowActiondata.target)
						end
					end
					if not rebirth then
						self:nextBegin()
					end
				else
					self:nextBegin()
				end
			end
		end
	end
end

--获取当前需要执行的效果数据
function UILine:getFireData(roundIndex , fireIndex)
	local roundData =  table.clone(self.battleData.round[roundIndex])
	local datas = {}
	local buffdatas = {}
	if roundData then
		for i,v in ipairs(roundData.action) do
			v.isHsaby = false
			if v.fireindex == fireIndex and v.atype == 1  then
				table.insert(datas,v)
			elseif v.fireindex == fireIndex and v.atype == 2  then
				table.insert(datas,v)
			elseif v.fireindex == fireIndex and v.atype == 3  then
				table.insert(datas,v)
			elseif v.fireindex == fireIndex and v.atype == 4  then
				table.insert(datas,v)
			end
		end
	end
	return datas
end

--战斗开始动画调用
function UILine:actionOverFightStart(needEffect)
	for i,v in ipairs(self.Image_hero_lines) do
		v:hide()
	end
     self.nodes.Panel_show:hide()--开打隐藏控件
	if needEffect then
		if self.fightGround.ShowStar == 0 then
			self:fightBeginActionEnd()
		else
			if self.fightGround.ShowStar == 1 then --战斗开始
				-- if GAME_NAME == "xiyou" then
				-- 	self:fightBeginActionEnd()
				-- else
					local effect = GameEffect.createEffect(self,4,15,nil,handler(self,self.fightBeginActionEnd))
					effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
					effect:setAnimation(0,"animation",false)
					effect:addTo(self._root)
				-- end
				
				
			elseif self.fightGround.ShowStar == 2 then --boss来袭
				self:fightBeginActionEnd()
			elseif self.fightGround.ShowStar == 3 then --PVP角色名称
				self:fightBeginActionEnd()
			end
		end
	else
		self:fightBeginActionEnd()
	end
end

--帧事件回调监听 
function UILine:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    	--print("开始战斗",eventName)
    if eventName == "down_action_over" then
    	for i,v in ipairs(self.myPanelHeros) do  --重新更新hero父节点位置
    		if v.hero ~= nil then
    			v.hero.parentPos = cc.p(v:getPosition())
    		end
    	end
    	for i,v in ipairs(self.otherPanelHeros) do
    		if v.hero ~= nil then
    			v.hero.parentPos = cc.p(v:getPosition())
    		end
    	end 
    	for i=1,9 do
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
			Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		end
		for i=10,18 do
			local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
			Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		end
    	 
	 	if GAME_NAME == "xiyou" then
			g_manager:find("UIMainHome"):show()
		end
		self:actionOverFightStart(true)
		self.Panel_fight_btn:show()
	elseif eventName == "guide" then
		for i=1,9 do
			local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
			Panel_hero.initPos = cc.p(Panel_hero:getPosition())
		end
	elseif eventName == 'up_action' then
		-- self:initReliefer()
	elseif eventName == 'duel_end_1' or eventName == 'duel_end_2' then
		print('决斗盘界面动画 finish')
		self.nowAttkCard:attack()
    end
end

--战斗开始
function UILine:fightBeginActionEnd( ... )
	self:delayFunc(function ( ... )
		self:checkOperaPlay(g_hook_req_level)
		self:fightBegin()
	end,0.2)
end

function UILine:fightBeginAction( ... )
	self._actions:play("down_action",false)
	self.nodes.Panel_support:runAction( cc.FadeOut:create(0.1))
	local forMove = cc.MoveTo:create(0.2, cc.p(display.width + 100, self.nodes.Button_formation:getPositionY()))
	local forFade = cc.FadeOut:create(0.2)
	self.nodes.Button_formation:runAction(cc.Spawn:create(forMove,forFade))
end

--阵容相关数据显示
function UILine:openDefFormationDes()
	if self:getFormationActiveTabNum() == 0 then
		return
	end
	local raceTypes = {}
	local levelData
	if self._type == GameConst.FIGHT_TYPE_1001 then
		levelData = g_tab("TAB_Level",g_player.levelid + 1)
	elseif self._type == GameConst.FIGHT_TYPE_2003 then
		levelData = g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor)
	elseif self._type == GameConst.FIGHT_TYPE_2000 then
		levelData = g_tab("TAB_ClimbTower",g_player.tower_process + 1)
	elseif table.indexOf(self.raceFightGround,self._type) then
		levelData = g_raceTower[self._args.race]
	elseif self._type == GameConst.FIGHT_TYPE_2001 then	
		levelData = g_tab("TAB_PurgatoryTower",self._args.layer)
	elseif self._type == GameConst.FIGHT_TYPE_3000 then
		levelData = LocalData.instanceData[self.instancetype][self.difficulty]
	elseif self._type == GameConst.FIGHT_TYPE_6001 then
		levelData = LocalData.chaosData[self.race][self.level]
	elseif self._type == GameConst.FIGHT_TYPE_4000 then 	--公会副本
		levelData = g_tab("TAB_GuildLevel",GuildCache.myGuildData.curLevel)
	elseif self._type == GameConst.FIGHT_TYPE_3004 then 	--公会副本
		levelData = g_tab("TAB_RebornBoss",g_bossData.boss_id)	
	elseif self._type == GameConst.FIGHT_TYPE_3001 then 	--无尽试炼
		levelData = LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid)
	elseif self._type == GameConst.FIGHT_TYPE_3003 then 	--星河神殿
		levelData = g_tab('TAB_Temple', self._args.args.pos)
	elseif self._type == GameConst.FIGHT_TYPE_3002 and not self.planewar_auto then
		for i,v in ipairs(self.planewar_levelData.heroes) do
		 	table.insert(levelData,v.id)
		end
	elseif self._type == Gameconst.FIGHT_TYPE_19000 then
		levelData = ThreeWaysCache.battleData
	end
	if  table.indexOf(self.raceFightGround,self._type) then
		for i,v in ipairs(levelData.u_Monster) do
			local HeroRace = g_tab("TAB_MonsterEX",v[1],"HeroRace")
			table.insert(raceTypes,HeroRace)
		end
	else	
		for i,v in ipairs(levelData.u_Monster) do
			local HeroRace = g_tab("TAB_Monster",v[1],"HeroRace")
			table.insert(raceTypes,HeroRace)
		end
	end	
end

--获取阵容激活条数
function UILine:getFormationActiveTabNum( ... )
	local datas = self:getFormationActiveTab()
	local num = 0
	for i,v in pairs(datas) do
		num = num + 1
	end
	return num
end

--得到阵容种族数量
function UILine:getRaceNumOther(race)
	local raceNum = 0
	local levelData = g_tab("TAB_Level",g_player.levelid + 1)
	for i,v in ipairs(levelData.u_Monster) do
		local pos = v[2]
		local monsterId = v[1]
		local HeroRace = g_tab("TAB_Monster",monsterId,"HeroRace")
		if  table.indexOf(self.raceFightGround,self._type) then
			HeroRace = g_tab("TAB_MonsterEX",monsterId,"HeroRace")
		end	
		if HeroRace == race then
			raceNum = raceNum + 1
		end
	end

	return raceNum
end

function UILine:getotherFormationTab( ... )
	local activeTab = {}	
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local active = true
		for k,m in ipairs(v.u_RaceGroup) do
			local race = m[1]
			local num = m[2]
			local raceNum = self:getRaceNumOther(race)
			if raceNum >= num then
			else
				active = false
			end
		end
		if active then
			if v.Priority == 2 then
				activeTab = {}
			end
			activeTab[v.GroupId] = v
		end
	end
	return activeTab
end

function UILine:openFormationOhterDes( ... )
	-- local datas = self:getotherFormationTab()
	-- local num = 0
	-- for i,v in pairs(datas) do
	-- 	num = num + 1
	-- end

	-- -- if num == 0 then
	-- -- 	return
	-- -- end

	-- local raceTypes = {}
	-- local levelData = g_tab("TAB_Level",g_player.levelid + 1)
	-- for i,v in ipairs(levelData.u_Monster) do
	-- 	local pos = v[2]
	-- 	local monsterId = v[1]
	-- 	local HeroRace = g_tab("TAB_Monster",monsterId,"HeroRace")
	-- 	table.insert(raceTypes,HeroRace)
	-- end
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.rightRaceTypes})
end

function UILine:openFormationDes()
	--print("#self:getFormationActiveTab()",self:getFormationActiveTabNum())
	-- if self:getFormationActiveTabNum() == 0 then
	-- 	return
	-- end
	-- local lineup = self:getLineupByIndex()
	-- local raceTypes = {}
	-- for i,v in ipairs(lineup.heroid) do
	-- 	if v ~= 0 then
	-- 		local hero
	-- 		if GameConst.FIGHT_TYPE_3002 == self._type then
	-- 			hero = PlanewarCache.getHeroInfo(v)
	-- 		else
	-- 			hero = HeroCache.getHeroInfo(v, self._type)
	-- 		end
	-- 		local HeroRace = g_tab("TAB_Hero",hero.configid,"HeroRace")
	-- 		table.insert(raceTypes,HeroRace)
	-- 	end
	-- end
	g_openDlgWithName("UIMyHeroRestraint",nil,{raceTypes = self.leftRaceTypes})
end

function UILine:haveFightMaxSame(data,id)
	local nowHero
	if GameConst.FIGHT_TYPE_3002 == self._type then
		nowHero = ConquerCache.getHeroInfo(id)
	elseif 	GameConst.FIGHT_TYPE_19000 == self._type then
		nowHero = HeroCache.getHeroInfo(id, self._type,false)
	else
		nowHero = HeroCache.getHeroInfo(id, self._type)
	end
	local reliefercfg = 0
	if self.lineups[1].relieferid and self.lineups[1].relieferid > 0 then
		if GameConst.FIGHT_TYPE_3002 == self._type then
			reliefercfg = ConquerCache.getHeroInfo(self.lineups[1].relieferid).configid
		elseif GameConst.FIGHT_TYPE_3002 == self._type then
			if self._args.leasehero and self._args.leasehero.id == self.lineups[1].relieferid then
				reliefercfg = self._args.leasehero.configid
			else
				reliefercfg = HeroCache.getHeroInfo(self.lineups[1].relieferid, self._type).configid
			end
		elseif GameConst.FIGHT_TYPE_19000 == self._type and ThreeWaysCache.battleData.SupportID then
			reliefercfg = HeroCache.getHeroInfo(self.lineups[1].relieferid, self._type)
			if not nowHero then
	        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
			    reliefercfg = HeroCache.getHeroInfo(heroId, self._type,true)
			end			
		else
			reliefercfg = HeroCache.getHeroInfo(self.lineups[1].relieferid, self._type).configid
		end
	end
	if nowHero and  nowHero.configid == reliefercfg then
		return true
	end
	for k,v in ipairs(data) do
		local configid
		if GameConst.FIGHT_TYPE_3002 == self._type then
			configid = ConquerCache.getHeroInfo(v).configid
		else
			configid = HeroCache.getHeroInfo(v, self._type).configid
		end
		if nowHero and nowHero.configid == configid then
			return true
		end
	end
end

function UILine:getHerosByHeroType(datas,_type)
	local d = {}
	for k,v in ipairs(datas) do
		-- print('GameConst.FIGHT_TYPE_3002 == self._type', GameConst.FIGHT_TYPE_3002 == self._type, GameConst.FIGHT_TYPE_3002 , self._type)
		local vHero
		if GameConst.FIGHT_TYPE_3002 == self._type then
			vHero = ConquerCache.getHeroInfo(v)
		elseif self._args.leasehero and self._args.leasehero.id == v then --界限挑战好友援助精灵
			vHero = self._args.leasehero
		elseif GameConst.FIGHT_TYPE_17000 == self._type then
			if HeroCache.getHeroInfo(v, self._type) then
				vHero = HeroCache.getHeroInfo(v, self._type)
			elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
				vHero = DuelkingCache.getrelieferinfo(self._args.curLevel)
			end
		else
			vHero = HeroCache.getHeroInfo(v, self._type)
		end
		if vHero then
			local vHeroType = g_tab("TAB_Hero",vHero.configid,"HeroType")
			if vHeroType == _type then
				table.insert(d,v)
			end
		end
	end
	return d
end

--根据规则获取战力最高的5个英雄
function UILine:getFightMaxFiveHero()
	-- TAB_GotoBattle
	local cacheinfo = HeroCache.heroInfo
	if GameConst.FIGHT_TYPE_3002 == self._type then
		cacheinfo = ConquerCache.heros
	elseif table.indexOf(self.raceFightGround,self._type) then
		local data = {}
		for i,v in ipairs(HeroCache.heroInfo) do
			local race = g_tab("TAB_Item",v.configid,"HeroRace")
			if race == g_raceTower[self._args.race].Type-1 or race == 7 then
				table.insert(data,v)
			end	
		end	
		cacheinfo = data
	elseif GameConst.FIGHT_TYPE_14001 == self._type then
		cacheinfo = {}
		local alivefun = function(id)
			for i,v in ipairs(ExpeditionCache.hero) do
		        if v.heroid == id then
		            if v.hpper > 0 then
		            	return true
		            end
		            return
		        end
	    	end
		end
		for i,v in ipairs(ExpeditionCache.assistances) do
            if alivefun(v.hero.id) then
            	local d = table.clone(v.hero)
            	d.item = v.item
                table.insert(cacheinfo, d)
            end
        end
        for i,v in ipairs(HeroCache.heroInfo) do
            if alivefun(v.id) then
                table.insert(cacheinfo, v)
            end
        end
    elseif GameConst.FIGHT_TYPE_19000 == self._type then
    	-- 一键上阵 
    	local data = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
    	cacheinfo = {}
    	if ThreeWaysCache.battleData.Limit then
	    	for i,v in ipairs(HeroCache.heroInfo) do
	    		local heroData = g_tab("TAB_Hero",v.configid) 
	    		-- if heroData.HeroRace == 7 then
	    		-- 	table.insert(cacheinfo,v)
	    		-- end	
				if data.u_HeroType[1] == 0 and data.u_HeroRace[1] ~= 0 and (table.indexOf(data.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
					table.insert(cacheinfo,v)
				end	
				if data.u_HeroType[1] ~= 0 and data.u_HeroRace[1] == 0 and (table.indexOf(data.u_HeroType,heroData.HeroType) or heroData.HeroRace == 7) then
					table.insert(cacheinfo,v)
				end	
				if data.u_HeroType[1] ~= 0 and data.u_HeroRace[1] ~= 0 and (table.indexOf(data.u_HeroType,heroData.HeroType) or table.indexOf(data.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
					table.insert(cacheinfo,v)
				end
				if data.u_HeroType[1] == 0 and data.u_HeroRace[1] == 0 then
					table.insert(cacheinfo,v)
				end
	    	end
	    else
	    	cacheinfo = 	HeroCache.heroInfo
	    end	
	end

	table.sort( cacheinfo, function (a,b)
		return a.fight > b.fight or a.fight == b.fight and a.id > b.id
	end )

	local func = function(herodata)
		for a,b in ipairs(herodata.attribute) do
			if b.id == 1 then
				return b.value > 0
			end
		end
	end

	local lineup = self:getLineupByIndex()
	local nowHeroIds = {}
	local num = 5
	local heroConfig = {}
	local newlineup = {}
	newlineup.heroid = {}
	newlineup.relieferid = {}
	if GameConst.FIGHT_TYPE_19000 == self._type and ThreeWaysCache.battleData.Limit then 
		local data = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
		local hrace = {}
		local htype = {}
		local hcommon = {}
		local raceNum = 0
		local typeNum = 0
		local heroindex = {}
		local heroConfigs = {}
		local count = 0
		for i_,hero in ipairs(cacheinfo) do
			if not table.indexOf(heroConfigs,hero.configid) then
				local heroData = g_tab("TAB_Hero",hero.configid)
				local hdata = table.clone(hero)
				hdata.upLineType = {}
				hdata.upLineType.limit = {}
				local isline_race = false
				local isline_type = false
				local hasInsert = false
				for j,m in ipairs(data.u_HeroNumber) do
					if m[1] == 1 and heroData.HeroRace == m[2] then
						hdata.upLineType.race = 1 
						if raceNum < m[3] then
							isline_race = true
							hdata.upLineType.setLine = 2
						else
							isline_race = false
							if m[4] == 2 and not isline_type then
								hdata.upLineType.setLine = nil
							elseif m[4] == 1 then
								hdata.upLineType.setLine = 1
							end
							if isline_type and heroindex[typeNum] then
								hrace[heroindex[raceNum]] = hdata
								heroConfigs[heroindex[raceNum]] = hdata.configid
								hasInsert = true
							end
						end
					elseif m[1] == 2 and heroData.HeroType == m[2] then
						hdata.upLineType.type = 1
						if typeNum < m[3] then
							isline_type = true
							hdata.upLineType.setLine = 2
						else
							isline_type = false
							if m[4] == 2 and not isline_race then
								hdata.upLineType.setLine = nil
							elseif m[4] == 1 then
								hdata.upLineType.setLine = 1
							end
							if isline_race and heroindex[typeNum] then
								-- print("================>",heroData.s_Name,"  "..heroData.s_HeroTypeShow,"  "..heroData.HeroType)
								hrace[heroindex[typeNum]] = hdata
								heroConfigs[heroindex[typeNum]] = hdata.configid
								hasInsert = true
							end
						end
					else
						if hdata.upLineType.setLine then
						else
							hdata.upLineType.setLine = 1
						end
						
						-- if m[1] == 2 and m[4] == 2 and raceNum >= m[3] and heroData.HeroRace == m[2] then
						-- 	hdata.upLineType.setLine = 0
						-- end
						-- if m[1] == 2 and m[4] == 2 and typeNum >= m[3]  and heroData.HeroType == m[2] then
						-- 	hdata.upLineType.setLine = 0
						-- end
						-- hdata.upLineType.race = 0
						-- hdata.upLineType.type = 0
					end
				end
				
				if isline_race then
					raceNum = raceNum + 1
				end
				if isline_type then
					typeNum = typeNum + 1
				end

				if hdata.upLineType.setLine and not hasInsert then
					print("================>",heroData.s_Name,"  "..heroData.s_HeroTypeShow,"  "..heroData.HeroType)
					count = count + 1
					if isline_type then
						heroindex[typeNum] = count
					end
					if isline_race then
						heroindex[raceNum] = count
					end
					table.insert(hrace,hdata)
					table.insert(heroConfigs,hdata.configid)
				end
			end
		end
		local num = 0
		local heroConfigs = {}
		table.sort( hrace, function (a,b)
			if  a.upLineType.setLine ~= b.upLineType.setLine then
				return  a.upLineType.setLine > b.upLineType.setLine
			else
				return a.fight > b.fight
			end
		end )
		local race7 = 0
		for i,v in ipairs(hrace) do
			local heroData = g_tab("TAB_Hero",v.configid)
			print("================>",heroData.s_Name,"  "..heroData.s_HeroTypeShow,"  "..v.upLineType.setLine," "..v.fight)
				if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 1 then
					if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid  then
						if race7 >= data.Limit and heroData.HeroRace == 7 then
						else
							if heroData.HeroRace == 7 then
								race7 = race7 + 1
							end
							table.insert(nowHeroIds,v.id)
						end
					end
				else
					if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid and not ResonanceCache.checkLineSunAndBase({id = v.id},lineup) and not ResonanceCache.checkLineSunAndBase({id = v.id},newlineup) then
						if race7 >= data.Limit and heroData.HeroRace == 7 then
						else
							if heroData.HeroRace == 7 then
								race7 = race7 + 1
							end
							table.insert(nowHeroIds,v.id)
							table.insert(newlineup.heroid,v.id)
						end
					end
				end	
				if #nowHeroIds >= 5 then
					break
				end
		end
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
		return self:gotoBattlePoint(nowHeroIds, u_Point)
	elseif (GameConst.FIGHT_TYPE_12000 == self._type or self._type == GameConst.FIGHT_TYPE_2001 ) and #self.checkLineData > 0 then
		local heroConfigs = {}
		local hrace = {}
		local raceNum = 0
		local typeNum = 0
		local heroindex = {}
		local heroConfigs = {}
		local count = 0
		local formationid = nil
		for i_,hero in ipairs(cacheinfo) do
			if not table.indexOf(heroConfigs,hero.configid) and hero.id ~= lineup.relieferid then
				local heroData = g_tab("TAB_Hero",hero.configid)
				local hdata = table.clone(hero)
				hdata.upLineType = {}
				hdata.upLineType.limit = {}
				local isline_race = false
				local isline_type = false
				local hasInsert = false
				for i,v in ipairs(self.checkLineData) do
					if v.Type == 22 then
						formationid = v.Progress
					else
						local type = v.u_HeroNumber[1][1]
						local heroNum = v.u_HeroNumber[1][3]
						local condition = v.u_HeroNumber[1][4]
						if type == 1 and heroData.HeroRace == v.u_HeroNumber[1][2] then
							if raceNum < v.u_HeroNumber[1][3] then
								isline_race = true
								hdata.upLineType.setLine = 2
							else
								isline_race = false
								if v.u_HeroNumber[1][4] == 2 and not isline_type then
									hdata.upLineType.setLine = nil
								elseif v.u_HeroNumber[1][4] == 1 then
									hdata.upLineType.setLine = 1
								end
								if isline_type and heroindex[typeNum] then
									hrace[heroindex[raceNum]] = hdata
									heroConfigs[heroindex[raceNum]] = hdata.configid
									hasInsert = true
								end
							end
						elseif type == 2 and heroData.HeroType == v.u_HeroNumber[1][2] then
							if typeNum < v.u_HeroNumber[1][3] then
								isline_type = true
								hdata.upLineType.setLine = 2
							else
								isline_type = false
								if v.u_HeroNumber[1][4] == 2 and not isline_race then
									hdata.upLineType.setLine = nil
								elseif v.u_HeroNumber[1][4] == 1 then
									hdata.upLineType.setLine = 1
								end
								if isline_race and heroindex[typeNum] then
									hrace[heroindex[typeNum]] = hdata
									heroConfigs[heroindex[typeNum]] = hdata.configid
									hasInsert = true
								end
							end
						else
							if hdata.upLineType.setLine then
							else
								hdata.upLineType.setLine = 1
							end
						end
					end
					if isline_race then
						raceNum = raceNum + 1
					end
					if isline_type then
						typeNum = typeNum + 1
					end
					if (hdata.upLineType.setLine and not hasInsert) or (#self.checkLineData <= 1 and formationid) then
						count = count + 1
						if isline_type then
							heroindex[typeNum] = count
						end
						if isline_race then
							heroindex[raceNum] = count
						end
						table.insert(hrace,hdata)
						table.insert(heroConfigs,hdata.configid)
					end
				end
			end
		end
		local num = 0
		local heroConfigs = {}
		table.sort( hrace, function (a,b)
			if  a.upLineType.setLine ~= b.upLineType.setLine then
				return  a.upLineType.setLine > b.upLineType.setLine
			else
				return a.fight > b.fight
			end
		end )
		local race7 = 0
		for i,v in ipairs(hrace) do
			local heroData = g_tab("TAB_Hero",v.configid)
			if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 1 then
				if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid  then
					table.insert(nowHeroIds,v.id)
				end
			else
				if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid and not ResonanceCache.checkLineSunAndBase({id = v.id},newlineup) then
					table.insert(nowHeroIds,v.id)
					table.insert(newlineup.heroid,v.id)
				end
			end	
			if #nowHeroIds >= 5 then
				break
			end
		end
		local heroids = {}
		for i,v in ipairs(self.lineups[self.line_index].heroid) do
			if v~= 0 then
				table.insert(heroids,v)
			end
		end
		local u_Point = g_tab("TAB_Arrangment",formationid or lineup.formationid,"u_Point")
		self:chanegFormation(formationid or lineup.formationid,self:gotoBattlePoint(heroids, u_Point))
		local newline = self:gotoBattlePoint(nowHeroIds, u_Point)
		return newline
	else 	
		for i , v in ipairs(cacheinfo) do
			if GameConst.FIGHT_TYPE_3002 ~= self._type then
				local isSunAndBase = false
				if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 1 then
					print(debug.traceback())
					if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid  then
						table.insert(nowHeroIds,v.id)
					end
				else
					if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid and not ResonanceCache.checkLineSunAndBase({id = v.id},lineup) and not ResonanceCache.checkLineSunAndBase({id = v.id},newlineup) then
						table.insert(nowHeroIds,v.id)
						table.insert(newlineup.heroid,v.id)
					end
				end	
				if table.indexOf(self.raceFightGround,self._type) and self._args.race and g_raceTower[self._args.race].Limite ~= 0 then
					if #nowHeroIds >= tonumber( g_raceTower[self._args.race].Limite) then
						break
					end
				else
					if #nowHeroIds >= 5 then
						break
					end
				end
			else
				-- if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid then
				-- 	table.insert(nowHeroIds,v.id)
				-- end
				local hp_percent = v.hp_percent or 100
				local isHave = false
				if hp_percent > 0 then
					for _i,_v in ipairs(heroConfig) do
						if v.configid == _v.configid then
							isHave = true
							break
						end
					end
					if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 1 then
						if not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid then
							table.insert(nowHeroIds,v.id)
							-- table.insert(heroConfig,v)
							num = num - 1
						end
					else
						if  not self:haveFightMaxSame(nowHeroIds,v.id) and v.id ~= lineup.relieferid and not ResonanceCache.checkLineSunAndBase({id = v.id},lineup) and not ResonanceCache.checkLineSunAndBase({id = v.id},newlineup) then
							table.insert(nowHeroIds,v.id)
							table.insert(newlineup.heroid,v.id)
							num = num - 1
						end
					end

					
					if num <= 0 then
						break
					end
				end
			end
		end
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")

		return self:gotoBattlePoint(nowHeroIds, u_Point)
	end	
end

--上阵规则
function UILine:gotoBattlePoint(nowHeroIds, u_Point)
	local newLineHeros = {
		0,0,0,0,0,0,0,0,0
	}
	for g,HeroArrange in ipairs(g_tabSrc("TAB_GotoBattle")) do
		local TypeHeros = self:getHerosByHeroType(nowHeroIds,HeroArrange.HeroType)
		for i,heroid in ipairs(TypeHeros) do
			for i_,arrangeid in ipairs(HeroArrange.u_Arrange) do      --2023/6/28 改回读u_Arrange
 			-- for arrangeid=1,10 do
				if table.indexof(u_Point,arrangeid) and newLineHeros[arrangeid] == 0 then
					newLineHeros[arrangeid] = heroid
					break
				end
			end
		end
	end
	return newLineHeros
end

function UILine:getcheckIsLineUp()
	local isTrue = false
	local isLineHero = false 
	local heros = {}
	for i,v in ipairs(self.lineups[self.line_index].heroid) do
		if v ~= 0 then
			table.insert(heros,v)
		end
	end
	-- if self.lineups[self.line_index].relieferid ~= 0 then
	-- 	table.insert(heros,self.lineups[self.line_index].relieferid)
	-- end
	local hasFormat = false
	for i,v in ipairs(self.checkLineData) do
		if v.Type == 22 then
			hasFormat = true
			if self.lineups[self.line_index].formationid == v.Progress  then
				isTrue = true
			end
		else 
			local num = 0
			local type = v.u_HeroNumber[1][1]
			local heroNum = v.u_HeroNumber[1][3]
			local condition = v.u_HeroNumber[1][4]
			for _i,_v in ipairs(heros)do
				local hero = HeroCache.getHeroInfo(_v)
				local heroData = g_tab("TAB_Hero",hero.configid)
				if type == 1 and heroData.HeroRace == v.u_HeroNumber[1][2] then
					num = num + 1
				elseif type == 2 and heroData.HeroType == v.u_HeroNumber[1][2] then
					num = num + 1
				end
			end
			if condition == 0 and heroNum == num then
				isLineHero = true
			elseif condition == 1 and num >= heroNum then
				isLineHero = true
			elseif condition == 2 and num <= heroNum then
				isLineHero = true
			end 
		end
	end
	if not hasFormat then
		isTrue = true
	end
	if #self.checkLineData <= 1 and hasFormat then
		isLineHero = true
	end
	return isLineHero and isTrue
end

function UILine:checkIsAcc(lineup)
	if ThreeWaysCache.battleData.Limit then
		local data = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
		local heroids = {}
		for i,v in ipairs(lineup.heroid) do
			table.insert(heroids,v)
		end
		table.insert(heroids,lineup.relieferid)
		-- local num = 0
		for i,v in ipairs(heroids) do
			local hero = HeroCache.getHeroInfo(v)
			if hero then
				local heroData = g_tab("TAB_Hero",hero.configid)
				if data.u_HeroRace[1] ~= 0 then
					if not table.indexOf(data.u_HeroRace,heroData.HeroRace) and heroData.HeroRace ~= 7  then
						 -- g_openTips(data.s_Des)
						 return false
					end	
				end	
				if data.u_HeroType[1] ~= 0 then
					if not table.indexOf(data.u_HeroType,heroData.HeroType) and heroData.HeroRace ~= 7 then
						 -- g_openTips(data.s_Des)
						return false
					end	
				end	
			end	
		end
		
		for i,v in ipairs(data.u_HeroNumber) do
			local num = 0
			local heroRace7 = 0
			if v[4] == 1 then
				for k,p in ipairs(heroids) do
					local hero = HeroCache.getHeroInfo(p)
					if hero then
						local heroData = g_tab("TAB_Hero",hero.configid)
						if v[1] == 1 and (v[2] == heroData.HeroRace or  heroData.HeroRace ==7)  then
							num = num + 1
							if heroData.HeroRace ==7 then
								heroRace7 = heroRace7 + 1
							end
						elseif v[1] == 2 and heroData.HeroType == v[2] then
							-- if  heroData.HeroType == v[2] then
							num = num + 1
							-- end
						end	
					end
				end
				if heroRace7 > data.Limit then
					return false,string.format(g_getStrById(4597),data.Limit)
				end
				if num < v[3] then
					return false
				end	
			elseif v[4] == 2 then
				for k,p in ipairs(heroids) do
					local hero = HeroCache.getHeroInfo(p)
					if hero then
						local heroData = g_tab("TAB_Hero",hero.configid)
						if v[1] == 1 and (v[2] == heroData.HeroRace )  then
							num = num + 1
						elseif v[1] == 2 and heroData.HeroType == v[2] then
							-- if  heroData.HeroType == v[2] then
							num = num + 1
							-- end
						end	
						
					end
							
				end
				if num > v[3] then
					return false
				end
			elseif 	v[4] == 0 then 
				for k,p in ipairs(heroids) do
					local hero = HeroCache.getHeroInfo(p)
					if hero then
						local heroData = g_tab("TAB_Hero",hero.configid)
						if v[1] == 1 and (v[2] == heroData.HeroRace )  then
							num = num + 1
						elseif v[1] == 2 and heroData.HeroType == v[2] then
							num = num + 1
						end	
						
					end
							
				end
				if num < v[3] then
					for k,p in ipairs(heroids) do
						local hero = HeroCache.getHeroInfo(p)
						if hero then
							local heroData = g_tab("TAB_Hero",hero.configid)
							if v[1] == 1 and ( heroData.HeroRace == 7 )  then
								num = num + 1
							elseif v[1] == 2 and heroData.HeroType == v[2] then
								num = num + 1
							end	
							
						end
						if num == v[3] then
							break
						end			
					end
				end	
				if num ~= v[3] then
					return false
				end	
			end	
		end

		return true
	else
		return true
	end	
end

--一键上阵
function UILine:oneKeyLineup( ... )
	if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver(true)
    end
	if self:getchallengeButtonEnable() then
		return
	end
	local newLine
	if self._type == GameConst.FIGHT_TYPE_10002  then
		local hasone = {}
		local oneConfig = {}
		for i,v in ipairs(self.lineups) do
			if i ~= self.line_index then
				for j,k in ipairs(v.heroid) do
					if not table.indexOf(hasone, k) then
						table.insert(hasone, k)
					end
				end
				if not table.indexOf(hasone, v.relieferid) then
					table.insert(hasone, v.relieferid)
				end
			end
		end
		local datas = {}
		local rank = CompetitionCache.getMyRank()
		for i,v in pairs(LocalData.getNationalRank(rank)) do
			if not table.indexOf(hasone, v.id) and v.id ~= self.lineups[self.line_index].relieferid then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if not table.indexOf(ActivityCache.gethandbookData(), v.configid)  then
					if HeroRace == self.selectRace then
						table.insert(datas,v)
					end
					if self.selectRace == 6 then
						table.insert(datas,v)
					end
				end
			end
		end
		newLine = {}
		table.sort(datas, function(a, b) 
			if a.herofight ~= b.herofight then
				return a.herofight > b.herofight
			end
		end)
		for i,v in ipairs(datas) do
			if i <= 5 then
				table.insert(newLine,v.id)
			end
		end
		local lineup = self:getLineupByIndex()
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")

		newLine = self:gotoBattlePoint(newLine, u_Point)
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		local hasone = {}
		for i,v in ipairs(self.lineups) do
			if i ~= self.line_index then
				for j,k in ipairs(v.heroid) do
					if not table.indexOf(hasone, k) then
						table.insert(hasone, k)
					end
				end
			end
		end
		local datas = {}
		local ids = {}
		for i,v in pairs(self.heros17000) do
			if not table.indexOf(hasone, v.id) and not table.indexOf(ids,v.configid) then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if HeroRace == self.selectRace then
					table.insert(datas,v)
					table.insert(ids,v.configid)
				end
				if self.selectRace == 6 then
					table.insert(datas,v)
					table.insert(ids,v.configid)
				end
			end
		end
		newLine = {}
		table.sort(datas, function(a, b) 
			if a.fight ~= b.fight then
				return a.fight > b.fight
			end
		end)
		for i,v in ipairs(datas) do
			if i <= 5 then
				table.insert(newLine,v.id)
			end
		end
		local lineup = self:getLineupByIndex()
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
		newLine = self:gotoBattlePoint(newLine, u_Point)
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		local hasone = {}
		local oneConfig = {}
		for i,v in ipairs(self.lineups) do
			if i ~= self.line_index then
				for j,k in ipairs(v.heroid) do
					if not table.indexOf(hasone, k) then
						table.insert(hasone, k)
					end
					if k ~= 0 then
						local heroData = HeroCache.getHeroInfo(k)
						if not table.indexOf(oneConfig, heroData.configid) then
							table.insert(oneConfig, heroData.configid)
						end
					end
				end
				if not table.indexOf(hasone, v.relieferid) then
					table.insert(hasone, v.relieferid)
				end
				if v.relieferid ~= 0 then
					if not table.indexOf(oneConfig, v.relieferid) then
						table.insert(oneConfig, HeroCache.getHeroInfo(v.relieferid).configid)
					end
				end
			end
		end
		local datas = {}
		local ids = {}
		for i,v in pairs(HeroCache.heroInfo) do
			if not table.indexOf(hasone, v.id) and v.id ~= self.lineups[self.line_index].relieferid then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if not table.indexOf(ActivityCache.gethandbookData(), v.configid) and not table.indexOf(ids,v.configid) and not table.indexOf(oneConfig,v.configid) then
					if HeroRace == self.selectRace then
						table.insert(datas,v)
						table.insert(ids,v.configid)
					end
					if self.selectRace == 6 then
						table.insert(datas,v)
						table.insert(ids,v.configid)
					end
				end
			end
		end
		newLine = {}
		table.sort(datas, function(a, b) 
			if a.fight ~= b.fight then
				return a.fight > b.fight
			end
		end)
		if not CrosspvpCache.heroNum then
			CrosspvpCache.setheroNumAndcost()
		end
		local num = CrosspvpCache.heroNum
		local lineup = self:getLineupByIndex()
		if lineup.relieferid ~= 0 then
			num = num - 1
		end
		for i,v in ipairs(datas) do
			if i <= num then
				table.insert(newLine,v.id)
			end
		end
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
		newLine = self:gotoBattlePoint(newLine, u_Point)
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		local hasone = {}
		local oneConfig = {}
		for i,v in ipairs(self.lineups) do
			if i ~= self.line_index then
				for j,k in ipairs(v.heroid) do
					if not table.indexOf(hasone, k) then
						table.insert(hasone, k)
					end
					if k ~= 0 then
						local heroData = HeroCache.getHeroInfo(k)
						if not table.indexOf(oneConfig, heroData.configid) then
							table.insert(oneConfig, heroData.configid)
						end
					end
				end
				if not table.indexOf(hasone, v.relieferid) then
					table.insert(hasone, v.relieferid)
				end
				if v.relieferid ~= 0 then
					if not table.indexOf(oneConfig, v.relieferid) then
						table.insert(oneConfig, HeroCache.getHeroInfo(v.relieferid).configid)
					end
				end
			end
		end
		local datas = {}
		local ids = {}
		for i,v in pairs(HeroCache.heroInfo) do
			if not table.indexOf(hasone, v.id) and v.id ~= self.lineups[self.line_index].relieferid then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if not table.indexOf(ActivityCache.gethandbookData(), v.configid) and not table.indexOf(ids,v.configid) and not table.indexOf(oneConfig,v.configid) then
					if HeroRace == self.selectRace then
						table.insert(datas,v)
						table.insert(ids,v.configid)
					end
					if self.selectRace == 6 then
						table.insert(datas,v)
						table.insert(ids,v.configid)
					end
				end
			end
		end
		newLine = {}
		table.sort(datas, function(a, b) 
			if a.fight ~= b.fight then
				return a.fight > b.fight
			end
		end)
		for i,v in ipairs(datas) do
			if i <= 5 then
				table.insert(newLine,v.id)
			end
		end
		local lineup = self:getLineupByIndex()
		local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
		newLine = self:gotoBattlePoint(newLine, u_Point)
	-- elseif  self._type == GameConst.FIGHT_TYPE_19000  then
 --    	local hasone = {}
	-- 	local oneConfig = {}
	-- 	for i,v in ipairs(self.lineups) do
	-- 		if i ~= self.line_index then
	-- 			for j,k in ipairs(v.heroid) do
	-- 				if not table.indexOf(hasone, k) then
	-- 					table.insert(hasone, k)
	-- 				end
	-- 			end
	-- 			if not table.indexOf(hasone, v.relieferid) then
	-- 				table.insert(hasone, v.relieferid)
	-- 			end
	-- 		end
	-- 	end
 --    	data = {}
 --    	if  ThreeWaysCache.battleData.Limit then
	--     		-- if not table.indexOf(hasone, v.id) and v.id ~= self.lineups[self.line_index].relieferid then
	--     	local data2 = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
	--        	for i,v in ipairs(datas) do
	--     		local heroData = g_tab("TAB_Hero",v.configid) 

	-- 			if data2.u_HeroType[1] == 0 and data2.u_HeroRace[1] ~= 0 and (table.indexOf(data2.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
	-- 				table.insert(data,v)
	-- 			elseif data2.u_HeroType[1] ~= 0 and data2.u_HeroRace[1] == 0 and table.indexOf(data2.u_HeroType,heroData.HeroType) then
	-- 				table.insert(data,v)
	-- 			elseif data2.u_HeroType[1] ~= 0 and data2.u_HeroRace[1] ~= 0 and (table.indexOf(data2.u_HeroType,heroData.HeroType) or (table.indexOf(data2.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7)) then
	-- 				table.insert(data,v)
	-- 			end
	--     	end	
	--     end	
	else
	 	newLine = self:getFightMaxFiveHero()
	end
	local lineup = self:getLineupByIndex()
	local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
	-- dump(lineup)
	for i,v in ipairs(lineup.heroid) do  
		local heroid = v
		lineup.heroid[i] = newLine[i]
		if heroid ~= 0 then
			self:updateHeroById(heroid)
		end
		self:drawLineupByPos(i)
		self:updateHeroById(newLine[i])
	end
	self:updateFormationActive()
	self:drawFormationPoint()
	if self._type == GameConst.FIGHT_TYPE_17000 then
		for _i,_v in ipairs(self.lineups) do
			-- if _i > self._args.monsterNum then
			-- 	break
			-- end
			-- dump("发送次数",_i)
	        local reader = duelking_pb.MSG_DUELKING_SAVELINE_REQ()
	        reader.floorid = self._args.curLevel
	        -- dump("发送的英雄数量",#_v.heroid)
	        for i,v in ipairs(_v.heroid) do
	        	local configid = DuelkingCache.getHero(v)
	            reader.lines.heroid:append(configid)
	            if DuelkingCache.duelking[self._args.curLevel].reliefer  and DuelkingCache.duelking[self._args.curLevel].reliefer == configid and DuelkingCache.ishelpHero then
	            	reader.lines.reliefer = configid
	            	reader.lines.relieferpos = i
	            end
	        end
	        reader.lines.formationid = _v.formationid
	        reader.lines.index = _v.index
	        reader.lines.linetype = 1
	        NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SAVELINE_REQ,reader)
		end
	end
	self:changeChnanllgeState()
end

function UILine:getRaceNum(race)
	local lineup = self:getLineupByIndex()
	local num = 0
	for i,v in ipairs(lineup.heroid) do
		if v~= 0 then
			local hero
			if GameConst.FIGHT_TYPE_3002 == self._type then
				hero = ConquerCache.getHeroInfo(v)
			else
				hero = HeroCache.getHeroInfo(v, self._type)
			end
			local HeroRace = g_tab("TAB_Hero",hero.configid,"HeroRace")
			if HeroRace == race then
				num = num +  1
			end
		end
	end
	return num
end

function UILine:getFormationActiveTab()
	local activeTab = {}
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local active = true
		for k,m in ipairs(v.u_RaceGroup) do
			local race = m[1]
			local num = m[2]
			local raceNum = self:getRaceNum(race)
			if raceNum >= num then
			else
				active = false
			end
		end
		if active then
			if v.Priority == 2 then
				activeTab = {}
			end
			activeTab[v.GroupId] = v
		end
	end
	return activeTab
end

--刷新阵容激活显示
function UILine:updateFormationActive( ... )
	self.Image_my_camp = self.Image_my_camp or g_seekWidgetByName(self._root,"Image_my_camp")
	self.Image_foeline_camp = self.Image_foeline_camp or g_seekWidgetByName(self._root,"Image_my_camp")
	local imageid = self:getFormationImage()
	local Image_camp_frame = g_seekWidgetByName(self.Image_myline, 'Image_camp_frame')
	if self.left7RaceNum and self.left7RaceNum > 0 then
		Image_camp_frame:show()
		g_loadTextureByCode(self.nodes.Image_foeline_camp, "res/icon/Race/race_frame_" .. self.left7RaceNum .. ".png",self)
	else
		Image_camp_frame:hide()
	end
	local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
	if self.left7RaceNum and self.left7RaceNum > 0 and imageid == 99 then
		imageurl = "res/icon/Race/race_27.png"
	end
	g_loadTextureByCode(self.nodes.Image_my_camp, imageurl,self)
	self:drawRaceActiveNum('Image_line_num_', 'Text_line_title_', imageid)
	if self._type > 0 and self._type ~= GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_10002 and not self._args.linein then
		local imageid = self:getFormationImageOther()
		local Image_camp_frame = g_seekWidgetByName(self.Image_foeline, 'Image_camp_frame')
		if self.right7RaceNum and self.right7RaceNum > 0 then
			Image_camp_frame:show()
			g_loadTextureByCode(self.nodes.Image_foeline_camp, "res/icon/Race/race_frame_" .. self.right7RaceNum .. ".png",self)
		else
			Image_camp_frame:hide()
		end
		local imageurl = "res/icon/Race/race_" .. imageid .. ".png"
		if self.right7RaceNum and self.right7RaceNum > 0 and imageid == 99 then
			imageurl = "res/icon/Race/race_27.png"
		end
		g_loadTextureByCode(self.nodes.Image_foeline_camp, imageurl,self)
		self:drawRaceActiveNum('Image_line_other_', 'Text_line_other_', imageid)
	end
	if g_is_ios_check then
		self.Image_myline:setTouchEnabled(false)
		self.Image_foeline:setTouchEnabled(false)
	end
	if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
	else
		self:addReddot(self.__cname, self.nodes.Panel_artifact_my, -17, -17, ArtifactCache.reddotArtifactLines, 1, self.line_type)
		self:showReddot()
	end
	if GAME_NAME == "xiyou" then
		if self:getFormationImageOther() ~= 99 then
			self.nodes.Image_foeline_camp:loadTexture("common_285.png",1)
		else
			self.nodes.Image_foeline_camp:loadTexture("common_286.png",1)
		end

		if self:getFormationImage() ~= 99 then
			self.nodes.Image_my_camp:loadTexture("common_285.png",1)
		else
			self.nodes.Image_my_camp:loadTexture("common_286.png",1)
		end
	end
	self:drawMessage()
end

function UILine:drawRaceActiveNum(Image_line_num_, Text_line_title_, imageid)
	local linepos = {}
	self.formationindex = self.formationindex or 1
	local tabformation = g_tab('TAB_Formation', self.formationindex)
	if imageid < 26 then
		table.sort(self.activeNum, function(a, b)
			return a > b
		end)
		if #tabformation.u_Race >= 3 then
			linepos = {1, 3, 4}
		elseif #tabformation.u_Race >= 2 then
			linepos = {1, 2}
		elseif #tabformation.u_Race >= 1 then
			linepos = {1}
		end
	end
	local indexrace = 0
	for i=1,4 do
		if #self.activeNum == 5 then
			self.nodes[Text_line_title_..i]:setString('')
			self.nodes[Image_line_num_..i]:hide()
		else
			local index = table.indexof(linepos, i)
			if not index then
				self.nodes[Image_line_num_..i]:hide()
				self.nodes[Text_line_title_..i]:setString('')
			else
				indexrace = indexrace + 1
				self.nodes[Image_line_num_..i]:show()
				self.nodes[Text_line_title_..i]:setString(self.activeRaceNum[tabformation.u_Race[indexrace]])
			end
			-- print('self.formationindex', self.formationindex, '#self.activeNum', #self.activeNum, 'index', index, 'indexrace', indexrace, 'tabformation.u_Race[indexrace]', tabformation.u_Race[indexrace], 'self.activeRaceNum[tabformation.u_Race[indexrace]]', self.activeRaceNum[tabformation.u_Race[indexrace]])
		end
	end
end

--获得上阵英雄 战力总和
function UILine:getMyLineFight()
	local lineup = self:getLineupByIndex()
	local fight = 0
	local num = 0
	dump(lineup.heroid)
	for i,v in ipairs(lineup.heroid) do
		if v ~= 0 then
			num = num + 1
			local hero
			if GameConst.FIGHT_TYPE_3002 == self._type then
				hero = ConquerCache.getHeroInfo(v)
			elseif GameConst.FIGHT_TYPE_17000 == self._type then
				fight = g_player.lineups[23][self.line_index].power
				-- dump(fight)
			elseif 	GameConst.FIGHT_TYPE_19000 == self._type and not HeroCache.getHeroInfo(v, self._type) then
				hero = HeroCache.getHeroInfo(v*10000 + v, self._type,true)
			else
				if self._args.leasehero and self._args.leasehero.id == v then
					hero = self._args.leasehero
				else
					hero = HeroCache.getHeroInfo(v, self._type)
				end
			end
			if hero then
				fight = fight + hero.fight
			end
		end
	end
	if lineup.relieferid and lineup.relieferid > 0 then
		local hero
		local v = lineup.relieferid
		if GameConst.FIGHT_TYPE_3002 == self._type then
			hero = ConquerCache.getHeroInfo(v)
		elseif 	GameConst.FIGHT_TYPE_19000 == self._type and not HeroCache.getHeroInfo(v, self._type) then
			hero = HeroCache.getHeroInfo(v*10000 + v, self._type,true)
		else
			if self._args.leasehero and self._args.leasehero.id == v then
				hero = self._args.leasehero
			else
				hero = HeroCache.getHeroInfo(v, self._type)
			end
		end
		if hero  then
			if hero.fight then
				fight = fight + hero.fight
			end	
			if hero.HeroFight then
				fight = fight + hero.HeroFight
			end	
		end
	end
	--print("---fight---",fight)
	return fight,num
end

--绘制界面下方信息
function UILine:drawMessage()
	-- dump("绘制界面战力等信息")
	local Image_myline = g_seekWidgetByName(self.Panel_message,"Image_myline")
	local Text_myfight_num = g_seekWidgetByName(Image_myline,"Text_fight_num")
	local Text_myname = g_seekWidgetByName(Image_myline,"Text_myname")
	local Image_foeline = g_seekWidgetByName(self.Panel_message,"Image_foeline")
	local Text_foename = g_seekWidgetByName(Image_foeline,"Text_foename")
	local Text_fight_num = g_seekWidgetByName(Image_foeline,"Text_fight_num")
	self.Panel_message:show()
	Text_myname:setString(g_player.name)
	if GAME_NAME == "xiyou" then
		local fightp ,num = self:getMyLineFight()
		Text_myfight_num:setString(fightp)
		self.Text_lineon_num:setString(string.format(g_getStrById(2392),num.."/5"))
	else
		local fightp ,num = self:getMyLineFight()
		Text_myfight_num:setString(fightp)
	end
	local levelData
	if self._type == 0 then -- 保存 
		Image_foeline:hide()
	elseif self._type == GameConst.FIGHT_TYPE_10002 then -- 全民竞技场
		if self._args.linein then
			Image_foeline:hide()
		end
		Text_myname:setString(g_player.name)
		if self.isHaveFightCache then
			local power = 0
			for i,v in ipairs(self.battleData.atk.warrior) do
				power = power + v.battlepower
			end
			Text_myfight_num:setString(power)
		else
			if self.linein then
				Text_myfight_num:setString(0)
			else
				if self:checkTempLineupChange(18) then
					Text_myfight_num:setString('???')
				else
					Text_myfight_num:setString(CompetitionCache.def_line[self.line_index].power)
				end
			end
		end
	elseif self.isHaveFightCache then
		if self._type == GameConst.FIGHT_TYPE_7001 then -- 组队赛
			Text_myname:setString(self.leftName)
			local power = 0
			for i,v in ipairs(self.battleData.atk.warrior) do
				power = power + v.battlepower
			end
			Text_myfight_num:setString(power)
		elseif self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_2004 then
			local power = 0
			for i,v in ipairs(self.battleData.atk.warrior) do
				power = power + v.battlepower
			end
			Text_myfight_num:setString(power)
			Text_myname:setString(self.battleData.atk.name)
		end
	else
		-- dump(self._type)
		if self._type == GameConst.FIGHT_TYPE_1001 then -- 关卡挑战
			levelData = g_tab("TAB_Level",g_player.levelid +1)
		elseif self._type == GameConst.FIGHT_TYPE_2003 then -- 猎人
			levelData = g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor)
		elseif self._type == GameConst.FIGHT_TYPE_2000 then -- 关卡挑战
			local tower_process = self.tower_process or g_player.tower_process
			levelData = g_tab("TAB_ClimbTower",tower_process + 1)
		elseif self._type == GameConst.FIGHT_TYPE_5006 then -- 关卡挑战
			levelData = self._args.floorData
		elseif table.indexOf(self.raceFightGround,self._type) then
			levelData = g_raceTower[self._args.race]
		elseif self._type == GameConst.FIGHT_TYPE_2001 then -- 关卡挑战
			-- local tower_process = self.tower_process or g_player.tower_process
			levelData = g_tab("TAB_PurgatoryTower",TowerPurgatoryCache.curlayer + 1)	
		elseif self._type == GameConst.FIGHT_TYPE_3000 then -- 关卡挑战
			levelData = LocalData.instanceData[self.instancetype][self.difficulty]
		elseif self._type == GameConst.FIGHT_TYPE_6001 then -- 混沌之境
			levelData = LocalData.chaosData[self.race][self.level]
		elseif self._type == GameConst.FIGHT_TYPE_4000 then -- 公会副本
			levelData = g_tab("TAB_GuildLevel",GuildCache.myGuildData.curLevel)
		elseif self._type == GameConst.FIGHT_TYPE_3001 then -- 无尽试炼
			levelData = LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid)
		elseif self._type == GameConst.FIGHT_TYPE_3003 then 	--星河神殿
			levelData = g_tab('TAB_Temple', self._args.args.pos)
		elseif self._type == GameConst.FIGHT_TYPE_6002 then 	--次元逆袭
			levelData = g_tab('TAB_BossLevel', self._args.bossindex)
		elseif self._type == GameConst.FIGHT_TYPE_4003 then 	--公会boss
			for i,v in ipairs(g_tabSrc('TAB_GuildBossLevel')) do
				if v.u_Level[1] <= GuildCache.wboosinfo.world_level and GuildCache.wboosinfo.world_level <= v.u_Level[2] then
					levelData = v
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_3004 then 	--公会boss
			levelData = g_tab("TAB_RebornBoss",g_bossData.boss_id)
		elseif self._type == GameConst.FIGHT_TYPE_8000 then 	--觉醒试炼
			levelData = g_tab("TAB_ExtremeTraining",TrainingCache.TrainingCacheData.chapterid)
		elseif self._type == GameConst.FIGHT_TYPE_10001 then 	--觉醒试炼
			levelData = self._args.levelData	
		elseif self._type == GameConst.FIGHT_TYPE_100000 then 	--跨服试炼
			for i,v in ipairs(g_tabSrc('TAB_Trial')) do
				if v.GroupId == self._args.trialact.groupid and v.Difficulty == self._args.trialact.difficulty + 1 then
					levelData = v
					break
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_12000 then     --祁山之战
			for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
				if v.Stage == self._args.stage and v.Level == self._args.level then
					levelData = v
					self.rightName = levelData.s_Name
					break
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_17000 then     --决斗王国
			for i,v in ipairs(DuelkingCache.alllevel) do
				if self._args.curIndex == i then
					levelData = v
					break
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			levelData = self._args.levelData
		elseif self._type == GameConst.FIGHT_TYPE_19000 then
			levelData = ThreeWaysCache.battleData	
		end
	end
	-- dump(levelData)
	self.foeline_Text_foename = Text_foename
	
	Text_fight_num:setString('???')
	self.defText_fight_num = Text_fight_num
	if levelData and levelData.FightValueRecommend then
		Text_fight_num:setString(levelData.FightValueRecommend) 
	end
	if self.isHaveFightCache then
		local power = 0
		for i,v in ipairs(self.battleData.def.warrior) do
			power = power + v.battlepower
		end
		if self._type == GameConst.FIGHT_TYPE_3002 then
			power = self._args.levelData.rival.fightpower
		end
		Text_fight_num:setString(power)
	elseif self._type == GameConst.FIGHT_TYPE_3002 then
		local fightvalue =self._args.rightpower
		Text_fight_num:setString(fightvalue)
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		if self.battleData then
			local power = 0
			for i,v in ipairs(self.battleData.def.warrior) do
				power = power + v.battlepower
			end
			Text_fight_num:setString(power)
		elseif self._args.fightin then
			local line = CompetitionCache.RivalInfo.lineup[self.line_index]
			if line then
				Text_fight_num:setString(line.power)
			else
				Text_fight_num:setString(0)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_5002 and not self.battleData then
		Text_fight_num:setString(ZoneCache.zoneLook.fightvalue)
	elseif self._type == GameConst.FIGHT_TYPE_13002 and not self.battleData then
		Text_fight_num:setString(self._args.changeRivaldata.actor.power)
	elseif self._type == GameConst.FIGHT_TYPE_5004 and not self.battleData and self._args.monsterDatas then
		if self._args.iskingwar and CrosspvpCache.isRivalHideLine(self.line_index) then
			Text_fight_num:setString("???")
		else
			Text_fight_num:setString(self._args.monsterDatas.lineups[self.line_index].fightpower)
		end
	end
	Text_foename:setString(self.rightName)
	g_setLabelScale(Text_foename)
	g_setLabelScale(Text_myname)
	
	if levelData and (Text_fight_num:getString() == '' or Text_fight_num:getString() == '???') then
		local fightvalue = 0
		if self._type == GameConst.FIGHT_TYPE_8000   then
			for i,v in ipairs(levelData.u_Monster[TrainingCache.TrainingCacheData.bossindex]) do
				fightvalue = fightvalue + g_tab("TAB_Monster", v[1], 'MonsterFightValue')
			end

		-- elseif  self._type == GameConst.FIGHT_TYPE_10001 then
		-- 	for i,v in ipairs(levelData.u_Monster[TrainingCache.TrainingCacheData.bossindex]) do
		-- 		fightvalue = fightvalue + g_tab("TAB_Monster", v[1], 'MonsterFightValue')
		-- 	end
		elseif self._type == GameConst.FIGHT_TYPE_3002 then
			fightvalue = ConquerCache.rival.fightpower
		elseif self._type == GameConst.FIGHT_TYPE_5006 then	
			for i,v in ipairs(levelData.u_Monster) do
				fightvalue = fightvalue + g_tab("TAB_MonsterEX", v[1], 'MonsterFightValue')
			end	
		elseif self._type == GameConst.FIGHT_TYPE_17000 then
			for i,v in ipairs(levelData.u_Monster[self.line_index]) do
				fightvalue = fightvalue + g_tab("TAB_Monster", v[1], 'MonsterFightValue')
			end
			Text_foename:setString(self._args.rightName)
		elseif  table.indexOf(self.raceFightGround,self._type) then
			for i,v in ipairs(levelData.u_Monster) do
				fightvalue = fightvalue + g_tab("TAB_MonsterEX", v[1], 'MonsterFightValue')
			end	
		elseif self._type == GameConst.FIGHT_TYPE_2004 then
			for i,v in ipairs(levelData.u_Monster[self.line_index]) do
				fightvalue = fightvalue + g_tab("TAB_Monster", v[1], 'MonsterFightValue')
			end
			Text_foename:setString(self._args.levelData.s_Name)
		elseif self._type == GameConst.FIGHT_TYPE_19000 then
			for i,v in ipairs(levelData.u_Monster) do
				fightvalue = fightvalue + g_tab("TAB_MonsterEX", v[1], 'MonsterFightValue')
			end
			Text_foename:setString(levelData.s_Name)	
		elseif self._type == GameConst.FIGHT_TYPE_5006 then
			for i,v in ipairs(levelData.u_Monster) do
				fightvalue = fightvalue + g_tab("TAB_MonsterEX", v[1], 'MonsterFightValue')
			end
			Text_foename:setString(levelData.s_Name)
		else
			for i,v in ipairs(levelData.u_Monster) do
				fightvalue = fightvalue + g_tab("TAB_Monster", v[1], 'MonsterFightValue')
			end
		end
		if self._type == GameConst.FIGHT_TYPE_3003 then
			Text_fight_num:setString(g_getStrById(3692))
		else
			Text_fight_num:setString(fightvalue)
		end
	end
	self.defText_fight_num:setPositionX(self.nodes.Image_foeline_camp:getPositionX() - self.nodes.Image_foeline_camp:getContentSize().width / 2 - self.defText_fight_num:getContentSize().width)
	local Image_fight = g_seekWidgetByName(self.nodes.Image_foeline, 'Image_fight')
	Image_fight:setPositionX(self.defText_fight_num:getPositionX() - Image_fight:getContentSize().width/2 + 5)

	if GAME_NAME == "xiyou" then

		local lineup = self:getLineupByIndex()
		local races = {}
		for i,v in ipairs(lineup.heroid) do
			if v ~= 0 then
				local hero
				if GameConst.FIGHT_TYPE_3002 == self._type then
					hero = ConquerCache.getHeroInfo(v)
				else
					if self._args.leasehero and self._args.leasehero.id == v then
						hero = self._args.leasehero
					else
						hero = HeroCache.getHeroInfo(v)
					end
				end
				local ra = g_tab("TAB_Hero",hero.configid,"HeroRace")
				table.insert(races,ra)
			end
		end

		for i=1,5 do
			local Image_race_activate_p = g_seekWidgetByName(self.Panel_message,"Image_race_activate_"..i)
			local Image_race_activate = g_seekWidgetByName(Image_race_activate_p,"Image_race_activate")
			local Image_activate_select = g_seekWidgetByName(Image_race_activate_p,"Image_activate_select")

			if races[i] then
				g_loadTextureByCode(Image_race_activate , "icon/Race/race_".. races[i].. ".png")
				Image_race_activate:show()
				Image_activate_select:show()
			else
				Image_race_activate:hide()
				Image_activate_select:hide()
			end
		end

	end
end

function UILine:getFormationImage( ... )
	-- local datas = self:getFormationActiveTab()
	local datas = self:iconType("lift")
	local formationids = {}
	for k,v in pairs(datas) do
		table.insert(formationids,v.GroupId)
	end
	for i,v in ipairs(g_tabSrc("TAB_Formation")) do
		if #v.u_Race == #formationids then
			local allHave = true
			for k,m in ipairs(formationids) do
				if not table.indexof(v.u_Race,m) then
					allHave = false
				end
			end
			if allHave then
				self.formationindex = i
				return v.Icon
			end
		end
	end
	return 0
end

function UILine:getFormationImageOther( ... )
	-- local datas = self:getotherFormationTab()
	local datas = self:iconType("right")
	local formationids = {}
	for k,v in pairs(datas) do
		table.insert(formationids,v.GroupId)
	end
	for i,v in ipairs(g_tabSrc("TAB_Formation")) do
		if #v.u_Race == #formationids then
			local allHave = true
			for k,m in ipairs(formationids) do
				if not table.indexof(v.u_Race,m) then
					allHave = false
				end
			end
			if allHave then
				self.formationindex = i
				return v.Icon
			end
		end
	end
	return 0
end


function UILine:iconType(_type)
	self.activeTab = {}
	local activeNum = {}
	for i,v in ipairs(g_tabSrc("TAB_ArrangmentAtt")) do
		local active = true
		for k,m in ipairs(v.u_RaceGroup) do
			local race = m[1]
			local num = m[2]
			local raceNum 
			if _type == "right" then
				 raceNum = self:getRaceNumRight(race)
				 if race == 7 then
				 	self.right7RaceNum = raceNum
					raceNum = 0
				end
			else
				 raceNum = self:getRaceNumLift(race)
				 if race == 7 then
				 	self.left7RaceNum = raceNum
					raceNum = 0
				end
			end
			if raceNum >= num then
				activeNum[race] = raceNum
			else
				active = false
			end
		end
		if active then
			if v.Priority == 2 then
				self.activeTab = {}
			end
			
			self.activeTab[v.GroupId] = v
		end
	end
	self.activeNum = {}
	self.activeRaceNum = activeNum
	for k,v in pairs(activeNum) do
		table.insert(self.activeNum,v)
	end
	return self.activeTab
end

function UILine:getRaceNumRight(race)

	-- local datas = self:getotherFormationTab()
	-- local num = 0
	-- for i,v in pairs(datas) do
	-- 	num = num + 1
	-- end

	local raceTypes = {}
	if self.isHaveFightCache then
		for i,v in ipairs(self.battleData.def.warrior) do
			if v.wtype == 1 or v.wtype == 4 then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if not HeroRace then
					HeroRace = g_tab("TAB_Monster",v.configid,"HeroRace")
					if  table.indexOf(self.raceFightGround,self._type) then
						HeroRace = g_tab("TAB_MonsterEX",v.configid,"HeroRace")
					elseif self._type == GameConst.FIGHT_TYPE_5006 then
						HeroRace = g_tab("TAB_MonsterEX",v.configid,"HeroRace")
					end
				end

				table.insert(raceTypes,HeroRace)
			end
		end
	else
		self.defence_u_Monster = self.defence_u_Monster or {}
		for i,v in ipairs(self.defence_u_Monster) do
			local monsterId = v[1]
			local HeroRace = g_tab("TAB_Monster",monsterId,"HeroRace")
			if self._type == GameConst.FIGHT_TYPE_10002 then
				HeroRace = g_tab("TAB_Hero",monsterId,"HeroRace")
			elseif self._type == GameConst.FIGHT_TYPE_5002 then
				HeroRace = g_tab("TAB_Hero",monsterId,"HeroRace")
			elseif  table.indexOf(self.raceFightGround,self._type) then
				HeroRace = g_tab("TAB_MonsterEX",monsterId,"HeroRace")
			elseif self._type == GameConst.FIGHT_TYPE_19000 then
				HeroRace = g_tab("TAB_MonsterEX",monsterId,"HeroRace")
			elseif self._type == GameConst.FIGHT_TYPE_5004 then
				HeroRace = g_tab("TAB_Hero",monsterId,"HeroRace")
			elseif self._type == GameConst.FIGHT_TYPE_5006 then
				HeroRace = g_tab("TAB_MonsterEX",monsterId,"HeroRace")
			elseif self._type == GameConst.FIGHT_TYPE_3002 then
				if self._args.levelData.block_type == 7 then
					HeroRace = g_tab("TAB_Monster",monsterId,"HeroRace")
				else
					HeroRace = g_tab("TAB_Hero",monsterId,"HeroRace")
				end
			end
			-- print("====================",HeroRace,monsterId,g_tab("TAB_Monster",monsterId,"s_Name"))
			table.insert(raceTypes,HeroRace)
		end
	end
	self.rightRaceTypes = raceTypes

	local num = 0
	for i,v in ipairs(raceTypes) do
		if v == race then
			num = num +  1
		end
	end
	return num
end

function UILine:getRaceNumLift(race)
	local raceTypes = {}
	if self.isHaveFightCache then
		for i,v in ipairs(self.battleData.atk.warrior) do
			if v.wtype == 1 or v.wtype == 4 then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				table.insert(raceTypes,HeroRace)
			end
		end
	else
		local lineup = self:getLineupByIndex()
		for i,v in ipairs(lineup.heroid) do
			if v ~= 0 then
				local hero
				if GameConst.FIGHT_TYPE_3002 == self._type then
					hero = ConquerCache.getHeroInfo(v)
				elseif GameConst.FIGHT_TYPE_17000 == self._type then
					if HeroCache.getHeroInfo(v, self._type) then
						hero = HeroCache.getHeroInfo(v, self._type)
					elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
						hero = DuelkingCache.getrelieferinfo(self._args.curLevel)
					end
				elseif GameConst.FIGHT_TYPE_19000 == self._type and not HeroCache.getHeroInfo(v, self._type) then
					hero =  table.clone(g_tab("TAB_StoneOceanSupport",v))
				else
					if self._args.leasehero and self._args.leasehero.id == v then
						hero = self._args.leasehero
					else
						hero = HeroCache.getHeroInfo(v, self._type)
					end
				end
				local HeroRace = g_tab("TAB_Hero",hero.configid,"HeroRace")
				table.insert(raceTypes,HeroRace)
			end
		end
	end
	self.leftRaceTypes = raceTypes

	local num = 0
	for i,v in ipairs(raceTypes) do
		if v == race then
			num = num +  1
		end
	end
	return num
end

function UILine:showFormation( ... )
	if self.isHaveFightCache then
	else
		g_openDlgWithName("UILineArray",nil,{line_type = self.line_type,line_index = self.line_index,parentUI = self,lineups = self.lineups})
	end
end

--点击英雄 阵容上的
function UILine:touchHeroPanels(sender,_type)
print("self.initreliefers",self.initreliefers)
	if self:getchallengeButtonEnable() then
		return
	end
	if self.fightIsBegin then
		return
	end
	print("self.initreliefers",self.initreliefers)
	if not self.initreliefers then
		return
	end
	if  _type == TOUCH_EVENT_BEGAN and sender == self.nodes.Panel_help_me_hero and self.nodes.Panel_help_me_effect.light and self.nodes.Panel_help_me_effect.light:isVisible() then
		return g_showTipsById(2431)
	end
	local size = sender:getContentSize()
	if _type == TOUCH_EVENT_BEGAN then
		if sender.heroid == 0 then
			return
		end
		sender.canTouch = true
		sender.initTouchPos = sender:getTouchBeganPosition()
		sender.initPos = cc.p(sender:getPosition())
		sender:setLocalZOrder(50)
	elseif _type == TOUCH_EVENT_MOVED then
		if sender.heroid == 0 then
			return
		end

		local touchPos = sender:getTouchMovePosition()

		if math.abs(touchPos.x - sender.initTouchPos.x) < 8 and math.abs(touchPos.y - sender.initTouchPos.y) < 8 then
			return
		end

		local movex = sender.initPos.x + (touchPos.x - sender.initTouchPos.x)
		local movey = sender.initPos.y + (touchPos.y - sender.initTouchPos.y)
		sender:setPosition(movex,movey)
		sender.canTouch = false
		if self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 or self._type == GameConst.FIGHT_TYPE_2004 then
			-- local count = 0
			-- for i,v in ipairs(self.myPanelHeros) do
			-- 	if v.heroid and v.heroid ~= 0 then
			-- 		count = count + 1
			-- 	end
			-- end
			-- if count >= CrosspvpCache.heroNum then
			-- 	for i,v in ipairs(self.Image_hero_lines) do
			-- 		if i <= 9 then
			-- 			if self.myPanelHeros[i].heroid == 0 then
			-- 				v:hide()
			-- 			else
			-- 				v:show()
			-- 			end
			-- 		end
			-- 	end
			-- else
				local lineup = self:getLineupByIndex()
				for i,v in ipairs(self.Image_hero_lines) do
					if i <= 9 then
						if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
							v:show()
						else
							v:hide()
						end
					end
				end
		elseif  table.indexOf(self.raceFightGround,self._type) and self._args.race and g_raceTower[self._args.race].Limite ~= 0 then
			local lineup = self:getLineupByIndex()
			for i,v in ipairs(self.Image_hero_lines) do
				if i <= 9 then
					if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
						v:show()
					else
						v:hide()
					end
				end
			end
		end
		-- --print("=========",x,y)
	elseif _type == TOUCH_EVENT_ENDED then
		if sender.heroid == 0 then
			return
		end
		if sender.canTouch then
			self:removeHeroId(sender)
			self:updateHeroById(sender.heroid)
			self:drawLineupByPos(sender.index)
			self:updateFormationActive()
			self:drawFormationPoint()
			if self._type == GameConst.FIGHT_TYPE_17000 then
				for _i,_v in ipairs(self.lineups) do
					-- dump("发送次数",_i)
			        local reader = duelking_pb.MSG_DUELKING_SAVELINE_REQ()
			        reader.floorid = self._args.curLevel
			        -- dump("发送的英雄数量",#_v.heroid)
			        for i,v in ipairs(_v.heroid) do
			        	local configid = DuelkingCache.getHero(v)
			            reader.lines.heroid:append(configid)
			            if DuelkingCache.duelking[self._args.curLevel].reliefer  and DuelkingCache.duelking[self._args.curLevel].reliefer == configid and DuelkingCache.ishelpHero then
			            	reader.lines.reliefer = configid
			            	reader.lines.relieferpos = i
			            end
			        end
			        reader.lines.formationid = _v.formationid
			        reader.lines.index = _v.index
			        reader.lines.linetype = 1
			        NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SAVELINE_REQ,reader)
				end


			end
			--dump(self:getLineupByIndex())
		else
			self:checkIsChange(sender,cc.p(sender:getPositionX()+size.width/2,sender:getPositionY() +size.height/2),sender.index)
			sender:setPosition(sender.initPos)			
		end
		sender:setLocalZOrder(sender.initLocalZOrder)
		-- g_scheduleNodeAction(self._root,handler(self,self.drawMyLine))
		-- self:drawMyLine()
		if (self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32) and not self._args.iskingwar then
			local count = 0
			for i,v in ipairs(self.myPanelHeros) do
				if v.heroid and v.heroid ~= 0 then
					count = count + 1
				end
			end
			local lineup = self:getLineupByIndex()
			if lineup.relieferid ~= 0 then
				count = count + 1
			end
			if count >= CrosspvpCache.heroNum then
				for i,v in ipairs(self.Image_hero_lines) do
					if i <= 9 then
						if self.myPanelHeros[i].heroid == 0 then
							v:hide()
						else
							v:show()
						end
					end
				end
			else
				for i,v in ipairs(self.Image_hero_lines) do
					if i <= 9 then
						if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
							v:show()
						else
							v:hide()
						end
					end
				end
			end
		elseif  table.indexOf(self.raceFightGround,self._type) and self._args.race and g_raceTower[self._args.race].Limite ~= 0 then
			local count = 0
			for i,v in ipairs(self.myPanelHeros) do
				if v.heroid and v.heroid ~= 0 then
					count = count + 1
				end
			end
			local lineup = self:getLineupByIndex()
			if lineup.relieferid ~= 0 then
				count = count + 1
			end
			if count >= g_raceTower[self._args.race].Limite then
				for i,v in ipairs(self.Image_hero_lines) do
					if i <= 9 then
						if self.myPanelHeros[i].heroid == 0 then
							v:hide()
						else
							v:show()
						end
					end
				end
			else
				for i,v in ipairs(self.Image_hero_lines) do
					if i <= 9 then
						if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
							v:show()
						else
							v:hide()
						end
					end
				end
			end
		end
		self:changeChnanllgeState()
	elseif _type == TOUCH_EVENT_CANCELED then
		if sender.heroid == 0 then
			return
		end
		sender:setPosition(sender.initPos)
		sender:setLocalZOrder(sender.initLocalZOrder)
		-- self:drawMyLine()
		-- g_scheduleNodeAction(self._root,handler(self,self.drawMyLine))
	end
end

function UILine:checkIsFormationPos(pos)
	local line = self:getLineupByIndex()
	local arrangmentData = g_tab("TAB_Arrangment",line.formationid)
	for i,v in ipairs(arrangmentData.u_Point) do
		if v == pos then
			return true
		end
	end
	if pos == 0 then
		return true
	end
end
--检查是否需要交换位置
--sender,cc.p(sender:getPositionX()+size.width/2,sender:getPositionY() +size.height/2),sender.index
function UILine:checkIsChange(sender,pos,index)
	local size = sender:getContentSize()
	local newIndex = 0
	local PanelHeros = table.clone(self.myPanelHeros)
	if self.isRelieferOpen  then 
		table.insert(PanelHeros, self.nodes.Panel_help_me_hero)
	end
	for i,Panel_hero in ipairs(PanelHeros) do
		-- dump(i)
		local worldPos = cc.p(sender:getPosition())
		worldPos.y = worldPos.y + Panel_hero:getContentSize().height/2
		local initPos = Panel_hero.initPos
		local ret = cc.rect(initPos.x - Panel_hero:getContentSize().width/2 , initPos.y, Panel_hero:getContentSize().width, Panel_hero:getContentSize().height)
		if cc.rectContainsPoint(ret,worldPos) then
			if index == Panel_hero.index then
				return
			end
			if not self:checkIsFormationPos(Panel_hero.index) then
				return
			end
			newIndex = Panel_hero.index
			local data = self:getLineupByIndex()
			local heroid1 = 0
			local heroid2 = 0
			for i,v in ipairs(data.heroid) do
				if i == index  then
					heroid1 = v
				elseif i == newIndex  then
					heroid2 = v
				end
			end
			if 0 == index then
				heroid1 = data.relieferid
			elseif 0 == newIndex then
				heroid2 = data.relieferid
			end
			for i,v in ipairs(data.heroid) do
				if i == index then
					data.heroid[i] = heroid2
				elseif i == newIndex  then
					data.heroid[i] = heroid1
				end
			end
			if 0 == index then
				data.relieferid = heroid2
			elseif 0 == newIndex then
				data.relieferid = heroid1
			end
			self:drawLineupByPos(index, nil, heroid2)
			self:drawLineupByPos(newIndex, nil, heroid1)
			self:drawFormationPoint()
			break
		end
	end
	self:updateFormationActive()
end

--退出界面，阵容保存检测
function UILine:closeUI(sender)
	if self._type == 0 then
		if sender then --主动保存不提示
			for k,v in pairs(self.ListView_sort:getItems()) do
				if self:checkTempLineupChange(v.data.line_type) then
					return  g_openDlgWithName("UISureAgain"):setData(g_getStrById(414),function ()
						        for k,v in pairs(self.ListView_sort:getItems()) do
									if self:checkTempLineupChange(v.data.line_type) then
										if v.data.line_type == 32 then
											local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
											local line_type = v.data.line_type
											reader.lineuptype = v.data.line_type
											for j,m in ipairs(self.tempLineups[line_type]) do
												local lineups = reader.lineups:add()
												lineups.lineuptype = v.data.line_type
												lineups.index = m.index
												lineups.formationid = m.formationid
												lineups.weaponid = m.weaponid
												lineups.heartenid = m.heartenid
												lineups.relieferid = m.relieferid
												local atknum = 0
												for _i,_v in ipairs(m.heroid) do
													if _v ~= 0 then
														atknum = atknum + 1
													end
													lineups.heroid:append(_v)
												end
												if atknum == 0 then
													self._changeFunc_done = nil
													self.fightIsBegin = nil
													return g_showTipsById(2846)
												end
												for _i,_v in ipairs(m.cards) do
													lineups.cards:append(_v)
												end
											end
											printLog(reader)
											NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
										else
											local canset = false
											local line_type = v.data.line_type
											local lineup = self.tempLineups[line_type][1]
											for i,v in ipairs(lineup.heroid) do
												if v ~= 0 then
													canset = true
												end
											end
											if canset then
												local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
												readerline.lineuptype = lineup.lineuptype
												readerline.index = 0
												readerline.formationid = lineup.formationid
												readerline.weaponid = lineup.weaponid
												readerline.heartenid = lineup.heartenid
												readerline.relieferid = lineup.relieferid
												for i,v in ipairs(lineup.heroid) do
													readerline.heroid:append(v)
												end
												for i,v in ipairs(lineup.cards) do
													readerline.cards:append(v)
												end
												NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
												g_openTips(string.format(g_getStrById(1028), self.formationTypes[k].str))
											else
												g_showTipsById(413)
												self:chanegFormationType(v)
												return
											end
										end
									end
								end
								self:stopAllActions()
								self:closeView()
								if self._args.uifrom then
									if not g_manager:find(self._args.uifrom) then
										g_openDlgWithName(self._args.uifrom,DlgManager._ui,{selectPage = self._args.page or 1})
									else
										g_manager:find(self._args.uifrom):show()	
									end
								else
									if not g_manager:find("UIMyHeroBag") then
										g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
									end
								end
								self:close()
						    end,nil,1, nil, function()
						    	self:stopAllActions()
								self:closeView()
								if self._args.uifrom then
									if not g_manager:find(self._args.uifrom) then
										g_openDlgWithName(self._args.uifrom,DlgManager._ui,{selectPage = self._args.page or 1})
									end
								else
									if not g_manager:find("UIMyHeroBag") then
										g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
									end
								end
								self:close()
							end)
				end
			end
		end
		self:stopAllActions()
		self:closeView()
		if self._args.uifrom then
			if not g_manager:find(self._args.uifrom) then
				g_openDlgWithName(self._args.uifrom,DlgManager._ui,{selectPage = self._args.page or 1})
			else
				g_manager:find(self._args.uifrom):show()	
			end
		else
			if not g_manager:find("UIMyHeroBag") then
				g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
			end
		end
		self:close()
	else
		self:stopAllActions()
		self:closeView()
		if self._args.aviewbase then
			g_closeDlgWithName('UIRechargeTitle')
			if self._args.aviewbase.__outside then
				g_openDlgWithName(self._args.aviewbase.__cname, DlgManager._ui, {outside = self._args.aviewbase.__outside, gmid = self._args.aviewbase.__gmid, argback = self._args.argback}, 9999)
			else
				g_openDlgWithName(self._args.aviewbase.__cname, nil, {outside = self._args.aviewbase.__outside, gmid = self._args.aviewbase.__gmid, argback = self._args.argback})
			end
		end
		if self._args.uifrom then
			local uifrom = self._args.uifrom
			local uifromZOrder = self._args.uifromZOrder
			local uifromParams = self._args.uifromParams
			local uifromZedOrder = self._args.uifromZedOrder
			-- g_city_activity:delayFunc(function()
				if not g_manager:find(self._args.uifrom) then
					if table.indexOf(self.raceFightGround,self._type) then

						for i,v in ipairs(g_tabSrc("TAB_RaceTowerOpen")) do
       						if v.Race == g_raceTower[self._args.race].Type then
       							g_openDlgWithName(uifrom, uifromZOrder, {data = v}, uifromZedOrder)
       							g_raceTower[self._args.race] = nil
       							break
       						end	
    					end
					else	
						g_openDlgWithName(uifrom, uifromZOrder, uifromParams, uifromZedOrder)
					end	
				else
					g_manager:find(self._args.uifrom):show()
				end
			-- end)
		end
		--print('self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close()')
		--print('self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close()')
		--print('self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close()')
		--print('self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close() self:close()')
		self:close()
	end

	if t_test_monster_group then
		t_autoTestMonster()
	end
end

function UILine:removeHeroId(sdata)
	--print("id",id)
	local pos = 0
	local lineup = self:getLineupByIndex()
	for i,v in ipairs(lineup.heroid) do
		if v == sdata.id then
			lineup.heroid[i] = 0
			pos = i
			return pos
		end
	end
	if lineup.relieferid == sdata.id then
		lineup.relieferid = 0
		return 0
	end
end

function UILine:addHeroId(sdata)
	local lineup = self:getLineupByIndex()
	local HeroType
	if GameConst.FIGHT_TYPE_3002 == self._type then
		HeroType = g_tab('TAB_Hero',ConquerCache.getHeroInfo(sdata.id).configid, 'HeroType')
	elseif GameConst.FIGHT_TYPE_17000 == self._type then
		if HeroCache.getHeroInfo(sdata.id, self._type) then
			HeroType = g_tab('TAB_Hero', HeroCache.getHeroInfo(sdata.id, self._type).configid, 'HeroType')
		else
			HeroType = g_tab('TAB_Hero', sdata.configid, 'HeroType')
		end
	elseif GameConst.FIGHT_TYPE_5004 == self._type or self.line_type == 32 then
		local count = 0
		for i,v in ipairs(lineup.heroid) do
			if v ~= 0 then
				count = count + 1
			end 
		end
		if lineup.relieferid ~= 0 then
			count = count + 1
		end
		if not CrosspvpCache.heroNum then
			CrosspvpCache.setheroNumAndcost()
		end
		if count >= CrosspvpCache.heroNum then
			-- if CrosspvpCache.heroNum == 3 then
				self.isHaveTips = true
			-- 	g_showTipsById(4132)
			-- end
			if self._args.iskingwar then
				self.isHaveTips = false
			else
				g_showListTips(string.format(g_getStrById(4225),CrosspvpCache.heroNum))
				return
			end
		end
		if HeroCache.getHeroInfo(sdata.id, self._type) then
			HeroType = g_tab('TAB_Hero', HeroCache.getHeroInfo(sdata.id, self._type).configid, 'HeroType')
		else
			HeroType = g_tab('TAB_Hero', sdata.configid, 'HeroType')
		end
	elseif 	GameConst.FIGHT_TYPE_19000 == self._type  then
		HeroType = g_tab('TAB_Hero', sdata.configid, 'HeroType')

	else
		if sdata.lease == true then
			HeroType = g_tab('TAB_Hero', sdata.configid, 'HeroType')
		else
			HeroType = g_tab('TAB_Hero', HeroCache.getHeroInfo(sdata.id, self._type).configid, 'HeroType')
		end
	end
	local HeroArrange = nil
	for g,arrange in ipairs(g_tabSrc("TAB_GotoBattle")) do
		if arrange.HeroType == HeroType then
			HeroArrange = arrange.u_Arrange
			break
		end
	end
	local u_Point = g_tab("TAB_Arrangment",lineup.formationid, 'u_Point')
	for i,v in ipairs(HeroArrange) do
		if table.indexof(u_Point,v) and lineup.heroid[v] == 0 then
			lineup.heroid[v] = sdata.id
			return v
		end
	end
	if self.isRelieferOpen and lineup.relieferid == 0 then
		lineup.relieferid = sdata.id
		return 0 --援军位
	end
end

function UILine:haveSameConfig(sdata)
	local lineup = self:getLineupByIndex()
	local nowHero
	if GameConst.FIGHT_TYPE_3002 == self._type then
		nowHero = ConquerCache.getHeroInfo(sdata.id)
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		nowHero = sdata
	elseif self._type == GameConst.FIGHT_TYPE_19000 then
		nowHero = HeroCache.getHeroInfo(sdata.id, self._type)
		if not nowHero then
        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
		    nowHero = HeroCache.getHeroInfo(heroId, self._type,true)
		end
	else
		nowHero = HeroCache.getHeroInfo(sdata.id, self._type)
	end
	if sdata.lease == true then
		nowHero = sdata  --援助
	end
	for i,v in ipairs(lineup.heroid) do
		if v ~= 0 then
			local hero = HeroCache.getHeroInfo(v, self._type)
			if GameConst.FIGHT_TYPE_3002 == self._type then
				hero = ConquerCache.getHeroInfo(v, self._type)
			elseif GameConst.FIGHT_TYPE_17000 == self._type then
				if HeroCache.getHeroInfo(v, self._type) then
					hero = HeroCache.getHeroInfo(v, self._type)
				elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
	            	hero = DuelkingCache.getrelieferinfo(self._args.curLevel)
	            end
	        elseif self._type == GameConst.FIGHT_TYPE_19000 then
	        	if not hero then
		        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
				    hero = HeroCache.getHeroInfo(heroId, self._type,true)
				end
			else
				hero = HeroCache.getHeroInfo(v, self._type)
 			end
 			if self._args.leasehero and  self._args.leasehero.id == v then
 				hero = self._args.leasehero
 			end

			if nowHero and nowHero.configid == hero.configid then
				return true
			end
		end
	end
	if HeroCache.getHeroInfo(lineup.relieferid, self._type) and nowHero.configid == HeroCache.getHeroInfo(lineup.relieferid, self._type).configid then
		return true
	end
end

--点击英雄 列表里的
function UILine:touchHeroFunc(sender)
	-- dump(self.lineups)
	print("id",sender.data.id)
	--print("nitem",sender.nitem)
	if self.fightIsBegin then
		return
	end
	if not self.initreliefers then
		return
	end
	if self._type == GameConst.FIGHT_TYPE_10002 then
		for i,v in ipairs(self.lineups) do
			if v.index ~= self.line_index - 1 then
				for j,k in ipairs(v.heroid) do
					if k > 0 and k == sender.data.id then
						return g_showTipsById(2857)
					end
				end
				if v.relieferid == sender.data.id then
					return g_showTipsById(2857)
				end
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		for i,v in ipairs(self.lineups) do
			if v.index ~= self.line_index - 1 then
				for j,k in ipairs(v.heroid) do
					if k > 0 and k == sender.data.id then
						return g_showTipsById(2857)
					end
				end
				if v.relieferid == sender.data.id then
					return g_showTipsById(2857)
				end
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 or self._type == GameConst.FIGHT_TYPE_2004 then
		for i,v in ipairs(self.lineups) do
			if v.index ~= self.line_index - 1 then
				for j,k in ipairs(v.heroid) do
					if k > 0 and k == sender.data.id then
						return g_showTipsById(2857)
					end
					if k > 0 then
						local heroData = HeroCache.getHeroInfo(k)
						if  heroData.configid == sender.data.configid  then
							return g_showTipsById(4332)
						end
					end
				end
				if v.relieferid > 0 then
					local heroData = HeroCache.getHeroInfo(v.relieferid)
					if  heroData.configid == sender.data.configid  then
						return g_showTipsById(4332)
					end
				end
				if v.relieferid == sender.data.id then
					return g_showTipsById(2857)
				end
			end
		end
	elseif table.indexOf(self.raceFightGround,self._type) then
		local count = 0
		local reHero = true
		for i,v in ipairs(self.lineups) do
			if v.index == self.line_index - 1 then
				for _i,_v in ipairs(v.heroid) do
					if _v ~= 0 then
						count = count + 1
					end 
					if _v == sender.data.id then
						reHero = false
					end
				end
			end
		end
		if g_raceTower[self._args.race].Limite ~= 0 and count >= g_raceTower[self._args.race].Limite and reHero then
			return   g_openTips(string.format(g_getStrById(4556),g_raceTower[self._args.race].Limite))
		end
	end
	local pos = nil

	if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 0 then
		print(debug.traceback())
		print(self.line_type,"self.line_type",g_tab("TAB_Arrang",self.line_type,"IsResonance"))
		dump(self:getLineupByIndex())
		dump(sender.data)
		if ResonanceCache.checkLineSunAndBase(sender.data,self:getLineupByIndex()) then
			
			g_showTipsById(4169)
			return 
		end
	end	
	if self:isInLineup(sender.data) then
		if g_manager:find("UIGuildTask") then
			g_checkLearnTaskEnd(true)
			return 
		end
		local Image_line_team = sender.nitem.nodes.Image_line_team
		if Image_line_team then
			Image_line_team:hide()
		end
		sender.nitem.setSelect(false)
		sender.nitem.nodes.Image_help_player:hide()
		pos = self:removeHeroId(sender.data)
	else
		if self:haveSameConfig(sender.data) then
			g_showTipsById(335)
			return
		end
		pos = self:addHeroId(sender.data)
		self:updateHeroById(sender.data.id)
		-- if pos then
		-- 	sender.nitem:setSelect(true)
		-- end
	end
	if pos then
		self:drawLineupByPos(pos, sender.data, nil, true)
		self:updateFormationActive()
	else
		if (GameConst.FIGHT_TYPE_5004 == self._type) and self.isHaveTips then
			
		else
			g_showTipsById(482)
		end
	end
	self:drawFormationPoint()
	if self._type == GameConst.FIGHT_TYPE_17000 and pos then
		for _i,_v in ipairs(self.lineups) do
	        local reader = duelking_pb.MSG_DUELKING_SAVELINE_REQ()
	        reader.floorid = self._args.curLevel
	        for i,v in ipairs(_v.heroid) do
	        	local configid = DuelkingCache.getHero(v)
	            reader.lines.heroid:append(configid)
	            if DuelkingCache.duelking[self._args.curLevel].reliefer  and DuelkingCache.duelking[self._args.curLevel].reliefer == configid and DuelkingCache.ishelpHero then
	            	reader.lines.reliefer = configid
	            	reader.lines.relieferpos = i
	            end
	        end
	        reader.lines.formationid = _v.formationid
	        reader.lines.index = _v.index
	        reader.lines.linetype = 1
	        NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SAVELINE_REQ,reader)
		end
	end
	-- g_openDlgWithName("UIMyHero",DlgManager._view,{allDatas = sender.allDatas,heroData = sender.data,selectRaceType = self.selectRaceTypeHero})
	local guildData = g_tab("TAB_Guide",g_learn_id)
	if guildData and guildData.u_Factor and guildData.u_Factor[1] == g_player.lv then
		if #guildData.u_TypeParameter ~= 0 and  guildData.u_TypeParameter[1][1] then
			local  heroId = guildData.u_TypeParameter[1][1] 
			for i,v in ipairs(self.myPanelHeros) do
				if v.heroid ~= 0 then
					local hero = HeroCache.getHeroInfo(v.heroid, self._type)
					if hero and hero.configid == heroId then
						-- return true
						g_checkLearnTaskEnd(true)
						return 
					end
				end
			end
		end
	end
end

function UILine:checkHeroInLine()
	for i,v in ipairs(self.myPanelHeros) do
		
		
	end
end

-- 战斗震屏
function UILine:createSharkActions(data,flipx)
	local subx = data.NumX
	local suby = data.NumY
	local Loop = data.NumLoop
	local subtime = data.NumSpeed
	local sharks = {}
	local flips = flipx
	-- if _attackType == 2 then
	-- 	flips = -1 
	-- end
	subx = subx * flips

	for n=1,Loop do
		for i,v in ipairs(data.u_ShakeMode) do
			local time = v[1]
			local x = v[2]
			local y = v[3]
			x = flips*x
			time = time - subtime*(n-1)
			if x > 0 then
				x = x - subx*(n - 1)
			else
				x = x + subx*(n - 1)
			end
			
			if y > 0 then
				y = y - suby*(n - 1)
			else
				y = y + suby*(n - 1)
			end
			local skd = cc.DelayTime:create(time/1000)
			local sk = cc.MoveBy:create(0.01,cc.p(x,y))
			table.insert(sharks,skd)
			table.insert(sharks,sk)
		end
	end
	local seq = cc.Sequence:create(sharks)
	return seq
end

-- 战斗震屏
function UILine:sharkFight(data,_attackType)
	self.Panel_heroAll:stopAllActions()
	local an = self.Panel_heroAll:getAnchorPoint()
	self.Panel_heroAll:setPosition(an.x*self.Panel_heroAll:getContentSize().width,an.y*self.Panel_heroAll:getContentSize().height)
	self.Panel_heroAll:runAction(self:createSharkActions(data,_attackType))
end

-- 根据位置 刷新绘制英雄
function UILine:drawLineupByPos(pos, sdata, heroid, aideff)
	if self:getchallengeButtonEnable() then
		return
	end
	print("------------------------pos",pos)
	local lineup = self:getLineupByIndex()
	if pos == 0 then --援军位
		local Panel_hero = self.nodes.Panel_help_me_hero
		Panel_hero:removeAllChildren()
		Panel_hero.hero = nil
		Panel_hero.heroid = 0
		Panel_hero.id = 0
		if lineup.relieferid > 0 then
			if not sdata and self._args.leasehero and self._args.leasehero.id == heroid then
				sdata = self._args.leasehero --好友援助精灵，阵位互换
			end
			local heroData = HeroCache.getHeroInfo(lineup.relieferid, self._type)
			if GameConst.FIGHT_TYPE_3002 == self._type then
				heroData = ConquerCache.getHeroInfo(lineup.relieferid)
			elseif GameConst.FIGHT_TYPE_19000 == self._type then
				if not heroData then
		        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
				    heroData = HeroCache.getHeroInfo(heroId, self._type,true)
				end
			else
				if sdata and sdata.lease == true then --点击或互换的是好友精灵
					heroData = sdata
				else
					heroData = HeroCache.getHeroInfo(lineup.relieferid, self._type)
				end
			end
			if aideff then
				if heroData.starid and heroData.starid > 0 then
					heroData = table.clone(heroData)
					heroData.aidstarid = heroData.starid
				end
			end
			local hero = Hero:create({heroData = heroData,isFlipX = 1,parentPos = cc.p(Panel_hero:getPosition()),initOrder = 0,fightUI = self})
			hero:setPosition(Panel_hero:getContentSize().width/2,0)
			hero:addTo(Panel_hero)
			if aideff and heroData.starid and heroData.starid > 0  then
				hero:addAidEffect()
			-- else
			-- 	if aideff and heroData.stand_id and heroData.stand_id ~= 0 then
			-- 		hero:addStandEfeect()
			-- 	end
			end
			if g_tab("TAB_Hero", heroData.configid, 'SpecialCase') == 1 then
				hero:helperholdon()
			end
			Panel_hero.hero = hero
			Panel_hero.heroid = lineup.relieferid
			Panel_hero.id = lineup.relieferid
			if GameConst.FIGHT_TYPE_3002 == self._type then
				hero:initFightData({max_hp = 100,curr_hp = heroData.hp_percent or 100,level = heroData.lv})
			else
				hero:initFightData({max_hp = 100,curr_hp = 100,level = heroData.lv})
			end
			hero:hidePanelTitle()
			if self.nodes.Panel_help_me_effect.light then
				self.nodes.Panel_help_me_effect.light:hide()
			end
		else
			Panel_hero:removeAllChildren()
			Panel_hero.hero = nil
			Panel_hero.heroid = 0
			Panel_hero.id = 0
			if self.nodes.Panel_help_me_effect.light then
				self.nodes.Panel_help_me_effect.light:show()
			else
				local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level)
				if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_17000 then
					data = supportVehicleCache.getSupportVehicleReformLv(0)
				end
				local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
				-- local effect = GameEffect.createEffect(self,4,160,nil,nil,false,true)
				effect:setPosition(cc.p(self.nodes.Panel_help_me_effect:getContentSize().width/2,0))
				effect:setAnimation(0,"light",true)
				effect:addTo(self.nodes.Panel_help_me_effect)
				effect:setScale(0.4)
				self.nodes.Panel_help_me_effect.light = effect
			end
		end
		-- local line = g_player.lineups[self._args.line_type][self.line_index]
	 --    local reader = lineup_pb.MSG_LINEUP_SAVE_REQ()
	 --    reader.index = self.line_index - 1
	 --    reader.lineuptype = self._args.line_type
	 --    reader.formationid = line.formationid
	 --    reader.weaponid = line.weaponid
	 --    reader.heartenid = line.heartenid
	 --    reader.relieferid = lineup.relieferid
	 --    for i,v in ipairs(line.heroid) do
	 --    	if v == lineup.relieferid then
	 --    		reader.heroid:append(0)
	 --    	else
	 --    		reader.heroid:append(v)
	 --    	end
	        
	 --    end
		-- for i,v in ipairs(line.cards) do
		-- 	reader.cards:append(v)
		-- end
		-- NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,reader)
	else
		self.myPanelHeros[pos]:removeAllChildren()
		self.myPanelHeros[pos].hero = nil
		self.myPanelHeros[pos].heroid = 0
		self.myPanelHeros[pos].id = 0
		g_loadTextureByCode(self.Image_hero_lines[pos],"res/icon/UILine/ui_line_0.png",self)
		if not sdata and self._args.leasehero and self._args.leasehero.id == heroid then
			sdata = self._args.leasehero --好友援助精灵，阵位互换
		end
		if lineup.heroid[pos] ~= 0 then
			-- print("----------------++++++++++++++++++++--------pos",pos)
			self.myPanelHeros[pos].heroid = lineup.heroid[pos]
			self.myPanelHeros[pos].id = lineup.heroid[pos]
			local heroData = HeroCache.getHeroInfo(lineup.heroid[pos], self._type)
			if GameConst.FIGHT_TYPE_3002 == self._type then
				heroData = ConquerCache.getHeroInfo(lineup.heroid[pos])
			elseif GameConst.FIGHT_TYPE_17000 == self._type then
				-- dump(sdata)
				if HeroCache.getHeroInfo(lineup.heroid[pos], self._type) then
					heroData = HeroCache.getHeroInfo(lineup.heroid[pos], self._type)
				elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
	            	heroData = DuelkingCache.getrelieferinfo(self._args.curLevel)
	            end
	        elseif GameConst.FIGHT_TYPE_19000 == self._type then
	        	if not heroData then
		        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
				    heroData = HeroCache.getHeroInfo(heroId, self._type,true)
				end
			else
				if sdata and sdata.lease == true then --点击或互换的是好友精灵
					heroData = sdata
				elseif 	sdata and sdata.reliefer == true then --系统援助
					heroData = sdata
				else
					heroData = HeroCache.getHeroInfo(lineup.heroid[pos], self._type)
				end
			end
			-- local RoleShapesID = LocalData.getHeroBaseInfo(heroData.configid,heroData.star).RoleShapesID
			-- RoleShapesID = 145111
			-- local hero = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false)
			-- hero:setAnimation(0,"holdon",true)
			-- hero:setScale(0.3)
			if aideff then
				if heroData.starid and heroData.starid > 0 then
					heroData = table.clone(heroData)
					heroData.aidstarid = heroData.starid
				end
				if self._type == GameConst.FIGHT_TYPE_19000 and heroData.reliefer then
					heroData = table.clone(heroData)
					heroData.stand_id = heroData.StandID
					heroData.configid = heroData.Hero
				end
			end
			local hero = Hero:create({heroData = heroData,isFlipX = 1,parentPos = cc.p(self.myPanelHeros[pos]:getPosition()),initOrder = pos*10,fightUI = self})
			hero:setPosition(self.myPanelHeros[pos]:getContentSize().width/2,0)
			hero:addTo(self.myPanelHeros[pos])
			if aideff and heroData.starid and heroData.starid > 0 then
				hero:addAidEffect()
			-- else
			-- 	if aideff and heroData.stand_id and heroData.stand_id ~= 0  then
			-- 		hero:addStandEfeect()
			-- 	end
			end
			self.myPanelHeros[pos].hero = hero
			if GameConst.FIGHT_TYPE_3002 == self._type then
				hero:initFightData({max_hp = 100,curr_hp = heroData.hp_percent or 100,level = heroData.lv})
			else
				hero:initFightData({max_hp = 100,curr_hp = 100,level = heroData.lv})
			end
			local heroLocalData = LocalData.getHeroBaseInfo(heroData.configid,heroData.star)
			g_loadTextureByCode(self.Image_hero_lines[pos],"res/icon/UILine/ui_line_"..heroLocalData.Quality..".png",self)
			if (self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 ) and not self._args.iskingwar then
				local count = 0
				for i,v in ipairs(self.myPanelHeros) do
					if v.heroid and v.heroid ~= 0 then
						count = count + 1
					end
				end
				local lineup = self:getLineupByIndex()
				if lineup.relieferid ~= 0 then
					count = count + 1
				end
				if count >= CrosspvpCache.heroNum then
					for i,v in ipairs(self.Image_hero_lines) do
						if i <= 9 then
							if self.myPanelHeros[i].heroid == 0 then
								v:hide()
							else
								v:show()
							end
						end
					end
				else
					for i,v in ipairs(self.Image_hero_lines) do
						if i <= 9 then
							if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
								v:show()
							else
								v:hide()
							end
						end
					end
				end
			elseif  table.indexOf(self.raceFightGround,self._type) and self._args.race and g_raceTower[self._args.race].Limite ~= 0 then
				local count = 0
				for i,v in ipairs(self.myPanelHeros) do
					if v.heroid and v.heroid ~= 0 then
						count = count + 1
					end
				end
				local lineup = self:getLineupByIndex()
				if lineup.relieferid ~= 0 then
					count = count + 1
				end
				if count >= g_raceTower[self._args.race].Limite then
					for i,v in ipairs(self.Image_hero_lines) do
						if i <= 9 then
							if self.myPanelHeros[i].heroid == 0 then
								v:hide()
							else
								v:show()
							end
						end
					end
				else
					for i,v in ipairs(self.Image_hero_lines) do
						if i <= 9 then
							if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
								v:show()
							else
								v:hide()
							end
						end
					end
				end
			end
		end
	end

	if self._type == GameConst.FIGHT_TYPE_19000 then
		if self:checkIsAcc(lineup) then
			self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
		else	
			self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
		end
	elseif self._type == GameConst.FIGHT_TYPE_12000 or self._type == GameConst.FIGHT_TYPE_2001 then
		if self:getcheckIsLineUp() then
			self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
        else	
            self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
    	end
	end		
end

-- 根据位置 刷新绘制英雄
function UILine:drawDefenseLineupHero(index,u_Monster)
	local v = u_Monster[index]
	if not v then
		self.defenseHeroDrawEnd = true
		return
	end
	-- dump(v)
	-- print('[UILine]:drawDefenseLineupHero-=-=-=-=-=-=-=', index,u_Monster)
	local pos = v[2]
	local monsterId = v[1]
	-- print("==========pos",pos)
	-- dump(v)
	local Panel_hero = self.otherPanelHeros[pos]
	-- dump(Panel_hero)
	Panel_hero:removeAllChildren()
	Panel_hero.hero = nil
	-- dump(monsterId)
	local RoleShapesID
	if  table.indexOf(self.raceFightGround,self._type) then
		RoleShapesID = g_tab("TAB_MonsterEX",monsterId,"RoleShapesID")
	elseif self._type == GameConst.FIGHT_TYPE_19000 then
		RoleShapesID = g_tab("TAB_MonsterEX",monsterId,"RoleShapesID")
	elseif self._type == GameConst.FIGHT_TYPE_5006 then
		RoleShapesID = g_tab("TAB_MonsterEX",monsterId,"RoleShapesID")
	else
		RoleShapesID = g_tab("TAB_Monster",monsterId,"RoleShapesID")	
	end			
	local Level
	local hero

	if v[3] then--pvp玩家星级
		hero = Hero:create({_monsterInsts = self._monsterInsts, heroData = {configid = monsterId,star = v[3]},isFlipX = -1,parentPos = cc.p(Panel_hero:getPosition()),initOrder = pos*10,fightUI = self})
	else
		print("-=-=-=-=-=-=-=-=-=-=-=-=-=monsterId",monsterId)
		hero = Hero:create({_monsterInsts = self._monsterInsts, heroData = {configid = monsterId,star = 1},isFlipX = -1,parentPos = cc.p(Panel_hero:getPosition()),initOrder = pos*10,fightUI = self})
	end
	-- dump(self._type == GameConst.FIGHT_TYPE_5004 )
	-- dump( not self.battleData )
	-- dump(self.iskingwar )
	if self._type == GameConst.FIGHT_TYPE_5004 and not self.battleData and self._args.iskingwar then
		if CrosspvpCache.isRivalHideLine(self.line_index) then
			hero = GameEffect.createEffect(self,3,100000,nil,nil,false,true)
			hero:setAnimation(0,"holdon",true)
			hero:setScale(0.3)
			hero:setScaleX(-0.3)
		end
	end
	hero:setPosition(Panel_hero:getContentSize().width/2,0)
	hero:addTo(Panel_hero)
	Panel_hero.hero = hero
	if GameConst.FIGHT_TYPE_3002 == self._type and not self.planewar_auto then
		if self.planewar_levelData.heroes then
			for i,v in ipairs(self.planewar_levelData.heroes) do
				if v.position == pos then
					Level = v.lv
					hero:initFightData({max_hp = 100,curr_hp = v.hp_percent or 100,level = Level})
					-- print("========def",pos,v.position,Level,v.value[3],v.value[2])
				end
			end
		end
	elseif GameConst.FIGHT_TYPE_4000 == self._type then
		hero:initFightData({max_hp = 100,curr_hp = self._args.percent,level = Level})
	elseif GameConst.FIGHT_TYPE_3004 == self._type then
		hero:initFightData({max_hp = g_bossData.hp,curr_hp = g_bossData.current_hp,level = g_bossData.bosslv})
	elseif GameConst.FIGHT_TYPE_3003 == self._type then
		hero:initFightData({max_hp = 100,curr_hp = 100,level = self._args.args.bosslv})
	elseif GameConst.FIGHT_TYPE_10002 == self._type then
		hero:initFightData({max_hp = 100,curr_hp = 100,level = CompetitionCache.getHero(monsterId,CompetitionCache.RivalInfo.info.score).lv })
	elseif GameConst.FIGHT_TYPE_5002 == self._type and not self.battleData then
		hero:initFightData({max_hp = 100,curr_hp = 100,level = v[4]})
	elseif GameConst.FIGHT_TYPE_13002 == self._type and not self.battleData then
		hero:initFightData({max_hp = 100,curr_hp = 100,level = v[4]})
	elseif GameConst.FIGHT_TYPE_5002 == self._type and not self.battleData then
		hero:initFightData({max_hp = 100,curr_hp = 100,level = v[4]})
	elseif GameConst.FIGHT_TYPE_5004 == self._type and not self.battleData then
		if self._args.iskingwar then
			if CrosspvpCache.isRivalHideLine(self.line_index) then

			else
				hero:initFightData({max_hp = 100,curr_hp = 100,level = v[4]})
			end
		else
			hero:initFightData({max_hp = 100,curr_hp = 100,level = v[4]})
		end
	elseif table.indexOf(self.raceFightGround,self._type) then
		Level =  g_tab("TAB_MonsterEX",monsterId,"Level")
		hero:initFightData({max_hp = 100,curr_hp = 100,level = Level})
	elseif self._type == GameConst.FIGHT_TYPE_5006 then
		Level =  g_tab("TAB_MonsterEX",monsterId,"Level")
		hero:initFightData({max_hp = 100,curr_hp = 100,level = Level})
	else
		Level = g_tab("TAB_Monster",monsterId,"Level")
		hero:initFightData({max_hp = 100,curr_hp = 100,level = Level})
	end
	if self._type == GameConst.FIGHT_TYPE_4003  then
		hero.Panel_title:setOpacity(1)
	end
	if self.battleData then
		self.Image_hero_lines[Panel_hero.index]:hide()
		self:drawDefenseLineupHero(index + 1,u_Monster)
	else
		print("=======",monsterId)
		local Quality
		if  table.indexOf(self.raceFightGround,self._type) then
			Quality = g_tab("TAB_MonsterEX",monsterId,"Quality")
		else
			Quality = g_tab("TAB_Monster",monsterId,"Quality")
			if 	self._type == GameConst.FIGHT_TYPE_19000 then
				Quality = g_tab("TAB_MonsterEX",monsterId,"Quality")
			elseif self._type == GameConst.FIGHT_TYPE_5006 then
				Quality = g_tab("TAB_MonsterEX",monsterId,"Quality")
			end
		end
		if self._monsterInsts or  Quality then
		else
			local Hero = g_tab('TAB_Hero', monsterId)
			Quality = LocalData.getHeroBaseInfo(monsterId,Hero.InitialStar).Quality
		end
		if self._type == GameConst.FIGHT_TYPE_3002 and self._args.levelData.block_type ~= 7 then
			local Hero = g_tab('TAB_Hero', monsterId)
			Quality = LocalData.getHeroBaseInfo(monsterId,Hero.InitialStar).Quality
		end
		g_loadTextureByCode(self.Image_hero_lines[Panel_hero.index],"res/icon/UILine/ui_line_"..Quality..".png",self)
		self.Image_hero_lines[Panel_hero.index]:show()
		-- self:delayFunc(function ( ... )
			self:drawDefenseLineupHero(index + 1,u_Monster)
		-- end)
	end
end

function UILine:drawDefenseLineup()
	local levelData = nil
	local Formationid = nil
	local u_Point = nil
	self._monsterInsts = false
	for i,v in ipairs(self.Image_hero_lines) do
		if i > 9 then
			v:hide()
		end
	end
	if self._type == 0 then
		
	elseif self.isHaveFightCache then
		-- self._monsterInsts = true
	else
		if self._type == GameConst.FIGHT_TYPE_1001 then
			self._monsterInsts = true
			levelData = g_tab("TAB_Level",g_player.levelid + 1)
			Formationid = g_tab("TAB_Level",g_player.levelid + 1,"Formationid")
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_2003 then
			self._monsterInsts = true
			levelData = g_tab('TAB_HunterTrial',  PlayerCache.htrialRecord.floor)
			u_Point = g_tab("TAB_Arrangment",levelData.Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_2000 then
			self._monsterInsts = true
			local tower_process = self.tower_process or g_player.tower_process
			levelData = g_tab("TAB_ClimbTower",tower_process + 1)
			Formationid = g_tab("TAB_ClimbTower",tower_process + 1,"Formationid")
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_5006 then
			self._monsterInsts = true
			levelData = self._args.floorData
			Formationid = self._args.floorData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif table.indexOf(self.raceFightGround,self._type) then
			self._monsterInsts = true
			levelData = g_raceTower[self._args.race]
			Formationid =g_raceTower[self._args.race].Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_2001 then
			self._monsterInsts = true
			local tower_process = self._args.layer
			levelData = g_tab("TAB_PurgatoryTower",self._args.layer)
			Formationid = g_tab("TAB_PurgatoryTower",self._args.layer,"Formationid")
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")	
		elseif self._type == GameConst.FIGHT_TYPE_3000 then
			self._monsterInsts = true
			levelData = LocalData.instanceData[self.instancetype][self.difficulty]
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_6001 then
			-- dump(levelData)
			self._monsterInsts = true
			levelData = LocalData.chaosData[self.race][self.level]
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_4000 then 	--公会副本
			self._monsterInsts = true
			levelData = g_tab("TAB_GuildLevel",GuildCache.myGuildData.curLevel)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_3001 then 	--无尽试炼
			self._monsterInsts = true
			levelData = LocalData.getEndlessLevelData(self.trial.ctype, self.trial.initchapterid)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_3003 then    --星河神殿
			self._monsterInsts = true
			levelData = g_tab("TAB_Temple",self._args.args.pos)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_6002 then    --次元你写
			self._monsterInsts = true
			levelData = g_tab("TAB_BossLevel",self._args.bossindex)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_4003 then    --公会boss
			self._monsterInsts = true
			for i,v in ipairs(g_tabSrc('TAB_GuildBossLevel')) do
				if v.u_Level[1] <= GuildCache.wboosinfo.world_level and GuildCache.wboosinfo.world_level <= v.u_Level[2] then
					levelData = v
				end
			end
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif 	self._type == GameConst.FIGHT_TYPE_3004 then    --公会boss
			self._monsterInsts = true
			levelData = g_tab("TAB_RebornBoss",g_bossData.boss_id)		
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_8000 then    --觉醒试炼
			self._monsterInsts = true
			levelData = g_tab("TAB_ExtremeTraining",TrainingCache.TrainingCacheData.chapterid)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_10001 then    --神器挑战活动
			self._monsterInsts = true
			levelData = self._args.levelData
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_12000 then    --岐山之战
			self._monsterInsts = true
			for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
				if v.Stage == self._args.stage and v.Level == self._args.level then
					levelData = v
					break
				end
			end
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_17000 then    --决斗王国
			self._monsterInsts = true
			for i,v in ipairs(DuelkingCache.alllevel) do
				if i == self._args.curIndex then
					levelData = v
					break
				end
			end
			Formationid = levelData.u_Formationid[self.line_index]
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_18000 then    --专属
			self._monsterInsts = true
			local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor) 
			Formationid = floorInfo.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
			levelData = floorInfo
		elseif self._type == GameConst.FIGHT_TYPE_14001 then    --远征
			self._monsterInsts = true
			levelData = g_tab('TAB_ExpeditionMonster', self._args.Monsterid)
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_19000 then
			self._monsterInsts = true
			levelData = ThreeWaysCache.battleData
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_10000 then    --跨服试炼
			self._monsterInsts = true
			for i,v in ipairs(g_tabSrc('TAB_Trial')) do
				if v.GroupId == self._args.trialact.groupid and v.Difficulty == self._args.trialact.difficulty + 1 and ActivityCache.trialData.bosslist[1].worldlv >= v.u_WorldLevelAverage[1] and ActivityCache.trialData.bosslist[1].worldlv <= v.u_WorldLevelAverage[2] then
					levelData = v
					break
				end
			end
			Formationid = levelData.Formationid
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		elseif self._type == GameConst.FIGHT_TYPE_3002 and not self.planewar_auto then    --位面征战
			if self._args.g_type == 7  then
				self._monsterInsts = true
			end
				u_Point = {}
				levelData = {}
				levelData.u_Monster = {}
				for i,v in ipairs(self.planewar_levelData.heroes) do
					table.insert(u_Point, v.position)
					table.insert(levelData.u_Monster, {v.configid, v.position, v.star})
				end
		elseif self._type == GameConst.FIGHT_TYPE_5002 and not self.battleData then    --武道选拔
			u_Point = {}
			levelData = {}
			levelData.u_Monster = {}
			for i,v in ipairs(ZoneCache.zoneLook.lineup.heroid) do
				print('122',i,v)
				if v > 0 then
					for j,k in ipairs(ZoneCache.zoneLook.hero) do
						print("333", i, k.id)
						if k.id == v then
							table.insert(u_Point, i)
							table.insert(levelData.u_Monster, {k.configid, i, k.star, k.lv})
							break
						end
					end
				end
			end
			-- AA = BB + VCVC
		elseif self._type == GameConst.FIGHT_TYPE_13002 and not self.battleData then    --段位赛预赛
			u_Point = {}
			levelData = {}
			levelData.u_Monster = {}
			for i,v in ipairs(self._args.changeRivaldata.line.heroid) do
				print('122',i,v)
				if v > 0 then
					for j,k in ipairs(self._args.changeRivaldata.hero) do
						print("333", i, k.id)
						if k.id == v then
							table.insert(u_Point, i)
							table.insert(levelData.u_Monster, {k.configid, i, k.star, k.lv})
							break
						end
					end
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_5004 and not self.battleData and self._args.monsterDatas then
			u_Point = {}
			levelData = {}
			levelData.u_Monster = {}
			if self._args.iskingwar then
				-- if not g_isFinishByIndex(self._args.monsterDatas.final_hide,self.line_index) then
				for i,v in ipairs(self._args.monsterDatas.final_lineups[self.line_index].heroes) do
					if v.position ~= 0 then
						table.insert(u_Point, v.position)
						table.insert(levelData.u_Monster, {v.configid, v.position, v.star,v.level})
					end
				end
				-- end
			else
				for i,v in ipairs(self._args.monsterDatas.lineups[self.line_index].heroes) do
					if v.position ~= 0 then
						table.insert(u_Point, v.position)
						table.insert(levelData.u_Monster, {v.configid, v.position, v.star,v.level})
					end
				end
			end
		elseif self._type == GameConst.FIGHT_TYPE_2004 and not self.battleData then
			self._monsterInsts = true
			levelData = self._args.levelData
			Formationid = self._args.levelData.u_Formationid[self.line_index]
			u_Point = g_tab("TAB_Arrangment",Formationid,"u_Point")
		end
	end

	-- dump(self.isHaveFightCache)
	-- dump(self.lastRoundIndex)
	if self.isHaveFightCache then --战斗阵型 -竞技场 --公会战 || 回放（ _monsterInsts ）
		u_Point = {}
		levelData = {}
		levelData.u_Monster = {}
		for i,v in ipairs(self.battleData.round[self.lastRoundIndex].warrior) do
			if v.position > 9 and v.curr_hp > 0 then
				table.insert(u_Point, v.position)
				table.insert(levelData.u_Monster, {v.configid, v.position - 9, v.star})
			end
			if v.wtype == 4 then
				self._monsterInsts = true
			end
		end
		self.defence_u_Monster = levelData.u_Monster
	elseif self.battleData then
		if self._type == GameConst.FIGHT_TYPE_10002 then
			local u_MonsterId = {}
			for i,v in ipairs(self.battleData.round[self.lastRoundIndex].warrior) do
				if v.position > 9 and v.curr_hp > 0 then
					table.insert(u_MonsterId, {v.configid, v.position - 9, v.star})
				end
			end
			self.defence_u_Monster = u_MonsterId
		end
	end

	--dump(levelData.u_Monster)

	-- print('self._args.g_type, self._monsterInsts, self._type')
	-- print(self._args.g_type, self._monsterInsts, self._type)
	for i,v in ipairs(self.otherPanelHeros) do
		v:removeAllChildren()
		v.hero = nil
	end
	-- dump(u_Point)
	if self.battleData then
		self:drawDefenceHeroByData(1)
	else
		if u_Point ~= nil then
			for i,v in ipairs(self.otherPanelHeros) do
				if table.indexof(u_Point,v.index)  and not self.battleData then
					self.Image_hero_lines[v.index]:show()
					g_loadTextureByCode(self.Image_hero_lines[v.index],"res/icon/UILine/ui_line_0.png",self)
				else
					self.Image_hero_lines[v.index]:hide()
				end
			end
			-- self:delayFunc(function ( ... )
			if self._type == GameConst.FIGHT_TYPE_8000 then
				self.defence_u_Monster = levelData.u_Monster[self._args.selectBossIndex]
				self:drawDefenseLineupHero(1,levelData.u_Monster[self._args.selectBossIndex])
			elseif self._type == GameConst.FIGHT_TYPE_10000 then
				self.defence_u_Monster = levelData.u_MonsterId
				self:drawDefenseLineupHero(1,levelData.u_MonsterId)
			elseif self._type == GameConst.FIGHT_TYPE_17000 then
				self.defence_u_Monster = levelData.u_Monster[self.line_index]
				self:drawDefenseLineupHero(1,levelData.u_Monster[self.line_index])
			elseif self._type == GameConst.FIGHT_TYPE_5004 then
				self.defence_u_Monster = levelData.u_Monster
				self:drawDefenseLineupHero(1,levelData.u_Monster)
			elseif self._type == GameConst.FIGHT_TYPE_2004 then
				self.defence_u_Monster = levelData.u_Monster[self.line_index]
				self:drawDefenseLineupHero(1,levelData.u_Monster[self.line_index])
			else
				self.defence_u_Monster = levelData.u_Monster
				self:drawDefenseLineupHero(1,levelData.u_Monster)
			end
			-- end)
		elseif self._type == GameConst.FIGHT_TYPE_10002 and self._args.fightin then
			local u_MonsterId = {}
			local heros
			local delline = CompetitionCache.RivalInfo.lineup[self.line_index]
			if delline then
				heros = delline.heros
			else
				delline = PlayerCache.getEmptyLine()
				heros = delline.heroid
			end
			for i,v in ipairs(heros) do
				if v > 0 then
					local localdata = CompetitionCache.getHero(v, CompetitionCache.RivalInfo.info.score)
					table.insert(u_MonsterId, {v, i, localdata.star})
				end
			end
			self.defence_u_Monster = u_MonsterId
			self:drawDefenseLineupHero(1,u_MonsterId)

		elseif self._type == GameConst.FIGHT_TYPE_17000 and self._args.fightin then
			-- dump("17000")
			-- dump(self._args.fightin)
			-- self:drawDefenseLineupHero(1,self._args.fightin)
		end
	end
	
	if GAME_NAME == "xiyou" then
		if levelData then
			local races = {}
			for i,v in ipairs(levelData.u_Monster) do
				local HeroRace = g_tab("TAB_Monster",v[1],"HeroRace")
				if table.indexOf(self.raceFightGround,self._type) then
					HeroRace = g_tab("TAB_MonsterEX",v[1],"HeroRace")
				end	
				table.insert(races,HeroRace)
			end

			for i=1,5 do
				local Image_race_activate_p = g_seekWidgetByName(self.Image_foeline,"Image_race_activate_"..i)
				local Image_race_activate = g_seekWidgetByName(Image_race_activate_p,"Image_race_activate")
				local Image_activate_select = g_seekWidgetByName(Image_race_activate_p,"Image_activate_select")

				if races[i] then
					g_loadTextureByCode(Image_race_activate , "icon/Race/race_".. races[i].. ".png")
					Image_race_activate:show()
					Image_activate_select:show()
				else
					Image_race_activate:hide()
					Image_activate_select:hide()
				end
			end
			-- self:updateFormationActive()
		end
	end
end

function UILine:drawLineupHero(index)
	local lineup = self:getLineupByIndex()
	local ndata = nil
	if self.battleData then
		local aliveid = {}
		local battleData = self.battleData.round[self.roundIndex]
		if battleData then
			for i,v in ipairs(battleData.warrior) do
				if v.position > 0 and v.position < 10 and v.curr_hp > 0 then
					aliveid[v.position] = v
				end
			end
		end	
		for i,v in ipairs(lineup.heroid) do
			if i == index and v == 0 and aliveid[i] ~= nil then
				lineup.heroid[i] = aliveid[i].configid
				ndata = {}
				ndata.configid = aliveid[i].configid
				ndata.star = aliveid[i].star
				ndata.lv = aliveid[i].level
				ndata.max_hp = aliveid[i].max_hp
				ndata.curr_hp = aliveid[i].curr_hp
				ndata.ndata = aliveid[i]
			end
		end
	end
	print("lineup.formationid--",lineup.formationid)
	if lineup.formationid == 0 then
		lineup.formationid = 1
	end
	local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
	local v = self.myPanelHeros[index]
	-- print("drawLineupHero",index)
	if not v then
		--print("return",index)
		self.HeroDrawEnd = true
		return
	end
	v.heroid = lineup.heroid[index]
	v.id = lineup.heroid[index]
	v:removeAllChildren()
	v.hero = nil
	
	if table.indexof(u_Point,v.index) then
		self.Image_hero_lines[v.index]:show()
		g_loadTextureByCode(self.Image_hero_lines[v.index],"res/icon/UILine/ui_line_0.png",self)
	else
		self.Image_hero_lines[v.index]:hide()
	end
	if lineup.heroid[index] and lineup.heroid[index] ~= 0 then
		local heroData = nil
		if GameConst.FIGHT_TYPE_3002 == self._type then
			heroData = ConquerCache.getHeroInfo(lineup.heroid[index])
		elseif self._type == GameConst.FIGHT_TYPE_17000 then
			if HeroCache.getHeroInfo(lineup.heroid[index], self._type) then
            	heroData = HeroCache.getHeroInfo(lineup.heroid[index], self._type)
            elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
            	heroData = DuelkingCache.getrelieferinfo(self._args.curLevel)
            end
		elseif ndata ~= nil then
			heroData = ndata
		elseif not heroData then
			if self._args.leasehero and self._args.leasehero.id == lineup.heroid[index] then
				heroData = self._args.leasehero
			else
				heroData = HeroCache.getHeroInfo(lineup.heroid[index], self._type)
			end
		end
		-- print('-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-createhero:index', index)
		-- dump(lineup.heroid[index])
		local heroLocalData = LocalData.getHeroBaseInfo(heroData.configid,heroData.star)
		local RoleShapesID = heroLocalData.RoleShapesID
		-- local hero = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false)
		local hero = Hero:create({heroData = heroData,isFlipX = 1,parentPos = cc.p(v:getPosition()),initOrder = index*10,fightUI = self})
		-- hero:setAnimation(0,"holdon",true)
		-- hero:setScale(0.3)
		hero:setPosition(v:getContentSize().width/2,0)
		hero:addTo(v)
		if self._type == GameConst.FIGHT_TYPE_1001 and self._operaImplantStage == 0 and ndata.ndata then
			if ndata.ndata.reinforcement == 1 then
				v:hide()
				v:setPositionX(-100)
			end
		end
		if GameConst.FIGHT_TYPE_3002 == self._type then
			-- local curr_hp
			-- local max_hp
			-- for a,b in ipairs(heroData.attribute) do
			-- 	if b.id == 1 then
			-- 		curr_hp = b.value
			-- 	end
			-- 	if b.id == 18 then
			-- 		max_hp = b.value
			-- 	end
			-- end
			hero:initFightData({max_hp = 100,curr_hp = heroData.hp_percent or 100,level = heroData.lv})
		elseif self._type == GameConst.FIGHT_TYPE_14001 then
			local jpper = 100
		 	for i,v in ipairs(ExpeditionCache.hero) do
		        if v.heroid == lineup.heroid[index] then
		            jpper = v.hpper / 100
		            break
		        end
		    end
		    hero:initFightData({max_hp = 100,curr_hp = jpper,level = heroData.lv})
		else
			hero:initFightData({max_hp = 100,curr_hp = 100,level = heroData.lv})
		end
		v.hero = hero
		if not self.battleData then
			self.Image_hero_lines[v.index]:show()
			g_loadTextureByCode(self.Image_hero_lines[v.index],"res/icon/UILine/ui_line_"..heroLocalData.Quality..".png",self)
		else
			self.Image_hero_lines[v.index]:hide()
		end
				
	end
	if (self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32) and not self._args.iskingwar then
		local count = 0
		for i,v in ipairs(self.myPanelHeros) do
			if v.heroid and v.heroid ~= 0 then
				count = count + 1
			end
		end
		local lineup = self:getLineupByIndex()
		if lineup.relieferid ~= 0 then
			count = count + 1
		end
		if count >= CrosspvpCache.heroNum then
			for i,v in ipairs(self.Image_hero_lines) do
				if i <= 9 then
					if self.myPanelHeros[i].heroid == 0 then
						v:hide()
					else
						v:show()
					end
				end
			end
		else
			for i,v in ipairs(self.Image_hero_lines) do
				if i <= 9 then
					if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
						v:show()
					else
						v:hide()
					end
				end
			end
		end
	elseif  table.indexOf(self.raceFightGround,self._type) and self._args.race and g_raceTower[self._args.race].Limite ~= 0 then
		local count = 0
		for i,v in ipairs(self.myPanelHeros) do
			if v.heroid and v.heroid ~= 0 then
				count = count + 1
			end
		end
		local lineup = self:getLineupByIndex()
		if lineup.relieferid ~= 0 then
			count = count + 1
		end
		if count >= g_raceTower[self._args.race].Limite then
			for i,v in ipairs(self.Image_hero_lines) do
				if i <= 9 then
					if self.myPanelHeros[i].heroid == 0 then
						v:hide()
					else
						v:show()
					end
				end
			end
		else
			for i,v in ipairs(self.Image_hero_lines) do
				if i <= 9 then
					if table.indexOf( g_tab("TAB_Arrangment",lineup.formationid,"u_Point"),i) then
						v:show()
					else
						v:hide()
					end
				end
			end
		end
	end

	-- if not self.battleData then
	-- 	self:delayFunc(function ( ... )
	-- 		self:drawLineupHero(index + 1)
	-- 	end)
	-- else
		self:drawLineupHero(index + 1)
	-- end
end

-- 根据缓存绘制阵容
function UILine:drawLineupHeroByData(index)
	local data = self.aliveAtkWarrior[index]
	-- dump(data)
	if not data then
		self.HeroDrawEnd = true
		return
	end
	local v = self.myPanelHeros[data.position]
	v:removeAllChildren()
	v.hero = nil
	-- local hero = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false)
	-- dump()
	local hero = Hero:create({reinforcement = 1, heroData = data,isFlipX = 1,parentPos = cc.p(v:getPosition()),initOrder = data.position*10,fightUI = self})
	print('[Create Hero]', 'data.position:', data.position, 'curr_hp:', data.curr_hp, 'max_hp:', data.max_hp)
	-- hero:setAnimation(0,"holdon",true)
	-- hero:setScale(0.3)
	hero:setPosition(v:getContentSize().width/2,0)
	hero:addTo(v)
	hero:initFightData(data, self.lastRoundIndex)
	v.hero = hero
	self.Image_hero_lines[v.index]:hide()
	self:drawLineupHeroByData(index + 1)
end

function UILine:drawDefenceHeroByData(index)
	local data = self.aliveDefWarrior[index]
	if not data then
		self.defenseHeroDrawEnd = true
		return
	end
	local v = self.otherPanelHeros[data.position - 9]
	v:removeAllChildren()
	v.hero = nil
	-- local hero = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false)
	local hero = Hero:create({_monsterInsts = self._monsterInsts, heroData = data,isFlipX = -1,parentPos = cc.p(v:getPosition()),initOrder = data.position*10,fightUI = self})
	print('[Create Hero]', 'data.position:', data.position, 'curr_hp:', data.curr_hp, 'max_hp:', data.max_hp)
	-- hero:setAnimation(0,"holdon",true)
	-- hero:setScale(0.3)
	if self._type == GameConst.FIGHT_TYPE_4003  then
		hero.Panel_title:setOpacity(1)
	end
	hero:setPosition(v:getContentSize().width/2,0)
	hero:addTo(v)
	hero:initFightData(data, self.lastRoundIndex)
	v.hero = hero
	self.Image_hero_lines[v.index]:hide()
	self:drawDefenceHeroByData(index + 1)
end

--当前缓存回合上阵英雄
function UILine:getFightCachelAliveHero()
	if not self.battleData then
		return
	end
	-- print('#self.battleData.round:', #self.battleData.round, 'self.lastRoundIndex:', self.lastRoundIndex)
	self.aliveAtkWarrior = {}
	self.aliveDefWarrior = {}
	for i,v in ipairs(self.battleData.round[self.lastRoundIndex].warrior) do
		-- if v.curr_hp > 0 then --回放复活
			if v.position > 0 then
				if v.position < 10 then
					table.insert(self.aliveAtkWarrior, v)
				end
				if v.position > 9 then
					table.insert(self.aliveDefWarrior, v)
				end
			end
		-- end
	end
end

function UILine:drawLineup()
	

	--print("drawLineup")
	-- self:delayFunc(function ( ... )
	for i,v in ipairs(self.myPanelHeros) do
		v:removeAllChildren()
		v.hero = nil
	end
	if self.battleData then
		self:drawLineupHeroByData(1)
	else
		self:drawLineupHero(1)
	end
	-- end)

	-- display.loadSpriteFrames("res/plist/UILineArray.plist","res/plist/UILineArray.png")
	local lineup = self:getLineupByIndex()
	local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")

	local u_IconShow = g_tab("TAB_Arrangment",lineup.formationid,"u_IconShow")
	self.Image_formation:loadTexture("ui_linearray_" .. u_IconShow[1] ..".png",1)
	self.nodes.Image_formation_1:loadTexture("ui_linearray_" .. u_IconShow[1] ..".png",1)
	self.Text_formation:setString(g_tab("TAB_Arrangment",lineup.formationid,"s_Name"))
	if GAME_NAME == "xiyou" then
		self.Button_formation:loadTextures("ui_linearray_" .. u_IconShow[2] ..".png","ui_linearray_" .. u_IconShow[2] ..".png","ui_linearray_" .. u_IconShow[2] ..".png",1)
	else
		self.Button_formation:loadTextures("ui_lineshow_" .. u_IconShow[2] ..".png","ui_lineshow_" .. u_IconShow[2] ..".png","ui_lineshow_" .. u_IconShow[2] ..".png",1)
	end
end

function UILine:getLineupByIndex(index)
	index = index or 0
	if self._type == GameConst.FIGHT_TYPE_10002 then
		index = self.line_index - 1
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		index = self.line_index - 1
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		index = self.line_index - 1
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		index = self.line_index - 1
	end
	if self._type == GameConst.FIGHT_TYPE_17000 then
		for i,v in ipairs(self.lineups) do
			if self.line_index == i and  v.index == index then
				return v
			end
		end
	else
		for i,v in ipairs(self.lineups) do
			if v.index == index then
				return v
			end
		end
	end
end

--初始化阵容数据
function UILine:initLineupData()
	isinit = isinit or false
	self.allLineups = table.clone(g_player.lineups)
	if not self._type then
		self._type = GameConst.FIGHT_TYPE_1001
	end
	if not self.line_type then
		self.line_type = 1
	end
	-- dump(self._type)
	-- dump(self.line_type)
	if self._type == 0 then --防守阵容设置
		self.lineups = self.tempLineups[self.line_type]
	elseif self._type == GameConst.FIGHT_TYPE_10002 and not self.isHaveFightCache then --防守阵容设置
		self.lineups = self.tempLineups[self.line_type]
	elseif self._type == GameConst.FIGHT_TYPE_17000 and not self.isHaveFightCache then
		self.lineups = DuelkingCache.gettemplineup(self._args.curLevel)
	elseif (self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32) and not self.isHaveFightCache then
		self.lineups = self.tempLineups[self.line_type]
	elseif self._type == GameConst.FIGHT_TYPE_2004 and not self.isHaveFightCache then
		self.lineups = self.tempLineups[self.line_type]
	else
		-- dump(self.allLineups[self.line_type])
		if self.line_type and #self.allLineups[self.line_type] == 0 then
			self.allLineups[self.line_type] = {
				{
					lineuptype	= self.line_type,
					index		= 0,
					formationid	= 1,
					weaponid	= 0,
					heartenid	= 0,
					relieferid	= 0,
					heroid		= {
						0,0,0,0,0,0,0,0,0
					},
					cards		= {
						0,0,0,0
					}
				}
			}
		end

		if  self._type == GameConst.FIGHT_TYPE_9000 then
			self.lineups = {
				{
					lineuptype	= self.line_type,
					index		= 0,
					formationid	= 1,
					weaponid	= 0,
					heartenid	= 0,
					relieferid	= 0,
					heroid		= {
						0,0,0,0,MazeCache.MazeData.selecthero,0,0,0,0
					},
					cards		= {
						0,0,0,0
					}
				}
			}
		else
			self.lineups = self.allLineups[self.line_type]
		end

	end
	local newlineup = {}
	local lineindex = 1
	if self._type == GameConst.FIGHT_TYPE_10002 then
		lineindex = self.line_index
	elseif self._type == GameConst.FIGHT_TYPE_5006 then	
		lineindex = self.line_index
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		lineindex = self.line_index
		DuelkingCache.lineindex = self.line_index
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		lineindex = self.line_index
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		lineindex = self.line_index
	end
	for i,v in ipairs(self.lineups[lineindex].heroid) do
		if v ~= 0 then
			local heroData
			if GameConst.FIGHT_TYPE_3002 == self._type then
				heroData = ConquerCache.getHeroInfo(v)
			elseif GameConst.FIGHT_TYPE_14001 == self._type then
				heroData = HeroCache.getHeroInfo(v, self._type)
				for j,k in ipairs(ExpeditionCache.hero) do
                    if k.heroid == v and k.hpper == 0 then
                    	heroData = nil
                        break
                    end
                end
            elseif GameConst.FIGHT_TYPE_17000 == self._type then
            	if HeroCache.getHeroInfo(v, self._type) then
	            	heroData = HeroCache.getHeroInfo(v, self._type)
            	elseif DuelkingCache.duelking[self._args.curLevel].reliefer then
					heroData = DuelkingCache.getrelieferinfo(self._args.curLevel)
				end
			else
				if self._args.leasehero and self._args.leasehero.id == v then
					heroData = {}
					heroData.attribute = {}
					table.insert(heroData.attribute, {id = 1, value = 100})
				else
					heroData = HeroCache.getHeroInfo(v, self._type)
				end
			end
			if not heroData then
				v = 0
			else
				-- dump(heroData)
				-- dump(heroData)
				if heroData.attribute then
					for a,b in ipairs(heroData.attribute) do
						local curr_hp
						if b.id == 1 then
							curr_hp = b.value
						end
						if curr_hp and curr_hp <= 0 then
							v = 0
						end
					end
				end
			end
		end
		table.insert(newlineup,v)
	end
	if self.lineups[lineindex].relieferid and self.lineups[lineindex].relieferid > 0 then
		if GameConst.FIGHT_TYPE_3002 == self._type then
			local heroData = ConquerCache.getHeroInfo(self.lineups[lineindex].relieferid)
			if not heroData then
				self.lineups[lineindex].relieferid = 0
			else
				local curr_hp = heroData.curr_hp or 100
				if curr_hp and curr_hp <= 0 then
					self.lineups[lineindex].relieferid = 0
				end
			end
		elseif GameConst.FIGHT_TYPE_3001 == self._type then
			--界限挑战
		elseif GameConst.FIGHT_TYPE_14001 == self._type then
			for j,k in ipairs(ExpeditionCache.hero) do
                if k.heroid == self.lineups[lineindex].relieferid and k.hpper == 0 then
                	self.lineups[lineindex].relieferid = 0
                    break
                end
            end
            if not HeroCache.getHeroInfo(self.lineups[lineindex].relieferid, self._type) then
				self.lineups[lineindex].relieferid = 0
			end 
		elseif GameConst.FIGHT_TYPE_19000 == self._type and ThreeWaysCache.battleData.SupportID then
			local hero = HeroCache.getHeroInfo(self.lineups[lineindex].relieferid, self._type)
			if not hero then
	        	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
			    hero = HeroCache.getHeroInfo(heroId, self._type,true)
			end
			self.lineups[lineindex].relieferid = hero.id
		else
			if not HeroCache.getHeroInfo(self.lineups[lineindex].relieferid, self._type) then
				self.lineups[lineindex].relieferid = 0
			end
		end
	end
	self.lineups[lineindex].heroid = newlineup
	self:changeChnanllgeState()
	self:initWeapon()
	self:initHearten()
	self:initReliefer()
	self:initDueldisk()

	if GAME_NAME == "xiyou" then
		self.Image_artifact_my = g_seekWidgetByName(self._root,"Image_artifact_my")
		if self.nodes.Panel_support:isVisible() or self.nodes.Panel_artifact_my:isVisible() then
			self.Image_artifact_my:show()
		else
			self.Image_artifact_my:hide()
		end
	end

end

function UILine:selectRaceTypeFunc(sender)
	if sender.isShowRaceTips then
		if self._type == GameConst.FIGHT_TYPE_19000 then
			local limtData = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
			g_openTips(limtData.s_Des)
			sender:getVirtualRenderer():setState(1)
		else	
			local text = {3988,3989,3990,3991,3992}
			g_showTipsById(text[g_raceTower[self._args.race].Type-1])
			sender:getVirtualRenderer():setState(1)
		end	
		return
	end
	self.selectRace = sender.raceType
	self:updatePageBtns()
	self:drawHeros()
end

function UILine:updatePageBtns( ... )
	for i,v in ipairs(self.Button_types) do
		if v.raceType == self.selectRace then
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
end

--绘制英雄列表
function UILine:drawHeros()
	self.ListView_hero:stopAllActions()
	self.ListView_hero:removeAllItems()
	local datas = {}
	if self._type == GameConst.FIGHT_TYPE_3002 then
		for i,v in ipairs(ConquerCache.heros) do
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			if HeroRace == self.selectRace then
				table.insert(datas,v)
			end
			if self.selectRace == 6 then
				table.insert(datas,v)
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		local rank = CompetitionCache.getMyRank()
		for i,v in pairs(LocalData.getNationalRank(rank)) do
			if not table.indexOf(ActivityCache.gethandbookData(), v.configid) then
				local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
				if HeroRace == self.selectRace then
					table.insert(datas,v)
				end
				if self.selectRace == 6 then
					table.insert(datas,v)
				end
			end
		end
	elseif self._type == GameConst.FIGHT_TYPE_14001 then
		for i,v in ipairs(ExpeditionCache.assistances) do
            if g_tab("TAB_Hero", v.hero.configid, 'HeroRace') == self.selectRace or self.selectRace == 6 then
            	local d = table.clone(v.hero)
            	d.item = v.item
                table.insert(datas, d)
            end
        end
        for i,v in ipairs(HeroCache.heroInfo) do
            if g_tab("TAB_Hero", v.configid, 'HeroRace') == self.selectRace or self.selectRace == 6 then
                table.insert(datas, v)
            end
        end
	elseif self._type == GameConst.FIGHT_TYPE_10000 then
		local heroinfos = table.clone(HeroCache.heroInfo)
		local u_Recommend = {}
		for i,v in ipairs(g_tabSrc('TAB_Trial')) do
			if v.GroupId == self._args.trialact.groupid and v.Difficulty == self._args.trialact.difficulty + 1 then
				u_Recommend = v.u_Recommend
				break
			end
		end
		for i,v in ipairs(heroinfos) do
			local race = g_tab("TAB_Hero",v.StarID,"HeroRace")
			print(race)
			v.race = race
			if race == 7 then
				v.race = 7
			elseif race == 4 then
				v.race = 5
			elseif race == 5 then
				v.race = 4
			elseif race == 1 then
				v.race = 3
			elseif race == 2 then
				v.race = 2
			elseif race == 3 then
				v.race = 1
			end
		end
		-- 排序优先级：星级>是否推荐>战斗力
		-- 优先按星级排，同星级按是否推荐排，推荐英雄靠前；同推荐状态按战斗力排，战斗力高的靠前
		table.sort(heroinfos, function(a, b)
			if a.star ~= b.star then
				return a.star > b.star
			end
			local uA = table.indexOf(u_Recommend, a.configid)
			if uA then
				uA = 1
			else
				uA = 0
			end
			local uB = table.indexOf(u_Recommend, b.configid)
			if uB then
				uB = 1
			else
				uB = 0
			end
			if uA ~= uB then
				return uA > uB
			end
			if a.fight ~= b.fight then
				return a.fight > b.fight
			end
			-- if a.lv ~= b.lv then
			-- 	return a.lv > b.lv
			-- end
			-- if a.race ~= b.race then
			-- 	return a.race > b.race
			-- end
		end)
		for i,v in ipairs(heroinfos) do
			v.u_Recommend = table.indexOf(u_Recommend, v.configid)
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			if HeroRace == self.selectRace then
				table.insert(datas,v)
			end
			if self.selectRace == 6 then
				table.insert(datas,v)
			end
			
		end
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		local info = {}
		for i,v in ipairs(HeroCache.heroInfo) do
			if v.star >= 5  and info[v.configid] and info[v.configid].fight < v.fight then
				info[v.configid] = v
				info[v.configid].isreliefer = 0
			elseif  v.star >= 5 and not info[v.configid] then
				info[v.configid] = v
				info[v.configid].isreliefer = 0
			end
		end
		local relieferinfo = nil
		if DuelkingCache.getrelieferinfo(self._args.curLevel) then
			relieferinfo = DuelkingCache.getrelieferinfo(self._args.curLevel)
			relieferinfo.isreliefer = 1
			table.insert(info,relieferinfo)
		end
		for i,v in pairs(info) do
			local hero = table.clone(v)
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			local StarID = g_tab("TAB_Hero",v.configid,"StarID")
			local level = nil
			local star = nil
			for _i,_v in ipairs(g_tabSrc("TAB_ElevateStar")) do
				if _v.StarID == StarID and _v.StarLevel ==  DuelkingCache.getminstar(v.star) then
					level = _v.MaxLevel
					star = v.star
				end
			end
			hero.star = DuelkingCache.getminstar(v.star)
			hero.lv = level
			hero.skinid = 0
			if HeroRace == self.selectRace then
				table.insert(datas,hero)
			end
			if self.selectRace == 6 then
				table.insert(datas,hero)
			end
		end
		self.heros17000 = datas
		-- dump(datas)
	else
		for i,v in ipairs(HeroCache.heroInfo) do
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			if HeroRace == self.selectRace then
				table.insert(datas,v)
			end
			if self.selectRace == 6 then
				table.insert(datas,v)
			end
		end
	end
	local maxNum = 30
	local num = 6
	local boder = 0
	local layout = nil
	local drawNum = #datas
	-- if drawNum%num ~= 0 then
	-- 	drawNum = drawNum + (num - drawNum%num)
	-- end
	-- print("-------",#datas,drawNum)
	-- table.sort( datas, function (a,b)
	-- 	return a.fight > b.fight
	-- end )
	self.datas = datas
	if  table.indexOf(self.raceFightGround,self._type) and g_raceTower and g_raceTower[self._args.race] then
		local line = g_player.lineups[self._args.line_type][1]
		local raceData = {}
        for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.id) then
                v.isLine = 1
            else
                v.isLine = 0    
            end
            if v.id == line.relieferid then
                v.isLine = 1
            end
            local race = g_tab("TAB_Item",v.configid,"HeroRace")
            if race == g_raceTower[self._args.race].Type - 1 or race == 7 then
            	table.insert(raceData,v)
            end	
        end
        datas = raceData
        -- dump(datas)
        print(debug.traceback())
        table.sort( datas, function (a,b)
            return g_sort_table_max(a,b,{"isLine","star","fight","configid"})
        end )
    elseif  self._type == GameConst.FIGHT_TYPE_19000  then
    	local lineType = 0
    	data = {}
    	if  ThreeWaysCache.battleData.Limit then
	    	
	    	lineType = 36 
	    	local data2 = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
	       	for i,v in ipairs(datas) do
	    		local heroData = g_tab("TAB_Hero",v.configid) 

				if data2.u_HeroType[1] == 0 and data2.u_HeroRace[1] ~= 0 and (table.indexOf(data2.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
					table.insert(data,v)
				elseif data2.u_HeroType[1] ~= 0 and data2.u_HeroRace[1] == 0 and table.indexOf(data2.u_HeroType,heroData.HeroType) then
					table.insert(data,v)
				elseif data2.u_HeroType[1] ~= 0 and data2.u_HeroRace[1] ~= 0 and (table.indexOf(data2.u_HeroType,heroData.HeroType) or (table.indexOf(data2.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7)) then
					table.insert(data,v)
				elseif data2.u_HeroType[1] == 0 and data2.u_HeroRace[1] == 0 then
					table.insert(data,v)
				end
	    	end
	    	datas = data
	    elseif 	ThreeWaysCache.battleData.SupportID then
	    	
	    	lineType = 37 
	    	local heroId = 10000 * ThreeWaysCache.battleData.SupportID + ThreeWaysCache.battleData.SupportID
	    	local hero = HeroCache.getHeroInfo(heroId, self._type,true)
	    	hero.lease = true
	    	-- datas = table.clone(HeroCache.heroInfo)
	    	local HeroRace = g_tab("TAB_Hero",hero.configid,"HeroRace")
			if HeroRace == self.selectRace then
				table.insert(datas,hero)
			end
			if self.selectRace == 6 then
				table.insert(datas,hero)
			end
	    end	
	    local line = g_player.lineups[lineType][self.line_index]
    	for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.id) then
                v.isLine = 1
            else
                v.isLine = 0    
            end
            if v.id == line.relieferid then
                v.isLine = 1
            end
            if v.lease then
            	v.isLine = 2
            end
        end
        for i,v in ipairs(datas) do
    		local race = g_tab("TAB_Hero",v.configid,"HeroRace")
			v.race = race
			if race == 7 then
				v.race = 7
			elseif race == 4 then
				v.race = 5
			elseif race == 5 then
				v.race = 4
			elseif race == 1 then
				v.race = 3
			elseif race == 2 then
				v.race = 2
			elseif race == 3 then
				v.race = 1
			end
            end
    elseif self._type == GameConst.FIGHT_TYPE_10002 then
    	for i,v in ipairs(datas) do
			local race = g_tab("TAB_Item",v.configid,"HeroRace")
			-- dump(race)
			if self:isInGroupLineup(v) then
				v.isLine = 1
			else
				v.isLine = 0
			end
			v.race = race
			if race == 7 then
				v.race = 7
			elseif race == 4 then
				v.race = 5
			elseif race == 5 then
				v.race = 4
			elseif race == 1 then
				v.race = 3
			elseif race == 2 then
				v.race = 2
			elseif race == 3 then
				v.race = 1
			end
		end
	else
		for i,v in ipairs(datas) do
			local race = g_tab("TAB_Item",v.configid,"HeroRace")
			-- dump(race)
			if self:isInLineup(v) then
				v.isLine = 1
			else
				v.isLine = 0
			end
			v.race = race
			if race == 7 then
				v.race = 7
			elseif race == 4 then
				v.race = 5
			elseif race == 5 then
				v.race = 4
			elseif race == 1 then
				v.race = 3
			elseif race == 2 then
				v.race = 2
			elseif race == 3 then
				v.race = 1
			end
		end
	end	
	if self._type == GameConst.FIGHT_TYPE_10000 then
	elseif self._type == GameConst.FIGHT_TYPE_14001 then
		local line = g_player.lineups[1][1]
        for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.id) then
                v.isLine = 1
            else
                v.isLine = 0    
            end
            if v.id == line.relieferid then
                v.isLine = 1
            end
        end
        table.sort( datas, function (a,b)
            return g_sort_table_max(a,b,{"isLine","star","fight","configid"})
        end )
    elseif self._type == GameConst.FIGHT_TYPE_17000 then
    	local line = g_player.lineups[23][self.line_index]
    	for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.id) then
                v.isLine = 1
            else
                v.isLine = 0    
            end
            if v.id == line.relieferid then
                v.isLine = 1
            end
        end
        table.sort( datas, function (a,b)
            return g_sort_table_max(a,b,{"isreliefer","isLine","star","fight","configid"})
        end )
    elseif table.indexOf(self.raceFightGround,self._type) then   
	else
		table.sort(datas, function(a, b)
			if a.isLine ~= b.isLine then
				return a.isLine > b.isLine
			end
			if a.star ~= b.star then
				return a.star > b.star
			end
			if a.lv ~= b.lv then
				return a.lv > b.lv
			end
			if a.race ~= b.race then
				return a.race > b.race
			end
			
			if a.fight ~= b.fight then
				return a.fight > b.fight
			end
		end)
	end

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_hero, -- 列表
	    num = 6, --每行多少列
	    datas = datas, --所有数据
	    item = self.Panel_hero_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	
	if GAME_NAME == "xiyou" then
		args.num = 5
	end
	if self._type == GameConst.FIGHT_TYPE_3002 then
		-- g_createListViewItem(self.ListView_hero,self.ListView_hero,num,datas,self.Panel_hero_fight,handler(self,self.updateHero),drawNum,nil,nil,nil,nil)
		args.item = self.Panel_hero_fight
		g_createListViewItemNew(args)
	elseif self._type == GameConst.FIGHT_TYPE_14001 then
		args.item = self.Panel_hero_fight
		g_createListViewItemNew(args)
	elseif self._type == GameConst.FIGHT_TYPE_3001 then
		if self._args.leasehero ~= nil then
			table.insert(datas, 1, self._args.leasehero) --添加好友援助精灵
		end
		-- g_createListViewItem(self.ListView_hero,self.ListView_hero,num,datas,self.Panel_hero_item,handler(self,self.updateHero),drawNum,nil,nil,nil,nil)
		g_createListViewItemNew(args)
	else
		-- g_createListViewItem(self.ListView_hero,self.ListView_hero,num,datas,self.Panel_hero_item,handler(self,self.updateHero),drawNum,nil,nil,nil,nil)
		g_createListViewItemNew(args)
	end
end

function UILine:isInLineup(sdata,index)
	index = index or 0
	local lineup = self:getLineupByIndex(index)
	for i,v in ipairs(lineup.heroid) do
		if v == sdata.id then
			return true
		end
	end
	if lineup.relieferid == sdata.id then
		return true
	end


end

function UILine:updateAllHeroItem( ... )
	for i,v in ipairs(self.ListView_hero.cells) do
		self:updateHero(v)
	end
end

function UILine:updateHeroById(id)
	if not self.ListView_hero.cells then
		return
	end	
	for i,v in ipairs(self.ListView_hero.cells) do
		if v.data and v.data.id == id then
			self:updateHero(v)
		end
	end
end

function UILine:createHeroItem(_args)
	local Panel = self.nodes.Panel_hero_Item:clone()
	local configid = _args.configid
	local netData = _args.netData or {}
    local needCallBack = _args.needCallBack
    local nogetway = _args.nogetway
    local tabdata = _args.tabdata
    local Image_lock_0 = g_seekWidgetByName(Panel,"Image_lock_0"):hide()
	local Image_bg  = g_seekWidgetByName(Panel,"Image_bg")
	local Image_icon  = g_seekWidgetByName(Panel,"Image_icon")
	local Image_selected  = g_seekWidgetByName(Panel,"Image_selected"):hide()
	local Text_num  = g_seekWidgetByName(Panel,"Text_num")
	local Image_race_type  = g_seekWidgetByName(Panel,"Image_race_type")
	local Text_lv  = g_seekWidgetByName(Panel,"Text_lv")
	local Panel_star  = g_seekWidgetByName(Panel,"Panel_star")
	local Panel_star_high  = g_seekWidgetByName(Panel,"Panel_star_high")
    local Image_line = g_seekWidgetByName(Panel,"Image_line"):hide()
    local eff_panel = g_seekWidgetByName(Panel,"eff_panel")
    local Image_dead = g_seekWidgetByName(Panel,"Image_dead")
    local Image_help = g_seekWidgetByName(Panel,"Image_help")
    local Image_refer = g_seekWidgetByName(Panel,"Image_refer")
    local Image_line_team = g_seekWidgetByName(Panel,"Image_line_team")
    local Text_star_lv = g_seekWidgetByName(Panel,"Text_star_lv")
    local Text_god_equip_quality = g_seekWidgetByName(Panel,"Text_god_equip_quality"):hide()
    local Image_help_player = g_seekWidgetByName(Panel,"Image_help_player"):hide()
    local Panel_effect_quality_box = g_seekWidgetByName(Panel,"Panel_effect_quality_box")
    local Panel_effect_quality = g_seekWidgetByName(Panel,"Panel_effect_quality")
    local Text_num = g_seekWidgetByName(Panel,"Text_num"):hide()
    local itemData = g_tab("TAB_Item",configid) 
    local itemData = g_tab("TAB_Item",configid)  
    if tabdata and next(tabdata) then
        itemData = tabdata.localData
    end
    local raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
        "common_32.png",
        "common_382.png",
	}
    Panel.nodes = {}
    Panel.nodes.Image_help = Image_help
    Panel.nodes.Image_help_player = Image_help_player
    Panel.nodes.Image_refer = Image_refer
    Panel.nodes.Image_line_team = Image_line_team  

    local localData = g_tab("TAB_Item",configid)
    local _type = 1
    if not localData then
        localData = g_tab("TAB_Monster",configid)
        if table.indexOf(self.raceFightGround,self._type) then
			localData = g_tab("TAB_MonsterEX",configid)
		end
        _type = 2
    end
    if not localData then
        print("======configid没有",configid)
    end
    if localData.ItemType == GameConst.IT_HERO_ITEM then
        localData = g_tab("TAB_Hero",localData.HeroID)
        _type = 2
    end

    if tabdata and next(tabdata) then
        localData = tabdata.localData
        _type = tabdata._type
    end

    local baseInfo = nil
    if _type == 2 then
        if itemData and itemData.ItemType == GameConst.IT_HERO_ITEM then
            baseInfo = LocalData.getHeroBaseInfo(itemData.HeroID,netData.star)
        else
            baseInfo = LocalData.getHeroBaseInfo(configid,netData.star)
        end
        if not baseInfo then
            baseInfo = localData
        end
    else
        baseInfo = localData
    end
    if not baseInfo then
        print("创建Item无配置，configid:", configid)
    end
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    -- print(configid)
    -- dump(netData)
    Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    if _type == 2 then
        if netData and netData.skinid and netData.skinid > 0 then
            g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..Icon..g_tab('TAB_Skin', netData.skinid, 's_ModelId')..".png",self)
        else
            g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
        end
        local star = netData.star or localData.InitialStar
        local advancelv = netData.star or 0
        star = star or 1
        Image_race_type:loadTexture(raceImgs[localData.HeroRace],1)
        if ResonanceCache.isResonateHero(netData.id) then
            Text_lv:setColor(cc.c3b(30, 116, 202))
        else
            Text_lv:setColor(cc.c3b(255, 255, 255))
        end
    else
        if localData.HeroRace == 0 then
            localData.HeroRace = 6
        end
        if localData.HeroRace >=0 and localData.HeroRace <7 then
            Image_race_type:loadTexture(raceImgs[localData.HeroRace],1)
        end
        g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..Icon..".png",self)
    end

    if netData.lv and  netData.lv == 0 then
        netData.lv = nil
    end
    if netData.level and  netData.level == 0 then
        netData.level = nil
    end
    if netData.lv then
    	Text_lv:setString(netData.lv)
    elseif netData.level then
        Text_lv:setString(netData.level)
    elseif netData.Level then
        Text_lv:setString(netData.Level)
   	else
   		Text_lv:setString("")
    end

    if netData.star then
        g_setStar(Panel_star,Panel_star_high,netData.star)
        if netData.star >= 10 then
            local effec1 = GameEffect:create(self,4,100)
		    effec1:setAnimation(0,"animation_1",true)
		    effec1:setPosition(Panel_effect_quality_box:getContentSize().width/2,Panel_effect_quality_box:getContentSize().height/2)
		    effec1:addTo(Panel_effect_quality_box)

		    local effec2 = GameEffect:create(self,4,100)
		    effec2:setAnimation(0,"animation_2",true)
		    effec2:setPosition(Panel_effect_quality:getContentSize().width/2,Panel_effect_quality:getContentSize().height/2)
		    effec2:addTo(Panel_effect_quality)
        end
    else
        Text_star_lv:setString("")
        Panel_star_high:hide()
    end
    if netData.id and _args.linetype then
        for i,v in ipairs(g_player.lineups) do
            if (v[1].lineuptype == _args.linetype or _args.linetype == 0) and v[1].relieferid == netData.id then
                Image_help_player:show()
                break
            end
        end
    end
    if _args.reliefer then
        Image_help_player:show()
    end

    Panel.showhelp = function()
    	Image_help:show()
	end

	Panel.setSelect = function(se)
		if se then
			Image_selected:show()
		else
			Image_selected:hide()
		end
	end

    return Panel
end

function UILine:updateHero(item)
	-- dump(item.data)
	local _root = item
	local lineindex = 1
	if self._type == GameConst.FIGHT_TYPE_10002 then
		lineindex = self.line_index
	end
	if self._type == GameConst.FIGHT_TYPE_5006 then
		lineindex = self.line_index
	end
	if self._type == GameConst.FIGHT_TYPE_3002 then
		item.Panel_heroicon = g_seekWidgetByName(item,"Panel_heroicon")
		item.Image_dead = g_seekWidgetByName(item,"Image_dead")
		item.LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")
		_root = item.Panel_heroicon
		_root.data = item.data
	elseif self._type == GameConst.FIGHT_TYPE_14001 then
		item.Panel_heroicon = g_seekWidgetByName(item,"Panel_heroicon")
		item.Image_dead = g_seekWidgetByName(item,"Image_dead")
		item.LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")
		_root = item.Panel_heroicon
		_root.data = item.data
	end
	local data = item.data
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	if _root.nitem then
	else
		local nitem = self:createHeroItem({configid = data.configid,netData = data})
		nitem:setPosition(cc.p(0, 0))
		_root.nitem = nitem
		_root:addChild(nitem)
	end
	_root.nitem.nodes.Image_help:hide()
	_root.nitem.nodes.Image_help_player:hide()
	if _root.data.id == self.lineups[lineindex].relieferid then
		_root.nitem.nodes.Image_help_player:show()
	end
	if data.reliefer then
		_root.nitem.nodes.Image_help_player:show()
	end	
	if _root.data.lease == true then
		_root.nitem.nodes.Image_help:show()
	end
	if _root.data.u_Recommend then 
		_root.nitem.nodes.Image_refer:show()
	end
	if self._type == GameConst.FIGHT_TYPE_17000 then
		if DuelkingCache.helpHero[self._args.curLevel] and data.id == DuelkingCache.helpHero[self._args.curLevel].id then
			_root.nitem.nodes.Image_help:show()
		end
	end
	if self._type == GameConst.FIGHT_TYPE_3002 then
		local hp_percent = data.hp_percent or 100
		if hp_percent <= 0 then
			item.Image_dead:show()
		else
			item.Image_dead:hide()
		end
		item.LoadingBar_hp:setPercent(data.hp_percent or 100)
	elseif self._type == GameConst.FIGHT_TYPE_14001 then
		item.LoadingBar_hp:setPercent(100)
		item.Image_dead:hide()
	 	for i,v in ipairs(ExpeditionCache.hero) do
	        if v.heroid == data.id then
	            item.LoadingBar_hp:setPercent(v.hpper / 100)
	            if v.hpper == 0 then
	                item.Image_dead:show()
	            end
	            break
	        end
	    end
	    if data.item then
	    	_root.nitem.showhelp()
	    end
	end
	_root.allDatas = allDatas
	_root.data = data
	if self._type == GameConst.FIGHT_TYPE_10002 then
		local Image_line_team = _root.nitem.nodes.Image_line_team
		local lineup = self:isInGroupLineup(data)
		if Image_line_team then
			if lineup then
				Image_line_team:show()
				-- dump('res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png')
				g_loadTextureByCode(g_seekWidgetByName(Image_line_team, 'Image_line_num'), 'res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png',self)
			else
				Image_line_team:hide()
			end
		end
		_root.nitem.setSelect(false)
	elseif self._type == GameConst.FIGHT_TYPE_17000 then
		local Image_line_team = _root.nitem.nodes.Image_line_team
		local lineup = self:isInGroupLineup(data)
		if Image_line_team then
			if lineup then
				Image_line_team:show()

				if DuelkingCache.helpHero[self._args.curLevel] and data.id == DuelkingCache.helpHero[self._args.curLevel].id then
					_root.nitem.nodes.Image_help:show()
				end
				-- dump('res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png')
				g_loadTextureByCode(g_seekWidgetByName(Image_line_team, 'Image_line_num'), 'res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png',self)
			else
				Image_line_team:hide()
			end
		end
		_root.nitem.setSelect(false)
	elseif self._type == GameConst.FIGHT_TYPE_5004 or self.line_type == 32 then
		local Image_line_team = _root.nitem.nodes.Image_line_team
		local lineup = self:isInGroupLineup(data)
		if Image_line_team then
			if lineup then
				Image_line_team:show()
				g_loadTextureByCode(g_seekWidgetByName(Image_line_team, 'Image_line_num'), 'res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png',self)
			else
				Image_line_team:hide()
			end
		end
		_root.nitem.setSelect(false)
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		local Image_line_team = _root.nitem.nodes.Image_line_team
		local lineup = self:isInGroupLineup(data)
		if Image_line_team then
			if lineup then
				Image_line_team:show()
				g_loadTextureByCode(g_seekWidgetByName(Image_line_team, 'Image_line_num'), 'res/icon/UIFight/line_team_'..(lineup.index + 1)..'.png',self)
			else
				Image_line_team:hide()
			end
		end
		_root.nitem.setSelect(false)
	else
		local Image_line_team = _root.nitem.nodes.Image_line_team
		Image_line_team:hide()
		if self:isInLineup(data) then
			_root.nitem.setSelect(true)
			-- _root.nitem:setLocked()
		else
			_root.nitem.setSelect(false)
		end
	end
	if g_manager:find('UIGuildTask') then
		UIBase:addTouchEventListenerWithType(_root,handler(self,self.touchHeroFunc))
	else
		_root:onTouch(function(event)
	    	if event.name == "began" then
	    		if not self.touchTime then
	    			self.touchTarget = event.target
	    			self.touchTime = g_now_time()
	    		end
    			AudioUtils.playButtonEffect()
	    		print("touch " .. event.name .. ":" .. event.target:getName())
	    	elseif event.name == "cancelled" then
	    		self.touchTime = nil
	    		print("touch " .. event.name .. ":" .. event.target:getName())
	    	elseif event.name == "ended" then
	    		self.touchTime = nil
	    		print("touch " .. event.name .. ":" .. event.target:getName())
	    		if g_manager:find('UISpaceHeroMessage') then
	    		else
	    			self:touchHeroFunc(event.target)
	    			self:changeChnanllgeState()
	    		end
	    	end
	    end)
	end
end

function UILine:isInGroupLineup(data)
	for i,v in ipairs(self.lineups) do
		if table.indexOf(v.heroid, data.id) or v.relieferid == data.id then
			return v
		end
	end
end

function UILine:chanegFormation(formationid,heroid)
	local lineup = self:getLineupByIndex()
	for i,v in ipairs(lineup.heroid) do
		lineup.heroid[i] = heroid[i]
	end
	lineup.formationid = formationid
	self:drawLineup()
	self:drawFormationPoint()
	if self._type == GameConst.FIGHT_TYPE_12000 or self._type == GameConst.FIGHT_TYPE_2001 then
		if self:getcheckIsLineUp() then
			self.nodes.Text_three_way_tips:setColor(g_convertColor("008000"))
        else	
            self.nodes.Text_three_way_tips:setColor(g_convertColor("FF3519"))
    	end
	end
end

function UILine:initAdventureUI()
	self.Panel_adv_buff = g_seekWidgetByName(self._root,"Panel_adv_buff"):hide()  											
	self.Text_adv_level = g_seekWidgetByName(self._root, 'Text_adv_level')
	self.Text_adv_buff = g_seekWidgetByName(self._root, 'Text_adv_buff')
	self.Button_fight_close = g_seekWidgetByName(self._root,"Button_fight_close", handler(self, self.exitFight)):hide() 	
	self.Panel_gift_time = g_seekWidgetByName(self._root,"Panel_gift_time"):hide() 											
	self.Text_get = g_seekWidgetByName(self._root, 'Text_get')
	self.Panel_item = g_seekWidgetByName(self._root, 'Panel_item')
	self.Panel_get_effect = g_seekWidgetByName(self._root, 'Panel_get_effect')
	self.Panel_adv_reward = g_seekWidgetByName(self._root,"Panel_adv_reward"):hide()
	self.Panel_reward_tips = g_seekWidgetByName(self._root,"Panel_reward_tips"):hide() 										
	self.Text_reward_tips = g_seekWidgetByName(self._root, 'Text_reward_tips')
	self.rewardIcon = {}
	self.rewardNum  = {}
	self.trial.skills = AdventureCache.openData.skillids
	for i=1,3 do
		table.insert(self.rewardIcon, g_seekWidgetByName(self.Panel_adv_reward, 'Image_item_icon_'..i))
		table.insert(self.rewardNum, g_seekWidgetByName(self.Panel_adv_reward, 'Image_item_num_'..i))
	end
	for i,v in ipairs(AdventureCache.openData.infinitelist) do
		if v.ctype == self.trial.ctype then
			self.trial.initchapterid = v.initchapterid;
			break
		end
	end
end

--无尽试炼奖励展示
function UILine:countAdventureReward( )
	if self.rewardNum == nil then
		self:initAdventureUI()
	end

	local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()

	self.Panel_adv_buff:show()
	self.trial.skills = AdventureCache.openData.skillids
	self.Text_adv_level:setString(string.format(g_getStrById(614), self.trial.curchapterid))

	if self.trial.skills ~= nil and #self.trial.skills > 0 then
		local buffstr = ''
		for k,v in ipairs(self.trial.skills) do
			--print(#self.trial.skills ,k,v)
			buffstr = buffstr..g_tab('TAB_Skill', v, 's_Name')
			break
		end
		self.Text_adv_buff:setString(g_getStrById(615)..buffstr)
	else
		self.Text_adv_buff:setString(g_getStrById(615)..g_getStrById(517))
	end
	if rewardchapterid == 0 then
		rewardchapterid = initchapterid - 1
	end
	if curchapterid - 1 < rewardchapterid + 1 then
		self.Panel_reward_tips:show()
		self.Text_reward_tips:setString(string.format(g_getStrById(617), rewardchapterid + 1 - (curchapterid - 1), rewardchapterid)) --已累计奖励:再过%s关开始结算(今日至第%s关)
		self.Panel_adv_reward:hide()
	else
		self.Panel_adv_reward:show()
		self.Panel_reward_tips:hide()
	end

	--奖励统计
	local dropdatas = {}   
	for i=rewardchapterid + 1, curchapterid - 1 do
		local level = LocalData.getEndlessLevelData(AdventureCache.openData.ctype, i)
		if level then
			for i_,v_ in ipairs(g_tabSrc("TAB_Drop")) do
				if level.EveryDayReward == v_.DropID then
					if dropdatas[v_.DropItemID] then
						dropdatas[v_.DropItemID] = dropdatas[v_.DropItemID] + v_.MaxDropNum
					else
						dropdatas[v_.DropItemID] = v_.MaxDropNum
					end
				end
			end
		end
	end

	local rindex = 1
	for k,v in pairs(dropdatas) do
		if rindex <= #self.rewardIcon then
			g_loadTextureByCode(self.rewardIcon[rindex], 'res/icon/Item/item_'..g_tab('TAB_Item', k, 'Icon')..'.png',self)
			self.rewardIcon[rindex]:show()
			self.rewardNum[rindex]:setString(v)
			self.rewardNum[rindex]:show()
			rindex = rindex + 1
		else
			break
		end
	end
	for i=rindex,#self.rewardNum do
		self.rewardNum[i]:hide()
		self.rewardIcon[i]:hide()
	end

	--通关奖励
	local plan = nil
	local ctype = AdventureCache.openData.ctype
	for i,v in ipairs(g_player.planlist) do
		if v.tid == ctype + 2 then
			plan = v
			--dump(plan)
			break
		end
	end
	local planindex = 0
	for i,v in ipairs(g_tabSrc('TAB_StageClear')) do 
		if v.Type == ctype + 2 then
			if v.RewardIndex > plan.rewardindex then
				self.plan = plan
				if plan.val >= v.Param then
					self.canAwardplan = true
					self.Text_get:setString(g_getStrById(138))
					self.Panel_get_effect:removeAllChildren()
					local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
				    effect:addTo(self.Panel_get_effect)
				    effect:setPosition(self.Panel_get_effect:getContentSize().width/2,self.Panel_get_effect:getContentSize().height/2)
				    effect:setAnimation(0,"animation",true)
				    self:addReddot(self.__cname, self.Panel_get_effect, -12, -14, nil, nil, nil, nil, 'noinsert')
				else
					self.canAwardplan = false
					self.Panel_get_effect:removeAllChildren()
					self.Text_get:setString(string.format(g_getStrById(2182), math.max(0, v.Param)))
				end
				self.Panel_item:removeAllChildren()
				local Item = G_ItemAll:icon({configid = v.u_Reward[1][1], netData = {count = v.u_Reward[1][2]}})
				Item:setScale(0.79)
				self.Panel_item:addChild(Item)
				self:addTouchEventListenerWithType(self.Panel_item, handler(self, self.onAwardplanHandler))
				self.Panel_gift_time:show()
				break
			end
		end
	end
end

function UILine:onAwardplanHandler()
	if self.canAwardplan then
		local ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(AdventureCache.openData.ctype)
		-- g_openDlgWithName('UIAdventureTrialGet', nil, {tid = ctype + 2, rewardindex = curchapterid})
		local reader = player_pb.MSG_PLAYER_GETREWARD_REQ ()
		reader.tid = self.plan.tid
		reader.rewardindex = self.plan.rewardindex + 1
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ, reader)
	end
end

function UILine:onExit( ... )
	if GAME_NAME == "xiyou" then
		if g_manager:find("UIChampion") then
		else
			g_manager:find("UIMainHome"):show()
		end
	end

	-- local returncode = self.battleData.returncode
	if self.fightIsEnd then
	else
		FightCache.setBattleData(self.battleData,self.roundIndex,self.fireindex,self._args.datalist,self._args.dataIndex)
		if self.battleData and FightCache.battleData[self.battleData.fighttype] then
			print("未结束切战斗设置时间为：",FightCache.battleData[self.battleData.fighttype].changeTime, g_getLeaveTimeH(FightCache.battleData[self.battleData.fighttype].endTime - FightCache.battleData[self.battleData.fighttype].changeTime)..'后结束')
		end
	end
	if self._type == GameConst.FIGHT_TYPE_2003 or self._type == GameConst.FIGHT_TYPE_2004 then
		if g_manager:find('UIHook') then
			g_openDlgWithName("UIHookFunction",DlgManager._ui )
		end
	end
	ArtifactCache.unsaveLine = nil
	print("onExit:",self.__cname)

	if g_manager:find("UIArenaHighRank") then
        g_manager:find("UIArenaHighRank"):show()
    end

	if g_manager:find("UILevelRank") then
        g_manager:find("UILevelRank"):show()
    end
    if g_manager:find("UIAdventureTrialRank") then
    	 g_manager:find("UIAdventureTrialRank"):show()
    end

    if g_manager:find("UIGuildRank") then
    	g_manager:find("UIGuildRank"):show()
    end

    if g_manager:find("UIMazeRank") then
    	g_manager:find("UIMazeRank"):show()
    end
    if g_manager:find("UIGuildWarRank") then
    	g_manager:find("UIGuildWarRank"):show()
    end
    if	g_manager:find("UIHook") or g_manager:find('UIStory') then
		AudioUtils.playMusic('afk')
	else
		AudioUtils.playMusic('pick')
	end
	
	print("returncode->>>>>>>>>>>>>",returncode)
	-- if returncode == 2 then -- 失败
	-- 	if g_manager:find("UIChess") then
	-- 		g_manager:find("UIChess"):updateNextFloorEffet()
	-- 	end
	-- end
end

function UILine:closeView()
	if self.bigmove and self.bigmove.close then
		self.bigmove:close()
		self.bigmove = nil
	end
	if self.bigmovenew and self.bigmovenew.close then
		self.bigmovenew:close()
		self.bigmovenew = nil
	end
	if self.combat and self.combat.close then
		self.combat:close()
		self.combat = nil
	end
	if self.threestar and self.threestar.close then
		self.threestar:close()
		self.threestar = nil
	end
	if g_need_clean_up then
		if self.ListView_hero then
			self.ListView_hero:stopAllActions()
			self.ListView_hero:removeAllChildren()
		end
	end
	print('CLOSE VIEW  self._type', self._type)
	if self._type == GameConst.FIGHT_TYPE_1001 then
		g_closeDlgWithName("UIHook")
		g_closeDlgWithName("UIHookFunction")
		if g_manager:find('UIMap') or g_manager:find('UIExpedition') then --有地图不打开
		else
			g_closeDlgWithName('UIArena')
			if g_is_ios_check then
				if FAXINGNAME == "kaibu2" then
				else
					g_openDlgWithName("UIStory",DlgManager._view)
				end
			else
				g_openDlgWithName("UIHook",DlgManager._view)
			end
		end
		-- g_openDlgWithName("UIHookFunction",DlgManager._view)
	elseif self._type == GameConst.FIGHT_TYPE_3002 then
		if g_main_home and g_manager:find('UIChampion') then
			g_main_home:hide()
		end
	end
	if self._type == GameConst.FIGHT_TYPE_100 then
		if g_manager:find('UIHook') then
			g_openDlgWithName("UIHookFunction",DlgManager._view)
		end
	end
	-- print('self._type == GameConst.FIGHT_TYPE_1001', self._type , GameConst.FIGHT_TYPE_1001)
	if self._type == GameConst.FIGHT_TYPE_1001 then --主线
		if g_manager:find("UIHook") then
			-- g_manager:find("UIHookFunction"):show()
			-- g_openDlgWithName
			-- g_manager:find("UIHookFunction"):fightBtnHide()
			-- g_manager:find("UIHookFunction"):artifactShow()
		else
			-- g_openDlgWithName('UIHook', DlgManager._view)
			-- g_manager:find("UIHookFunction"):show()
			-- g_manager:find("UIHookFunction"):fightBtnHide()
			-- g_manager:find("UIHookFunction"):artifactShow()
		end
	end
	-- if g_is_guide_task then
		if g_manager:find("UIChapterRewardBox") then
			g_closeDlgWithName("UIChapterRewardBox")
		end
		if g_manager:find("UIDaily") then
			g_closeDlgWithName("UIDaily")
		end
		if g_manager:find("UIRisks") then
			g_closeDlgWithName("UIRisks")
		end
		if g_manager:find("UIRisksDispatch") then
			g_closeDlgWithName("UIRisksDispatch")
		end
	if g_manager:find("UIBuff") then
		g_closeDlgWithName("UIBuff")
	end
	if g_manager:find("UIBuffShow") then
		g_closeDlgWithName("UIBuffShow")
	end

	g_closeDlgWithName("UIAllHeroFight")
	g_closeDlgWithName("UIAllHeroFightNow")

end

function UILine:getchallengeButtonEnable()
	if (self._type ~= 0 and self._type ~= GameConst.FIGHT_TYPE_10002 or self._args.fightin and self._type == GameConst.FIGHT_TYPE_10002) and self._changeFunc_done then
		return true
	end

end

--挑战 或者保存阵容 回调
function UILine:changeFunc()
	print("挑战 或者保存阵容 回调",self:getchallengeButtonEnable())
	if self:getchallengeButtonEnable() then
		return
	end
	if self._type == GameConst.FIGHT_TYPE_17000 and not DuelkingCache.isHeroLine(self.lineups) then
		g_showTipsById(2841)
		return
	end
	if self._type == GameConst.FIGHT_TYPE_2003 then
		self.nodes.Button_back_1:show()
	end
	
	self._changeFunc_done = true

	self.otherData = {
		levelid = g_player.levelid,
		tower_process = g_player.tower_process,
		instancetype = self.instancetype,
		difficulty = self.difficulty,
		isMaze = self._args.maze
	}

	self.rolereadyState = 0  --挑战前，可能改变了阵容，重新统计模型状态

	if ContestCache.info and ContestCache.info.stage and ContestCache.info.stage >= 5  and self.line_type == 17 and self._type == 0 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2552), function()
			local lineup = self:getLineupByIndex()
			local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
			readerline.lineuptype = self.line_type
			readerline.index = 0
			readerline.formationid = lineup.formationid
			readerline.weaponid = lineup.weaponid
			readerline.heartenid = lineup.heartenid
			readerline.relieferid = lineup.relieferid
			-- dump('援军')
			-- dump(readerline.relieferid)
			for i,v in ipairs(lineup.heroid) do
				readerline.heroid:append(v)
			end
			for i,v in ipairs(lineup.cards) do
				readerline.cards:append(v)
			end
			local canset = false
			for i,v in ipairs(lineup.heroid) do
				if v ~= 0 then
					canset = true
				end
			end
			if not canset then
				self._changeFunc_done = nil
				g_showTipsById(413)
				return
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
			self:closeUI()
		end)
		return
	end
	--战前保存阵型
	if self._type ~= GameConst.FIGHT_TYPE_10002 and self._type ~= GameConst.FIGHT_TYPE_19000 and self._type ~= GameConst.FIGHT_TYPE_17000 and self._type ~= GameConst.FIGHT_TYPE_5004 and self.line_type ~= 32 and self._type ~= GameConst.FIGHT_TYPE_2004 then
		local lineup = self:getLineupByIndex()
		local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
		readerline.lineuptype = self.line_type
		readerline.index = 0
		readerline.formationid = lineup.formationid
		readerline.weaponid = lineup.weaponid
		readerline.heartenid = lineup.heartenid
		readerline.relieferid = lineup.relieferid
		-- dump('援军')
		-- dump(readerline.relieferid)
		-- dump(lineup.heroid)
		if table.indexOf(self.raceFightGround,self._type) then
			readerline.relieferid = 0
		end	
		if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 0 then
			for i,v in ipairs (lineup.heroid) do
				if v ~= 0 then
					local data = HeroCache.getHeroInfo(v)
					if ResonanceCache.checkLineSunAndBase(data,lineup) then
						self._changeFunc_done = nil
						self.fightIsBegin = nil
						g_showTipsById(4169)
						return 
					end
				end
			end
		end	
		local count = 0
		for i,v in ipairs(lineup.heroid) do
			if v > 0 then
				count = count + 1
			end
			readerline.heroid:append(v)
		end
		if count > 5 then
			g_showTipsById(4459)
			return
		end
		for i,v in ipairs(g_player.lineups[self.line_type][1].cards) do --临时阵容无法镶嵌卡片
			readerline.cards:append(v)
		end
		local canset = false
		for i,v in ipairs(lineup.heroid) do
			if v ~= 0 then
				canset = true
			end
		end
		if not canset and g_tab("TAB_Arrang",self._type,"IsDelete") ~= 1  then
			self._changeFunc_done = nil
			g_showTipsById(413)
			return
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
	end
	if self._type == GameConst.FIGHT_TYPE_19000 then
		local lineup = self:getLineupByIndex()
		local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
		readerline.lineuptype = self.line_type
		readerline.index = 0
		readerline.formationid = lineup.formationid
		readerline.weaponid = lineup.weaponid
		readerline.heartenid = lineup.heartenid
		-- readerline.relieferid = lineup.relieferid
		readerline.relieferid = lineup.relieferid
		-- dump('lineup.relieferid',lineup.relieferid)
		-- dump(readerline.relieferid)
		-- dump(lineup.heroid)
		-- dump(lineup)
		local relieferIndex = nil
		local suppId = nil
		for i,v in ipairs(lineup.heroid) do
			readerline.heroid:append(v)
			if tonumber(v) < 10000 and tonumber(v) ~= 0 then
				relieferIndex = i
				suppId = v
			end	
		end
		if tonumber(lineup.relieferid) < 10000 and tonumber(lineup.relieferid) ~= 0 then
			relieferIndex = 0
			suppId = lineup.relieferid
		end	
		if relieferIndex then
			print("suppId = "..suppId)
			readerline.stone_reliefer = g_tab("TAB_StoneOceanSupport",suppId,"Hero")
			readerline.stone_reliefer_pos = relieferIndex

			print(g_tab("TAB_StoneOceanSupport",suppId,"Hero"),"relieferIndex="..relieferIndex)
		end	
		for i,v in ipairs(self.lineups[self.line_index].cards) do --临时阵容无法镶嵌卡片
			readerline.cards:append(v)
		end
		local canset = false
		for i,v in ipairs(lineup.heroid) do
			if v ~= 0 then
				canset = true
			end
		end
		if not canset then
			self._changeFunc_done = nil
			g_showTipsById(413)
			return
		end
		readerline.stone_ocean_module = ThreeWaysCache.battleData.Module
		if ThreeWaysCache.battleData.Level then
			readerline.stone_ocean_level = ThreeWaysCache.battleData.Level
			readerline.stone_ocean_road = ThreeWaysCache.battleData.Road
		end	
		local isTrue,str = self:checkIsAcc(lineup)
		if not isTrue then
			self._changeFunc_done = nil
			local data = g_tab("TAB_StoneOceanLimit",ThreeWaysCache.battleData.Limit)
			if str then
				g_openTips(str)
			else
				g_openTips(data.s_Des)
			end
			return
		end	
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
		-- return

		
	end	
	-- print(debug.traceback())
	ArtifactCache.unsaveLine = nil
	if self._type > 0 and self._type ~= GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_10002 and self._args.fightin then
		self.fightIsBegin = true
	end
	if self._type == 0 and self.line_type ~= 32 then
		print("fight0阵容保存")
		if self.line_type == 1 then
			g_need_change_hook_formation = true
		else
			if self._args.uifrom == 'UIMyHeroBag' then
			else
				self:closeUI()
			end
		end
		-- g_showTipsById(1102)
	elseif self._type == GameConst.FIGHT_TYPE_18000 then --
		NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_CHALLENGE_REQ)
	elseif self._type == GameConst.FIGHT_TYPE_17000 then --决斗王国
		for _i,_v in ipairs(self.lineups) do
			-- if _i > self._args.monsterNum then
			-- 	break
			-- end
			-- dump("发送次数",_i)
	        local reader = duelking_pb.MSG_DUELKING_SAVELINE_REQ()
	        reader.floorid = self._args.curLevel
	        -- dump("发送的英雄数量",#_v.heroid)
	        for i,v in ipairs(_v.heroid) do
	        	local configid = DuelkingCache.getHero(v)
	        	-- dump(configid,"保存个数"..i)
	            reader.lines.heroid:append(configid)
	            if  DuelkingCache.duelking[self._args.curLevel].reliefer  and DuelkingCache.helpHero[self._args.curLevel] and DuelkingCache.helpHero[self._args.curLevel].id == v and DuelkingCache.ishelpHero then
	            	reader.lines.reliefer = configid
	            	reader.lines.relieferpos = i
	            end
	        end
	        reader.lines.formationid = _v.formationid
	        reader.lines.index = _v.index
	        reader.lines.linetype = 1
	        NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SAVELINE_REQ,reader)
		end
        local reader = duelking_pb.MSG_DUELKING_CHALLENGE_REQ()
		reader.floorid = self._args.curLevel
		reader.levelid = self._args.curIndex
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_CHALLENGE_REQ,reader)
	 --    -- end
	elseif self._type == GameConst.FIGHT_TYPE_10002 then
		dump(self._args.linein)
		if self._args.linein then
			local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
			for i,v in ipairs(self.lineups) do
				if i <= NationalArena.TeamNum then
					local atknum = 0
					for j,k in ipairs(v.heroid) do
						if k > 0 then
							atknum = atknum + 1
						end
					end
					if atknum == 0  then
						self._changeFunc_done = nil
						return g_showTipsById(2846)
					end
				end
			end

			for j,lineup in ipairs(self.lineups) do
				if j <= NationalArena.TeamNum then
					local reader = competition_pb.MSG_COMPETITION_SAVELINE_REQ()
					for i,v in ipairs(lineup.heroid) do
						reader.lines.heroid:append(math.floor(v / 10000))
					end
					reader.lines.formationid = lineup.formationid
					reader.lines.reliefer = math.floor(lineup.relieferid / 10000)
					reader.lines.index = lineup.index
					reader.lines.artifactid = lineup.weaponid
					reader.lines.linetype = 0  --0防守 1进攻
					NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELINE_REQ, reader)
				end
			end
			g_showTipsById(1102)
		elseif self._args.fightin then
			local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
			for i,v in ipairs(self.lineups) do
				if i <= NationalArena.TeamNum then
					local atknum = 0
					for j,k in ipairs(v.heroid) do
						if k > 0 then
							atknum = atknum + 1
						end
					end
					if atknum == 0  then
						self._changeFunc_done = nil
						self.fightIsBegin = nil
						return g_showTipsById(2846)
					end
				end
			end

			for j,lineup in ipairs(self.lineups) do
				if j <= NationalArena.TeamNum then
					local reader = competition_pb.MSG_COMPETITION_SAVELINE_REQ()
					for i,v in ipairs(lineup.heroid) do
						reader.lines.heroid:append(math.floor(v / 10000))
					end
					reader.lines.formationid = lineup.formationid
					reader.lines.reliefer = math.floor(lineup.relieferid / 10000)
					reader.lines.index = lineup.index
					reader.lines.artifactid = lineup.weaponid
					reader.lines.linetype = 0  --0防守 1进攻
					NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELINE_REQ, reader)
				end
			end

			CompetitionCache.RivalInfo = {}
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_CHALLENGE_REQ)
		end
	elseif self._type == GameConst.FIGHT_TYPE_1001 then
		local reader = chapter_pb.MSG_CHAPTER_CHALLENGE_REQ()
		reader.levelid = g_player.levelid
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_CHALLENGE_REQ,reader)
		-- g_openDlgWithName("UIHookFunction",DlgManager._view)
		-- g_manager:find("UIHookFunction"):show()
		if g_is_ios_check then
			if FAXINGNAME == "kaibu2" then
			else
				g_openDlgWithName("UIStory",DlgManager._ui) --:artifactHide()
			end
		else
			g_openDlgWithName("UIHookFunction",DlgManager._ui) --:artifactHide()
			if g_manager:find("UIHookFunction") then
				g_manager:find("UIHookFunction"):artifactHide()
			end
		end
		self.ListView_hero:stopAllActions()
		-- g_manager:find("UIHookFunction"):fightBtnHide()
	elseif self._type == GameConst.FIGHT_TYPE_2003 then
		NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_REQ)
		
	elseif self._type == GameConst.FIGHT_TYPE_2000 then
		local reader = tower_pb.MSG_TOWER_CHALLENGE_REQ()
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_CHALLENGE_REQ,reader)
		self.combat:showElements()
	elseif table.indexOf(self.raceFightGround,self._type) then
		local reader = racetower_pb.MSG_RACETOWER_CHALLENGE_REQ()
		reader.layer = g_raceTower[self._args.race].Level
		-- dump(g_raceTower)
		reader.race_type = g_raceTower[self._args.race].Type
		NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_CHALLENGE_REQ,reader)	
	elseif self._type == GameConst.FIGHT_TYPE_2001 then
		local reader = tower_pb.MSG_TOWER_PURGATORY_CHALLENGE_REQ()
		reader.layer = self._args.layer
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_REQ,reader)	
	elseif self._type == GameConst.FIGHT_TYPE_3000 then
		local reader = instance_pb.MSG_INSTANCE_CHALLENGE_REQ()
		reader.instancetype = self.instancetype
		reader.difficulty	= self.difficulty
		NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_CHALLENGE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_6001 then
		local reader = chaos_pb.MSG_CHAOS_BATTLE_REQ()
		reader.race = self.race
		-- reader.level	= self.level
		NetWorkManager.sendMsg(msg_pb.MSGID_CHAOS_BATTLE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_3003 then --星河神殿
		local lineup = self:getLineupByIndex()
		local reader = temple_pb.MSG_TEMPLE_CHALLENGE_REQ()
		reader.pos = self._args.args.pos
		reader.evolutioncount	= self._args.args.count
		reader.linetype = lineup.formationid
		NetWorkManager.sendMsg(msg_pb.MSGID_TEMPLE_CHALLENGE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_8000 then --觉醒试炼
		local reader = activity_pb.MSG_ACTIVITY_EXTREMETRAINING_CHALLENGE_REQ()
		-- reader.hero
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_CHALLENGE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_4000 then --公会副本
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_REQ)
		local reader = faction_pb.MSG_FACTION_LEVEL_LIST_REQ() 
		reader.levelid:append(self.guild.leveleid)
	    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ,reader)
 	elseif self._type == GameConst.FIGHT_TYPE_3001 then 			--无尽试炼
 		print('-=-=-=-==-=-changefunc-=-=-=-=-=:', self.trial.curchapterid, self.trial.initchapterid, self.trial.ChoseCd)
		-- if self.trial.first == 0 then
			g_openDlgWithName('UIAdventureTrialSelect', nil, {ctype = self.trial.ctype, canclose = false, lines = self.lineups, isreset = 1})
		-- else
		-- 	local readerChallenge = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
		-- 	readerChallenge.reset = self.trial.reset
		-- 	readerChallenge.ctype = self.trial.ctype
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,readerChallenge)
		-- end
		-- print('-=-=-=-=-=-=-==self.trial.reset:', self.trial.reset)
	elseif self._type == GameConst.FIGHT_TYPE_3002 then --位面
		-- local reader = planewar_pb.MSG_PLANEWAR_SELETE_REQ()
		-- reader.selectpos = self.planewar_levelData.location
		-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_SELETE_REQ,reader)
		if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 0 then
			for i,v in ipairs (self.lineups[self.line_index].heroid) do
				if v ~= 0 then
					local data = HeroCache.getHeroInfo(v)
					if ResonanceCache.checkLineSunAndBase(data,self:getLineupByIndex()) then
						self._changeFunc_done = nil
						self.fightIsBegin = nil
						return 
					end
				end
			end
		end	
		local reader = conquer_pb.MSG_CONQUER_CHALLENGE_REQ()
		reader.block_id = self.planewar_levelData.block_id
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_CHALLENGE_REQ,reader)
		-- self:closeUI()
	elseif self._type == GameConst.FIGHT_TYPE_6002 then --次元逆袭
		NetWorkManager.sendMsg(msg_pb.MSGID_DIMENSIONAL_ACK_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_4003 then --公会boss
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_CHALLENGE_REQ)
		self.combat:showElements()
	elseif self._type == GameConst.FIGHT_TYPE_3004 then --秽土

		local reader = rebornboss_pb.MSG_REBORNBOSS_CHALLENGE_REQ()
		reader.playerid = g_player.id
		reader.boss_id = g_bossData.boss_id
		reader.server_id = g_player.serverid
		NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_CHALLENGE_REQ,reader)
		-- self.combat:showElements()	
	elseif self._type == GameConst.FIGHT_TYPE_10000 then --跨服试炼
		local reader = activity_pb.MSG_ACTIVITY_TRIALCHALLENGE_REQ()
		reader.groupid = self._args.trialact.groupid
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIALCHALLENGE_REQ, reader)
	elseif self._type == GameConst.FIGHT_TYPE_10001 then
		local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		reader.gmid = self._args.activeData.gmid
		reader.index = self._args.activeData.index
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)	
	elseif self._type == GameConst.FIGHT_TYPE_12000 then
		local reader = treasure_pb.MSG_TREASURE_CHALLENGE_REQ()
		reader.stage = self._args.stage
		reader.level = self._args.level
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_CHALLENGE_REQ, reader)
	elseif self._type == GameConst.FIGHT_TYPE_5002 then
		local reader = zone_pb.MSG_ZONE_ARENA_BATTLE_REQ()
	    reader.rank = ZoneCache.zoneLook.rank
	    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_BATTLE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_13002 then
		local reader = topcompetition_pb.MSG_TOPCOMPETITION_PRECHALLENGE_REQ()
	    reader.rank = self._args.changeRivaldata.currank
	    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_REQ, reader)
	elseif self._type == GameConst.FIGHT_TYPE_14001 then --远征
		local reader = expedition_pb.MSG_EXPEDITION_CHALLENGE_REQ()
		print('self._args.blockid', self._args.blockid)
		reader.blockid = self._args.blockid
		NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CHALLENGE_REQ, reader)
	elseif self._type == GameConst.FIGHT_TYPE_5004  or self.line_type == 32 then
		local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
		reader.lineuptype = self.line_type
		for i,v in ipairs(self.lineups) do
			local lineups = reader.lineups:add()
			lineups.lineuptype = self.line_type
			lineups.index = v.index
			lineups.formationid = v.formationid
			lineups.weaponid = v.weaponid
			lineups.heartenid = v.heartenid
			lineups.relieferid = v.relieferid
			local atknum = 0
			for _i,_v in ipairs(v.heroid) do
				if _v ~= 0 then
					atknum = atknum + 1
				end
				lineups.heroid:append(_v)
			end
			if atknum == 0 then
				self._changeFunc_done = nil
				self.fightIsBegin = nil
				return g_showTipsById(2846)
			end
			for _i,_v in ipairs(v.cards) do
				lineups.cards:append(_v)
			end
		end
		self.isNormalsaveLin = true
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
		if self._args.iskingwar then
			local reader = crosspvp_pb.MSG_CROSSPVP_FINAL_HIDE_REQ()
			reader.hide = self.kingwarLineHide
			printLog(reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_HIDE_REQ,reader)
		end
	elseif self._type == GameConst.FIGHT_TYPE_2004 then
		-- dump(self._args.levelData)
		local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
		reader.lineuptype = self.line_type
		reader.level = self._args.level
		for i,v in ipairs(self.lineups) do
			local lineups = reader.lineups:add()
			lineups.lineuptype = self.line_type
			lineups.index = v.index
			lineups.formationid = v.formationid
			lineups.weaponid = v.weaponid
			lineups.heartenid = v.heartenid
			lineups.relieferid = v.relieferid
			local atknum = 0
			for _i,_v in ipairs(v.heroid) do
				if _v ~= 0 then
					atknum = atknum + 1
				end
				lineups.heroid:append(_v)
			end
			if atknum == 0 then
				self._changeFunc_done = nil
				self.fightIsBegin = nil
				return g_showTipsById(2846)
			end
			for _i,_v in ipairs(v.cards) do
				lineups.cards:append(_v)
			end
		end
		printLog(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_5006 then
		local lineup = self:getLineupByIndex()
		local heronum = 0
		for i,v in ipairs(lineup.heroid) do
			if v~=0 then
				heronum = heronum + 1
			end
		end
		if lineup.relieferid ~= 0 then
			heronum = heronum + 1
		end
		if g_tab("TAB_GlobleValue",10479,"Value") > heronum then
			self._changeFunc_done = false
			self.fightIsBegin = false
			return g_showTipsById(14522)
		end
		

		local reader = aingrade_pb.MSG_AINGRADE_CHALLENGE_REQ()
		reader.difficulty = self._args.floorData.Difficulty
		reader.floor = self._args.floorData.Level
		printLog(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_AINGRADE_CHALLENGE_REQ,reader)
	elseif self._type == GameConst.FIGHT_TYPE_19000 then
		local reader = stone_pb.MSG_STONE_OCEAN_CHALLENGE_REQ()
		reader.mould = ThreeWaysCache.battleData.Module
		if ThreeWaysCache.battleData.Level then
			reader.level = ThreeWaysCache.battleData.Level
			reader.road = ThreeWaysCache.battleData.Road
		end	
		if ThreeWaysCache.battleData.MaxCount then
			reader.is_boss = 1
			for i,v in ipairs(ThreeWaysCache.selectSkill) do
				local skills = reader.skills:add()
				skills.attType = v[3]
				skills.skillId = v[2]
			end
		else
			reader.is_boss = 0
		end	
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_REQ,reader)
	end
	-- g_seekWidgetByName(self.nodes.Panel_artifact_my,"LoadingBar_artifact"):show()
	-- g_seekWidgetByName(self.nodes.Panel_artifact_my,"Image_9"):show()
	if g_manager:find("UIGuildTask") and g_tab("TAB_Guide",g_learn_id,"Operate") == 3 then
		g_checkLearnTaskEnd(true)
	end
	if g_manager:find("UIWeakGuide") and g_tab("TAB_GuideTask",g_main_task_id,"Operate") == 3 then
		g_checkWeakGuideOver(true)
	else
		g_closeWeekGuide()	
	end
end



function UILine:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		-- if self._type ~= 0 then
		-- 	self:initTempLineups()
		-- end
		if self._type == 0 then
			self:initLineupData()
			self:drawFormationPoint()
		end
		if self.isSynLineups and self._type == GameConst.FIGHT_TYPE_5004 then
			self.isSynLineups = nil
			self:initTempLineups()
			self:initLineupData()
			self:drawHeros()
			self:drawLineup()
		end
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_RESP and reader.returncode == 0 then
		if self._type == GameConst.FIGHT_TYPE_5005 then
			g_showTipsById(4487)
		end
	elseif msgId == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_1001 then
		if reader.returncode == 0 then
			-- if g_manager:find("UIGuildTask") then
			-- 	g_manager:find("UIGuildTask"):close()
			-- end
			if g_manager:find("UIHookFunction") then
				g_manager:find("UIHookFunction"):DrawExtraReward()
				g_manager:find("UIHookFunction"):artifactHide()
			end
			self.req_level = reader.req_level
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_HUNTERTRIAL_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_2003 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.combat:showElements()
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_TOWER_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_2000 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			if UITowerRun.isMonsterRun(reader.data) and not self._args.syslink then
				local args = {
					fight_type = self._type,
					battleData = self.battleData,
					award = self.award,
					fight_des = "",
					leftName = g_player.name,
					rightName = self.rightName,
					appearanceData = self.appearanceData,
					fightdata = self._args.fightdata,
					position = self.planewar_position,
					planewar_g_type = self._args.g_type
				}
				g_openDlgWithName('UITowerRun', nil, args)
				self:fightEnd()
			else
				self:initFighterNameAndCache()
				self:initFightData()
			end
		end
	elseif msgId == msg_pb.MSGID_AINGRADE_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_5006 then	
		if reader.returncode == 0 then
			self.award = reader.award
			self.otherData = self.otherData or {}
			self.otherData.award = reader.award
			self.otherData.createtime = g_server_time
			self.otherData.thefirst = self._args.thefirst
			self.otherData.datalist = {}
			for i,v in ipairs(reader.data) do
				table.insert(self.otherData.datalist, self:getBattleData({data = v}))
			end
			self.otherData.dataIndex = 1
			self.fightbeginState 	= 0
			self.rolereadyState  	= 0
			self.roundIndex 		= 1
			self.fireindex 			= 1
			self.actionindex        = 1
			self.nowFireData		= nil
			self.lastRoundIndex 	= 1
			self.lastFireindex 		= 1
			self.battleData = self.otherData.datalist[self.otherData.dataIndex]
			self._args.datalist = self.otherData.datalist
			self._args.dataIndex = self.otherData.dataIndex  
			-- self.otherData.returncode = self.otherData.datalist[#self.otherData.datalist].returncode
			self:initFighterNameAndCache()
			self:initFightData()
			if self.combat and self.combat.setBattleIndex then
				self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
			end
		end
	elseif table.indexOf(self.raceFightGround,self._type) and msgId == msg_pb.MSGID_RACETOWER_CHALLENGE_RESP then	
		if reader.returncode == 0 then
			if g_changeRaceType and g_changeRaceType ~= self._type then
				g_changeRaceType = nil
			else	
				self.award = reader.award
				self.battleData = self:getBattleData(reader)
				-- self.otherData = g_raceTower[self._args.race]
				self.battleData.otherdata = table.clone(g_raceTower[self._args.race])
				local reader = racetower_pb.MSG_RACETOWER_INFO_REQ()
				reader.race_type = g_raceTower[self._args.race].Type
				NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_INFO_REQ,reader)
				if UITowerRun.isMonsterRun(self.battleData) and g_tab("TAB_GlobleValue",10431,"Value") <= g_raceTower[self._args.race].Level then
					local args = {
						fight_type = self._type,
						battleData = self.battleData,
						award = self.award,
						fight_des = "",
						leftName = g_player.name,
						rightName = self.rightName,
						layer = g_raceTower[self._args.race].id,
						raceTower = table.clone(g_raceTower[self._args.race])
					}
					g_openDlgWithName('UITowerRun', nil, args)
					self:fightEnd()
				else
					self:initFighterNameAndCache()
					self:initFightData()
				end
			end	
		else
			self._changeFunc_done = nil
			self.fightIsBegin = nil
		end
	elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_2001 then
		if reader.returncode == 0 then
			
			self.award = {}
			for i,v in ipairs(reader.firstaward) do
				local data = {}
				data.configid = v.configid
				data.count =  v.count
				data.isFirst = 1
				table.insert( self.award,data )
			end
			for i,v in ipairs(reader.award) do
				local data = {}
				data.configid = v.configid
				data.count =  v.count
				data.isFirst = 0
				table.insert( self.award,data )
			end
			
			-- dump(self.award)
			TowerPurgatoryCache.count = reader.count
			TowerPurgatoryCache.buycount = reader.buycount
			self.startype = {}
            for i,v in ipairs(reader.startype) do
                table.insert( self.startype, v )
            end
			g_towerstartype = self.startype
			-- dump(self.startype)
			self.battleData = self:getBattleData(reader)
			if self.battleData.returncode == 1 and self._args.layer == TowerPurgatoryCache.curlayer then
				TowerPurgatoryCache.curlayer = TowerPurgatoryCache.curlayer + 1
			end
			if UITowerRun.isMonsterRun(reader.data) then
				local args = {
					fight_type = self._type,
					battleData = self.battleData,
					award = self.award,
					fight_des = "",
					leftName = g_player.name,
					rightName = self.rightName,
					startype = self.startype,
					layer = self._args.layer
				}
				g_openDlgWithName('UITowerRun', nil, args)
				self:fightEnd()
			else
				self:initFighterNameAndCache()
				self:initFightData()
			end
		end	
	elseif msgId == msg_pb.MSGID_PLAYER_PLANUPDATE_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(g_player.planlist) do
				if v.tid == reader.plan.tid then
					v.tid = reader.plan.tid
					v.val = reader.plan.val
					v.rewardindex = reader.plan.rewardindex
				end
			end
		end
	elseif msgId == msg_pb.MSGID_INSTANCE_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_3000 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_CHAOS_BATTLE_RESP and self._type == GameConst.FIGHT_TYPE_6001 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_4003 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.facbosshurt = reader.damage
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.facbosshurt = self.facbosshurt
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_REBORNBOSS_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_3004 then
		if reader.returncode == 0 then

			
			self.award = reader.award
			self.challenge_award = reader.challenge_award
			self.facbosshurt = reader.hurtsum
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.facbosshurt = self.facbosshurt
			self.otherData.bossid = g_bossData.boss_id
			self.otherData.challenge_award = self.challenge_award
			self.battleData.otherdata = self.otherData 
			self:initFighterNameAndCache()
			self:initFightData()
		elseif 	reader.returncode == 1344 then
			-- NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
			-- self:close()
			self:delayFunc(function (  )
				NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
				self:close()
			end)
		end	
	elseif msgId == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_19000 then
		if reader.returncode == 0 then
			self.award = reader.award
			self.star_award = reader.star_award
			self.boss_star = reader.boss_star
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.boss_star = self.boss_star
			self.otherData.star_award = self.star_award
			self.battleData.otherdata = self.otherData 
			self:initFighterNameAndCache()
			self:initFightData()
			self.combat:showElements()
			if ThreeWaysCache.battleData.MaxCount then
				local reader1 = stone_pb.MSG_STONE_OCEAN_NEXT_MOULD_REQ()
				reader1.road = 2
				reader1.mould = ThreeWaysCache.battleData.Module
				reader1.level = 4
				NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_NEXT_MOULD_REQ,reader1)
			end
		end		
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_RESP and self._type == GameConst.FIGHT_TYPE_4000 then --挑战帮会副本
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.guildleveleid = self.guild.leveleid
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_TEMPLE_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_3003 then --星河神殿
		if reader.returncode == 0 then
			self.award = {}
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_TRIALCHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_10000 then --跨服试炼
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self._args.trialact.score = reader.score
			self._args.trialact.lastscore = reader.lastscore
			self._args.trialact.hurt = reader.hurt
			self._args.trialact.award = reader.award
			self._args.trialact.battledata = self.battleData
			self._args.trialact.aviewbase = self._args.aviewbase
			self.otherData.trialact = self._args.trialact
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_INFINITETRIAL_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_3001 then --无尽试炼连续请求战斗 ||  重新战斗
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self.trial.returncode = self.battleData.returncode
			print('-=-=-=-=CHALLENGE_RESP-=-=-=--reader.chapterid:', reader.chapterid)
			if reader.chapterid == 0 then
				FightCache.removeBattleData(GameConst.FIGHT_TYPE_3001)
				self:closeUI()
				g_showTipsById(2214)
				g_openDlgWithName("UIAdventureTrial")
				return
			end
			if self.trial.returncode == 1 then
				self.trial.curchapterid = reader.chapterid - 1 --挑战胜利关卡+1
			end
			print('-=-=-=-=CHALLENGE_RESP-=-=-=--self.trial.curchapterid:', self.trial.curchapterid)
			-- print('')
			-- print('-=-=-challenge=-=-=-=-=returncode-=-=-reader.chapterid-=-=-=-=-', reader.chapterid, 'self.trial.curchapterid:', self.trial.curchapterid, 'self.trial.ctype:', self.trial.ctype)
			-- print('')
			self.otherData = self.otherData or {}
			self.otherData.curchapterid = self.trial.curchapterid
			self.rightName = LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid).s_Name
			self:initFighterNameAndCache()
			self:countAdventureReward()
			self.fightbeginState 	= 0
			self.rolereadyState  	= 0
			self.roundIndex 		= 1
			self.fireindex 			= 1
			self.actionindex        = 1
			self.nowFireData		= nil
			self.lastRoundIndex 	= 1
			self.lastFireindex 		= 1
			self:getFightCachelAliveHero()
			if self.trial.ishigherpk then
				self.HeroDrawEnd = true
				self.defenseHeroDrawEnd = false
				self.allHeroDrawEnd = nil
				self:drawDefenseLineup()
			else
				self:initFightData()
			end
			self:updateFormationActive()
			self.foeline_Text_foename:setString(LocalData.getEndlessLevelData(self.trial.ctype, self.trial.curchapterid).s_Name)
			self.Button_fight_close:show()
			if g_manager:find('UIBuff') then
				g_manager:find('UIBuff'):changeBattle(self.battleData, self.nodes.Text_myname:getString(), self.nodes.Text_foename:getString(), 1, 1, 1)
			end
		else
			self:fightEnd()
		end
	elseif msgId == msg_pb.MSGID_PLAYER_GETREWARD_RESP and reader.returncode == 0 and self._type == GameConst.FIGHT_TYPE_3001 then --无尽试炼领奖
		for i,v in ipairs(g_player.planlist) do
			if reader.tid == v.tid then
				v.rewardindex = reader.rewardindex
				break
			end
		end
		g_openDlgWithName("UIReward",nil,reader.award)
		self:countAdventureReward()
	elseif msgId == msg_pb.MSGID_CONQUER_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_3002 then --位面
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_DIMENSIONAL_ACK_RESP and self._type == GameConst.FIGHT_TYPE_6002 then --次元逆袭
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.bossrank = reader.rank
			self.otherData.bosscurhurt = reader.curhurt
			self.otherData.bosssumhurt = reader.sumhurt
			self.bossrank = reader.rank
			self.bosscurhurt = reader.curhurt
			self.bosssumhurt = reader.sumhurt
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_8000 then --觉醒试炼
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_18000 then --觉醒试炼
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end

	elseif msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP and self._type == GameConst.FIGHT_TYPE_10001 then --神器活动
		if reader.returncode == 0 then
			self.award = reader.award
			self.battleData = self:getBattleData(reader)
			self:initFighterNameAndCache()
			self:initFightData()
		end	
	elseif msgId == msg_pb.MSGID_TREASURE_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_12000 then --岐山之战
		if reader.returncode == 0 then
			self.otherData = self.otherData or {}
			self.otherData.stage = reader.stage
			self.otherData.level = reader.level
			self.otherData.award = reader.award
			self.otherData.createtime = g_server_time
			self.otherData.startype = reader.startype
			self.otherData.thefirst = self._args.thefirst
			self.otherData.datalist = {}
			for i,v in ipairs(reader.datalist) do
				table.insert(self.otherData.datalist, self:getBattleData({data = v}))
			end
			self.otherData.dataIndex = 1
			self.battleData = self.otherData.datalist[self.otherData.dataIndex]
			self._args.datalist = self.otherData.datalist
			self._args.dataIndex = self.otherData.dataIndex
			self:initFighterNameAndCache()
			self:initFightData()
		end	
	elseif msgId == msg_pb.MSGID_DUELKING_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_17000 then  --决斗王国
		if reader.returncode == 0 then
			self.Panel_change:hide()
			self.award = reader.award
			self.score = reader.score
			self.result = reader.result
			self.death  = reader.death
			self.round = reader.round
			self.complete = reader.complete
			self.otherData = self.otherData or {}
			self.otherData.datalist = {}
			self.otherData.battleids = {}
			self.fightbeginState 	= 0
			self.rolereadyState  	= 0
			self.roundIndex 		= 1
			self.fireindex 			= 1
			self.actionindex        = 1
			self.nowFireData		= nil
			self.lastRoundIndex 	= 1
			self.lastFireindex 		= 1
			for i,v in ipairs(reader.data) do
				table.insert(self.otherData.datalist,self:getBattleData({data = v}))
			end
			for i,v in ipairs(reader.battleids) do
				if self.otherData.battleids[i] then
					self.otherData.battleids[i].battleid = v 
				else
					self.otherData.battleids[i] = {}
					self.otherData.battleids[i].battleid = v
				end
	        end
			-- dump(self.otherData.dataIndex)

			-- printLog(reader.battleids)
			-- dump(#reader.battleids)
			self.otherData.dataIndex = 1
			self.battleData = self.otherData.datalist[self.otherData.dataIndex]
			self._args.datalist = self.otherData.datalist
			self._args.dataIndex = self.otherData.dataIndex
			self._args.battleids = self.otherData.battleids
			-- self:initFighterNameAndCache()
			-- self:initFightData()

			self:initFighterNameAndCache()
			self:getFightCachelAliveHero()
			self:drawLineup()
			self:drawDefenseLineup()
			self:initFightData()
			self:updateFormationActive()
			if self.combat and self.combat.setBattleIndex then
				self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
			end
		end
	elseif msgId == msg_pb.MSGID_COMPETITION_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_10002 then --全民竞技场
		if reader.returncode == 0 then
			if self._args.fightin then
				self.Panel_change:hide()
				self.fightbeginState 	= 0
				self.rolereadyState  	= 0
				self.roundIndex 		= 1
				self.fireindex 			= 1
				self.actionindex        = 1
				self.nowFireData		= nil
				self.lastRoundIndex 	= 1
				self.lastFireindex 		= 1
				self.otherData = self.otherData or {}
				self.otherData.datalist = {}
				for i,v in ipairs(reader.data) do
					table.insert(self.otherData.datalist, v)
				end
			  	for i,v in ipairs(reader.battleids) do
		            table.insert(self.otherData.datalist, v)
		        end
				self.otherData.dataIndex = 1
				self.otherData.award = reader.award
				self.battleData = self:getBattleData({data = self.otherData.datalist[self.otherData.dataIndex]})
				self._args.datalist = self.otherData.datalist
				self._args.dataIndex = self.otherData.dataIndex
				-- self.isHaveFightCache = true
				self:initFighterNameAndCache()
				self:getFightCachelAliveHero()
				self:drawLineup()
				self:drawDefenseLineup()
				self:initFightData()
				self:updateFormationActive()
				if self.combat and self.combat.setBattleIndex then
					self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
				end
			end	
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_5004 then

	elseif msgId == msg_pb.MSGID_DUELKING_SAVELINE_RESP and self._type == GameConst.FIGHT_TYPE_17000 then
		DuelkingCache.chagelineup(reader)
		self:drawMessage()
	elseif msgId == msg_pb.MSGID_ZONE_ARENA_BATTLE_RESP and self._type == GameConst.FIGHT_TYPE_5002 then --武道选拔
		if reader.returncode == 0 then
			self.award = reader.award
			self._args.uifrom = nil
			self._args.award = self.award
			self.battleData = self:getBattleData(reader)
			self._args.fightdata = ZoneCache.zoneLook.argsfightdata
			self.battleData.fightdata = ZoneCache.zoneLook.argsfightdata
			self:initFighterNameAndCache()
			self:initFightData()
		end	
	elseif msgId == msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_13002 then --武道选拔
		if reader.returncode == 0 then
			self.award = reader.award
			self._args.uifrom = nil
			self._args.award = self.award
			self.battleData = self:getBattleData(reader)
			self._args.fightdata = ZoneCache.zoneLook.argsfightdata
			self.battleData.fightdata = ZoneCache.zoneLook.argsfightdata
			self:initFighterNameAndCache()
			self:initFightData()
		end	
	elseif msgId == msg_pb.MSGID_EXPEDITION_CHALLENGE_RESP and self._type == GameConst.FIGHT_TYPE_14001 then --远征
		if reader.returncode == 0 then
			self.battleData = self:getBattleData(reader)
			if self._args.selecting then
				self:openFightEndUI()
				self:closeUI()
			else
				self:initFighterNameAndCache()
				self:initFightData()
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_APPEARANCE_UPDATE_RESP then --称号更新
		if reader.returncode == 0 then
			self.appearanceData = reader.data
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_HIREHEROLIST_RESP then
		if reader.returncode == 0 then
			PlanewarCache.updateHeroData( reader )
		end
	elseif msgId == msg_pb.MSGID_DUELDISK_LIST_RESP and reader.returncode == 0 then

	elseif msgId == msg_pb.MSGID_DUELKING_LOOK_HERO_INFO_RESP and reader.returncode == 0 then
		local data = table.clone(self.touchTarget.data)
		data.star = reader.star
		data.lv = reader.herolv
		data.fight = reader.power
		data.attribute = {}
		for k,m in ipairs(reader.attribute) do
			local tempData = {}
			tempData.id    = m.id
			tempData.value = m.value
			table.insert(data.attribute,tempData)
		end
		local heroData
		for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
            if self.touchTarget.data.configid == v.HeroId and v.Star == self.touchTarget.data.star then
                heroData = v
                break
            end
        end
		g_openDlgWithName("UIHeroMessage",DlgManager._border,{heroData = heroData,isreal = true,realpower = data.fight})
		-- g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = reader})
	elseif msgId == msg_pb.MSGID_COMPETITION_HERO_RESP and reader.returncode == 0 then
		g_openDlgWithName("UIAllHeroMessage",DlgManager._border)
	elseif msgId == msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_RESP and reader.returncode == 0 then --取消挑战
		self.fightIsEnd = true
		self.award = reader.award
		self:openFightEndUI()
		
		self:delayFunc(function()
			FightCache.removeBattleData(self.battleData.fighttype)
			self:closeUI()
		end,0.5)
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_EXTEND_RESP and reader.returncode == 0 then
		if self._type == GameConst.FIGHT_TYPE_5004 or self._type == GameConst.FIGHT_TYPE_2004 then
			if self.isNormalsaveLin then
				g_showTipsById(1102)
				self.isNormalsaveLin = false
			elseif self.nodes.Button_update.isSyn then
				g_showTipsById(4704)
				self.nodes.Button_update.isSyn = false
			elseif self.nodes.Button_update_2.isSyn then
				g_showTipsById(4703)
				self.nodes.Button_update_2.isSyn = false
			end
			self._changeFunc_done = nil
			self.fightIsBegin = nil
		end
	elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
		if g_fighttype_10002_report == 2 then
			g_fighttype_10002_report = nil
			if reader.returncode == 0 then
				self.battleData = UILine:getBattleData(reader)
				self._args.datalist[self._args.dataIndex + 1] = self.battleData
				self.lastRoundIndex = 1
				self.roundIndex = 1
				self.fireindex = 1
				self.actionindex = 1
				self._args.dataIndex = self._args.dataIndex + 1
				self.nowFireData = nil
				self.leftName = self.battleData.atk.name
				--UILine:getBattleData({data = self.battleData})
				self:resetAllFightElement()
				self:initFighterNameAndCache()
				self:getFightCachelAliveHero()
				self:drawLineup()
				self:drawDefenseLineup()
				self:updateFormationActive()
				if self.combat and self.combat.setBattleIndex then
					self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
				end
			else
				FightCache.removeBattleData(self.battleData.fighttype)
				self:openFightEndUI()
				self:closeUI()
			end
		elseif self._type == GameConst.FIGHT_TYPE_5004 and  g_fighttype_5004_report then
			self.battleData = UILine:getBattleData(reader)
				self._args.datalist[self._args.dataIndex + 1] = self.battleData
				self.lastRoundIndex = 1
				self.roundIndex = 1
				self.fireindex = 1
				self.actionindex = 1
				self._args.dataIndex = self._args.dataIndex + 1
				self.nowFireData = nil
				self.leftName = self.battleData.atk.name
				--UILine:getBattleData({data = self.battleData})
				self:resetAllFightElement()
				self:initFighterNameAndCache()
				self:getFightCachelAliveHero()
				self:drawLineup()
				self:drawDefenseLineup()
				self:updateFormationActive()
				if self.combat and self.combat.setBattleIndex then
					self.combat:setBattleIndex(self._args.dataIndex, self._args.datalist)
				end


		end
	end
end

--格式化战斗数据 --剥离
function UILine:getBattleData(reader) 
	local battleData = {}
	battleData.sceneid 	= reader.data.sceneid 	
	battleData.maxround 	= reader.data.maxround 
	battleData.goundid 	= reader.data.goundid 	
	battleData.fighttype = g_tab("TAB_FightGround", reader.data.goundid, 'FightType')
	battleData.round 		= {}
	battleData.atk 		= {}--reader.atk 		
	battleData.def 		= {}--reader.def 		
	battleData.notes 		= {}
	battleData.returncode  = reader.data.returncode
	battleData.atk.id      = reader.data.atk.id
	battleData.atk.etype      = reader.data.atk.etype
	battleData.atk.name      = reader.data.atk.name
	battleData.atk.formationid      = reader.data.atk.formationid
	battleData.atk.warrior = {}

	local needprint = false
	if device.platform == "windows" then
		needprint = true
	end

	for k,m in ipairs(reader.data.atk.warrior) do
		local warrior = {}
		warrior.id = m.id
		warrior.wtype = m.wtype
		warrior.configid = m.configid
		warrior.position = m.position
		warrior.level = m.level
		warrior.curr_hp = m.curr_hp
		warrior.max_hp = m.max_hp
		warrior.cooldown = m.cooldown
		warrior.star = m.star
		warrior.reinforcement = m.reinforcement
		warrior.battlepower = m.battlepower
		warrior.skinid = m.skinid
		warrior.aidstarid = m.aidstarid
		warrior.stand_id = m.stand_id
		warrior.skill = {}
		warrior.buffer = {}
		warrior.assist_hearten = {}
		for j,n in ipairs(m.skill) do
			table.insert(warrior.skill,n)
		end

		for j,n in ipairs(m.buffer) do
			local buffer = {}
			buffer.configid = n.configid
			buffer.layers = n.layers
			buffer.id = n.id
			table.insert(warrior.buffer,buffer)
		end
		local heartenStr = ""
		if m.assist_hearten then
			for i,v in ipairs(m.assist_hearten) do
				heartenStr = heartenStr .. v .."-"
				table.insert(warrior.assist_hearten,v)
			end
		end
		if needprint then
			print('[atk]', 'id:'..m.id, 'wtype:'..m.wtype, 'configid:'..m.configid, 'skinid:'..m.skinid, 'm.aidstarid', m.aidstarid,'stand_id:',m.stand_id, 'star:'..m.star, 'position:'..m.position, 'reinforcement:'..m.reinforcement, 'curr_hp:'..m.curr_hp, 'max_hp:'..m.max_hp, 'heartenStr:'..heartenStr)
		end
		table.insert(battleData.atk.warrior,warrior)
	end


	battleData.def.id      = reader.data.def.id
	battleData.def.etype      = reader.data.def.etype
	battleData.def.name      = reader.data.def.name
	battleData.def.formationid      = reader.data.def.formationid
	battleData.def.warrior = {}


	for k,m in ipairs(reader.data.def.warrior) do
		local warrior = {}
		warrior.id = m.id
		warrior.wtype = m.wtype
		warrior.configid = m.configid
		warrior.position = m.position
		warrior.level = m.level
		warrior.curr_hp = m.curr_hp
		warrior.max_hp = m.max_hp
		warrior.cooldown = m.cooldown
		warrior.star = m.star
		warrior.reinforcement = m.reinforcement
		warrior.battlepower = m.battlepower
		warrior.skinid = m.skinid
		warrior.aidstarid = m.aidstarid
		warrior.stand_id  = m.stand_id
		warrior.skill = {}
		warrior.buffer = {}
		warrior.assist_hearten = {}
		for j,n in ipairs(m.skill) do
			table.insert(warrior.skill,n)
		end

		for j,n in ipairs(m.buffer) do
			local buffer = {}
			buffer.configid = n.configid
			buffer.layers = n.layers
			buffer.id = n.id
			table.insert(warrior.buffer,buffer)
		end
		local heartenStr = ""
		if m.assist_hearten then
			for i,v in ipairs(m.assist_hearten) do
				heartenStr = heartenStr .. v .."-"
				table.insert(warrior.assist_hearten,v)
			end
		end
		if needprint then
			print('[def]', 'id:'..m.id, 'wtype:'..m.wtype, 'configid:'..m.configid, 'skinid:'..m.skinid, 'm.aidstarid:'..m.aidstarid,'stand_id:',m.stand_id, 'star:'..m.star, 'position:'..m.position, 'reinforcement:'..m.reinforcement, 'curr_hp:'..m.curr_hp, 'max_hp:'..m.max_hp,'heartenStr:'..heartenStr)
		end
		table.insert(battleData.def.warrior,warrior)
	end


	for i,v in ipairs(reader.data.round) do
		local round = {}
		round.round = v.round
		round.warrior ={}
		round.action = {}
		for k,m in ipairs(v.warrior) do
			local warrior = {}
			warrior.id = m.id
			warrior.wtype = m.wtype
			warrior.configid = m.configid
			warrior.position = m.position
			warrior.level = m.level
			warrior.curr_hp = m.curr_hp
			warrior.max_hp = m.max_hp
			warrior.cooldown = m.cooldown
			warrior.star = m.star
			warrior.battlepower = m.battlepower
			warrior.reinforcement = m.reinforcement
			warrior.skinid = m.skinid
			warrior.aidstarid = m.aidstarid
			warrior.stand_id = m.stand_id
			warrior.skill = {}
			warrior.buffer = {}
			warrior.assist_hearten = {}
			for j,n in ipairs(m.skill) do
				table.insert(warrior.skill,n)
			end
			for j,n in ipairs(m.buffer) do
				local buffer = {}
				buffer.configid = n.configid
				buffer.layers = n.layers
				buffer.id = n.id
				table.insert(warrior.buffer,buffer)
			end
			local bstr = ''
			if #m.buffer > 0 then
				for o,p in ipairs(m.buffer) do
					bstr = bstr..p.configid..'`'
				end
			end	
			local heartenStr = ""
			if m.assist_hearten then
				for i,v in ipairs(m.assist_hearten) do
					heartenStr = heartenStr .. v .."-"
					table.insert(warrior.assist_hearten,v)
				end
			end
			if needprint then
				print('[warrior]', 'id:'..m.id, 'round:'..v.round, 'wtype:'..m.wtype, 'position:'..m.position, 'curr_hp:'..m.curr_hp, '#buff:'..#m.buffer..' '..bstr," heartenStr:"..heartenStr)
			end
			table.insert(round.warrior,warrior)
		end
		for k,m in ipairs(v.action) do
			local action = {}
			action.atype 		= m.atype 		
			action.configid 	= m.configid 	
			action.fireindex	= m.fireindex	
			action.skillid		= m.skillid		
			action.byeffectid	= m.byeffectid	
			action.costerid 	= m.costerid 	
			action.position 	= m.position 	
			action.target 		= {}
			local bstr = ''
			for j,n in ipairs(m.target) do
				local target = {}
				target.id = n.id
				target.position = n.position
				target.off_hp = n.off_hp
				target.max_hp = n.max_hp
				target.curr_hp = n.curr_hp or 0
				target.flag = {}
				target.buffer = {}
				for o,p in ipairs(n.flag) do
					local flag = {}
					flag.flag = p.flag
					flag.value = p.value
					table.insert(target.flag,flag)
				end
				for o,p in ipairs(n.buffer) do
					local buffer = {}
					buffer.configid = p.configid
					buffer.layers = p.layers
					buffer.id = p.id
					table.insert(target.buffer,buffer)
				end
				table.insert(action.target,target)
				if needprint then
					if #n.buffer > 0 then
						bstr = bstr..' [T]'..n.position..' off_hp:'..n.off_hp..' cur_hp:'..n.curr_hp..'#'
					else
						bstr = bstr..' [T]'..n.position..' off_hp:'..n.off_hp..' cur_hp:'..n.curr_hp..''
					end
					if #n.buffer > 0 then
						for o,p in ipairs(n.buffer) do
							if o == #n.buffer then
								bstr = bstr..p.configid
							else
								-- bstr = bstr..p.configid..'|'
								bstr = bstr..p.configid..'`'
							end
						end
					end	
				end
			end	
			if needprint then
				print('[action]', 'id:'..m.costerid, 'round:'..v.round, 'configid:'..m.configid, 'fireindex:'..m.fireindex, 'atype:'..m.atype, 'P[A]:'..m.position, 'by:'..m.byeffectid, bstr)
			end
			table.insert(round.action,action)
		end
		table.insert(battleData.round,round)
	end
	for i,v in ipairs(reader.data.notes) do
		local notes = {}
		notes.id		= v.id		
		notes.configid	= v.configid	
		notes.hurt		= v.hurt		
		notes.cure		= v.cure		
		notes.star		= v.star		
		notes.advancelv	= v.advancelv
		notes.position	= v.position	
		notes.lv		= v.lv	
		notes.wtype		= v.wtype	
		notes.skinid	= v.skinid	
		notes.atk		= v.atk	
		table.insert(battleData.notes,notes)
	end
	print('战斗场景goundid:', battleData.goundid)
	print('战斗场景sceneid:', battleData.sceneid)
	print('reader.data.atk.name:', reader.data.atk.name)
	print('reader.data.def.name:', reader.data.def.name)
	return battleData
end

return UILine