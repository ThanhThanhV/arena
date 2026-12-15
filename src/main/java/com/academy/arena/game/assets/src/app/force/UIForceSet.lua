local UIForceSet = class("UIForceSet",UIBase)

function UIForceSet:initUI()
    self.csbPath = "UI/Prefabs/UIForceSet.prefab"
	self:createNode()
end

function UIForceSet:onInit()
	self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.selectPage = nil
    self.hero = self._args.hero
	local star = g_tab("TAB_GlobleValue",10466,"Value")
    self.herolist = {}
	for i, v in ipairs(HeroCache.heroInfo) do
		if  not orbmentCache.checkHaveHero(v.id) and v.star >= star   then
			v.heroInfo = g_tab('TAB_Hero',v.configid)
			table.insert(self.herolist, v)
		end
	end
	self.alllineid = {}
	for i,v in ipairs(g_player.lineups) do
		for j,k in ipairs(v[1].heroid) do
			k=tonumber(k)
			if k > 0 and not table.indexOf(self.alllineid, k)  then
				table.insert(self.alllineid, k)
			end
		end
	end
	table.sort(self.herolist , function(a, b)
		local ina = table.indexOf(self.alllineid, a.id)
		if ina == nil then
			ina = 0
		end
		local inb = table.indexOf(self.alllineid, b.id)
		if inb == nil then
			inb = 0
		end
		if a.fight ~= b.fight then
			return a.fight > b.fight
		end
		if a.star ~= b.star then
			return a.star > b.star
		end
	end)
	self.Button_set = g_seekWidgetByName(self._root,"Button_set",handler(self,self.sureFunc))
	self.Button_unload = g_seekWidgetByName(self._root,"Button_unload",handler(self,self.unload))
	self.Button_replace = g_seekWidgetByName(self._root,"Button_replace",handler(self,self.replace))
	g_gray(self.Button_set)
	g_gray(self.Button_replace)
	if self.hero and self.hero.value ~= 0 then
		local hero = HeroCache.getHeroInfo(self.hero.value)
		table.insert(self.herolist,1,hero)
		self.Button_set:hide()
		self.Button_unload:show()
		self.Button_replace:show()
	else
		self.Button_set:show()
		self.Button_unload:hide()
		self.Button_replace:hide()
	end
    for i=1,7 do
		self:addTouchEventListenerWithType(self.nodes['Button_type_'..i], handler(self, self.drawHeroList))
	end
	self:drawHeroList(self.nodes.Button_type_6) 
end

function UIForceSet:initListViewGoods()
	self.nodes.ListView_hero=self.nodes.ListView_hero
	self.nodes.ListView_hero:stopAllActions()
    self.nodes.ListView_hero:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_hero, -- 列表
        num = 5, --每行多少列
        datas = self.datas, --所有数据
        item = self.nodes.Panel_hero_all, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForceSet:drawHeroList(sender)
	self.choosehero = nil
	local racetype = tonumber(string.split(sender:getName(), '_')[3])
	for i=1,7 do
		local index = tonumber(string.split(self.nodes['Button_type_'..i]:getName(), '_')[3])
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
			if v.heroInfo.HeroRace == racetype then
				table.insert(herodata, v )
			end
		end
	end
	if #herodata == 0 then
		self.nodes.Image_no_hero:show()
	else
		self.nodes.Image_no_hero:hide()
	end
	self.datas = herodata
	self:initListViewGoods()
end

function UIForceSet:drawItem(item,data)
	local data = item.data
	local panel_hero = g_seekWidgetByName(item,"Panel_hero")
	local Image_mask_now = g_seekWidgetByName(item,"Image_mask_now"):hide()
	local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
	local nitem = G_ItemAll:icon({configid = data.configid, netData = data})
	panel_hero:removeAllChildren()
	panel_hero:addChild(nitem)
	if self.hero and self.hero.value == data.id  then
		Image_mask_now:show()
	else
		UIBase:addTouchEventListenerWithType(panel_hero, handler(self, function()
					self:chooseHero({item = nitem,data = data})
		end))
	end
end

function UIForceSet:chooseHero(item)
	if self.choosehero and self.choosehero.item then
		self.choosehero.item:setSelect(false)
	end
	if self.choosehero == item then
		item.item:setSelect(false)
		self.choosehero = nil
	else
		item.item:setSelect(true)
		self.choosehero= item
	end
	g_disGray(self.Button_set)
	g_disGray(self.Button_replace)
end

function UIForceSet:sureFunc()
	if self.choosehero ~= nil then
		local reader = orbment_pb.MSG_ORBMENT_MOUNTUP_REQ()
        reader.heroid = self.choosehero.data.id
        reader.configid = self._args.index
        reader.index = self._args.pos
        NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTUP_REQ,reader)
	else
		self:close()
	end
end

function UIForceSet:unload()
	self.isunload = true
	local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
    reader.heroid = self.hero.value
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
	
end

function UIForceSet:replace()
	if self.choosehero ~= nil then
		
		local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
		reader.heroid = self.hero.value
		NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)

		local reader = orbment_pb.MSG_ORBMENT_MOUNTUP_REQ()
        reader.heroid = self.choosehero.data.id
        reader.configid = self._args.index
        reader.index = self._args.pos
        NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTUP_REQ,reader)
	else
		self:close()
	end
end

function UIForceSet:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_MOUNTUP_RESP then
        if reader.returncode == 0 then
            self:close()
        end
	elseif msgid == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then
		if reader.returncode == 0 and self.isunload then
            self:close()
        end
    end
end

return UIForceSet