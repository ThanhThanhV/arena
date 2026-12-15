local UIMazeLine = class("UIMazeLine",UIBase)

function UIMazeLine:onInit()
	self.csbPath = 'res/ccs/UIMazeLine.csb'
	self:createNode()

	self.hero = {0,0,0,0,0}
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_64.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self,self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_battle,handler(self,self.enterMaze))
	self:addTouchEventListenerWithType(self.nodes.Button_line,handler(self,self.setline))

	self.Button_types = {}
	for i=1,7 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectRaceTypeFunc))
		self.Button_types[i].raceType = i
		self.Button_types[i].Image_select = g_seekWidgetByName(self.Button_types[i],"Image_select")
	end
	if not g_racetype_seven_open() then
		self.Button_types[7]:hide()
	end
	self:selectRaceTypeFunc({raceType = 6})
	self:drawList()
end

function UIMazeLine:selectRaceTypeFunc(sender)
	if sender.raceType == self.selectRaceTypeHero then
		return
	end
	-- self.hero = {0,0,0,0,0}
	for i,v in ipairs(self.Button_types) do
		if sender.raceType == v.raceType then
			-- print("====",sender.raceType,v.raceType)
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	self.selectRaceTypeHero = sender.raceType
	self:chooseMazeLine()
end

function UIMazeLine:drawList( ... )
	self.nodes.ListView_line_hero:removeAllChildren()
	self:chooseMazeLine()

	g_createListViewItem(self,self.nodes.ListView_line_hero,5,self.hero,self.nodes.Panel_hero_show,handler(self,self.DrawMyLine),#self.hero)
end

function UIMazeLine:chooseMazeLine( ... )
	self:stopAllActions()
	self.nodes.ListView_hero:removeAllChildren()
	self.newHero = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		if self.selectRaceTypeHero == 6 then
			table.insert(self.newHero,v)
		else
			if g_tab("TAB_Hero",v.configid,"HeroRace") == self.selectRaceTypeHero then
				table.insert(self.newHero,v)
			end
		end
	end
	table.sort( self.newHero, function (a,b)
		return g_sort_table_max(a,b,{"fight","id"})
	end )

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_hero, -- 列表
	    num = 5, --每行多少列
	    datas = self.newHero, --所有数据
	    item = self.nodes.Panel_hero_show, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateDraw), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	-- g_createListViewItem(self,self.nodes.ListView_hero,5,self.newHero,self.nodes.Panel_hero_show,handler(self,self.updateDraw))
end

function UIMazeLine:updateDraw(item)
	local _root = item
	local data = item.data
	if not _root or not data then
		return
	end

	if _root.nitem then
	else
		local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		_root.nitem = nitem
		_root:addChild(nitem)
	end
	
	_root.data = data

	if self:ischoose(data) then
		_root.nitem:setSelect(true)
		print("======true")
	else
		-- print("false")
		_root.nitem:setSelect(false)
	end
	local fight = 0
	for i,v in ipairs(self.hero) do
		if v ~= 0 then
			fight = fight + v.fight
		end
	end
	self.nodes.Text_power:setString(fight)
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.choose))
end

function UIMazeLine:setSelect( id )
	for i,v in ipairs(self.nodes.ListView_hero.cells) do
		if v.data and v.data.id == id then
			self:updateDraw(v)
		end
	end
end

function UIMazeLine:DrawMyLine(item)
	if item.data == 0 then
		return
	end
	local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	
	Panel_hero:addChild(nitem)
	item.id = item.data.configid

	UIBase:addTouchEventListenerWithType(item, handler(self, self.moveOut))
end

function UIMazeLine:moveOut( sender )
	self:removeHeroId(sender.data)
	self:stopAllActions()
	self.nodes.ListView_line_hero:removeAllChildren()
	g_createListViewItem(self,self.nodes.ListView_line_hero,5,self.hero,self.nodes.Panel_hero_show,handler(self,self.DrawMyLine),#self.hero)
	self:setSelect(sender.data.id)
end

function UIMazeLine:setline()
	table.sort( self.newHero, function (a,b)
		return a.fight > b.fight or a.fight == b.fight and a.id > b.id
	end )

	self.hero = {0,0,0,0,0}
	for i , v in ipairs(self.newHero) do
		for k,m in ipairs(self.hero) do
			if m ~= 0 and m.configid == v.configid then
				break
			end
			if m == 0 then
				self.hero[k] = v
				break
			end
		end
	end
	
	self:drawList()
	if g_manager:find("UIGuildTask") then
		g_checkLearnTaskEnd(true)
	end	
end

function UIMazeLine:choose(sender)
	if self:ischoose(sender.data) then
		sender.nitem:setSelect(false)
		self:removeHeroId(sender.data)
		self:stopAllActions()
		self.nodes.ListView_line_hero:removeAllChildren()
		g_createListViewItem(self,self.nodes.ListView_line_hero,5,self.hero,self.nodes.Panel_hero_show,handler(self,self.DrawMyLine),#self.hero)
	else
		for i,v in ipairs(self.hero) do
			if v ~= 0 and v.configid == sender.data.configid then
				g_showTipsById(335)
				return
			end
		end
		if self:addHeroId(sender.data) then
			self:stopAllActions()
			self.nodes.ListView_line_hero:removeAllChildren()
			g_createListViewItem(self,self.nodes.ListView_line_hero,5,self.hero,self.nodes.Panel_hero_show,handler(self,self.DrawMyLine),#self.hero)
			-- dump(self.hero)
			self:setSelect(sender.data.id)
		else
			g_showTipsById(482)
		end
	end
end

function UIMazeLine:removeHeroId( data )
	for i,v in ipairs(self.hero) do
		if v ~= 0 and v.id == data.id then
			self.hero[i] = 0
			return
		end
	end
end

function UIMazeLine:addHeroId( data )
	for i,v in ipairs(self.hero) do
		if v == 0 then
			self.hero[i] = data
			return true
		end
	end
	return false
end

function UIMazeLine:ischoose(sdata)
	for i,v in ipairs(self.hero) do
 		if v ~= 0 and v.id == sdata.id then
			return true
		end
	end
end

function UIMazeLine:enterMaze(sender)
	local num = 0
	for i,v in ipairs(self.hero) do
		if v ~= 0 then
			num = num + 1
		end
	end

	if num == 0 then
		g_showTipsById(1557)
		return
	end
	if num < 5 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(1429),function ()
	       	local reader = maze_pb.MSG_MAZE_SETHERO_REQ()
			for i,v in ipairs(self.hero) do
				if v ~= 0 then
					reader.id:append(v.id)
				end
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SETHERO_REQ,reader)
	    end,nil,1)
	else
		local reader = maze_pb.MSG_MAZE_SETHERO_REQ()
		for i,v in ipairs(self.hero) do
			reader.id:append(v.id)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SETHERO_REQ,reader)
	end
end

function UIMazeLine:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_SETHERO_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
		end
	elseif msgId == msg_pb.MSGID_MAZE_OPEN_RESP then
		if reader.returncode == 0 then
			if #MazeCache.MazeData.herolist <= 0 then
			else
				self:close()
				g_openDlgWithName("UIMaze", DlgManager._ui)
			end
		end
	end
end

return UIMazeLine