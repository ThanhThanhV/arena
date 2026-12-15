local UIActivityHeroCost = class("UIActivityHeroCost",ActBase)

function UIActivityHeroCost:uiInit()
	self.csbPath = "res/ccs/UIActivityHeroCost.csb"
	self:createNode()
	self.data = self._args.data
	self.selectIndex = self._args.selectIndex
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_choose",handler(self,self.sure))
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Panel_shards  = g_seekWidgetByName(self._root,"Panel_shards")
	self.Text_select_num = g_seekWidgetByName(self._root,"Text_select_num")
end

function UIActivityHeroCost:drawUI()
	self.Heros = {}
	local canSelectHero = {}
	for i,v in ipairs(self.data) do
		if v.condition[3] == self.data[self.selectIndex].condition[3] then
			canSelectHero[v.index] = v.condition[1]
		end
	end
	for i,v in ipairs(HeroCache.heroInfo) do
		if table.indexOf(canSelectHero,v.configid) and v.star >= self.data[self.selectIndex].condition[2] then
			v.selectIndex = table.indexOf(canSelectHero,v.configid)
			table.insert(self.Heros,v)
		end
	end
	table.sort(self.Heros , function(a,b)
		return a.fight > b.fight
	end )
	self.ListView_hero:stopAllActions()
	self.ListView_hero:removeAllChildren()
	self.selectHero = {}
	self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1)
	local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_hero, -- 列表
        num = 5, --每行多少列
        datas = self.Heros, --所有数据
        dieSure = 0,
        item = self.Panel_shards, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.Heros, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #self.Heros -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIActivityHeroCost:updateItem(item)
	local heroData = item.data
	local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem",handler(self,self.touchHero))
    Panel_heroitem.data = item.data
    Panel_heroitem.selectIndex = item.data.selectIndex
    Panel_heroitem.index = item.index
	local Image_addbg = g_seekWidgetByName(item,"Image_addbg"):hide()
	local Button_add = g_seekWidgetByName(item,"Button_add"):hide()
	local Text_heroname = g_seekWidgetByName(item,"Text_heroname")
	Text_heroname:setString(g_tab("TAB_Hero",heroData.configid,"s_Name"))
	local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
	Panel_heroitem.nitem = nitem
	Panel_heroitem:addChild(nitem)
	if self._args.selectHeroData and self._args.selectHeroData.id == heroData.id then
		g_seekWidgetByName(nitem,"Image_selected"):show()
		self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
		self.selectHero.nitem = nitem 
		self.selectHero.data = item.data 
		self.selectHero.selectIndex = item.data.selectIndex 
		self.selectHero.index = item.index 
	end
	if self.selectHero.data and self.selectHero.data.id == heroData.id then
		g_seekWidgetByName(nitem,"Image_selected"):show()
		self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
		self.selectHero.nitem = nitem 
		self.selectHero.data = item.data 
		self.selectHero.selectIndex = item.data.selectIndex 
		self.selectHero.index = item.index 
	end
	if UISureAgainUnloads:GcheckSureAgain({item.data.id}) then
		g_seekWidgetByName(nitem,"Image_lock_0"):show()
	else
		g_seekWidgetByName(nitem,"Image_lock_0"):hide()
    end
end

function UIActivityHeroCost:touchHero(sender)
	local func = function()
		g_seekWidgetByName(sender.nitem,"Image_lock_0"):hide()
	end
	if UISureAgainUnloads:GcheckSureAgain({sender.data.id}) then
        g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
            g_showListTips(1660)
            func()
        end})
		return
    end
	if self.selectHero.data and self.selectHero.data.id  then
		if self.selectHero.data.id == sender.data.id then
			self.selectHero = {}
			self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1)
			g_seekWidgetByName(sender.nitem,"Image_selected"):hide()
		else
			self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
			if self.ListView_hero.cells[self.selectHero.index] ~= "nil" then
				dump(g_seekWidgetByName(self.selectHero.nitem,"Image_selected"))
				g_seekWidgetByName(self.selectHero.nitem,"Image_selected"):hide()
			end
			self.selectHero.nitem = sender.nitem
			self.selectHero.data = sender.data
			self.selectHero.index = sender.index
			g_seekWidgetByName(sender.nitem,"Image_selected"):show()
		end
	else
		self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
		self.selectHero.nitem = sender.nitem
		self.selectHero.data = sender.data
		self.selectHero.index = sender.index
		g_seekWidgetByName(sender.nitem,"Image_selected"):show()
	end
end

function UIActivityHeroCost:sure()
	if self.selectHero and self.selectHero.data then
	else
		return
	end
	local data = self:checkCondition(self.selectHero)
	local isUnhero = false
	for i,v in ipairs(data) do
		if v == 0 then
			isUnhero = true
			break
		end
	end
	if isUnhero then
		-- g_showItemTips()
		g_openDlgWithName("UIActivityHeroinform",nil,{selectIndex = self.selectIndex,heroData = self.selectHero.data,UnDevelop = data,aviewbase =self._args.aviewbase})
		-- g_showTipsById(4454)
		return
	end
	if g_manager:find("UIActivityHeroChange") then
		g_manager:find("UIActivityHeroChange"):DrawSelectHero(self.selectHero.data.selectIndex,self.selectHero.data)
	end
	self:close()
end

function UIActivityHeroCost:onMessage(msgid,reader) 
	if msgid == msg_pb.MSGID_RESONATE_DEATTACH_RESP and reader.returncode == 0 then
		self:drawUI()
	elseif msgid == msg_pb.MSGID_RESONATE_EXTENDSDOWN_RESP and reader.returncode == 0 then
		self:drawUI()
	end
end

function UIActivityHeroCost:checkCondition(sender)
	local heroData = sender.data
	local data = {1,1,1,1,1,1,1,1,1,1}
	--等级检测
	if heroData.lv > 1 then
		print("等级未重置")
		data[1] = 0
	end
	--共鸣塔检测
	for i,v in ipairs(ResonanceCache.resonate) do
		if v.heroid == heroData.id then
			print("共鸣塔存在该英雄")
			data[2] = 0

		end
	end
	--装备检测
	for i,v in ipairs(heroData.equip_hole) do
		if v ~= 0 then
			print("装备未重置")
			data[3] = 0

		end
	end
	--印记检测
	for i,v in ipairs(heroData.rune_hole) do
		if v > 0 then
			print("印记未重置")
			data[4] = 0
		end
	end
	--塔罗牌检测
	if heroData.totemid > 0 then
		print("塔罗牌未重置")
		data[5] = 0
	end 
	--宝具检测
	for i,v in ipairs(heroData.treasure_hole) do
		if v ~= 0 then
			print("宝具未重置")
			data[6] = 0

		end
	end
	--专属检测
	if heroData.exclusive_id ~= 0 then
		print("专属未重置")
		data[7] = 0
	end
	--替身检测
	if heroData.stand_id ~= 0 then
		print("替身未重置")
		data[8] = 0
	end
	--天赋检测
	for i,v in ipairs(heroData.learn_skill) do
		if v > 0 then
			print("天赋未重置")
			data[9] = 0

		end
	end
	--附灵检测
	for i,v in ipairs(heroData.soul_hole) do
		if v > -1 then
			print("附灵未重置")
			data[10] = 0

		end
	end

	return data
end

return UIActivityHeroCost