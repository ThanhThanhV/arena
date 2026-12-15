local UISupremacyData = class("UISupremacyData",UIBase)

function UISupremacyData:onInit()
	self.csbPath = "res/ccs/UISupremacyData.csb"
    self:createNode()
    self.Panle_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_isNotOpenFight = false
    self.leftName = self._args.leftName
    self.rightName = self._args.rightName
	self.battleid = self._args.battleid
	self.instance = self._args.instance
	self.result = self._args.result
	self.uifrom = self._args.uifrom
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_video, handler(self, self.playVideo))
	if g_player.lv >= g_tab("TAB_OpenFunction",18,"GradeNum") then
		self.nodes.Button_video:show()
	else
		self.nodes.Button_video:hide()	
	end
	if not self.battleid and not self._args.battledata then
		self.nodes.Button_video:hide()
	end
    self.Text_atk_camp = g_seekWidgetByName(self._root,"Text_atk_camp"):setString(self.rightName)
    self.Text_def_camp = g_seekWidgetByName(self._root,"Text_def_camp"):setString(self.leftName)
    self.ListView_atk = g_seekWidgetByName(self._root,"ListView_atk")
    self.ListView_def = g_seekWidgetByName(self._root,"ListView_def")
    self.Button_now = g_seekWidgetByName(self._root,"Button_now",handler(self,self.chooseCure))
    self.Button_treatment = g_seekWidgetByName(self._root,"Button_treatment",handler(self,self.chooseHurt))
    self.Panel_item_left = g_seekWidgetByName(self._root,"Panel_item_left")
    self.Panel_item_right = g_seekWidgetByName(self._root,"Panel_item_right")
    self.btns = {}
    for i=1,3 do
    	local btn = g_seekWidgetByName(self._root,"Button_"..i,handler(self,self.changePage))
    	if #self._args.battledata < i then
    		btn:hide()
    	end
    	btn.index = i
    	table.insert(self.btns,btn)
    end
    g_seekWidgetByName(self._root,"Text_title_2")
    g_seekWidgetByName(self._root,"Text_title_1")
    g_seekWidgetByName(self._root,"Text_btn")
    g_seekWidgetByName(self._root,"Text_treatment")

	self.hurt_def = 0
	self.cure_def = 0
	self.hurt_atk = 0
	self.cure_atk = 0
	self.hurt_def_mvp = 0
	self.cure_def_mvp = 0
	self.hurt_atk_mvp = 0
	self.cure_atk_mvp = 0
    self:changePage(self.btns[1])
end

function UISupremacyData:changePage(sender)
	if self.selectPage == sender.index then
		return
	end
	for i,v in ipairs(self.btns) do
		if i == sender.index then
			v:setBright(false)
		else
			v:setBright(true)
		end
	end
	self.fightData = self._args.battledata[sender.index].notes
	self.selectPage = sender.index
	self.chooseType = 1
	self:updateListView(self.chooseType)
end

function UISupremacyData:playVideo()
	if self.battleid then
		if self._args.crossmsg then
			g_fightVideo({battleid = self.battleid, instance = self.instance})
		else
			g_fightVideo(self.battleid)
		end
	elseif self._args.battledata then
		g_openDlgWithName("UIFight",DlgManager._ui,{
			battleData = self._args.battledata[self.selectPage], 
			otherdata = self._args.otherdata, 
			uifrom = {
				_cname = 'UISupremacyData',
				_args = self._args
			}},
			99999
		)
	end
	g_closeDlgWithName('UISupremacyData')
    g_manager:cleanUp(DlgManager._window)
    g_main_home_title = g_openDlgWithName("UIMainHomeTitle")
	g_main_home = g_openDlgWithName("UIMainHome")
	g_main_chat = g_openDlgWithName("UIMainHomeChat")
end

function UISupremacyData:openHero(sender)
	if self.uifrom  then
		return 
	end
	if sender.data.position then
		g_showTipsById(777)
		return 
	end
	local line = g_player.lineups[32][1]
	
	for i,v in ipairs(line.heroid) do
		if v~=0 then
			local data = HeroCache.getHeroInfo(v)
			if sender.data.configid == data.configid then
				g_openDlgWithName("UISpaceHeroMessage",DlgManager._tips,{heroData = data})
				break
			end
		end
	end
	-- 
end

function UISupremacyData:updateListView(_type)
	self.ListView_atk:removeAllItems()
	self.ListView_def:removeAllItems()
	if _type == 1 then
		table.sort( self.fightData,function(a,b)
			if a.hurt ~= b.hurt then
				return a.hurt >b.hurt
			end
			if a.configid ~= b.configid then
				return a.configid >b.configid
			end
			if a.wtype ~= b.wtype then
				return a.wtype < b.wtype
			end
		end )
	else
		table.sort( self.fightData,function(a,b)
			if a.cure ~= b.cure then
				return a.cure >b.cure
			end
			if a.configid ~= b.configid then
				return a.configid >b.configid
			end
			if a.wtype ~= b.wtype then
				return a.wtype < b.wtype
			end
		end )	
	end
	self.hurt_def = 0
	self.cure_def = 0
	self.hurt_atk = 0
	self.cure_atk = 0
	self.hurt_def_mvp = 0
	self.cure_def_mvp = 0
	self.hurt_atk_mvp = 0
	self.cure_atk_mvp = 0
	local max_def_hurt = 0
	local max_def_cure = 0
	local max_atk_hurt = 0
	local max_atk_cure = 0

	local max_atk_score = 0
	local max_def_score = 0
	for i,v in ipairs(self.fightData) do
    	if v.atk == 1 then
    		self.hurt_def = self.hurt_def + v.hurt
    		self.cure_def = self.cure_def + v.cure
    		if v.hurt >= max_def_hurt then
    			max_def_hurt = v.hurt
    			self.hurt_def_mvp = i
    		end
    		if v.cure >= max_def_cure then
    			max_def_cure = v.cure
    			self.cure_def_mvp = i
    		end

    		if v.hurt + v.cure >= max_atk_score then
    			max_atk_score = v.hurt + v.cure
    			self.score_atk_mvp = i
    		end
    	else
    		self.hurt_atk = self.hurt_atk + v.hurt
    		self.cure_atk = self.cure_atk + v.cure
    		if v.hurt >= max_atk_hurt then
    			max_atk_hurt = v.hurt
    			self.hurt_atk_mvp = i
    		end
    		if v.cure >= max_atk_cure then
    			max_atk_cure = v.cure
    			self.cure_atk_mvp = i
    		end

			if v.hurt + v.cure >= max_def_score then
    			max_def_score = v.hurt + v.cure
    			self.score_def_mvp = i
    		end

    	end
    end
    local max_hurt = math.max(max_atk_hurt, max_def_hurt)
    local max_cure = math.max(max_atk_cure, max_def_cure)
    if GAME_NAME == "xiyou" then
    	self.Image_result_my = g_seekWidgetByName(self._root,"Image_result_my")
    	self.Image_result_other = g_seekWidgetByName(self._root,"Image_result_other")
    	print("self.result",self.result)
    	if self.result == 1 then
    		self.Image_result_my:loadTexture("ui_fightdata_1.png",1)
    		self.Image_result_other:loadTexture("ui_fightdata_2",1)
    	else
    		self.Image_result_other:loadTexture("ui_fightdata_1.png",1)
    		self.Image_result_my:loadTexture("ui_fightdata_2.png",1)
    	end
    end
	
	for i,v in ipairs(self.fightData) do
		local star = v.star
		if star == 0 or not star then
			star = 2
		end
		local  item
		local Panel_hero = nil
		if GAME_NAME == "xiyou" then
			item = self.Panel_item_right:clone()
			Panel_hero = g_seekWidgetByName(item,"Panel_23_0")
		else
			if v.atk == 1 then
				item = self.Panel_item_left:clone()
				Panel_hero = g_seekWidgetByName(item,"Panel_23")

				local Image_result = g_seekWidgetByName(item,"Image_result"):hide()
				if self.result == 1 then
					Image_result:show()
				end
			else
				item = self.Panel_item_right:clone()
				Panel_hero = g_seekWidgetByName(item,"Panel_23_0")
				local Image_result = g_seekWidgetByName(item,"Image_result"):hide()
				if self.result == 0 then
					Image_result:show()
				end
			end
		end
		-- local nitem = G_ItemAll:icon({configid = v.configid,netData = {star = v.star}})
		-- Panel_hero:addChild(nitem)
		local Text_treat_num = g_seekWidgetByName(item,"Text_treat_num")
		local LoadingBar_treat = g_seekWidgetByName(item,"LoadingBar_treat")
		local Image_mvp = g_seekWidgetByName(item,"Image_mvp"):hide()
		print("v.configid",v.configid,v.position,v.wtype)
		local nItem = nil
		if self._args.isShowMosEx and v.wtype == 4 then
			local localData = table.clone(g_tab("TAB_MonsterEX",v.configid))
				
			v.star = localData.InitialStar
			nItem = G_ItemAll:icon({configid = v.configid, netData = v, tabdata = {localData = localData, _type = 2}})
		elseif v.wtype == 4 then
			local localData = table.clone(g_tab("TAB_Monster",v.configid))
			if not localData then
				localData = table.clone(g_tab("TAB_MonsterEX",v.configid))
			end	
			v.star = localData.InitialStar
			nItem = G_ItemAll:icon({configid = v.configid, netData = v, tabdata = {localData = localData, _type = 2}})
		
		else
			nItem = G_ItemAll:icon({configid = v.configid,netData = v})
		end
		Panel_hero:addChild(nItem)
		Panel_hero.data = v
		UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.openHero))
		local percent = 0
		
		if _type == 1 then
			Text_treat_num:setString(v.hurt)
			if v.atk == 1 then
				percent = v.hurt/max_hurt
				if GAME_NAME == "xiyou" then
					if i == self.score_def_mvp and v.hurt ~= 0 then
						Image_mvp:show()
					end
				else
					if i == self.hurt_def_mvp and v.hurt ~= 0 then
						Image_mvp:show()
					end
				end
			else
				percent = v.hurt/max_hurt

				if GAME_NAME == "xiyou" then
					if i == self.score_atk_mvp and v.hurt ~= 0 then
						Image_mvp:show()
					end
				else
					if  i == self.hurt_atk_mvp and v.hurt ~= 0 then
						Image_mvp:show()
					end
				end
			end
			self.Button_now:setBright(true)
			self.Button_treatment:setBright(false)
		else
			Text_treat_num:setString(v.cure)
			if v.atk == 1 then
				percent = v.cure/max_cure
				if i == self.cure_def_mvp and v.cure ~= 0 then
					Image_mvp:show()
				end
			else
				percent = v.cure/max_cure
				if i == self.cure_atk_mvp and v.cure ~= 0 then
					Image_mvp:show()
				end
			end
			self.Button_now:setBright(false)
			self.Button_treatment:setBright(true)
		end 
		LoadingBar_treat:setPercent(0)
		self:loadingBarAction(LoadingBar_treat,percent*100)

		if GAME_NAME == "xiyou" then
			local Text_hp_num = g_seekWidgetByName(item,"Text_hp_num")
			local LoadingBar_hp = g_seekWidgetByName(item,"LoadingBar_hp")

			Text_hp_num:setString(v.cure)
			if v.position <= 9 then
				percent = v.cure/self.cure_def
				if i == self.cure_def_mvp and v.cure ~= 0 then
					Image_mvp:show()
				end
			else
				percent = v.cure/self.cure_atk
				if i == self.cure_atk_mvp and v.cure ~= 0 then
					Image_mvp:show()
				end
			end
			LoadingBar_hp:setPercent(0)
			self:loadingBarAction(LoadingBar_hp,percent*100)

		end
		if v.atk == 1 then
			self.ListView_atk:pushBackCustomItem(item)
		else
			self.ListView_def:pushBackCustomItem(item)
		end
	end
end

function UISupremacyData:chooseHurt()
	self.chooseType = 1
	
	self:updateListView(self.chooseType)
end

function UISupremacyData:chooseCure()
	self.chooseType = 2
	
	self:updateListView(self.chooseType)
end

function UISupremacyData:loadingBarAction(loading,percent)
	local lastPercent = loading:getPercent()
	local op = (lastPercent - percent)/20
	local seqs = {}
	for i=1,20 do
		local delay = cc.DelayTime:create(0.02)
		local cal = cc.CallFunc:create(function ()
			loading:setPercent(lastPercent - op*i)
		end)
		table.insert(seqs,delay)
		table.insert(seqs,cal)
	end
	local seq = cc.Sequence:create(seqs)
	loading:runAction(seq)
end

return UISupremacyData


