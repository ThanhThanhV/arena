local UISupremacyFight = class("UISupremacyFight",UIBase)

function UISupremacyFight:onInit()
	self.csbPath = "res/ccs/UISupremacyFight.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close)):hide()
	self.Image_win = g_seekWidgetByName(self._root,"Image_win")
	g_seekWidgetByName(self._root,"Button_find",handler(self,self.opnMacymain))
	g_seekWidgetByName(self._root,"Button_team_change",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_date",handler(self,self.openfightData))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Panel_enemy = g_seekWidgetByName(self._root,"Panel_enemy")
	self.Panel_mine = g_seekWidgetByName(self._root,"Panel_mine")
	self.Panel_enemy_bg = g_seekWidgetByName(self._root,"Panel_enemy_bg")
	self.Panel_mine_bg = g_seekWidgetByName(self._root,"Panel_mine_bg")
	self.Text_1 = g_seekWidgetByName(self._root,"Text_1")
	self.Image_item = g_seekWidgetByName(self._root,"Image_item")
	self.win = self._args.win
	self.award = self._args.award
	self.heroData = self._args.heroData
	self.battleData = self._args.battleData
	self.leftName = self._args.leftName
	self.rightName = self._args.rightName
	self.wincount = 0
	for i,v in ipairs(self.battleData) do
		if v.returncode == 1 then
			self.wincount = self.wincount + 1
		end
	end
	if self.wincount >= 2 then
		self.Image_win:loadTexture('ui_supremacyfight_6.png',1)
	else
		self.Image_win:loadTexture('ui_supremacyfight_7.png',1)
	end
	self.Text_1:setString(self.wincount..":"..(#self.battleData - self.wincount))
	self:setEnemyHero()
	self:setPlayerHero()
	self:drawAwrad()
end

function UISupremacyFight:drawAwrad()
	print(self.award)
	for i,v in ipairs(self.award) do
		local Panel_item = g_seekWidgetByName(self._root,"Panel_item_"..i)
		if #self.award == 1 then
			Panel_item:setPositionX(self.Image_item:getPositionX() - (Panel_item:getContentSize().width / 4))
		end
		local nItem = G_ItemAll:icon({configid = v.configid,netData = v})
		nItem:setPosition(0,0)
		Panel_item:addChild(nItem)
		g_showItemTips(Panel_item,{configid = v.configid})
	end
end

function UISupremacyFight:setEnemyHero()
	local Text_20 = g_seekWidgetByName(self.Panel_enemy_bg,"Text_20")
	local Text_21 = g_seekWidgetByName(self.Panel_enemy_bg,"Text_21")
	local Image_19 = g_seekWidgetByName(self.Panel_enemy_bg,"Image_19")
	local Text_rank = g_seekWidgetByName(self.Panel_enemy_bg,"Text_rank")
	local Image_rank_0 = g_seekWidgetByName(self.Panel_enemy_bg,"Image_rank_0")
	Text_rank:setString(CrosspvpCache.def_offsetscore)
    if CrosspvpCache.lastRank == CrosspvpCache.rank then
    	--没有变化
    	g_createRichLabelByCopy(self.nodes.Text_num_change,g_getStrById(4783))
    elseif CrosspvpCache.lastRank > CrosspvpCache.rank then
    	--下降
    	g_createRichLabelByCopy(self.nodes.Text_num_change,string.format(g_getStrById(4784),CrosspvpCache.rank))
    elseif CrosspvpCache.lastRank < CrosspvpCache.rank then
        --上升
        g_createRichLabelByCopy(self.nodes.Text_num_change,string.format(g_getStrById(4785),CrosspvpCache.rank))
    end
    CrosspvpCache.lastRank = CrosspvpCache.rank
	if CrosspvpCache.def_offsetscore > 0 then
		Image_rank_0:loadTexture("common_209.png",1)
		Text_rank:setColor(g_convertColor("00D300"))
	else
		Image_rank_0:loadTexture("common_210.png",1)
		Text_rank:setColor(g_convertColor("FF3519"))
	end
	Text_20:setString('['.. self.heroData.server_title .. ']'.. self.heroData.name)
	g_createRichLabelByCopy(Text_21,string.format(g_getStrById(4219),self.heroData.score),OUTLINE_FLAG)
	g_setPlayerIcon(self,Image_19,self.heroData.headid, self.heroData.frameid )
	local allHeroListView ={}
	for i=1,3 do
		if self.heroData.lineups[i] then
			local line = self.heroData.lineups[i].heroes
			local ListView = g_seekWidgetByName(self.Panel_enemy,"ListView_"..i)
			-- for _i,_v in ipairs(line) do
			-- 	local Panel_hero = self.Panel_hero:clone()
			-- 	local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
			-- 	Panel_hero:addChild(nitem)
			-- 	ListView:pushBackCustomItem(Panel_hero)
			-- end
			self:drawHero(self.Panel_hero,ListView,line)
		end
	end
end

function UISupremacyFight:setPlayerHero()
	local Image_20 = g_seekWidgetByName(self.Panel_mine_bg,"Image_20")
	local Text_20 = g_seekWidgetByName(self.Panel_mine_bg,"Text_20")
	local Text_21 = g_seekWidgetByName(self.Panel_mine_bg,"Text_21")
	local Text_rank = g_seekWidgetByName(self.Panel_mine_bg,"Text_rank")
	local Image_rank = g_seekWidgetByName(self.Panel_mine_bg,"Image_rank")
	Text_rank:setString(CrosspvpCache.atk_offsetscore)
	Text_20:setString("["..g_player.servername.."]".. g_player.name)
	-- Text_21:setString(g_getStrById(819)..CrosspvpCache.score)
	g_createRichLabelByCopy(Text_21,string.format(g_getStrById(4219),CrosspvpCache.score),OUTLINE_FLAG)
	g_setPlayerIcon(self,Image_20,g_player.configid,g_player.head_frame)
	if CrosspvpCache.atk_offsetscore > 0 then
		Image_rank:loadTexture("common_209.png",1)
		Text_rank:setColor(g_convertColor("00D300"))
	else
		Image_rank:loadTexture("common_210.png",1)
		Text_rank:setColor(g_convertColor("FF3519"))
	end
	local allHeroListView ={}
	local Text_no_fight = g_seekWidgetByName(self.Panel_mine,"Text_no_fight"):hide()
	for i=1,3 do
		local line = {}
		local ListView = g_seekWidgetByName(self.Panel_mine,"ListView_"..i + 3)
		local Imagewin = g_seekWidgetByName(self.Panel_mine,"Image_"..(i + 3))

		if self.battleData[i] then
			if self.battleData[i].returncode == 1 then
				Imagewin:loadTexture('common_244.png',1)
			else
				Imagewin:loadTexture('common_245.png',1)
			end

			-- local Button = g_seekWidgetByName(self.Panel_mine,"Button_"..i)
			-- Button.index = i
			-- UIBase:addTouchEventListenerWithType(Button,function(sender)
			-- 	dump(sender.index)
			-- 	g_openDlgWithName("UILine",DlgManager._ui,{
			--         _type = GameConst.FIGHT_TYPE_5004,
			--         line_type = 1,
			--         uifrom = 'UISupremacy',
			--         page = 1,
			--         uifromZOrder = DlgManager._ui,
			--         monsterNum = sender.index
			--     })
			--     self:close()
			-- end)
			-- -- for i,v in ipairs(line) do
			-- -- 	local Panel_hero = self.Panel_hero:clone()
			-- -- 	local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
			-- -- 	Panel_hero:addChild(nitem)
			-- -- 	ListView:pushBackCustomItem(Panel_hero)
			-- -- end
		else
			if self.wincount < 2 then
				Imagewin:loadTexture('common_245.png',1)
			else
				Imagewin:loadTexture('common_244.png',1)
			end
		end
		if i == 3 and #self.battleData < 3 then
			Text_no_fight:show()
			return
		end
		if g_player.lineups[32][i] then
			local linehero = g_player.lineups[32][i]
			for _i,_v in ipairs(linehero.heroid) do
				if _v ~= 0 then
					local hero = HeroCache.getHeroInfo(_v)
					table.insert(line,hero)
				end
			end
			if linehero.relieferid ~= 0 then
				local hero = HeroCache.getHeroInfo(linehero.relieferid)
				hero.relieferid = linehero.relieferid
				table.insert(line,hero)
			end

			self:drawHero(self.Panel_hero,ListView,line)
		end
		-- if g_player.lineups[32][i] then
		-- 	local heroids = g_player.lineups[32][i].heroid
		-- 	for _i,_v in ipairs(heroids) do
		-- 		local hero = HeroCache.getHeroInfo(_v)
		-- 		table.insert(line,hero)
		-- 	end
		-- 	self:drawHero(self.Panel_hero,ListView,line)
		-- end
	end
end

function UISupremacyFight:drawHero(item,listView,data)
	local args = {
	    parentUI = self, -- 父节点
	    listView = listView, -- 列表
	    num = 3, --每行多少列
	    datas = data, --所有数据
	    item = item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UISupremacyFight:upDateList(item)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData =  item.data})
	if item.data.relieferid then
		nitem.nodes.Image_help_player:show()
	end
	item:addChild(nitem)
end

function UISupremacyFight:opnMacymain()
	g_openDlgWithName("UISupremacy",DlgManager._ui,{isreOpen = true})
	self:close()
end

function UISupremacyFight:openfightData()
	g_openDlgWithName("UISupremacyData",DlgManager._tips,{notes = self.battleData,leftName = self.leftName,rightName = self.rightName,battledata = self.battleData})
end

return UISupremacyFight