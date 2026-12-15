local UIMyHero = class("UIMyHero",UIBase)

function UIMyHero:onInit()
	self.csbPath = "res/ccs/UIMyHero.csb"
	self:createNode()
	-- dump(self._args.uifrom)
	
	display.loadSpriteFrames(g_getdecode("res/plist/UIMyHero.plist"),g_getdecode("res/plist/UIMyHero.png"))

	if GAME_NAME == "xiyou" then
		 self.needHideTop  = true
	end
	self.nodes.Image_all_show:hide()
	if GAME_NAME == "xiyou" then
		self:addTouchEventListenerWithType(self.nodes.Button_all, handler(self, self.showSetting))

		self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))


        self.Text_coins_num_2 = g_seekWidgetByName(self._root,"Text_coins_num_2")
        self.Button_coins_add_2 = g_seekWidgetByName(self._root,"Button_coins_add_2",handler(self,self.openGoldUI))
        self.Text_coins_num_1:setString(g_getBigNumString(ItemCache.getItemCount(8005)))
        self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))

	else
		self:addTouchEventListenerWithType(self.nodes.Image_all, handler(self, self.showSetting))
	end
	if g_is_ios_check then
		self.nodes.Button_all:hide()
	end
	-- self.nodes.Button_follow:hide()
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	self.Panel_culture = g_seekWidgetByName(self._root,"Panel_culture")
	self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip")
	self.Panel_gift = g_seekWidgetByName(self._root,"Panel_gift")
	self.Panel_aid = g_seekWidgetByName(self._root,"Panel_aid")
	self.Panel_star_up = g_seekWidgetByName(self._root,"Panel_star_up")
	self.Panel_treasure = g_seekWidgetByName(self._root,"Panel_treasure")
	
	self.Button_cultrue = g_seekWidgetByName(self._root,"Button_cultrue",handler(self,self.showBaseinfo))
	self.Button_cultrue.initPos = cc.p(self.Button_cultrue:getPosition())
	self.Button_equip = g_seekWidgetByName(self._root,"Button_equip",handler(self,self.showEquip))
	self.Button_equip.initPos = cc.p(self.Button_equip:getPosition())
	self.Button_star = g_seekWidgetByName(self._root,"Button_star",handler(self,self.showStar))
	self.Button_star.initPos = cc.p(self.Button_star:getPosition())
	self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.showGift))
	self.Button_gift.initPos = cc.p(self.Button_gift:getPosition())
	self.Button_treasure = g_seekWidgetByName(self._root,"Button_treasure",handler(self,self.showTreasure))
	self.Button_follow = g_seekWidgetByName(self._root,"Button_follow",handler(self,self.openFollowe))
	self.Image_follow_level = g_seekWidgetByName(self._root,"Image_follow_level")
	self.Button_treasure.initPos = cc.p(self.Button_treasure:getPosition())
	self.Panel_effect_levelup = g_seekWidgetByName(self._root,"Panel_effect_levelup")
	self.Text_equip_up = g_seekWidgetByName(self._root,"Text_equip_up")
	self.Text_heroname = g_seekWidgetByName(self._root,"Text_heroname")
	self.Panel_main_star = g_seekWidgetByName(self._root,"Panel_main_star")
	self.Image_camp = g_seekWidgetByName(self._root,"Image_camp")
	self.Image_draw = g_seekWidgetByName(self._root,"Image_draw")
	self.Button_rebirth = g_seekWidgetByName(self._root,"Button_rebirth",handler(self,self.showRebirth))
	self.Button_comment = g_seekWidgetByName(self._root,"Button_comment",handler(self,self.openHeroComment))
	self.Button_lock = g_seekWidgetByName(self._root,"Button_lock",handler(self,self.heroLock))
	self.Panel_expends = g_seekWidgetByName(self._root,"Panel_expends")
	-- self.Text_star_res = g_seekWidgetByName(self._root,"Text_star_res")
	self.Image_star_left = g_seekWidgetByName(self._root,"Image_star_left")
	self.Image_gift_left = g_seekWidgetByName(self._root,"Image_gift_left")
	self.Button_goto_star = g_seekWidgetByName(self._root,"Button_goto_star",handler(self,self.showStar)):hide()
	self.Panel_star_money = g_seekWidgetByName(self._root,"Panel_star_money")
	self.Text_star_itemexp_num = g_seekWidgetByName(self._root,"Text_star_itemexp_num")
	self.Image_star_itemexp = g_seekWidgetByName(self._root,"Image_star_itemexp")
	self.Button_star_lv_up = g_seekWidgetByName(self._root,"Button_star_lv_up",handler(self,self.starUpRequest))
	g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up")
	self.Button_star_lv_cost = g_seekWidgetByName(self._root,"Button_star_lv_cost",handler(self,self.starUpRequest))
	self.Button_skin_btn = g_seekWidgetByName(self._root,"Button_skin_btn",handler(self,self.openSkin))
	self.Text_star_lv_cost = g_seekWidgetByName(self._root,"Text_star_lv_cost")
	self.Text_star_go = g_seekWidgetByName(self._root,"Text_star_go")
	self.Button_soul = g_seekWidgetByName(self._root,"Button_soul",handler(self,self.openSoul))
	self.Button_aidproject = g_seekWidgetByName(self._root,"Button_aidproject",handler(self,self.openaid))
	self.Button_lv_up = g_seekWidgetByName(self._root,"Button_lv_up")	
	self.Panel_money = g_seekWidgetByName(self._root,"Panel_money")
	self.Text_heroexp_num = g_seekWidgetByName(self._root,"Text_heroexp_num")
	self.Text_coins_num = g_seekWidgetByName(self._root,"Text_coins_num")

	self.Button_equip_up = g_seekWidgetByName(self._root,"Button_equip_up",handler(self,self.onekeyEquip))
	self.Image_ground = g_seekWidgetByName(self._root,"Image_ground")

	self.Button_previewing = g_seekWidgetByName(self._root,"Button_previewing",handler(self,self.previewing))
	self.Button_skillshop = g_seekWidgetByName(self._root,"Button_skillshop",handler(self,self.skillShop))
	self.Button_gift_mark = g_seekWidgetByName(self._root,"Button_gift_mark",handler(self,self.showGiftTips))

	self.Button_share = g_seekWidgetByName(self._root,"Button_share",handler(self,self.openShare))

	self.Button_tre_list = g_seekWidgetByName(self._root,"Button_tre_list",handler(self,self.openTreasureList))
	self.Button_tre_get = g_seekWidgetByName(self._root,"Button_tre_get",handler(self,self.openTreasureLuck))
	self.Button_tre_shop = g_seekWidgetByName(self._root,"Button_tre_shop",handler(self,self.openTreasureShop))
	self.Image_tre_suit = g_seekWidgetByName(self._root,"Image_tre_suit",handler(self,self.openTreasureSuit)):hide()
	self.Button_tre_preview = g_seekWidgetByName(self._root,"Button_tre_preview",handler(self,self.openTreasureAdd))
	self.Panel_unique_item = g_seekWidgetByName(self._root,"Image_unique_item",handler(self,self.showElse))
	self.Panel_force = g_seekWidgetByName(self._root,"Panel_force",handler(self,self.openOrb))
	self.Panel_next = g_seekWidgetByName(self._root,"Panel_next")
	self.Button_next = g_seekWidgetByName(self._root,"Button_next",handler(self,self.showNextStar))
	self.Button_next.initPos = self.Button_next:getPosition()
	self.Button_next:loadTextureNormal("ui_myhero_201.png",1)
	self.Button_next_att = g_seekWidgetByName(self._root,"Button_next_att",handler(self,self.changeSkill))
	self.Image_card_mask = g_seekWidgetByName(self._root,"Image_card_mask")
	self.Panel_rare_effect = g_seekWidgetByName(self._root,"Panel_rare_effect")
	self.Image_aptitude = g_seekWidgetByName(self._root,"Image_aptitude")
	g_seekWidgetByName(self.Panel_treasure, 'Button_rule', function()
		g_openDlgWithName("UIRule",nil,{73}) 
	end)
	
	self.Button_next_get = g_seekWidgetByName(self._root,"Button_next_get",handler(self,self.lockNextStar)):hide()
	-- self.Image_next_unlock = g_seekWidgetByName(self._root,"Image_next_unlock")
	local effect = GameEffect.createEffect(self,4,248,nil,nil,false,true)
    effect:setPosition(cc.p(self.nodes.Panel_next_get_effect:getContentSize().width / 2, self.nodes.Panel_next_get_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation",true)
    effect:addTo(self.nodes.Panel_next_get_effect)
	self.Button_next_rule = g_seekWidgetByName(self.nodes.Panel_next_info,"Button_rule",handler(self,self.openNextRule))
	self.nodes.Image_level_over:hide()

	if self._args.SourceWay then --Source跳转
		local line = g_player.lineups[1][1]
		local datas = HeroCache.heroInfo
		local jumphero
		for i,v in ipairs(datas) do
			if table.indexOf(line.heroid,v.id) then
				v.isLine = 1
			else
				v.isLine = 0	
			end
			if self._args.heroid == v.id then
				jumphero = v
			end
		end
		table.sort( datas, function (a,b)
			return g_sort_table_max(a,b,{"isLine","Star","fight"})
		end )
		self.allDatas = datas
		self.heroData = jumphero or datas[1]
		self.selectRaceType = 6
	else
		self.allDatas = self._args.allDatas
		self.heroData = HeroCache.getHeroInfo(self._args.heroData.id)
		self.uifrom = self._args.uifrom  --界面跳转查看
		self.selectRaceType = self._args.selectRaceType
	end
	self.sunData,self.baseid = ResonanceCache.isSunHero(self.heroData.id)
	-- dump(self.heroData,"英雄id")
	if g_is_ios_check then
		self.Button_star:hide()
	else
		self.Panel_card = g_seekWidgetByName(self._root,"Panel_card",handler(self,self.showCard))
		-- self.Panel_equip_else = g_seekWidgetByName(self._root,"Panel_hero_unique",handler(self,self.showElse))
		-- self.nodes.Image_equip_left:setContentSize(260,95)
		if g_tab("TAB_GlobleValue",10270,"Value") > g_player.levelid or g_tab("TAB_GlobleValue",10271,"Value") >self.heroData.star then
			g_seekWidgetByName(self._root,"Panel_card"):hide()
			-- g_seekWidgetByName(self._root,"Panel_equip_else"):hide()
			self.nodes.Image_equip_left:setContentSize(262,95)
		end
		if g_player.lv >= g_tab("TAB_GlobleValue",10441,"Value") and  self.heroData.star >= g_tab("TAB_GlobleValue",10466,"Value")  then
			self.nodes.Panel_force:show()
		else
			self.nodes.Panel_force:hide()
		end	
	end
	self.Panel_stand = g_seekWidgetByName(self._root,"Panel_stand")
	self.index = self:getHeroDataIndex()
	self.fight = self.heroData.fight

	self.iswary = false
	for i,v in ipairs(self.heroData.equip_hole) do
		if v == 0 then
			self.iswary = true
		end
	end
	self.isFrist = true

    self:showFollower()
	self:upDatatext()
	self:setTreasureHoleStatus()

	self.starUpNeedHeros = {}
	self.starUpNeedHeros[1] = {}
	self.starUpNeedHeros[2] = {}
	self.starUpNeedHeros[3] = {}
	print("self.index",self.index)
	self.raceImgs = { 
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self.HeroTypes = {
		"common_28.png",
		"common_29.png",
		"common_30.png",
		"common_31.png",
	}
	self._actions:play("button_action",false)
	self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.changeHero))
	self.Button_left.index = 1 
	self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.changeHero))
	self.Button_right.index = 2
	self:setStarlvLimit()
	self:showBaseinfo()
	self:playHeroSound()
	self:drawBtns()

	if self._args.SourceWay and self._args.EquipWay then --Source跳转
		self:showEquip()
		-- if self._args.openCard then
		-- 	self:showCard()
		-- end
	end
	if self._args.SourceWay and self._args.GiftWay then --Source跳转
		self:showGift()
	end

	if self._args.SourceWay and self._args.TreasureWay then
		self:showTreasure()
	end
end

function UIMyHero:openGoldUI()
	g_openDlgWithName("UIGold")
	
end

function UIMyHero:Recharge( )
	g_showItemNotEnough(8005)
end


function UIMyHero:playHeroSound()
	AudioUtils.stopEffect()
	local starMd = LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star)
	AudioUtils.playEffect('ui_'..g_tab('TAB_Hero', starMd.HeroId, 'Voice'), nil, true)
end

function UIMyHero:update()
	if self.Button_lv_up_touch and g_now_time() - self.lv_up_time >0  then
		self:heroLvUp()
		self.lv_up_time = g_now_time() + 0.3
	end
	
end

function UIMyHero:openSoul()
	g_openDlgWithName("UIEquipSoul",DlgManager._ui,{heroData = self.heroData})
end

function UIMyHero:openaid()
	g_openDlgWithName("UIAidProject",DlgManager._ui,{heroData = self.heroData,needstarid = self.needstarid, index = 1})
end

function UIMyHero:openStand(sender)
	if sender.isshowTips then
		g_showTipsById(4808)
		return
	end
	if sender.isHasStand then
		g_openDlgWithName("UIStand",DlgManager._ui,{heroData = self.heroData})
	end
end

function UIMyHero:openOrb()
	if self.heroData.orbmentid and tonumber(self.heroData.orbmentid) ~= 0 then
		g_openDlgWithName("UITipsForce",nil,{id = tonumber(self.heroData.orbmentid), data = g_tab("TAB_Orbment",tonumber(self.heroData.orbmentid)),heroData = self.heroData})
	else
		g_openDlgWithName("UIForceEquip",DlgManager._tips,{id = tonumber(self.heroData.orbmentid),heroData = self.heroData})
	end
end

function UIMyHero:openShare( )
	local item = {}
	item.trues = {}
	item.rune = {}
	for i,v in ipairs(self.heroData.treasure_hole) do
		if v ~= 0 then
			local data = ItemCache.getItemInfo(v)
			table.insert( item.trues,data )
		end
	end
	for i,v in ipairs(self.heroData.rune_hole) do
		if v ~= 0 then
			local data = ItemCache.getItemInfo(v)
			table.insert( item.rune,data )
		end
	end
	local totem = CardCache.info
	self.heroData.item = item
	self.heroData.totem = totem
	if GuildCache.myGuildData.skill and GuildCache.myGuildData.skill[g_tab('TAB_Hero', self.heroData.configid, 'HeroType')] then
		item.facSkillLv = GuildCache.myGuildData.skill[g_tab('TAB_Hero', self.heroData.configid, 'HeroType')][1].lv
	else
		item.facSkillLv = 0
	end
	g_openDlgWithName("UIVideoShareTips",nil,{data = self.heroData})
end

function UIMyHero:previewing( ... )
	-- body
	g_openDlgWithName("UIMyHeroSkill")
end

function UIMyHero:skillShop( ... )
	-- self:close()
	local socr =  g_tab("TAB_Shop",9,"SourceID")
    if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
        g_openTips(string.format( g_getStrById(1621),g_tab("TAB_Source",socr,"NeedPlayerLv") ))
        return 
    end
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{4})
end

function UIMyHero:showGiftTips()
	g_openDlgWithName("UIRule", nil, {40})
end

function UIMyHero:openNextRule()
	g_openDlgWithName("UIRule", nil, {105})
end

function UIMyHero:getAllDatas()
    self.allDatas = {}
    for i, v in ipairs(HeroCache.heroInfo) do
        local HeroRace = g_tab("TAB_Hero", v.configid, "HeroRace")
        if HeroRace == self.selectRaceType then
            table.insert(self.allDatas, v)
        end
        if self.selectRaceType == 6 then
            table.insert(self.allDatas, v)
        end
    end
    self.index = self:getHeroDataIndex()
end

function UIMyHero:showFollower()
    -- 冠位从者
    self:remReddot(self.Button_follow)
    if self.Button_follow then
        if (g_player.lv >= g_tab("TAB_GlobleValue", 10383, "Value") and self.heroData.star >= g_tab("TAB_GlobleValue", 10384, "Value")) and ResonanceCache.lv >= g_tab("TAB_GlobleValue",10386,"Value")
            or (self.heroData.attendant.grade > 0) then
            self.Button_follow._type = 1
            g_disGray(self.Button_follow)
            self.Button_follow:show()
            -- self.Button_follow:loadTextureNormal(
            --     "res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade + 1) .. ".png", 0)
            -- self.Button_follow:loadTexturePressed(
            --     "res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade + 1) .. ".png", 0)
            g_loadTextureByCode(self.Image_follow_level,"res/icon/UIMyHeroFollower/myherofollower_btn_" .. (self.heroData.attendant.grade + 1) .. ".png",self)
                
            self:addReddot(self.__cname, self.Button_follow, -6, -6, HeroCache.reddotFollower, 1, self.heroData)
        elseif g_player.lv >= g_tab("TAB_GlobleValue", 10383, "Value") and self.heroData.star < g_tab("TAB_GlobleValue", 10384, "Value") and ResonanceCache.lv >= g_tab("TAB_GlobleValue",10386,"Value") then
            self.Button_follow._type = 2
            self.Button_follow:show()
            if g_tab("TAB_Hero",self.heroData.configid,"Quality") < 15 then
            	self.Button_follow:hide()
            end
            -- self.Button_follow:loadTextureNormal(
            --     "res/icon/UIMyHeroFollower/myherofollower_btn_black_" .. (self.heroData.attendant.grade + 1) .. ".png", 0)
            -- self.Button_follow:loadTexturePressed(
            --     "res/icon/UIMyHeroFollower/myherofollower_btn_black_" .. (self.heroData.attendant.grade + 1) .. ".png", 0)
            g_loadTextureByCode(self.Image_follow_level, "res/icon/UIMyHeroFollower/myherofollower_btn_black_" .. (self.heroData.attendant.grade + 1) .. ".png",self)
            -- if 
        else
            self.Button_follow:hide()
        end
    end
end

function UIMyHero:changeTothisHero(heroData)
	-- self.heroData = self:getHeroDataByIndex(self.index)
	self.heroData = heroData
	self.sunData,self.baseid = ResonanceCache.isSunHero(self.heroData.id)
	self:playHeroSound()
	self.fight = self.heroData.fight
	-- print('-=-=-=-=self.heroData.configid:',self.heroData.configid, 'self.heroData.star:', self.heroData.star)
	local starMd = LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star)
    if self.heroData.lv >= starMd.Level then
        if not LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star + 1) then
            self.Button_lv_up:hide()
        else
            self.Button_lv_up:show()
        end
    else
        self.Button_lv_up:show()
    end
    self:showFollower()
	self:setTreasureHoleStatus()
	self:drawBtns()
	self.iswary = false
	for i,v in ipairs(self.heroData.equip_hole) do
		if v == 0 then
			self.iswary = true
		end
	end
	self:upDatatext()
	self.starUpNeedHeros = {}
	self.starUpNeedHeros[1] = {}
	self.starUpNeedHeros[2] = {}
	self.starUpNeedHeros[3] = {}
	print("self.index",self.index)
	if not self.Button_cultrue:isBright() then
		self:showBaseinfo()
		return
	end
	-- if GAME_NAME == "xiyou" then
	-- else
		if not self.Button_equip:isBright() then
			self:drawBaseInfo()
			self:showEquip()
			return
		end
	-- end
	if not self.Button_star:isBright() then
		if self.starlvlimit ~= 0 then
			if self.starlvlimit == -2 and self:haveMoreStarHero(self.heroData.star) then
				self:drawBaseInfo()
				self:showStar()
			else
				self:showBaseinfo()
			end
		else
			self:drawBaseInfo()
			self:showStar()
		end
		return
	end
	if not self.Button_gift:isBright() then
		
		print("11111")
		local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
		if #localHeroData.u_Talent ~= 0 then
			self:drawBaseInfo()
			self:showGift()
		else
			self:showBaseinfo()	
		end

		return
	end
	if not self.Button_treasure:isBright() then
		print("22222")
		if self.heroData.star >= g_tab("TAB_TreasureRule", 1, 'Star') and ((g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv') and g_player.worldLv >= g_tab("TAB_TreasureRule", 1, 'OpenWorldLv')) or g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv2')) then
			self:drawBaseInfo()
			self:showTreasure()
		else
			self:showBaseinfo()	
		end

		return
	end
	-- local stated = false
	-- for i,v in ipairs(ResonanceCache.resonate) do
	-- 	if v.heroid == self.heroData.id then
	-- 		stated = true
	-- 		break
	-- 	end
	-- end
	-- if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
	-- 	for i,v in pairs(ResonanceCache.resonate) do
	-- 		if v.heroid == self.heroData.id then
	-- 			stated = true
	-- 			break
	-- 		end
	-- 	end
	-- end
	-- if stated then
	-- 	self:showBaseinfo()	
	-- 	return
	-- end	
	-- self.Button_next:loadTextureDisabled("ui_myhero_39.png",1)
	-- self.Button_next:getVirtualRenderer():setState(0)
	-- if self.heroData.star >= 13 and self.heroData.star <18 then
	-- 	if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
	-- 		self.Button_next:getVirtualRenderer():setState(1)
	-- 		self.Button_next:setBright(false)
	-- 		self.Button_next:loadTextureDisabled("ui_myhero_40.png",1)
	-- 	end	
		
	-- elseif self.heroData.star >= 18 then 
	-- 	if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
	-- 		self.Button_next:getVirtualRenderer():setState(1)
	-- 		self.Button_next:setBright(false)
	-- 		self.Button_next:loadTextureDisabled("ui_myhero_40.png",1)
			
	-- 	end	
	-- end	
	if not self.Button_next:isBright() then
		-- print(debug.traceback())
		-- self.Button_next:loadTextureDisabled("ui_myhero_39.png",1)
		-- self.Button_next:getVirtualRenderer():setState(0)
		if self.heroData.star >= 13 and self.heroData.star <18 then
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
				-- self.Button_next:getVirtualRenderer():setState(1)
				-- self.Button_next:setBright(false)
    -- 			self.Button_next:loadTextureDisabled("ui_myhero_40.png",1)
    			self.nodes.Button_next_get:hide()
				self.nodes.Image_next_unlock:hide()
				self:showBaseinfo()	
				return
			end	
			
		elseif self.heroData.star >= 18 then 
			if self.heroData.star >=19 then
			else		
				if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
					-- self.Button_next:getVirtualRenderer():setState(1)
					-- self.Button_next:setBright(false)
	    -- 			self.Button_next:loadTextureDisabled("ui_myhero_40.png",1)
	    			self.nodes.Button_next_get:hide()
					self.nodes.Image_next_unlock:hide()
					self:showBaseinfo()	
					return
				end	
			end	
		end	
		if self.heroData.star >= 13 and self.heroData.star < 23 then
			self:drawBaseInfo()
			self:showNextStar()
		else
			self.nodes.Button_next_get:hide()
			self.nodes.Image_next_unlock:hide()
			self:showBaseinfo()	
		end	
		return
	end	

end

function UIMyHero:changeHero(sender)
	self.isFrist = true
	if sender.index == 1 then
		self.index = self.index - 1
		if self.index == 0 then
			self.index = #self.allDatas
		end
	else
		self.index = self.index + 1
		if self.index > #self.allDatas then
			self.index = 1
		end
	end
	self.allDatas = self:upDateAlldatas()
	self:changeTothisHero(self:getHeroDataByIndex(self.index))
end

function UIMyHero:upDateAlldatas()
	for i,v in ipairs(table.clone(self.allDatas))do
		self.allDatas[i] = HeroCache.getHeroInfo(v.id)
		if v.isLine then
			self.allDatas[i].isLine = v.isLine
		end
	end
	local datas = self.allDatas
	-- for i,v in ipairs(table.clone( HeroCache.heroInfo)) do
	-- 	local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
	-- 	if HeroRace == self.selectRaceType then
	-- 		table.insert(datas,v)
	-- 	end
	-- 	if self.selectRaceType == 6 then
	-- 		table.insert(datas,v)
	-- 	end
	-- end
	-- local line = g_player.lineups[1][1]
	-- if self._args.selectLineType == 1 then
	-- 	for i,v in ipairs(datas) do
	-- 		if table.indexOf(line.heroid,v.id) then
	-- 			v.isLine = 1
	-- 		else
	-- 			v.isLine = 0	
	-- 		end
	-- 		if v.id == line.relieferid then
	-- 			v.isLine = 1
	-- 		end
	-- 	end
	-- else
	-- 	local linehero = {}
	-- 	for i,v in ipairs(g_player.lineups[32]) do
	-- 		for _i,_v in ipairs(v.heroid) do
	-- 			if _v ~= 0 then
	-- 				local data = {}
	-- 				data.index = i
	-- 				data.heroid = _v
	-- 				table.insert(linehero,data)
	-- 			end
	-- 		end
	-- 		if v.relieferid ~= 0 then
	-- 			local data = {}
	-- 			data.index = i
	-- 			data.heroid = v.relieferid
	-- 			table.insert(linehero,data)
	-- 		end
	-- 	end
	-- 	-- dump(datas)
	-- 	for i,v in ipairs(datas) do
	-- 		for _i,_v in ipairs(linehero) do
	-- 			if v.id == _v.heroid then
	-- 				v.isLine = 4 - _v.index
	-- 				break
	-- 			end
	-- 		end
	-- 		if not v.isLine then
	-- 			v.isLine = 0
	-- 		end
	-- 	end
	-- end
	-- table.sort( datas, function (a,b)
	-- 	return g_sort_table_max(a,b,{"isLine","star","fight","configid"})
	-- end )
	return datas
end

function UIMyHero:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "windows_action_0" then
    	
    elseif eventName == "windows_action_1" then
    	
    elseif eventName == "windows_action_2" then
    	
    elseif eventName == "windows_action_3" then

	elseif eventName == "button_action" then
		self:drawBtns()
    end  
end

function UIMyHero:setStarlvLimit()
	-- 【升星】	需要同时满足下面两条				新增逻辑
	-- 1、该英雄可以升星，达到最高星直接隐藏				
	-- 2、10星之后需要满足如下要求，否则也会隐藏				
	-- 1-10星	无限制			
	-- 11星	自己118或世界108			
	-- 12星	自己140或世界130			
	-- 13星	自己160或世界170			

	-- 2831	需要拥有3个10星英雄
	-- 2832	需要拥有3个11星英雄，2个10星英雄
	-- 2833	需要拥有3个12星英雄，3个10星英雄

	-- 1、觉醒分页和觉醒按钮都需要加上升星限制，当条件不满足时提示：
	-- 需要拥有3个10星以上英雄(%s/3)
	-- 需要拥有3个11星以上英雄+2个10星以上英雄(%s/5)
	-- 需要拥有3个12星以上英雄+3个10星以上英雄(%s/6)
	
	-- 2、当玩家身上的英雄达到一定星级时，其他英雄将要升到该星时，无需限制分页进入，具体：
	-- 如果玩家有11星英雄，则所有10星英雄都可以看到觉醒分页，但是觉醒按钮依然置灰，点击仍然返回如上提示；
	-- 如果玩家有12星英雄，则所有10星、11星英雄都可以看到觉醒分页，但是觉醒按钮是否置灰的判断逻辑依然同上；
	-- 如果玩家有13星英雄，则所有10星、11星、12星英雄都可以看到觉醒分页，但是觉醒按钮是否置灰的判断逻辑依然同上；

	-- 0常亮显示 -1不显示 -2置灰显示
	local starlvlimit = 0
	if self.heroData.star < 10 or self.heroData.star >= 13 then
		starlvlimit = 0
	else
		starlvlimit = -1
		local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
		local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
		if nowStarData then
			local canstarup = self:funcstarnums(nowStarData.u_NeedStar)
			if canstarup then
				starlvlimit = 0
			else
				starlvlimit = -2
			end
		end
	end
	if self.heroData.star >= 13 then
		starlvlimit = -1
	end	
	self.starlvlimit = starlvlimit
end

function UIMyHero:funcHaveStarnums(u_NeedStar)
	local uppnum = 0
	local lvnum = 0
	local conf
	if #u_NeedStar == 1 then
		conf = u_NeedStar[1]
		lvnum = 0
		for j,k in ipairs(HeroCache.starNum) do
			if j >= conf[1] then
				lvnum = lvnum + k
			end
		end
		lvnum = math.min(lvnum, conf[2])
		uppnum = uppnum + lvnum
	else
		lvnum = 0
		conf = u_NeedStar[1]
		for j,k in ipairs(HeroCache.starNum) do
			if j >= conf[1] then
				lvnum = lvnum + k
			end
		end
		lvnum = math.min(lvnum, conf[2])
		uppnum = uppnum + lvnum

		lvnum = 0
		conf = u_NeedStar[2]
		for j,k in ipairs(HeroCache.starNum) do
			if j >= conf[1] then
				lvnum = lvnum + k
			end
		end
		lvnum = lvnum - uppnum
		lvnum = math.min(lvnum, conf[2] - u_NeedStar[1][2])
		uppnum = uppnum + lvnum
	end
	return uppnum
end

function UIMyHero:funcstarnums(u_NeedStar)
	for i,v in ipairs(u_NeedStar) do
		local uppnum = 0
		for j,k in ipairs(HeroCache.starNum) do
			if j >= v[1] then
				uppnum = uppnum + k
			end
		end
		if uppnum < v[2] then
			return false
		end
	end
	return true
end

function UIMyHero:drawBtns()
	self:setStarlvLimit()
	if LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star + 1) then
		print("self.starlvlimit",self.starlvlimit)
		if self.starlvlimit == 0 then
			if not g_is_ios_check then
				self.Button_star:show()
			end
			if GAME_NAME == "xiyou" then
			else
				self.Button_star:loadTextures("ui_myhero_12.png","ui_myhero_13.png","ui_myhero_13.png",1)
			end
			self.Button_gift:setPosition(self.Button_gift.initPos)
			self.Button_treasure:setPosition(self.Button_treasure.initPos)
		elseif self.starlvlimit == -1 then
			if not g_is_ios_check then
				self.Button_star:hide()
			end
			self.Button_goto_star:hide()
			self.Button_gift:setPosition(self.Button_star.initPos)
			self.Button_treasure:setPosition(self.Button_gift.initPos)
		elseif self.starlvlimit == -2 then
			if not g_is_ios_check then
				self.Button_star:show()
			end
			if GAME_NAME == "xiyou" then
			else
				if self:haveMoreStarHero(self.heroData.star) then
					self.Button_star:loadTextures("ui_myhero_12.png","ui_myhero_13.png","ui_myhero_13.png",1)
				else
					self.Button_star:loadTextures("ui_myhero_24.png","ui_myhero_24.png","ui_myhero_24.png",1)
				end
			end
			self.Button_gift:setPosition(self.Button_gift.initPos)
			self.Button_treasure:setPosition(self.Button_treasure.initPos)
		end
	else
		self.Button_star:hide()
		self.Button_goto_star:hide()
		self.Button_gift:setPosition(self.Button_star.initPos)
		self.Button_treasure:setPosition(self.Button_gift.initPos)
		-- if GAME_NAME == "xiyou" then
			-- self.Button_cultrue:setPosition(self.Button_gift.initPos)
		-- end
	end

	-- 【天赋】	需要同时满足下面两条		
	-- 1、角色达到天赋开启等级			
	-- 2、该英雄达到6星			
	if self.heroData.star >= 6 and true then
		self.Button_gift:show()
		self:showReddot()
	else
		self.Button_gift:hide()
		if GAME_NAME == "xiyou" then
			self.Button_cultrue:setPosition(self.Button_gift.initPos)
		end
	end
	dump(self.heroData.star)
	

	if self.heroData.star >= g_tab("TAB_TreasureRule", 1, 'Star') and ((g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv') and g_player.worldLv >= g_tab("TAB_TreasureRule", 1, 'OpenWorldLv')) or g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv2')) then
		self.Button_treasure:show()
	else
		self.Button_treasure:hide()
	end

	if self.heroData.lv == 1 then
		self.nodes.Button_rebirth:hide()
	else
		self.nodes.Button_rebirth:show()
	end
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	if self.heroData.star >= 13 and LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star) then
		if self.heroData.star >= 23 or not ResonanceCache.lv or g_player.lv < 140 then
				self.Button_next:hide()
		else
			-- print(debug.traceback())
			self.Button_next:loadTextureDisabled("ui_myhero_200.png",1)
			self.Button_next:getVirtualRenderer():setState(0)
			if self.heroData.star >= 13 and self.heroData.star <18 then
				if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
					self.Button_next:getVirtualRenderer():setState(1)
					self.Button_next:setBright(false)
        			self.Button_next:loadTextureDisabled("ui_myhero_201.png",1)
        			-- self.Button_next:loadTextureNormal("ui_myhero_201.png",1)
        			-- self.Button_next:loadTextureDisabled("ui_myhero_201.png",1)
				end	
				
			elseif self.heroData.star >= 18 then 
				if self.heroData.star >=19 then
				else	
					if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
						self.Button_next:getVirtualRenderer():setState(1)
						self.Button_next:setBright(false)
	        			self.Button_next:loadTextureDisabled("ui_myhero_201.png",1)
	        			-- self.Button_next:loadTextureNormal("ui_myhero_201.png",1)
	        			-- self.Button_next:loadTexturePressed("ui_myhero_201.png",1)
	        			-- print(debug.traceback())
					end	
				end	
			end	
			self.Button_next:show()	
			if self.Button_treasure:isVisible() and self.Button_star:isVisible()  then
			else
				self.Button_next:setPosition(self.Button_treasure.initPos)
			end	
		end	
		
	else
		self.Button_next:hide()
	end	
	
	self:setResonateState()
end

--共鸣塔不可升级，重生
function UIMyHero:setResonateState()
	local stated = false
	for i,v in ipairs(ResonanceCache.resonate) do
		if v.heroid == self.heroData.id then
			stated = true
		end
	end
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		for i,v in pairs(ResonanceCache.resonate) do
			if v.heroid == self.heroData.id then
				stated = true
			end
		end
	end
	self.nodes.Text_no_up:hide()
	self.nodes.Panel_resonance:hide()
			
	g_disGray(self.nodes.Button_lv_up)
	if stated then
		self.nodes.Button_rebirth:hide()
		-- self.nodes.Button_lv_up:show()
		if not self.Button_cultrue:isBright() then
			self.nodes.Text_no_up:hide()
			self.nodes.Panel_resonance:show()
			self.nodes.Button_lv_up:hide()
		end
		self.nodes.Panel_money:hide()
		if self.nodes.Text_lv_up:getString() == g_getStrById(133) then
			self.nodes.Text_no_up:setString(g_getStrById(1510))
			self.nodes.Text_resonancing:setString(g_getStrById(1510))
		else
			self.nodes.Text_no_up:setString(g_getStrById(1509))
			self.nodes.Text_resonancing:setString(g_getStrById(1509))
		end
		g_gray(self.nodes.Button_lv_up)
	end
	if self._args.uifrom == 'UIResonanceUnloads' then
		self.nodes.Button_left:hide()
		self.nodes.Button_right:hide()
	end
end

function UIMyHero:openHeroComment( ... )
	g_openDlgWithName("UIComment",nil,{heroData = self.heroData})
end

function UIMyHero:heroLock( ... )
	-- if true then
	-- 	g_showTipsById(161)
	-- end
	local reader = hero_pb.MSG_HERO_LOCK_REQ()
	reader.heroid = self.heroData.id
	local lock = self.heroData.lock
	if lock == 1 then
		lock = 0
		self.Button_lock:setBright(false)
	else
		lock = 1	
		self.Button_lock:setBright(true)
	end
	reader.lock = lock
	
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_LOCK_REQ,reader)
	
end

function UIMyHero:showRebirth()
	-- if true then
	-- 	g_showTipsById(161)
	-- end

	g_openDlgWithName("UIMyHeroRebirth",DlgManager._border,{heroData = self.heroData})
end

function UIMyHero:showSkill( ... )
	g_showTipsById(161)
end

function UIMyHero:openSunHero( sender )
	local baseData,index = ResonanceCache.getBaseHero(sender.id)
	g_openDlgWithName("UIResonanceShow",DlgManager._ui,{index = index,heroData = baseData,_type = 2,openHeroData = self.heroData})
end

function UIMyHero:openBaseHero( sender )
	local baseData = ResonanceCache.getBaseHero(sender.id)
	g_openDlgWithName("UIResonanceShow",DlgManager._ui,{heroData =baseData,_type = 1,openHeroData = self.heroData})
end
function UIMyHero:drawBaseInfo( ... )
	if not g_is_ios_check then
		if ( g_tab("TAB_GlobleValue",10282,"Value") <= g_player.levelid or g_tab("TAB_GlobleValue",10270,"Value") <= g_player.levelid) and g_tab("TAB_GlobleValue",10271,"Value") <= self.heroData.star then
			g_seekWidgetByName(self._root,"Panel_card"):show()
			-- g_seekWidgetByName(self._root,"Panel_equip_else"):show()
			self.nodes.Image_equip_left:setContentSize(262,131)
			if g_player.levelid <g_tab("TAB_GlobleValue",10270,"Value") then
				self.Image_card_mask:show()
			else
				self.Image_card_mask:hide()	
			end
		else
			g_seekWidgetByName(self._root,"Panel_card"):hide()
			-- g_seekWidgetByName(self._root,"Panel_equip_else"):hide()
			self.nodes.Image_equip_left:setContentSize(262,95)
		end
	end
	self.nodes.Panel_resonance_equip:hide()
	self.nodes.Panel_resonance_hero:hide()
    self.nodes.Image_next_unlock:hide()
	if self.sunData then
		self.nodes.Panel_resonance_equip:show()
		self.baseData = HeroCache.getHeroInfo(self.baseid)
		local Panel_parent = g_seekWidgetByName(self.nodes.Panel_resonance_equip,"Panel_parent",handler(self,self.openBaseHero))
		Panel_parent.id = self.baseData.id
		local Panel_children = g_seekWidgetByName(self.nodes.Panel_resonance_equip,"Panel_children",handler(self,self.openSunHero))
		Panel_children.id = self.heroData.id
		Panel_parent:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = self.baseData.configid, netData = self.baseData})
		Panel_parent:addChild(nitem)
		self.nodes.Panel_children:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = self.heroData.configid, netData = self.heroData})
		self.nodes.Panel_children:addChild(nitem)
	else
		if ResonanceCache.isBaseHero(self.heroData.id) then

			self.nodes.Panel_resonance_hero:show()
			self.baseData = HeroCache.getHeroInfo(self.heroData.id)
			local Panel_parent = g_seekWidgetByName(self.nodes.Panel_resonance_hero,"Panel_parent",handler(self,self.openBaseHero))
			Panel_parent.id = self.heroData.id
			Panel_parent:removeAllChildren()
			local nitem = G_ItemAll:icon({configid = self.baseData.configid, netData = self.baseData})
			Panel_parent:addChild(nitem)
		end	
	end	
	
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	-- dump(self.heroData)
	-- if self.heroData.lv >= 100 then
		self.Button_lv_up:onTouch(function(event)
			if event.name == "began" then
				AudioUtils.playButtonEffect()
				-- 
				if self.heroData.lv >= 100 then
					self.Button_lv_up_touch = true
					self.lv_up_time = socket.gettime() + 0.3
				end
				self.Button_lv_up:setScale(1.1)
			elseif event.name == "ended" then
				if self.heroData.lv >= 100 then
					self.Button_lv_up_touch = false
					if self.lv_up_time and  self.lv_up_time - socket.gettime() <0.29  then
						self:heroLvUp()
					end
				else
					self:heroLvUp()
				end
				self.Button_lv_up:setScale(1)
				
			elseif event.name == "cancelled" then
				self.Button_lv_up_touch = false
				self.Button_lv_up:setScale(1)
			end
		end)
	-- end
	self.Button_skin_btn:hide()
	for i,v in ipairs(g_tabSrc('TAB_Skin')) do
		if v.HeroId == self.heroData.configid then
			self.Button_skin_btn:show()
			break
		end
	end
	if GAME_NAME == "xiyou" then
		g_loadTextureByCode(self.Image_ground,"res/images/UIMyHero/myhero_bg_" .. localHeroData.HeroRace  .. ".png",self)
	end
	
	if g_player.lv < g_tab('TAB_Source', 83, 'NeedPlayerLv') then
		self.Button_skin_btn:hide()
	end
	if #localHeroData.u_Talent == 0 then
		self.Button_gift:hide()
	else
		self.Button_gift:show()	
		self:showReddot()
	end
	local lock = self.heroData.lock
	if lock == 1 then
		self.Button_lock:setBright(true)
	else
		self.Button_lock:setBright(false)
	end
	if not self.Text_culture_power then
		self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
		self.Text_culture_power = g_seekWidgetByName(self.Panel_culture,"Text_culture_power")
		self.Text_culture_level = g_seekWidgetByName(self.Panel_culture,"Text_culture_level")

		self.Button_show_skill = g_seekWidgetByName(self._root,"Button_show_skill",handler(self,self.showSkill))
		self.Text_cul_attribute_des = g_seekWidgetByName(self.Panel_culture,"Text_cul_attribute_des")
		g_seekWidgetByName(self.Panel_culture,"Text_cul_attack")
		g_seekWidgetByName(self.Panel_culture,"Text_life")
		g_seekWidgetByName(self.Panel_culture,"Text_defense")
		g_seekWidgetByName(self.Panel_culture,"Text_speed")
		g_seekWidgetByName(self.Panel_culture,"Text_advanced_des")
		
		self.Panel_advanced = g_seekWidgetByName(self.Panel_culture,"Panel_advanced")
		self.Text_cul_attacknumber = g_seekWidgetByName(self.Panel_culture,"Text_cul_attacknumber")
		self.Text_lifenumber = g_seekWidgetByName(self.Panel_culture,"Text_lifenumber")
		self.Text_defensenumber = g_seekWidgetByName(self.Panel_culture,"Text_defensenumber")
		self.Text_speednumber = g_seekWidgetByName(self.Panel_culture,"Text_speednumber")
		self.Button_culture_mark = g_seekWidgetByName(self.Panel_culture,"Button_culture_mark",handler(self,self.showMoreBaseInfo))

		-- self.Button_lv_up = g_seekWidgetByName(self._root,"Button_lv_up",handler(self,self.heroLvUp))
		-- self.Panel_money = g_seekWidgetByName(self._root,"Panel_money")
		-- self.Text_heroexp_num = g_seekWidgetByName(self._root,"Text_heroexp_num")
		-- self.Text_coins_num = g_seekWidgetByName(self._root,"Text_coins_num")

		self.Image_culture_attribute = g_seekWidgetByName(self.Panel_culture,"Image_culture_attribute")

		self.Image_skill_bgs = {
			g_seekWidgetByName(self.Panel_culture,"Image_skill_bg_1"),
			g_seekWidgetByName(self.Panel_culture,"Image_skill_bg_2"),
			g_seekWidgetByName(self.Panel_culture,"Image_skill_bg_3"),
			g_seekWidgetByName(self.Panel_culture,"Image_skill_bg_4")
		}

		for i,v in ipairs(self.Image_skill_bgs) do
			v.initPos = cc.p(v:getPosition())
		end
		self.Text_lv_up = g_seekWidgetByName(self._root,"Text_lv_up")

		self.Image_steps = {
			g_seekWidgetByName(self.Panel_culture,"Image_step_1"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_2"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_3"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_4"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_5"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_6"),
		}
		
		self.Image_step_bgs = {
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_1"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_2"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_3"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_4"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_5"),
			g_seekWidgetByName(self.Panel_culture,"Image_step_bg_6"),
		}

		self.Text_culture_lv_now = g_seekWidgetByName(self._root,"Text_culture_lv_now")
		self.Panel_main_star_high = g_seekWidgetByName(self._root,"Panel_main_star_high")
		self.Text_main_star_lv = g_seekWidgetByName(self.Panel_main_star_high,"Text_star_lv")
	end
	
	if GAME_NAME == "xiyou" then
		g_setStar(self.Panel_main_star,self.Panel_main_star_high,self.heroData.star,true)
	else
		g_setStar(self.Panel_main_star,self.Panel_main_star_high,self.heroData.star)
	end

	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	print('self.heroData.configid, self.heroData.star, localHeroData.BreakID, self.heroData.breaklv', self.heroData.configid, self.heroData.star, localHeroData.BreakID, self.heroData.breaklv)
	local starMd = LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star)
	local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID,self.heroData.breaklv)

	local maxLv = math.min(starMd.Level,breakMd.MaxLevel)
	local elevateStarInfo = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
	-- dump(elevateStarInfo)
	local maxBreakLv = elevateStarInfo.MaxBreakLv
	for i,v in ipairs(self.Image_steps) do
		v:show()
		self.Image_step_bgs[i]:show()
		if i > maxBreakLv then
			v:hide()
			self.Image_step_bgs[i]:hide()
			
		end
		if i > self.heroData.breaklv then
			v:hide()
		end
	end
	-- dump(self.heroData.breaklv)
	
	print(self.fight,self.heroData.fight,"__________")
	if self.fight < self.heroData.fight then
		-- g_openDlgWithName("UIFightUp",DlgManager._border,{self.fight,self.heroData.fight})
		print(self.fight,"__________")
		-- dump(self.heroData)
		self.fight = self.heroData.fight
	else
		if self.fight ~= self.heroData.fight then
			self.fight = self.heroData.fight
		end	
	end
	dump(self.Image_aptitude)
	self.Panel_rare_effect:removeAllChildren()
	if g_tab("TAB_Hero",self.heroData.configid,"IsCoreHero") == 1 then
	    if g_player.lv < g_tab("TAB_GlobleValue",10383,"Value") then 
    		local effect = GameEffect.createEffect(self,4,107,nil,nil,false,true)
			effect:setScale(0.8)
		    effect:setPosition(cc.p(self.Panel_rare_effect:getContentSize().width / 2, self.Panel_rare_effect:getContentSize().height / 2))
		    effect:setAnimation(0,"holdon",true)
		    effect:addTo(self.Panel_rare_effect)
	    end 
	    g_loadTextureByCode(self.Image_aptitude,"res/icon/UIAttribute/attribute_1001"..".png",self)
	else
		g_loadTextureByCode(self.Image_aptitude,"res/icon/UIAttribute/attribute_1000"..".png",self)

	end
	self.nodes.Text_aptitude_des:setString(g_getStrById(2918) ..localHeroData.s_ShowQuality)
	-- dump(localHeroData)
	self.Text_culture_power:setString(self.heroData.fight)
	self.Image_culture_attribute:loadTexture(self.HeroTypes[localHeroData.HeroType],1)
	self.Text_culture_level:setColor(g_convertColor("79BEFE"))
	-- self.nodes.Image_lv_max:hide()
	if GAME_NAME == "xiyou" then
		self.Text_culture_lv_now:setString(self.heroData.lv)
		self.Text_culture_level:setString("/"..maxLv)
	else
		if not self.lv then 
			self.lv = g_createRichLabelByCopy(self.nodes.Text_culture_level, '',OUTLINE_FLAG, '#000000')
		end
		self.lv:setString(g_getStrById(20).. self.heroData.lv.."/"..maxLv)
		self.Text_culture_level:setColor(cc.c3b(255,255,255))
		if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
			for i,v in pairs(ResonanceCache.resonate) do
				if v.heroid == self.heroData.id then
					-- self.Text_culture_level:setColor(g_convertColor("79BEFE"))
					-- self.nodes.Image_lv_max:hide()
					self.lv:setString(string.format( g_getStrById(3976), self.heroData.lv,maxLv))
					break
				end
			end
		end
	end
	-- local star = nil
	-- if self.heroData.lv == maxLv then
	-- 		star =LocalData.elevateStarModel[localHeroData.StarID]

	-- end
	-- dump(self.heroData.lv,maxLv)
	-- print(self.heroData.star , star[#star].StarLevel,"self.heroData.star < star[#star].StarLevel")
	-- print("=================")
	if self.heroData.lv >= maxLv  then
		g_seekWidgetByName(self._root,"Image_lv_max"):show()
		-- self.Button_goto_star:show()
	else
		g_seekWidgetByName(self._root,"Image_lv_max"):hide()
		-- self.Button_goto_star:hide()
	end
	
	self.Text_cul_attribute_des:setString(localHeroData.s_HeroTypeInfo)

	self.Text_cul_attacknumber:setString(self:getAttack())
	self.Text_lifenumber:setString(self:getHP())
	self.Text_defensenumber:setString(self:getDefense())
	self.Text_speednumber:setString(self:getSpeed())
	local skillNum = 0
	for i,v in ipairs(self.Image_skill_bgs) do
		local skillNetInfo = self.heroData.fixed_skill[i]
		local Image_skill_icon = g_seekWidgetByName(v,"Image_skill_icon")
		g_disGray(v)
		g_disGray(Image_skill_icon)

		if localHeroData.u_SkillID[i] and localHeroData.u_SkillID[i] ~= 0 and skillNetInfo then
			skillNum = skillNum  + 1
			local nowLv = skillNetInfo.lv
			if nowLv == 0 then
				nowLv = 1
			end
			local skillGroupId = localHeroData.u_SkillID[i]
			dump(skillGroupId)
			local skillInfo = LocalData.skillModel[skillGroupId][nowLv]
			local icon = skillInfo.Icon
			local Quality = skillInfo.Quality
			v:show()
			local Text_skill_lv = g_seekWidgetByName(v,"Text_skill_lv")
			g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",nil,{skillGroupId,nowLv,skillNetInfo.unlock})
			end)
			if GAME_NAME == "xiyou" then
			else
				v:loadTexture("quality_bg_" .. Quality .. ".png",1)
			end
			Text_skill_lv:setString(nowLv)
			if skillNetInfo.unlock == 0 then
				g_gray(v)
				g_gray(Image_skill_icon)
			end
		else
			v:hide()
		end
	end

	if GAME_NAME == "xiyou" then
		if skillNum == 2 then
			self.Image_skill_bgs[1]:setPosition(self.Image_skill_bgs[2].initPos)
			self.Image_skill_bgs[2]:setPosition(self.Image_skill_bgs[3].initPos)
		elseif skillNum == 3 then
			self.Image_skill_bgs[1]:setPositionX(self.Image_skill_bgs[1].initPos.x + (self.Image_skill_bgs[2].initPos.x - self.Image_skill_bgs[1].initPos.x)/2)
			self.Image_skill_bgs[2]:setPositionX(self.Image_skill_bgs[2].initPos.x + (self.Image_skill_bgs[3].initPos.x - self.Image_skill_bgs[2].initPos.x)/2)
			self.Image_skill_bgs[3]:setPositionX(self.Image_skill_bgs[3].initPos.x + (self.Image_skill_bgs[4].initPos.x - self.Image_skill_bgs[3].initPos.x)/2)
		elseif skillNum == 4 then
			for i,v in ipairs(self.Image_skill_bgs) do
				v:setPosition(v.initPos)
			end
		end
	end

	self.Text_heroname:setString(localHeroData.s_Name)
	
	if self.heroData.skinid > 0 then
		g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..g_tab('TAB_Skin', self.heroData.skinid, 's_ModelId')..".png",self)
	else
		g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..".png",self)
	end
	g_realease_cname_textures()
	if GAME_NAME == "xiyou" then

		if self.lastHeroAmaId ~= starMd.PictureID then
			local effect  = GameEffect.createEffect(self,5,starMd.PictureID,nil,nil,false)
			self.Panel_hero_effect:removeAllChildren()
			effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
			effect:addTo(self.Panel_hero_effect)
			self.lastHeroAmaId = starMd.PictureID
		end
	end
	self.Image_camp:loadTexture(self.raceImgs[localHeroData.HeroRace],1)

	local lvData = g_tab("TAB_HeroExp",self.heroData.lv)

	-- lvData.Exp 
	-- lvData.u_Consume
	local haveExp = g_player.hero_exp
	local haveGold = g_player.gold
	local nowLv ,lv ,costExp,costGoldNum = self:getHeroCanLvUp(self.heroData,haveExp,haveGold,self.heroData.lv,0,0,0)
	print("nowLv",nowLv, lv)
	self.Text_heroexp_num:setString(g_getBigNumString(g_player.hero_exp).."/"..g_getBigNumString(costExp))
	self.Text_coins_num:setString(g_getBigNumString(g_player.gold).."/"..g_getBigNumString(costGoldNum))
	if g_player.hero_exp < costExp then
		self.Text_heroexp_num:setColor(cc.c3b(255,96,96))
	else
		self.Text_heroexp_num:setColor(cc.c3b(49,218,104))
	end
	if g_player.gold < costGoldNum then
		self.Text_coins_num:setColor(cc.c3b(255,96,96))
	else
		self.Text_coins_num:setColor(cc.c3b(49,218,104))
	end
	if lv == 0  then
		self.Text_lv_up:setString(g_getStrById(132)) --升级
		
	elseif lv == 1 then
		self.Text_lv_up:setString(g_getStrById(132)) --升级
	else
		-- if self.heroData.lv >= 100 then
		-- 	self.Text_lv_up:setString(string.format(g_getStrById(22),1)) --升%s级
		-- else
			self.Text_lv_up:setString(string.format(g_getStrById(22),lv)) --升%s级	
		-- end
	end
	-- self.Panel_money:hide()
	-- print("0000000000000")
	-- if GAME_NAME == "xiyou" then
	-- 	if self.Button_lv_up:isVisible() then
	-- 		self.Panel_money:show()
	-- 	else
	-- 		self.Panel_money:hide()
	-- 		print("11111111111111")
	-- 	end

	-- else
		if not self.Button_cultrue:isBright() then
			self.Panel_money:show()
			-- print("11111111111111")
		end
	-- end
	if self.heroData.lv >= breakMd.MaxLevel then
		self.Text_lv_up:setString(g_getStrById(133))--进阶
		self.Panel_money:hide()
		if not LocalData.getHeroBreakInfo(localHeroData.BreakID,self.heroData.breaklv+1) then
			self.Button_lv_up:hide()
		end
	end

	self:drawEeleExclusive()
	
	self:setStarlvLimit()
	self.Button_goto_star:hide()
	if self.heroData.lv >= starMd.Level then
		self.Text_lv_up:setString(g_getStrById(27)) --升星
		if not LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star + 1) then
			self.Button_lv_up:hide()
			self.Button_goto_star:hide()
		end	
		self.Panel_money:hide()

		self.Button_lv_up:hide()
		if self.heroData.lv >= maxLv  then
			local star = nil
			if self.heroData.lv == maxLv then
				 star =LocalData.elevateStarModel[localHeroData.StarID]

			end
			if not self.Button_cultrue:isBright() and star and self.heroData.star < star[#star].StarLevel and self.starlvlimit ~= -1 then
				if self.Button_star:isVisible() then
					self.Button_goto_star:show()
				end
				
				print("===============+++++++1")
			else
				self.Button_goto_star:hide()
				print("===============+++++++2")
			end

		end
	end
	self.Button_rebirth:show()
	if self.heroData.lv <=1 then
		self.Button_rebirth:hide()
	end
	self:addReddot(self.__cname, self.Button_lv_up, -10, -6, HeroCache.reddotHeroUpper, 1, self.heroData)
	self:addReddot(self.__cname, self.Button_cultrue, -10, -6, HeroCache.reddotHeroUpper, 1, self.heroData)
	self:addReddot(self.__cname, self.Button_equip, -10, -6, HeroCache.reddotHeroEquip, 1, self.heroData)
	self:addReddot(self.__cname, self.Button_star, -10, -6, HeroCache.reddotHeroStar, 1, self.heroData)
	self:addReddot(self.__cname, self.Button_skin_btn, -16, -25, SkinCache.reddotSkinEachNotline, 3, self.heroData)
	self:addReddot(self.__cname, self.Button_gift, -10, -6, HeroCache.reddotTalent, 3, self.heroData, self.heroData.id)
	self:addReddot(self.__cname, self.Button_treasure, -10, -6, HeroCache.reddotHeroTreasure, 1, self.heroData)
	-- self:addReddot(self.__cname, self.Button_next,-10, -6, HeroCache.reddotHeroLockNextStar, 1, {hero = self.heroData})
	self:addReddot(self.__cname, self.Button_next, -10, -6, HeroCache.reddotHeroStar, 1, self.heroData)
	self:showReddot()
	self:drawBtns()

	g_seekWidgetByName(self._root,"Image_level_over"):hide()
	if self.heroData.lv >= maxLv and not self.Button_cultrue:isBright() then
		local stated = false
		-- g_seekWidgetByName(self._root,"Image_level_over"):show()
		for i,v in ipairs(ResonanceCache.resonate) do
			if v.heroid == self.heroData.id then
				self.Button_goto_star:hide()
				g_seekWidgetByName(self._root,"Image_level_over"):hide()
				break
			end
		end
		if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
			for i,v in pairs(ResonanceCache.resonate) do
				if v.heroid == self.heroData.id then
					self.Button_goto_star:hide()
					g_seekWidgetByName(self._root,"Image_level_over"):hide()
					break
				end
			end
		end
	end

	print(self.heroData.shapeid,"self.heroData.shapeid")
	if not self.heroData.shapeid or  self.heroData.shapeid == 0 then
		self.nodes.Image_next_puls_bg:hide()
	elseif self.heroData.shapeid ~= 0 then
		self.nodes.Image_next_puls_bg:show()
		local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
		local data = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star,1)
		dump(data.u_Rune)
		local index = 1
		for i,v in ipairs(data.u_Rune) do
			if self.heroData.shapeid == v then
				index = i
				break
			end	
		end
		-- print("11111111111111",index)
		if index == 1 then
			self.Button_next_att:loadTextureNormal('ui_myhero_208.png',1)
			self.Button_next_att:loadTexturePressed('ui_myhero_208.png',1)

		else
			self.Button_next_att:loadTextureNormal('ui_myhero_207.png',1)
			self.Button_next_att:loadTexturePressed('ui_myhero_207.png',1)
			if self.heroData.configid == 61503 then
				self.Button_next_att:loadTextureNormal('common_402.png',1)
				self.Button_next_att:loadTexturePressed('common_402.png',1)
			end
		end		

	end		
end

function UIMyHero:lockAll()
	local isLock = false
	-- for i=1,4 do
	-- 	if not  g_isFinishByIndex(self.heroData.stepbits,i) then
	-- 		isLock = false
	-- 	end	
	-- end
	if self.heroData.star == 17 or self.heroData.star == 22 then
		isLock = true
	end	
	return isLock
end

function UIMyHero:heroLvUp()
	if g_manager:find("UIWeakGuide") then
		-- if g_main_task_id and g_tab("TAB_GuideTask",g_main_task_id,"Type") == 12 then
			g_checkWeakGuideOver()
		-- end
	end
	local haveExp = g_player.hero_exp
	local haveGold = g_player.gold
	local nowLv ,lv ,costExp,costGoldNum = self:getHeroCanLvUp(self.heroData,haveExp,haveGold,self.heroData.lv,0,0,0)
	-- if lv == 0 then
		if haveExp < costExp then
			print("经验不足")
			g_showItemNotEnough(8005)
			self.Button_lv_up_touch = false
			return
		end
		if haveGold < costGoldNum then
			print("金币不足")
			g_showItemNotEnough(8001)
			self.Button_lv_up_touch = false
			return
		end
	-- end
	print("=====lv===",lv,self.heroData.lv)
	-- if self.heroData.lv >= 100 then
	-- 	lv = 1
	-- end
	
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	local starMd = LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star)
	local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID,self.heroData.breaklv)
	if self.heroData.lv >= starMd.Level then
		print('去升星')
		self:setStarlvLimit()
		if self.starlvlimit ~= 0 then
			if self:haveMoreStarHero(self.heroData.star) then
				self:showStar()
			else
				self:showBaseinfo()
			end
		else
			self:showStar()
		end
		self.Button_lv_up_touch = false
		return
	end
	if self.heroData.lv >= breakMd.MaxLevel then
		print("需要进阶")
		g_openDlgWithName("UIMyHeroAdvance",nil,{heroData = self.heroData})
		self.Button_lv_up_touch = false
		return
	end
	self.lastLvupHeroData = table.clone(self.heroData)
	local reader = hero_pb.MSG_HERO_UP_LV_REQ()
	reader.hero_id = self.heroData.id
	reader.num = lv
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UP_LV_REQ,reader)
end

--改为全局算消耗，勿加self
function UIMyHero:getHeroCanLvUp(heroData,haveExp,haveGold,nowLv,lv,costExp,costGoldNum)
	if lv == 5 then
		return nowLv,lv,costExp,costGoldNum
	end
	local localHeroData = g_tab("TAB_Hero",heroData.configid)
	local starMd = LocalData.getHeroBaseInfo(heroData.configid,heroData.star)
	local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID,heroData.breaklv)
	local maxLv = math.min(starMd.Level,breakMd.MaxLevel)
	if nowLv >= maxLv then
		return nowLv,lv,costExp,costGoldNum
	end
	local lvData = g_tab("TAB_HeroExp",nowLv)
	if heroData.lv >= 0 then
		if haveExp - lvData.Exp >= 0 and haveGold >= lvData.u_Consume[1][2] then
			nowLv = nowLv + 1
			lv = lv + 1
			costExp = lvData.Exp + costExp
			costGoldNum = lvData.u_Consume[1][2] + costGoldNum
			return UIMyHero:getHeroCanLvUp(heroData, haveExp - lvData.Exp,haveGold - lvData.u_Consume[1][2],nowLv,lv,costExp,costGoldNum)
		end
	
		if nowLv == heroData.lv then
			costExp = lvData.Exp + costExp
			costGoldNum = lvData.u_Consume[1][2] + costGoldNum
		end
	else
		lv = 1
		costExp = lvData.Exp
		costGoldNum = lvData.u_Consume[1][2] + costGoldNum
	end
	

	return nowLv,lv,costExp,costGoldNum
end

function UIMyHero:getAttack( ... )
	local num = 0
	for i,v in ipairs(self.heroData.attribute) do
		if v.id == 19 then
			num =  v.value
		end
	end
	return num
end

function UIMyHero:getHP( ... )
	local num = 0
	for i,v in ipairs(self.heroData.attribute) do
		if v.id == 18 then
			num =  v.value
		end
	end
	return num
end

function UIMyHero:getDefense( ... )
	local num = 0
	for i,v in ipairs(self.heroData.attribute) do
		if v.id == 20 then
			num =  v.value
		end
	end
	return num
end

function UIMyHero:getSpeed( ... )
	local num = 0
	for i,v in ipairs(self.heroData.attribute) do
		if v.id == 21 then
			num =  v.value
		end
	end
	return num
end
-- TAB_Attribute[2] = {'基础攻击', 1, 1, 2, 1, 1, 6, 0, 0.2}
-- TAB_Attribute[3] = {'基础生命', 1, 1, 0.4, 1, 0, 1, 0, 0.04}
-- TAB_Attribute[4] = {'基础防御', 1, 1, 2.4, 0, 0, 1, 0, 0.24}
-- TAB_Attribute[5] = {'基础速度', 1, 1, 6.5, 1, 1, 1, 0, 0.65}

function UIMyHero:showMoreBaseInfo( ... )
	g_openDlgWithName("UIMyHeroAttribute",DlgManager._border,self.heroData)
end

function UIMyHero:showBaseinfo( ... )
	g_seekWidgetByName(self._root,"Image_level_over"):hide()
	self._actions:play("windows_action_0",false)
	self.Panel_culture:show()
	self.Button_rebirth:show()
	if self.heroData.lv <= 1 then
		self.Button_rebirth:hide()
	end
	self.Button_soul:hide()
	if self.Button_aidproject then
		self.Button_aidproject:hide()
	end
	if  self.Button_lv_up then 
		self.Button_lv_up:show()
		self.Panel_money :show()
		self.Text_heroexp_num :show()
		self.Text_coins_num :show()
	end

	-- if GAME_NAME == "xiyou" then
	-- 	self.Panel_equip:show()
	-- 	self.Button_equip_up:show()
	-- 	self:showEquip()
	-- else

		self.Panel_equip:hide()
		self.Button_equip_up:hide()
	-- end
	self.Panel_gift:hide()
	if self.Panel_aid then
		self.Panel_aid:hide()
	end
	self.Image_gift_left:hide()
	self.Button_previewing:hide()
	self.Button_skillshop:hide()
	self.Panel_star_up:hide()

	self.Button_tre_list:hide()
	self.Button_tre_get:hide()
	self.Button_tre_shop:hide()
	self.Button_next_get:hide()
	if self.Panel_star_money then
		self.Panel_star_money :hide()
		self.Text_star_itemexp_num :hide()
		self.Image_star_itemexp:hide()
		self.Button_star_lv_up :hide()
		g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):hide()
		self.Button_star_lv_cost :hide()
		self.Text_star_lv_cost:hide()
		self.Text_star_go :hide()
	end	
	self.Button_treasure:setBright(true)
	self.Panel_treasure:hide()
	self.Button_cultrue:setBright(false)
	self.Button_equip:setBright(true)
	self.Button_star:setBright(true)
	self.Button_gift:setBright(true)
	self.Button_next:setBright(true)
	self.Button_next:getVirtualRenderer():setState(0)
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:getVirtualRenderer():setState(1)
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:getVirtualRenderer():setState(1)
			end	
		end	
	end	
	self.nodes.Image_next_unlock:hide()
	self:drawBaseInfo()

	--界面屏蔽
	if self.heroData.lv == 1 then
		self.nodes.Button_rebirth:hide()
	else
		self.nodes.Button_rebirth:show()
	end
	self.nodes.Text_no_up:hide()
	g_disGray(self.nodes.Button_lv_up)
	-- self.nodes.Button_lv_up:show()
	for i,v in ipairs(ResonanceCache.resonate) do
		if v.heroid == self.heroData.id then
			self.nodes.Button_rebirth:hide()
			self.nodes.Text_no_up:hide()
			self.nodes.Panel_resonance:show()
			self.nodes.Button_lv_up:hide()
			if self.nodes.Text_lv_up:getString() == g_getStrById(133) then
				self.nodes.Text_no_up:setString(g_getStrById(1510))
				self.nodes.Text_resonancing:setString(g_getStrById(1510))
			else
				self.nodes.Text_no_up:setString(g_getStrById(1509))
				self.nodes.Text_resonancing:setString(g_getStrById(1509))
			end
			self.nodes.Button_lv_up:hide()
			g_gray(self.nodes.Button_lv_up)
			break
		end
	end
	if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
		for i,v in pairs(ResonanceCache.resonate) do
			if v.heroid == self.heroData.id then
				self.nodes.Button_rebirth:hide()
				self.nodes.Text_no_up:hide()
				self.nodes.Panel_resonance:show()
				self.nodes.Button_lv_up:hide()
				if self.nodes.Text_lv_up:getString() == g_getStrById(133) then
					self.nodes.Text_no_up:setString(g_getStrById(1510))
					self.nodes.Text_resonancing:setString(g_getStrById(1510))
				else
					self.nodes.Text_no_up:setString(g_getStrById(1509))
					self.nodes.Text_resonancing:setString(g_getStrById(1509))
				end
				self.nodes.Button_lv_up:hide()
				g_gray(self.nodes.Button_lv_up)
				break
			end
		end
	end
	if self._args.uifrom == 'UIResonanceUnloads' then
		self.nodes.Button_left:hide()
		self.nodes.Button_right:hide()
	end
end

function UIMyHero:haveMoreStarHero(starlv)
	for i,v in ipairs(HeroCache.starNum) do
		if i > starlv and v > 0 then
			return true
		end
	end
end

-- 0常亮显示 -1不显示 -2置灰显示
function UIMyHero:showStar( sender )
	if self.starlvlimit == -2 then
		if self:haveMoreStarHero(self.heroData.star) then
		else
			local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
			local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
			dump(nowStarData.u_NeedStar)
			local upnum = self:funcHaveStarnums(nowStarData.u_NeedStar)
			if self.heroData.star == 10 then
				return g_openTips(string.format(g_getStrById(2831), upnum))
			elseif self.heroData.star == 11 then
				return g_openTips(string.format(g_getStrById(2832), upnum))
			elseif self.heroData.star == 12 then
				return g_openTips(string.format(g_getStrById(2833), upnum))
			end
			return 
		end
	end
	if g_manager:find("UIWeakGuide")  then
		g_checkWeakGuideOver(sender)
	end
	if not LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star + 1) then
		self:showBaseinfo()
		return
	end
	self.Button_soul:hide()
	if self.Button_aidproject then
		self.Button_aidproject:hide()
	end
	self.Button_rebirth:hide()
	self.nodes.Text_no_up:hide()
	self.nodes.Panel_resonance:hide()
	self.Panel_culture:hide()
	-- if GAME_NAME == "xiyou" then
	-- 	self.Button_lv_up:hide()
	-- else
		self.Button_lv_up:hide()
		self.Panel_money :hide()
		self.Text_heroexp_num :hide()
		self.Text_coins_num :hide()
	-- end
	self.Button_goto_star:hide()
	-- if GAME_NAME == "xiyou" then
	-- else

		self.Panel_equip:hide()
		self.Button_equip_up:hide()
	-- end
	self.Panel_gift:hide()
	if self.Panel_aid then
		self.Panel_aid:hide()
	end
	self.Image_gift_left:hide()
	self.Button_previewing :hide()
	self.Button_skillshop:hide()
	self.Panel_star_up:show()
	self.Button_tre_list:hide()
	self.Button_tre_get:hide()
	self.Button_tre_shop:hide()
	self.Panel_star_money :show()
	self.Text_star_itemexp_num :show()
	self.Image_star_itemexp:show()
	self.Button_star_lv_up :show()
	g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):show()
	self.Button_star_lv_cost :show()
	self.Text_star_lv_cost:show()
	self.Text_star_go :show()
	-- self.nodes.Panel_hero_unique:hide()
	g_seekWidgetByName(self._root,"Image_level_over"):hide()
	self.Button_treasure:setBright(true)
	self.Panel_treasure:hide()
	self.Button_cultrue:setBright(true)
	self.Button_equip:setBright(true)
	self.Button_star:setBright(false)
	self.Button_gift:setBright(true)
	self.Button_next:setBright(true)
	self.Button_next:getVirtualRenderer():setState(0)
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:getVirtualRenderer():setState(1)
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:getVirtualRenderer():setState(1)
			end	
		end	
	end	
	self.nodes.Image_next_unlock:hide()
	self:setResonateState()
	self:drawStar()
	-- if GAME_NAME == "xiyou" then
	-- 	print("self.Panel_star_skill",self.Panel_star_skill:isVisible())
	-- 	if self.Panel_star_skill:isVisible() then
	-- 		self._actions:play("windows_action_3",false)
	-- 	else
	-- 		self._actions:play("windows_action_4",false)
	-- 	end
	-- else
		self._actions:play("windows_action_3",false)
	-- end
end

function UIMyHero:starUpRequest()
	dump(self.heroData.id)
	print(g_player.ready_prophet_heroid)

	if self.starlvlimit == -2 then
		local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
		local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
		local upnum = self:funcHaveStarnums(nowStarData.u_NeedStar)
		if self.heroData.star == 10 then
			return g_openTips(string.format(g_getStrById(2831), upnum))
		elseif self.heroData.star == 11 then
			return g_openTips(string.format(g_getStrById(2832), upnum))
		elseif self.heroData.star == 12 then
			return g_openTips(string.format(g_getStrById(2833), upnum))
		end
	end

	if self.heroData.id == g_player.ready_prophet_heroid then
		-- g_openTips()
		g_showTipsById(2029)
		return 
	end
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
	-- dump(nowStarData)
	if not ItemCache.checkItemEnough(nowStarData.u_Consume2) then
		print("道具不足11")
		g_showItemNotEnough(nowStarData.u_Consume2)
		return
	end
	for i,v in ipairs(nowStarData.u_Consume1) do
		for k,m in ipairs(v) do
			if v[3] > #self.starUpNeedHeros[i] then
				print("道具不足22")
				g_showTipsById(271)
				-- g_showItemNotEnough(nowStarData.u_Consume2)
				return
			end
		end
	end
	
	self.lastStarHeroData = table.clone(self.heroData)
	local reader = hero_pb.MSG_HERO_UP_STAR_REQ()
	reader.hero_id = self.heroData.id
	for i,v in ipairs(self.starUpNeedHeros) do
		if #v ~= 0 then
			local cost = reader.cost:add() -- 数组中的元素是对象，用add来添加
			for k,m in ipairs(v) do
				if m.id == g_player.ready_prophet_heroid then
					g_showTipsById(2029)
					return
				end
				local costdata = cost.costdata:add()
				costdata.ctype = m._type
				costdata.id = m.id
				
			end
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UP_STAR_REQ,reader)
end

function UIMyHero:drawStar( ... )
	if not self.Text_star_power then
		self.Text_star_power = g_seekWidgetByName(self.Panel_star_up,"Text_star_power")
		self.Panel_star_now = g_seekWidgetByName(self._root,"Panel_star_now")
		self.Image_arrow = g_seekWidgetByName(self._root,"Image_arrow")
		self.Panel_star_next = g_seekWidgetByName(self._root,"Panel_star_next")

		self.Panel_star_now_high = g_seekWidgetByName(self._root,"Panel_star_now_high")
		self.Text_star_lv_hight = g_seekWidgetByName(self.Panel_star_now_high,"Text_star_lv")
		self.Panel_star_next_high = g_seekWidgetByName(self._root,"Panel_star_next_high")
		self.Text_star_lv_next_hight = g_seekWidgetByName(self.Panel_star_next_high,"Text_star_lv")

		self.Panel_star_skill = g_seekWidgetByName(self._root,"Panel_star_skill")
		self.Image_skill_bg_now = g_seekWidgetByName(self.Panel_star_skill,"Image_skill_bg_now")
		self.Image_skill_bg_next = g_seekWidgetByName(self.Panel_star_skill,"Image_skill_bg_next")
		self.Text_skill_att = g_seekWidgetByName(self._root,"Text_skill_att")
		self.Text_level_des = g_seekWidgetByName(self.Panel_star_up,"Text_level_des")
		self.Text_skill_des = g_seekWidgetByName(self.Panel_star_up,"Text_skill_des")
		self.Panel_skill_all_add = g_seekWidgetByName(self.Panel_star_up,"Panel_skill_all_add")
		self.Text_level_next = g_seekWidgetByName(self.Panel_star_up,"Text_level_next")
		self.Text_level_now = g_seekWidgetByName(self.Panel_star_up,"Text_level_now")
		self.Text_skilllv_now = g_seekWidgetByName(self.Panel_star_up,"Text_skilllv_now")
		self.Text_skilllv_next = g_seekWidgetByName(self.Panel_star_up,"Text_skilllv_next")

		if GAME_NAME == "xiyou" then
			self.Text_skill_att=g_createRichLabelByCopy(self.Text_skill_att,"")
		end

		-- self.Panel_star_money = g_seekWidgetByName(self._root,"Panel_star_money")
		-- self.Text_star_itemexp_num = g_seekWidgetByName(self._root,"Text_star_itemexp_num")
		-- self.Image_star_itemexp = g_seekWidgetByName(self._root,"Image_star_itemexp")
		-- self.Button_star_lv_up = g_seekWidgetByName(self._root,"Button_star_lv_up",handler(self,self.starUpRequest))
		-- g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up")
		-- self.Button_star_lv_cost = g_seekWidgetByName(self._root,"Button_star_lv_cost",handler(self,self.starUpRequest))
		-- self.Text_star_lv_cost = g_seekWidgetByName(self._root,"Text_star_lv_cost")
		-- self.Text_star_go = g_seekWidgetByName(self._root,"Text_star_go")

		self.Panel_useheros = {
			g_seekWidgetByName(self.Panel_star_up,"Panel_usehero_1"),
			g_seekWidgetByName(self.Panel_star_up,"Panel_usehero_2"),
			g_seekWidgetByName(self.Panel_star_up,"Panel_usehero_3"),
		}
		self.Text_star_res = g_seekWidgetByName(self.Panel_star_up,"Text_star_res")
	end
	self.Text_star_power:setString(self.heroData.fight)
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
	local nextStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star+1)

	g_setStar(self.Panel_star_now,self.Panel_star_now_high,self.heroData.star)
	g_setStar(self.Panel_star_next,self.Panel_star_next_high,self.heroData.star+1)

	local datas = self:getSkillUp()
	if not datas then
		self:showStar()
		return
	end
	self.Text_level_now:setString(nowStarData.MaxLevel)
	self.Text_level_next:setString(nextStarData.MaxLevel)

	if GAME_NAME == "xiyou" then
		self.Image_skill_bg_next:hide()
	end
	if #datas == 0 or #datas == 4 then
		self.isMove = true
		self.Panel_star_skill:hide()
		self.Panel_skill_all_add:hide()
		if #datas ~=0 then
			self.Panel_skill_all_add:show()
			self.Text_skilllv_now:setString(datas[1]._now)
			self.Text_skilllv_next:setString(datas[1]._next)
		end
	else
		self.Panel_star_skill:show()
		self.Panel_skill_all_add:hide()
		local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
		local skillGroupId = localHeroData.u_SkillID[datas[1].index]
		local skillInfo = LocalData.skillModel[skillGroupId][datas[1]._now]
		local icon = skillInfo.Icon
		local Quality = skillInfo.Quality
		local Image_star_skill_icon = g_seekWidgetByName(self.Image_skill_bg_now,"Image_star_skill_icon")
		local Text_star_skill_lv = g_seekWidgetByName(self.Image_skill_bg_now,"Text_star_skill_lv")
		print("------1---","res/icon/Skill/skill_"..icon ..".png")
		g_loadTextureByCode(Image_star_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
		UIBase:addTouchEventListenerWithType(Image_star_skill_icon,function()
			g_openDlgWithName("UITipsSkill",nil,{skillGroupId,datas[1]._now,1})
		end)
		if GAME_NAME == "xiyou" then
		else
			self.Image_skill_bg_now:loadTexture("quality_bg_" .. Quality .. ".png",1)
		end
		Text_star_skill_lv:setString(datas[1]._now)


		local Image_star_skill_icon = g_seekWidgetByName(self.Image_skill_bg_next,"Image_star_skill_icon")
		local Text_star_skill_lv = g_seekWidgetByName(self.Image_skill_bg_next,"Text_star_skill_lv")
		print("------2---","res/icon/Skill/skill_"..icon ..".png")
		g_loadTextureByCode(Image_star_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
		if GAME_NAME == "xiyou" then
		else
			self.Image_skill_bg_next:loadTexture("quality_bg_" .. Quality .. ".png",1)
		end
		Text_star_skill_lv:setString(datas[1]._next)
		UIBase:addTouchEventListenerWithType(Image_star_skill_icon,function()
			g_openDlgWithName("UITipsSkill",nil,{skillGroupId,datas[1]._now+1,0})
		end)
		
	end
	print("nowStarData.s_Explain",nowStarData.s_Explain)
	self.Text_skill_att:setString(nowStarData.s_Explain)

	if GAME_NAME == "xiyou" then
	else
		if not self.nodes.Panel_skill_all_add:isVisible() then
			self.Text_skill_att:setPositionY(self.nodes.Panel_skill_all_add:getPositionY() + self.nodes.Panel_skill_all_add:getContentSize().height - self.nodes.Text_skill_att:getContentSize().height)
		else
			self.Text_skill_att:setPositionY(self.nodes.Panel_skill_all_add:getPositionY() - self.nodes.Text_skill_att:getContentSize().height)
		end
	end
	if #nowStarData.u_Consume2 == 2 and #nowStarData.u_Consume1 == 3 then --显示4个消耗布局
		self.nodes.Panel_expends:hide()
		self.nodes.Panel_expends_high:show()
	else
		self.nodes.Panel_expends:show()
		self.nodes.Panel_expends_high:hide()
	end
	if GAME_NAME == "xiyou" then
	else
		if self.nodes.Panel_star_skill:isVisible() then
			self.nodes.Panel_star_skill:setPositionY(self.nodes.Text_skill_att:getPositionY() - self.nodes.Panel_star_skill:getContentSize().height)
			if self.nodes.Panel_expends:isVisible() then
				self.nodes.Panel_expends:setPositionY(self.nodes.Panel_star_skill:getPositionY() - 10)
				self.nodes.Text_star_res:setPositionY(self.nodes.Panel_expends:getPositionY() - self.nodes.Panel_expends:getContentSize().height - 10)
			else
				self.nodes.Panel_expends_high:setPositionY(self.nodes.Panel_star_skill:getPositionY() - 10)
				self.nodes.Text_star_res:setPositionY(self.nodes.Panel_expends_high:getPositionY() - self.nodes.Panel_expends_high:getContentSize().height - 10)
			end
		else
			if self.nodes.Panel_expends:isVisible() then
				self.nodes.Panel_expends:setPositionY(self.nodes.Text_skill_att:getPositionY() - 10)
				self.nodes.Text_star_res:setPositionY(self.nodes.Panel_expends:getPositionY() - self.nodes.Panel_expends:getContentSize().height - 10)
			else
				self.nodes.Panel_expends_high:setPositionY(self.nodes.Text_skill_att:getPositionY() - 10)
				self.nodes.Text_star_res:setPositionY(self.nodes.Panel_expends_high:getPositionY() - self.nodes.Panel_expends_high:getContentSize().height - 10)
			end
		end
		self.nodes.Image_star_left:setContentSize(self.nodes.Image_star_left:getContentSize().width, self.nodes.Image_star_left:getPositionY() - (self.Text_star_res:getPositionY() - self.Text_star_res:getContentSize().height - 10))
	end

	-- dump(nowStarData.u_Consume1)
	-- dump(nowStarData.u_Consume2)

	self.Panel_money:hide()
	print("44444444444")
	if nowStarData.u_Consume2[1][1] then
		self.Panel_star_money:show()
		self.Button_star_lv_cost:show()
		self.Button_star_lv_up:hide()
		-- self.Text_star_lv_cost:setString(nowStarData.u_Consume2[1][2]..g_getStrById(27))
		self.Text_star_lv_cost:setString(g_getStrById(27))
		self.Text_star_go:hide()
		self.Text_star_itemexp_num:setString(g_getBigNumString(ItemCache.getItemCount(nowStarData.u_Consume2[1][1]))  .."/"..g_getBigNumString(nowStarData.u_Consume2[1][2]))
		self.Text_star_itemexp_num:setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(nowStarData.u_Consume2[1][1]) < nowStarData.u_Consume2[1][2] then
			self.Text_star_itemexp_num:setColor(cc.c3b(165,42,42))
		end
		g_loadTextureByCode(self.Image_star_itemexp,"res/icon/Item/item_1001.png",self)
	else
		self.Panel_star_money:hide()
		self.Button_star_lv_cost:hide()
		self.Button_star_lv_up:show()
		self.Text_star_go:show()	
	end
	self:drawStarHeroNum()
end

function UIMyHero:setStarUpNeedHeros(datas)
	self.starUpNeedHeros = datas
end

function UIMyHero:drawStarHeroNum()
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	print('localHeroData.StarID,self.heroData.star')
	print(localHeroData.StarID,self.heroData.star)
	local allEnough = true
	local nowaddeds = {}
	local nowitemss = {}
	for i,v in ipairs(self.starUpNeedHeros) do --已经选择的
		if #v > 0 then
			for j,use in ipairs(v) do
				if use._type == 1 then
					table.insert(nowaddeds, use.id)
				elseif use._type == 0 then
					if not nowitemss[use.id] then
						nowitemss[use.id] = {total = ItemCache.getItemCount(ItemCache.getItemInfo(use.id).configid), use = 0}
					end
					nowitemss[use.id].use = nowitemss[use.id].use + 1
				end
			end
		end
	end
	local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
	local Panel_Expends = self.nodes.Panel_expends
	local Expends_Num = 3
	if self.nodes.Panel_expends_high:isVisible() then
		Panel_Expends = self.nodes.Panel_expends_high
		Expends_Num = 4
	end
	for i=1,Expends_Num do
		local needData = nowStarData.u_Consume1[i]
		local v = g_seekWidgetByName(Panel_Expends, 'Panel_usehero_'..i)
		dump(needData)
		if needData and needData[1] then
			v:show()
			local needRace = needData[1]
			local needStar = needData[2]
			local needNum  = needData[3]
			local needQuality  = needData[4]
			local Image_expends_bg 			= g_seekWidgetByName(v,"Image_expends_bg"):show()
			local Image_expends_icon 		= g_seekWidgetByName(v,"Image_expends_icon"):show()
			local Image_expends_special_lv 	= g_seekWidgetByName(v,"Image_expends_special_lv"):show()
			local Text_expends_num 			= g_seekWidgetByName(v,"Text_expends_num"):show()
			local Panel_expends_star 		= g_seekWidgetByName(v,"Panel_expends_star"):show()
			local Panel_expends_star_high 	= g_seekWidgetByName(v,"Panel_expends_star_high"):show()
			local Text_star_lv 				= g_seekWidgetByName(v,"Text_star_lv"):show()
			local Text_usehero_name 		= g_seekWidgetByName(v,"Text_usehero_name"):show()
			-- local needQuality = needStar
			-- if needQuality >= 6 then
			-- 	needQuality = 6
			-- end
			-- -1=不限制
			-- 0=本体
			-- 1=科学
			-- 2=魔法
			-- 3=格斗
			-- 4=神
			-- 5=魔
			Text_usehero_name:setString('')
			Image_expends_bg:removeAllChildren()
			Image_expends_bg:setTouchEnabled(false)
			Image_expends_bg:loadTexture("quality_bg_" .. needQuality .. ".png",1)
			if needRace == -1 then
				g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_0.png",self)
				Image_expends_special_lv:loadTexture(self.raceImgs[6],1)
			elseif needRace == 0 then
				local needConfigid = self.heroData.configid
				local Icon = LocalData.getHeroBaseInfo(needConfigid,needStar).Icon
				Text_usehero_name:setString(g_tab('TAB_Hero', needConfigid, 's_Name'))
				g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. Icon ..".png",self)
				local race = g_tab("TAB_Hero",self.heroData.configid,"HeroRace")
				dump(race)
				Image_expends_special_lv:loadTexture(self.raceImgs[race],1)

				if #self.starUpNeedHeros[i] == 0 then
					for j,k in ipairs(HeroCache.heroInfo) do
						-- print("=================",k.configid == self.heroData.configid,k.id ~= self.heroData.id,k.star == needStar,(not HeroCache.isInLineup(k.id)),k.id)
						if k.lock == 0 and k.configid == self.heroData.configid and k.id ~= self.heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
							if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
								local temp = {}
								temp._type = 1
								temp.id = k.id
								temp.lv = k.lv
								temp.configid = k.configid
								table.insert(self.starUpNeedHeros[i], temp)
								table.insert(nowaddeds, k.id)
							end
						end
					end
				end

			elseif needRace >= 1 and needRace <= 5 then
				g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_0.png",self)
				Image_expends_special_lv:loadTexture(self.raceImgs[needRace],1)
				-- 放置3星任意英雄的材料格，做如下优化
				-- 自动放入列表中的未锁定同系3星英雄，按列表顺序放入即可							
				-- 若可放入的未锁定同系3星英雄数量不足，则将可自动放入的英雄尽可能放入							
				-- 自动放入后，点击icon打开列表，需显示为已放入状态，并可通过点击取消放入							
				-- 已锁定的英雄不可自动放入，但玩家可选择手动放入
				if needStar == 3 and #self.starUpNeedHeros[i] == 0 then
					for j,k in ipairs(HeroCache.heroInfo) do
						if k.lock == 0 and k.id ~= self.heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'HeroRace') == needRace and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
							if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
								local temp = {}
								temp._type = 1
								temp.id = k.id
								temp.lv = k.lv
								temp.configid = k.configid
								table.insert(self.starUpNeedHeros[i], temp)
								table.insert(nowaddeds, k.id)
							end
						end
					end
				end
			else
				local needConfigid = needRace
				local Icon = LocalData.getHeroBaseInfo(needConfigid,needStar).Icon
				Text_usehero_name:setString(g_tab('TAB_Hero', needConfigid, 's_Name'))
				g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. Icon ..".png",self)
				local race = g_tab("TAB_Hero",needConfigid,"HeroRace")
				Image_expends_special_lv:loadTexture(self.raceImgs[race],1)

				if #self.starUpNeedHeros[i] == 0 then
					for j,k in ipairs(HeroCache.heroInfo) do
						if k.lock == 0 and k.configid == needConfigid and k.id ~= self.heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
							if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
								local temp = {}
								temp._type = 1
								temp.id = k.id
								temp.lv = k.lv
								temp.configid = k.configid
								table.insert(self.starUpNeedHeros[i], temp)
								table.insert(nowaddeds, k.id)
							end
						end
					end
				end
			end

			local haveNum = #self.starUpNeedHeros[i]
			if haveNum == 0 then
				g_gray(Image_expends_icon)
			else
				g_disGray(Image_expends_icon)
				-- dump(self.starUpNeedHeros)
				if self.starUpNeedHeros[i][1]._type == 0 then
					local a = g_tab("TAB_Item",ItemCache.getItemInfo(self.starUpNeedHeros[i][1].id).configid)
					g_loadTextureByCode(Image_expends_icon,"res/icon/Item/item_".. a.Icon ..".png",self)
				else
					local a = g_tab("TAB_Item",HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).configid)
					local d = LocalData.getHeroBaseInfo(HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).configid,a.Star)
					local skinid = HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).skinid
					local icon = d.Icon
					if skinid > 0 then
						icon = icon..g_tab('TAB_Skin', skinid, 's_ModelId')
					end
					g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. icon ..".png",self)
				end
			end
			Text_expends_num:setString(haveNum.."/"..needNum)

			if haveNum < needNum then
				allEnough = false
			end

			self:remReddot(v)
			if haveNum < needNum then
				local _canadd, _nowaddeds, _nowitemss = HeroCache.reddotHeroStar(1, self.heroData, nil, nil, nil, i, nowaddeds, nowitemss)
				if _nowaddeds then
					nowaddeds = _nowaddeds
					nowitemss = _nowitemss
				end
				if _canadd then
					self:addReddot(self.__cname, v, -2, -2, nil, 1, self.heroData.id, nil, 'noinsert')
				end
			end

			g_setStar(Panel_expends_star,Panel_expends_star_high,needStar)
			v.needRace = needRace 
			v.needStar = needStar 
			v.needNum  = needNum  
			v.index = i
			v.heroData = self.heroData
			UIBase:addTouchEventListenerWithType(v,handler(self,self.touchStarUpSelect))
		else
			v:hide()
		end
	end
	self:remReddot(self.Button_star_lv_up)
	self:remReddot(self.Button_star_lv_cost)
	if allEnough then
		if HeroCache.reddotHeroStar(1, self.heroData) then
			if self.Button_star_lv_up:isVisible() then
				self:addReddot(self.__cname, self.Button_star_lv_up, -10, -6, nil, 1, self.heroData.id, nil, 'noinsert')
			elseif self.Button_star_lv_cost:isVisible() then
				self:addReddot(self.__cname, self.Button_star_lv_cost, -10, -6, nil, 1, self.heroData.id, nil, 'noinsert')
			end
		end
	end

	-- 高级消耗
	if #nowStarData.u_Consume2 == 2 then
		local Extra_Item = g_seekWidgetByName(self.nodes.Panel_expends, 'Panel_usehero_3')
		if self.nodes.Panel_expends_high:isVisible() then
			Extra_Item = g_seekWidgetByName(self.nodes.Panel_expends_high, 'Panel_usehero_4')
		end
		Extra_Item:show()
		for i,v in ipairs(Extra_Item:getChildren()) do
			if v:getName() == 'Image_expends_bg' then
				v:removeAllChildren()
				local Item = G_ItemAll:icon({configid = nowStarData.u_Consume2[2][1]})
				Item:setScale(0.87)
				Item:hideCount()
				v:addChild(Item)
				if ItemCache.getItemCount(nowStarData.u_Consume2[2][1]) < nowStarData.u_Consume2[2][2] then
					Item:setGray()
				end
				g_showItemTips(v, {configid = nowStarData.u_Consume2[2][1]})
			elseif v:getName() == 'Text_expends_num' then
				v:setString(ItemCache.getItemCount(nowStarData.u_Consume2[2][1])..'/'..nowStarData.u_Consume2[2][2])
			else
				v:hide()
			end
		end
	end
end

function UIMyHero:touchStarUpSelect(sender)
	g_openDlgWithName("UIMyHeroUp",nil,{index = sender.index,needRace = sender.needRace,needStar = sender.needStar,needNum = sender.needNum,selectDatas = self.starUpNeedHeros,heroData =self.heroData,from = "UIMyHero"})
end

function UIMyHero:getSkillUp()
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star)
	local nextStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.heroData.star+1)
	if not nextStarData then
		return
	end

	local datas = {}
	for i,v in ipairs(nextStarData.u_Unlock) do
		for k,m in ipairs(nowStarData.u_Unlock) do
			if m[1]	== v[1] then
				if v[2] > m[2] then
					local data = {
						index = k,
						_now = m[2],
						_next = v[2]
					}
					table.insert(datas,data)
				end
			end
		end
	end
	-- dump(datas)
	return datas
end

function UIMyHero:showEquip(sender)
	if g_manager:find("UIWeakGuide")  then
		g_checkWeakGuideOver(sender)
	end
	self._actions:play("windows_action_1",false)
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Panel_culture:hide()
		self.Button_rebirth:hide()
	-- end
	self.nodes.Text_no_up:hide()
	self.nodes.Panel_resonance:hide()
	self.Button_soul:hide()
	if self.Button_aidproject then
		self.Button_aidproject:hide()
	end
	if self.heroData.star >=10 and #self.heroData.fixed_skill >= 4 then
		self.Button_soul:show()
		self:addReddot(self.__cname, self.Button_soul, -6, -6, HeroCache.reddotSoulTab, 1, self.heroData.id)
		self:showReddot()
	end
	if  self.Button_lv_up then
		-- if GAME_NAME == "xiyou" then
		-- else
			self.Button_lv_up:hide()
			self.Panel_money:hide()
			self.Text_heroexp_num :hide()
			self.Text_coins_num :hide()
			self.Panel_star_up:hide()
		-- end
	end
	self.Panel_equip:show()
	self.Button_equip_up:show()
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Panel_gift:hide()
		if self.Panel_aid then
			self.Panel_aid:hide()
		end
		self.Image_gift_left:hide()
		self.Button_previewing:hide()
		self.Button_skillshop:hide()
	-- end
	self.Button_goto_star:hide()
	self.Button_next_get:hide()
	-- if GAME_NAME == "xiyou" then
	-- else
		if self.Panel_star_money then
			self.Panel_star_money :hide()
			self.Text_star_itemexp_num :hide()
			self.Image_star_itemexp:hide()
			self.Button_star_lv_up :hide()
			g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):hide()
			self.Button_star_lv_cost :hide()
			self.Text_star_lv_cost:hide()
			self.Text_star_go :hide()
		end
	-- end
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Button_cultrue:setBright(true)
		self.Button_equip:setBright(false)
		self.Button_star:setBright(true)
		self.Button_gift:setBright(true)
		self.Button_treasure:setBright(true)
		self.Button_next:setBright(true)
		self.Button_next:getVirtualRenderer():setState(0)
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:getVirtualRenderer():setState(1)
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:getVirtualRenderer():setState(1)
			end	
		end		
	end	
		self.nodes.Image_next_unlock:hide()
		self.Panel_treasure:hide()
	-- end
	self.Button_tre_list:hide()
	self.Button_tre_get:hide()
	self.Button_tre_shop:hide()
	self:setResonateState()
	self.Button_goto_star:hide()
	g_seekWidgetByName(self._root,"Image_level_over"):hide()

	self:drawEquip()
	if g_manager:find("UIGuildTask") then
		g_checkLearnTaskEnd(true)
	end
	if self.sunData then
		self.Button_equip_up:hide()
	end	
end

function UIMyHero:showCard( ... )
	if g_player.levelid <g_tab("TAB_GlobleValue",10270,"Value") then
		-- g_showTipsById()
		g_openTips(string.format(g_getStrById(3243),g_tab("TAB_GlobleValue",10271,"Value"),g_tab("TAB_GlobleValue",10270,"Value")))
		return 
	end
	if self.heroData.totemid and self.heroData.totemid ~= 0 then
		g_openDlgWithName("UICardRaise",DlgManager._ui,{heroData = self.heroData,data = CardCache.getCard(self.heroData.totemid)})
    else
		g_openDlgWithName("UICardSelect",DlgManager._ui,{heroData = self.heroData})
    end
end

function UIMyHero:showElse(  )
	local kok
	for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
		if v.Hero == self.heroData.configid then
			kok = true
		end
	end
	if not kok then
		return
	end
	if (g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') or self.heroData.exclusive_id > 0) and self.heroData.star >= g_tab('TAB_GlobleValue', 10296, 'Value') then
		if self.excldata.id == 0 then
			g_openDlgWithName("UIHeroUniqueRaise",nil,{item = self.excldata, unactive = true, heroid = self.heroData.id})
		else
			g_openDlgWithName("UIHeroUniqueRaise",nil,{item = self.excldata, heroid = self.heroData.id})
		end
	else
		g_openTips(string.format(g_getStrById(3537), g_tab('TAB_GlobleValue', 10295, 'Value'), g_tab('TAB_GlobleValue', 10296, 'Value')))
	end
end

function UIMyHero:onekeyEquip()
	if g_manager:find("UIGuildTask") then
		local equip = {}
		for i,v in ipairs(ItemCache.itemInfo) do
			local itemData = g_tab("TAB_Item",v.configid)
			if itemData.ButtonType == 1 and v.heroid == 0 then
				table.insert( equip, v )
			end
		end
		if #equip == 0 then
			g_checkLearnTaskEnd(true)
			return 
		end
	end
	if self.Text_equip_up:getString() == g_getStrById(24) then --一键装备
		local reader = hero_pb.MSG_HERO_AUTO_ATTACH_EQUIPMENT_REQ()
		reader.heroid = self.heroData.id
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_ATTACH_EQUIPMENT_REQ,reader)
	else
		local reader = hero_pb.MSG_HERO_AUTO_DETTACH_EQUIPMENT_REQ()
		reader.heroid = self.heroData.id
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_EQUIPMENT_REQ,reader)	
	end
	-- if table.indexof(self.heroData.equip_hole,0) then
	-- else
	-- 	self.iswary = not self.iswary
	-- end
	-- self:upDatatext()

end

function UIMyHero:upDatatext()
	if not self.Button_equip:isBright()  then
		local thebetter = 0
		for i=1,4 do
			for m,n in ipairs(ItemCache.itemInfo) do
				local equip = g_tab("TAB_Item", n.configid)
				local onnil = equip.ButtonType == 1 and n.heroid == 0 and equip.ItemType - 4000 == i and self.heroData.equip_hole[equip.ItemType - 4000] == 0
				local morescore = equip.ButtonType == 1 and n.heroid == 0 and equip.ItemType - 4000 == i and self.heroData.equip_hole[equip.ItemType - 4000] > 0 and g_getEquipScore(n.configid) > g_getEquipScore(self.heroData.equip_hole[equip.ItemType - 4000])
				if onnil or morescore then
					thebetter = 2
				end
			end
		end
		if thebetter == 2 then
			self.Text_equip_up:setString(g_getStrById(24)) --一键装备
		else
			local mapon = 0
			for i,v in ipairs(self.heroData.equip_hole) do
				if v > 0 then
					mapon = 2
				end
			end
			if mapon == 2 then
				self.Text_equip_up:setString(g_getStrById(321))	 --一键卸下
			else
				self.Text_equip_up:setString(g_getStrById(24)) --一键装备
			end
		end
		if self.Text_equip_up:getString() == g_getStrById(24) then
			self:addReddot(self.__cname, self.Button_equip_up, -10, -6, HeroCache.reddotHeroOneKeyEquip, 1, self.heroData.id)
			self:showReddot()
		else
			self:remReddot(self.Button_equip_up)
		end
	end
end

function UIMyHero:drawEquip( ... )
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Panel_money:hide()
		print("5555555555555555")
	-- end
	-- if GAME_NAME == "xiyou" then
	-- 	if not self.Panel_equips then
	-- 		self.Panel_equips = {}
	-- 		for i=1,4 do
	-- 			self.Panel_equips[i] = g_seekWidgetByName(self._root,"Panel_equip_"..i,handler(self,self.touchEquip))
	-- 			self.Panel_equips[i].equipIndex = i
	-- 		end
	-- 		self.Panel_equip_sp_s = {}
	-- 		for i=1,2 do
	-- 			self.Panel_equip_sp_s[i] = g_seekWidgetByName(self._root,"Panel_equip_sp_"..i,handler(self,self.touchRune))
	-- 			self.Panel_equip_sp_s[i].runeIndex = i
	-- 		end
	-- 	end
	-- else
		if not self.Panel_equips then
			self.Panel_equips = {}
			for i=1,4 do
				self.Panel_equips[i] = g_seekWidgetByName(self.Panel_equip,"Panel_equip_"..i,handler(self,self.touchEquip))
				self.Panel_equips[i].equipIndex = i
			end
			self.Panel_equip_sp_s = {}
			for i=1,2 do
				self.Panel_equip_sp_s[i] = g_seekWidgetByName(self.Panel_equip,"Panel_equip_sp_"..i,handler(self,self.touchRune))
				self.Panel_equip_sp_s[i].runeIndex = i
			end
		end
	-- end1841512
	
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)

	--dump(self.heroData.equip_hole)

	for i,v in ipairs(self.Panel_equips) do
		local Button_equ_add = g_seekWidgetByName(v,"Button_equ_add",handler(self,self.openEquipSelect))
		local Panel_equ_star = g_seekWidgetByName(v,"Panel_equ_star"):hide()
		local Image_equ_bg = g_seekWidgetByName(v,"Image_equ_bg")
		local Image_equ_icon = g_seekWidgetByName(v,"Image_equ_icon"):hide()
		local Panel_item = g_seekWidgetByName(v,"Panel_item",handler(self,self.touchEquip))
		local Image_reson = g_seekWidgetByName(v,"Image_reson"):hide()
		local Image_unlock = g_seekWidgetByName(v,"Image_unlock"):hide()
		Panel_item:removeAllChildren()
		Panel_item.equipIndex = i
		Button_equ_add.equipIndex = i
		local equipConfigid = self.heroData.equip_hole[i]
		if not self.sunData then
			self:addReddot(self.__cname, v, -4, -4, HeroCache.reddotEquipPart, 1, {equip_hole = self.heroData.equip_hole, heroid = self.heroData.heroid, part = tonumber(string.split(v:getName(), '_')[3])})
		else
			self:remReddot(v)
		end
		v.data = self.heroData.equip_hole[i]
		Panel_item.data = self.heroData.equip_hole[i]
		dump(self.sunData)
		if equipConfigid and equipConfigid ~=0 then
			if self.sunData then
	           	Image_reson:show()
	        end
			local itemData = g_tab("TAB_Item",equipConfigid)
			local data = {}
			data.configid = equipConfigid
			data.star = itemData.Star
			
			Button_equ_add:hide()
			
			local nitem = G_ItemAll:icon({configid = equipConfigid,netData = data})
			print(self.heroData.soul_hole[i],itemData.Quality,itemData.Star,"=====================")
			if self.heroData.star >=10 and #self.heroData.fixed_skill == 4 and self.heroData.soul_hole[i] >0 then --itemData
				local costdata = {}
				for k,p in ipairs(g_tabSrc("TAB_ForgeLevel")) do
					if i == p.Position    then
						if	p.EffQuality < itemData.Quality then
							table.insert( costdata, p)
						end	
						
						if	p.EffQuality == itemData.Quality and p.EffStar <= itemData.Star then
							table.insert( costdata, p)
						end	
						
					end
				end
				-- dump(costdata)
				if #costdata ~=0 and costdata[#costdata].Level ~= 0 then
					for k,p in ipairs(costdata) do
						print("=================",self.heroData.soul_hole[i])
						print("self.heroData.soul_hole[i] == p.Level",self.heroData.soul_hole[i] , p.Level)
						if self.heroData.soul_hole[i] >= p.Level then
							local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg"):show()
							local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
							Text_soul_lv:setString(string.format( g_getStrById(1319),p.Level))
							-- break
						end
					end
					
				end
				

			end
			
			Panel_item:addChild(nitem)
			if GAME_NAME == "xiyou" then
				local Image_bg = g_seekWidgetByName(Panel_item,"Image_bg")
				g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_equip_"..itemData.Quality..".png",self)
			end
			Button_equ_add:hide()
		else
			Button_equ_add:show()
			if self.sunData then
	           	Image_unlock:show()
	           	Button_equ_add:hide()
	        end
			Image_equ_icon:hide()
			-- Image_equ_bg:loadTexture("quality_bg_0.png",1)
			Panel_equ_star:hide()
			
		end
	end
	for i,v in ipairs(self.Panel_equip_sp_s) do
		v:show()
	end
	if #localHeroData.u_Rune == 0 then
		for i,v in ipairs(self.Panel_equip_sp_s) do
			v:hide()
		end
	else
		for i,v in ipairs(self.Panel_equip_sp_s) do
			local Button_sp_add = g_seekWidgetByName(v,"Button_sp_add",handler(self,self.openRuneSelect))
			Button_sp_add.runeIndex = i
			Button_sp_add:setEnabled(true)
			local Panel_equ_star = g_seekWidgetByName(v,"Panel_equ_star")
			local Image_sp_bg = g_seekWidgetByName(v,"Image_sp_bg")
			local Image_sp_icon = g_seekWidgetByName(v,"Image_sp_icon")
			local Text_sp_lv = g_seekWidgetByName(v,"Text_sp_lv")
			local Image_sp_mask = g_seekWidgetByName(v,"Image_sp_mask")
			local Text_sp_open = g_seekWidgetByName(v,"Text_sp_open")
			local Image_reson = g_seekWidgetByName(v,"Image_reson"):hide()
			local Image_unlock = g_seekWidgetByName(v,"Image_unlock"):hide()
			Image_sp_icon:hide()
			Button_sp_add:show()
			local u_Rune = localHeroData.u_Rune
			local runeType = u_Rune[i][1]
			local needHeroLv = u_Rune[i][2]
			local needHeroStar = u_Rune[i][3]
			v.data = self.heroData.rune_hole[i]
			self:remReddot(v)
			if self.heroData.lv < needHeroLv or self.heroData.star < needHeroStar then
				if needHeroLv ~= 0 then
					Text_sp_open:setString(string.format(g_getStrById(7),needHeroLv))
				end
				if needHeroStar ~= 0 then
					Text_sp_open:setString(string.format(g_getStrById(23),needHeroStar))
					if not LocalData.elevateStarModel[self.heroData.configid][needHeroStar]  then
						v:hide()
						break
					end
				end
				Image_sp_mask:show()
				Text_sp_lv:setString("")
				Image_sp_icon:hide()
				Button_sp_add:hide()
				if GAME_NAME == "xiyou" then
				else
					Image_sp_bg:loadTexture("quality_bg_0.png",1)
				end
			else
				Text_sp_lv:setString("")
				Image_sp_mask:hide()
				local runeConfigid =  ItemCache.getItemInfo(self.heroData.rune_hole[i])
				dump('runeConfigid====',runeConfigid)
				if runeConfigid and runeConfigid ~=0 then
					if self.sunData and not g_isFinishByIndex(self.sunData.Rune,i) then
						Image_reson:show()
						-- Button_sp_add:setEnabled(false)
					end	
					local itemData = g_tab("TAB_Item",runeConfigid.configid)
					if GAME_NAME == "xiyou" then
					else
						Image_sp_bg:loadTexture("quality_bg_" .. itemData.Quality .. ".png",1)
					end
					g_loadTextureByCode(Image_sp_icon,"res/icon/Item/item_"..itemData.Icon..".png",self)
					Image_sp_icon:show()
					Button_sp_add:hide()
				else
					if GAME_NAME == "xiyou" then
					else
						Image_sp_bg:loadTexture("quality_bg_0.png",1)
					end
					if self.sunData and not g_isFinishByIndex(self.sunData.Rune,i) then
						Image_unlock:show()
						Image_reson:show()
						-- Button_sp_add:setEnabled(true)
					end
					if self.isFrist then
						local effect  = GameEffect.createEffect(self,4,41,nil,nil,true,false)
						effect:addTo(Button_sp_add)
						effect:setPosition(Button_sp_add:getContentSize().width/2,Button_sp_add:getContentSize().height/2)
						effect:setAnimation(0,"animation_1",false)
						Image_sp_icon:hide()
						if GAME_NAME == "xiyou" then
						else
							Image_sp_bg:loadTexture("quality_bg_0.png",1)
						end
						Button_sp_add:show()
						self.isFrist = false

					end
					self:addReddot(self.__cname, v, -4, -4, HeroCache.reddotHeroRunePart, 1, {id = self.heroData.id, runetyp = i})	
				end
			end
		end	
	end
	if not g_is_ios_check then
		local Panel_item_card = g_seekWidgetByName(self.Panel_card,"Panel_item")
		local Button_equ_add = g_seekWidgetByName(self.Panel_card,"Button_equ_add")
		local Image_level_bg = g_seekWidgetByName(self.Panel_card,"Image_level_bg"):hide()
		local Text_level = g_seekWidgetByName(self.Panel_card,"Text_level")
		Panel_item_card:removeAllChildren()
		Button_equ_add:show()
		self:remReddot(self.Panel_card)
		self:addReddot(self.__cname,self.Panel_card,-10,-6,HeroCache.checkTotemReddot,1,self.heroData)
		if self.heroData.totemid and self.heroData.totemid ~= 0 then
			Image_level_bg:show()
			local nitem = G_ItemAll:icon({configid = g_tab("TAB_Totem",self.heroData.totemid,"Icon")})
			Panel_item_card:addChild(nitem)
			Button_equ_add:hide()
			Text_level:setString(string.format( g_getStrById(361),CardCache.getCard(self.heroData.totemid).lv ))
		end
		self:showReddot()
	end
	
	self:drawEeleExclusive()
	self:drawStand()
	self:drawOrb()
	if g_is_ios_check then
		if g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_aid') then
			g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_aid'):hide()
		end
		g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_equip_sp_1'):hide()
		g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_equip_sp_2'):hide()
		g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_card'):hide()
		g_seekWidgetByName(self.nodes.Panel_use_2, 'Panel_equip_else'):hide()
	end
	
	self:upDatatext()
	g_checkLearnTaskEnd()

end

function UIMyHero:drawOrb()
	if g_player.lv >= g_tab("TAB_GlobleValue",10441,"Value") and  self.heroData.star >= g_tab("TAB_GlobleValue",10466,"Value")  then
		self.nodes.Panel_force:show()
	else
		self.nodes.Panel_force:hide()
	end
	if not self.orb_panel_item then
		self.isSHowOrbEff = false
		self.orb_panel_item = g_seekWidgetByName(self.nodes.Panel_force,"Panel_item")
		self.orb_Button_equ_add = g_seekWidgetByName(self.nodes.Panel_force,"Button_force_add")
		self.orb_Image_level_bg = g_seekWidgetByName(self.nodes.Panel_force,"Image_force_bg")
		self.orb_Text_level = g_seekWidgetByName(self.nodes.Panel_force,"Text_force_open")
		self.Panel_force_star = g_seekWidgetByName(self.nodes.Panel_force,"Panel_force_star")
		self.Image_force_level_bg = g_seekWidgetByName(self.nodes.Panel_force,"Image_force_level_bg"):hide()
		for i,v in ipairs(self.nodes.Panel_force:getChildren()) do
			print("=================>",v:getName().."")
		end
		self.Text_force_level = g_seekWidgetByName(self.nodes.Panel_force,"Text_force_level")
		if g_seekWidgetByName(self.nodes.Panel_force,"Text_mosaic_num") then
			self.Text_mosaic_num = g_seekWidgetByName(self.nodes.Panel_force,"Text_mosaic_num"):hide()
		end
		self.Panel_force_star.initx = self.Panel_force_star:getPositionX()
		g_seekWidgetByName(self.nodes.Panel_force,"Image_force_icon"):hide()
		-- self.orb_Text_lvs_open = g_seekWidgetByName(self.nodes.Panel_force,"Text_force_open")
		self.orb_Image_card_mask = g_seekWidgetByName(self.nodes.Panel_force,"Image_force_mask"):hide()
	end
	self.Panel_force_star:hide()
	if  self.heroData.orbmentid and self.heroData.orbmentid ~= 0 then
		local data = g_tab("TAB_Orbment",self.heroData.orbmentid)
		self.orb_Button_equ_add:hide()
		self.orb_Image_level_bg:show()
		self.Panel_force_star:show()
		self.Image_force_level_bg:show()
		-- self.Image_force_level_bg:setZOrder(10)
		self.orb_Text_level:setString(orbmentCache.info[self.heroData.orbmentid].star)
		self.orb_panel_item:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = data.Icon,netData = {configid = data.Icon,count = 0}})
		self.orb_panel_item:addChild(nitem)
		self.orb_panel_item:show()
		-- g_seekWidgetByName(nitem,"Image_bg"):hide()
		local star_1 = g_seekWidgetByName(self.Panel_force_star,"Image_star_1")
		-- local width = 7 * 0.5  * star:getContentSize().width * () / 2
		local starData = orbmentCache.getForceAtt(data.StarID)
		local skill = self:getSkill(data.Skill)
	    local skillData = g_tab("TAB_Skill",skill)
		self.Text_force_level:setString(string.format(g_getStrById(3759), skillData.Level))
		for i=1,7 do
			local star = g_seekWidgetByName(self.Panel_force_star,"Image_star_"..i):hide()
			if i <= #starData then
				star:show()
				if i <= orbmentCache.info[self.heroData.orbmentid].star then
					star:loadTexture("star_1.png",1)
				else
					star:loadTexture("star_0.png",1)
				end
			end
		end
		self.Panel_force_star:setPositionX(self.Panel_force_star.initx - (#starData - 1)* 0.9 * (star_1:getContentSize().width - 15) / 2 + ((self.Panel_force_star:getContentSize().width - 25) / 2))
		if self.isSHowOrbEff then
			local eff_panel = g_seekWidgetByName(nitem,"eff_panel")
			-- GameEffect.createEffect(self,19,function(obj)
			-- 	eff_panel:addChild(obj)
			-- 	obj:setScale(1)
			-- 	obj:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2)
		
			-- 	GameEffect.setAnimation(obj,0,"animation",false)
			-- 	GameEffect.addComplete(obj,function() destroy(obj) end)
			-- 	self.isSHowOrbEff = false
			-- end,false)
		end
		
	else
		self.Image_force_level_bg:hide()
		self.orb_panel_item:hide()
		self.orb_Button_equ_add:show()	
		self.orb_Image_level_bg:hide()
	end
end

function UIMyHero:getSkill(id)
    local lv = 1
    local orbmentData = orbmentCache.getOrbmentByConfigid(tonumber(self.heroData.orbmentid))
    if orbmentData then
        lv = orbmentData.skill_lv
    end
    local data = g_tabSrc("TAB_OrbmentSkill")
    local skillLevel = 1
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            skillLevel = v.SkillGroup*10 + v.Level
        end
    end
    return skillLevel
end

function UIMyHero:drawStand()
	local Image_stand_bg = g_seekWidgetByName(self.nodes.Panel_stand,"Image_stand_bg")
	local Image_stand_icon = g_seekWidgetByName(self.nodes.Panel_stand,"Image_stand_icon"):hide()
	local Image_stand_mask = g_seekWidgetByName(self.nodes.Panel_stand,"Image_stand_mask"):hide()
	local Text_stand_open = g_seekWidgetByName(self.nodes.Panel_stand,"Text_stand_open")
	local Button_stand_add = g_seekWidgetByName(self.nodes.Panel_stand,"Button_stand_add"):show()
	Button_stand_add:loadTextureNormal("ui_myhero_214.png",1)
	Button_stand_add:loadTexturePressed("ui_myhero_214.png",1)
	Button_stand_add:stopAllActions()
	Button_stand_add:setRotation(0)
	local Panel_item = g_seekWidgetByName(self.nodes.Panel_stand,"Panel_item")
	local Image_stand_line = g_seekWidgetByName(self.nodes.Panel_stand,"Image_stand_line")
	Image_stand_line:setRotation(-35)
	Panel_item:removeAllChildren()
	local isHasStand = false
	local cost = nil
	for i,v in ipairs(g_tabSrc("TAB_Stand")) do
        if v.Hero == self.heroData.configid then
            isHasStand = true
            cost = v
            break
        end
    end
    self:remReddot(self.nodes.Panel_stand)
    
	if g_player.lv >= g_tab("TAB_GlobleValue",10421,"Value") and self.heroData.star >= g_tab("TAB_GlobleValue",10271,"Value")  then
		if not isHasStand then
	    	self.nodes.Panel_stand.isHasStand = false
	    	self.nodes.Panel_stand:hide()
			Image_stand_mask:show()
	    	Button_stand_add:hide()
			Image_stand_icon:show()
			Image_stand_icon:loadTexture("common_129.png",1)
	    	Image_stand_bg:loadTexture("quality_bg_0.png",1)
	    	return
	    end
		if self.heroData.star >= g_tab("TAB_GlobleValue",10422,"Value") then
			self.nodes.Panel_stand.isHasStand = true
			self.nodes.Panel_stand:show()
			Image_stand_bg:loadTexture("ui_myhero_211.png",1)
			local standData = HeroCache.getHeroStandByid(self.heroData.id)
			if self.heroData.stand_id > 0 then
				Image_stand_line:setRotation(0)
				local configid = cost.Icon
				-- local nItem = G_ItemAll:icon({configid = configid})
				-- nItem.Image_bg:hide()
				-- Panel_item:addChild(nItem)
				-- Panel_item:setPosition(cc.p(Button_stand_add:getPosition()))
				-- Button_stand_add:hide()
				local localData = g_tab("TAB_Item",configid)
				Button_stand_add:loadTextureNormal(g_getdecode("res/icon/Item/item_"..localData.Icon..".png",0))
				Button_stand_add:loadTexturePressed(g_getdecode("res/icon/Item/item_"..localData.Icon..".png",0))
				local rot = cc.RotateBy:create(0.5, 15)
				local roteEnd = cc.CallFunc:create(function ()
				
				end)
				local seq = cc.Spawn:create(rot,roteEnd)
			    local action_ = cc.RepeatForever:create(seq)
			    Button_stand_add:runAction(action_)
			end
			self:addReddot(self.__cname,self.nodes.Panel_stand,-6,-6,HeroCache.reddotStandUp,1,self.heroData)
			self:showReddot()
		else
			self.nodes.Panel_stand:show()
			Button_stand_add:show()
			Image_stand_mask:show()
			Image_stand_icon:hide()
			Image_stand_bg:loadTexture("ui_myhero_211.png",1)
			self.nodes.Panel_stand.isshowTips = true
			Text_stand_open:setString(string.format(g_getStrById(23),g_tab("TAB_GlobleValue",10422,"Value")))
		end
	else
		self.nodes.Panel_stand:hide()
		Image_stand_mask:show()
		self.nodes.Panel_stand.isHasStand = false
    	Image_stand_bg:loadTexture("quality_bg_0.png",1)
	end
	UIBase:addTouchEventListenerWithType(self.nodes.Panel_stand,handler(self,self.openStand))
end

function UIMyHero:activeEeleExclusive()
	-- local effect = GameEffect.createEffect(self,4, 212, nil, function()
	-- 	self:delayFunc(function ()
			self:drawEeleExclusive()
			-- self.nodes.Image_unique_item:runAction(cc.FadeIn:create(0.5))
	-- 	end)
	-- end)
	-- self.nodes.Image_unique_item:setOpacity(0)
	-- effect:setPosition(cc.p(self.nodes.Panel_unique_lock_effect:getContentSize().width / 2, self.nodes.Panel_unique_lock_effect:getContentSize().height / 2))
	-- effect:setAnimation(0,"animation_2",false)
	-- effect:addTo(self.nodes.Panel_unique_lock_effect)
	-- self.nodes.Image_unique_lock_bg:hide()
	self.nodes.Image_unique_lock:hide()
	g_closeDlgWithName('UIHeroUniqueRaise')
end

function UIMyHero:drawEeleExclusive()
	local Panel_item = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Panel_unique_item")
	local Image_4 = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_class")
	local Text_class = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_class_num")
	local Image_level_bg = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_level")
	local Text_level = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_level_num")
	local kok
	self:remReddot(self.nodes.Panel_hero_unique)
	for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
		if v.Hero == self.heroData.configid then
			kok = true
		end
	end
	if not kok then
		self.nodes.Panel_hero_unique:hide()
		return
	end
	if g_player.lv < g_tab('TAB_GlobleValue', 10295, 'Value') then
		if self.heroData.exclusive_id > 0 then

		else
			self.nodes.Panel_hero_unique:hide()
			return
		end
	end
	self.nodes.Panel_hero_unique:show()
	if g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') or self.heroData.exclusive_id > 0 then
		if self.heroData.star >= g_tab('TAB_GlobleValue', 10296, 'Value') then
			self.nodes.Image_unique_lock:hide()
			-- self.nodes.Image_unique_open:show()
			-- self.nodes.Button_no_unique:show()
		else
			-- self.nodes.Image_unique_lock:show()
			-- self.nodes.Button_no_unique:hide()
			-- self.nodes.Image_unique_open:hide()
		end
        local gradecfg
        local levelcfg
		local excldata
		local getExclsGrade = function(config, grade)
			for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
				if v.Type == config and v.Grade == grade then
                    return v
				end
			end
		end
		local getExclsLevel = function(config, level)
			for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
				if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
					return v
				end
			end
		end
		-- local gitem = g_itemnodes_cp['ItemShow']:clone()
		-- gitem:setPosition(cc.p(0,0))
		-- for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
		-- 	if  v:getName() == 'Image_icon' or v:getName() == 'eff_panel' then
		-- 	else
		-- 		v:hide()
		-- 	end
		-- end
		-- local eff_panel = g_seekWidgetByName(gitem,"eff_panel")
  --       eff_panel:removeAllChildren()

       self.nodes.Panel_unique_bg_effect:removeAllChildren()
       self.nodes.Panel_unique_lock_effect:removeAllChildren()
		print('self.heroData.exclusive_id', self.heroData.exclusive_id)
		if self.heroData.exclusive_id > 0 then
			excldata = ExclusiveCache.getExclusive(self.heroData.exclusive_id)
			levelcfg = getExclsLevel(excldata.configid, excldata.level)
			gradecfg = getExclsGrade(excldata.configid, excldata.grade)
			Image_4:show()
			Image_level_bg:show()
			g_disGray(self.nodes.Image_unique_item)
			-- g_disGray(g_seekWidgetByName(gitem, 'Image_icon'))

			 local effect = GameEffect.createEffect(self,4, 212, nil, nil, false, true)
			effect:setPosition(cc.p(self.nodes.Panel_unique_bg_effect:getContentSize().width / 2, self.nodes.Panel_unique_bg_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation_1",true)
			effect:addTo(self.nodes.Panel_unique_bg_effect)
			self.nodes.Image_unique_lock_bg:hide()
            self.nodes.Image_unique_lock:hide()
		else
			for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
				if v.Hero == self.heroData.configid then
					excldata = ExclusiveCache.getExclusive(0, i)
					levelcfg = getExclsLevel(excldata.configid, excldata.level)
					gradecfg = getExclsGrade(excldata.configid, excldata.grade)
					break
				end
			end
			Image_4:hide()
			Image_level_bg:hide()
			g_gray(self.nodes.Image_unique_item)
			self.nodes.Image_unique_lock_bg:show()
			self.nodes.Image_unique_lock:show()
			-- g_gray(g_seekWidgetByName(gitem, 'Image_bg'))
			-- g_gray(g_seekWidgetByName(gitem, 'Image_icon'))
		end
		self.excldata = excldata
		Text_level:setString(string.format(g_getStrById(361), excldata.level))
		Text_class:setString(excldata.grade)
		if excldata.grade > 0 then
			Image_4:show()
		else
			Image_4:hide()
		end
		-- Panel_item:removeAllChildren()
		-- Panel_item:addChild(gitem)
		-- Panel_item:show()
		-- g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
		g_loadTextureByCode(self.nodes.Image_unique_item,"res/icon/UIHeroUnique/herounique_r_"..g_tab('TAB_Exclusive', excldata.configid, 'Icon')..".png",self)
		self:addReddot(self.__cname, self.nodes.Panel_hero_unique, -6, -6, HeroCache.reddotExclusive, 1, self.heroData)
	else
		self.nodes.Panel_hero_unique:hide()
	end
	self:showReddot()
end

function UIMyHero:openRuneSelect(sender)
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData and not g_isFinishByIndex(sunData.Rune,sender.runeIndex) then
		return 
	end
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	self.runeIndex = sender.runeIndex
	g_openDlgWithName("UIMyHeroRune",nil,{runeIndex = sender.runeIndex,heroData = self.heroData})
end
function UIMyHero:touchRune(sender)
	if not sender.data or sender.data == 0 then
		return 
	end
	self.runeIndex = sender.runeIndex
	-- dump(sender.data)
	local data =  ItemCache.getItemInfo(sender.data)
	if not data then
		g_showTipsById(161)
	else
		g_openDlgWithName("UITipsRunes",nil,{configid = data.configid, data = data ,hero = {runeIndex = sender.runeIndex,heroData = self.heroData} })
	end
end

function UIMyHero:openEquipSelect(sender)
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData  then
		-- local configid = self.heroData.equip_hole[sender.equipIndex]
		-- if configid > 0 then
		-- 	local itemData = g_tab("TAB_Item",configid)
		-- 	local needData = g_tab("TAB_ResonanceEquip",1)
		-- 	if itemData.Quality >= 
		dump(sunData)
		return 
	end
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	print("sender.index",sender.equipIndex)
	print("equip_hole",localHeroData.u_Equip[sender.equipIndex])
	self.equipIndex = sender.equipIndex
	g_openDlgWithName("UIMyHeroEquip",nil,{equipIndex = sender.equipIndex,heroData = self.heroData})
end

function UIMyHero:touchEquip(sender)
	self.equipIndex = sender.equipIndex
	-- dump(self.heroData)
	local score = 0
	for i,v in ipairs(ItemCache.getItemAllInfo()) do
		local itemData = g_tab("TAB_Item",v.configid)
		if sender.data == v.configid then
			score = v.score
			break
		end
		-- if itemData.ButtonType == 1 and v.heroid ~=0 and self._args.configid == v.configid then
		-- 	dump(v)
		-- 	print("++++++++++++")
		-- end
	end
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData and self.heroData.equip_hole[self.equipIndex] == 0  then
		-- dump(self.heroData)
		return
	end	
	g_openDlgWithName("UITipsEquip",nil,{configid =sender.data,score = score ,hero = {equipIndex = sender.equipIndex,heroData = self.heroData} })
end

function UIMyHero:showGift(sender)
	if sender then
		self:showReddot()
	end
	if not self.Button_gift:isVisible() then
		self:showBaseinfo()
		return
	end
	-- if true then
	-- 	g_showFloatText(161)
	-- 	return
	-- end
	

	self.nodes.Text_no_up:hide()
	self.nodes.Panel_resonance:hide()
			
	self.Button_soul:hide()
	if self.Button_aidproject then
		if self.heroData.star >= g_tab("TAB_GlobleValue",10284,"Value") then
			self.Button_aidproject:show()
			self.Panel_aid:show()
			-- g_seekWidgetByName(self.Panel_gift,"Image_left"):show()
			g_seekWidgetByName(self.Panel_gift,"Image_gift_left"):show()
		else
			self.Button_aidproject:hide()
			self.Panel_aid:hide()
			-- g_seekWidgetByName(self.Panel_gift,"Image_left"):hide()
			g_seekWidgetByName(self.Panel_gift,"Image_gift_left"):hide()
		end
	end
	self:remReddot(self.Button_aidproject)
	self:addReddot(self.__cname, self.Button_aidproject, -6, -6, HeroCache.aidreddot, 1, self.heroData)
	self.Image_gift_left:show()
	
	self._actions:play("windows_action_2",false)
	self.Panel_culture:hide()
	self.Button_lv_up:hide()
	self.Panel_money :hide()
	self.Text_heroexp_num :hide()
	self.Text_coins_num :hide()
	self.Button_goto_star:hide()
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Panel_equip:hide()
		self.Button_equip_up:hide()
	-- end
	self.Panel_gift:show()
	self.Button_rebirth:hide()

	self.Button_previewing :show()
	self.Button_skillshop :show()
	self.Panel_star_up:hide()
	self.Button_tre_list:hide()
	self.Button_tre_get:hide()
	self.Button_tre_shop:hide()
	self.Panel_star_money :hide()
	self.Text_star_itemexp_num :hide()
	self.Image_star_itemexp:hide()
	self.Button_star_lv_up :hide()
	g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):hide()
	self.Button_star_lv_cost :hide()
	self.Text_star_lv_cost:hide()
	self.Text_star_go :hide()
	g_seekWidgetByName(self._root,"Image_level_over"):hide()
	self.Button_treasure:setBright(true)
	self.Panel_treasure:hide()
	self.Button_cultrue:setBright(true)
	self.Button_equip:setBright(true)
	self.Button_star:setBright(true)
	self.Button_gift:setBright(false)
	self.Button_next:setBright(true)
	self.nodes.Image_next_unlock:hide()
	self.nodes.Button_next_get:hide()
	self.Button_next:getVirtualRenderer():setState(0)
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:getVirtualRenderer():setState(1)
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:getVirtualRenderer():setState(1)
			end	
		end	
	end	
	self.nodes.Image_next_unlock:hide()
	self:setResonateState()
	self:drawGift()
end

function UIMyHero:drawGift()
	if self.Panel_aid then
		self:drawGiftAid()
	end
	if not self.Panel_gifts then
		self.Panel_gifts = {}
		for i=1,3 do
			self.Panel_gifts[i] = g_seekWidgetByName(self.Panel_gift,"Panel_gift_"..i,handler(self,self.touchGift))
			self.Panel_gifts[i].giftIndex = i

			if i == 3 and self.heroData.star < 13 then
				self.Panel_gifts[i]:hide()
			end
		end
	end	

	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)


	if #localHeroData.u_Talent == 2 then
		self.Panel_gifts[3]:hide()
		self.Image_gift_left:setPositionY(405 +30)
		self.Image_gift_left:setContentSize(self.Image_gift_left:getContentSize().width,458 - 80 )
	else
		self.Image_gift_left:setPositionY(405 - 50 )
		self.Image_gift_left:setContentSize(self.Image_gift_left:getContentSize().width,458 )
		self.Panel_gifts[3]:show()
	end

	if GAME_NAME == "xiyou" then
		self.Image_gift_left:ignoreContentAdaptWithSize(true)
	end
	for i,v in ipairs(self.Panel_gifts) do
		local Button_sp_add = g_seekWidgetByName(v,"Button_gift_add",handler(self,self.openSkillSelect))
		Button_sp_add.skillIndex = i
		local Image_sp_bg = g_seekWidgetByName(v,"Image_gift_bg")
		local Image_sp_icon = g_seekWidgetByName(v,"Image_gift_icon")
		local Text_sp_lv = g_seekWidgetByName(v,"Text_gift_lv")
		local Image_sp_mask = g_seekWidgetByName(v,"Image_gift_mask")
		local Text_sp_open = g_seekWidgetByName(v,"Text_gift_name_des")
		local Image_gift_name_bg = g_seekWidgetByName(v,"Image_gift_name_bg")
		local Image_reson = g_seekWidgetByName(v,"Image_reson"):hide()
		local Image_unlock = g_seekWidgetByName(v,"Image_unlock"):hide()
		Image_sp_icon:hide()
		Button_sp_add:show()
		local u_Talent = localHeroData.u_Talent
		local runeType = u_Talent[i][1]
		local needHeroStar = u_Talent[i][2]
		v.data = self.heroData.learn_skill[i]
		Button_sp_add.isLock = true
		if  self.heroData.star < needHeroStar then
			Button_sp_add.isLock = false
			if needHeroStar ~= 0 then
				Text_sp_open:setString(string.format(g_getStrById(23),needHeroStar))
			end
			Image_sp_mask:show()
			Text_sp_lv:setString("")
			Image_sp_icon:hide()
			if GAME_NAME == "xiyou" then
			else
				Image_sp_bg:loadTexture("quality_bg_0.png",1)
			end
			Button_sp_add:hide()
			if v.data then
				v.isLock = false
			end
		else
			if v.data then
				v.isLock = true
			end
			Text_sp_lv:setString("")
			Image_sp_mask:hide()
			Image_gift_name_bg:hide()
			local skillConfigid =  self.heroData.learn_skill[i]
			if skillConfigid and skillConfigid > 0 then
				
				-- local sunData = ResonanceCache.isSunHero(self.heroData.id)
				if self.sunData then
		           	if not g_isFinishByIndex(self.sunData.Fixed_skill,i) then
			           	skillConfigid = ResonanceCache.getChildSkill( self.heroData.id,skillConfigid )
		           		Image_reson:show()
		           	end
		        end
				local skillData = g_tab("TAB_Skill",skillConfigid)
				if GAME_NAME == "xiyou" then
				else
					Image_sp_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
				end
				g_loadTextureByCode(Image_sp_icon,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
				Image_sp_icon:show()
				Button_sp_add:hide()
				Text_sp_lv:setString(skillData.Level)
			else
				Button_sp_add:show()
				if self.sunData and not g_isFinishByIndex(self.sunData.Fixed_skill,i) then
	           		Image_unlock:show()
	           		Image_reson:show()
	           		Button_sp_add:hide()
	           	end
				Image_sp_icon:hide()
				Text_sp_lv:setString("")
				if GAME_NAME == "xiyou" then
				else
					Image_sp_bg:loadTexture("quality_bg_0.png",1)
				end
				
			end
		end
	end
	self:drawEeleExclusive()
end

function UIMyHero:drawGiftAid()
	self.aidLevel = 1

	if not self.Panel_aids then
		self.Panel_aids = {}
		for i=1,3 do
			local Panel_aid = g_seekWidgetByName(self.Panel_aid,"Panel_aid_"..i,handler(self,self.touchAid))
			Panel_aid.aidIndex = i
			Panel_aid.starid = 0
			table.insert(self.Panel_aids,Panel_aid)
		end
	end	

	local lineId  = 0
	self.skill = {}
	self.rounds = {}
	self.needstarid = {}
	local round = 0
	local selectSkill = self.heroData.aid_skill_index
	dump(selectSkill)
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if v.GroupId == g_tab("TAB_Hero",self.heroData.configid,"AidProject") then
			if self.heroData.starid >= v.StarId and #v.u_Skill >= 1 then
				local data = {}
				data.starid = v.StarId
				if selectSkill[v.StarId] == 0 then
					data.skill = 0
				else
					data.skill = v.u_Skill[selectSkill[v.StarId]]
					
				end
				table.insert(self.skill,data) 
				
			end

			if self.heroData.starid == v.StarId then
				round = v.Round
			end
			if #v.u_Skill >= 1 then
				table.insert(self.rounds,v.Round)
				table.insert(self.needstarid,v.StarId)
			end
		end
	end
	-- dump(self.skill)

	table.sort(self.skill,function (a,b)
		return a.starid < b.starid
	end)
	if #self.skill > 3 then
		for i,v in ipairs(self.skill) do
			if v.skill ~= 0 and i >3 then
				self.skill[i-3] = v
			end	
		end
	end	
	dump(self.skill)
	g_seekWidgetByName(self.Panel_aid,"Text_aid_level"):setString(string.format(g_getStrById(3298),round))
	-- self.nodes.Text_aid_level:
	for i,v in ipairs(self.Panel_aids) do
		local Image_aid_icon = g_seekWidgetByName(v,"Image_aid_icon"):hide()
		local Text_choose = g_seekWidgetByName(v,"Text_choose"):hide()
		local Image_aid_mask = g_seekWidgetByName(v,"Image_aid_mask"):show()
		local Image_aid_name_bg = g_seekWidgetByName(v,"Image_aid_name_bg"):show()
		local Text_aid_name_des = g_seekWidgetByName(v,"Text_aid_name_des"):show()
		Text_aid_name_des:setString(string.format(g_getStrById(3311),"+"..self.rounds[i]))
		self:remReddot(v)
		if self.skill[i] and self.skill[i].skill == 0 and #self.skill >= i  then
			-- 可选
			dump("可选")
			Text_choose:show()
			Image_aid_icon:hide()
			Image_aid_mask:hide()
			Image_aid_name_bg:hide()
			self:addReddot(self.__cname, v, -10, -6, nil, 1,  nil, nil, 'noinsert')
			self:showReddot()
		elseif self.skill[i] and self.skill[i].skill ~= 0 then
			-- 已选
			dump("已选")
			Text_choose:hide()
			Image_aid_mask:hide()
			Image_aid_name_bg:hide()
			Image_aid_icon:show()
			local skillIcon =  g_tab("TAB_Skill",self.skill[i].skill)
			g_loadTextureByCode(Image_aid_icon,"res/icon/Skill/skill_"..skillIcon.Icon..".png",self)
		end
	end
end

function UIMyHero:touchAid(sender)
	dump(self.skill)
	if #self.skill >= sender.aidIndex then
		g_openDlgWithName("UIAidProjectSkill",DlgManager._tips,{heroData = self.heroData, needstarid = self.needstarid, index = sender.aidIndex})
	else
		g_openTips(string.format(g_getStrById(3313),"+"..self.rounds[sender.aidIndex]))
	end
	

end

function UIMyHero:openFollowe(sender)
    g_openDlgWithName("UIMyHeroFollower", DlgManager._ui, { heroData = self.heroData, type = sender._type })
end


function UIMyHero:showTreasure(sender)
	if sender then
		self:showReddot()
	end
	if g_manager:find("UIWeakGuide")  then
		g_checkWeakGuideOver(true)
	end
	if g_manager:find("UIGuildTask")  then
		g_checkLearnTaskEnd(true)
	end
	if not self.Button_treasure:isVisible() then
		self:showBaseinfo()
		return
	end
	-- if true then
	-- 	g_showFloatText(161)
	-- 	return
    -- end
    
	self.Button_rebirth:hide()
	self.nodes.Text_no_up:hide()
    self.nodes.Panel_resonance:hide()

			
	self.Button_soul:hide()
	if self.Button_aidproject then
		self.Button_aidproject:hide()
	end

	-- self.nodes.Panel_hero_unique:hide()
	self._actions:play("windows_action_4",false)
	self.Panel_culture:hide()
	self.Button_lv_up:hide()
	self.Panel_money :hide()
	self.Text_heroexp_num :hide()
	self.Text_coins_num :hide()
	self.Button_goto_star:hide()
	-- if GAME_NAME == "xiyou" then
	-- else
		self.Panel_equip:hide()
		self.Button_equip_up:hide()
	-- end
	self.Panel_gift:hide()
	if self.Panel_aid then
		self.Panel_aid:hide()
    end
    self.Button_rebirth:hide()
	self.Image_gift_left:hide()
	self.Panel_treasure:show()
	self.Button_previewing:hide()
	self.Button_skillshop:hide()
	self.Panel_star_up:hide()
	self.Button_tre_list:show()
	self.Button_tre_get:show()
	self.Button_tre_shop:show()
	self.Panel_star_money :hide()
	self.Text_star_itemexp_num :hide()
	self.Image_star_itemexp:hide()
	self.Button_star_lv_up :hide()
	g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):hide()
	self.Button_star_lv_cost :hide()
	self.Text_star_lv_cost:hide()
	self.Text_star_go :hide()
	g_seekWidgetByName(self._root,"Image_level_over"):hide()

	self.Button_cultrue:setBright(true)
	self.Button_equip:setBright(true)
	self.Button_star:setBright(true)
	self.Button_gift:setBright(true)
	self.Button_treasure:setBright(false)
	self.Button_next:setBright(true)
	self.Button_next:getVirtualRenderer():setState(0)
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:getVirtualRenderer():setState(1)
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:getVirtualRenderer():setState(1)
			end	
		end		
	end	
	self.nodes.Image_next_unlock:hide()
	self.nodes.Button_next_get:hide()
	self:setResonateState()
	self:drawTreasure()
end

function UIMyHero:setTreasureHoleStatus()
	for i=1,4 do
		local Panel_treasure = g_seekWidgetByName(self.Panel_treasure, 'Panel_treasure_'..i)
		Panel_treasure.hole = nil
	end
end

function UIMyHero:drawTreasure()
	local treItem = {}
	local sametype = {}
	local holenum = 0
	local isFrist = 0
	dump(self.heroData.treasure_hole)
	for i=1,4 do
		local Panel_treasure = g_seekWidgetByName(self.Panel_treasure, 'Panel_treasure_'..i)
		local Image_tre_part = g_seekWidgetByName(self.Panel_treasure, 'Image_tre_part_'..i)
		local Image_suitlight = g_seekWidgetByName(self.Panel_treasure, 'Image_suitlight_'..i)
		local Panel_item = g_seekWidgetByName(Panel_treasure, 'Panel_item')
		local Image_reson = g_seekWidgetByName(Panel_treasure,"Image_reson"):hide()
		local Image_unlock = g_seekWidgetByName(Panel_treasure,"Image_unlock"):hide()
		if not Panel_treasure.listener then
			Panel_treasure.listener = true
			self:addTouchEventListenerWithType(Panel_treasure, handler(self, self.changeTreasure))
		end
		Panel_item:removeAllChildren()
		local Panel_suitopen_effect = g_seekWidgetByName(Panel_treasure, 'Panel_suitopen_effect')
		if Panel_treasure.hole and self.heroData.treasure_hole[i] > 0 and Panel_treasure.hole ~= self.heroData.treasure_hole[i] then
			Panel_suitopen_effect:removeAllChildren()
			local gameEffect = GameEffect.createEffect(self,4, 19)
			gameEffect:addTo(Panel_suitopen_effect)
			gameEffect:setPosition(cc.p(Panel_suitopen_effect:getContentSize().width/2, Panel_suitopen_effect:getContentSize().height/2))
			gameEffect:setAnimation(0,"animation",false)
		end
		if self.heroData.treasure_hole[i] > 0 then
            local netdata = ItemCache.getItemInfo(self.heroData.treasure_hole[i])
            dump(netdata)
			Panel_item:addChild(G_ItemAll:icon({configid = netdata.configid, netData = netdata}))
			g_showItemTips(Panel_item, {configid = netdata.configid, netData = netdata,uiFrom = "UIMyHero",heroid = self.heroData.id})
			Image_tre_part:show()
			Image_suitlight:show()
			local treType = g_tab("TAB_Treasure", netdata.configid).Type
			if not table.indexOf(sametype, treType) then
				table.insert(sametype, treType)
			end
			holenum = holenum + 1
			g_loadTextureByCode(Image_tre_part, 'res/icon/Treasure/treasure_'..treType..'_'..i..'.png',self)
			g_loadTextureByCode(Image_suitlight, 'res/icon/Treasure/treasure_light_bg_'..i..'.png',self)
			Panel_treasure:setTouchEnabled(false)
			Panel_item:setTouchEnabled(true)
			

           	if self.sunData then
	           	if not g_isFinishByIndex(self.sunData.Treasure,i) then
	           		Image_reson:show()
	           	end
	        end
		else
			if self.sunData and not g_isFinishByIndex(self.sunData.Treasure,i) then
           		Image_unlock:show()
           		Image_reson:show()
           	end
			Panel_item:setTouchEnabled(false)
			Panel_treasure:setTouchEnabled(true)
			Image_tre_part:hide()
			Image_suitlight:hide()
		end
		if not Panel_treasure.hole then
			isFrist = 1
		end
		Panel_treasure.hole = self.heroData.treasure_hole[i]
		if self.sunData then
			self:remReddot(Panel_treasure)
		else	
			self:addReddot(self.__cname, Panel_treasure, -3, -3, HeroCache.reddotTreasurePostion, 1, {self.heroData.id, i})
		end	
		Panel_treasure.position = i
	end
	if isFrist == 0 and #sametype == 1 and holenum == 4 then
		self.nodes.Panel_suit_effect:removeAllChildren()
		local gameEffect = GameEffect.createEffect(self,4, 41)
		gameEffect:addTo(self.nodes.Panel_suit_effect)
		gameEffect:setPosition(cc.p(self.nodes.Panel_suit_effect:getContentSize().width/2, self.nodes.Panel_suit_effect:getContentSize().height/2))
		gameEffect:setAnimation(0,"animation_1",false)
	end
	self:showReddot()
	if holenum > 0 then
		self.nodes.Image_suit_bg:show()
	else
		self.nodes.Image_suit_bg:hide()
	end
	if #sametype == 1 and holenum == 4 then
		self.nodes.Image_big_tre_bg:show()
		g_loadTextureByCode(self.nodes.Image_big_tre_bg, 'res/icon/Treasure/treasure_'..sametype[1]..'.png',self)
		self.nodes.Image_suit_light:show()
		g_loadTextureByCode(self.nodes.Image_suit_light, 'res/icon/Treasure/treasure_suit_'..sametype[1]..'.png',self)
		self.nodes.Image_suit_light_bg:show()
		g_loadTextureByCode(self.nodes.Image_suit_light_bg, 'res/icon/Treasure/treasure_suit_bg_'..sametype[1]..'.png',self)
	else
		self.nodes.Image_big_tre_bg:hide()
		self.nodes.Image_suit_light:hide()
		self.nodes.Image_suit_light_bg:hide()
	end
	for i=1,4 do
		local Image_tre_part = g_seekWidgetByName(self.Panel_treasure, 'Image_tre_part_'..i)
		local Image_suitlight = g_seekWidgetByName(self.Panel_treasure, 'Image_suitlight_'..i)
		if #sametype == 1 and holenum == 4 then
			Image_tre_part:hide()
			Image_suitlight:hide()
		end
	end
end

function UIMyHero:changeTreasure(sender)
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData and not g_isFinishByIndex(sunData.Treasure,sender.position) then
		return 
	end
	g_openDlgWithName('UIMyHeroTreasureList', nil, {position = sender.position, heroid = self.heroData.id})
end

function UIMyHero:openSkillSelect(sender)
	if not sender.isLock then
		return
	end	
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData and not g_isFinishByIndex(sunData.Fixed_skill,sender.skillIndex) then
		return 
	end	
	g_openDlgWithName("UIMyHeroGift",nil,{hero = self.heroData,index = sender.skillIndex})
end

function UIMyHero:touchGift(sender)
	local sunData = ResonanceCache.isSunHero(self.heroData.id)
	if sunData and not g_isFinishByIndex(sunData.Fixed_skill,sender.giftIndex)  then
		if self.heroData.learn_skill[sender.giftIndex] > 0 then
			local level = g_tab("TAB_Skill",self.heroData.learn_skill[sender.giftIndex],"Level")
			g_openDlgWithName("UITipsSkill",nil,{self.heroData.learn_skill[sender.giftIndex],level,true})
		end	
		return 
	end
	if sender.data and sender.isLock then
		g_openDlgWithName("UIMyHeroSkillUp",nil,{hero = self.heroData,giftIndex = sender.giftIndex})
	else

	end
end

function UIMyHero:getHeroDataIndex()
	for i,v in ipairs(self.allDatas) do
		-- print(self.heroData.id,v.id)
		if self.heroData.id == v.id then
			return i
		end
	end
end

function UIMyHero:getHeroDataByIndex(index)
	for i,v in ipairs(self.allDatas) do
		if i == index then
			return v
		end
	end
end

function UIMyHero:onMessage(msgId,reader)
	-- print(reader)
	if msgId == msg_pb.MSGID_HERO_UP_LV_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			-- self:showReddot()
			self.Panel_effect_levelup:removeAllChildren()
			local heroLvUp  = GameEffect.createEffect(self,4,20)
			heroLvUp:addTo(self.Panel_effect_levelup)
			heroLvUp:setPosition(self.Panel_effect_levelup:getContentSize().width/2,0)
			heroLvUp:setAnimation(0,"animation",false)

			g_closeDlgWithName("UIFightUpNum")
			g_openDlgWithName("UIFightUpNum",nil,{lastHeroData = self.lastLvupHeroData,newHeroData = self.heroData})
		end
	elseif msgId == msg_pb.MSGID_HERO_ATTACH_EQUIPMENT_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
			self:equipAction()
		end
	elseif msgId == msg_pb.MSGID_HERO_ATTACH_RUNE_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
			self:runeAction()
		end
	elseif msgId == msg_pb.MSGID_HERO_DETTACH_RUNE_RESP then	
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_HERO_BREAK_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
		end
	elseif msgId == msg_pb.MSGID_HERO_UP_STAR_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			g_award(reader)
			-- a = p+1
            self.heroData = HeroCache.getHeroInfo(self.heroData.id)
            self:showFollower()
			if self.heroData.star <= 13 then
				self:getAllDatas()
				self.starUpNeedHeros = {}
				self.starUpNeedHeros[1] = {}
				self.starUpNeedHeros[2] = {}
				self.starUpNeedHeros[3] = {}
				self:drawBaseInfo()
				-- if GAME_NAME == "xiyou" then
				-- 	self:showBaseinfo()
				-- 	self:drawStar()
				-- else
				if self.starlvlimit ~= 0 then
					if self:haveMoreStarHero(self.heroData.star)  then
						if self.Button_star:isVisible() then
							self:drawStar()
						else
							self:showEquip()	
						end
					else
						self:showBaseinfo()
					end
				elseif self.Button_star:isVisible() then
					self:drawStar()
				else
					self:showEquip()	
				end
				if g_manager:find("UIWeakGuide") then
					g_checkWeakGuideOver()
				end
				g_openDlgWithName("UIMyHeroStarUP",nil,{lastHeroData = self.lastStarHeroData,newHeroData = self.heroData})
				g_award(reader)
				if g_manager:find("UIMyHeroBag") then
					g_manager:find("UIMyHeroBag"):drawListView()
				end
			elseif self.heroData.star > 13 then
				if self.heroData.star == 18 or self.heroData.star == 23 then
					g_openDlgWithName("UIMyHeroNextUp",nil,{lastHeroData = self.lastStarHeroData,newHeroData = self.heroData,_type = 1002})
					g_openDlgWithName("UIMyHeroNextChange",nil,{hero = self.heroData})
					self:drawBtns()
					-- dump(self.heroData)
					-- if self.heroData.star == 23 then
						self.nodes.Button_next_get:hide()
						self.nodes.Image_next_unlock:hide()
						-- self:showBaseinfo()	
					-- else
					-- 	self:drawNextStar()		
					-- end	
				else
					g_openDlgWithName("UIUpSuccess",DlgManager._tips,{pic = 1})
					g_openDlgWithName("UIMyHeroNextUnlock",nil,{lastHeroData = self.lastStarHeroData,newHeroData = self.heroData,index = self.selectFrame })
					self:drawNextStar()
				end	
				if self.heroData.star >= 13 and self.heroData.star <18 then
					if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
						-- return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10386,"Value")))
						self:showBaseinfo()	
						return
					end	
					
				elseif self.heroData.star >= 18 then 
					if self.heroData.star >=19 then
					else
						if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
							-- return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10387,"Value")))
							self:showBaseinfo()	
							return
						end	
					end	
					
				end	

				
			end	
		end
	elseif msgId == msg_pb.MSGID_HERO_AUTO_ATTACH_EQUIPMENT_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:showEquip()
			if table.indexof(self.heroData.equip_hole,0) then
			else
				self.iswary = not self.iswary
			end
			
			self:upDatatext()
			self:onekeyEquipAction()
			if g_manager:find("UIWeakGuide") then
				g_checkWeakGuideOver()
			end
		end
	elseif msgId == msg_pb.MSGID_HERO_DETTACH_EQUIPMENT_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
			self:equipAction()
		end
	elseif msgId == msg_pb.MSGID_HERO_AUTO_DETTACH_EQUIPMENT_RESP then	
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:showEquip()
			if not g_manager:find("UIGuildTask") and  self and self.heroData and table.indexof(self.heroData.equip_hole,0) then
				self.iswary = not self.iswary
			else
				
			end
			if self.upDatatext then
				self:upDatatext()
			end
			
		end
	elseif msgId == msg_pb.MSGID_HERO_LEARN_FORGET_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawGift()
		end
	elseif msgId == msg_pb.MSGID_HERO_LEARN_UP_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawGift()
		end	
	elseif msgId == msg_pb.MSGID_HERO_LEARN_SKILL_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawGift()
		end	
	elseif msgId == msg_pb.MSGID_HERO_OPEN_SOUL_RESP then
	
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_HERO_UPLEVEL_SOUL_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_ITEM_REFINE_RESP then	
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_HERO_RESET_SOUL_RESP then   
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_HERO_RESET_RESP then
        if reader.returncode == 0 then
            self:showBaseinfo()
        end
    elseif msgId == msg_pb.MSGID_HERO_UPDATE_RESP then
    	if reader.returncode == 0 then
    		self.heroData = HeroCache.getHeroInfo(self.heroData.id)
            if g_manager:find("UIAidProject") or g_manager:find("UIForce") then
            else
                self:drawBaseInfo()
            end
    	end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_UP_RESP then
        if reader.returncode == 0 then
            self:showFollower()
        end
    elseif msgId == msg_pb.MSGID_HERO_ATTENDANT_RECYCLE_RESP then
        if reader.returncode == 0 then
            self:showFollower()
    end
	elseif msgId == msg_pb.MSGID_HERO_LOCK_RESP then
	
		if reader.returncode == 0 then
			if self.heroData.lock == 1 then
				g_showListTips(1715)
			else
				g_showListTips(1716)	
			end
			
		end
	elseif msgId == msg_pb.MSGID_SKIN_LIST_RESP and reader.returncode == 0 then
		self.heroData = HeroCache.getHeroInfo(self.heroData.id)
		local starMd = LocalData.getHeroBaseInfo(self.heroData.configid,self.heroData.star)
		if self.heroData.skinid > 0 then
			g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..g_tab('TAB_Skin', self.heroData.skinid, 's_ModelId')..".png",self)
		else
			g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..starMd.PictureID ..".png",self)
		end
	elseif msgId == msg_pb.MSGID_HERO_DETTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawTreasure()
	elseif msgId == msg_pb.MSGID_HERO_ATTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawTreasure()
	elseif msgId == msg_pb.MSGID_TREASURE_EXCHANGE_RESP and reader.returncode == 0 then
		self:drawTreasure()
	elseif msgId == msg_pb.MSGID_HERO_AUTO_ATTACH_TREASURE_RESP and reader.returncode == 0 then
		self:drawTreasure()
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
           self.Text_coins_num_1:setString(g_getBigNumString(ItemCache.getItemCount(8005)))
        	self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))
        end
	elseif msgId == msg_pb.MSGID_TOTEM_ATTACHE_RESP then    
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_TOTEM_DETTACH_RESP then    
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
		end
	elseif msgId == msg_pb.MSGID_TOTEM_RESOLVE_RESP then
        if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
        end 	
	elseif msgId == msg_pb.MSGID_TOTEM_LEVEL_RESP then    
        if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
        end
    elseif msgId == msg_pb.MSGID_TOTEM_GRADE_RESP then    
        if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawEquip()
        end	
    elseif msgId == msg_pb.MSGID_SKIN_RESOLVE_RESP and reader.returncode == 0 then
    	self:drawBaseInfo()
    elseif msgId == msg_pb.MSGID_SKIN_CHANG_RESP and reader.returncode == 0 then
    	self:drawBaseInfo()
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_ACTIVETE_RESP and reader.returncode == 0 then
    	self.heroData.exclusive_id = reader.exclusive.id
    	-- self:drawEeleExclusive()
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_LEVEL_RESP and reader.returncode == 0 then
		self:drawEeleExclusive()
	elseif msgId == msg_pb.MSGID_EXCLUSIVE_GRADE_RESP and reader.returncode == 0 then
		self:drawEeleExclusive()
	elseif msgId == msg_pb.MSGID_EXCLUSIVE_RESOLVE_RESP and reader.returncode == 0 then
		self.heroData.exclusive_id = 0
		self:drawEeleExclusive()
	elseif msgId == msg_pb.MSGID_HERO_STAR_LIBERATE_RESP and reader.returncode == 0 then
		-- g_openDlgWithName("UIMyHeroNextUnlock",nil,{lastHeroData = self.lastStarHeroData,newHeroData = self.heroData,index = self.selectFrame })
		-- self:drawNextStar()
		-- g_openDlgWithName("UIMyHeroNextChange",nil,{hero = self.heroData})
		self:showBaseinfo()
        self:setLockNext()
	elseif msgId == msg_pb.MSGID_HERO_STAR_STEP_RESP and reader.returncode == 0 then
		-- g_openDlgWithName("UIMyHeroNextUp",nil,{lastHeroData = self.lastStarHeroData,newHeroData = self.heroData,_type = 1002})
		-- self:drawNextStar()	
	elseif msgId == msg_pb.MSGID_HERO_STAR_SHAPE_RESP and reader.returncode == 0 then
		self.heroData.shapeid = reader.shapeid
		self:drawBaseInfo()	
	elseif msgId == msg_pb.MSGID_RESONATE_GETEXTENDS_RESP and reader.returncode == 0 then
		self.heroData = HeroCache.getHeroInfo(self.heroData.id)	
		self.sunData,self.baseid = ResonanceCache.isSunHero(self.heroData.id)
		if not self.Button_equip:isBright() then
			self:drawEquip()
			return
		end

		print(debug.traceback())
		if not self.Button_gift:isBright() then
			self:drawGift()
			return
		end
		if not self.Button_treasure:isBright() then
			self:drawTreasure()
			return
		end
	elseif msgId == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then
		if reader.returncode == 0 then
			self.change = true;
			self.heroData = HeroCache.getHeroInfo(self.heroData.id)	
			for i, v in ipairs(reader.orbment) do
				for i_, v_ in ipairs(v.heroids) do
					if v_.value == self.heroData.id then
						self.heroData.orbmentid = v.configid
					end
				end
			end
			self:drawOrb()
		end
	elseif  msgId == msg_pb.MSGID_ORBMENT_MOUNTUP_RESP then	
		if reader.returncode == 0 then
			self.change = true;
			for i, v in ipairs(reader.orbment) do
				for i_, v_ in ipairs(v.heroids) do
					if v_.value == self.heroData.id then
						self.heroData.orbmentid = v.configid
					end
				end
			end
			self.isSHowOrbEff = true
			self:drawOrb()
		end
	end
end

function UIMyHero:openTreasureAdd( ... )
	for i,v in ipairs(self.heroData.treasure_hole) do
		if v > 0 then
			return g_openDlgWithName("UIMyHeroTreasureAdd",DlgManager._border,{data = self.heroData})
		end
	end
	g_showTipsById(2793)
end

function UIMyHero:openTreasureList()
	g_openDlgWithName('UITreasureList')
end

function UIMyHero:openTreasureLuck()
	g_openDlgWithName('UITreasureFete')
end

function UIMyHero:openTreasureShop()
	g_openDlgWithName('UITreasureShop')
end

function UIMyHero:openTreasureSuit()
	-- g_showTipsById(1677)
	g_openDlgWithName("UIMyHeroTreasureSuit", nil, {heroData = self.heroData})
end

function UIMyHero:equipAction()
	print(self.equipIndex,"_____________")
	if not self.Panel_equips then
		return
	end	
	if not g_manager:find("UIEquipSoul") then
		print(1111)
		local heroLvUp  = GameEffect.createEffect(self,4,19)
		heroLvUp:addTo(self.Panel_equips[self.equipIndex])
		heroLvUp:setPosition(self.Panel_equips[self.equipIndex]:getContentSize().width/2,self.Panel_equips[self.equipIndex]:getContentSize().height/2)
		heroLvUp:setAnimation(0,"animation",false)
	end
	self.iswary = false
	-- dump(self.heroData.equip_hole)
	local count = 0	
	for i,v in ipairs(self.heroData.equip_hole) do
		if v == 0 then
			self.iswary = true
			count = count + 1
		end
	end
	if count == 4 and not g_manager:find("UIEquipSoul") then
		-- g_showTipsById(1103)
	end
	self:upDatatext()
end

function UIMyHero:runeAction()
	-- for i,v in ipairs(self.Panel_equip_sp_s) do
		
	-- end
	local heroLvUp  = GameEffect.createEffect(self,4,19)
	heroLvUp:addTo(self.Panel_equip_sp_s[self.runeIndex])
	heroLvUp:setPosition(self.Panel_equip_sp_s[self.runeIndex]:getContentSize().width/2,self.Panel_equip_sp_s[self.runeIndex]:getContentSize().height/2)
	heroLvUp:setAnimation(0,"animation",false)
	-- end
end

function UIMyHero:openSkin()
	g_openDlgWithName('UIMyHeroSkin', nil, {heroData = self.heroData})
	self:showReddot()
end

function UIMyHero:onekeyEquipAction()
	for i,v in ipairs(self.Panel_equips) do
		-- dump(v.data)
		if v.data ~= 0 then
			local heroLvUp  = GameEffect.createEffect(self,4,19)
			heroLvUp:addTo(v)
			heroLvUp:setPosition(v:getContentSize().width/2,v:getContentSize().height/2)
			heroLvUp:setAnimation(0,"animation",false)
		end
		
	end
	local count = 0	
	for i,v in ipairs(self.heroData.equip_hole) do
		if v == 0 then
			self.iswary = true
			count = count + 1
		end
	end

	if count == 4 then
		-- g_showTipsById(1103)
	end
end

function UIMyHero:showNextStar( )
	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next:setBright(false)
			self.Button_next:loadTextureDisabled("ui_myhero_201.png",1)
			self.Button_next:loadTexturePressed("ui_myhero_201.png",1)
			return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10386,"Value")))
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				self.Button_next:setBright(false)
				self.Button_next:loadTextureDisabled("ui_myhero_201.png",1)
				self.Button_next:loadTexturePressed("ui_myhero_201.png",1)
				return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10387,"Value")))
			end	
		end	
	end	
	self.Button_next:loadTexturePressed("ui_myhero_200.png",1)
	self._actions:play("windows_action_5",false)
	
	self.Panel_culture:hide()
	self.Button_rebirth:hide()
	self.Panel_equip:hide()
	self.nodes.Text_no_up:hide()
	self.nodes.Panel_resonance:hide()
			
	self.Button_soul:hide()
	if self.Button_aidproject then
		self.Button_aidproject:hide()
	end
	
	if  self.Button_lv_up then
		self.Button_lv_up:hide()
		self.Panel_money:hide()
		self.Text_heroexp_num :hide()
		self.Text_coins_num :hide()
		self.Panel_star_up:hide()
	end
	self.Panel_next:show()
	self.Button_equip_up:hide()
	
	self.Panel_gift:hide()
	if self.Panel_aid then
		self.Panel_aid:hide()
	end
	self.Image_gift_left:hide()
	self.Button_previewing:hide()
	self.Button_skillshop:hide()
	self.Button_goto_star:hide()

	if self.Panel_star_money then
		self.Panel_star_money :hide()
		self.Text_star_itemexp_num :hide()
		self.Image_star_itemexp:hide()
		self.Button_star_lv_up :hide()
		g_seekWidgetByName(self.Button_star_lv_up,"Text_star_lv_up"):hide()
		self.Button_star_lv_cost :hide()
		self.Text_star_lv_cost:hide()
		self.Text_star_go :hide()
	end
	
	self.Button_cultrue:setBright(true)
	self.Button_equip:setBright(true)
	self.Button_star:setBright(true)
	self.Button_gift:setBright(true)
	self.Button_treasure:setBright(true)
	self.Button_next:setBright(false)
	self.Button_next:getVirtualRenderer():setState(0)
	self.nodes.Button_next_get:show()
	self.Panel_treasure:hide()
	self.Button_tre_list:hide()
	self.Button_tre_get:hide()
	self.Button_tre_shop:hide()
	self:setResonateState()
	self.Button_goto_star:hide()
	g_seekWidgetByName(self._root,"Image_level_over"):hide()


    self:setLockNext()
	self:drawNextStar()
end


function UIMyHero:setLockNext()
    for i=1,4 do
        local frame = g_seekWidgetByName(self.nodes.Panel_next_info, "Panel_fire_effect_" .. i)
		UIBase:addTouchEventListenerWithType(frame,handler(self,self.openLockNext))
	end	
end

function UIMyHero:lockNextStar( ... )

	if self.heroData.star >= 13 and self.heroData.star <18 then
		if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10386,"Value")))
		end	
		
	elseif self.heroData.star >= 18 then 
		if self.heroData.star >=19 then
		else
			if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
				return g_openTips(string.format(g_getStrById(4114),g_tab("TAB_GlobleValue",10387,"Value")))
			end
		end		
	end	

	if self:lockAll() then
		self.lastStarHeroData = table.clone(self.heroData)
		
		-- g_openDlgWithName("UIMyHeroNextRasie",nil,{heroData = self.heroData,_type = 2 })
		local reader = hero_pb.MSG_HERO_UP_STAR_REQ()
		reader.hero_id = self.heroData.id
		-- local cost = reader.cost:add()
		-- reader.cost = {}
		-- local costdata = cost.costdata:add()
		-- costdata.ctype = 0
		-- costdata.id = 0
		-- for i,v in ipairs(self.starUpNeedHeros) do
		-- 	if #v ~= 0 then
		-- 		local cost = reader.cost:add() -- 数组中的元素是对象，用add来添加
		-- 		for k,m in ipairs(v) do
		-- 			local costdata = cost.costdata:add()
		-- 			costdata.ctype = m._type
		-- 			costdata.id = m.id
					
		-- 		end
		-- 	end
		-- end
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UP_STAR_REQ,reader)

		local reader = hero_pb.MSG_HERO_STAR_LIBERATE_REQ()
		reader.hero_id = self.heroData.id 
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_STAR_LIBERATE_REQ,reader)	
	else
		g_showTipsById(2)
	end	
end

function UIMyHero:changeSkill(  )
	if self.heroData.star < 18 then
		return
	end	
	g_openDlgWithName("UIMyHeroNextSelect",nil,{heroData = self.heroData,_type = 3 ,notShowChange = true})
end

function UIMyHero:drawNextStar()

	self.nodes.Text_next_zhanli_num:setString(self.heroData.fight)
	-- g_seekWidgetByName(self.nodes.Panel_next,"Button_rule",handler(self,self.openNextRule))
	if self:lockAll() then
		self.Button_next_get:setBright(true)
		self.Button_next_get:show()
	else
		self.Button_next_get:setBright(false)	
		self.Button_next_get:hide()
	end	
	if self.heroData.star >= 13 and self.heroData.star <18 then
		g_seekWidgetByName(self.nodes.Panel_star_old,"Text_star_lv"):setString(3)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Text_star_lv"):setString(14)
		if self.heroData.star > 23 or not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
			self.Button_next_get:hide()
			self.nodes.Image_next_unlock:show()
		else
			if self:lockAll() then
				self.Button_next_get:show()	
				self.nodes.Image_next_unlock:hide()
			else
				self.Button_next_get:hide()
				self.nodes.Image_next_unlock:show()
			end	
					
		end	
		self.nodes.Image_next_bg:loadTexture("ui_myhero_203.png",1)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Image_star"):loadTexture("common_395.png",1)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Text_star_lv"):hide()
		g_seekWidgetByName(self.nodes.Panel_star_old,"Image_star"):loadTexture("star_3.png",1)
		self.nodes.Text_next_unlock:setString(g_getStrById(4119))
	elseif self.heroData.star >= 18 then 
		g_seekWidgetByName(self.nodes.Panel_star_old,"Text_star_lv"):setString(14)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Text_star_lv"):setString(15)
		g_seekWidgetByName(self.nodes.Panel_star_old,"Image_star"):loadTexture("common_395.png",1)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Image_star"):loadTexture("common_398.png",1)
		g_seekWidgetByName(self.nodes.Panel_star_new,"Text_star_lv"):hide()
		g_seekWidgetByName(self.nodes.Panel_star_old,"Text_star_lv"):hide()
		print(tolua.isnull(self.nodes.Image_next_bg))
		self.nodes.Image_next_bg:loadTexture("ui_myhero_202.png",1)
		if self.heroData.star > 23  then
			self.Button_next_get:hide()
			self.nodes.Image_next_unlock:show()
		else

			if  ResonanceCache.lv or (ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") and self.heroData.star == 18) then
				self.Button_next_get:hide()
				self.nodes.Image_next_unlock:show()
			else
				if self:lockAll() then
					self.Button_next_get:show()	
					self.nodes.Image_next_unlock:hide()
				else
					self.Button_next_get:hide()
					self.nodes.Image_next_unlock:show()
				end	
			end		
			if self.heroData.star > 18 and self:lockAll() then
				self.Button_next_get:show()	
				self.nodes.Image_next_unlock:hide()
			end	
		end	
		
		self.nodes.Text_next_unlock:setString(g_getStrById(4121))
	end	

	-- if self:lockAll() then
	-- 	self.Button_next_get:setBright(true)
	-- 	self.Button_next_get:show()
	-- else
	-- 	self.Button_next_get:setBright(false)	
	-- 	self.Button_next_get:hide()
	-- end	

	for i=1,4 do
		local text = self.nodes["Text_fire_"..i]
		local Image_next_line = self.nodes["Image_next_line_"..i]
		local frame = g_seekWidgetByName(self.nodes.Panel_next_info,"Panel_fire_effect_"..i)
		-- UIBase:addTouchEventListenerWithType(frame,handler(self,self.openLockNext))
		local circle = g_seekWidgetByName(self.nodes.Panel_next_info,"Panel_circle_effect_"..i)
		frame.index = i
        self.remReddot(frame)
        frame.imagePush = nil
		frame:removeAllChildren()
        frame:setTouchEnabled(true)
		circle:removeAllChildren()
		if self.heroData.star >= 13 and self.heroData.star <18 then
			local textid = 4100
			text:setString(g_getStrById(textid+i))
			Image_next_line:loadTexture("ui_myhero_205.png",1)
			if self.heroData.star >= 13+i then
				local effect = GameEffect.createEffect(self,4,247,nil,nil,false,true)
			    effect:setPosition(cc.p(frame:getContentSize().width / 2, frame:getContentSize().height / 2))
			    if self.heroData.star <= 17 then
			    	effect:setAnimation(0,"animation_2",true)
			    else
			    	effect:setAnimation(0,"animation_1",true)
			    end		
			    effect:addTo(frame)
                frame:setTouchEnabled(false)
			end    
			if self.heroData.star == 12+i then
				local effect = GameEffect.createEffect(self,4,49,nil,nil,false,true)
			    effect:setPosition(cc.p(circle:getContentSize().width / 2, circle:getContentSize().height / 2))
			    effect:setAnimation(0,"animation",true)
                effect:addTo(circle)
			    if self.heroData.star ~= 17 and self.heroData.star ~= 22 then
					-- self:addReddot(self.__cname, frame, -10, -6, HeroCache.reddotHeroLockNextStar, 1, {hero = self.heroData})
                    
					self:addReddot(self.__cname, frame, -20, -15, HeroCache.reddotHeroStar, 1, self.heroData)
				end
			end    
		elseif self.heroData.star >= 18 then 
			local textid = 4104
			text:setString(g_getStrById(textid+i))
			Image_next_line:loadTexture("ui_myhero_204.png",1)
			if self.heroData.star >= 18+i then
				local effect = GameEffect.createEffect(self,4,247,nil,nil,false,true)
			    effect:setPosition(cc.p(frame:getContentSize().width / 2, frame:getContentSize().height / 2))
			    if self.heroData.star <= 17 then
			    	effect:setAnimation(0,"animation_2",true)
			    else
			    	effect:setAnimation(0,"animation_1",true)
			    end		
                effect:addTo(frame)
                frame:setTouchEnabled(false)
			end    
			print(self.heroData.star,"self.heroData.star")
			if self.heroData.star == 17+i then
				local effect = GameEffect.createEffect(self,4,49,nil,nil,false,true)
			    effect:setPosition(cc.p(circle:getContentSize().width / 2, circle:getContentSize().height / 2))
			    effect:setAnimation(0,"animation",true)
                effect:addTo(circle)
                
			    if self.heroData.star ~= 17 and self.heroData.star ~= 22 then
					-- self:addReddot(self.__cname, frame, -10, -6, HeroCache.reddotHeroLockNextStar, 1, {hero = self.heroData})
					self:addReddot(self.__cname, frame, -20, -15, HeroCache.reddotHeroStar, 1, self.heroData)
				end
			end  
		end	
			
	end
	-- self.nodes.Button_next_get:show()
	if self.heroData.star == 17 or self.heroData.star == 22 then
		-- self:addReddot(self.__cname, self.nodes.Button_next_get, -10, -6, HeroCache.reddotHeroLockNextStar, 1, {hero = self.heroData})
		self:addReddot(self.__cname, self.nodes.Button_next_get, -30, -36, HeroCache.reddotHeroStar, 1, self.heroData)
	end	
	self:showReddot()
	dump(self.heroData)
	-- for i=1,4 do
		
		
	-- 	if not g_isFinishByIndex(self.heroData.stepbits,i) then
	-- 		frame:getVirtualRenderer():setState(1)
	-- 		star_bg:getVirtualRenderer():setState(1)
	-- 		line:getVirtualRenderer():setState(1)
	-- 	else
	-- 		frame:getVirtualRenderer():setState(0)
	-- 		star_bg:getVirtualRenderer():setState(0)
	-- 		line:getVirtualRenderer():setState(0)
	-- 	end	

		
	-- end
end

function UIMyHero:openLockNext(sender)
	local index = 12
	if  self.heroData.star >= 18 then
		index = 17
	end	
	if sender.index+index < self.heroData.star then
		return
	end	
	self.lastStarHeroData = table.clone(self.heroData)
	self.selectFrame = sender.index
	g_openDlgWithName("UIMyHeroNextRasie",nil,{heroData = self.heroData,_type = 1 ,index = sender.index ,isnotUp = (sender.index+index ~= self.heroData.star) })
end

function UIMyHero:showSetting()
	if self.nodes.Image_all_show:isVisible() then
		self.nodes.Image_all_show:hide()
	else
		self.nodes.Image_all_show:show()
	end
end

function UIMyHero:closeUI( ... )
	local selectRaceType = self.selectRaceType
	if self._args.uifrom == 'UIResonanceUnloads' then
		g_openDlgWithName('UIResonance',DlgManager._ui)
	elseif self._args.aviewbase then
		g_openDlgWithName(self._args.aviewbase.__cname, DlgManager._ui, {outside = self._args.aviewbase.__outside,gmid = self._args.aviewbase.__gmid}, 9999)
	else
		if g_manager:find("UIMyHeroBag") then
			if g_is_ios_check then
				g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
			else
				g_openDlgWithName("UIMyHeroBag",DlgManager._ui,{selectPage = 1,selectRaceTypeHero = selectRaceType ,selectRaceTypeBook = 1}):drawListView()
			end
			
		else
			g_openDlgWithName("UIMyHeroBag",DlgManager._ui,{selectPage = 1,selectRaceTypeHero = selectRaceType ,selectRaceTypeBook = 1})
		end
	end
	self.Panel_effect_levelup:removeAllChildren()
	self:releaseChildren()
	self:close()
end

function UIMyHero:releaseChildren()
	if self.Panel_equips then
		for i,v in ipairs(self.Panel_equips) do
			local Panel_item = g_seekWidgetByName(v,"Panel_item")
			Panel_item:removeAllChildren()
		end
	end
end

function UIMyHero:onExit()
	-- if not g_manager:find("UICity") then
	-- 	g_openDlgWithName("UICity",DlgManager._view)
	-- end
end

return UIMyHero