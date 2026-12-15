local UIMyHeroBag = class("UIMyHeroBag",UIBase)

function UIMyHeroBag:onInit()
	self.csbPath = "res/ccs/UIMyHeroBag.csb"
	self:createNode()
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_MISSION_INFO_REQ)        --圣纹成就列表
	self.achieveBtnTrue = false
	self.achUpdateTrue = false
	self.selectPage = self._args.selectPage or 1
	self.selectRaceTypeHero = self._args.selectRaceTypeHero or 6
	self.selectRaceTypeBook = self._args.selectRaceTypeBook or 6
	self.selectRaceTypeSacristy = self._args.selectRaceTypeSacristy or 1
	self.nodes.Button_main:hide()
	self.nodes.Button_add:hide()
	self.selectLineType = 1
	if GameUserDefault.getString("uimyherobag_"..g_player.id) ~= "" then
		self.selectLineType = tonumber(GameUserDefault.getString("uimyherobag_"..g_player.id))
	end
	if g_is_ios_check then
		g_seekWidgetByName(self._root,"Button_1",handler(self,self.close))
		self.raceImgs = {
			"common_33.png",
			"common_34.png",
			"common_35.png",
			"common_36.png",
			"common_37.png",
			"common_32.png",
	    }
		self:drawiosHero()
		return
	end
	if GAME_NAME == "xiyou" then
		self.selectRaceTypeSacristy = 2
		self.Text_sacristy_lv = g_seekWidgetByName(self._root,"Text_sacristy_lv")
	end
	self.ListView_wide = g_seekWidgetByName(self._root,"ListView_wide")
	g_seekWidgetByName(self._root,"Button_explain",function ()
		g_openDlgWithName("UIRule",nil,{50})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_refer, function()
		g_openDlgWithName('UIStrongerRefer')
	end)

	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }
	self.textTips = {
		1792,1793,1794,1795,1796,1791,3494
	}
	if GAME_NAME == "xiyou" then
		self.title_des = {g_getStrById(2),g_getStrById(67),g_getStrById(68)}
		self.Text_title_des = g_seekWidgetByName(self._root,"Text_title_des")
	end
	self.ListView_pages = {}
	for i=1,2 do
		self.ListView_pages[i] = g_seekWidgetByName(self._root,"ListView_page"..i)
	end
	
	self.Panel_heroitem = g_seekWidgetByName(self._root,"Panel_heroitem")

	self.btns = {
		g_seekWidgetByName(self._root,"Button_equip",handler(self,self.selectPageFunc)),
		g_seekWidgetByName(self._root,"Button_item",handler(self,self.selectPageFunc)),
		g_seekWidgetByName(self._root,"Button_chip",handler(self,self.selectPageFunc)),
		g_seekWidgetByName(self._root,"Button_help",handler(self,self.selectPageFunc)),
		g_seekWidgetByName(self._root,"Button_other",handler(self,self.selectPageFunc)),
	}
	-- self.btnTexts = {
	-- 	g_seekWidgetByName(self._root,"Text_equip"),
	-- 	g_seekWidgetByName(self._root,"Text_item"),
	-- 	g_seekWidgetByName(self._root,"Text_chip"),
	-- 	g_seekWidgetByName(self._root,"Text_help"),
	-- 	g_seekWidgetByName(self._root,"Text_other"),
	-- }
	-- local btnindex = {1,2,3,4,5}
	self.nodes.Button_help:hide()
	self.nodes.Panel_help:hide()
	-- self.nodes.ListView_wide:setEnabled(false)
	self.nodes.Button_left_0:hide()
	self.nodes.Button_right_0:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_INFO_REQ) -- 机甲
	self.isShowBtnadd = g_player.lv >= g_tab("TAB_GlobleValue",10367,"Value") and g_player.svropenday >= g_tab("TAB_GlobleValue",10366,"Value")
	if g_tab("TAB_GlobleValue",10353,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10353,"Value") and MissionCache.isRelieferOpen()  then
		self.nodes.Button_help:show()
		-- btnindex = {1,2,3,4,5}
		self.nodes.Button_left_0:show()
		self.nodes.Button_right_0:show()
		-- self.nodes.ListView_wide:setEnabled(true)
		self:addTouchEventListenerWithType(self.nodes.Button_left_0, handler(self, self.changeArrow))
		self:addTouchEventListenerWithType(self.nodes.Button_right_0, handler(self, self.changeArrow))
		-- table.insert(self.btns,g_seekWidgetByName(self._root,"Button_help",handler(self,self.selectPageFunc)))
		-- table.insert(self.btnTexts,g_seekWidgetByName(self._root,"Text_help"))
		self:delayFunc(function (  )
			print("有相同的精灵")
			if g_manager:find("UIGuildTask") then
				self.nodes.ListView_wide:jumpToItem(5, cc.p(0.5,0.5), cc.p(0,0))
			end	
		end,1)
	else
		local btns = {}
		local text = {}
		for i,v in ipairs(self.nodes.ListView_wide:getItems()) do
			if i ~= 4 then
				table.insert(btns,v:clone())
			end	
		end
		self.nodes.ListView_wide:removeAllChildren()
		for i,v in ipairs(btns) do
			UIBase:addTouchEventListenerWithType(v,handler(self,self.selectPageFunc))
			self.nodes.ListView_wide:pushBackCustomItem(v)
		end
		-- self.btns = {
		-- 	g_seekWidgetByName(self._root,"Button_equip",handler(self,self.selectPageFunc)),
		-- 	g_seekWidgetByName(self._root,"Button_item",handler(self,self.selectPageFunc)),
		-- 	g_seekWidgetByName(self._root,"Button_chip",handler(self,self.selectPageFunc)),
		-- 	g_seekWidgetByName(self._root,"Button_other",handler(self,self.selectPageFunc)),
		-- }
		-- self.btnTexts = {
		-- 	g_seekWidgetByName(self._root,"Text_equip"),
		-- 	g_seekWidgetByName(self._root,"Text_item"),
		-- 	g_seekWidgetByName(self._root,"Text_chip"),
		-- 	g_seekWidgetByName(self._root,"Text_other"),
			
		-- }
	end	
	if g_player.lv < g_tab("TAB_GlobleValue", 10480, 'Value') or g_is_ios_check then
		g_seekWidgetByName(self._root,"Button_other"):hide()
	end
	self.Button_chip = g_seekWidgetByName(self._root,"Button_chip"):hide()
	if g_tab("TAB_GlobleValue", 10292, 'Value') and  g_player.lv >= g_tab("TAB_GlobleValue", 10292, 'Value') then
		g_seekWidgetByName(self._root,"Button_chip"):show()
	else
		self.nodes.ListView_wide:removeChildByName("Button_chip")
	end
	dump(#self.nodes.ListView_wide:getItems())
	self.btns = self.nodes.ListView_wide:getItems()
	for i,v in ipairs(self.btns) do
		if v:getName() == "Button_equip" then
			v.pageIndex = 1
			v.index = 1
			v.Text = g_seekWidgetByName(v,"Text_equip")
			self:addReddot(self.__cname, v, -12, -14, HeroCache.reddotHeroTabMain, 1)
		elseif v:getName() == "Button_item" then
			v.pageIndex = 2
			v.index = 2
			v.Text = g_seekWidgetByName(v,"Text_item")
			self:addReddot(self.__cname, v, -12, -14, HandbookCache.reddotHandbook, 1)
		elseif v:getName() == "Button_chip" then
			v.pageIndex = 3
			v.index = 3
			v.Text = g_seekWidgetByName(v,"Text_chip")
			self:addReddot(self.__cname, v, -12, -14, DueldiskCache.reddotDueldisk, 1)
		elseif v:getName() == "Button_help" then
			v.pageIndex = 4
			v.index = 4
			v.Text = g_seekWidgetByName(v,"Text_help")
			self:addReddot(self.__cname, v, -12, -14, supportVehicleCache.roddetMecha, 1)
		elseif v:getName() == "Button_other" then
			v.pageIndex = 5
			v.index = 5
			v.Text = g_seekWidgetByName(v,"Text_other")
			self:addReddot(self.__cname, v, -12, -14, function()
				for _i=1,5 do
					if SacristyCache.heroReddot(nil, _i) then
						return true
					end
				end
			end , 1)
		end
	end
	-- for i,v in ipairs(self.btns) do
	-- 	v.pageIndex = btnindex[i]
	-- end
	self.Button_favor = g_seekWidgetByName(self._root,"Button_favor",handler(self,self.showFavor))
	g_seekWidgetByName(self._root,"Text_equip")
	g_seekWidgetByName(self._root,"Text_item")
	g_seekWidgetByName(self._root,"Text_chip")
	g_seekWidgetByName(self._root,"Text_other")
	g_seekWidgetByName(self._root,"Text_help")
	self.Text_diamond_num = g_seekWidgetByName(self._root,"Text_diamond_num")
	self.Button_diamond_add = g_seekWidgetByName(self._root,"Button_diamond_add",handler(self,self.addHeroNum))
	self.Button_types = {}
	for i=1,7 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectRaceTypeFunc))
		self.Button_types[i].raceType = i
		self.Button_types[i].Image_select = g_seekWidgetByName(self.Button_types[i],"Image_select")
	end
	self.Button_fashion = g_seekWidgetByName(self._root,"Button_fashion",handler(self,self.showFashtion))
	self.Button_library = g_seekWidgetByName(self._root,"Button_library",handler(self,self.showLibary))
	self.Button_form = g_seekWidgetByName(self._root,"Button_form",handler(self,self.showFormation))
	self.isFirstIn = true
	self.Text_diamond_num:setString(#HeroCache.heroInfo.."/"..g_player.maxHeros)
	self.Panel_sacristy = g_seekWidgetByName(self._root,"Panel_sacristy"):hide()
	if g_is_ios_check then
	else
		self.nodes.Panel_dueldisk_unlock:hide()
		self.nodes.Panel_dueldisk:hide()
	end
	self.Panel_hero_num = g_seekWidgetByName(self._root,"Panel_hero_num")
	self.Image_back1 = g_seekWidgetByName(self._root,"Image_back1")
	self.Image_type_bg = g_seekWidgetByName(self._root,"Image_type_bg")
	self:panelSacristy()
	self:selectPageFunc({pageIndex = self.selectPage})
	print("g_player.maxHeros",g_player.maxHeros)
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_HANDBOOK_REQ)				--图鉴
	self:addReddot(self.__cname, self.Button_favor, -12, -14, FavorCache.checkHavePush, 1)
	-- self:addReddot(self.__cname, self.btns[1], -12, -14, HeroCache.reddotHeroTabMain, 1)
	-- self:addReddot(self.__cname, self.btns[2], -12, -14, HandbookCache.reddotHandbook, 1)
	-- self:addReddot(self.__cname, self.btns[3], -12, -14, DueldiskCache.reddotDueldisk, 1)
	-- self:addReddot(self.__cname, self.btns[4], -12, -14, supportVehicleCache.roddetMecha, 1)
	-- self:addReddot(self.__cname, self.btns[5], -12, -14, SacristyCache.heroReddot, 1)
	self:addReddot(self.__cname, self.nodes.Button_form, -6, -7, HeroCache.reddotLineupFrom, 1)
	self:addReddot(self.__cname, self.nodes.Button_refer, -16, -18, HeroCache.reddotStrongerRefer, 1)
	self:showReddot()
end

function UIMyHeroBag:drawChangeLineBtn()
	self.Button_add_line = g_seekWidgetByName(self.nodes.Image_type_bg,"Button_add"):hide()
	self.Button_main_line = g_seekWidgetByName(self.nodes.Image_type_bg,"Button_main"):hide()
	if self.isShowBtnadd then 
		if self.selectLineType == 1 then
			self.Button_add_line:hide()
			self.Button_main_line:show()
		else
			self.Button_add_line:show()
			self.Button_main_line:hide()
		end
		local Text_main = g_seekWidgetByName(self.Button_main_line,"Text_main")
		Text_main:setString(g_getStrById(4734))
		local Text_add = g_seekWidgetByName(self.Button_add_line,"Text_add")
		Text_add:setString(g_getStrById(4735))
		UIBase:addTouchEventListenerWithType(self.Button_add_line,handler(self,self.changeShowLine))
		UIBase:addTouchEventListenerWithType(self.Button_main_line,handler(self,self.changeShowLine))
		-- self:changeShowLine()
	end
end

function UIMyHeroBag:changeShowLine(sender)
	if self.selectLineType == 1 then
		self.Button_add_line:show()
		self.Button_main_line:hide()
		self.selectLineType = 2
	else
		self.Button_add_line:hide()
		self.Button_main_line:show()
		self.selectLineType = 1
	end
	self:drawListView()
end

function UIMyHeroBag:changeArrow(sender)
	local innerx = math.floor(self.nodes.ListView_wide:getInnerContainer():getPositionX())
	local padwid = self.nodes.ListView_wide:getInnerContainer():getContentSize().width - self.nodes.ListView_wide:getContentSize().width
	local eachwidth = padwid / (#self.btns - 4)
	print('innerx, padwid, eachwidth')
	print(innerx, padwid, eachwidth)
	local minpageindex = 1
	local maxpageindex = 1
	for i,v in ipairs(self.btns) do
		if v.index < minpageindex then
			minpageindex = v.index
		end
		if v.index > maxpageindex then
			maxpageindex = v.index
		end
	end
	if sender == self.nodes.Button_right_0 then -->
		if innerx > -padwid then
			self.nodes.ListView_wide:getInnerContainer():setPositionX(innerx - math.min(eachwidth, padwid + innerx))
		end
		if self.selectPage < maxpageindex then
			for i,btn in ipairs(self.btns) do
				if btn.index > self.selectPage then
					self:selectPageFunc(btn)
					break
				end
			end
		end
	else
		if innerx < 0 then
			self.nodes.ListView_wide:getInnerContainer():setPositionX(innerx + math.min(eachwidth, -innerx))
		end
		if self.selectPage > minpageindex then
			for i,btn in ipairs(self.btns) do
				local btn = self.btns[#self.btns + 1 - i]
				if btn.index < self.selectPage then
					self:selectPageFunc(btn)
					break
				end
			end
		end
	end
	-- local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectPageFunc))
	-- if self.selectPage == sender.index then
	-- 		return
	-- 	end
	-- end
	-- self.isFirstIn = false
	-- self.selectPage = sender.index 
end

function UIMyHeroBag:drawiosHero()
	table.sort( HeroCache.heroInfo, function(a, b) 
		return g_sort_table_min(a,b,{"fight","star"})
	end)
	for i=1,5 do
		local data = HeroCache.heroInfo[i]
		local Image_card_bg = g_seekWidgetByName(self.nodes.Panel_root1, 'Image_card_bg_'..i)
		local Panel_hero = g_seekWidgetByName(Image_card_bg, 'Panel_hero')
		if data then
			Panel_hero:show()
			local Image_icon = g_seekWidgetByName(Panel_hero, 'Image_icon')
			local Image_race_type = g_seekWidgetByName(Panel_hero, 'Image_race_type')
			local Text_lv = g_seekWidgetByName(Panel_hero, 'Text_lv')
			local Panel_star = g_seekWidgetByName(Panel_hero, 'Panel_star')
			local Panel_star_high = g_seekWidgetByName(Panel_hero, 'Panel_star_high')
			local Text_aptitude = g_seekWidgetByName(Panel_hero, 'Text_aptitude')
			local Text_star_lv = g_seekWidgetByName(Panel_hero, 'Text_star_lv')
			local Image_line = g_seekWidgetByName(Panel_hero, 'Image_line'):hide()
			local localData = g_tab("TAB_Hero",data.configid)
			local baseInfo = LocalData.getHeroBaseInfo(data.configid,data.star)
			local Quality = baseInfo.Quality or 1
		    g_loadTextureByCode(Image_card_bg, 'res/icon/CallCard/quality_'..Quality..'.png')
		    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
		    Text_lv:setString(data.lv)
		    if data.star then
		        g_setStar(Panel_star,Panel_star_high,data.star)
		    else
		        Text_star_lv:setString("")
		        Panel_star_high:hide()
		    end
		    Text_aptitude:setString(g_getStrById(2918)..g_tab("TAB_Hero", data.configid, 's_ShowQuality'))
		    g_loadTextureByCode(Image_icon,"res/icon/HeroRewardHead/herorewardhead_"..baseInfo.Icon..".png",self)
		    local line = g_player.lineups[1][1]
			if table.indexOf(line.heroid,data.id) or data.id == line.relieferid then
				Image_line:show()
			end
			self:addTouchEventListenerWithType(Image_card_bg, function()
				g_openDlgWithName("UIMyHero",DlgManager._window,{allDatas = HeroCache.heroInfo,heroData = data,selectRaceType = 6})
			end, nil, 1.0)
	   	else
	   		Panel_hero:hide()
	   		Image_card_bg:setTouchEnabled(false)
	   	end
	end
end

function UIMyHeroBag:showFavor()
	local openLv =  g_tab("TAB_GlobleValue",10322,"Value")
	if g_player.lv < openLv then
		g_openTips(g_getStrById(7),openLv)
		return
	end
	g_openDlgWithName("UIMyHeroFavor")
end

function UIMyHeroBag:drawEffect(Panel_effect_quality_box,Panel_effect_quality,animation_key)
	local effectid = 100
	if animation_key then
		effectid = 303
	end
    local effec1 = GameEffect:create(self,4,effectid)
    effec1:setPosition(Panel_effect_quality_box:getContentSize().width/2,Panel_effect_quality_box:getContentSize().height/2)
    if animation_key then
    	effec1:setAnimation(0,animation_key,true)
    else
    	effec1:setAnimation(0,"animation_1",true)
    end
    effec1:addTo(Panel_effect_quality_box)

    local effec2 = GameEffect:create(self,4,100)
    effec2:setPosition(Panel_effect_quality:getContentSize().width/2,Panel_effect_quality:getContentSize().height/2)
    effec2:setAnimation(0,"animation_2",true)
    effec2:addTo(Panel_effect_quality)
end

--圣器 star
function UIMyHeroBag:panelSacristy()
	self.Image_badge = g_seekWidgetByName(self.Panel_sacristy,"Image_badge")
	self.Button_achieve  = g_seekWidgetByName(self.Panel_sacristy,"Button_achieve",handler(self,self.achieveBtn))
    self.Button_details = g_seekWidgetByName(self.Panel_sacristy,"Button_details",handler(self,self.openTips))
    self.Image_sacristy = g_seekWidgetByName(self.Panel_sacristy,"Image_sacristy")
    self.Panel_sacristy_effect = g_seekWidgetByName(self.Panel_sacristy,"Panel_sacristy_effect")
    self.Image_locked = g_seekWidgetByName(self.Panel_sacristy,"Image_locked")
    self.Text_name = g_seekWidgetByName(self.Panel_sacristy,"Text_name")
	self.Text_mark = g_seekWidgetByName(self.Panel_sacristy,"Text_mark")
	self.Text_chaos_noup = g_seekWidgetByName(self.Panel_sacristy,"Text_chaos_noup")

	self.Panel_property = g_seekWidgetByName(self.Panel_sacristy,"Panel_property")
    self.ListView_property = g_seekWidgetByName(self.Panel_sacristy,"ListView_property")
	self.Panel_property_show = g_seekWidgetByName(self._root,"Panel_property_show")
	self.Button_left = g_seekWidgetByName(self.Panel_sacristy,"Button_left",handler(self,self.changeSacristy))
	self.Button_left.index = 1
	self.Button_right = g_seekWidgetByName(self.Panel_sacristy,"Button_right",handler(self,self.changeSacristy))
	self.Button_right.index = 2

	self.Button_look = g_seekWidgetByName(self.Panel_sacristy,"Button_look",handler(self,self.sacristyLook))
	self.Button_look:hide()
	self.Button_strong = g_seekWidgetByName(self.Panel_sacristy,"Button_strong",handler(self,self.sacristyStrong))
	self.Button_strong:hide()
	self.IconData = g_tabSrc("TAB_HallowsRule")
	if   g_tab("TAB_GlobleValue",10356,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10356,"Value") and #SacristyCache.info >= 5  then
		self:showSacStrong()
	end
	self.Button_up = g_seekWidgetByName(self.Panel_sacristy,"Button_up",handler(self,self.sacristyUp))
	self.Button_advance  = g_seekWidgetByName(self.Panel_sacristy,"Button_advance ",handler(self,self.sacristyAdvance))
	
	self.Text_up  = g_seekWidgetByName(self.Button_up,"Text_up")
	self.Text_achieve = g_seekWidgetByName(self.Button_achieve,"Text_achieve")
	self.Text_advanced  = g_seekWidgetByName(self.Button_advance,"Text_advanced")
	self.Panel_lvup = g_seekWidgetByName(self.Panel_sacristy,"Panel_lvup"):hide()
	self.Panel_achieve = g_seekWidgetByName(self.Panel_sacristy,"Panel_achieve"):hide()
	self.Button_levelUp = g_seekWidgetByName(self.Panel_lvup,"Button_up",handler(self,self.sacristyLevelUp))
	self.Panel_advance = g_seekWidgetByName(self.Panel_sacristy,"Panel_advance"):hide()
	self.Panel_lock = g_seekWidgetByName(self.Panel_sacristy,"Panel_lock")
	-- g_gray(self.Panel_lock)
	self.Panel_cost = g_seekWidgetByName(self.Panel_sacristy,"Panel_cost")

	self.ListView_lv = g_seekWidgetByName(self.Panel_sacristy,"ListView_lv")
	self.Text_des_1 = g_seekWidgetByName(self.Panel_sacristy,"Text_des_1")
	self.Text_sa_lv = g_seekWidgetByName(self.Panel_sacristy,"Text_sa_lv")
	self.Text_lvup = g_seekWidgetByName(self.Panel_sacristy,"Text_lvup")
	self.LoadingBar_lv = g_seekWidgetByName(self.Panel_sacristy,"LoadingBar_lv")

	self.ListView_advance_lv = g_seekWidgetByName(self.Panel_sacristy,"ListView_advance_lv")
	self.Text_des_2 = g_seekWidgetByName(self.Panel_sacristy,"Text_des_2")
	self.Text_sa_lv_1 = g_seekWidgetByName(self.Panel_sacristy,"Text_sa_lv_1")
	self.Text_advanceup = g_seekWidgetByName(self.Panel_sacristy,"Text_advanceup")
	self.advanceType = {}
	for i=1,5 do
		local Image_advance_bg = g_seekWidgetByName(self.Panel_sacristy,"Image_advance_bg_"..i)
		table.insert(self.advanceType , Image_advance_bg )
	end
	self.Button_reset = g_seekWidgetByName(self.Panel_sacristy,"Button_reset",handler(self,self.reset))
	self.Button_upgrade = g_seekWidgetByName(self.Panel_sacristy,"Button_upgrade",handler(self,self.upgrade))

	self.Text_des_3 = g_seekWidgetByName(self.Panel_sacristy,"Text_des_3")
	self.Text_open_des = g_seekWidgetByName(self.Panel_sacristy,"Text_open_des")
	self.Panel_item = g_seekWidgetByName(self.Panel_sacristy,"Panel_item")
	self.Button_onlock = g_seekWidgetByName(self.Panel_sacristy,"Button_onlock",handler(self,self.onlock))
	self.Panel_shards = g_seekWidgetByName(self.Panel_sacristy,"Panel_shards")
	self.Image_addbg = g_seekWidgetByName(self.Panel_shards,"Panel_addbg")
	self.Panel_heroitem_sac = g_seekWidgetByName(self.Panel_shards,"Panel_heroitem",handler(self,self.openHeroSelect))
	
	self.Button_add = g_seekWidgetByName(self.Panel_shards,"Button_add",handler(self,self.openHeroSelect))
	self.Panel_star = g_seekWidgetByName(self.Panel_shards,"Panel_star")
	self.Panel_star_high = g_seekWidgetByName(self.Panel_shards,"Panel_star_high")
	g_setStar(self.Panel_star,self.Panel_star_high,5)
	self.Image_race_type_sac = g_seekWidgetByName(self.Panel_shards,"Image_race_type")
	self.Text_cost = g_seekWidgetByName(self.Panel_sacristy,"Text_cost")
	self.costItem = {g_seekWidgetByName(self.Panel_sacristy,"Panel_diamond"),g_seekWidgetByName(self.Panel_sacristy,"Panel_gold")}
	self.IconData = g_tabSrc("TAB_HallowsRule")
	self.sacristyLevel = {}
	self.sacristyAdv = {}
	for i,v in ipairs(g_tabSrc("TAB_HallowsLevel")) do
		self.sacristyLevel[v.Race] = self.sacristyLevel[v.Race] or {}
		table.insert( self.sacristyLevel[v.Race],v )
	end
	for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
		self.sacristyAdv[v.Race] = self.sacristyAdv[v.Race] or {}
		table.insert( self.sacristyAdv,self.sacristyAdv[v.Race] )
	end

end

--圣纹成就按钮事件
function UIMyHeroBag:achieveBtn()
	if self.achUpdateTrue then 
         return
	end 
	self.achUpdateTrue = true
	self.achieveBtnTrue = true
	self.Panel_achieve:show()
	self.Button_achieve:setBright(false)
	self.Button_up:setBright(true)
	self.Button_advance:setBright(true)
    self.Text_achieve:setColor(cc.c3b(113,49,11 ))
	self.Text_up:setColor(cc.c3b(242,226,176 ))
	self.Text_advanced:setColor(cc.c3b(242,226,176 ))
    self.Panel_lock:hide()
    self.Button_details:hide()
    self.ListView_property:hide()
    self.Panel_cost:hide()
    self.Text_chaos_noup:hide()
    self.Panel_property_show:hide()
    self.Button_look:hide()
	self.leveldata = {}
	for i,v in ipairs(g_tabSrc("TAB_HallowsMisson")) do
        if v.Type == self.selectRaceTypeSacristy then 
           table.insert(self.leveldata, v)
        end
	end
    if self.jjy then
       for i,v in ipairs(self.nodes.ListView_award.cells) do
			if v and v ~= "nil" then
				v.allDatas = self.leveldata
				v.data = self.leveldata[i]
				self:updateList(v)
			end
	   end
    else
    	self.nodes.ListView_award:stopAllActions()
	    self.nodes.ListView_award:removeAllChildren()
        g_createListViewItemWidth(self,self.nodes.ListView_award,nil,self.leveldata,self.nodes.Panel_award_1,handler(self,self.updateList),#self.leveldata,nil,nil,nil,1)
        self.jjy = true
        local Panel_base = self.nodes.Panel_base:clone()
		self.LoadingBar_banner = g_seekWidgetByName(Panel_base,"LoadingBar_banner")
		self.Image_banner = g_seekWidgetByName(Panel_base,"Image_banner")
		Panel_base:setPosition(0,0)
		self.LoadingBar_banner:setContentSize(self.nodes.ListView_award.parentLayer:getContentSize().width-70 - (self.nodes.Panel_award_1:getContentSize().width / 2),self.LoadingBar_banner:getContentSize().height )
		self.Image_banner:setContentSize(self.nodes.ListView_award.parentLayer:getContentSize().width-70 - (self.nodes.Panel_award_1:getContentSize().width / 2),self.Image_banner:getContentSize().height)
		self.LoadingBar_banner:setPosition(self.nodes.ListView_award:getItems()[1]:getPositionX()+70,self.LoadingBar_banner:getPositionY()+20)
		self.Image_banner:setPosition(self.nodes.ListView_award:getItems()[1]:getPositionX()+70,self.Image_banner:getPositionY()+25)
	    self.LoadingBar_banner:setAnchorPoint(0,1.5)
	    self.Image_banner:setAnchorPoint(0,1.5)
		Panel_base:setLocalZOrder(-1)
	    self.nodes.ListView_award.parentLayer:addChild(Panel_base)
    end 
    if SacristyCache.haveAchieveData[self.selectRaceTypeSacristy] then
       self.nodes.ListView_award:jumpToPercentHorizontal((#SacristyCache.haveAchieveData[self.selectRaceTypeSacristy]-1) * (self.nodes.Image_gift:getContentSize().width / #self.leveldata) ) --指向当前到列表的哪个位置    领奖进度到哪显示到哪
    end
   
    self:updatePregress()
end

function UIMyHeroBag:updatePregress()
    local nowLv = 0
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			nowLv = v.lv --当前圣纹的等级
		end
	end
	local tableLv = 0
	local countNum = 0 --当前所处第几个位置
	table.sort(self.leveldata, function(a,b)
		return a.Lv < b.Lv--重新排序
	end)
	for i,v in ipairs(self.leveldata) do 
       if v.Lv > tableLv then 
          tableLv = v.Lv --当前表上最多配置的等级
       end 
       if nowLv >= v.Lv then 
          countNum = i
       end 
	end 
    self.LoadingBar_banner:setPercent((nowLv-10)/(tableLv-10) * 100)
	if nowLv == tableLv then 
       self.LoadingBar_banner:setPercent(100)
    end 

end

function UIMyHeroBag:updateList(item)
	local data = item.data
	local Panel_item = g_seekWidgetByName(item,"Panel_item",handler(self,self.achievementRewards))
	Panel_item.lv = data.Lv
	Panel_item.getAward = false
	Panel_item.item = item
	local Image_black = g_seekWidgetByName(item,"Image_black"):hide()
	local Text_need = g_seekWidgetByName(item,"Text_need")
	local Panel_effect = g_seekWidgetByName(item,"Panel_effect")
	local Text_num = g_seekWidgetByName(item,"Text_num")
	local Image_lockbg = g_seekWidgetByName(item,"Image_lockbg")
	local lvData = {}
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			lvData = v
		end
	end
	Panel_item:removeAllChildren()
	Panel_effect:removeAllChildren()
	
	local itemData = {}
	itemData.star = g_tab("TAB_Item",item.data.u_Item[1],"Star")
	local nitem1 = G_ItemAll:icon({configid = item.data.u_Item[1],netData = itemData})
	Panel_item:addChild(nitem1)
    if #data.u_Item > 0 then
		Text_num:setString(g_getBigNumString(data.u_Item[2]))
		Text_need:setString(string.format( g_getStrById(4604), data.Lv))
		if lvData.lv >= data.Lv then
			Image_lockbg:hide()
			Image_black:hide()
			Panel_item.getAward = true
            local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
		    effect:addTo(Panel_effect)
		    effect:setPosition(Panel_effect:getContentSize().width/2,Panel_effect:getContentSize().height/2)
		    effect:setAnimation(0,"animation",true)
		else
			Image_black:hide()
			Image_lockbg:show()
			g_showItemTips(Panel_item,{configid = data.u_Item[1]})
		end
		if SacristyCache.haveAchieveData[self.selectRaceTypeSacristy] then 
			for i,v in ipairs(SacristyCache.haveAchieveData[self.selectRaceTypeSacristy]) do
	            if data.Lv == v then 
	               Image_black:show()
	               Panel_effect:removeAllChildren()
	               g_showItemTips(Panel_item,{configid = data.u_Item[1]})
	               Panel_item.getAward = false
	            end
	        end
		end 
	else
		item:hide()
	end
end

--点击领奖
function UIMyHeroBag:achievementRewards(item)
	self.updateListItem = item.item
	if item.getAward ~= true then 
		print("不满足领取")
        return
	end 
    self.achievelistLv = item.lv
	local camp_type = self.selectRaceTypeSacristy
	local level = item.lv
    local reader = hallow_pb.MSG_HALLOW_MISSION_AWARD_REQ()
	reader.camp_type = camp_type
	reader.level = level
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_MISSION_AWARD_REQ,reader)
end

function UIMyHeroBag:changeSacristyBg(index)
	-- g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_"..index..".png")
end

function UIMyHeroBag:openHeroSelect( ... )
	g_openDlgWithName("UIMyHeroSacristySelect",nil,{race = self.selectRaceTypeSacristy,data = self.lockHero})
end

function UIMyHeroBag:choseLockHero(data)
	dump(data)
	self.lockHero = data
	self:drawLockHero()
end

function UIMyHeroBag:drawLockHero()
	self.Panel_heroitem_sac:removeAllChildren()
	self:remReddot(self.Button_onlock)
	if self.lockHero then
		self.Image_addbg:hide()
		local nitem = G_ItemAll:icon({configid = self.lockHero.configid,netData = self.lockHero})
		self.Panel_heroitem_sac:addChild(nitem)
		self:remReddot(self.Panel_shards)
		self:addReddot(self.__cname, self.Button_onlock, -12, -14, SacristyCache.lockReddot,1,self.selectRaceTypeSacristy)
		self:showReddot()
	else
		self.Image_addbg:show()
		g_gray(self.nodes.Image_icon)
	end
	if self.selectRaceTypeSacristy == 7 then
		self:addReddot(self.__cname, self.Button_onlock, -12, -14, SacristyCache.lockReddot,1,self.selectRaceTypeSacristy)
		self:showReddot()
	end
	self.Image_race_type_sac:loadTexture(self.raceImgs[self.selectRaceTypeSacristy],1)
end

function UIMyHeroBag:changeSacristy(sender)
	--左右按钮
	self.lockHero = nil
	self.Panel_achieve:hide()
	if sender.index == 2 then
		self.selectRaceTypeSacristy = self.selectRaceTypeSacristy + 1
		-- self.selectRaceTypeSacristy = math.min(self.selectRaceTypeSacristy,5)
		if self.selectRaceTypeSacristy == 6 then
			if not g_racetype_seven_open() then
				self.selectRaceTypeSacristy = 1
			else
				self.selectRaceTypeSacristy = 7
			end
		end
		if not g_racetype_seven_open() then
			if self.selectRaceTypeSacristy >6 then
				self.selectRaceTypeSacristy = 1
			end
		else
			if self.selectRaceTypeSacristy >7 then
				self.selectRaceTypeSacristy = 1
			end
		end
	else
		self.selectRaceTypeSacristy = self.selectRaceTypeSacristy - 1
		if self.selectRaceTypeSacristy == 6 then
			self.selectRaceTypeSacristy = 5
		end
		if self.selectRaceTypeSacristy <1 then
			if not g_racetype_seven_open() then
				self.selectRaceTypeSacristy = 5
			else
				self.selectRaceTypeSacristy = 7
			end
		end
	end
    if self.selectRaceTypeSacristy == 7 then 
       self.Button_achieve:hide()
    else 
       self.Button_achieve:show()
    end 
	self:updateRaceBtns()
	self.selectSacristyindex = self.selectSacristyindex or 1
	self:drawSacristy(self.selectSacristyindex)
	self.lockHero = nil
	self:drawLockHero()

end

function UIMyHeroBag:addSacristyAtt()
	local data 
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			data = v
			break
		end
	end
	dump(data)
	local att = {}
	for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
		if v.Race == self.selectRaceTypeSacristy then
			if  v.Adv < data.advlv then
				for k,p in ipairs(v.u_Attribute) do
					table.insert( att, p)
				end
			end
			if data.advlv == v.Adv and   v.Star <=data.starlv then 
				for k,p in ipairs(v.u_Attribute) do
					table.insert( att, p)
				end
			end
		end
		
	end
	for i,v in ipairs(g_tabSrc("TAB_HallowsLevel")) do
		if v.Lv == data.lv and v.Race == self.selectRaceTypeSacristy  then 
			dump(v.u_ExpAtt[1])
			if #v.u_ExpAtt[1] ~= 0 then
				for k,p in ipairs(v.u_ExpAtt) do
					local d = {}
					d[1] = p[1]
					d[2] = p[2]*data.exp/v.MaxExp
					table.insert( att, d)
				end
			end
			if #v.u_Attribute[1] ~= 0 then
				for k,p in ipairs(v.u_Attribute) do
					table.insert( att, p)
				end
			end
			
		end
	end
	att = self:merge(att)
	dump(att)

	return att

end
function UIMyHeroBag:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

function UIMyHeroBag:drawSacristy(index)
	dump(self.selectRaceTypeSacristy)
	if GAME_NAME == "xiyou" then
		self.Image_type_bg:hide()
	end
	self:remReddot(self.Panel_heroitem_sac)
	self:addReddot(self.__cname, self.Panel_shards, -12, -14, SacristyCache.lockReddot,1,self.selectRaceTypeSacristy )
	self:addReddot(self.__cname, self.Button_up, -12, -14, SacristyCache.checkCanLvUp,1,self.selectRaceTypeSacristy)
	self:addReddot(self.__cname, self.Button_achieve, -12, -14, SacristyCache.achieveReddot,1,self.selectRaceTypeSacristy)
	self:addReddot(self.__cname, self.Button_levelUp, -12, -14, SacristyCache.checkCanLvUp,1,self.selectRaceTypeSacristy)
	self:addReddot(self.__cname, self.Button_advance , -12, -14, SacristyCache.checkCanAdvUp,1,self.selectRaceTypeSacristy)
	self:addReddot(self.__cname, self.Button_upgrade , -12, -14, SacristyCache.checkCanAdvUp,1,self.selectRaceTypeSacristy)
	if   g_tab("TAB_GlobleValue",10356,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10356,"Value") and #SacristyCache.info >= 5  then
		self:remReddot(self.Button_strong)
		local lv = 0
		for i,v in ipairs(SacristyCache.info) do
			if v.configid == self.selectRaceTypeSacristy then
				lv = v.strenglv
			end	
		end
		self.nodes.Text_strong:setString(g_getStrById(4030).."+"..lv)
		if self.selectRaceTypeSacristy ~= 7 then
			self:addReddot(self.__cname, self.Button_strong, -35, -40,SacristyCache.getOneStrongRedDot,1,self.selectRaceTypeSacristy)
		end	
	end	
	self:showSacStrong()
	-- g_loadTextureByCode(self.nodes.Image_back1,"")
	-- g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_10.png",self)
	self:showReddot()
	local data = self.IconData[self.selectRaceTypeSacristy]
	-- self.Image_sacristy
	dump(data)
	self:changeSacristyBg(self.selectRaceTypeSacristy)
	local datas = {}
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			datas = v
		end
	end
	self.Text_des_3:setString(data.s_DesShow)
	if next(datas) then
		self.Text_name:setString(data.s_Name.." LV"..datas.lv)
		if GAME_NAME == "xiyou" then
			self.Text_name:setString(data.s_Name)
			self.Text_sacristy_lv:setString("LV"..datas.lv)
		end
	else
		self.Text_name:setString(data.s_Name)
		if GAME_NAME == "xiyou" then
			self.Text_sacristy_lv:setString("")
		end
	end


	self.Text_mark:setString(string.format( g_getStrById(2059), g_getStrById(self.textTips[self.selectRaceTypeSacristy]) ))

	self.Text_open_des:setString(data.s_Des)
	self.Image_locked:show(string.format( g_getStrById(2059), g_getStrById(self.textTips[self.selectRaceTypeSacristy]) ))
	self.sacristyIsLock = false
	if GAME_NAME == "xiyou" then
		g_loadTextureByCode(self.Image_sacristy,"res/icon/Sacristy/sacristy_lock_"..data.Icon..".png",self)
	else
		g_loadTextureByCode(self.Image_sacristy,"res/icon/Sacristy/sacristy_"..data.Icon..".png",self)
		
	end
	self.nodes.Panel_sacristy_effect:removeAllChildren()
	for i,v in ipairs(HeroCache.heroInfo) do
		local heroData = g_tab("TAB_Hero",v.configid)
		if heroData.HeroRace == data.u_NeedHero[1] and v.star >= data.u_NeedHero[2] then
			self.sacristyIsLock = true
			break
		end
	end
	-- if self.sacristyIsLock then
		local effId = {155,156,157,158,159,156,206}
		local effect  = GameEffect.createEffect(self,4,effId[self.selectRaceTypeSacristy],nil,nil,false,false)
		effect:addTo(self.nodes.Panel_sacristy_effect)
		effect:setPosition(self.nodes.Panel_sacristy_effect:getContentSize().width/2,self.nodes.Panel_sacristy_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
	-- end
	
	local sacristyData = {}
	self.Panel_lock:show()
	self.Panel_lvup:hide()
	self.Panel_advance:hide()
	self.Button_up:hide()
	self.Button_advance:hide()
	self.Panel_cost:hide()
	self.ListView_property:hide()
	self.Button_look:hide()
	-- self.Text_des_3: 
	local isopen
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			isopen = true
			break
		end
	end

	self.nodes.Image_locked:hide()
	self.nodes.Panel_locked_effect:removeAllChildren()
	if isopen then
		self.Panel_lock:hide()
		self.Image_locked:hide()
		self.Button_up:show()
		self.Button_advance:show()
		self.Panel_cost:show()


		if not self.Button_up:isBright() then
	        self.Panel_achieve:hide()
			self:sacristyUp()
		elseif not self.Button_advance:isBright() then
	        self.Panel_achieve:hide()
			self:sacristyAdvance()
		elseif not self.Button_achieve:isBright() and self.selectRaceTypeSacristy ~= 7 then
	        self.achUpdateTrue = false
			self:achieveBtn()
		else 
            self:sacristyUp()
		end
		self:attList(1)

		if GAME_NAME == "xiyou" then
			g_loadTextureByCode(self.Image_sacristy,"res/icon/Sacristy/sacristy_"..data.Icon..".png",self)
		end
	else
		self.nodes.Image_locked:show()
	    self.Panel_achieve:hide()	
		local effectid = 166
		if self.selectRaceTypeSacristy == 7 then
			effectid = 166
		end
		local effect  = GameEffect.createEffect(self,4,effectid,nil,nil,false,false)
		effect:addTo(self.nodes.Panel_locked_effect)
		effect:setPosition(self.nodes.Panel_locked_effect:getContentSize().width/2,0)
		effect:setAnimation(0,"animation",true)
		if self.selectRaceTypeSacristy == 7 then
			g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_shards'):hide()
			-- g_seekWidgetByName(self.nodes.Panel_sacristy, 'Button_onlock'):hide()
			self.nodes.Text_chaos_lock:show()
			self.nodes.Text_chaos_noup:hide()
		else
			g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_shards'):show()
			-- g_seekWidgetByName(self.nodes.Panel_sacristy, 'Button_onlock'):show()
			self.nodes.Text_chaos_lock:hide()
			self.nodes.Text_chaos_noup:hide()
		end
	end
	
	-- 
	
	-- local sacristyLevel = self.sacristyLevel[sacristyData.configid][sacristyData.lv]
	


end

function UIMyHeroBag:showSacStrong(  )
	if not  g_tab("TAB_GlobleValue",10356,"Value") or g_player.lv < g_tab("TAB_GlobleValue",10356,"Value") or #SacristyCache.info < 6  then
		self.nodes.Image_badge:hide()
		self.nodes.Panel_badge_effect:removeAllChildren()
		return
	end
	local lv = 0
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			lv = v.strenglv
		end	
	end
	local bg = {
		1001,1002,1003,1004,1005
	}
	self.Button_strong:show()
	local data = self.IconData[self.selectRaceTypeSacristy]
	-- if self.selectRaceTypeSacristy == 7 then
	-- 	-- self.Button_strong:hide()
	-- 	self.Button_strong:loadTextureNormal(g_getdecode("res/icon/Sacristy/sacristy_"..data.Icon..".png"),0)
	-- 	self.Button_strong:loadTexturePressed(g_getdecode("res/icon/Sacristy/sacristy_"..data.Icon..".png"),0)
	-- else
		self.Button_strong:loadTextureNormal('ui_myherobag_100'..data.Icon ..'.png',1)
		self.Button_strong:loadTexturePressed('ui_myherobag_100'..data.Icon ..'.png',1)
	-- end	
	self.nodes.Image_badge:show()
	self.nodes.Text_strong:setString(g_getStrById(4030).."+"..lv)
	
	g_loadTextureByCode(self.nodes.Image_badge,"res/icon/Sacristy/sacristy_bg_"..data.Icon..".png",self)
	
	-- self.Button_strong:loadTextureBright('ui_my_herobag_'..(bg[data.s_Icon] or 1)..'.png',1)
	self.nodes.Panel_badge_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,245,nil,nil,false,true) 
    effect:setPosition(cc.p(self.nodes.Panel_badge_effect:getContentSize().width / 2, self.nodes.Panel_badge_effect:getContentSize().height / 2))
    local index = self.selectRaceTypeSacristy
    if index == 7 then
    	index = 6
    end	
    effect:setAnimation(0,"animation_"..index,true)
    effect:addTo(self.nodes.Panel_badge_effect)
	local isLock = false
	for i,v in ipairs(g_tabSrc("TAB_HallowStrengthen")) do
		if v.Race == self.selectRaceTypeSacristy then
			local lv = lv
			if v.Lv <= lv then
				if next(v.u_Attribute[1]) then
					isLock = true
					break
				end
			end	
			
		end	
	end
	if isLock then
		g_loadTextureByCode(self.nodes.Image_badge,"res/icon/Sacristy/sacristy_bg_"..data.Icon.."_1.png",self)
	end	
end

function UIMyHeroBag:sacristyLook()
	-- body
	g_openDlgWithName("UIMyHeroSacristyTips",DlgManager._border,{race = self.selectRaceTypeSacristy})
end

function UIMyHeroBag:sacristyStrong( ... )
	g_openDlgWithName("UIMyHeroSacristyStrong",nil,{race = self.selectRaceTypeSacristy})
end

function UIMyHeroBag:attList(index)
	self.ListView_property:removeAllChildren()
	if not self.Button_achieve:isBright() and self.selectRaceTypeSacristy ~= 7 then 
	    self.ListView_property:hide()
	else
	    self.ListView_property:show()
	end
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			local num = 3
			local layout = nil
			local boder = 0
			local itemWidth = self.Panel_property:getContentSize().width
			local itemHeight = self.Panel_property:getContentSize().height
			local listViewWidth = self.ListView_property:getContentSize().width
			
			local att = {}
			-- if index == 1 then
			-- 	for k,p in ipairs(g_tabSrc("TAB_HallowsLevel")) do
			-- 		if p.Lv == v.lv  and v.configid == p.Race then
			-- 			att = p.u_Attribute
			-- 			break
			-- 		end
			-- 	end
			-- else
				att = self:addSacristyAtt()
				dump(att)
			-- end
			for i,v in ipairs(att) do
				local item = self.Panel_property_show:clone()
				local Text_valushow = g_seekWidgetByName(item,"Text_valushow")
				local Text_valushow_num = g_seekWidgetByName(item,"Text_valushow_num")
				if self.selectRaceTypeSacristy == 7 then
					-- g_seekWidgetByName(item,"Image_nextatt_show"):hide()
				end
				if boder == 0 then
					boder = (listViewWidth - num*itemWidth) / (num )
				end

				if i % num  == 1 then
					layout = ccui.Layout:create()
					layout:setContentSize(listViewWidth,itemHeight)
				end

				local index = i%num
				if i % num == 0 then
					index = num
				end

				local addX = (itemWidth - item:getContentSize().width)/2 - 1
				local addY = (itemHeight - item:getContentSize().height)/2 + 1
				item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
				
				local Image_attribute = g_seekWidgetByName(item,"Image_attribute_show")
				g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
				local Text_war_num = g_seekWidgetByName(item,"Text_valu")
				if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
					Text_valushow:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
					Text_valushow_num:setString("+"..v[2]/100 .."%")
				else
					-- Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]) 
					Text_valushow:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
					Text_valushow_num:setString("+"..v[2])   
				end
				Text_valushow_num:setPositionX(Text_valushow:getPositionX() + Text_valushow:getContentSize().width + 10)
				layout:addChild(item)
				if not layout:getParent() then
					self.ListView_property:pushBackCustomItem(layout)
				end
			end
			break
		end
	end
end

function UIMyHeroBag:sacristyUp()
	self.achUpdateTrue = false
	self.nodes.Image_locked:hide()
	self.nodes.Panel_locked_effect:removeAllChildren()
	self.Button_up:setBright(false)
	self.Button_achieve:setBright(true)
	self.Button_advance:setBright(true)
	self.Button_up:show()
	self.Button_advance:show()
	self.Button_look:hide()
	self.Text_up:setColor(cc.c3b(113,49,11  ))
	self.Text_advanced:setColor(cc.c3b(242,226,176 ))
	self.Text_achieve:setColor(cc.c3b(242,226,176 ))
	self.Panel_lvup:show()
	self.Panel_advance:hide()
	self.Panel_property_show:show()
	self.Panel_lock:hide()
	self.Image_locked:hide()
	self.Panel_cost:show()
	self.Panel_achieve:hide()
	local data = {}
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			data = v
		end
	end
	self.currLvData = self.sacristyLevel[self.selectRaceTypeSacristy][data.lv]
	if #self.currLvData.u_Cost[1] == 0 then
		self.Button_levelUp:hide()
		self.Text_cost:hide()
		self.nodes.Text_lv_full:show()
		for i,v in ipairs(self.costItem) do
			v:hide()
		end
	else
		self.Button_levelUp:show()
		self.Text_cost:show()
		self.nodes.Text_lv_full:hide()
		for i,v in ipairs(self.costItem) do
			v:show()
			local data = self.currLvData.u_Cost[i]
			local Image_diamond = g_seekWidgetByName(v,"Image_diamond")
			local Button_increase = g_seekWidgetByName(v,"Button_increase",handler(self,self.more)):hide()
			Button_increase.configid = data[1]
			g_showItemTips(Image_diamond,{configid = data[1]})
			local Text_deposit = g_seekWidgetByName(v,"Text_deposit")
			g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..data[1]..".png",self)
			Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(data[1])).."/".. g_getBigNumString(data[2]))
			if ItemCache.getItemCount(data[1]) < data[2] then
				Text_deposit:setColor(cc.c3b(255,0,0))
			else
				Text_deposit:setColor(cc.c3b(255,255,255))	
			end
		end
	end

	self.Text_lvup:setString("LV."..data.lv)
	if self.selectRaceTypeSacristy == 7 then
		self.LoadingBar_lv:setPercent(0)
	else
		self.LoadingBar_lv:setPercent(data.exp/self.currLvData.MaxExp*100)
	end
	local x = data.exp/self.currLvData.MaxExp
	local att = {}
	if #self.currLvData.u_ExpAtt[1] ~= 0 then
		for i,v in ipairs(self.currLvData.u_ExpAtt) do
			local data = {}
			data.id = v[1]
			data.value = v[2]*x --d[2] = p[2]*data.exp/v.MaxExp
			table.insert( att,data )
		end
	end
	
	local attValue = table.clone(self.currLvData.u_Attribute)
	for i,v in ipairs(attValue) do
		if #att ~= 0 then
			for k,p in ipairs(att) do
				if v[1] == p.id then
					v[2] = v[2] + p.value
				end
			end
		end
		
	end
	local num = 2
    local layout = nil
    local boder = 0
    local itemWidth = self.Panel_property:getContentSize().width
    local itemHeight = self.Panel_property:getContentSize().height
	local listViewWidth = self.ListView_lv:getContentSize().width
	self.ListView_lv:removeAllChildren()
	for i,v in ipairs(attValue) do
		local item = self.Panel_property:clone()
		g_seekWidgetByName(item,"Image_nextatt_show"):hide() 
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Image_attribute = g_seekWidgetByName(item,"Image_attribute")
        g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        local Text_war_num = g_seekWidgetByName(item,"Text_valu")
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
            Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]/100 .."%")
        else
            Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2])    
        end
        layout:addChild(item)
        if not layout:getParent() then
            self.ListView_lv:pushBackCustomItem(layout)
        end
	end

	if self.selectRaceTypeSacristy == 7 then
		g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_cost'):hide()
		g_seekWidgetByName(self.nodes.Panel_lvup, 'Button_up'):hide()
		self.nodes.Text_chaos_noup:show()
		self.nodes.Text_chaos_noup:setString(g_getStrById(3479))
	else
		g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_cost'):show()
		-- g_seekWidgetByName(self.nodes.Panel_lvup, 'Button_up'):show()
		self.nodes.Text_chaos_noup:hide()
	end

	self:attList(1)
end


function UIMyHeroBag:sacristyAdvance( )
	self.achUpdateTrue = false
	self.Button_up:setBright(true)
	self.Button_advance:setBright(false)
	self.Button_achieve:setBright(true)
	self.Button_look:show()
	self.Text_advanced:setColor(cc.c3b(113,49,11 ))
	self.Text_up:setColor(cc.c3b(242,226,176 ))
	self.Text_achieve:setColor(cc.c3b(242,226,176 ))
	self.Panel_property_show:show()
	self.Panel_lvup:hide()
	self.Panel_advance:show()
	self.Panel_lock:hide()
	self.Panel_achieve:hide()
	local data = {}
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			data = v
		end
	end
	if self.selectRaceTypeSacristy == 7 then
		self.Button_reset:hide()
		self.nodes.Text_chaos_noup:setString(g_getStrById(3480))
	else
		self.Button_reset:show()
	end
	self.sacristyAdvData = data
	self.currAdvData = {}
	self.nextAdvData = {}
	local att = {}
	local nextAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
		if v.Race == self.selectRaceTypeSacristy and v.Adv == data.advlv and v.Star == data.starlv  then
			self.currAdvData = v
		end
		if v.Race == self.selectRaceTypeSacristy then
			if data.advlv == v.Adv and   v.Star <=data.starlv then 
				for k,p in ipairs(v.u_Attribute) do
					table.insert( att, p)
				end
			end
			if data.advlv > v.Adv  then 
				for k,p in ipairs(v.u_Attribute) do
					table.insert( att, p)
				end
			end
		end

		if v.Race == self.selectRaceTypeSacristy and v.Adv == data.advlv+1 and v.Star == data.starlv  then
			self.nextAdvData = v
		end
		if v.Race == self.selectRaceTypeSacristy then
			if data.advlv == v.Adv and   v.Star <= data.starlv + 1  then 
				for k,p in ipairs(v.u_Attribute) do
					table.insert( nextAtt, p)
				end
			end
			if data.starlv == 4 then
				if data.advlv == 0 then
					if data.advlv + 1  >= v.Adv and v.Star == 0 then 
						for k,p in ipairs(v.u_Attribute) do
							table.insert( nextAtt, p)
						end
					end
				else
					if data.advlv  >= v.Adv and v.Star == 0 then 
						for k,p in ipairs(v.u_Attribute) do
							table.insert( nextAtt, p)
						end
					end
				end
				
			else
				if data.advlv > v.Adv  then 
					for k,p in ipairs(v.u_Attribute) do
						table.insert( nextAtt, p)
					end
				end
			end
			
		end

	end
	if not next(self.currAdvData) or #self.currAdvData.u_Cost == 0 then
		self.Text_cost:hide()
		self.Button_upgrade:hide()
		self.nodes.Text_advance_full:show()
		for i,v in ipairs(self.costItem) do
			v:hide()
		end
	else
		self.Text_cost:show()
		self.Button_upgrade:show()
		self.nodes.Text_advance_full:hide()
		for i,v in ipairs(self.costItem) do
			v:show()
			local data = self.currAdvData.u_Cost[i]
			-- dump(data)
			local Image_diamond = g_seekWidgetByName(v,"Image_diamond")
			local Button_increase = g_seekWidgetByName(v,"Button_increase",handler(self,self.more))
			Button_increase.configid = data[1]
			g_showItemTips(Image_diamond,{configid = data[1]})
			local Text_deposit = g_seekWidgetByName(v,"Text_deposit")
			g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..data[1]..".png",self)
			Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(data[1])).."/"..data[2])
			if ItemCache.getItemCount(data[1]) < data[2] then
				Text_deposit:setColor(cc.c3b(255,0,0))
			else
				Text_deposit:setColor(cc.c3b(255,255,255))	
			end
		end
	end
	self.Text_advanceup:setString("LV."..data.advlv)
	for i,v in ipairs(self.advanceType) do
		local Image_advance_light = g_seekWidgetByName(v,"Image_advance_light"):hide()
		if data.starlv >=i then
			Image_advance_light:show()
		end
	end

	local num = 3
    local layout = nil
    local boder = 0
    local itemWidth = self.Panel_property:getContentSize().width
    local itemHeight = self.Panel_property:getContentSize().height
	local listViewWidth = self.ListView_lv:getContentSize().width
	-- if self.isAdv then
		self.ListView_advance_lv:removeAllChildren()
	-- end
	nextAtt = self:merge(nextAtt)
	if #att == 0 then
		att = {{nextAtt[1][1],0}}
	end

	att = self:merge(att)
	
	table.sort( att,function(a,b)
		return a[1]>b[1]
	end )
	table.sort( nextAtt,function(a,b)
		return a[1]>b[1]
	end )
	dump(att)
	dump(nextAtt)
	if #nextAtt > #att then
		table.insert( att, {nextAtt[#att +1][1],0} )
	end
	for i,v in ipairs(att) do
		local item = self.Panel_property:clone()
		local attItem = g_seekWidgetByName(item,"Image_nextatt_show"):hide()
		local Text_nextatt_show = g_seekWidgetByName(attItem,"Text_nextatt_show")
		if nextAtt[i][2] - v[2] >0 then
			attItem:show()
		end
		if self.selectRaceTypeSacristy == 7 then
			attItem:hide()
		end
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Image_attribute = g_seekWidgetByName(item,"Image_attribute")
        g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
		local Text_war_num = g_seekWidgetByName(item,"Text_valu")
		
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
			Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]/100 .."%")
			Text_nextatt_show:setString("+"..(nextAtt[i][2] - v[2])/100 .. "%")
        else
			Text_war_num:setString(g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2])   
			Text_nextatt_show:setString("+"..(nextAtt[i][2] - v[2])) 
        end
        layout:addChild(item)
        if not layout:getParent() then
            self.ListView_advance_lv:pushBackCustomItem(layout)
        end
	end
	self:attList(2)

	if self.selectRaceTypeSacristy == 7 then
		g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_cost'):hide()
		g_seekWidgetByName(self.nodes.Panel_advance, 'Button_upgrade'):hide()
		self.nodes.Text_chaos_noup:show()
	else
		g_seekWidgetByName(self.nodes.Panel_sacristy, 'Panel_cost'):show()
		-- g_seekWidgetByName(self.nodes.Panel_advance, 'Button_upgrade'):show()
		self.nodes.Text_chaos_noup:hide()
	end 
end

function UIMyHeroBag:more(sender)
	g_showItemNotEnough(sender.configid)
end

function UIMyHeroBag:openTips()
    g_openDlgWithName("UIRule",nil,{35})
end
function UIMyHeroBag:sacristyLevelUp(  )
	if #self.currLvData.u_Cost[1] == 0 then
		g_showTipsById(1454)
		return 
	end
	for i,v in ipairs(self.currLvData.u_Cost) do
		if ItemCache.getItemCount(v[1]) <v[2] then
			g_showItemNotEnough(v[1])
			return 
		end
	end
	local reader = hallow_pb.MSG_HALLOW_LEVEL_REQ()
	reader.configid = self.selectRaceTypeSacristy
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_LEVEL_REQ,reader)
	self.havesync = true
end
function UIMyHeroBag:upgrade()
	if not next(self.currAdvData) or #self.currAdvData.u_Cost[1] == 0 then
		g_showTipsById(1454)
		return 
	end
	if self.sacristyAdvData.lv < self.currAdvData.NeedHallLv then
		print("1111")
		g_openTips(g_getStrById(1425)..self.currAdvData.NeedHallLv)
		return 
	end
	if g_player.lv < self.currAdvData.NeedLv then
		print("2222")
		g_openTips(g_getStrById(1425)..self.currAdvData.NeedLv)
		return 
	end
	
	for i,v in ipairs(self.currAdvData.u_Cost) do
		if ItemCache.getItemCount(v[1]) <v[2] then
			g_showItemNotEnough(v[1])
			return 
		end
	end
	local reader = hallow_pb.MSG_HALLOW_ADV_REQ()
	reader.configid = self.selectRaceTypeSacristy
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_ADV_REQ,reader)
	self.havesync = true
end

function UIMyHeroBag:onlock()
	if self.selectRaceTypeSacristy == 7 then
		local opennum = 0
		for j=1,5 do
			for i,v in ipairs(SacristyCache.info) do
				if v.configid == j then
					opennum = opennum + 1
					break
				end
			end
		end
		if opennum == 5 then
			local reader = hallow_pb.MSG_HALLOW_OPEN_REQ()
			reader.configid = self.selectRaceTypeSacristy
			NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_OPEN_REQ,reader)
		else
			g_showTipsById(3481)
		end
		return 
	end
	if not self.lockHero then
		g_showListTips(1697)
		return 
	end
	dump(self.lockHero.id)
	local reader = hallow_pb.MSG_HALLOW_OPEN_REQ()
	reader.configid = self.selectRaceTypeSacristy
	reader.heroid :append(self.lockHero.id)
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_OPEN_REQ,reader)
end

function UIMyHeroBag:reset()
	-- body
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			if v.advlv < 1 and v.starlv == 0 then
				g_showTipsById(1550)
				return 
			end
			g_openDlgWithName("UIMyHeroSacristyReset",DlgManager._border,{race = self.selectRaceTypeSacristy})
			break
		end
	end
	
end
--圣器 end
function UIMyHeroBag:showFormation( ... )
	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = 0,line_type = 1,uifrom = 'UIMyHeroBag'})
end

function UIMyHeroBag:showLibary( ... )
	g_showTipsById(161)
end

function UIMyHeroBag:showFashtion( ... )
	g_showTipsById(161)
end

function UIMyHeroBag:addHeroNum()
	print("g_player.hero_bag_cost",g_player.hero_bag_cost)
	local str = string.format(g_getStrById(322),8002, g_player.hero_bag_cost,g_tab("TAB_GlobleValue",20,"Value"))
	g_openDlgWithName("UISureAgain"):setData(str,handler(self,self.sureAddItemNum),nil,1)

end

function UIMyHeroBag:sureAddItemNum()
	if g_player.diamond < g_player.hero_bag_cost then
		print("钻石不够")
		-- g_showTipsById(128)
		g_showItemNotEnough(GameConst.IT_DIAMOND)
		return
	end

	-- TAB_GlobleValue[18] = {30, '英雄包裹购买上限'}
	-- TAB_GlobleValue[19] = {350, '英雄包裹初始格子数'}
	-- TAB_GlobleValue[20] = {5, '英雄包裹每次购买给予格子数'}
	if g_player.maxHeros >= g_tab("TAB_GlobleValue",18,"Value")*g_tab("TAB_GlobleValue",20,"Value") + g_tab("TAB_GlobleValue",19,"Value") + g_getVipCount(20001) then
		g_showTipsById(1619)
		return 
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BUY_GRID_REQ)
end


function UIMyHeroBag:updatePageBtns( ... )
	for i,v in ipairs(self.btns) do
		if v.pageIndex == self.selectPage then
			v:setBright(false)
			if GAME_NAME == "xiyou" then
			else
				v.Text:setColor(cc.c3b(255,232,115))
			end
		else
			v:setBright(true)
			if GAME_NAME == "xiyou" then
			else
				v.Text:setColor(cc.c3b(255,255,255))
			end
		end
	end
end




function UIMyHeroBag:selectPageFunc(sender)
	self.achUpdateTrue = false
	if self.isFirstIn then
	else
		if self.selectPage == sender.pageIndex then
			return
		end
	end
	print(self.selectPage,"sender.pageIndex+++++++++++++++++++++")
	g_handlerSyncHeroinfo()
	if GAME_NAME == "xiyou" then
		self.Text_title_des:setString(self.title_des[sender.pageIndex])
	-- else
	-- 	return	
	end
	self.isFirstIn = false
	self.selectPage = sender.pageIndex 
	if self.selectPage == 1 then
		self.nodes.Button_refer:show()
	else
		self.nodes.Button_refer:hide()
	end
	print(self.selectPage)
	if self.selectPage == 1 then
		self.nodes.Button_explain:show()
	else
		self.nodes.Button_explain:hide()
	end
	if self.selectPage == 5 then
		g_loadTextureByCode(self.Image_type_bg,"res/common_bg/common_bg_68.png",self)
		g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_10.png",self)
	-- elseif self.selectPage ==	
	else
		if GAME_NAME == "xiyou" then
			g_loadTextureByCode(self.Image_type_bg,"res/common_bg/common_bg_68.png",self)
			g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_1.png",self)
		else
			g_loadTextureByCode(self.Image_type_bg,"res/common_bg/common_bg_68.png",self)
			g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_1.png",self)
		end
	end
	if GAME_NAME == "xiyou" then
		self.Image_type_bg:show()
	end
	if self.haveNoAllRes then
		return
	end
	self:drawChangeLineBtn()
	self:clearupReddot()
	self:updatePage()
	self:updatePageBtns()
	self:updateRaceBtns()
	

	self.lockHero = nil
	self:drawLockHero()
end

function UIMyHeroBag:selectRaceTypeFunc(sender)
	--五阵营
	self.achUpdateTrue = false
	if self.selectPage == 1 then
		if sender.raceType == self.selectRaceTypeHero then
			return
		end
		-- g_showTipsById(self.textTips[sender.raceType])
		self.selectRaceTypeHero = sender.raceType 		
	elseif self.selectPage == 2 then
		if sender.raceType == self.selectRaceTypeBook then
			return
		end
		self.selectRaceTypeBook = sender.raceType
	elseif self.selectPage == 5 then
		if sender.raceType == self.selectRaceTypeSacristy then
			return
		end
		self.selectRaceTypeSacristy = sender.raceType	
		self.lockHero = nil
		self:drawLockHero()
	end
	if self.selectRaceTypeSacristy == 7 then 
       self.Button_achieve:hide() 
    else
       self.Button_achieve:show() 
	end
	self:updateRaceBtns()
	self:drawSacristy(1)
end

function UIMyHeroBag:updatePage()
	for i,v in ipairs(self.ListView_pages) do
		if i == self.selectPage then
			v:show()
		else
			v:hide()
		end
	end
	self.Button_form:show()
	self.Panel_sacristy:hide()
	self.Button_fashion:show()
	self.nodes.Image_type_bg:show()
	if g_is_ios_check then
	else
		self.nodes.Panel_dueldisk_unlock:hide()
		self.nodes.Panel_dueldisk:hide()
	end
	if self.selectPage == 1 then
		for i,v in ipairs(self.Button_types) do
			v:show()
		end
		self.Panel_hero_num:show()
		self.Button_favor:show()
		self.nodes.Panel_help:hide()
	elseif self.selectPage == 2 then
		for i,v in ipairs(self.Button_types) do
			v:show()
		end
		self.Button_favor:hide()
		self.nodes.Panel_help:hide()
		-- self.Button_types[6]:hide()
	elseif self.selectPage == 5 then
		for i,v in ipairs(self.Button_types) do
			v:show()
		end
		self.Button_form:hide()
		self.Panel_hero_num:hide()
		self.Button_fashion:hide()
		self.Panel_sacristy:show()
		self.Button_types[6]:hide()
		self.nodes.Panel_help:hide()
		for i,v in ipairs(self.Button_types) do
			if i ~= 6 then
				self:remReddot(v)
				self:addReddot(self.__cname, v, -11, -13, SacristyCache.heroReddot, 1, i)
			end
		end
		self.Button_favor:hide()
		self:drawSacristy(1)
	elseif self.selectPage == 3 then
		for i,v in ipairs(self.Button_types) do
			v:hide()
		end
		self.Button_form:hide()
		self.Panel_hero_num:hide()
		self.Button_fashion:hide()
		self.Panel_sacristy:hide()
		self.Button_types[6]:hide()
		self.nodes.Image_type_bg:hide()
		self:showDueDisk()
		self.Button_favor:hide()
		self.nodes.Panel_help:hide()
	elseif self.selectPage == 4 then
		for i,v in ipairs(self.Button_types) do
			v:hide()
		end
		if g_manager:find("UIGuildTask") then
			g_checkLearnTaskEnd(true)
		end	
		self.Button_form:hide()
		self.Panel_hero_num:hide()
		self.Button_fashion:hide()
		self.Panel_sacristy:hide()
		self.Button_types[6]:hide()
		self.nodes.Image_type_bg:hide()
		-- self.Panel_dueldisk_unlock:hide()
		-- self.Panel_dueldisk:hide()
		self.nodes.Panel_help:show()
		self.Button_favor:hide()

		self:drawHelpMecha()	
	else
		for i,v in ipairs(self.Button_types) do
			v:hide()
		end
		return
	end
	if not g_racetype_seven_open() then
		self.Button_types[7]:hide()
	end
end

function UIMyHeroBag:updateRaceBtns( ... )
	local selectRaceType = 0
	if self.selectPage == 1 then
		selectRaceType = self.selectRaceTypeHero
	elseif self.selectPage == 2 then
		selectRaceType = self.selectRaceTypeBook
	elseif self.selectPage	== 5 then
		selectRaceType = self.selectRaceTypeSacristy
	end
	for i,v in ipairs(self.Button_types) do
		if v.raceType == selectRaceType then
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	self:drawListView()
end

function UIMyHeroBag:showDueDisk()
	local dueopen = true
	for i,v in ipairs(MissionCache.duedisk) do
		if v.status == 0 then
			dueopen = false
			break
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)
	if #MissionCache.duedisk > 0 and dueopen then
		self:duediskOpen()
	else
		self:duediskUnlock()
	end
	if DueldiskCache.privilegeopen then
		DueldiskCache.privilegeopen = nil
		g_openDlgWithName('UIDuelCardIdentifyOpen', nil, {des = g_getStrById(3350), index = 2})
	end
	self:remReddot(self.nodes.Button_identify)
	self:remReddot(self.nodes.Button_dueldisk)
	self:addReddot(self.__cname, self.nodes.Button_identify, -12, -14,DueldiskCache.reddotTabIde, 1)
	self:addReddot(self.__cname, self.nodes.Button_dueldisk, -12, -14, DueldiskCache.reddotTabCard, 1)
	self:showReddot()
end

function UIMyHeroBag:duediskUnlock()
	self.nodes.Panel_dueldisk_unlock:show()
	self.nodes.Panel_dueldisk:hide()
	g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_3.png",self)
	local tolprogress = 0
	for i,v in ipairs(g_tabSrc('TAB_DueldiskOpen')) do
		local Panel_plan = g_seekWidgetByName(self.nodes.Panel_dueldisk_unlock, 'Panel_plan_'..i)
		local Text_task = g_seekWidgetByName(Panel_plan, 'Text_task')
		local ListView_reward_item = g_seekWidgetByName(Panel_plan, 'ListView_reward_item')
		ListView_reward_item:removeAllChildren()
		local Button_get = g_seekWidgetByName(Panel_plan, 'Button_get')
		local Button_go = g_seekWidgetByName(Panel_plan, 'Button_go')
		local Image_got = g_seekWidgetByName(Panel_plan, 'Image_got')
		Button_go.index = i
		self:remReddot(Button_get)
		for j,k in ipairs(MissionCache.duedisk) do
			if k.configid == v.id then
				if k.status == 1 then
					tolprogress = tolprogress + 1
				end
				Text_task:setString(v.s_Des..string.format(g_getStrById(1108), k.progress, v.Progress))
				g_setLabelScale(Text_task)
				if k.status == 1 then
					Image_got:show()
					Button_get:hide()
					Button_go:hide()
				elseif (k.progress >= v.Progress and v.Type ~= 13 and v.Type ~= 27) or (v.Type == 13 and g_player.lv >= v.u_Param[1]) or (v.Type == 27 and g_player.fightpower >= v.u_Param[1])  then
					Image_got:hide()
					Button_get:show()
					Button_go:hide()
					self:addReddot(self, Button_get, -4, -4, nil, 1, nil, nil, 'noinsert')
					self:addTouchEventListenerWithType(Button_get, handler(self, self.openDueGet))
				else
					Image_got:hide()
					Button_get:hide()
					Button_go:show()
					self:addTouchEventListenerWithType(Button_go, handler(self, self.openDueTask))
				end
				Button_get.data = k
				Button_go.data = v
			end
		end
		for j,k in ipairs(g_getRewardByDropId(v.Dropid)) do
			local Panel_duel_item = self.nodes.Panel_duel_item:clone()
			Panel_duel_item:addChild(G_ItemAll:icon(k))
			g_showItemTips(Panel_duel_item, k)
			ListView_reward_item:pushBackCustomItem(Panel_duel_item)
		end
	end
	local LoadingBar_plan = g_seekWidgetByName(self.nodes.Panel_dueldisk_unlock, 'LoadingBar_plan')
	LoadingBar_plan:setPercent(tolprogress/#g_tabSrc('TAB_DueldiskOpen') * 100)
	g_seekWidgetByName(self.nodes.Panel_dueldisk_unlock, 'Text_plan_num'):setString(tolprogress..'/'..#g_tabSrc('TAB_DueldiskOpen'))
end

function UIMyHeroBag:openDueTask(sender)
	if sender.index == 4 then
		self.localplay = true
		local reader = tower_pb.MSG_TOWER_PURGATORY_CHALLENGE_REQ()
		reader.layer = g_tab('TAB_DueldiskOpen', 4, 'u_Param')[2]
		g_dueltask_fight = true
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_REQ,reader)	
	else
		g_openUIBySouceType(sender.data.Jump)
	end
end

function UIMyHeroBag:openDueGet(sender)
	local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
	reader.configid = sender.data.configid
	reader.datatype = 9
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIMyHeroBag:duediskOpen()
	self.nodes.Panel_dueldisk_unlock:hide()
	self.nodes.Panel_dueldisk:show()
	if not self.duetabs then
		self.duetabs = {}
		self.duepanels = {}
		table.insert(self.duetabs, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Button_identify'))
		table.insert(self.duetabs, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Button_dueldisk'))
		table.insert(self.duetabs, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Button_handbook'))
		table.insert(self.duepanels, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_identify'))
		table.insert(self.duepanels, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_disk'))
		table.insert(self.duepanels, g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_handbook'))
		for i,v in ipairs(self.duetabs) do
			v.tabindex = i
			self.duepanels[i].panelindex = i
			self:addTouchEventListenerWithType(v, handler(self, self.duetabsHandler))
		end
		self:addTouchEventListenerWithType(self.nodes.Button_deul_recharge, function()
			g_openDlgWithName('UIDuelRecharge')
		end)
	end
	self.duelcostitem = {}
	self:duetabsHandler(self.duetabs[self._args.selectTab or 1])
end

function UIMyHeroBag:duetabsHandler(sender)
	for i,v in ipairs(self.duepanels) do
		if v.panelindex == sender.tabindex then
			v:show()
		else
			v:hide()
		end
	end
	for i,v in ipairs(self.duetabs) do
		if i == sender.tabindex then
            v:setBright(false)
            v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            v:getChildren()[1]:setColor(cc.c3b(242,226,176 ))
		end
	end
	if not self.duel_Button_question then
		self.duel_Button_question = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Button_question')
		self:addTouchEventListenerWithType(self.duel_Button_question, function()
			g_openDlgWithName("UIRule",nil,{self.duel_Button_question.ruleid})
		end)
	end
	if sender.tabindex == 1 then
		self:showDueidentify()
		self.duel_Button_question:show()
		self.duel_Button_question.ruleid = 88
		g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_2.png",self)
	elseif sender.tabindex == 2 then
		self:showDueUpper()
		self.duel_Button_question:show()
		self.duel_Button_question.ruleid = 89
		g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_3.png",self)
	elseif sender.tabindex == 3 then
		self:showDueHandbook()
		self.duel_Button_question:hide()
		g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_3.png",self)
	end
end

function UIMyHeroBag:showDueidentify()
	local gettime = function(itemtype)
		for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
			if v.Item == itemtype then
				return v.Time
			end
		end
	end
	if not self.nodes.Panel_dueldisk.isinit then
		self.nodes.Panel_dueldisk.isinit = true
		for i=1,4 do
			self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_identify_seat_'..i), handler(self, self.duelSeatHandler))
		end
	end
	self.nodes.Panel_light_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,197,nil,nil,false,true) 
    effect:setPosition(cc.p(self.nodes.Panel_light_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"animation",true)
    effect:addTo(self.nodes.Panel_light_effect)
	self.dueltime = {}
	for i,v in ipairs(DueldiskCache.cardlist) do
		local Panel_identify_seat = g_seekWidgetByName(self.nodes.Panel_dueldisk, 'Panel_identify_seat_'..i)
		Panel_identify_seat.index = i
		Panel_identify_seat.data = v
		Panel_identify_seat.id = v.id
		local Panel_plus = g_seekWidgetByName(Panel_identify_seat, 'Panel_plus')
		local Panel_hatch_effect = g_seekWidgetByName(Panel_identify_seat, 'Panel_hatch_effect')
		local Text_seat_name = g_seekWidgetByName(Panel_identify_seat, 'Text_seat_name')
		local Image_plus_card = g_seekWidgetByName(Panel_identify_seat, 'Image_plus_card'):hide()
		local Text_can_plus = g_seekWidgetByName(Panel_identify_seat, 'Text_can_plus')
		local Text_last_num = g_seekWidgetByName(Panel_identify_seat, 'Text_last_num')
		local Image_lock = g_seekWidgetByName(Panel_identify_seat, 'Image_lock'):hide()
		local Image_unlock = g_seekWidgetByName(Panel_identify_seat, 'Image_unlock'):hide()
		local Text_can_unlock = g_seekWidgetByName(Panel_identify_seat, 'Text_can_unlock')
		local Text_recharge_unlock = g_seekWidgetByName(Panel_identify_seat, 'Text_recharge_unlock')
		Text_seat_name:setString(g_tab('TAB_DuelcardEntrustRule', i, 's_Name'))
		Panel_identify_seat.quick = nil
		Panel_identify_seat.put = nil
		Panel_hatch_effect:removeAllChildren()
		Text_last_num:setString('')
		Text_can_plus:setString('')
		Text_can_unlock:setString('')
		self:remReddot(Panel_plus)
		if v.startime > 0 then
			Panel_identify_seat.quick = true
			Text_last_num:setString(g_getLeaveTimeH(v.startime + gettime(v.itemid) - g_server_time + g_init_zone_time))
			local effect = GameEffect.createEffect(self,4,196,nil,nil,false,true) 
		    effect:setPosition(cc.p(Panel_hatch_effect:getContentSize().width / 2, 0))
		    effect:setAnimation(0,"animation_"..g_tab('TAB_Item', v.itemid, 'Quality'),true)
		    effect:addTo(Panel_hatch_effect)
			table.insert(self.dueltime, {label = Text_last_num, index = i, timesec = v.startime + gettime(v.itemid)})
		end
		if i == 1 then
			if v.startime == 0 then
				Text_can_plus:setString(g_getStrById(3345))
				Image_plus_card:show()
				Panel_identify_seat.put = true
			end
			Text_can_unlock:setString('')
		elseif i == 2 then
			if v.startime == 0 then
				if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DuelcardEntrustRule', 2, 'NeedGrade') then
					if DueldiskCache.cardstatus[i] == 1 then
						Image_plus_card:show()
						Text_can_unlock:setString('')
						Panel_identify_seat.put = true
						Text_can_plus:setString(g_getStrById(3345))
					else
						Text_can_plus:setString('')
						Image_unlock:show()
						self:addReddot(self.__cname, Panel_plus, -30, -35, nil, 1, nil, nil, 'noinsert')
						Text_can_unlock:setString(g_getStrById(3356))
						Text_can_unlock:setColor(g_convertColor('00D300'))
						Text_can_plus:setString('')
					end
				else
					Text_can_plus:setString('')
					Text_can_unlock:setColor(g_convertColor('FF0000'))
					Text_can_unlock:setString(string.format(g_getStrById(3355), g_tab('TAB_DuelcardEntrustRule', 2, 'NeedGrade')))
					Image_lock:show()
				end
			end
		else
			if v.startime == 0 then
				if RechargeCache.dueldisk then
					Image_plus_card:show()
					Text_can_unlock:setString('')
					if Text_recharge_unlock then
						Text_recharge_unlock:setString('')
					end
					Text_can_plus:setString(g_getStrById(3345))
					Panel_identify_seat.put = true
				else
					Image_lock:show()
					Text_can_plus:setString('')
					Text_can_unlock:setString('')
					if Text_recharge_unlock then
						Text_recharge_unlock:setString(g_getStrById(3351))
					end
				end
			else
				if Text_recharge_unlock then
					Text_recharge_unlock:setString('')
				end
			end
		end
	end
end

function UIMyHeroBag:update()
	if self.dueltime and #self.dueltime > 0 then
		for i,v in ipairs(self.dueltime) do
			v.label:setString(g_getTimeLoadString(v.timesec, 1, true))
			if g_server_time   >= v.timesec + g_init_zone_time then
				local reader = card_pb.MSG_CARD_IDENTIFY_CARD_REQ()
				reader.index = v.index
				NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_CARD_REQ, reader)
				table.remove(self.dueltime, i)
			end
		end
	end
end

function UIMyHeroBag:duelSeatHandler(sender)
	if sender.quick then
		return g_openDlgWithName('UIDuelCardIdentifyTime', nil, {quick = true, data = sender.data, index = sender.index})
	end
	if sender.put then
		return g_openDlgWithName('UIDuelCardIdentify', nil, {index = sender.index})
	end
	if sender.index == 2 then
		g_openDlgWithName('UIDuelCardIdentifyTime', nil, {open = true, index = sender.index})
	else
		g_openDlgWithName('UIDuelRecharge')
	end
end

function UIMyHeroBag:showDueUpper()
	if DueldiskCache._power ~= DueldiskCache.dueldisk.power then
		g_openDlgWithName("UIFightUp",DlgManager._border,{DueldiskCache._power,DueldiskCache.dueldisk.power,'dueldisk'})
		DueldiskCache._power = DueldiskCache.dueldisk.power
	end
	self.nodes.Panel_max_effect:removeAllChildren()
 	local effect  = GameEffect.createEffect(self,4,195,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_max_effect)
    effect:setPosition(self.nodes.Panel_max_effect:getContentSize().width/2,self.nodes.Panel_max_effect:getContentSize().height/2 )
    effect:setAnimation(0,"animation_1",true)
	self.nodes.Panel_dueldisk_effect:removeAllChildren()
 	local effect  = GameEffect.createEffect(self,4,195,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_dueldisk_effect)
    effect:setPosition(self.nodes.Panel_dueldisk_effect:getContentSize().width/2,self.nodes.Panel_dueldisk_effect:getContentSize().height/2 )
    effect:setAnimation(0,"animation_3",true)
	self.nodes.Text_zhanli:setString(DueldiskCache.dueldisk.power)
	self.nodes.Text_disk:setString(g_getStrById(3365))
	self.nodes.Text_duel_level_num:setString(DueldiskCache.dueldisk.lv..'/'..g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'MaxLevel'))
	self.nodes.Text_duel_class_num:setString(string.format(g_getStrById(1699), DueldiskCache.dueldisk.breaklv) )
	if not self.nodes.Panel_dueldisk.inits then
		for i=1,4 do
			local Panel_slot = g_seekWidgetByName(self.nodes.Panel_disk, 'Panel_slot_'..i)
			local Panel_card = g_seekWidgetByName(Panel_slot, 'Panel_card')
			Panel_card.index = i
			self:addTouchEventListenerWithType(Panel_card, handler(self, self.durlslotTouch))
		end
		self:addTouchEventListenerWithType(self.nodes.Button_deul_revive, handler(self, self.duellvup))
		self:addTouchEventListenerWithType(self.nodes.Button_change_class, handler(self, self.duelgrade))
		self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_disk, 'Button_refresh_1'), handler(self, self.changeSkillSort))
		self.nodes.Panel_dueldisk.inits = true
	end
	self.nodes.Image_bubble_bg:hide()
	self.nodes.Text_inherit_num:setString((g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'AttRatio') / 100)..'%')
	if DueldiskCache.dueldisk.lv < g_tab('TAB_DueldiskGrade', #g_tabSrc('TAB_DueldiskGrade'), 'MaxLevel') then
		local u_Cost = {}
		if DueldiskCache.dueldisk.lv < g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'MaxLevel') then
			self.nodes.Text_deul_revive:setString(g_getStrById(132))
			u_Cost = g_tab('TAB_DueldiskLevel', DueldiskCache.dueldisk.lv, 'u_Cost')
		else
			if g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv + 1, 'AttRatio') ~= g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'AttRatio') then
				self.nodes.Image_bubble_bg:show()
				self.nodes.Text_bubble_inherit_num:setString('+'..((g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv + 1, 'AttRatio') - g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'AttRatio')) / 100)..'%')
			end
			self.nodes.Text_deul_revive:setString(g_getStrById(133))
			u_Cost = g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'u_Cost')
		end
		self.duellessitem = nil
		self.duelcostitem = self.duelcostitem or {}
		self.duel_u_Cost = u_Cost
		dump(u_Cost)
		for i,v in ipairs(u_Cost) do
			local Image_disk_cost = g_seekWidgetByName(self.nodes.Panel_disk, 'Image_disk_cost_'..i)
			local Image_item = g_seekWidgetByName(Image_disk_cost, 'Image_item')
			g_createClickIcon(Image_item, v[1], self)
			local Text_num = g_seekWidgetByName(Image_disk_cost, 'Text_num')
			Text_num:setColor(cc.c3b(0,255,5))
			Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1]))..'/'..g_getBigNumString(v[2]))
			if ItemCache.getItemCount(v[1]) < v[2] then
				self.duellessitem = v[1]
				Text_num:setColor(g_convertColor('#FF221D'))
			end
		end
		g_seekWidgetByName(self.nodes.Panel_disk, 'Text_max'):hide()
		g_seekWidgetByName(self.nodes.Panel_disk, 'Panel_revive'):show()
	else
		g_seekWidgetByName(self.nodes.Panel_disk, 'Text_max'):show()
		g_seekWidgetByName(self.nodes.Panel_disk, 'Panel_revive'):hide()
	end
	self:addReddot(self.__cname, self.nodes.Button_deul_revive, -10, -8, DueldiskCache.reddotIdeUp, 1)
	self.nodes.ListView_deul_att:stopAllActions()
	self.nodes.ListView_deul_att:removeAllChildren()
	local u_Attitude = table.clone(g_tab('TAB_DueldiskLevel', DueldiskCache.dueldisk.lv, 'u_Attitude'))
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_deul_att, -- 列表
	    num = 2, --每行多少列
	    datas = u_Attitude, --所有数据
	    item = self.nodes.Panel_basic_att, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateattbasicnum), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #u_Attitude, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #u_Attitude -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self:refDuelSkillCard()
end

function UIMyHeroBag:getbasicnum(atty)
	local num = 0
	for i,v in ipairs(DueldiskCache.dueldisk.attribute) do
		if v.id == atty then
			num = num + v.value
		end
	end
	return num
end

function UIMyHeroBag:updateattbasicnum(Panel_basic_att)
	local v = Panel_basic_att.data
	v[1] = v[1] + 16
	local Image_att_type = g_seekWidgetByName(Panel_basic_att, 'Image_att_type')
	g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
	local Text_basic_name = g_seekWidgetByName(Panel_basic_att, 'Text_basic_name')
	Text_basic_name:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
	local Text_basic_num = g_seekWidgetByName(Panel_basic_att, 'Text_basic_num')
	if g_tab("TAB_Attribute",v[1],"Percent")  == 1 then
	 	Text_basic_num:setString(self:getbasicnum(v[1]))
	else
	 	Text_basic_num:setString((self:getbasicnum(v[1]) / 100) .."%")
	end
end

function UIMyHeroBag:duelgrade()
	g_openDlgWithName('UIDuelDiskAtt')
end

function UIMyHeroBag:changeSkillSort()
	g_openDlgWithName('UIDuelCardSkill')
end

function UIMyHeroBag:duellvup()
	print('升级 升阶 self.duellessitem', self.duellessitem)
	for i,v in ipairs(self.duel_u_Cost) do
		if not self.duelcostitem[v[1]] then
			self.duelcostitem[v[1]] = ItemCache.getItemCount(v[1])
		end
		if self.duelcostitem[v[1]] < v[2] then
			self.duellessitem = v[1]
		end
	end
	if self.duellessitem then
		g_showItemNotEnough(self.duellessitem)
	else
		for i,v in ipairs(self.duel_u_Cost) do
			self.duelcostitem[v[1]] = self.duelcostitem[v[1]] - v[2]
		end
		if DueldiskCache.dueldisk.lv < g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'MaxLevel') then
			NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_UP_LV_REQ)
		else
			NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_BREAK_LV_REQ)
		end
	end
end

function UIMyHeroBag:durlslotTouch(sender)
	if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', sender.index, 'ClearGrade') then
		if DueldiskCache.dueldisk.hole[sender.index] > 0 then
			g_openDlgWithName('UIDuelCardEvolution', nil, {index = sender.index , card = {configid = DueldiskCache.dueldisk.hole[sender.index]}})
		else
			g_openDlgWithName('UIDuelCardChoose', nil, {index = sender.index})
		end
	else
		g_openTips(string.format(g_getStrById(3364), g_tab('TAB_DueldiskHole', sender.index, 'ClearGrade')))
	end
end

function UIMyHeroBag:refDuelSkillCard()
	for i=1,4 do
		local Panel_slot = g_seekWidgetByName(self.nodes.Panel_disk, 'Panel_slot_'..i)
		local Panel_card = g_seekWidgetByName(Panel_slot, 'Panel_card')
		local Image_card_bg = g_seekWidgetByName(Panel_slot, 'Image_card_bg')
		local Panel_active_effect = g_seekWidgetByName(Panel_slot, 'Panel_active_effect')
		Panel_active_effect:removeAllChildren()
		Image_card_bg:removeAllChildren()
		local Image_activate = g_seekWidgetByName(Panel_slot, 'Image_activate')
		local Image_lock = g_seekWidgetByName(Panel_slot, 'Image_lock')
		local Text_5 = g_seekWidgetByName(Image_lock, 'Text_5')
		local Button_puls = g_seekWidgetByName(Panel_slot, 'Button_puls')
		local Image_skill_name_bg = g_seekWidgetByName(self.nodes.Panel_disk, 'Image_skill_name_bg_'..i)
		local Text_skill_name = g_seekWidgetByName(Image_skill_name_bg, 'Text_skill_name')
		local Image_duel_skill = g_seekWidgetByName(self.nodes.Panel_disk, 'Image_duel_skill_'..i)
		local Image_lock_skill = g_seekWidgetByName(Image_duel_skill, 'Image_duel_black')
		local Panel_deul_skill = g_seekWidgetByName(Image_duel_skill, 'Panel_skill')
		local Image_class = g_seekWidgetByName(Image_duel_skill, 'Image_class'):hide()
		local Text_class_num = g_seekWidgetByName(Image_duel_skill, 'Text_class_num')
		local Image_skill = g_seekWidgetByName(Image_duel_skill, 'Image_skill'):hide()
		Panel_deul_skill:removeAllChildren()
		Panel_deul_skill:setTouchEnabled(false)
		Image_activate:hide()
		local Text_no_name = g_seekWidgetByName(Image_duel_skill, 'Text_no_name'):hide()
		if DueldiskCache.dueldisk.breaklv >= g_tab('TAB_DueldiskHole', i, 'ClearGrade') then
			-- Image_activate:show()
	        local effect  = GameEffect.createEffect(self,4,195,nil,nil,false,false)
	        effect:addTo(Panel_active_effect)
	        effect:setPosition(Panel_active_effect:getContentSize().width/2,0 )
            effect:setAnimation(0,"animation_2",true)
			Image_lock:hide()
			Image_lock_skill:hide()
			self:addReddot(self.__cname, Panel_slot, -12, -12, DueldiskCache.reddotEachcardUp, 1, i)
			if DueldiskCache.dueldisk.hole[i] > 0 then
				Button_puls:hide()
				local cardinfo = g_tab('TAB_DuelCard', DueldiskCache.dueldisk.hole[i])
				Image_card_bg:addChild(G_ItemAll:icon({configid = cardinfo.Item}))
				for i,v in ipairs(cardinfo.u_Skill) do
					if v[1] == 1 then
						local localskill = g_tab("TAB_Skill", v[2])
						Text_skill_name:setString(localskill.s_Name)
						local skill = Skill:create({skillId = localskill.GroupID,lv = localskill.Level,isHide = true,isLock = 0})
						Panel_deul_skill:addChild(skill)
						Image_class:show()
						Text_class_num:setString(localskill.Level)
					end
				end
				Image_skill_name_bg:show()
			else
				Text_no_name:show()
				Text_skill_name:setString(g_getStrById(517))
				Image_skill_name_bg:show()
				Button_puls:show()
			end
			Text_5:setString('')
		else
			Image_activate:hide()
			Image_lock:show()
			Image_lock_skill:show()
			Button_puls:hide()
			Text_5:setString(string.format(g_getStrById(3366), g_tab('TAB_DueldiskHole', i, 'ClearGrade')))
			Text_skill_name:setString(string.format(g_getStrById(3366), g_tab('TAB_DueldiskHole', i, 'ClearGrade')))
			self:addTouchEventListenerWithType(Panel_deul_skill, function()
				g_openTips(string.format(g_getStrById(3364), g_tab('TAB_DueldiskHole', i, 'ClearGrade')))
			end)
		end
	end
	self:showReddot()
end

function UIMyHeroBag:showDueHandbook()
	local maxstar = 0
	local maxevo = 0
	for i,v in ipairs(g_tabSrc('TAB_DuelCard')) do
		if v.Star > maxstar then
			maxstar = v.Star
		end
		if v.EvoLevel > maxevo then
			maxevo = v.EvoLevel
		end
	end

	local datalist = {}
	for i,v in ipairs(g_tabSrc('TAB_DuelCard')) do
		if not datalist[v.Quality] then
			datalist[v.Quality] = {qua = v.Quality, heros = {},Seq = v.Sequence}
		end
		if g_player.lv >= g_tab("TAB_GlobleValue", 10293, 'Value') and DueldiskCache.dueldisk.lv >= 120 and v.Star == maxstar and v.EvoLevel == maxevo then
			table.insert(datalist[v.Quality].heros, v)
		elseif v.Star == maxstar and v.EvoLevel == 0 then
			table.insert(datalist[v.Quality].heros, v)
		end
	end
	local carslist = {}
	for k,v in pairs(datalist) do
		if #v.heros >0 then
			table.insert(carslist, v)
		end
	end
	table.sort(carslist, function(a, b)
		if a.qua ~= b.qua then
			return a.qua > b.qua
		else
			return a.Seq < b.Seq
		end
	end)
	self.duelheight = 0
	local panelSizes = {}
	for i,v in ipairs(carslist) do
		local allItems = math.ceil(#v.heros/3)
		local innserSizeH = self.nodes.Panel_title_bg:getContentSize().height + allItems * self.nodes.Panel_deul_card:getContentSize().height + (allItems-1)*self.nodes.ListView_deul_card:getItemsMargin()
		table.insert(panelSizes, self.duelheight)
		self.duelheight = self.duelheight + innserSizeH
	end
	local Panel_alltype_box = self.nodes.Panel_alltype_box:clone()
	for i,v in ipairs(carslist) do
		local Panel_list_deul = self.nodes.Panel_list_deul:clone()
		Panel_list_deul.data = v
		self:updateDuelBookType(Panel_list_deul)
		Panel_list_deul:setPosition(cc.p(0, self.duelheight - panelSizes[i]))
		Panel_alltype_box:addChild(Panel_list_deul)
	end
	Panel_alltype_box:setContentSize(self.nodes.Panel_list_deul:getContentSize().width, self.duelheight)
	self.nodes.ListView_handbook:removeAllChildren()
	self.nodes.ListView_handbook:pushBackCustomItem(Panel_alltype_box)
	self.nodes.ListView_handbook:jumpToTop()
end

function UIMyHeroBag:updateDuelBookType(panel)
	local Panel_race = g_seekWidgetByName(panel, 'Panel_title_bg')
	local Text_deul_card_level = g_seekWidgetByName(panel, 'Text_deul_card_level')
	local Image_title_bg = g_seekWidgetByName(panel, 'Image_title_bg')
	local ListView_race = g_seekWidgetByName(panel, 'ListView_deul_card')
	local args = {
	    parentUI = self, -- 父节点
	    listView = ListView_race, -- 列表
	    num = 3, --每行多少列
	    datas = panel.data.heros, --所有数据
	    item = self.nodes.Panel_deul_card, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateDuelBook), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #panel.data.heros, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #panel.data.heros -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	Text_deul_card_level:setString(g_getStrById(3406 + panel.data.qua))
	Image_title_bg:loadTexture('ui_myherobag_'..(12 + panel.data.qua)..'.png', 1)

	ListView_race:setContentSize(ListView_race:getContentSize().width, ListView_race:getChildren()[1]:getContentSize().height)
	panel:setContentSize(panel:getContentSize().width,  ListView_race:getContentSize().height + Panel_race:getContentSize().height)
	Panel_race:setPositionY(ListView_race:getContentSize().height)
end

function UIMyHeroBag:updateDuelBook(item)
	local localcard = g_tab('TAB_DuelCard', item.data.id)
	local Text_card_name = g_seekWidgetByName(item, 'Text_card_name')
	Text_card_name:setString(g_tab('TAB_Item', localcard.Item, 's_Name'))
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"obt") then
		g_setLabelScale(Text_card_name)
	end
	if localcard.NameType == 1 then
		Text_card_name:setFontSize(16)
	end
	local Image_card = g_seekWidgetByName(item, 'Image_card')
	g_loadTextureByCode(Image_card, 'res/icon/UIDuelCard/duelcard_role_'..g_tab('TAB_Item', localcard.Item, 'Icon')..'.png', self)
	local Text_skill = g_seekWidgetByName(item, 'Text_skill')
	Text_skill:setString(string.format(g_getStrById(3391), localcard.s_Features))
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"obt") then
		g_setLabelScale(Text_skill)
	end
	local Image_rate = g_seekWidgetByName(item, 'Image_rate')
	g_loadTextureByCode(Image_rate,"res/icon/UIDuelCard/duelcard_rank_"..localcard.Quality..".png",self)
	local Panel_star = g_seekWidgetByName(item, 'Panel_star')
	for i,v in ipairs(Panel_star:getChildren()) do
		if i <= localcard.Star then
			v:show()
		else
			v:hide()
		end
	end
	local Panel_duel_card_effect = g_seekWidgetByName(item, 'Panel_duel_card_effect')
	if localcard.Quality >= 5 then
	 	local effect  = GameEffect.createEffect(self,4,193,nil,nil,false,false)
        effect:addTo(Panel_duel_card_effect)
        effect:setPosition(Panel_duel_card_effect:getContentSize().width/2,Panel_duel_card_effect:getContentSize().height/2 )
        effect:setAnimation(0,"animation_2",true) 
	end
	local Image_bg = g_seekWidgetByName(item, 'Image_bg')
	g_loadTextureByCode(Image_bg, 'res/icon/UIDuelCard/duelcard_'..localcard.Quality..'.png', self)
	self:addTouchEventListenerWithType(item, function()
		g_openDlgWithName('UIDuelCard', DlgManager._tips, {data = {configid = item.data.id}})
	end)
end

function UIMyHeroBag:updateHero(item)
	local _root = item
	local data = item.data
	local allDatas = item.allDatas
	-- dump(data)
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	local nitem = g_seekWidgetByName(item,"Panel_hero")
	local Panel_effect_quality_box = g_seekWidgetByName(item,"Panel_effect_quality_box")
	local Panel_effect_quality = g_seekWidgetByName(item,"Panel_effect_quality")
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Text_lv  = g_seekWidgetByName(item,"Text_lv")
	local Image_rank = g_seekWidgetByName(item,"Image_rank"):hide()
    local Text_rank  = g_seekWidgetByName(item,"Text_rank")
	local Image_icon  = g_seekWidgetByName(item,"Image_icon")
	local Panel_star  = g_seekWidgetByName(item,"Panel_star")
	local Panel_star_high  = g_seekWidgetByName(item,"Panel_star_high")
	local Image_race_type  = g_seekWidgetByName(item,"Image_race_type")
	local Image_bg  = g_seekWidgetByName(item,"Image_bg")
	local Text_star_lv = g_seekWidgetByName(item,"Text_star_lv")
	local name = g_seekWidgetByName(item,"Text_hero_name")
	local localData = g_tab("TAB_Hero",data.configid)
	local baseInfo = LocalData.getHeroBaseInfo(data.configid,data.star)
	-- print("11111111111111",data.configid,data.star)
	local Quality = baseInfo.Quality or 1
    Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
	if GAME_NAME == "xiyou" then
		name:setString(localData.s_Name)
		g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..".png",self)
	    if data.skinid and data.skinid > 0 then
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..g_tab('TAB_Skin', data.skinid, 's_ModelId')..".png",self)
	    else
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..".png",self)
	    end
	    local Image_quality_frame = g_seekWidgetByName(item,"Image_quality_frame")
		g_loadTextureByCode(Image_quality_frame,"res/icon/HeroQuality/quality_frame_"..Quality..".png",self)
		g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_"..Quality..".png",self)
	else
		
	    if data.skinid and data.skinid > 0 then
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..g_tab('TAB_Skin', data.skinid, 's_ModelId')..".png",self)
	    else
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
	    end
	end	
	
    local star = data.star or localData.InitialStar
    local advancelv = data.star or 0
    star = star or 1
    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
    if ResonanceCache.isResonateHero(data.id) then
        Text_lv:setColor(g_convertColor("79BEFE"))
    else
        Text_lv:setColor(cc.c3b(255, 255, 255))
    end
    if GAME_NAME == "xiyou" then
    	Text_lv:setString(data.lv..g_getStrById(53))
    else
    	local rankdata = RankCache.getFollowerRankbyHeroid(data.id,data.configid)
    	if rankdata then 
    	Image_rank:loadTexture("ui_myherobag_33.png",1)
        local num = 4472 + rankdata.rank
    	local txt = g_getStrById(num)
        Text_rank:setString(txt)
    	Image_rank:show()
        else
        Image_rank:hide()
    	end
    	Text_lv:setString(data.lv)
    end

    if data.star then
        g_setStar(Panel_star,Panel_star_high,data.star)
    else
        Text_star_lv:setString("")
        Panel_star_high:hide()
    end

    if data.star >= 10 then
    	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality)
    end
	_root.allDatas = allDatas
	_root.data = data
	_root.nitem = nitem
	if data.isLine ~= 0 then
		Image_line:show()
		if self.selectLineType == 2 then
			Image_line:loadTexture('common_'..(418 - data.isLine)..'.png',1)
	else
			Image_line:loadTexture('common_233.png',1)
		end
	else
		Image_line:hide()
	end
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.touchHeroFunc), nil, 1.0)
	self:addSingleReddot(_root,-6,-13,function ()
		return HeroCache.reddotHeroEach(nil,data)
	end)
end

--种族红点只存在图鉴上
function UIMyHeroBag:clearupReddot()
	-- print('-=-=-=-=-=-=-:clearupReddot', true)
	if self.selectPage ~= 2 then
		for i,v in ipairs(self.Button_types) do
			if v.imagePush then
				v.imagePush:removeFromParent()
				v.imagePush = nil
			end
		end
	end
end

function UIMyHeroBag:drawListView()
	if not self.ListView_pages[self.selectPage] then
		return
	end
	print("drawHeroList beginremove",os.clock())
	self:stopAllActions()
	self.ListView_pages[self.selectPage]:removeAllChildren()
	print("drawHeroList removeAllChildren",os.clock())
	if self.selectPage == 1 then
		local datas = {}
		for i,v in ipairs(table.clone( HeroCache.heroInfo)) do
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			v.isLine = 0
			if HeroRace == self.selectRaceTypeHero then
				table.insert(datas,v)
			end
			if self.selectRaceTypeHero == 6 then
				table.insert(datas,v)
			end
		end

		local maxNum = 30
		local num = 5
		local boder = 0
		local layout = nil
		local drawNum = math.max(maxNum,#datas)
		if drawNum%num ~= 0 then
			drawNum = drawNum + (num - drawNum%num)
		end
		local line = g_player.lineups[1][1]
		if self.selectLineType == 1 then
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
		else
			local linehero = {}
			for i,v in ipairs(g_player.lineups[32]) do
				for _i,_v in ipairs(v.heroid) do
					if _v ~= 0 then
						local data = {}
						data.index = i
						data.heroid = _v
						table.insert(linehero,data)
					end
				end
				if v.relieferid ~= 0 then
					local data = {}
					data.index = i
					data.heroid = v.relieferid
					table.insert(linehero,data)
				end
			end
			-- dump(datas)
			for i,v in ipairs(datas) do
				for _i,_v in ipairs(linehero) do
					if v.id == _v.heroid then
						v.isLine = 4 - _v.index
						break
					end
				end
				if not v.isLine then
					v.isLine = 0
				end
			end
		end
		table.sort( datas, function (a,b)
			return g_sort_table_max(a,b,{"isLine","star","fight","configid"})
		end )
		self.nodes.Panel_hero_num:show()
		

		local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_pages[self.selectPage], -- 列表
		    num = 5, --每行多少列
		    datas = datas, --所有数据
		    item = self.Panel_heroitem, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #datas, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		if GAME_NAME == "xiyou" then
			args.num = 4
		end
		g_createListViewItemNew(args)
		-- g_createListViewItem(self,self.ListView_pages[self.selectPage],num,datas,self.Panel_heroitem,handler(self,self.updateHero),nil,nil,nil,nil,nil,nil,nil, 2, true)

	elseif self.selectPage == 2 then
		local datas = {}
		for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
			local heroData = g_tab("TAB_Hero",v.HeroId)
			local HeroRace = heroData.HeroRace
			local level = self:getQualityLevel(heroData)
			if (HeroRace == self.selectRaceTypeBook or self.selectRaceTypeBook == 6) and v.HandbookDisplay == 1  then
				if self.selectRaceTypeBook == 6 then
					if level ~= 6 then
						datas[level] = datas[level] or {heros = {}, racetype = level}
						table.insert(datas[level].heros,v)
					end
				else
					datas[level] = datas[level] or {heros = {}, racetype = level}
					table.insert(datas[level].heros,v)
				end
			end
			if (HeroRace == self.selectRaceTypeBook or self.selectRaceTypeBook == 6) and v.HandbookDisplay == 2 and (HandbookCache.checkHeroIsHave(v.HeroId) or  not table.indexOf(ActivityCache.gethandbookData(),v.HeroId)) then
				if self.selectRaceTypeBook == 6 then
					if level ~= 6 then
						datas[level] = datas[level] or {heros = {}, racetype = level}
						table.insert(datas[level].heros,v)
					end
				else
					datas[level] = datas[level] or {heros = {}, racetype = level}
					table.insert(datas[level].heros,v)
				end
			end
		end
		local temp = {}
		for i,v in pairs(table.clone(datas)) do
			table.insert(temp,v)
		end
		datas = temp
		table.sort( datas, function (a,b)
			return a.racetype > b.racetype
		end)

		for i,v in ipairs(datas) do
			table.sort( v.heros, function (a,b)
				return a.HandbookOrder > b.HandbookOrder
			end)
		end
		for i,v in ipairs(self.Button_types) do
			self:addReddot(self.__cname, v, -11, -13, HandbookCache.reddotHandbookRace, 1, v.raceType)
		end
		self.allheight = 0
		self.panelSizes = {}
		for i,v in ipairs(datas) do
			local allItems = math.ceil(#v.heros/4)
			local innserSizeH = self.nodes.Panel_race_typeshow:getContentSize().height + allItems * self.nodes.Panel_heroitem_big:getContentSize().height + (allItems-1)*self.nodes.ListView_race_typeshow:getItemsMargin()
			table.insert(self.panelSizes, self.allheight)
			self.allheight = self.allheight + innserSizeH
		end
		self.allindex = 0
		self.allbookdata = datas
		self.Panel_alltype_box = self.nodes.Panel_alltype_box:clone()
		self:upTypeBookOneByOne()
		self.Panel_alltype_box:setContentSize(self.nodes.Panel_alltype:getContentSize().width, self.allheight)
		self.ListView_pages[self.selectPage]:pushBackCustomItem(self.Panel_alltype_box)
		self.ListView_pages[self.selectPage]:jumpToTop()
	elseif self.selectPage == 3 then
		
	end
	self.Text_diamond_num:setString(#HeroCache.heroInfo.."/"..g_player.maxHeros)
	self:showReddot()
end

function UIMyHeroBag:upTypeBookOneByOne()
	self.allindex = self.allindex + 1
	if self.allindex <= #self.allbookdata then
		local alltypeitem = self.nodes.Panel_alltype:clone()
		alltypeitem.data = self.allbookdata[self.allindex]
		alltypeitem:setPosition(cc.p(0, self.allheight - self.panelSizes[self.allindex]))
		self:updateHeroBookType(alltypeitem, handler(self, self.upTypeBookOneByOne))
		self.Panel_alltype_box:addChild(alltypeitem)
	end
end

function UIMyHeroBag:updateHeroBookType(panel, callback)
	local Panel_race = g_seekWidgetByName(panel, 'Panel_race_typeshow')
	local Image_race = g_seekWidgetByName(panel, 'Image_race_typeshow')
	local ListView_race = g_seekWidgetByName(panel, 'ListView_race_typeshow')
	local args = {
	    parentUI = self, -- 父节点
	    listView = ListView_race, -- 列表
	    num = 4, --每行多少列
	    datas = panel.data.heros, --所有数据
	    item = self.nodes.Panel_heroitem_big, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateHeroBook), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #panel.data.heros, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    endFunc = callback,
	    showNum = #panel.data.heros -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	g_loadTextureByCode(Image_race, 'res/icon/HeroQuality/herorace_'..panel.data.racetype..'.png', self)

	ListView_race:setContentSize(ListView_race:getContentSize().width, ListView_race:getChildren()[1]:getContentSize().height)
	panel:setContentSize(panel:getContentSize().width,  ListView_race:getContentSize().height + Panel_race:getContentSize().height)
	Panel_race:setPositionY(ListView_race:getContentSize().height)
end

function UIMyHeroBag:updateHeroBook(item)
	local _root = item
	local data = item.data
	if not _root or not data then
		return
	end
	-- local nitem = G_ItemAll:icon({configid = data.HeroId,netData = {star = data.Star, lv = data.Level}})
	-- _root:addChild(nitem)
	local netData = {star = data.Star, lv = data.Level}
	local nitem = g_seekWidgetByName(item,"Panel_hero")
	local Panel_effect_quality_box = g_seekWidgetByName(item,"Panel_effect_quality_box")
	local Panel_effect_quality = g_seekWidgetByName(item,"Panel_effect_quality")
 	local Image_line = g_seekWidgetByName(item,"Image_line"):hide()
	local Text_lv  = g_seekWidgetByName(item,"Text_lv")
	local Image_icon  = g_seekWidgetByName(item,"Image_icon")
	local Panel_star  = g_seekWidgetByName(item,"Panel_star")
	local Panel_star_high  = g_seekWidgetByName(item,"Panel_star_high")
	local Image_race_type  = g_seekWidgetByName(item,"Image_race_type")
	local Image_bg  = g_seekWidgetByName(item,"Image_bg")
	local Text_star_lv = g_seekWidgetByName(item,"Text_star_lv")
	local name = g_seekWidgetByName(item,"Text_hero_name")
	local Image_aptitude = g_seekWidgetByName(item,"Image_aptitude")
	local Image_quality_frame = g_seekWidgetByName(item,"Image_quality_frame")
	local Text_aptitude = g_seekWidgetByName(item,"Text_aptitude")
	local localData = g_tab("TAB_Hero",data.HeroId)
	local baseInfo = LocalData.getHeroBaseInfo(data.HeroId,data.Star)
    local Quality = baseInfo.Quality or 1
    local level = self:getSpriteFrame(localData)
	if GAME_NAME == "xiyou" then
		g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..".png",self)
		local Image_quality_frame = g_seekWidgetByName(item,"Image_quality_frame")
		g_loadTextureByCode(Image_quality_frame,"res/icon/HeroQuality/quality_frame_"..Quality..".png",self)
		name:setString(localData.s_Name)
		g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_"..Quality..".png",self)
		Text_aptitude:setString(g_tab("TAB_Hero", data.HeroId, 'Quality'))
		Text_lv:setString(data.Level..g_getStrById(53))
	else
    	g_loadTextureByCode(Image_icon,"res/icon/HeroRewardHead/herorewardhead_"..baseInfo.Icon..".png",self)
    	g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_"..Quality..".png",self)
    	g_loadTextureByCode(Image_quality_frame,"res/icon/HeroQuality/quality_frame_"..level..".png",self)
    	Text_aptitude:setString(g_getStrById(2918)..g_tab("TAB_Hero", data.HeroId, 's_ShowQuality'))
    	if g_tab("TAB_Hero", data.HeroId, 'IsCoreHero') == 1 then
    		g_loadTextureByCode(Image_aptitude,"res/icon/UIAttribute/attribute_1001"..".png",self)
    		-- g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_".."6"..".png",self)
    		
    	end
		
		Text_lv:setString(data.Level)
    end
	

	-- if data.Star >= 10 then
    -- 	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality, 'animation_3')
    -- end
    if level == 5 then
    	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality, 'animation_1')
    elseif level == 6 then
    	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality, 'animation_2')
    elseif level == 7 then
    	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality, 'animation_3')
    end
    

    local star = netData.star or localData.InitialStar
    local advancelv = netData.star or 0
    star = star or 1
    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
    if ResonanceCache.isResonateHero(data.id) then
        Text_lv:setColor(cc.c3b(30, 116, 202))
    else
        Text_lv:setColor(cc.c3b(255, 255, 255))
    end

    

    if data.Star then
        g_setStar(Panel_star,Panel_star_high,data.Star)
    else
        Text_star_lv:setString("")
        Panel_star_high:hide()
    end


	_root.heroId = data.HeroId
	local getreward = HandbookCache.getBookvalueByKV(data.HeroId, 'getreward')
	-- for i,v in ipairs(HeroCache.heroInfo) do
	-- 	if v.configid == data.HeroId and data.Star == v.star then
	-- 		getreward = true
	-- 		break
	-- 	end
	-- end
	if getreward == nil then
		g_gray(Image_icon)
		g_gray(Image_race_type)
	else
		g_disGray(Image_icon)
		g_disGray(Image_race_type)
	end
	-- self:addReddot(self.__cname, _root, -11, -13, HandbookCache.reddotHandbookHero, 1, {HeroId = data.HeroId, Star = data.Star})
	-- if item.index == #item.allDatas then
	-- 	self:showReddot()
	-- end

	self:addSingleReddot(_root,-6,-13,function ()
		return HandbookCache.reddotHandbookHero(nil,{HeroId = data.HeroId, Star = data.Star})
	end)

	self:addTouchEventListenerWithType(_root,handler(self,self.touchHeroBookFunc))
end

function UIMyHeroBag:getSpriteFrame(heroData)
	local level = 0
	local InitialStar = heroData.InitialStar
	local Quality =  heroData.Quality
	local HeroRace = heroData.HeroRace
	if InitialStar < 5 then
		level = InitialStar - 1
	else
		if Quality <= 16 then
			level = 4
		elseif Quality <= 17 then
			level = 5
		else
			level = 6
			if HeroRace == 7 then
				level = 7
			end
		end
	end
	return level
end

function UIMyHeroBag:getQualityLevel(heroData)
	local Quality =  heroData.Quality
	local HeroRace = heroData.HeroRace
	local level = 1
	if Quality <= 8 then  
		level = 1--稀有
	elseif Quality <= 12 then 
		level = 2--史诗
	elseif Quality <= 16 then 
		level = 3--传说
	elseif Quality <= 17 then
		level = 4--17传说
	else
		level = 5--17+传说
		if HeroRace == 7 then
			level = 6 --混沌
		end
	end
	return level
end

function UIMyHeroBag:touchHeroBookFunc(sender)
	local heros = {}
	for i,v in ipairs(self.allbookdata) do
		for p,q in ipairs(v.heros) do
			table.insert(heros,q)
		end
	end
	g_openDlgWithName("UIHandbook",DlgManager._ui,{allDatas = heros,starMod = sender.data,selectRaceType = self.selectRaceTypeHero})
	-- self:close()
	-- self:delayFunc(handler(self,self.closeUI))
end

function UIMyHeroBag:touchHeroFunc(sender)
	if self.havesync then
		self.havesync = nil
		local datas = {}
		for i,v in ipairs(HeroCache.heroInfo) do
			local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
			if HeroRace == self.selectRaceTypeHero then
				table.insert(datas,v)
			end
			if self.selectRaceTypeHero == 6 then
				table.insert(datas,v)
			end
		end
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
		sender.allDatas = datas
		for i,cell in ipairs(self.ListView_pages[self.selectPage].cells) do
			if cell and cell ~= "nil" then
				cell.allDatas = datas
			end
		end
		self.ListView_pages[self.selectPage].datas = datas
	end
	g_openDlgWithName("UIMyHero",DlgManager._ui,{allDatas = sender.allDatas,heroData = sender.data,selectRaceType = self.selectRaceTypeHero,selectLineType = self.selectLineType})
	-- self:delayFunc(handler(self,self.closeUI))
	-- self:closeUI()
end

function UIMyHeroBag:onExit( ... )
	GameUserDefault.setString("uimyherobag_"..g_player.id,self.selectLineType)
	-- if g_manager:find("UIWeakGuide") then
	-- 	g_closeDlgWithName("UIWeakGuide")
	-- end
end

function UIMyHeroBag:closeUI()
	self:releaseChildren()
	
	self:close()
end

function UIMyHeroBag:releaseChildren()
	self:stopAllActions()
	self.ListView_lv:removeAllChildren()
	for i,v in ipairs(self.ListView_pages) do
		self.ListView_pages[i]:stopAllActions()
		self.ListView_pages[i]:removeAllChildren()
	end
end


--机甲开始

function UIMyHeroBag:drawHelpMecha()
	local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level or 0)
	g_loadTextureByCode(self.Image_back1,"res/images/UIMyHeroBag/myherobag_"..data.Groud..".png",self)
	self.nodes.Text_help_title:setString(data.s_Name)
	self.nodes.Text_help_level:setString("Lv."..(supportVehicleCache.info.streng_level or 0))
	self:addReddot(self.__cname, self.nodes.Button_help, -12, -14, supportVehicleCache.roddetMecha, 1)
	if not self.nodes.Panel_help_effect.ModelID or self.nodes.Panel_help_effect.ModelID ~= data.ModelID then
		self.nodes.Panel_help_effect:removeAllChildren()
		local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
		effect:addTo(self.nodes.Panel_help_effect)
		effect:setScale(0.8)
		self.nodes.Panel_help_effect.ModelID = data.ModelID
		effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
		effect:setAnimation(0,"holdon",true)
	end	
	self.Button_exchange = g_seekWidgetByName(self.nodes.Panel_help,"Button_exchange",handler(self,self.helpReform))
	self.Button_help_up = g_seekWidgetByName(self.nodes.Panel_help,"Button_up",handler(self,self.helpStrong))

	
	if not self.selectHelpIndex then
		self.selectHelpIndex = 1
		self.Button_help_up_2 = g_seekWidgetByName(self.nodes.Panel_help,"Button_help_up",handler(self,self.helpBtnClick))
		self.Button_help_up_2.index = 1
		self.Button_help_exchange = g_seekWidgetByName(self.nodes.Panel_help,"Button_help_exchange",handler(self,self.helpBtnClick))
		self.Button_help_exchange.index = 2
		self.help_btns = {self.Button_help_up_2,self.Button_help_exchange}
		self:moveAction(self.nodes.Panel_help_effect)
	end	
	self:addReddot(self.__cname, self.Button_help_up_2, -12, -14, supportVehicleCache.roddetSterng, 1)
	self:addReddot(self.__cname, self.Button_help_exchange, -12, -14, supportVehicleCache.roddetReform, 1)
	self:addReddot(self.__cname, self.Button_exchange, -12, -7, supportVehicleCache.roddetReform, 1)
	self:addReddot(self.__cname, self.Button_help_up, -12, -7, supportVehicleCache.roddetSterng, 1)
	self:showReddot()
	g_seekWidgetByName(self.nodes.Panel_help,"Button_ques",handler(self,self.openMechaRule))
	
	self:helpBtnClick(self.help_btns[self.selectHelpIndex])
end

function UIMyHeroBag:moveAction(node)
	local x = node:getPositionX()
	local y = node:getPositionY()
    local action1 = cc.MoveTo:create(1.2,cc.p(x,y+10))
    local action2 = cc.MoveTo:create(1.2,cc.p(x,y))
    local callfunc = cc.CallFunc:create(function (  )
    	
    end)
    local seq = cc.Sequence:create(action1,action2,callfunc)
    local RepeatForever = cc.RepeatForever:create(seq)
	
	node:stopAllActions()
    node:runAction(RepeatForever)
	-- node:setPosition()
end

function UIMyHeroBag:openMechaRule(  )
	g_openDlgWithName("UIRule",nil,{100})
end

function UIMyHeroBag:helpBtnClick(sender)
	if sender.index == 1 then
		self.selectHelpIndex = 1
		self:drawHelpStrengthen()
	elseif sender.index == 2 then
		self.selectHelpIndex = 2
		self:drawHelpReform()
	end
-- self.Text_up:setColor(cc.c3b(113,49,11  ))
-- 	self.Text_advanced:setColor(cc.c3b(242,226,176 ))
	for i,v in ipairs(self.help_btns) do
		if i == self.selectHelpIndex then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_4"):setColor(cc.c3b(113,49,11  ))
		else
			v:setBright(true)
			g_seekWidgetByName(v,"Text_4"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIMyHeroBag:drawHelpStrengthen()
	self.nodes.Panel_up:show()
	self.nodes.Panel_exchange:hide()

	local data = {}
	local lv = supportVehicleCache.info.streng_level or 0
	local attAll = {}
	local nextData = {}
	for i,v in ipairs(g_tabSrc("TAB_SupportUpgrade")) do
		if lv >= v.Lv and #v.u_Attribute[1] ~= 0 then
			for i_,v_ in ipairs(v.u_Attribute) do
				table.insert(attAll,v_)
			end
		end	

		if lv == v.Lv then
			data = v
		end	
		if lv + 1== v.Lv  then
			nextData = v
		end	
	end
	dump(nextData)
	local att = self:merge(attAll)
	local num = 2
	local layout = nil
	local boder = 0
	local itemWidth = self.nodes.Panel_att:getContentSize().width
	local itemHeight = self.nodes.Panel_att:getContentSize().height
	local listViewWidth = self.nodes.ListView_att:getContentSize().width
	self.nodes.ListView_att:removeAllChildren()
	for i,v in ipairs(att) do
		local item = self.nodes.Panel_att:clone()

        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Image_att = g_seekWidgetByName(item,"Image_att")
        g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        local Image_up = g_seekWidgetByName(item,"Image_up")
		local  Text_att= g_seekWidgetByName(item,"Text_att")
		local Text_war_num = g_seekWidgetByName(item,"Text_att_num")
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
        	Text_att:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
        	if next(nextData) then
        		local str = "#C(#633109)"..v[2].."#C(#008000) +"..nextData.u_Attribute[i][2]/100 .."%" 
		        local text_Num ,width   = g_createRichLabelByCopy(Text_war_num,str)
		        if Image_up then
		        	Image_up:setPositionX(Text_war_num:getPositionX() + width + 10)
		        end	
        	else	
        		if Image_up then
        			Image_up:hide()
        		end	
				Text_war_num:setString(v[2]/100 .."%")
			end	
        else
        	if next(nextData) then
        		local str = "#C(#633109)"..v[2].."#C(#008000) +"..nextData.u_Attribute[i][2] 
        		local text_Num ,width  = g_createRichLabelByCopy(Text_war_num,str)
        		if Image_up then
		        	Image_up:setPositionX(Text_war_num:getPositionX() + width + 10)
		        end	
        	else
        		if Image_up then
        			Image_up:hide()
        		end	
				Text_war_num:setString(v[2]) 
			end	 
			Text_att:setString(g_tab("TAB_Attribute",v[1],"s_Describe")) 
        end
        layout:addChild(item)
        if not layout:getParent() then
            self.nodes.ListView_att:pushBackCustomItem(layout)
        end
	end

	local consume = {
		g_seekWidgetByName(self.nodes.Panel_up,"Panel_item_1"),g_seekWidgetByName(self.nodes.Panel_up,"Panel_item_2")
	}
	dump(data)
	for i,v in ipairs(data.u_Consume) do
		local item = consume[i]
		local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
		local Text_deposit = g_seekWidgetByName(item,"Text_deposit")
		local Button_increase = g_seekWidgetByName(item,"Button_increase",handler(self,self.showHelpItemGetAwary))
		Button_increase.configid = v[1]
		g_showItemTips(Image_diamond,{configid = v[1]})
		g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..v[1]..".png",self)
		Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(v[1])) .."/"..g_getBigNumString(v[2]))

		if ItemCache.getItemCount(v[1]) < v[2] then
			Text_deposit:setColor(cc.c3b(255,0,0))
		end	
	end
	self.nodes.Text_help_max:hide()
	
	self.Button_help_up.consume = data.u_Consume
	if #data.u_Consume == 0 then
		self.nodes.Panel_item_1:hide()
		self.nodes.Panel_item_2:hide()
		self.Button_help_up:hide()
		self.nodes.Text_help_max:show()
		g_seekWidgetByName(self.nodes.Panel_up,"Panel_item_1"):hide()
		g_seekWidgetByName(self.nodes.Panel_up,"Panel_item_2"):hide()
	end	
end
function UIMyHeroBag:drawHelpReform()
	self.nodes.Panel_up:hide()
	self.nodes.Panel_exchange:show()

	local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level or 0)
	local skills = data.u_Skill1
	for i=1,2 do
		if skills[i] then
			local panel = self.nodes["Panel_help_skill_"..i]:show()
			local islock = nil 
			local isHide = true
			if i>= 2 then
				isHide = false
			end	
			if not table.indexOf(data.u_Skill,skills[i]) and i >= 2 then
				islock = 1
			end	
			local skill = Skill:create({skillId = skills[i],isHide = isHide,isLock =islock ,leftLv = true})
			panel:addChild(skill)
		else
			self.nodes["Panel_help_skill_"..i]:hide()
		end	
	end

	local consume = {
		g_seekWidgetByName(self.nodes.Panel_exchange,"Panel_item_1"),g_seekWidgetByName(self.nodes.Panel_exchange,"Panel_item_2")
	}
	for i,v in ipairs(data.u_Consume) do
		local item = consume[i]:hide()
		local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
		local Text_deposit = g_seekWidgetByName(item,"Text_deposit")
		local Button_increase = g_seekWidgetByName(item,"Button_increase",handler(self,self.showHelpItemGetAwary))
		Button_increase.configid = v[1]
		g_showItemTips(Image_diamond,{configid = v[1]})
		g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..v[1]..".png",self)
		Text_deposit:setString( g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..g_getBigNumString(v[2]))
		if ItemCache.getItemCount(v[1]) < v[2] then
			Text_deposit:setColor(cc.c3b(255,0,0))
		end	
	end
	self.nodes.Text_exchange_max:hide()
	self.nodes.Text_exchange_tips:hide()
	local lv = supportVehicleCache.info.streng_level or 0
	
	self.Button_exchange.lv = 0
	g_disGray(self.Button_exchange)
	self.nodes.Text_exchange_tips:hide()
	-- self.needLvText:hide()
	-- if self.needLvText then
	-- 	self.needLvText:hide()
	-- end	
	self.Button_exchange.isgray = false
	if lv < data.UpgradeLv then
		self.nodes.Text_exchange_tips:show()
		if self.needLvText then
			self.needLvText:show()
		end	
		self.Button_exchange.lv = data.UpgradeLv
		self.Button_exchange.isgray = true
		-- g_gray(self.Button_exchange)
		if not self.needLvText then 
			self.needLvText = g_createRichLabelByCopy(self.nodes.Text_exchange_tips, '')
		end	
		-- self.needLvText:setString(string.format(g_getStrById(3905), data.UpgradeLv))
		self.needLvText:setString(g_getStrById(3926))	
	else
		if not self.needLvText then 
			self.needLvText = g_createRichLabelByCopy(self.nodes.Text_exchange_tips, '')
		end	
		self.needLvText:setString(g_getStrById(3926))	
	end	
	self.Button_exchange.consume = data.u_Consume
	if #data.u_Consume == 0 then
		self.nodes.Panel_item_1:hide()
		self.nodes.Panel_item_2:hide()
		self.Button_exchange:hide()
		self.nodes.Text_exchange_max:show()
		self.nodes.Text_exchange_tips:hide()
		if self.needLvText then
			self.needLvText:hide()
		end	
	end	

end

function UIMyHeroBag:showHelpItemGetAwary( sender )
	g_showItemNotEnough(sender.configid)
end

function UIMyHeroBag:helpStrong(sender)
	for i,v in ipairs(sender.consume) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			g_showItemNotEnough(v[1])
			return
		end	
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_STRENG_REQ)
end
function UIMyHeroBag:helpReform(sender)
	-- if sender.lv then
	-- 	return
	-- end	
	-- for i,v in ipairs(sender.consume) do
	-- 	if ItemCache.getItemCount(v[1]) < v[2] then
	-- 		g_showItemNotEnough(v[1])
	-- 		return
	-- 	end	
	-- end
	-- NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_REFORM_REQ)
	g_openDlgWithName("UIMyHeroHelpExchange",nil,{isgray = sender.isgray,lv = sender.lv})
end
--机甲结束

function UIMyHeroBag:onMessage(msgId,reader)
	if g_manager:find("UIMyHero") then
		return
	end
	if msgId == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		if self.selectPage == 1 then
			self:drawListView()
		end
	elseif msgId == msg_pb.MSGID_HERO_DELETE_RESP then
		-- self:drawListView()
	elseif msgId == msg_pb.MSGID_HALLOW_MISSION_AWARD_RESP then --获取圣纹成就奖励信息
        if reader.returncode == 0 then
           if not SacristyCache.haveAchieveData[self.selectRaceTypeSacristy] then
              SacristyCache.haveAchieveData[self.selectRaceTypeSacristy] = {}
           end
           table.insert(SacristyCache.haveAchieveData[self.selectRaceTypeSacristy],self.achievelistLv)
           NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_MISSION_INFO_REQ)  
		   g_award(reader)
		end 
    elseif msgId == msg_pb.MSGID_HALLOW_MISSION_INFO_RESP then
    	if self.achieveBtnTrue then
    	   self.achUpdateTrue = false
    	   self:achieveBtn()
    	end
	elseif msgId == msg_pb.MSGID_HALLOW_OPEN_RESP then --解锁
		if reader.returncode == 0 then
			self:sacristyUp()
			self:showSacStrong()
			g_award(reader)
			g_openDlgWithName("UIMyHeroSacristy",DlgManager._border,{data =self.sacristyLevel[self.selectRaceTypeSacristy][1],des = self.IconData[self.selectRaceTypeSacristy] })
			-- self:showFloatTextLevelUp()
		end
	elseif msgId == msg_pb.MSGID_HALLOW_ADV_RESET_RESP then --重置
		printLog(reader)
		if reader.returncode == 0 then
			SacristyCache.updateSacristy(reader)
			self:sacristyAdvance()
			g_award(reader)
		end
	elseif msgId == msg_pb.MSGID_HALLOW_ADV_RESP then --进阶
		if reader.returncode == 0 then
			for i,v in ipairs(SacristyCache.info) do
				if v.configid == reader.hallow.configid and v.advlv ~= reader.hallow.advlv then
					self.isAdv = true
					g_openDlgWithName("UIMyHeroSacristyUp",DlgManager._border,{data = reader,_type = 2})
					
				end
			end
			SacristyCache.updateSacristy(reader)
			self:sacristyAdvance()
			self:showFloatTextAdv()
		end
	elseif msgId == msg_pb.MSGID_HALLOW_LEVEL_RESP then --升级
		printLog(reader)
		if reader.returncode == 0 then
			for i,v in ipairs(SacristyCache.info) do
				if v.configid == reader.hallow.configid and v.lv ~= reader.hallow.lv then
					g_openDlgWithName("UIMyHeroSacristyUp",DlgManager._border,{data = reader,_type = 1})
					
				end
			end
			SacristyCache.updateSacristy(reader)
			
			self:sacristyUp()
			self:showFloatTextLevelUp()
			local data = self.IconData[self.selectRaceTypeSacristy]
			local datas = {}
			for i,v in ipairs(SacristyCache.info) do
				if v.configid == self.selectRaceTypeSacristy then
					datas = v
					break
				end
			end
			if next(datas) then
				self.Text_name:setString(data.s_Name.." LV"..datas.lv)
			else
				self.Text_name:setString(data.s_Name)
			end
		end
	elseif msgId == msg_pb.MSGID_HERO_BUY_GRID_RESP then
		g_showTipsById(1617)
		self.Text_diamond_num:setString(#HeroCache.heroInfo.."/"..g_player.maxHeros)
	elseif msgId == msg_pb.MSGID_HERO_HANDBOOKREWARD_RESP and reader.returncode == 0 then
		self:drawListView()
	elseif msgId == msg_pb.MSGID_MISSION_GET_REWARD_RESP and reader.returncode == 0 then
		if self.selectPage == 3 then
			g_award(reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_DUELDISK_LIST_REQ)
			self:showDueDisk()
		else
			--援军
		end
	elseif msgId == msg_pb.MSGID_CARD_IDENTIFY_RESP and reader.returncode == 0 then
		self:showDueidentify()
	elseif msgId == msg_pb.MSGID_DUELDISK_UP_LV_RESP and reader.returncode == 0 then
		self:showDueUpper()
	elseif msgId == msg_pb.MSGID_DUELDISK_BREAK_LV_RESP and reader.returncode == 0 then
		self:showDueUpper()
		g_openDlgWithName('UIDuelDiskUpSuc')
	elseif msgId == msg_pb.MSGID_CARD_LOCK_RESP and reader.returncode == 0 then 
		g_openDlgWithName('UIDuelCardIdentifyOpen', nil, {des = g_getStrById(3348), index = 1})
	elseif msgId == msg_pb.MSGID_DUELDISK_LIST_RESP and reader.returncode == 0 then
		self:refDuelSkillCard()
	elseif msgId == msg_pb.MSGID_HERO_AID_RESP and reader.returncode == 0 then
		self:drawListView()
	elseif msgId == msg_pb.MSGID_CARD_LIST_RESP and reader.returncode == 0 then
		self:showDueidentify()
	elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_RESP and reader.returncode == 0 then
		if self.localplay then
			self.localplay = nil
			local s_Name = g_tab('TAB_PurgatoryTower', g_tab('TAB_DueldiskOpen', 4, 'u_Param')[2], 's_Name')
			local battleData = UILine:getBattleData(reader)
			battleData.def.name = s_Name
			FightCache.calFightTimes(battleData,
				GameConst.FIGHT_TYPE_2001,
				s_Name,
				g_player.name,
				s_Name,
				{},
				{
					syslink = 'dueldisk'
				},
				{},
				0
			)
			FightCache.setBattleData(battleData, 1, 1, {}, 1)
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_2001, 
				line_type = 1,
				syslink = 'dueldisk'
			})
			self:duediskUnlock()
		end
	elseif msgId == msg_pb.MSGID_CARD_IDENTIFY_CARD_RESP and reader.returncode == 0 then
		print('鉴定完成 reader.itemcardid', reader.itemcardid)
		table.insert(DueldiskCache.openlist, reader.itemcardid)
		if not g_manager:find('UIDuelCardIdentifySuc') then
			g_openDlgWithName('UIDuelCardIdentifySuc', nil, {configid = table.remove(DueldiskCache.openlist)})
		end
	elseif msgId == msg_pb.MSGID_SUPPORTVEHICLE_STRENG_RESP	 and reader.returncode == 0 then
		self:drawHelpMecha()
		-- self._actions:play("help_up",false)
		g_openDlgWithName("UIUpSuccess",DlgManager._tips,{pic = 2})
		-- g_showTipsById()
	elseif 	msgId == msg_pb.MSGID_SUPPORTVEHICLE_REFORM_RESP	 and reader.returncode == 0 then
		-- self:drawHelpMecha()
	elseif msgId == msg_pb.MSGID_HALLOW_STRENG_RESP and reader.returncode == 0 then
		
		self:showSacStrong()

	end
end

function UIMyHeroBag:getItemNode()
	local guildData = g_tab("TAB_Guide",g_learn_id)
		local  heroId = guildData.u_ExecuteScript[1] 
		print(heroId)
		if heroId < 10000 then
			return self.ListView_pages[self.selectPage].cells[heroId]
		else
			for i,v in ipairs(self.ListView_pages[self.selectPage].cells) do
				print("v.data.configid,heroId === ",v.data.configid,heroId)
				if v.data.configid == heroId then
					return v
				end
			end
		end
			-- dump()
		
			
end

function UIMyHeroBag:getWeekItemNode()
	local guildData = g_tab("TAB_GuideTask",g_main_task_id)
		local  heroId = guildData.u_ExecuteScript[1] 
		
			-- dump()
		if heroId < 10000 then
			return self.ListView_pages[self.selectPage].cells[heroId]
		else
			for i,v in ipairs(self.ListView_pages[self.selectPage].cells) do
				print("v.data.configid,heroId === ",v.data.configid,heroId)
				if v.data.configid == heroId then
					return v
				end
			end
		end
		-- for i,v in ipairs(self.ListView_pages[self.selectPage].cells) do
		-- 	print("v.data.configid,heroId === ",v.data.configid,heroId)
		-- 	if v.data.configid == heroId then
		-- 		return v
		-- 	end
		-- end
			
end

function UIMyHeroBag:showFloatTextAdv(  )
	local data = {}
	local att = {}
	for i,v in ipairs(SacristyCache.info) do
		if v.configid == self.selectRaceTypeSacristy then
			data = v
		end
	end
	local str1 = ""
	for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
		if v.Race == data.configid and v.Adv == data.advlv and v.Star == data.starlv then
			for k,p in ipairs(v.u_Attribute) do
				 local str 
				if g_tab("TAB_Attribute",p[1],"Percent") == 2 then
					str =  g_tab("TAB_Attribute",p[1],"s_Describe").."+"..p[2]/100 .."%"
				else
					str =  g_tab("TAB_Attribute",p[1],"s_Describe").."+"..p[2]   
				end
	
				str1 = str1..str.." "
				local a = {p[1],p[2]}
				table.insert( att,a )
			end
		end		
		
	end
	-- local str2 = "#C(#1A954A)"..str1
	-- g_showListTips(str2,2)
	g_closeDlgWithName("UIFightUpNum")
	g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = att})
end

function UIMyHeroBag:showFloatTextLevelUp()
	local str1=""
	local att = {}
	for i,p in ipairs(SacristyCache.info) do
		if p.configid == self.selectRaceTypeSacristy then
			dump(self.sacristyLevel[self.selectRaceTypeSacristy][p.lv].u_ExpAtt)
			if #self.sacristyLevel[self.selectRaceTypeSacristy][p.lv].u_ExpAtt[1] == 0 then
				return 
			end
			for i,v in ipairs(self.sacristyLevel[self.selectRaceTypeSacristy][p.lv].u_ExpAtt) do
				local exp = p.exp
				local x = self.sacristyLevel[self.selectRaceTypeSacristy][p.lv].StepExp/self.sacristyLevel[self.selectRaceTypeSacristy][p.lv].MaxExp
				-- if exp == 0 then
				-- 	x = 1
				-- end
				local str 
				if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
					str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]*x/100 .."%"
				else
					str =  g_tab("TAB_Attribute",v[1],"s_Describe").."+"..v[2]*x 
				end
				local a = {v[1],v[2]*x}
				table.insert( att,a )
				-- local str = "#C(#66CC99)"..str.."#C(#00FF2A)"
				-- g_openDlgWithName("UITipsList"):addMsg(str,2)
				-- g_showListTips(str,2)
				str1 = str1..str.." "
				
			end
			break
		end
	end
	-- local str2 = "#C(#1A954A)"..str1
	-- g_showListTips(str2,2)

	g_closeDlgWithName("UIFightUpNum")
	g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = att})
end

return UIMyHeroBag