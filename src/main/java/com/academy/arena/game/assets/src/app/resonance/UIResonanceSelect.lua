local UIResonanceSelect = class('UIResonanceSelect', UIBase)

function UIResonanceSelect:onInit()
	self.csbPath = 'res/ccs/UIResonanceSelect.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_83.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.sureFunc))
	self.hero = self._args.hero
	self.resonateid = {}
	for i,v in ipairs(self._args.resonate) do
		if v.heroid > 0 then
			table.insert(self.resonateid, v.heroid)
		end
	end
	-- for i,v in ipairs(self.hero) do
	-- 	print('====hero.id======:'..v, g_tab("TAB_Hero", HeroCache.getHeroInfo(v).configid, 's_Name'))
	-- end
	-- print('+++++++++++++++++++++++')
	-- print('+++++++++++++++++++++++')
	self.herolist = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		-- print('====v.id======:'..v.id, v.configid, g_tab("TAB_Hero", v.configid, 's_Name'), v.lv)
		if not table.indexOf(self.hero, v.id) and not table.indexOf(self.resonateid, v.id) then
			table.insert(self.herolist, v)
		end
	end
	self.alllineid = {}
	for i,v in ipairs(g_player.lineups) do
		for j,k in ipairs(v[1].heroid) do
			if k > 0 and not table.indexOf(self.alllineid, k) then
				table.insert(self.alllineid, k)
			end
		end
	end
	table.sort(self.herolist, function(a, b)
		local ina = table.indexOf(self.alllineid, a.id)
		if ina == nil then
			ina = 0
		end
		local inb = table.indexOf(self.alllineid, b.id)
		if inb == nil then
			inb = 0
		end
		if ina ~= inb then
			return ina > inb
		end
		if a.lv ~= b.lv then
			return a.lv > b.lv
		end
		if a.star ~= b.star then
			return a.star > b.star
		end
		local racea = g_tab("TAB_Hero", a.configid, 'HeroRace')
		local raceb = g_tab("TAB_Hero", b.configid, 'HeroRace')
		if racea ~= raceb then
			return raceb > raceb
		end
		if a.configid ~= b.configid then
			return a.configid > b.configid
		end
	end)

	for i=1,7 do
		self:addTouchEventListenerWithType(self.nodes['Button_type_'..i], handler(self, self.drawHeroList))
	end
	if not g_racetype_seven_open() then
		self.nodes['Button_type_'..7]:hide()
	end
	self:drawHeroList(self.nodes.Button_type_6) 
end

function UIResonanceSelect:drawHeroList(sender)
	self.choosehero = nil
	local racetype = tonumber(string.split(sender:getName(), '_')[3])
	for i=1,7 do
		local index = tonumber(string.split(self.nodes['Button_type_'..i]:getName(), '_')[3])
		-- print('==index == racetype==', index == racetype, index , racetype)
		if index == racetype then
			g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):show()
		else
			g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):hide()
		end
	end
	local herodata = {}
	if racetype == 6 then
		herodata = self.herolist
	else
		for i,v in ipairs(self.herolist) do
			if g_tab("TAB_Hero", v.configid, 'HeroRace') == racetype then
				table.insert(herodata, v )
			end
		end
	end
	table.sort( herodata, function(a,b)
		if a.star ~= b.star then
			return a.star > b.star
		end
		return a.fight > b.fight
	end)
	if #herodata == 0 then
		self.nodes.Image_no_list:show()
	else
		self.nodes.Image_no_list:hide()
	end
	self:stopAllActions()
	self.nodes.ListView_goods:removeAllChildren()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_goods, -- 列表
	    num = 5, --每行多少列
	    datas = herodata, --所有数据
	    item = self.nodes.Panel_item_hero, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	-- g_createListViewItem(self, self.nodes.ListView_goods, 5, herodata, self.nodes.Panel_item_hero, handler(self, self.drawItem), #herodata)
end

function UIResonanceSelect:drawItem(Panel_item_hero)
	Panel_item_hero.item = G_ItemAll:icon({configid = Panel_item_hero.data.configid, netData = Panel_item_hero.data})
	Panel_item_hero:addChild(Panel_item_hero.item)
	if table.indexOf(self.resonateid, Panel_item_hero.data.id) ~= nil then
		Panel_item_hero.item:setLocked()
	else
		self:addTouchEventListenerWithType(Panel_item_hero, handler(self, self.chooseHero))
	end
end


function UIResonanceSelect:chooseHero(item)
	if self.choosehero and self.choosehero.item then
		self.choosehero.item:setSelect(false)
	end
	if self.choosehero == item then
		item.item:setSelect(false)
		self.choosehero = nil
	else
		item.item:setSelect(true)
		self.choosehero = item
	end
end

function UIResonanceSelect:sureFunc()
	if self.choosehero ~= nil then
		local reader = resonate_pb.MSG_RESONATE_ATTACHE_REQ()
		reader.configid = self._args.configid
		reader.heroid = self.choosehero.data.id
		-- print('------Fight:', HeroCache.getHeroInfo(self.choosehero.data.id).fight)
		--dump(HeroCache.getHeroInfo(self.choosehero.data.id))
		self.attachehero = table.clone(HeroCache.getHeroInfo(self.choosehero.data.id))
		self._args.rootui.baseherolv[1] = self.attachehero.lv
		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_ATTACHE_REQ, reader)
	else
		self:close()
	end
end

function UIResonanceSelect:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RESONATE_ATTACHE_RESP and reader.returncode == 0 then
		-- print('------Fight:', HeroCache.getHeroInfo(self.choosehero.data.id).fight)
		
		if self.attachehero.fight < HeroCache.getHeroInfo(self.choosehero.data.id).fight then
			g_openDlgWithName("UIFightUp",DlgManager._border,{self.attachehero.fight,HeroCache.getHeroInfo(self.choosehero.data.id).fight})
		end
		local attTypes = {
			18,
			19,
			20,
			21
		}
		for i,v in ipairs(attTypes) do
			local _now = HeroCache.getHeroAttValue(self.attachehero,v)
			local _next = HeroCache.getHeroAttValue(HeroCache.getHeroInfo(self.choosehero.data.id),v)
			if _next ~= _now then
				g_openDlgWithName("UIFightUpNum",nil,{lastHeroData = self.attachehero,newHeroData = HeroCache.getHeroInfo(self.choosehero.data.id)})
				break
			end
		end
		self:close()
	end
end

return UIResonanceSelect