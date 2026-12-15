local UICity = class("UICity",UIBase)

function UICity:onInit()
	local _h = tonumber(os.date("%H",g_server_time))
	-- if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"obt")  then
	-- else
		if self._args._h then
			_h = self._args._h
		end
		if not g_city_model then
			if _h >=6 and _h < 18 then
				g_city_model = ''
			else
				g_city_model = '_night'
			end
		end
		if _h >=6 and _h < 18 then
			self.__city_model = ''
		else
			self.__city_model = '_night'
		end
		if g_is_ios_check then
			self.__city_model = ''
		end
		if g_city_model ~= self.__city_model then
			display.removeSpriteFrames(g_getdecode("res/plist/".. self.__cname..g_city_model .. ".plist"), g_getdecode("res/plist/".. self.__cname..g_city_model .. ".png"))
			g_city_model = self.__city_model
		end
		-- display.removeSpriteFrames(g_getdecode("res/plist/UICity.plist"), g_getdecode("res/plist/UICity.png"))
	-- end
	self.csbPath = "res/ccs/UICity.csb"
	self:createNode()
	if g_is_ios_check then
		self:drawIosCkeckUI()
        self.needRealease = nil
        return
    end
-- device.platform = 'ios'
	IOS_CHECK_PACK_CITY_MOVE = IOS_CHECK_PACK_CITY_MOVE or 1
	if g_is_ios_check then
		self.moveSpeedParm = g_tab('TAB_CityMove', IOS_CHECK_PACK_CITY_MOVE, 'u_MoveSpeedParm')
		self.moveXMax = g_tab('TAB_CityMove', IOS_CHECK_PACK_CITY_MOVE, 'u_MoveXMax')
		self.moveXMin = g_tab('TAB_CityMove', IOS_CHECK_PACK_CITY_MOVE, 'u_MoveXMin')
	elseif GAME_NAME == "xiyou" then
		self.moveSpeedParm = g_tab('TAB_CityMove', 2, 'u_MoveSpeedParm')
		self.moveXMax = g_tab('TAB_CityMove', 2, 'u_MoveXMax')
		self.moveXMin = g_tab('TAB_CityMove', 2, 'u_MoveXMin')
	else
		self.moveSpeedParm = g_tab('TAB_CityMove', 1, 'u_MoveSpeedParm')
		self.moveXMax = g_tab('TAB_CityMove', 1, 'u_MoveXMax')
		self.moveXMin = g_tab('TAB_CityMove', 1, 'u_MoveXMin')
	end

	

	self.action_ui_state = GameUserDefault.getString('action_ui_state_'..g_player.id)
	if self.action_ui_state == '' then
		self.action_ui_state = 1
	else
		self.action_ui_state = tonumber(self.action_ui_state)
	end

	self.Image_bgs = {}
	for i=1,6 do
		self.Image_bgs[i] = g_seekWidgetByName(self._root,"Panel_layer_"..i)
	end
	-- dump(self.Image_bgs)
	self.taskMove = nil
	
	self.Image_keep = g_seekWidgetByName(self._root,"Image_keep")
	self.Button_keep = g_seekWidgetByName(self._root,"Button_keep",handler(self,self.uiAction))
	
	self.ListView_syses = {
		g_seekWidgetByName(self._root,"ListView_sys_1"),
		g_seekWidgetByName(self._root,"ListView_sys_2")
	}
	
	self.Button_system = g_seekWidgetByName(self._root,"Button_system")
	self.Panel_call_effect = g_seekWidgetByName(self._root,"Panel_call_effect")
    -- self.callEffect = GameEffect.createEffect(self,4,27,nil,nil,false,false)	
    -- self.callEffect:addTo(self.Panel_call_effect)
    -- self.callEffect:setPosition(self.Panel_call_effect:getContentSize().width/2,self.Panel_call_effect:getContentSize().height/2)
	-- self.callEffect.effect:setAnimation(0,"animation",true)
	
	self.Panel_research_effect  = g_seekWidgetByName(self._root,"Panel_research_effect")
	self.Panel_yun_effect  = g_seekWidgetByName(self._root,"Panel_yun_effect")
	self.Panel_mall_effect  = g_seekWidgetByName(self._root,"Panel_mall_effect")
	self.Panel_tower_effect  = g_seekWidgetByName(self._root,"Panel_tower_effect")
	self.Panel_towersp_effect  = g_seekWidgetByName(self._root,"Panel_towersp_effect")

	self.Panel_adv_buff = g_seekWidgetByName(self._root, 'Panel_adv_buff')
	self.Panel_back_effect = g_seekWidgetByName(self._root, 'Panel_back_effect')
	self.Panel_trial_effect = g_seekWidgetByName(self._root, 'Panel_trial_effect')
	self.Panel_violent_effect  = g_seekWidgetByName(self._root,"Panel_violent_effect")
	self.Panel_resonance_effect = g_seekWidgetByName(self._root, 'Panel_resonance_effect')
	self.Panel_gezi_effect = g_seekWidgetByName(self._root, 'Panel_gezi_effect')
	self.Panel_call_high_effect = g_seekWidgetByName(self._root, 'Panel_call_high_effect')

	self.effectaddindex = 1
	-- self.effectaddlist = {
	-- 	{self.Panel_call_effect,27},
	-- 	{self.Panel_research_effect,29},
	-- 	{self.Panel_yun_effect,36},
	-- 	{self.Panel_mall_effect,30},
	-- 	{self.Panel_tower_effect,31},
	-- 	{self.Panel_towersp_effect,37},
	-- 	{self.Panel_back_effect,136},
	-- 	{self.Panel_trial_effect,137}
	-- }
	if GAME_NAME == "xiyou" then

	else
		if FAXINGNAME == "moya" or string.find( FAXINGNAME,"obt")  or string.find(FAXINGNAME,"moya")  then

		else
			if _h >=6 and _h < 18 then
				self:addEffect(self.Panel_violent_effect,151)
			else
				self:addEffect(self.Panel_violent_effect,224)
			end
		end
	end
	-- self:addEffect(self.Panel_research_effect,29)
	-- self:addEffect(self.Panel_yun_effect,36)
	-- self:addEffect(self.Panel_mall_effect,30)
	-- self:addEffect(self.Panel_tower_effect,31)
	-- self:addEffect(self.Panel_towersp_effect,37)
	-- self:addEffect(self.Panel_back_effect,136)
	-- self:addEffect(self.Panel_trial_effect,137)
	if GAME_NAME == "xiyou" then
		self.effectaddlist = {
			{self.Panel_call_effect,27},
			{self.Panel_research_effect,29},
			{self.Panel_yun_effect,36},
			{self.Panel_mall_effect,30},
			{self.Panel_tower_effect,31},
			{self.Panel_towersp_effect,37},
			{self.Panel_back_effect,136},
			{self.Panel_trial_effect,137}
		}
	else
		-- if FAXINGNAME == "moya" or string.find( FAXINGNAME,"obt") or string.find(FAXINGNAME,"moya")  then
		-- 	self.effectaddlist = {
		-- 		{self.Panel_call_effect,27},
		-- 		-- {self.Panel_violent_effect,151},
		-- 		{self.Panel_research_effect,29},
		-- 		{self.Panel_yun_effect,36},
		-- 		{self.Panel_mall_effect,30},
		-- 		{self.Panel_tower_effect,31},
		-- 		{self.Panel_towersp_effect,37},
		-- 		{self.Panel_back_effect,136},
		-- 		{self.Panel_trial_effect,137},
		-- 		{self.Panel_resonance_effect,152},
		-- 		{self.Panel_gezi_effect,153},
		-- 		{self.Panel_call_high_effect,154}
		-- 	}
		-- else
			if _h >=6 and _h < 18 then
				self.effectaddlist = {
					{self.Panel_call_effect,221},
					-- {self.Panel_violent_effect,151},
					{self.Panel_research_effect,29},
					{self.Panel_yun_effect,36},
					{self.Panel_mall_effect,30},
					{self.Panel_tower_effect,31},
					{self.Panel_towersp_effect,37},
					{self.Panel_back_effect,136},
					{self.Panel_trial_effect,137},
					{self.Panel_resonance_effect,152},
					{self.Panel_gezi_effect,153},
					{self.Panel_call_high_effect,154}
				}
			else
				self.effectaddlist = {
					{self.Panel_call_effect,221},
					-- {self.Panel_violent_effect,151},
					{self.Panel_research_effect,29},
					{self.Panel_yun_effect,222},
					{self.Panel_mall_effect,30},
					{self.Panel_tower_effect,223},
					{self.Panel_towersp_effect,37},
					{self.Panel_back_effect,225},
					{self.Panel_trial_effect,137},
					{self.Panel_resonance_effect,152},
					{self.Panel_gezi_effect,153},
					{self.Panel_call_high_effect,154}
				}
			end
		-- end
		-- table.insert(self.effectaddlist, )
		-- table.insert(self.effectaddlist, )
		-- table.insert(self.effectaddlist, )
		-- table.insert(self.effectaddlist, )
		-- self:addEffect(self.Panel_violent_effect,151)
		-- self:addEffect(self.Panel_resonance_effect,152)
		-- self:addEffect(self.Panel_gezi_effect,153)
		-- self:addEffect(self.Panel_call_high_effect,154)
	end
	self:updateAllFuncOpenState()
	self:updateBtns()
	self:addBgTouch(self.Image_bgs[6])

	if AdventureCache.openData.ctype > 0 then
		local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()
		if ((curchapterid - initchapterid) % (g_tab('TAB_EndlessChose', 1, 'ChoseCd'))) == 0 then  --无尽试炼buff
			if GameUserDefault.getString('adv_chooseskill'..g_player.id) == 'true' then
				AdventureCache.setTrialSkills()
				self:noticeAdvbuff()
			end
		else
			GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')
		end
	end
	self:delayFunc(function ( ... )
		self:drawTask(true)
		if g_manager:find('UICityActivity') then
			g_manager:find('UICityActivity'):openFirstActivity()
		end
	end)
	
	self:delayFunc(function ()
		self:updateuiAction()
		self:drawEffBattleIn()
		self:addChampFinalRedpak()
		self:addReddot(self.__cname, self.nodes.Button_tower, -10, -15, PlayerCache.reddotTowerMain, 1, {tid = 2})
		self:addReddot(self.__cname, self.nodes.Button_arena, -10, -15, PlayerCache.reddotArenaMain, 1)
		self:addReddot(self.__cname, self.nodes.Button_lucky, -10, -15, ActivityCache.reddotLuckyHome, 1)
		self:addReddot(self.__cname, self.nodes.Button_shop, -10, -15, ShopCache.reddotShopFree, 1)
		self:addReddot(self.__cname, self.nodes.Button_mall, -10, -15, ShopCache.reddotFirstLogin, 3)
		self:addReddot(self.__cname, self.nodes.Button_call_high, -10, -15, PlayerCache.hCallShopReddot, 3)
		if GAME_NAME == "xiyou" then
			self:addReddot(self.__cname, self.nodes.Button_call, -65, -20, PlayerCache.reddotCallHome, 1)
		else
			self:addReddot(self.__cname, self.nodes.Button_call, -10, -15, PlayerCache.reddotCallHome, 1)
		end
		self:addReddot(self.__cname, self.nodes.Button_equip, -10, -15, PlayerCache.reddotEquipMelting, 1)
		-- self:addReddot(self.__cname, self.nodes.Button_research, -10, -15, HeroCache.reddotMainReseach, 1)
		self:addReddot(self.__cname, self.nodes.Button_trial, -10, -15, HeartenCache.reddotSupportMain, 1)
		self:addReddot(self.__cname, self.nodes.Button_resonance, -10, -15, ResonanceCache.reddotGirdMatrial, 1)
		self:addReddot(self.__cname, self.nodes.Button_vestiges, -10, -15, MazeCache.reddotIsland, 1)
		self:addReddot(self.__cname, self.nodes.Button_violent, -10, -15, ZoneCache.violentRot, 1)
		self:addReddot(self.__cname, self.nodes.Button_treasure, -10, -15, PlayerCache.reddotTreasureBuilding, 1)
		self:addReddot(self.__cname, self.nodes.Button_force, -10, -15, orbmentCache.reddotForce, 1)
		self:showReddot()
		-- g_scheduleNodeAction( g_manager,function ( ... )
			AudioUtils.playMusic('pick')
	 --    end,0.1,nil,667)
	end)
	

	if g_manager:find("UIMyhero") then
		self:delayFunc(function (  )
			g_closeDlgWithName("UIMyhero")
		end,0.3)
	end	

	if g_is_ios_check then
		self.nodes.Button_call_high:hide()
		self.nodes.Button_trial:hide()
		-- self.nodes.Button_resonance:hide()
		self.nodes.Button_treasure:hide()
		-- self.nodes.Button_vestiges:hide()
		self.nodes.Button_violent:hide()
	end	

	for i,v in ipairs(g_tabSrc("TAB_OpenShow")) do
		if v.Type == 4 and v.IosShow == 0 then
			g_seekWidgetByName(self._root,v.s_BtnName):hide()
		end
	end	
	if GAME_NAME == "xiyou" then
		self.Panel_activity_1 = g_seekWidgetByName(self._root,"Panel_activity_1")
		self.Panel_activity_2 = g_seekWidgetByName(self._root,"Panel_activity_2")
		self.Panel_activity_3 = g_seekWidgetByName(self._root,"Panel_activity_3")

		self.Panel_activity_show1 = g_seekWidgetByName(self.Panel_activity_1,"Panel_activity_show",handler(self,self.openWef))
		self.Panel_activity_show2 = g_seekWidgetByName(self.Panel_activity_2,"Panel_activity_show",handler(self,self.openAc))
		self.Panel_activity_show3 = g_seekWidgetByName(self.Panel_activity_3,"Panel_activity_show",handler(self,self.openOpenServerAc))

		local hero1 = GameEffect.createEffect(self,3,445081,nil,nil,false)
		local hero2 = GameEffect.createEffect(self,3,445081,nil,nil,false)
		local hero3 = GameEffect.createEffect(self,3,445081,nil,nil,false)
		hero1:setAnimation(0,"holdon",true)
		hero2:setAnimation(0,"holdon",true)
		hero3:setAnimation(0,"holdon",true)
		hero1:setPositionX(self.Panel_activity_show1:getContentSize().width/2)
		hero2:setPositionX(self.Panel_activity_show2:getContentSize().width/2)
		hero3:setPositionX(self.Panel_activity_show3:getContentSize().width/2)
		hero1:addTo(self.Panel_activity_show1)
		hero2:addTo(self.Panel_activity_show2)
		hero3:addTo(self.Panel_activity_show3)
		self:checkBtnShow()
		self:checkShowOpenServerAc()
	end
end

function UICity:onEnter()
	
end

function UICity:drawIosCkeckUI()
	UIBase:addTouchEventListenerWithType(self.nodes.Button_challenge,handler(self,self.challengeChess))
	UIBase:addTouchEventListenerWithType(self.nodes.Button_strike,handler(self,self.goAtt))
	UIBase:addTouchEventListenerWithType(self.nodes.Button_base,handler(self,self.MainBase))

	UIBase:addTouchEventListenerWithType(self.nodes.Button_shop,handler(self,self.openShop))
	UIBase:addTouchEventListenerWithType(self.nodes.Button_equipment,handler(self,self.openEquipCompand))
	UIBase:addTouchEventListenerWithType(self.nodes.Button_bag,handler(self,self.openBag))
	UIBase:addTouchEventListenerWithType(self.nodes.Button_hero,handler(self,self.openHero))
	UIBase:addTouchEventListenerWithType(self.nodes.Panel_hero,handler(self,self.openHero))
	self.nodes.Text_layer_num:setString(ChessCache.info.floor)
	self:goAtt()
end

function UICity:challengeChess()
	g_openDlgWithName("UIAnimation",DlgManager._border,{csbName = "UIChess" })
end

function UICity:openBag()
	g_openDlgWithName("UIAnimation",DlgManager._border,{csbName = "UIBag" })
end

function UICity:goAtt()
	self._actions:play("move",false)
	self.nodes.Panel_action:show()
	self.nodes.Panel_2:hide()
end

function UICity:openHero()
	g_openDlgWithName("UIAnimation",DlgManager._border,{csbName = "UIMyHeroBag" })
end

function UICity:openEquipCompand()
	g_openDlgWithName("UIAnimation",DlgManager._border,{csbName = "UIEquip" })
end

function UICity:MainBase()
	self.nodes.Panel_action:hide()
	self.nodes.Panel_2:show()
end

function UICity:openShop()
	g_openDlgWithName("UIAnimation",DlgManager._border,{csbName = "UIRechargeTitle" })
end

function UICity:checkShowOpenServerAc()
   	local datas = {}
    for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
    	if v.DownShow == 1 and g_player.lv >= v.LvOpen then
    		table.insert(datas,v)
    	end
    end
	local nowAcDatas = {}
	for i,v in ipairs(datas) do
		local acData = ActivityCache.getGmdataByPicidAndActid(v.Activityid,v.Photoid)
		if acData and ActivityCache.actIsOnline(acData.gimid) then
			table.insert(nowAcDatas,v)
		elseif v.Activityid == 502 then
			table.insert(nowAcDatas,v)
		end
	end
	if #nowAcDatas == 0 then
		self.Panel_activity_3:hide()
	else
		self.Panel_activity_3:hide()
	end
end

function UICity:openOpenServerAc()
	-- g_openDlgWithName(ActivityCache.getActivityDesp(1, 1).s_activity, DlgManager._ui, {outside = 1}, 9999)
	g_openDlgWithName("UIActivityOpenTitle",nil,nil,9999)
end

function UICity:openWef( ... )
	g_openDlgWithName(ActivityCache.getActivityDesp(700, 1).s_activity, DlgManager._ui, {outside = 700}, 9999)
end

function UICity:openAc( ... )
	g_openDlgWithName(ActivityCache.getActivityDesp(701, 1).s_activity, DlgManager._ui, {outside = 701}, 9999)
end


function UICity:checkBtnShow( ... )
	local dataW = g_tab("TAB_ActivityDescribe",2)
	local dataA = g_tab("TAB_ActivityDescribe",3)

	if g_player.lv >= dataW.LvOpen then
		self.Panel_activity_2:show()
	else
		self.Panel_activity_2:hide()
	end


	if g_player.lv >= dataA.LvOpen then
		self.Panel_activity_1:show()
	else
		self.Panel_activity_1:hide()
	end

end

function UICity:drawTask(needCheckGuide)
	if g_player.lv < g_tab("TAB_Source", 89, 'NeedPlayerLv') then
		self.nodes.Panel_task:hide()
		return
	end
	table.sort(MissionCache.maintask, function(a, b)
		if a.status ~= b.status then
			return a.status < b.status
		end
		if a.configid ~= b.configid then
			return a.configid < b.configid
		end
	end)
	if #MissionCache.maintask == 0 then
		self.nodes.Panel_task:hide()
	else
		local task = MissionCache.maintask[1]
		-- if self.task and self.task.configid == task.configid and self.task.progross == task.progross then
		-- 	return 
		-- end
		dump(task)
		self.task = task
		local tdata = g_tab("TAB_MainTask", task.configid)
		if not tdata then
			self.nodes.Panel_task:hide()
			return
		end
		self.tdata = tdata
		self.nodes.Panel_task:hide()
		self.nodes.Panel_hunter:hide()
		if g_tab("TAB_GlobleValue",10339,"Value") < task.configid  then
			self:drawHunter()
			-- self:addHunterEffect()
			return
		end
		if task.status == 0 then
			self.nodes.Image_task_get:hide()
			-- self.nodes.Panel_hunter:hide()
			self:remGuideEffect()
			self.nodes.Panel_get_effect:removeAllChildren()
			if (task.progress >= tdata.Progress and tdata.Type ~= 13 and tdata.Type ~= 27) or (tdata.Type == 13 and g_player.lv >= tdata.u_Param[1]) or (tdata.Type == 27 and g_player.fightpower >= tdata.u_Param[1])  then
				local effect = GameEffect.createEffect(self,4, 125, nil, nil, false, true)
				effect:setPosition(cc.p(self.nodes.Panel_get_effect:getContentSize().width / 2, self.nodes.Panel_get_effect:getContentSize().height / 2))
				effect:setAnimation(0,"animation",true)
				effect:addTo(self.nodes.Panel_get_effect)
				self.nodes.Image_task_get:show()
			end
			self.nodes.Panel_task_item:removeAllChildren()
			local Item = G_ItemAll:icon({configid = tdata.u_price[1], netData = {count = tdata.u_price[2], star = g_tab("TAB_Item", tdata.u_price[1], 'Star')}})
			g_showItemTips(self.nodes.Panel_task_item, {configid = tdata.u_price[1], netData = {count = tdata.u_price[2]}})
			self.nodes.Panel_task_item:addChild(Item)
			self.nodes.Text_task_num:setString(string.format(g_getStrById(1264), g_getBigNumString(task.progress), g_getBigNumString(tdata.Progress)))
			self.nodes.Text_task:setString(tdata.s_Des)
			self.nodes.LoadingBar_task:setPercent(math.min(100, task.progress / tdata.Progress * 100))
			if tdata.Type == 13 then 
				self.nodes.LoadingBar_task:setPercent(math.min(100, g_player.lv / tdata.u_Param[1] * 100))
				self.nodes.Text_task_num:setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.lv), g_getBigNumString( tdata.u_Param[1])))
			elseif tdata.Type == 27 then
				self.nodes.LoadingBar_task:setPercent(math.min(100, g_player.fightpower / tdata.u_Param[1] * 100))
				self.nodes.Text_task_num:setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.fightpower), g_getBigNumString( tdata.u_Param[1])))
			end
			self.nodes.Panel_task:show()
			self.nodes.Panel_task.status = 0
			if (task.progress >= tdata.Progress and tdata.Type ~= 13 and tdata.Type ~= 27) or (tdata.Type == 13 and g_player.lv >= tdata.u_Param[1]) or (tdata.Type == 27 and g_player.fightpower >= tdata.u_Param[1])  then
				self.nodes.Panel_task.status = 1
			end
			local dataId = GameUserDefault.getLocalData(g_player.id.."maintaskId")
			local isTrue = true
			if next(dataId) and table.indexof(dataId,task.configid) then
				isTrue = false
			end
			if g_main_task_id and g_main_task_id ~= 0 and g_main_task_id ~= 5015 then
				if task.configid ~= g_tab("TAB_GuideTask",g_main_task_id,"TaskId") then
					print(task.configid,g_tab("TAB_GuideTask",g_main_task_id,"TaskId"),g_main_task_id,"=============")
					g_main_task_id = 0
					g_closeDlgWithName("UIWeakGuide")
				end
			end
	
			if  GameUserDefault.getString('actors_jump_learn'..g_player.id) == "true" and ((task.progress < tdata.Progress and tdata.Type ~= 13 and tdata.Type ~= 27) or (tdata.Type == 13 and g_player.lv < tdata.u_Param[1]) or (tdata.Type == 27 and g_player.fightpower < tdata.u_Param[1])) then
				self:addTouchEventListenerWithType(self.nodes.Button_task, function()
					g_openUIBySouceType(self.tdata.Source)
				end, nil, 1)
			else
				local ispass = (task.progress < tdata.Progress and tdata.Type ~= 13 and tdata.Type ~= 27) or (tdata.Type == 13 and g_player.lv < tdata.u_Param[1]) or (tdata.Type == 27 and g_player.fightpower < tdata.u_Param[1])
				if tdata.JumpType == 0 and ispass and isTrue and not g_manager:find("UIGuildTask") then
					print("====2222",tdata.Jump)
					if tdata.Jump > 0 then
						if g_main_task_configid and g_main_task_configid == task.configid  then
							self:addTouchEventListenerWithType(self.nodes.Button_task, function()
								print('====self.tdata.Source',self.tdata.Source)
								g_openUIBySouceType(self.tdata.Source)
							end, nil, 1)
						else
							if needCheckGuide and g_main_task_id and g_main_task_id ~= 0 and not g_manager:find("UIGuildTask") then
								self:addTouchEventListenerWithType(self.nodes.Button_task, function()
									print('====self.tdata.Source',self.tdata.Source)
									g_openUIBySouceType(self.tdata.Source)
								end, nil, 1)
							end
							if needCheckGuide and (not g_main_task_id or g_main_task_id == 0) and not g_manager:find("UIGuildTask") then
								g_main_task_configid = nil
								g_main_task_id = tdata.Jump
								if self.action_ui_state == 2 then
									self:uiAction()
								end
								g_cheackNeedWeekGuide()
							end
						end
						-- end
					end
				else
					self:addTouchEventListenerWithType(self.nodes.Button_task, function()
						print('====enter-----')
						self:remGuideEffect()

						-- if g_manager:find("UIGuildTask") then
						-- 	g_checkLearnTaskEnd(true)
						-- else
							if (self.task.progress >= self.tdata.Progress and self.tdata.Type ~= 13 and self.tdata.Type ~= 27) or (self.tdata.Type == 13 and g_player.lv >= self.tdata.u_Param[1]) or (self.tdata.Type == 27 and g_player.fightpower >= self.tdata.u_Param[1]) then
								if g_tab("TAB_GuideTask",g_main_task_id,"JumpId") == 0 then
									g_closeWeekGuide()
									g_closeDlgWithName("UIGuildTask")
								end
								local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
								reader.configid = self.task.configid
								reader.datatype = 6
								NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
							else
								if self.tdata.Jump > 0 then
									if g_main_task_configid and g_main_task_configid == self.task.configid then
										g_openUIBySouceType(self.tdata.Source)
									else
										g_main_task_configid = nil
										g_main_task_id = self.tdata.Jump
										if self.action_ui_state == 2 then
											self:uiAction()
										end
										g_cheackNeedWeekGuide()
									end
								end
							end
						-- end
						
					end, nil, 1)
				end	
			end
		else
			self.nodes.Panel_task:hide()
			self:drawHunter()
			-- if g_is_ios_check then
			-- 	self.nodes.Panel_task:hide()
			-- end
		end
	end
	self:addGuideEffect()
end

function UICity:drawHunter()
	self.nodes.Panel_task:hide()
	self.nodes.Panel_hunter:hide()
	if #MissionCache.HunterAchieve <= 0 then
		return
	end
	self.nodes.Panel_hunter:show()
	local Image_item = g_seekWidgetByName(self.nodes.Panel_hunter,"Image_item")
	local Text_item_num = g_seekWidgetByName(self.nodes.Panel_hunter,"Text_item_num")
	local Text_hunter_tips = g_seekWidgetByName(self.nodes.Panel_hunter,"Text_hunter_tips")
	local LoadingBar_plan = g_seekWidgetByName(self.nodes.Panel_hunter,"LoadingBar_plan")
	local Text_3 = g_seekWidgetByName(self.nodes.Panel_hunter,"Text_3")
	local Image_hunter_bg_1 = g_seekWidgetByName(self.nodes.Panel_hunter,"Image_hunter_bg_1")
	-- g_player.brave_badge = 8
	local HunterInfo = g_tab("TAB_MainQuest",g_player.brave_badge)
	-- dump(HunterInfo)
	local nitem = g_tab("TAB_Item",HunterInfo.u_LvupReward[1])
	dump(nitem)
	if nitem.ItemType == 6001 then
		g_loadTextureByCode(Image_item,"res/icon/Item/item_4.png",self)
	elseif nitem.ItemType == 6009 then
		g_loadTextureByCode(Image_item,"res/icon/Item/item_5.png",self)
	else
		g_loadTextureByCode(Image_item,"res/icon/Item/item_"..HunterInfo.u_LvupReward[1]..".png",self)
	end
	Text_item_num:setString(g_getBigNumString(HunterInfo.u_LvupReward[2]))
	Text_hunter_tips:setString(HunterInfo.s_Des)
		local count = 0
	for i,v in ipairs(MissionCache.HunterAchieve) do
		if v.status ~= 0 then
			count = count + 1
		end
	end
	self.nodes.Panel_hunter_effect:removeAllChildren()
	self:addReddot(self.__cname,self.nodes.Panel_hunter,10,-20,function()
			for i,v in ipairs(MissionCache.HunterAchieve) do
		        if v.status == 0 and v.progress >=  g_tab("TAB_MainQuestAdv",v.configid,"Progress") then
		            return true
		        end
		    end
	end,1)
	self:showReddot()
	self.nodes.Panel_hunter_effect:stopAllActions()
	self.nodes.Panel_hunter_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4, 49, nil, nil, false, true)
	effect:setPosition(cc.p(self.nodes.Panel_hunter_effect:getContentSize().width / 2, self.nodes.Panel_hunter_effect:getContentSize().height / 2))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_hunter_effect)
	Text_3:setString(count .. "/" .. #MissionCache.HunterAchieve)
	LoadingBar_plan:setPercent(count * 100 / #MissionCache.HunterAchieve)
	self:addTouchEventListenerWithType(self.nodes.Button_hunter,function ( ... )
		dump(self.task)
		g_openDlgWithName("UIActivityHunter",DlgManager._view)
	end)
	self:addTouchEventListenerWithType(self.nodes.Panel_hunter,function ( ... )
		g_openDlgWithName("UIActivityHunter",DlgManager._view)
	end)
	if HunterInfo.Jump and HunterInfo.Jump ~= 0 and GameUserDefault.getString("activity_hunter_"..g_player.id) == ""  then
		GameUserDefault.setString("activity_hunter_"..g_player.id,"true")
		g_main_task_id = HunterInfo.Jump
		g_cheackNeedWeekGuide()
	end
end

function UICity:addHunterEffect()
	-- self.nodes.Panel_hunter:stopAllActions()
	-- self.nodes.Panel_hunter:removeAllChildren()
	if self.HunterEffect then
		local effect = self.HunterEffect.effect
		if effect then
			effect:removeFromParent()
		end
		self.HunterEffect.effect = nil
	end
	if g_manager:find('UICity') then
		self.huntertime = g_server_time
		self.HunterEffect = GameEffect.createEffect(self,4,61,nil,function()
			if self.huntertime + g_tab("TAB_GlobleValue", 10156, 'Value') < g_server_time then
				if self.HunterEffect then
					local effect = self.HunterEffect.effect
					if effect then
						effect:runAction(cc.Sequence:create(cc.DelayTime:create(0.01),cc.RemoveSelf:create()))
					end
					self.HunterEffect = nil
				end
			end
		end,false,true)
		if g_manager:find("UIMainHome") then
			g_manager:find("UIMainHome"):removeGuildWeek( )
		end
		self.HunterEffect:setAnimation(0,"animation",true)
		self.HunterEffect:addTo(self.nodes.Panel_hunter)
		self.HunterEffect:setPosition(self.nodes.Panel_hunter:getContentSize().width/2,self.nodes.Panel_hunter:getContentSize().height/2)
		print('创建特效')
	end
end

function UICity:addGuideEffect()
	self:remGuideEffect()
	if self.nodes.Panel_task:isVisible() and self.tdata and self.tdata.Effect == 1 then
		if g_player.lv >= g_tab("TAB_GlobleValue", 10162, 'Value') then --出现等级
			if self.nodes.Panel_task.status == 0 then --切换至主城界面的指引特效仅在任务未完成的情况下播放
				local de = cc.DelayTime:create(g_tab("TAB_GlobleValue", 10155, 'Value'))
				local ca = cc.CallFunc:create(function ()
					print('---------g_manager:find("UIWeakGuide")---------', g_manager:find("UIWeakGuide"))
					print('+++++++++g_manager:find("UIGuide")+++++++++', g_manager:find("UIGuide"))
					if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
					else
						if g_manager:find('UICity') then
							self.time = g_server_time
							self.guideEffect = GameEffect.createEffect(self,4,61,nil,function()
								if self.time + g_tab("TAB_GlobleValue", 10156, 'Value') < g_server_time then
									if self.guideEffect then
										local effect = self.guideEffect.effect
										if effect then
											effect:runAction(cc.Sequence:create(cc.DelayTime:create(0.01),cc.RemoveSelf:create()))
										end
										self.guideEffect = nil
									end
								end
							end,false,true)
							if g_manager:find("UIMainHome") then
								g_manager:find("UIMainHome"):removeGuildWeek( )
							end
							self.guideEffect:setAnimation(0,"animation",true)
							self.guideEffect:addTo(self.nodes.Panel_guide_get)
							self.guideEffect:setPosition(self.nodes.Panel_guide_get:getContentSize().width/2,self.nodes.Panel_guide_get:getContentSize().height/2)
							print('创建特效')
						end
					end
				end)
				local se = cc.Sequence:create(de,ca)
				self.nodes.Panel_guide_get:stopAllActions()
				self.nodes.Panel_guide_get:runAction(se)
			end
		end
	end
end

function UICity:remGuideEffect()
	if self.guideEffect then
		local effect = self.guideEffect.effect
		if effect then
			effect:removeFromParent()
		end
		self.guideEffect = nil
		print('移除特效')
	end
end

function UICity:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_MISSION_UPDATE_RESP and reader.returncode == 0 then
		if reader.mission.datatype == 6 and self.task and  self.task.configid == reader.mission.configid  then
			self:drawTask()
		end
	elseif msgid == msg_pb.MSGID_MISSION_GET_REWARD_RESP and reader.returncode == 0 then
		if reader.datatype == 6 then
			self:drawTask()
			g_award(reader)
			
		end
	elseif msgid == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		if GAME_NAME == "xiyou" then
			self:checkBtnShow()
		end

	elseif msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_INFO_RESP and reader.returncode == 0 then 
		self:addChampFinalRedpak()
	elseif msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_RESP and reader.returncode == 0 then 
		self:addChampFinalRedpak()
	end
end

function UICity:addChampFinalRedpak()
	self.nodes.Panel_redbag_effect:removeAllChildren()
	self.nodes.Panel_redbag_effect:setTouchEnabled(false)
	if TopCompetitionCache.final and TopCompetitionCache.final.awdmambers then
		local showpak = function()
			self.nodes.Panel_redbag_effect:removeAllChildren()
			local effect  = GameEffect.createEffect(self,4,54,nil,nil,false,false)
		    effect:addTo(self.nodes.Panel_redbag_effect)
			effect:setPosition(self.nodes.Panel_redbag_effect:getContentSize().width/2,self.nodes.Panel_redbag_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
			self:addTouchEventListenerWithType(self.nodes.Panel_redbag_effect, function()
				g_openDlgWithName("UISupremeRedBag")
			end)
		end
		for i,v in ipairs(TopCompetitionCache.final.awdlist) do
			local awdmambers = TopCompetitionCache.final.awdmambers[v.rewardid]
			if awdmambers then
				local playerin = nil
				for m,n in ipairs(awdmambers) do
					if n.playerid == g_player.id then
						playerin = true
					end
				end
				if not playerin then
					showpak()
				end
			else
				showpak()
			end
		end
	end
end

function UICity:addEffect(node,id)
	local effect  = GameEffect.createEffect(self,4,id,nil,nil,false,false)
    effect:addTo(node)
	effect:setPosition(node:getContentSize().width/2,node:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
end

function UICity:updateAllFuncOpenState()
	for i,v in ipairs(g_tabSrc("TAB_OpenShow")) do
		if v.Type == 4  or v.Type == 6 then
			-- print("---s_ImageName--------",v.s_ImageName)			
			--print('--------v.s_ImageName--------:'..v.s_ImageName)
			local Button = g_seekWidgetByName(self._root,"Button_"..v.s_ImageName)
			local btn = g_seekWidgetByName(self._root,"Image_"..v.s_ImageName)
			btn.data = v
			local textName = g_seekWidgetByName(btn,"Text_"..v.s_ImageName)
			local lock = g_seekWidgetByName(btn,"Image_lock")
			local openLv = g_seekWidgetByName(btn,"Text_openlv")
			local Image_sys_bg = g_seekWidgetByName(btn,"Image_sys_bg")
			-- table.insert(self.Images,btn)
			if v.IosShow == 0 then
				g_seekWidgetByName(self._root,v.s_BtnName):hide()
			end
			if btn.data.s_UiName == 'UIResonance' then
				if btn.data.u_OpenParms[1] <=g_player.lv or ResonanceCache.isOpend() then
					lock:hide()
					openLv:hide()
					textName:setColor(cc.c3b(255,255,255))
					self.nodes[v.s_BtnName].R_OFF = false
				else
					openLv:setString(string.format(g_getStrById(7),btn.data.u_OpenParms[1] ))
					textName:setColor(cc.c3b(127,127,127))
					if GAME_NAME == "xiyou" then
						textName:setColor(cc.c3b(255,255,255))
						if Image_sys_bg then
							lock:show()
							Image_sys_bg:hide()
						end
					end
					self.nodes[v.s_BtnName].R_OFF = true
				end
			else
				if  btn.data.BtnParms >g_player.lv then
					Button:show()
					btn:show()
					lock:show()
					if btn.data.OpenLv ==0 then
						openLv:hide()
						textName:setColor(cc.c3b(127,127,127))
					else
						openLv:setString(string.format(g_getStrById(7),btn.data.u_OpenParms[1] ))
						openLv:show()	
						textName:setColor(cc.c3b(255,255,255))
					end
					openLv:setString(string.format(g_getStrById(7),btn.data.u_OpenParms[1] ))
				else	
					if #btn.data.u_OpenParms == 3 then
						
						if btn.data.u_OpenParms[1] <=g_player.lv or (btn.data.u_OpenParms[2] <= g_player.lv and btn.data.u_OpenParms[3] <= g_player.worldLv) then
							lock:hide()
							openLv:hide()
							textName:setColor(cc.c3b(255,255,255))
							self.nodes[v.s_BtnName].R_OFF = false

						else
							if btn.data.OpenLv ==0 then
								openLv:hide()
							else
								openLv:show()	
							end
							openLv:setString(string.format(g_getStrById(7),btn.data.u_OpenParms[1] ))
							textName:setColor(cc.c3b(127,127,127))
							self.nodes[v.s_BtnName].R_OFF = true
							if GAME_NAME == "xiyou" then
								textName:setColor(cc.c3b(255,255,255))
								if Image_sys_bg then
									lock:show()
									Image_sys_bg:hide()
								end
							end
						end	
					else
						if btn.data.u_OpenParms[1] <=g_player.lv then
							lock:hide()
							openLv:hide()
							textName:setColor(cc.c3b(255,255,255))
							self.nodes[v.s_BtnName].R_OFF = false
						else
							openLv:setString(string.format(g_getStrById(7),btn.data.u_OpenParms[1] ))
							textName:setColor(cc.c3b(127,127,127))
							if #btn.data.u_OpenParms == 2 then
								if g_player.lv >= btn.data.u_OpenParms[2] then
									g_seekWidgetByName(self._root,v.s_BtnName):show()
								else
									g_seekWidgetByName(self._root,v.s_BtnName):hide()
								end
							end
							if GAME_NAME == "xiyou" then
								textName:setColor(cc.c3b(210,210,210))
								if Image_sys_bg then
									lock:show()
									Image_sys_bg:hide()
								end
							end
							self.nodes[v.s_BtnName].R_OFF = true
						end	
					end				
					
				end
				
			end
		end
	end		
end

function UICity:updateuiAction()
	if self.action_ui_state == 1 then
		self._actions:play("action_close",false)
		self.Image_keep:setScaleX(1)
	elseif self.action_ui_state == 2 then
		self._actions:play("action_show",false)
		self.Image_keep:setScaleX(-1)
	end
end

function UICity:uiAction( ... )
	-- dump(self.action_ui_state)
	if self.action_ui_state == 1 then
		self.action_ui_state = 2
		self._actions:play("action_show",false)
		self.Image_keep:setScaleX(-1)
	elseif self.action_ui_state == 2 then
		self.action_ui_state = 1
		self._actions:play("action_close",false)
		self.Image_keep:setScaleX(1)
	end
	GameUserDefault.setString('action_ui_state_'..g_player.id, self.action_ui_state..'')
end

function UICity:updateBtns()
	self.btnFuncs = {}
	self.eleFuncs = {}
	self.ListView_syses[1]:removeAllChildren()
	self.ListView_syses[2]:removeAllChildren()
	for i,v in ipairs(g_tabSrc("TAB_OpenShow")) do
		if v.Type == 4 or v.Type == 6 then
			if v.IosShow == 0 then
				g_seekWidgetByName(self._root,v.s_BtnName):hide()
			end
			if v.s_UiName == 'UISupport' and HeartenCache.heartennum == 0 then --无美人不开启入口按钮
				local btn = g_seekWidgetByName(self._root,v.s_BtnName)
				local Text_system = g_seekWidgetByName(btn,"Text_system")
				if Text_system then
					Text_system:setString(v.s_Name)
				end
				btn:hide()
				local img = g_seekWidgetByName(self._root,'Image_'..v.s_ImageName)
				img:hide()
			else
				-- print("---s_BtnName--------",v.s_BtnName)			
				local btn = g_seekWidgetByName(self._root,v.s_BtnName)
				btn:show()
				local Text_system = g_seekWidgetByName(btn,"Text_system")
				if Text_system then
					Text_system:setString(v.s_Name)
				end
				local img = g_seekWidgetByName(self._root,'Image_'..v.s_ImageName)
				img:show()
				-- img:show()
				if #v.u_OpenParms == 2 then
					if g_player.lv >= v.u_OpenParms[2] then
						btn:show()
					else
						btn:hide()
					end
				end
				btn.data = v
				table.insert(self.btnFuncs,btn)
				-- btn:setScale(btn.initScale)
				btn.initScale = 1.0
				btn:addTouchEventListener(function(sender,_type)
			    	if _type == TOUCH_EVENT_BEGAN then
			    		sender.notOpen = false
			    		sender.clock = g_now_time()
						sender.lastPos = sender:getTouchBeganPosition()
						if GAME_NAME == "xiyou" then
						else
							btn:setScale(1.1)
						end
			    	elseif _type == TOUCH_EVENT_MOVED then
			    		local touchPosTemp = sender:getTouchMovePosition()
			            local xTemp = touchPosTemp.x -  sender.lastPos.x
			    		local touchPos = sender:getTouchMovePosition()
			    		if g_now_time() - sender.clock < 10  and  math.abs(xTemp) < 10 then
							sender.lastPos = touchPos
			    			return
			    		end
						sender.notOpen = true
						if not g_manager:find("UIGuildTask") then
							
							if g_manager:find("UIWeakGuide") then
								dump(g_manager:find("UIWeakGuide").guideTaskData.Locked)
								if g_manager:find("UIWeakGuide").guideTaskData.Locked == 1 then
								else
									g_closeDlgWithName("UIWeakGuide")
									self:bgMove(sender)
								end
							else
								self:bgMove(sender)	
							end
						end
						
			    		
		   
			    	elseif _type == TOUCH_EVENT_ENDED then
			    		if sender.notOpen then
			    			sender.notOpen = false
							self:bgTouchEnd(sender)
							btn:setScale(btn.initScale)
			    			return
			    		end
			    		self:setReddotLive(sender)
			    		self:touchBtnFunc(sender)
			    	elseif _type == TOUCH_EVENT_CANCELED then
						sender.notOpen = false
						btn:setScale(btn.initScale)
			    	end
			    end)
			end

		elseif v.Type == 1 or v.Type == 2  then
			if g_player.lv >= v.u_OpenParms[1] and v.IosShow == 1 then
				local Button_system = self.Button_system:clone()
				local Image_system = g_seekWidgetByName(Button_system,"Image_system")
				Image_system:loadTexture(v.s_Icon..".png",1)
				self.ListView_syses[v.Type]:pushBackCustomItem(Button_system)
				Button_system.data = v
				Button_system:setName("Button_system_"..v.s_UiName)

				UIBase:addTouchEventListenerWithType(Button_system,handler(self,self.touchBtnFunc))

				if GAME_NAME == "xiyou" then
					if v.s_UiName == 'UIMail' then
						self:addReddot(self.__cname, Button_system, -60, -15, MailCache.reddotNewMail, 5)
						Button_system.imagePush:setScaleX(-1)
					elseif v.s_UiName == 'UIFriend' then
						self:addReddot(self.__cname, Button_system, -60, -15, FriendCache.reddotFriendMain, 5)
						Button_system.imagePush:setScaleX(-1)
					elseif v.s_UiName == 'UIDaily' then
						self:addReddot(self.__cname, Button_system, -60, -15, MissionCache.reddotHookMain, 1)
						Button_system.imagePush:setScaleX(-1)
					elseif v.s_UiName == 'UIVideo' then
						-- self:addReddot(self.__cname, Button_system, -60, -15, PlayerCache.reddotVideoPraise, 1)
						-- Button_system.imagePush:setScaleX(-1)
					elseif v.s_UiName == 'UIRank' then
						self:addReddot(self.__cname, Button_system, -60, -15, RankCache.reddotReward, 1)
						Button_system.imagePush:setScaleX(-1)
					end
				else
					if v.s_UiName == 'UIMail' then
						self:addReddot(self.__cname, Button_system, -15, -15, MailCache.reddotNewMail, 5)
					elseif v.s_UiName == 'UIFriend' then
						self:addReddot(self.__cname, Button_system, -15, -15, FriendCache.reddotFriendMain, 5)
					elseif v.s_UiName == 'UIDaily' then
						self:addReddot(self.__cname, Button_system, -15, -15, MissionCache.reddotHookMain, 1)
					elseif v.s_UiName == 'UIVideo' then
						-- self:addReddot(self.__cname, Button_system, -15, -15, PlayerCache.reddotVideoPraise, 1)
					elseif v.s_UiName == 'UIRank' then
						self:addReddot(self.__cname, Button_system, -15, -15, RankCache.reddotReward, 1)
					end
				end

				table.insert(self.eleFuncs, Button_system)
				local Text_system = g_seekWidgetByName(Button_system,"Text_system")
				if Text_system then
					Text_system:setString(v.s_Name)
				end
			end
		end
	end

	if #self.eleFuncs == 0 then
		self.nodes.Button_keep:hide()
	else
		self.nodes.Button_keep:show()
	end

	self:showReddot()
	self:updateShowOpenLv()
end



function UICity:addBgTouch(bg)

	bg:setTouchEnabled(true)
	bg:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		print("sender:getName",sender:getName())
    		sender.lastPos = sender:getTouchBeganPosition()
    	elseif _type == TOUCH_EVENT_MOVED then
    		if not g_manager:find("UIGuildTask")  then
				if g_manager:find("UIWeakGuide") then
					if g_manager:find("UIWeakGuide").guideTaskData.Locked == 1 then
					else
						g_closeDlgWithName("UIWeakGuide")
						self:bgMove(sender)
					end
				else
					self:bgMove(sender)	
				end
			end
    	elseif _type == TOUCH_EVENT_ENDED then
    		self:bgTouchEnd(sender)
    	elseif _type == TOUCH_EVENT_CANCELED then
    		sender.isHuitan = false 
    		sender.movex = nil
    	end
    end)
end

function UICity:guideBgMove(pos)
	
	g_city_activity:zoomChargeArea()
	for i,v in ipairs(self.Image_bgs) do
		local moveBy = cc.MoveTo:create(0.3,cc.p(pos[i],-200))
		v:runAction(moveBy)
	end
end

function UICity:bgMove(sender)
	if  g_manager:find("UIGuildTask") then
		return 
	end
	local touchPosTemp = sender:getTouchMovePosition()
	local xTemp = touchPosTemp.x -  sender.lastPos.x
	if not self.fisrtTouch and math.abs(xTemp) < 10 then
		return
	end

	self.fisrtTouch = true
	local lastPosx = sender.lastPos.x
	
	local touchPos = sender:getTouchMovePosition()
	local movex = touchPos.x - lastPosx
	
	
	sender.lastPos = touchPos

	local needHuiTan = false
	for i,v in ipairs(self.Image_bgs) do
		-- print("PositionX",v:getPositionX(),i,"PositionY",v:getPositionY())
		if v:getPositionX() >= self.moveXMax[i] and movex > 0 then
			needHuiTan = true
		elseif v:getPositionX() <= self.moveXMin[i] and movex < 0 then
			needHuiTan = true
		end
	end
	if needHuiTan and not sender.isHuitan then
		sender.isHuitan = true
		local delayMovex = 30
		--回弹距离
		if movex < 0 then
			delayMovex = delayMovex
		else
			delayMovex = delayMovex*-1
		end
		for i,v in ipairs(self.Image_bgs) do
			delayMovex = delayMovex*self.moveSpeedParm[i]
			if v:getPositionX() + delayMovex >= self.moveXMax[i] then
				delayMovex = self.moveXMax[i] - v:getPositionX()
			end

			if v:getPositionX() + delayMovex <= self.moveXMin[i] then
				delayMovex = self.moveXMin[i] - v:getPositionX()
			end
			--回弹时间
			local moveBy = cc.MoveBy:create(0.3,cc.p(delayMovex,0))
			print("return",moveBy)
			v:runAction(moveBy)
		end

		return
	end
	if sender.isHuitan then
	
		return
	end
	for i,v in ipairs(self.Image_bgs) do
		movex = movex*self.moveSpeedParm[i]
		if v:getPositionX() + movex >= self.moveXMax[i] then
			movex = self.moveXMax[i] - v:getPositionX()
		end

		if v:getPositionX() + movex <= self.moveXMin[i] then
			movex = self.moveXMin[i] - v:getPositionX()
		end
		v:setPositionX(v:getPositionX() + movex)
		sender.movex = movex
	end

end

function UICity:runButton(name)
	local btn = g_seekWidgetByName(self._root,name)
	
	local mun = btn:convertToWorldSpace(cc.p(btn:getContentSize().width/2,btn:getContentSize().height/2))
	dump(mun)
	for i,v in ipairs(self.Image_bgs) do
		local moveBy = cc.MoveBy:create(0.3,mun)
		v:runAction(moveBy)
	end
end

function UICity:runActionRotation(sender,move)
	sender.isHuitan = false
	if not sender.movex then
		return
	end
	if sender.isHuitan then
		return
	end

	local delayMovex = move or 30
	print("惯性距离")
	dump(delayMovex)
	if sender.movex > 0 then
		delayMovex = delayMovex
	else
		delayMovex = delayMovex*-1
	end

	for i,v in ipairs(self.Image_bgs) do
		if v:getPositionX() >= self.moveXMax[i] and sender.movex > 0 then
			return
		elseif v:getPositionX() <= self.moveXMin[i] and sender.movex < 0 then
			return
		end
	end

	for i,v in ipairs(self.Image_bgs) do
		delayMovex = delayMovex*self.moveSpeedParm[i]
		if v:getPositionX() + delayMovex >= self.moveXMax[i] then
			delayMovex = self.moveXMax[i] - v:getPositionX()
		end

		if v:getPositionX() + delayMovex <= self.moveXMin[i] then
			delayMovex = self.moveXMin[i] - v:getPositionX()
		end
		--"惯性时间")

		local moveBy = cc.MoveBy:create(0.3,cc.p(delayMovex,0))
		v:runAction(moveBy)
	end
	sender.movex = nil
	if move and g_manager:find("UIGuildTask") then
		g_manager:find("UIGuildTask"):drawLearnUI()
	end	
end

function UICity:bgTouchEnd(sender)
	self:runActionRotation(sender)
	sender.ro = nil
	self.fisrtTouch = false
end


function UICity:touchBtnFunc(sender)
	if sender.data.Type == 1 then
		-- for i,v in ipairs(self.) do
		-- 	print(i,v)
		-- end
	end
	local opend = false
	if ResonanceCache.isOpend() or sender.data.u_OpenParms[1] <= g_player.lv then
		opend = true
	end

	g_manager:find("UIMainHome"):removeGuildWeek()

	if #sender.data.u_OpenParms == 3   then
		if sender.data.u_OpenParms[1] <= g_player.lv or (sender.data.u_OpenParms[2] <= g_player.lv and sender.data.u_OpenParms[3] <= g_player.worldLv) then
		else
			g_openTips(string.format( g_getStrById(2791),sender.data.u_OpenParms[2],sender.data.u_OpenParms[3],sender.data.u_OpenParms[1] ))
			return 
		end
	end
	if #sender.data.u_OpenParms == 1 and (sender.data.u_OpenParms[1] > g_player.lv and sender.data.s_UiName ~= 'UIResonance') or (sender.data.s_UiName == 'UIResonance' and not opend) then
		g_showTipsById(7,sender.data.u_OpenParms[1])
		sender:setScale(1)
	elseif #sender.data.u_OpenParms == 2 and (sender.data.u_OpenParms[1] > g_player.lv and sender.data.s_UiName ~= 'UIResonance') or (sender.data.s_UiName == 'UIResonance' and not opend) then
			g_showTipsById(7,sender.data.u_OpenParms[1])
			sender:setScale(1)
	else

		-- if FightCache.battleData[GameConst.FIGHT_TYPE_2000] and sender.data.s_UiName == "UITower" then
		-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2000) then
		-- 		return
		-- 	end
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2})
		-- 	return
		-- end	
		-- if FightCache.battleData[GameConst.FIGHT_TYPE_2001] and sender.data.s_UiName == "UITower" then
		-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2001) then
		-- 		return
		-- 	end
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 1})
		-- 	return
		-- end
		-- if FightCache.battleData[GameConst.FIGHT_TYPE_2002] and sender.data.s_UiName == "UITower" then
		-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2002) then
		-- 		return
		-- 	end
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2002,line_type = 1})
		-- 	return
		-- end

		-- if FightCache.battleData[GameConst.FIGHT_TYPE_5000] and sender.data.s_UiName == "UIArena" then
		-- 	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_5000) then
		-- 		return
		-- 	end
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_5000,line_type = 1})
		-- 	return
		-- end
		
		if sender.data.s_UiName == "UIArena" then
			if ArenaHighCache.stage ~= 0 and g_player.lv > 7 then
				g_openDlgWithName("UIArenaMain",DlgManager._ui,{selectPage = 2}) 
				return 
			end
		end
		-- if g_mang then
		-- 	-- body
		-- end
		if sender.data.s_UiName == "UIResonance" then
			if #HeroCache.heroInfo < 6 then
				return g_showTipsById(1635)
			end
			if g_manager:find("UIGuildTask") and g_tab("TAB_Guide",g_learn_id).Type == 12 then
				g_checkNeedGuildTask(true)
			end
		end

		if  sender.data.s_UiName == "UIShop" then--商店
				AudioUtils.playEffect('click')
        elseif  sender.data.s_UiName == "UITower" then--无限之塔
				AudioUtils.playEffect('click')
	    elseif  sender.data.s_UiName == "UIShopCentre" then--商城
				AudioUtils.playEffect('click')		
	    elseif  sender.data.s_UiName == "UICall" then--召唤
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIHighCall" then--次元召唤
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIBackOff" then--时空转换
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIResearch" then--研究所
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIEquip" then--工坊
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIResonance" then--共鸣塔
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UISeverFightMain" then--武斗大会
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIIsland" then--遗迹岛
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UILucky" then--寻宝
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UISupport" then--应援
				AudioUtils.playEffect('click')
		elseif  sender.data.s_UiName == "UIArena" then--格斗道场
				AudioUtils.playEffect('click')
		end
		
		if sender.data.s_UiName == "UITower" then
			if  g_player.lv >= g_tab("TAB_GlobleValue",10356,"Value") then
				g_openDlgWithName("UITowerChoice",DlgManager._ui)
			else	
				if (g_player.tower_process >= g_tab("TAB_GlobleValue",10146,"Value") or g_player.lv >=g_tab("TAB_GlobleValue",10356,"Value") ) and not g_is_ios_check then
					g_openDlgWithName("UITowerChoice",DlgManager._ui)
				else
					g_openDlgWithName(sender.data.s_UiName,DlgManager._ui)	
				end
			end	
		else
			
			if GAME_NAME == "xiyou" then
				if sender:getName() == "Button_resolve" then
					g_openDlgWithName(sender.data.s_UiName,DlgManager._ui,{_type = 2})
				elseif sender:getName() == "Button_guild" then
					if GuildCache.myGuildData.id == 0 or not GuildCache.myGuildData.id then
						g_openDlgWithName("UIGuildCreate",DlgManager._view)
					else
						NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
						g_openDlgWithName("UIGuildHall",DlgManager._view)
					end
				else
					g_openDlgWithName(sender.data.s_UiName,DlgManager._ui)
				end
			else
				g_openDlgWithName(sender.data.s_UiName,DlgManager._ui)
			end
		end
		
	end
end


function UICity:updateShowOpenLv()
	for i,v in ipairs(self.btnFuncs) do
		
	end
end

function UICity:noticeAdvbuff()
	-- print('noticeAdvbuff')
	local Button_buff = g_seekWidgetByName(self.Panel_adv_buff, 'Button_buff', handler(self, self.showAdvenSelect))
	local Image_buff_touch = g_seekWidgetByName(self.Panel_adv_buff, 'Image_buff_touch', handler(self, self.showAdvenSelect))
	self.Text_buff = g_seekWidgetByName(self.Panel_adv_buff, 'Text_buff')
	if AdventureCache.trialSkill.advnoticetime then
	else
		AdventureCache.trialSkill.advnoticetime = 60 + g_now_time()
	end
	local str,senconds = g_getTimeLoadString(AdventureCache.trialSkill.advnoticetime)
	self.Text_buff:setString(g_getStrById(619)..str)
	self.Panel_adv_buff:show()
end

function UICity:update()
	if g_is_ios_check then
		return
	end
	if self.effectaddindex <= #self.effectaddlist then
		self:addEffect(self.effectaddlist[self.effectaddindex][1],self.effectaddlist[self.effectaddindex][2])
		self.effectaddindex = 1 + self.effectaddindex
	end
	-- self.effectaddlist = {
	-- 	{self.Panel_call_effect,27}
	-- 	{self.Panel_research_effect,29}
	-- 	{self.Panel_yun_effect,36}
	-- 	{self.Panel_mall_effect,30}
	-- 	{self.Panel_tower_effect,31}
	-- 	{self.Panel_towersp_effect,37}
	-- 	{self.Panel_back_effect,136}
	-- 	{self.Panel_trial_effect,137}
	-- }
	if AdventureCache.trialSkill.advnoticetime ~= nil then
		local leveTime = math.floor(AdventureCache.trialSkill.advnoticetime - g_now_time())
		local str, senconds = g_getTimeLoadString(leveTime)
		self.nodes.Text_buff:setString(string.format(g_getStrById(619), leveTime))
		if leveTime <= 0 then
			AdventureCache.setTrialSkills()
			AdventureCache.trialSkill.advnoticetime = nil
			self.Panel_adv_buff:hide()
			local skills = AdventureCache.trialSkill.skill
			local skillid
			if #skills == 1 then
				skillid = skills[1]
			else
				skillid = skills[math.random(#skills)]
			end
			AdventureCache.openData.skillids = {}
			table.insert(AdventureCache.openData.skillids, skillid)

			local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHOSESKILL_REQ()
			reader.skillids:append(skillid)
			NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHOSESKILL_REQ,reader)
			GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')

			local reader_ = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
			reader_.reset = 0
			reader_.ctype = AdventureCache.openData.ctype
			NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader_)

			AdventureCache.trialSkill.choosecooltime = g_now_time() + 10
			AdventureCache.trialSkill.skill = nil
		end
	end
end

function UICity:showAdvenSelect(sender)
	self.Panel_adv_buff:hide()
	AdventureCache.trialSkill.advnoticetime = nil
	if GameUserDefault.getString('adv_chooseskill'..g_player.id) == 'true' then
		g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = true, openline = true})
	else
		g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = true})
	end
end

function UICity:drawEffBattleIn()
	if not self.battlemap then
		self.battlemap = {
			{	panel = self.nodes.Panel_arena_fight_effect, --格斗道场
				ftype = {
					GameConst.FIGHT_TYPE_5000
				}
			},
			{	panel = self.nodes.Panel_tower_fight_effect, --无限之塔
				ftype = {
					GameConst.FIGHT_TYPE_2000,
					GameConst.FIGHT_TYPE_2001,
					GameConst.FIGHT_TYPE_2002,
					GameConst.FIGHT_TYPE_2011,
					GameConst.FIGHT_TYPE_2012,
					GameConst.FIGHT_TYPE_2013,
					GameConst.FIGHT_TYPE_2014,
					GameConst.FIGHT_TYPE_2015
				}
			},
			{	panel = self.nodes.Panel_violent_fight_effect, --武斗大会
				ftype = {
					GameConst.FIGHT_TYPE_5002,
					GameConst.FIGHT_TYPE_7001,
					GameConst.FIGHT_TYPE_13001,
					GameConst.FIGHT_TYPE_5004,
				}
			},
			{	panel = self.nodes.Panel_vestiges_fight_effect, --遗迹岛
				ftype = {
					-- GameConst.FIGHT_TYPE_9000,
					-- GameConst.FIGHT_TYPE_6001,
					-- GameConst.FIGHT_TYPE_12000,
					GameConst.FIGHT_TYPE_17000,
					GameConst.FIGHT_TYPE_19000,
					GameConst.FIGHT_TYPE_5006,
				}
			}
		}
	end
	for i,map in ipairs(self.battlemap) do
		local battlein = false
		for j,ftype in ipairs(map.ftype) do
			if FightCache.battleData[ftype] then
				if FightCache.battleData[ftype].otherData and( FightCache.battleData[ftype].otherData.syslink or FightCache.battleData[ftype].otherData.islookVideo) then
				else
					battlein = true
				end
				break
			end
		end
		if battlein then
			if #map.panel:getChildren() > 0 then
			else
				local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
				gameEffect:setPosition(map.panel:getContentSize().width/2, 0)
				gameEffect:addTo(map.panel)
				gameEffect:setAnimation(0,'animation',true)
			end
		else
			if g_is_ios_check then
				return
			end
			map.panel:removeAllChildren()
		end
	end
end

return UICity