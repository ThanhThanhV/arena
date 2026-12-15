local UIMainHome = class("UIMainHome",UIBase)

function UIMainHome:onInit()

	self.csbPath = "res/ccs/UIMainHome.csb"
	self:createNode()
	display.loadSpriteFrames(g_getdecode("res/plist/UIMainHome.plist"),g_getdecode("res/plist/UIMainHome.png"))
	self.needhide = {
		"UIExpedition",
		"UIChampion",
		'UIAllHeroFight',
		"UIThreeWays"
	}
	self.needshow = {
		"UILine",
		"UIFight",
		"UIActivityFund"
	}

	self.btnFuncs = {}

	self:updateDraw()
	if GAME_NAME == "xiyou" then
		self:addReddot(self.__cname, self.nodes.Button_btn_func7, -17, -8, HeroCache.reddotMainLineup, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func8, -17, -8, ItemCache.reddotBagMain, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func10, -17, -8, AdventureCache.reddotMainHome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func11, -17, -8, GuildCache.reddotMainHome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func12, -17, -8, ArtifactCache.reddotArtMainhome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func6, -17, -8, PlayerCache.reddotMainCity, 1)
	else
		self:addReddot(self.__cname, self.nodes.Button_btn_func7, -20, -23, HeroCache.reddotMainLineup, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func8, -20, -23, ItemCache.reddotBagMain, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func10, -20, -23, AdventureCache.reddotMainHome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func11, -20, -23, GuildCache.reddotMainHome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func12, -20, -23, ArtifactCache.reddotArtMainhome, 1)
		self:addReddot(self.__cname, self.nodes.Button_btn_func6, -20, -23, PlayerCache.reddotMainCity, 1)
	end
	-- self:addReddot(self.__cname, self.nodes.Image_1, -15, -18, PlayerCache.reddotMainHook, 1)

	for i=6,12 do
		if i == 9 then
		else
			local Panel_btn_effect = g_seekWidgetByName(self.nodes["Button_btn_func"..i],"Panel_btn_effect")
			local effect = GameEffect.createEffect(self,4,40,nil,nil,false)
			effect:addTo(Panel_btn_effect)
			effect:setPosition(Panel_btn_effect:getContentSize().width/2,0)
			effect:setAnimation(0,"animation",true)
			effect.effect:setVisible(false)
			self.nodes["Button_btn_func"..i].btnEffect = effect

			if i == 6 then
				effect.effect:setVisible(true)
			end
		end
	end
	self:showReddot()
	self.Panel_fight_effect = g_seekWidgetByName(self._root,"Panel_fight_effect")
	-- if g_player.hanguprestime >= g_tab("TAB_Vip",114,"u_Configure")[1]
	self.g_weekGuild = false
	self.time = 0
	self:delayFunc(function ( ... )
		if not g_manager:find("UIGuildTask") and not g_manager:find("UIGuide") then
			local weekGuild = g_tab("TAB_GuideWeak",1)
			if g_player.lv >=weekGuild.OpenLv and g_player.lv <= weekGuild.CloseLv then
				if g_manager:find('UIMainHome') then
					if g_manager:find("UICity") and g_manager:find("UICity").guideEffect then
					else
						g_manager:find('UIMainHome'):addGuildWeek()
					end
                	
                end
            end
		end
	end,1)

	-- if g_is_ios_check then
	-- 	self.nodes.Button_btn_func7:setPositionX(self.nodes.Button_btn_func7:getPositionX() + self.nodes.Button_btn_func7:getContentSize().width/2)
	-- 	self.nodes.Button_btn_func8:setPositionX(self.nodes.Button_btn_func10:getPositionX()+ self.nodes.Button_btn_func7:getContentSize().width/2)
	-- 	self.nodes.Button_btn_func10:setPositionX(self.nodes.Button_btn_func12:getPositionX())

	-- 	self.nodes.Button_btn_func12:hide()
	-- 	self.nodes.Button_btn_func11:hide()
	-- 	self.nodes.Image_2_3:hide()
	-- 	self.nodes.Image_2_4:hide()
	-- 	self.nodes.Image_2_2:setPositionX(self.nodes.Button_btn_func10:getPositionX())
	-- 	self.nodes.Image_2_0:setPositionX(self.nodes.Button_btn_func7:getPositionX())
	-- 	self.nodes.Image_2_1:setPositionX(self.nodes.Button_btn_func8:getPositionX())
	-- end
end


function UIMainHome:addGuildWeek()
	self.panel = BubbleWeak:create()
	self.panel:addTo(self.Panel_fight_effect)
	self.panel:setZOrder(100)
	local width = self.panel:getContentSize().width
	local height = self.panel:getContentSize().height
	self.panel:setPosition(100,50)


	self.guideEffect = GameEffect.createEffect(self,4,61,nil,nil,false)
	self.guideEffect:setAnimation(0,"animation",true)
	self.guideEffect:addTo(self.Panel_fight_effect)
	self.guideEffect:setPosition(self.Panel_fight_effect:getContentSize().width/2,self.Panel_fight_effect:getContentSize().height/2)
		
	self.g_weekGuild = true

	self.time = os.time() + 10
end

function UIMainHome:removeGuildWeek( )
	if self.panel then
		self.panel:removeFromParent()
		self.panel = nil
	end
	if self.guideEffect then
		self.guideEffect:removeFromParent()
		self.guideEffect = nil
	end
	print("===========yyyyyyyy")
	self.g_weekGuild = false
end


function UIMainHome:update( ... )
	if  self.g_weekGuild and os.time() -self.time>=0  then
		self:removeGuildWeek()
	end

	local needshow
	for i,v in ipairs(self.needshow) do
		if g_manager:find(v) or g_manager:findMoreAny(v) then
			needshow = true
			break
		end
	end
	self:show()
	for i,v in ipairs(self.needhide) do
		if g_manager:find(v) and not needshow then
			self:hide()
		end
	end
end

function UIMainHome:updateMainHomeShowOpenLv()
	for i,v in ipairs(self.btnFuncs) do
		if v.data.OpenType == 1 then
			if g_player.lv >= v.data.u_OpenParms[1] then
				v.Text_openlv:hide()
				v:setTouchEnabled(true)
				v.R_OFF = nil
			else
				v.Text_openlv:show()
				v:setTouchEnabled(false)
				v.R_OFF = true
			end
		end
	end
end
function UIMainHome:onEnter( ... )
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETGUIDE_REQ)
	-- g_checkNeedGuildTask()
	-- 
	-- local reader = player_pb.MSGID_PLAYER_GUIDID_REQ()
	-- reader.guild2 = 0
	-- if g_learn_id  then
	-- 	reader.guild1 = g_learn_id
	-- else
	-- 	reader.guild1 = 1001
	-- end
	-- if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
	-- 	g_manager:find("UIMainHomeChat"):hide()
	-- else
	-- 	g_manager:find("UIMainHomeChat"):show()
	-- end
end
function UIMainHome:updateDraw()
	for i,v in ipairs(g_tabSrc("TAB_OpenShow")) do
		if v.Type == 3 then
			-- print("---s_BtnName--------",v.s_BtnName)	
			local btn = g_seekWidgetByName(self._root,v.s_BtnName,handler(self,self.touchBtnFunc))	
			btn.data = v
			local Text_openlv = g_seekWidgetByName(btn,"Text_openlv"):hide()
			local Text_func_name = g_seekWidgetByName(btn,"Text_func_name")
			if Text_func_name then
				Text_func_name:setString(v.s_Name)
			end
			btn.Text_openlv = Text_openlv
			Text_openlv:setString(string.format(g_getStrById(7),v.u_OpenParms[1]))
			table.insert(self.btnFuncs,btn)
		end
	end
	self.btnFuncs[1]:setBright(false)
	self:updateMainHomeShowOpenLv()
	
	self.nodes.Panel_fight_effect:removeAllChildren()
	self.hookeffect = GameEffect.createEffect(self,4,95, nil, nil, false, false)
    self.hookeffect:setPosition(cc.p(self.nodes.Panel_fight_effect:getContentSize().width / 2,0))
    self.hookeffect:setAnimation(0,"chuji",true)
    self.hookeffect:addTo(self.nodes.Panel_fight_effect)
end

function UIMainHome:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		-- self:showReddot()
	elseif msgid == msg_pb.MSGID_PLAYER_UPDATE_RESP and reader.returncode == 0 then --刷新按钮开启状态
		self:updateMainHomeShowOpenLv()
		-- self:showReddot()
	end
end

function UIMainHome:setBtnStage( name )
	for i,v in ipairs(self.btnFuncs) do
		print(v:getName(),"name============")
		if v:getName() == name then
			v:setBright(false)
		else
			v:setBright(true)	
		end
	end
end

function UIMainHome:touchBtnFunc(sender,func)
	
	for i,v in ipairs(self.btnFuncs) do
		v:setBright(true)
		if v.btnEffect then
			v.btnEffect.effect:setVisible(false)
		end
	end
	if sender:getName() == "Button_btn_func9" then
		self.hookeffect:setAnimation(0,"animation2",true)
	else
		self.hookeffect:setAnimation(0,"chuji",true)
	end
	if sender.btnEffect then
		sender.btnEffect.effect:setVisible(true)
	end
	sender:setBright(false)
	if sender.data.u_OpenParms[1] > g_player.lv then
		g_showTipsById(7,sender.data.u_OpenParms[1])
		return
	end
	self:removeGuildWeek()
	if not table.indexOf(g_manager.uiTables,"UIMainHomeTitle") then
		g_openDlgWithName("UIMainHomeTitle")
	end
	if sender.data.s_UiName ~= "UIHook" then
		g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_1001)
	end
	g_closeDlgWithName('UILine')
	g_closeMoreDlgWithName("UILine",0) --英雄背包布阵

	g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_2000)
	g_closeMoreDlgWithName("UILine",GameConst.FIGHT_TYPE_3001)
	for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
		if v.id == GameConst.FIGHT_TYPE_1001 then
		else
			if g_manager:findMore("UILine",v.id) then
				g_closeMoreDlgWithName("UILine",v.id)
			end
			
		end
	end
	-- if FightCache.battleData[GameConst.FIGHT_TYPE_8000] then
	-- 	FightCache.removeBattleData(GameConst.FIGHT_TYPE_8000) --试炼活动
	-- end

	-- if g_mianstory_fightground == true then
	-- 	g_mianstory_fightground = false
	-- 	FightCache.openFightResult(FightCache.battleData[GameConst.FIGHT_TYPE_1001])
	-- end
	
	for i,v in pairs(g_manager.uiTables) do
		if i == 'UICityActivity' or i== "UILuckyReward" or i == "UIMainHomeTitle" or i == "UIGuildTask" or i == "UICityActivity" or i == "UIMainHome" or i == "UIMainHomeChat" or i == sender.data.s_UiName or i == "UIRaceLampConsole" then
		else
			
			-- local delay = cc.DelayTime:create(0.1)
			-- local cal = cc.CallFunc:create(function ( ... )
				if sender.data.s_UiName == "UIHook" and "UIHookFunction" == i then
				-- elseif sender.data.s_UiName == "UIGuildHall" and GuildCache.myGuildData.id == 0 or not GuildCache.myGuildData.id then
				else
					-- self:delayFunc(function (  )
					-- end,0.2)
					if i == "UILine" then
					else
						print("[UIMainHome] close ====== ",i)
						if v.releaseView then
							v:releaseChildren()
						end
						if g_main_task_id and g_main_task_id ~= 0 and i == "UIWeakGuide" then
						else
							g_closeDlgWithName(i)
						end
						
					end	
					
				end
				
			-- end)
			-- local seq = cc.Sequence:create(delay,cal)
			-- self._root:runAction(seq)
		end
		
	end
	if func then
		if sender:getName() == "Button_btn_func9" then
			g_jump_UIHook_check_cache()
		else
			func()
		end
		
	else
		if sender.data.s_UiName == "UIHook" then
			g_jump_UIHook_check_cache()
		elseif sender.data.s_UiName == "UIBag" then
			g_openDlgWithName("UIBag",DlgManager._view,{selectPage = 2})
		elseif sender.data.s_UiName == "UIGuildHall" then
			if GuildCache.myGuildData.id == 0 or not GuildCache.myGuildData.id then
				g_openDlgWithName("UIGuildCreate",DlgManager._view)
			else
				NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
				g_openDlgWithName("UIGuildHall",DlgManager._view)
			end
		else
			g_openDlgWithName(sender.data.s_UiName,DlgManager._view)
		end
		
		
		if g_tab("TAB_Source",74 ,"NeedPlayerLv") > g_player.lv then
			if g_manager:find("UIMainHomeChat") then
				g_manager:find("UIMainHomeChat"):hide()
			end
		else
			if g_manager:find("UIMainHomeChat") then
				g_manager:find("UIMainHomeChat"):show()
			end
		end

		--新手防卡死
		if (g_manager:find("UIHook") or FightCache.battleData[1001]) and sender:getName() == "Button_btn_func9" and g_manager:find("UIGuildTask") and g_main_task_id and g_main_task_id~= 0 and #g_tab("TAB_GuideTask",g_main_task_id,"u_TypeParameter" )[1]~= 0 and g_tab("TAB_GuideTask",g_main_task_id,"u_TypeParameter" )[1][1] == "UIHook" then
			-- g_checkWeakGuideOver(true)
			g_closeDlgWithName("UIGuildTask")
		end
		-- g_manager:find("UIMainHomeChat"):show()
		if sender:getName() == "Button_btn_func6" and g_main_task_id and  (g_main_task_id == 5074 or g_tab("TAB_GuideTask",g_main_task_id,"Type" ) == 12 ) then
			g_checkWeakGuideOver(true)
		end
		if sender:getName() == "Button_btn_func6" and g_manager:find("UIGuildTask")  and (g_tab("TAB_Guide",g_learn_id,"Type" ) == 4 or g_tab("TAB_Guide",g_learn_id,"Type" ) == 12)  then
			g_checkLearnTaskEnd(true)
		end
	end
	
end


function UIMainHome:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "action_ui_over" then

    end  
end




return UIMainHome