local UIResearch = class("UIResearch",UIBase)

function UIResearch:onInit()
	self.csbPath = 'res/ccs/UIResearch.csb'
	self:createNode()

	if GAME_NAME == "xiyou" then
		g_manager:find('UIMainHome'):hide()

		g_setString(self.nodes.Text_coins_num_3,ItemCache.getItemCount(1001))
		g_setString(self.nodes.Text_coins_num_2,ItemCache.getItemCount(8015))
		g_setString(self.nodes.Text_coins_num_1,ItemCache.getItemCount(8005))
		self.nodes.Button_coins_add_3.configid = 1001
		self.nodes.Button_coins_add_2.configid = 8015
		self.nodes.Button_coins_add_1.configid = 8005
		self:addTouchEventListenerWithType(self.nodes.Button_coins_add_3,handler(self,self.showAddWay))
		self:addTouchEventListenerWithType(self.nodes.Button_coins_add_2,handler(self,self.showAddWay))
		self:addTouchEventListenerWithType(self.nodes.Button_coins_add_1,handler(self,self.showAddWay))

	end

	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.closeUI))

	self.jumpHeroData = self._args
	dump(self._args)
	print("==============",#self.jumpHeroData)

	self:addTouchEventListenerWithType(self.nodes.Button_awake,handler(self,self.choosePage), nil, 1.0)
	self.nodes.Button_awake._type = 1
	self:addTouchEventListenerWithType(self.nodes.Button_sendback,handler(self,self.choosePage), nil, 1.0)
	self.nodes.Button_sendback._type = 2

	self:addTouchEventListenerWithType(self.nodes.Button_send,handler(self,self.sendBack))
	self:addTouchEventListenerWithType(self.nodes.Button_fastput,handler(self,self.sendAll))
	self:addTouchEventListenerWithType(self.nodes.Button_put,handler(self,self.fastput))
	self:addTouchEventListenerWithType(self.nodes.Button_shop,handler(self,self.shop))

	self:addTouchEventListenerWithType(self.nodes.Button_compose,handler(self,self.compose))
	self:addTouchEventListenerWithType(self.nodes.Button_lookfor,handler(self,self.backReward))
	self:addTouchEventListenerWithType(self.nodes.Button_look,handler(self,self.look))
	self:addTouchEventListenerWithType(self.nodes.Button_question,handler(self,self.rule))
	self:addTouchEventListenerWithType(self.nodes.Button_tips,handler(self,self.tipshow))
	self.starUpNeedHeros = {}
	self.starUpNeedHeros[1] = {}
	self.starUpNeedHeros[2] = {}
	self.starUpNeedHeros[3] = {}
	self.starUpNeedHeros[4] = {}

	self.Panel_hero_material = {
		self.nodes.Panel_hero_main,
		self.nodes.Panel_hero_material_1,
		self.nodes.Panel_hero_material_2,
		self.nodes.Panel_hero_material_3
	}

	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.Text_heroname = g_seekWidgetByName(self.Image_title,"Text_heroname")
	self.Panel_main_star_high = g_seekWidgetByName(self.Image_title,"Panel_main_star_high")
	self.Panel_main_star = g_seekWidgetByName(self.Image_title,"Panel_main_star")
	self.Panel_hero_show = g_seekWidgetByName(self.nodes.Panel_compose,"Panel_hero_show")
	self.Panel_fly_effect = g_seekWidgetByName(self._root,"Panel_fly_effect")
	self.isJump = false
    if GameUserDefault.getString(g_player.id.."researchAction") ~= "" and GameUserDefault.getString(g_player.id.."researchAction") == "1" then
        self.isJump = true
    end
	self.CheckBox_jump = g_seekWidgetByName(self._root,"CheckBox_jump",handler(self,self.jumpAction))
	self.CheckBox_jump:setSelected(self.isJump)

	local effect  = GameEffect.createEffect(self,4,113,nil,nil,false,false)
    effect:addTo(self.Panel_fly_effect)
    effect:setPosition(self.Panel_fly_effect:getContentSize().width/2,-self.Panel_fly_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",true)

	self.Button_types = {}
	for i=1,7 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectRaceTypeFunc))
		self.Button_types[i].raceType = i
		self.Button_types[i].Image_select = g_seekWidgetByName(self.Button_types[i],"Image_select")
	end
	if not g_racetype_seven_open() then
		self.Button_types[7]:hide()
	end
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self.newSendHero = {}
	local _type = self._args._type or 1
	if GAME_NAME == "xiyou" then
		_type = self._args._type or 1
		if _type == 1 then
			self.nodes.Panel_money:hide()
		end
	end

	self.nodes.Text_hero_num_now:setString(string.format(g_getStrById(1388),0,15))
	
	if self.jumpHeroData.configid then
		self:choosePage({_type = _type,jumpHero = self.jumpHeroData})
	else
		if g_is_ios_check then
			_type = 2
			self:choosePage({_type = _type})
		else
			self:choosePage({_type = _type})	
		end
		
	end
	
end

function UIResearch:showAddWay(sender)
	g_showItemNotEnough(sender.configid)
end

function UIResearch:addGroupsPoint()
	for i=1,7 do
		if self.selectRaceTypeHero ~= i then
			self:addReddot(self.__cname,self.Button_types[i], -12, -10, HeroCache.reddotRaceReseach, 1, i)
		else
			self:remReddot(self.Button_types[i])
		end
	end
	self:showReddot()
end

function UIResearch:remGroupsPoint()
	for i=1,6 do
		self:remReddot(self.Button_types[i])
	end
end

function UIResearch:jumpAction()
    self.isJump = not self.isJump

    if self.isJump then
        GameUserDefault.setString(g_player.id.."researchAction","1")
    else
        GameUserDefault.setString(g_player.id.."researchAction","0")    
    end
end
function UIResearch:sendEff()
	self.Panel_fly_effect:removeAllChildren()
	self.sending = true
	local effect  = GameEffect.createEffect(self,4,113,nil,function(  )
		if self.isAll then
			self:auto()
			local reader = hero_pb.MSG_HERO_RESOLVE_REQ()
			local hightStar = false
			for i,v in ipairs(self.newSendHero) do
				if v.configid then
					
					reader.heroid:append(v.id)
				end
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
		else
			local reader = hero_pb.MSG_HERO_RESOLVE_REQ()
			local hightStar = false
			for i,v in ipairs(self.backId) do
				if v.configid then
					
					reader.heroid:append(v.id)
				end
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
		end
		self.sending = nil
		local effect  = GameEffect.createEffect(self,4,113,nil,nil,false,false)
		effect:addTo(self.Panel_fly_effect)
		effect:setPosition(self.Panel_fly_effect:getContentSize().width/2,-self.Panel_fly_effect:getContentSize().height/2)
		effect.effect:setAnimation(0,"animation",true)

	end,true,false)
    effect:addTo(self.Panel_fly_effect)
    effect:setPosition(self.Panel_fly_effect:getContentSize().width/2,-self.Panel_fly_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation1",false)
end

function UIResearch:selectRaceTypeFunc(sender)
	if sender.raceType == self.selectRaceTypeHero then
		return
	end
	self.selectItem = nil
	for i,v in ipairs(self.Button_types) do
		if sender.raceType == v.raceType then
			-- print("====",sender.raceType,v.raceType)
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	self.selectRaceTypeHero = sender.raceType
	if self.page == 1 then
		self:drawCompose()
	else
		self:drawsendBack()
	end
end

function UIResearch:choosePage( sender )
	self.page = sender._type
	self.selectRaceTypeHero = self.selectRaceTypeHero or 6
	for i,v in ipairs(self.Button_types) do
		if self.selectRaceTypeHero == v.raceType then
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	-- self.nodes.ListView_hero_star:removeAllChildren()
	-- self.nodes.ListView_back_hero:removeAllChildren()
	-- self:stopAllActions()
	g_loadTextureByCode(self.nodes.Image_research_bg,"res/images/UIResearch/research_bg_"..sender._type..".png",self)
	if sender._type == 1 then
		self.backId = {}
		self.selectItem = nil
		self.nodes.Panel_sendback:hide()
		self.nodes.Panel_compose:show()
		self.nodes.Button_awake:setBright(false)
		self.nodes.Button_sendback:setBright(true)
		self.nodes.Text_awake:setColor(cc.c3b(113,49,11))
		self.nodes.Text_sendback:setColor(cc.c3b(242,226,176 ))
		dump(sender.jumpHero)
		if sender.jumpHero then
			self:drawCompose({jumpHero = sender.jumpHero})
		else
			self:drawCompose()
		end
	else
		self.nodes.Panel_sendback:show()
		self.nodes.Panel_compose:hide()
		self.nodes.Button_awake:setBright(true)
		self.nodes.Button_sendback:setBright(false)
		self.nodes.Text_awake:setColor(cc.c3b(242,226,176))
		self.nodes.Text_sendback:setColor(cc.c3b(113,49,11))
		self:drawsendBack()
	end
end

function UIResearch:auto( ... )
	self.magic = {}
	self.god = {}
	self.science = {}
	self.combat = {} -- 格斗
	self.devil = {} --魔
	for i,v in ipairs(HeroCache.heroInfo) do
		local hero = g_tab("TAB_Hero",v.configid)
		if v.star == 3 then
			if hero.HeroRace == 1 then
				table.insert(self.science,v)
			elseif hero.HeroRace == 2 then
				table.insert(self.magic,v)
			elseif hero.HeroRace == 3 then
				table.insert(self.combat,v)
			elseif hero.HeroRace == 4 then
				table.insert(self.god,v)
			elseif hero.HeroRace == 5 then
				table.insert(self.devil,v)
			end
		elseif v.star < 3 then
			table.insert(self.newSendHero,v)
		end
	end
	self.raceAutoNum = {
		10105,
		10106,
		10107,
		10108,
		10109
	}
	self:addHero(self.magic,2)
	self:addHero(self.god,4)
	self:addHero(self.science,1)
	self:addHero(self.combat,3)
	self:addHero(self.devil,5)

	-- return self.newHero
end

function UIResearch:addHero( data ,race)
	local num = g_tab("TAB_GlobleValue",self.raceAutoNum[race],"Value")
	if #data > num then
		for i,v in ipairs(data) do
			if i >num then
				table.insert(self.newSendHero,v)
			end
		end
	end
	-- dump(#self.newHero)
end

function UIResearch:rule( sender )
	g_openDlgWithName("UIRule",nil,{22})
end

function UIResearch:tipshow( sender )
	g_openDlgWithName("UIRule",nil,{23})
end

function UIResearch:sendAll( ... )
	if self.sending then
		return
	end
	self.isAll = true
	g_openDlgWithName("UIResearchSure",DlgManager._border,{auto = true})
end

function UIResearch:look( sender )
	local riseHero = table.clone(self.riseHero)
	local skinId = 0
	for i,v in pairs(SkinCache.skinList) do
		if g_tab("TAB_Skin",v.configid,"HeroId") == riseHero.StarID  then
			skinId = v.configid
		end
	end
	riseHero.skinid = skinId
	g_openDlgWithName("UIHeroMessage",nil,{heroData = riseHero})
end

function UIResearch:backReward( ... )
	local reward = {}
	local itemId = {}
	local backHeroNum = 0
	for i,v in ipairs(self.backId) do
		if v.configid then
			backHeroNum = backHeroNum + 1
		end
	end
	if backHeroNum <= 0 then
		g_showTipsById(1563)
		return
	else
		-- dump(self.backId)
		for i,v in ipairs(self.backId) do
			if v.configid then
			-- print("++++++++++==========configid",v.configid)
				for k,m in ipairs(LocalData.getElevateStarInfo(v.configid,v.star).u_Sacrifice) do
					local add = true
					for a,b in ipairs(reward) do
						if b.itemId == m[1] then
							add = false
							b.itemNum = b.itemNum + m[2]
						end
					end
					if add then
					 	local data = {}
					 	data.itemId = m[1]
					 	data.itemNum = m[2]
					 	table.insert(reward,data)
					end
				end
			end
		end
	end
	g_openDlgWithName("UIResearchReward",DlgManager._ui,{reward = reward})
end

function UIResearch:shop( ... )
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{2,nil,3})
end


function UIResearch:fastput( ... )
	if self.sending then
		return
	end
	-- self.backId = {}
	local isadded = false
	for i,v in ipairs(self.newHero) do
		if not UISureAgainUnloads:GcheckSureAgain({v.id}) and v.lock == 0 and v.star <= 3 then
			local backHeroNum = 0
			for k,m in ipairs(self.backId) do
				if m.configid then
					backHeroNum = backHeroNum + 1
				end
			end
			if backHeroNum == 15 then
				break
			end

			local add = true
			for k,m in ipairs(self.backId) do
				if m.id == v.id then
					add = false
				end
			end
			if add then
				local data = {}
				data.id = v.id
				data.configid = v.configid
				data.star = v.star
				-- data.lock = v.lock
				table.insert(self.backId,data)
				isadded = true
			end
		end
	end

	if not isadded then
		g_showTipsById(1704)
	elseif #self.backId <= 0 then
		g_showTipsById(1704)
	end
	-- dump(self.backId)
	if self.nodes.ListView_back_hero.cells then
		for i,v in ipairs(self.nodes.ListView_back_hero.cells) do
			self:delayFunc(function ()
				self:drawBack(v)
	   		end,0.02*i)
		end
	end
end

function UIResearch:cancel( ... )
	self.backId = {}
	for i,v in ipairs(self.nodes.ListView_back_hero.cells) do
		self:drawBack(v)
	end
end

function UIResearch:drawsendBack( ... )
	self:stopAllActions()
	self.nodes.ListView_back_hero:removeAllChildren()

	self.newHero = {}
	self.backId = {}
	if self.selectRaceTypeHero == 6 then
		for i,v in ipairs(HeroCache.heroInfo) do
			if v.star <= 6 then
				table.insert(self.newHero,v)
			end
		end
	else
		for i,v in ipairs(HeroCache.heroInfo) do
			if v.star <= 6 and self.selectRaceTypeHero == g_tab("TAB_Hero",v.configid,"HeroRace") then
				table.insert(self.newHero,v)
			end
		end
	end
	local line = g_player.lineups[1][1]
	for i,v in ipairs(self.newHero) do
		local race = g_tab("TAB_Hero",v.configid,"HeroRace")
		v.race = race
		if v.race == 4 then
			v.race = 5
		elseif v.race == 5 then
			v.race = 4
		end
		if table.indexOf(line.heroid,v.id) then
			v.isLine = 1
		else
			v.isLine = 0
		end
	end
	table.sort(self.newHero, function (a,b)
		return g_sort_table_min(a,b,{"lock","isLine","star","lv","race","id"})
    end )
    -- g_createListViewItem(self,self.nodes.ListView_back_hero,5,self.newHero,self.nodes.Panel_hero_back,handler(self,self.drawBack))


	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_back_hero, -- 列表
	    num = 5, --每行多少列
	    datas = self.newHero, --所有数据
	    item = self.nodes.Panel_hero_back, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawBack), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self:remGroupsPoint()
    self.nodes.Text_send_hero:setString(string.format(g_getStrById(1391),#self.newHero))
end

function UIResearch:drawCompose( sender )
	self.coposeHero = {}
	self:stopAllActions()
	self.nodes.ListView_hero_star:removeAllChildren()
	for i,v in ipairs(g_tabSrc("TAB_ElevateStar")) do
		if (v.StarLevel == 4 or v.StarLevel == 5) and #v.u_Consume1[1] > 1 and not table.indexOf(ActivityCache.gethandbookData(),v.StarID) then
			if self.selectRaceTypeHero == 6 then
				local data = {}
				data.riseStar = v
				data.StarLevel = v.StarLevel
				data.haveNum,data.needNum = self:getRiseNum(v)
				if data.haveNum >= data.needNum then
					data.canUp = 1
				else
					data.canUp = 0
				end
				local race = g_tab("TAB_Hero",v.StarID,"HeroRace")
					if race == 7 then
						data.race = 7
					elseif race == 4 then
						data.race = 5
					elseif race == 5 then
						data.race = 4
					elseif race == 1 then
						data.race = 3
					elseif race == 2 then
						data.race = 2
					elseif race == 3 then
						data.race = 1
					end
				table.insert(self.coposeHero,data)
			else
				if self.selectRaceTypeHero == g_tab("TAB_Hero",v.StarID,"HeroRace") then
					local data = {}
					data.riseStar = v
					data.StarLevel = v.StarLevel
					data.haveNum,data.needNum = self:getRiseNum(v)
					if data.haveNum >= data.needNum then
						data.canUp = 1
					else
						data.canUp = 0
					end
					data.race = self.selectRaceTypeHero
					table.insert(self.coposeHero,data)
				end
			end
		end
	end
	table.sort(self.coposeHero, function (a,b)
		return g_sort_table_max(a,b,{"lock","canUp","StarLevel","race"})
    end )

	self.choose = 1
	dump(self.jumpHeroData)
	for i,v in ipairs(self.coposeHero) do
		-- print("+++++++++++",v.riseStar.StarID,v.riseStar.StarLevel)
		if sender and v.riseStar.StarID == sender.jumpHero.configid and v.riseStar.StarLevel == sender.jumpHero.star - 1 then
			self.choose = i
		end
	end
	if sender and #sender > 0 then
		print("-------+++++++++++++++",self.choose,sender.jumpHero.configid,sender.jumpHero.star - 1)
	end

	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_hero_star, -- 列表
		    num = 5, --每行多少列
		    datas = self.coposeHero, --所有数据
		    item = self.nodes.Panel_hero_item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateCompose), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
	self:addGroupsPoint()
	-- g_createListViewItem(self,self.nodes.ListView_hero_star,5,self.coposeHero,self.nodes.Panel_hero_item,handler(self,self.updateCompose))
	-- self:choosStarHero(self.nodes.ListView_hero_star.cells[1])
end

--改 全局 勿加self
function UIResearch:getRiseNum( data )
	local needNum = 1
	local haveNum = 0

	local ischoose = {}

	for i,v in ipairs(HeroCache.heroInfo) do
		if v.configid == data.StarID and v.star == data.StarLevel then
			haveNum = haveNum + 1
			table.insert(ischoose,v.id)
			break
		end
	end
	-- print("=-=-=-=-=-=-=-=haveNum",haveNum,0)
	
	for i,v in ipairs(data.u_Consume1) do
	 	needNum = needNum + v[3]
	 	local num = 0
	 	for k,m in ipairs(HeroCache.heroInfo) do
	 		if (v[1] == 0 and m.configid == data.StarID) and v[2] == m.star and num < v[3] then
	 			local add = true
	 			for idx,chooseId in ipairs(ischoose) do
	 				if chooseId == m.id then
	 					add = false
	 				end
	 			end
	 			if add then
		 			num = num + 1
		 			table.insert(ischoose,m.id)
		 		end
	 		elseif v[1] ~= 0 and v[1] == g_tab("TAB_Hero",m.configid,"HeroRace") and m.star == v[2] and num < v[3] then
	 			local add = true
	 			for idx,chooseId in ipairs(ischoose) do
	 				if chooseId == m.id then
	 					add = false
	 				end
	 			end
	 			if add then
		 			num = num + 1
		 			table.insert(ischoose,m.id)
		 		end
		 	elseif v[1] == -1 and v[2] == m.star and num < v[3] then
		 		local add = true
	 			for idx,chooseId in ipairs(ischoose) do
	 				if chooseId == m.id then
	 					add = false
	 				end
	 			end
	 			if add then
		 			num = num + 1
		 			table.insert(ischoose,m.id)
		 		end
		 	elseif v[1] == m.configid and v[2] == m.star and num < v[3] then
		 		local add = true
	 			for idx,chooseId in ipairs(ischoose) do
	 				if chooseId == m.id then
	 					add = false
	 				end
	 			end
	 			if add then
		 			num = num + 1
		 			table.insert(ischoose,m.id)
		 		end
	 		end
	 	end
	 	if num >= v[3] then
	 		haveNum = haveNum + v[3]
	 	else
	 		haveNum = haveNum + num
	 	end
	 	-- print("=-=-=-=-=-=-=-=haveNum",haveNum,i,v[1])
	end
	return haveNum,needNum
end

function UIResearch:drawBack( item )
	-- print("======",item.index,item.data.id)
	-- dump(item.data)
	if self.sending then
		return
	end
	if not item.data then
		return
	end
	if not item.nitem  then
		-- item.nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
		item.nitem = self.nodes.Panel_heroitem:clone()
		item.nitem.Panel_effect_quality_box = g_seekWidgetByName(item.nitem,"Panel_effect_quality_box")
		item.nitem.Panel_effect_quality = g_seekWidgetByName(item.nitem,"Panel_effect_quality")
		item.nitem.Image_line = g_seekWidgetByName(item.nitem,"Image_line"):hide()
		item.nitem.Text_lv  = g_seekWidgetByName(item.nitem,"Text_lv")
		item.nitem.Image_icon  = g_seekWidgetByName(item.nitem,"Image_icon")
		item.nitem.Panel_star  = g_seekWidgetByName(item.nitem,"Panel_star")
		item.nitem.Panel_star_high  = g_seekWidgetByName(item.nitem,"Panel_star_high")
		item.nitem.Image_race_type  = g_seekWidgetByName(item.nitem,"Image_race_type")
		item.nitem.Image_bg  = g_seekWidgetByName(item.nitem,"Image_bg")
		item.nitem.Text_star_lv = g_seekWidgetByName(item.nitem,"Text_star_lv")
		item.nitem.Image_selected = g_seekWidgetByName(item.nitem,"Image_selected")
		item.nitem.Text_god_equip_quality = g_seekWidgetByName(item.nitem,"Text_god_equip_quality"):hide()
		item.nitem.Image_lock_0 = g_seekWidgetByName(item.nitem,"Image_lock_0"):hide()
		local localData = g_tab("TAB_Hero",item.data.configid)
		local baseInfo = LocalData.getHeroBaseInfo(item.data.configid,item.data.star)
		local Quality = baseInfo.Quality or 1
	    item.nitem.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
	    g_loadTextureByCode(item.nitem.Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
	    local star = item.data.star or localData.InitialStar
	    local advancelv = item.data.star or 0
	    star = star or 1
	    item.nitem.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
	    if ResonanceCache.isResonateHero(item.data.id) then
	        item.nitem.Text_lv:setColor(cc.c3b(30, 116, 202))
	    else
	        item.nitem.Text_lv:setColor(cc.c3b(255, 255, 255))
	    end

	    item.nitem.Text_lv:setString(item.data.lv)

	    if item.data.star then
	        g_setStar(item.nitem.Panel_star,item.nitem.Panel_star_high,item.data.star)
	    else
	        item.nitem.Text_star_lv:setString("")
	        item.nitem.Panel_star_high:hide()
	    end
	    item.nitem:setPosition(0,0)
		item:addChild(item.nitem)
	end
	local nitem = item.nitem
	local ischoose = false
	local chooseNum = 0
	for i,v in ipairs(self.backId) do
		if v.id == item.data.id then
			ischoose = true
		end
		if v.id then
			chooseNum = chooseNum + 1
		end
	end
	if ischoose then
		nitem.Image_selected:setVisible(true)
	else
		nitem.Image_selected:setVisible(false)
	end
-- print("-=-=-=-362",UISureAgainUnloads:GcheckSureAgain({item.data.id}),item.data.lock)
	if UISureAgainUnloads:GcheckSureAgain({item.data.id}) and nitem  then
		nitem.Image_lock_0:show()
	else
		nitem.Image_lock_0:hide()
	end
	if item.data.lock >= 1 and nitem  then
		nitem.Image_lock_0:show()
	end
	self:addTouchEventListenerWithType(item,handler(self,self.addBackID))
    self.nodes.Text_hero_num_now:setString(string.format(g_getStrById(1388),chooseNum,15))
end

function UIResearch:addBackID( sender )
	if sender.data.lock == 1 then
		g_showListTips(1724)
		return 
	end
	if sender.data.id == g_player.ready_prophet_heroid then
		g_showListTips(2029)
		return 
	end
	-- dump(sender.data)
	local funcdo = function()
		local add = true
		local heroNum = 0
		for i,v in ipairs(self.backId) do
			if v.id then
				if v.id == sender.data.id then
					self.backId[i] = {}
					add = false
				end
				heroNum = heroNum + 1
			end
		end
		if heroNum >= 15 then
			return
		end
		if add then
			local data = {}
			data.id = sender.data.id
			data.configid = sender.data.configid
			data.star = sender.data.star
			table.insert(self.backId,data)
		end
		-- dump(self.backId)
		for i,v in ipairs(self.nodes.ListView_back_hero.cells) do
			if v and v ~= "nil" and v.data.id == sender.data.id then
				self:drawBack(v)
			end
		end
	end
	if UISureAgainUnloads:GcheckSureAgain({sender.data.id}) then
		g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
			self.unloadId = sender.data.id
			funcdo()
		end})
	else
		funcdo()
	end
	
end

function UIResearch:updateCompose( item )
	-- dump(item.data)
	local Text_shards_num = g_seekWidgetByName(item,"Text_shards_num")
	local LoadingBar_shards = g_seekWidgetByName(item,"LoadingBar_shards")
	local nowStarData = item.data.riseStar
	
	Text_shards_num:setString(string.format(g_getStrById(1264),item.data.haveNum,item.data.needNum))
	LoadingBar_shards:setPercent(item.data.haveNum / item.data.needNum *100)

	local Panel_heroicon = g_seekWidgetByName(item,"Panel_heroicon")
	local netData = {star = nowStarData.StarLevel + 1}

	if not item.nitem  then
	-- local nitem = G_ItemAll:icon({configid = nowStarData.StarID,netData = netData})
		item.nitem = self.nodes.Panel_heroitem:clone()
		item.nitem.Panel_effect_quality_box = g_seekWidgetByName(item.nitem,"Panel_effect_quality_box")
		item.nitem.Panel_effect_quality = g_seekWidgetByName(item.nitem,"Panel_effect_quality")
		item.nitem.Image_line = g_seekWidgetByName(item.nitem,"Image_line"):hide()
		item.nitem.Text_lv  = g_seekWidgetByName(item.nitem,"Text_lv")
		item.nitem.Image_icon  = g_seekWidgetByName(item.nitem,"Image_icon")
		item.nitem.Panel_star  = g_seekWidgetByName(item.nitem,"Panel_star")
		item.nitem.Panel_star_high  = g_seekWidgetByName(item.nitem,"Panel_star_high")
		item.nitem.Image_race_type  = g_seekWidgetByName(item.nitem,"Image_race_type")
		item.nitem.Image_bg  = g_seekWidgetByName(item.nitem,"Image_bg")
		item.nitem.Text_star_lv = g_seekWidgetByName(item.nitem,"Text_star_lv")
		item.nitem.Image_selected = g_seekWidgetByName(item.nitem,"Image_selected")
		item.nitem.Text_god_equip_quality = g_seekWidgetByName(item.nitem,"Text_god_equip_quality"):hide()
		item.nitem.Image_lock_0 = g_seekWidgetByName(item.nitem,"Image_lock_0"):hide()
		local localData = g_tab("TAB_Hero",nowStarData.StarID)
		local baseInfo = LocalData.getHeroBaseInfo(nowStarData.StarID,nowStarData.StarLevel + 1)
		local Quality = baseInfo.Quality or 1
	    item.nitem.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
		local skinId = 0
		for i,v in pairs(SkinCache.skinList) do
			if g_tab("TAB_Skin",v.configid,"HeroId") == nowStarData.StarID  then
				-- skinId = v.configid
			end
		end
		if skinId > 0 then
            g_loadTextureByCode(item.nitem.Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..g_tab('TAB_Skin', skinId, 's_ModelId')..".png",self)
        else
			g_loadTextureByCode(item.nitem.Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
        end
		
	    local star = nowStarData.StarLevel + 1 or localData.InitialStar
	    local advancelv = nowStarData.StarLevel + 1 or 0
	    star = star or 1
	    item.nitem.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
	    if ResonanceCache.isResonateHero(item.data.id) then
	        item.nitem.Text_lv:setColor(cc.c3b(30, 116, 202))
	    else
	        item.nitem.Text_lv:setColor(cc.c3b(255, 255, 255))
	    end

	    item.nitem.Text_lv:setString(item.data.lv)

	    if nowStarData.StarLevel + 1 then
	        g_setStar(item.nitem.Panel_star,item.nitem.Panel_star_high,nowStarData.StarLevel + 1)
	    else
	        item.nitem.Text_star_lv:setString("")
	        item.nitem.Panel_star_high:hide()
	    end
	    item.nitem:setPosition(0,0)
		Panel_heroicon:addChild(item.nitem)
	end

	local nitem = item.nitem

	if self.riseHero and self.riseHero.StarID == nowStarData.StarID and self.riseHero.StarLevel == nowStarData.StarLevel then
		item.nitem.Image_selected:setVisible(true)
	else
		item.nitem.Image_selected:setVisible(false)
	end

	-- Panel_heroicon:addChild(nitem)
	-- item.nitem = nitem
	self:addTouchEventListenerWithType(item,handler(self,self.choosStarHero))

	if item.index == self.choose or item.index == 1 then
		self:choosStarHero(item)
	end

	self:addSingleReddot(item,-12,-10,function ( ... )
		return HeroCache.reddotReseach(nil,item.data.canUp)
	end)

end

function UIResearch:choosStarHero( sender )
	print("select--------",sender.data.riseStar.StarID,#self.coposeHero)
	self.starUpNeedHeros = {}
	self.starUpNeedHeros[1] = {}
	self.starUpNeedHeros[2] = {}
	self.starUpNeedHeros[3] = {}
	self.starUpNeedHeros[4] = {}
	self.riseHero = sender.data.riseStar
	self.riseHero.configid = sender.data.riseStar.StarID
	-- self.itemData = sender.data
	g_seekWidgetByName(sender.nitem,"Image_selected"):show()
	if self.selectItem and self.selectItem ~= "nil" and self.selectItem.nitem and self.selectItem ~= sender then
		g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
	end	
	self.selectItem = sender
	if self.jumpHeroData.configid and sender.index == self.choose then
		self.nodes.ListView_hero_star:jumpToPercentVertical((self.nodes.Panel_hero_item:getContentSize().height+40) * (math.ceil(sender.index / 5)-1) / self.nodes.ListView_hero_star:getInnerContainer():getContentSize().height * 100)
		self.jumpHeroData = {}
	end
	-- self.nodes.ListView_hero_star:jumpToPercentVertical((math.ceil(sender.index / 5) - 1) / math.ceil(#self.coposeHero / 5 ) * 100)
	self:drawStarHeroNum()
end

function UIResearch:playHeroSound()
	AudioUtils.stopEffect()
	local starMd = LocalData.getHeroBaseInfo(self.riseHero.StarID,self.riseHero.StarLevel)
	AudioUtils.playEffect('ui_'..g_tab('TAB_Hero', starMd.HeroId, 'Voice'), nil, true)
end

function UIResearch:drawStarHeroNum(second)
	local localHeroData = g_tab("TAB_Hero",self.riseHero.StarID)
	local moudledata = LocalData.getHeroBaseInfo(self.riseHero.StarID,self.riseHero.StarLevel)
	-- print("ooooooooooooooooooooooooooo",self.riseHero.StarID)
	self.riseHero.attribute = moudledata.u_Attribute
	g_setStar(self.Panel_main_star,self.Panel_main_star_high,self.riseHero.StarLevel+1)

	local hp
	local atk
	local def
	local speed
	for i,v in ipairs(moudledata.u_Attribute) do
	 	if v[1] == 18 then
	 		hp = v[2]
	 	elseif v[1] == 19 then
	 		atk = v[2]
	 	elseif v[1] == 20 then
	 		def = v[2]
	 	elseif v[1] == 21 then
	 		speed = v[2]
	 	end
	end

	self.nodes.Text_hero_lv:setString(string.format(g_getStrById(1476),LocalData.getHeroBaseInfo(self.riseHero.StarID,self.riseHero.StarLevel+1).Level))
	self.nodes.Text_cul_attacknumber:setString(atk)
	self.nodes.Text_lifenumber:setString(hp)
	self.nodes.Text_defensenumber:setString(def)
	self.nodes.Text_speednumber:setString(speed)
	self.nodes.Image_camp:loadTexture(self.raceImgs[localHeroData.HeroRace],1)

	-- g_loadTextureByCode(self.Image_hero_select, 'res/icon/HeroSee/herosee_'..moudledata.PictureID..'.png')
	self.Panel_hero_show:removeAllChildren()
	local modelid = g_tab("TAB_RoleModel",moudledata.RoleShapesID,"s_Modelid")
	if not modelid then
		print("-=-=-=-=-=-=因为StarModel没有ta,所以是这个",moudledata.RoleShapesID)
		modelid = 131011
	end

	for i,v in pairs(SkinCache.skinList) do
		if g_tab("TAB_Skin",v.configid,"HeroId") == self.riseHero.StarID then
			-- modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
		end
	end
	local effect = GameEffect.createEffect(self,0,modelid, nil, nil, false, true)
	if self.haveNoAllRes then
		return
	end
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_hero_show:getContentSize().width / 2, self.Panel_hero_show:getContentSize().height / 2))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero_show)
    if second then
    elseif self.notplay then
    	self.notplay = nil
    else
		self:playHeroSound()
	end
	for i,v in ipairs(self.Panel_hero_material) do
		local needData
		local Panel_hero = g_seekWidgetByName(v,"Panel_hero")
		local Text_heroname = g_seekWidgetByName(v,"Text_heroname")
		if i == 1 then
			local needNum = 1

			if second then
			else
				local sortHero = HeroCache.heroInfo
				table.sort( sortHero, function ( a,b )
					return a.lv > b.lv
				end )
				for k,m in ipairs(sortHero) do
					if m.configid == self.riseHero.StarID and #self.starUpNeedHeros[1] < needNum and self.riseHero.StarLevel == m.star then
						local data = {}
						data._type = 1
						data.id = m.id
						table.insert(self.starUpNeedHeros[1],data)
					end
				end
			end
			
			if #self.starUpNeedHeros[1] > 0 then
				self.mainHero = HeroCache.getHeroInfo(self.starUpNeedHeros[1][1].id)
			end

			local netData = {haveNum = #self.starUpNeedHeros[1],needNum = needNum}
			local skinId = 0
			for i,v in pairs(SkinCache.skinList) do
				if g_tab("TAB_Skin",v.configid,"HeroId") == self.riseHero.StarID then
					-- skinId = v.configid
				end
			end
			if skinId ~= 0 then
				netData.skinid = skinId
			end
			local nitem = G_ItemAll:icon({configid = self.riseHero.StarID,netData = netData})
			if #self.starUpNeedHeros[1] == 0 then
				nitem:setGray()
			else
				nitem:setdisGray()
			end
			
			g_setStar(nitem.Panel_star,nitem.Panel_star_high,self.riseHero.StarLevel)
			Panel_hero:removeAllChildren()
			Panel_hero:addChild(nitem)
			Panel_hero.needRace = 0
			Panel_hero.needStar = self.riseHero.StarLevel
			Panel_hero.needNum  = 1 
			self.Text_heroname:setString(localHeroData.s_Name)
			Text_heroname:setString(localHeroData.s_Name)  
-- u_Consume1 [1]阵营 [2]需要星级 [3]需要数量 [4]需要品质
		else
			needData = self.riseHero.u_Consume1[i-1]
			if needData and needData[1] then
				v:show()
				local needRace = needData[1]
				local needStar = needData[2]
				local needNum  = needData[3]
				local needQuality  = needData[4]
				g_setStar(Panel_expends_star,Panel_expends_star_high,needStar) 

				if second then
					-- print("=-=-=-=-=-==-=-=-=sender")
				else
					if needRace == 0 then
						for k,m in ipairs(HeroCache.heroInfo) do
							if m.configid == self.riseHero.StarID and m.lock == 0 and #self.starUpNeedHeros[i] < needNum and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) and m.star == needStar then
								local data = {}
								data._type = 1
								data.id = m.id
								table.insert(self.starUpNeedHeros[i],data)
							end
						end
					elseif needRace ~= -1 and needRace ~= 1  and needRace ~= 2 and needRace ~= 3 and needRace ~= 4 and needRace ~= 5 then
						local needConfigid = needRace
						for k,m in ipairs(HeroCache.heroInfo) do
							if m.configid == needConfigid and m.lock == 0 and #self.starUpNeedHeros[i] < needNum and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) and m.star == needStar then
								local data = {}
								data._type = 1
								data.id = m.id
								table.insert(self.starUpNeedHeros[i],data)
							end
						end
					end
				end
				
				local netData = {haveNum = 0,needNum = needNum}
				local skinId = 0
				for i,v in pairs(SkinCache.skinList) do
					if g_tab("TAB_Skin",v.configid,"HeroId") == self.riseHero.StarID then
						skinId = v.configid
					end
				end
				if skinId ~= 0 then
					netData.skinid = skinId
				end
				local nitem = G_ItemAll:icon({configid = self.riseHero.StarID,netData = netData})
				Panel_hero:removeAllChildren()
				Panel_hero:addChild(nitem)
				Panel_hero.needRace = needRace 
				Panel_hero.needStar = needStar 
				Panel_hero.needNum  = needNum 
				g_setStar(nitem.Panel_star,nitem.Panel_star_high,needStar)
				
				
				self:remReddot(Panel_hero)
				
				if needRace == -1 then --无限制
					g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_0.png",self)
					nitem.Image_race_type:loadTexture(self.raceImgs[6],1)
					Text_heroname:setString(needStar..g_getStrById(841))
					if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
						Text_heroname:setString(string.format(g_getStrById(841),needStar) )
					else
						Text_heroname:setString(needStar..g_getStrById(841))
					end
					
					if self.selectItem and self.selectItem.data and self.selectItem.data.canUp then
						self:addReddot(self.__cname,Panel_hero, -0, -0,HeroCache.reddotRaceHero, 1,{riseHero = self.riseHero,nowNum = #self.starUpNeedHeros[i],needNum = needNum})
						self:showReddot()
					end
					-- if second then
					-- 	-- print("=-=-=-=-=-==-=-=-=sender")
					-- else
					-- 	for k,m in ipairs(HeroCache.heroInfo) do
					-- 		if m.lock == 0 and #self.starUpNeedHeros[i] < needNum and m.star == needStar and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) then
					-- 			local data = {}
					-- 			data._type = 1
					-- 			data.id = m.id
					-- 			table.insert(self.starUpNeedHeros[i],data)
					-- 		end
					-- 	end
					-- end
				elseif needRace == 0 then --本体
					Text_heroname:setString(localHeroData.s_Name)
					for k,m in ipairs(HeroCache.heroInfo) do
						if second then
							-- print("=-=-=-=-=-==-=-=-=sender")
						else
							if m.configid == self.riseHero.StarID and m.lock == 0 and #self.starUpNeedHeros[i] < needNum and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) and m.star == needStar then
								local data = {}
								data._type = 1
								data.id = m.id
								table.insert(self.starUpNeedHeros[i],data)
							end
						end
					end
				elseif needRace == 1 or needRace == 2 or needRace == 3 or needRace == 4 or needRace == 5 then --指定阵营
					g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_0.png",self)
					nitem.Image_race_type:loadTexture(self.raceImgs[needRace],1)
					if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
						Text_heroname:setString(string.format(g_getStrById(841),needStar) )
					else
						Text_heroname:setString(needStar..g_getStrById(841))
					end
					if needStar == 3 then
						if second then
							-- print("=-=-=-=-=-==-=-=-=sender")
						else
							for k,m in ipairs(HeroCache.heroInfo) do
								if m.lock == 0 and #self.starUpNeedHeros[i] < needNum and g_tab("TAB_Hero", m.configid, 'HeroRace') == needRace and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) and m.star == needStar then
									local data = {}
									data._type = 1
									data.id = m.id
									table.insert(self.starUpNeedHeros[i],data)
								end
							end
						end
					else
						dump(self.selectItem)
						if self.selectItem and self.selectItem.data and self.selectItem.data.canUp then
							self:addReddot(self.__cname,Panel_hero, -0, -0,HeroCache.reddotRaceHero, 1,{riseHero = self.riseHero,nowNum = #self.starUpNeedHeros[i],needNum = needNum})
							self:showReddot()
						end
					end
					-- dump(self.selectItem.data)
				else --指定英雄
					local needConfigid = needRace
					local Icon = LocalData.getHeroBaseInfo(needConfigid,needStar).Icon
					g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_".. Icon ..".png",self)
					local race = g_tab("TAB_Hero",needConfigid,"HeroRace")
					nitem.Image_race_type:loadTexture(self.raceImgs[race],1)
					Text_heroname:setString(g_tab("TAB_Hero",needConfigid,"s_Name"))
					if second then
						-- print("=-=-=-=-=-==-=-=-=sender")
					else
						for k,m in ipairs(HeroCache.heroInfo) do
							if m.configid == needConfigid and m.lock == 0 and #self.starUpNeedHeros[i] < needNum and not self:heroIsInHaveTabsNoIndex(m.id) and (not UISureAgainUnloads:GcheckSureAgain({m.id})) and m.star == needStar then
								local data = {}
								data._type = 1
								data.id = m.id
								table.insert(self.starUpNeedHeros[i],data)
							end
						end
					end
				end

				local haveNum = #self.starUpNeedHeros[i]
				nitem.Image_bg:loadTexture("quality_bg_" .. needQuality .. ".png",1)
				nitem.Text_god_equip_quality:setString(string.format(g_getStrById(1264),haveNum,needNum))
				if haveNum == 0 then
					nitem:setGray()
				else
					nitem:setdisGray()
				end
			else
				v:hide()
			end
		end
		Panel_hero.index = i
		UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.touchStarUpSelect))
	end
end

function UIResearch:heroIsInHaveTabsNoIndex(id)
	for i,v in ipairs(self.starUpNeedHeros) do
		for k,m in ipairs(v) do
			if m._type == 1 then
				if m.id == id then
					return true
				end
			end
		end
	end
	return false
end

function UIResearch:setStarUpNeedHeros(datas)
	self.starUpNeedHeros = datas
end

function UIResearch:touchStarUpSelect(sender)
	-- dump(self.starUpNeedHeros)
	g_openDlgWithName("UIMyHeroUp",nil,{index = sender.index,needRace = sender.needRace,needStar = sender.needStar,needNum = sender.needNum,selectDatas = self.starUpNeedHeros,heroData =self.riseHero,from = "UIResearch"})
end

function UIResearch:compose()
	if not ItemCache.checkItemEnough(self.riseHero.u_Consume2) then
		print("道具不足11")
		g_showItemNotEnough(self.riseHero.u_Consume2)
		return
	end
	for i,v in ipairs(self.riseHero.u_Consume1) do
		if v[3] > #self.starUpNeedHeros[i+1] then
			print("道具不足22")
			g_showTipsById(271)
			-- g_showItemNotEnough(nowStarData.u_Consume2)
			return
		end
	end

	self.lastStarHeroData = table.clone(self.mainHero)
	local reader = hero_pb.MSG_HERO_UP_STAR_REQ()
	if self.mainHero then
		reader.hero_id = self.mainHero.id
	else
		g_showTipsById(271)
		return
	end
	for i,v in ipairs(self.starUpNeedHeros) do
		if #v ~= 0 and i ~= 1 then
			local cost = reader.cost:add() -- 数组中的元素是对象，用add来添加
			for k,m in ipairs(v) do
				local costdata = cost.costdata:add()
				costdata.ctype = m._type
				costdata.id = m.id
				
			end
		end
	end 
	-- printLog(reader)
	print("_+_+_+_+_+_+",self.mainHero.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UP_STAR_REQ,reader)
end

function UIResearch:sendBack( sender )
	if self.sending then
		return
	end
	local backHeroNum = 0
	for i,v in ipairs(self.backId) do
		if v.configid then
			backHeroNum = backHeroNum + 1
		end
	end
	if backHeroNum <= 0 then
		g_showTipsById(1563)
		return
	else
		self.isAll = false
		g_openDlgWithName("UIResearchSure",DlgManager._border,{auto = false,backId = self.backId})
	end
		-- local reader = hero_pb.MSG_HERO_RESOLVE_REQ()
		-- for i,v in ipairs(self.backId) do
		-- 	-- print("-=-=-=-=-=-v.id",v.id)
		-- 	if v.id then
		-- 		reader.heroid:append(v.id)
		-- 	end
		-- end
		-- if #reader.heroid <= 0 then
		-- else
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
		-- end
end

function UIResearch:closeUI()
	self:delayClose()
	if GAME_NAME == "xiyou" then
		g_manager:find('UIMainHome'):show()
	end
end

function UIResearch:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_RESOLVE_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			g_award(reader)
			self.newSendHero = {}

			self:drawsendBack()
			if not self.isJump then
				self.Panel_fly_effect:removeAllChildren()
				local effect  = GameEffect.createEffect(self,4,113,nil,function (  )
					-- self.Panel_fly_effect:removeAllChildren()
					local effect2  = GameEffect.createEffect(self,4,113,nil,nil,false,false)
					effect2:addTo(self.Panel_fly_effect)
					effect2:setPosition(self.Panel_fly_effect:getContentSize().width/2,-self.Panel_fly_effect:getContentSize().height/2)
					effect2.effect:setAnimation(0,"animation",true)
				end,true,false)
				effect:addTo(self.Panel_fly_effect)
				effect:setPosition(self.Panel_fly_effect:getContentSize().width/2,-self.Panel_fly_effect:getContentSize().height/2)
				effect.effect:setAnimation(0,"animation2",false)
			end
			
			
		end
	elseif msgId == msg_pb.MSGID_HERO_UP_STAR_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			-- self:getAllDatas()
			self.starUpNeedHeros = {}
			self.starUpNeedHeros[1] = {}
			self.starUpNeedHeros[2] = {}
			self.starUpNeedHeros[3] = {}
			self.starUpNeedHeros[4] = {}
			-- self:drawBaseInfo()
			-- self:drawStar()
			self.notplay = true
			self:choosePage({_type = 1})
			g_openDlgWithName("UIMyHeroStarUP",nil,{lastHeroData = self.lastStarHeroData,newHeroData = HeroCache.getHeroInfo(self.lastStarHeroData.id)})
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_RESONATE_DEATTACH_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(self.nodes.ListView_back_hero.cells) do
				if v.data.id == self.unloadId then
					self:drawBack(v)
				end
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		if GAME_NAME == "xiyou" then
			g_setString(self.nodes.Text_coins_num_3,ItemCache.getItemCount(1001))
			g_setString(self.nodes.Text_coins_num_2,ItemCache.getItemCount(8015))
			g_setString(self.nodes.Text_coins_num_1,ItemCache.getItemCount(8005))
		end
	end
end

return UIResearch