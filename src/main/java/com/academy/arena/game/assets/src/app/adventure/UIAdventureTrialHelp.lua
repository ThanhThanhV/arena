local UIAdventureTrialHelp = class('UIAdventureTrialHelp', UIBase)

function UIAdventureTrialHelp:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialHelp.csb'
	self:createNode()

	self.playertype = self._args.playertype
	self.leaseheroid = self._args.leaseheroid
	self.leaselist = self._args.leaselist
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }

    self:initUI()
    self:refReddot()

    self.maxpower = HeroCache.getFightMaxHero().fight
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_43.png",self)
    local reader = nfriend_pb.MSG_NFRIEND_LEASELIST_REQ()
	reader.playertype = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LEASELIST_REQ, reader)
end

function UIAdventureTrialHelp:refReddot()
	if self.leaseheroid == 0 then
		self:addReddot(self.__cname, self.nodes.Button_help, -5, -5, nil, 1, nil, nil, 'noinsert')
	else
		self:remReddot(self.nodes.Button_help)
	end
end

function UIAdventureTrialHelp:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.close))

	self.Text_assist = g_seekWidgetByName(self._root, 'Text_assist')
	self.Button_assist = g_seekWidgetByName(self._root, 'Button_assist', handler(self, self.uiTouchHandler), nil, 1.0)
	self.Panel_assist = g_seekWidgetByName(self._root, 'Panel_assist')
	g_seekWidgetByName(self._root, 'Text_assist_tips')
	self.ListView_assist = g_seekWidgetByName(self._root, 'ListView_assist')

	self.Text_help = g_seekWidgetByName(self._root, 'Text_help')
	self.Button_help = g_seekWidgetByName(self._root, 'Button_help', handler(self, self.uiTouchHandler), nil, 1.0)
	self.Panel_help = g_seekWidgetByName(self._root, 'Panel_help')
	g_seekWidgetByName(self._root, 'Text_select_des')
	g_seekWidgetByName(self._root, 'Text_help_tips')
	self.ListView_can_select = g_seekWidgetByName(self._root, 'ListView_can_select')

	self.Panel_hero = g_seekWidgetByName(self._root, 'Panel_hero')
	self.Image_type = g_seekWidgetByName(self._root, 'Image_type')
	self.Text_job = g_seekWidgetByName(self._root, 'Text_job')
	self.Text_name = g_seekWidgetByName(self._root, 'Text_name')
	self.Text_power = g_seekWidgetByName(self._root, 'Text_power')
	self.Text_dispatch = g_seekWidgetByName(self._root, 'Text_dispatch')

	self.Panel_hero_help = g_seekWidgetByName(self._root, 'Panel_hero_help')
	g_seekWidgetByName(self._root, 'Text_no_list_des')
	self.Image_no_list = g_seekWidgetByName(self._root, 'Image_no_list')
end

function UIAdventureTrialHelp:uiTouchHandler(sender)
	self:stopAllActions()
	self.item = nil
	self.operation = nil
	if sender == self.Button_assist then
		self.Button_help:setBright(true)
	 	self.Button_assist:setBright(false)
		self.Text_assist:setColor(cc.c3b(113,49,11 ))
		self.Text_help:setColor(cc.c3b(242,226,176 ))
		self.Panel_assist:show()
		self.Panel_help:hide()
		self:drawAssist()
	else
		self.Button_assist:setBright(true)
		self.Button_help:setBright(false)
		self.Text_help:setColor(cc.c3b(113,49,11 ))
		self.Text_assist:setColor(cc.c3b(242,226,176 ))
		self.Panel_assist:hide()
		self.Panel_help:show()
		self:drawHelp()
	end
end

-- 0点刷新
function UIAdventureTrialHelp:midnightRefresh()
	self.oneenter = nil
	local reader = nfriend_pb.MSG_NFRIEND_LEASELIST_REQ()
	reader.playertype = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LEASELIST_REQ, reader)
end

function UIAdventureTrialHelp:drawAssist() --支援我的 可随时替换
	if #self.leaselist == 0 then
		self.Image_no_list:show()
		self.ListView_assist:removeAllChildren()
	else
		self.Image_no_list:hide()
		self.ListView_assist:removeAllChildren()
		table.sort( self.leaselist, function(a,b)
			if a.used ~= b.used then
				return a.used > b.used
			end
			if a.power ~= b.power then
				return a.power > b.power
			end
		end )
		g_createListViewItem(self, self.ListView_assist, 1, self.leaselist, self.Panel_hero_help, handler(self, self.drawAssistItem), #self.leaselist, nil, nil, nil, nil, false, false)
	end
	
end

function UIAdventureTrialHelp:drawAssistItem(item)
	local Panel_hero = g_seekWidgetByName(item, 'Panel_hero')
	local Image_type = g_seekWidgetByName(item, 'Image_type')
	local Text_job = g_seekWidgetByName(item, 'Text_job')
	local Text_name = g_seekWidgetByName(item, 'Text_name') 
	local Text_power = g_seekWidgetByName(item, 'Text_power') 
	local Text_from_friend = g_seekWidgetByName(item, 'Text_from_friend') 
	local Button_cancels = g_seekWidgetByName(item, 'Button_cancels', handler(self, self.buttonCancels)) 
	Button_cancels.data = item.data
	Button_cancels.item = item
	local Button_select = g_seekWidgetByName(item, 'Button_select', handler(self, self.buttonCancels)) 
	Button_select.data = item.data
	Button_select.item = item
	local Text_cancels = g_seekWidgetByName(item, 'Text_cancels') 
	local Text_beyond = g_seekWidgetByName(item, 'Text_beyond') 
	item.Button_cancels = Button_cancels
	item.Button_select = Button_select

	local localData = g_tab('TAB_Hero', item.data.configid)
	local Item = G_ItemAll:icon({configid = item.data.configid, netData = {star = item.data.star, lv = item.data.level, skinid = item.data.skinid}})
	Panel_hero:addChild(Item)
	Image_type:loadTexture(self.raceImgs[localData.HeroRace],1)
	Text_name:setString(localData.s_Name)
	Text_job:setString('['..localData.s_HeroTypeShow..']')
	Text_power:setString(item.data.power)
	Text_from_friend:setString(g_getStrById(593)..item.data.name)

	if item.data.used == 1 then
		Button_cancels:show()
		Button_select:hide()
		Text_beyond:hide()
	else
		if self.maxpower * (1 + 0.20) < item.data.power then
			Button_cancels:hide()
			Button_select:hide()
			Text_beyond:show()
		else
			Button_cancels:hide()
			Button_select:show()
			Text_beyond:hide()
		end
	end
end

function UIAdventureTrialHelp:buttonCancels(sender)
	if sender.item.Button_cancels == sender then --取消选择
		self.item = sender.item
		local reader = nfriend_pb.MSG_NFRIEND_SELECT_LEASEHERO_REQ()
		reader.playertype = self.playertype
		reader.use = 0
		self.operation = 0
		reader.playerid = sender.data.roleid
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_SELECT_LEASEHERO_REQ, reader)
		g_showTipsById(1938)
	else
		self.item = sender.item
		local reader = nfriend_pb.MSG_NFRIEND_SELECT_LEASEHERO_REQ()
		reader.playertype = self.playertype
		reader.use = 1
		self.operation = 1
		reader.playerid = sender.data.roleid
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_SELECT_LEASEHERO_REQ, reader)

		for i,v in ipairs(self.leaselist) do
			if v.used == 1 then
				local reader = nfriend_pb.MSG_NFRIEND_SELECT_LEASEHERO_REQ()
				reader.playertype = self.playertype
				reader.use = 0
				reader.playerid = v.roleid
				NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_SELECT_LEASEHERO_REQ, reader)
				break
			end
		end

		g_showTipsById(1937)
	end
end

function UIAdventureTrialHelp:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_NFRIEND_LEASELIST_RESP and reader.returncode == 0 then
		self.playertype = reader.playertype
		self.leaseheroid = reader.leaseheroid
		self.leaselist = reader.leaselist
		if not self.oneenter then
			self.oneenter = true
			self:uiTouchHandler(self.Button_assist)
		elseif not self.Button_assist:isBright() then
			self:uiTouchHandler(self.Button_assist)
		end
		self:refReddot()
		printLog(reader)

	elseif msgId == msg_pb.MSGID_NFRIEND_SELECT_LEASEHERO_RESP and reader.returncode == 0 then
		-- if self.item ~= nil and self.operation ~= nil then
			-- if self.operation == 0 then
			-- 	self.item.data.used = 1
			-- 	self.item.Button_cancels:hide()
			-- 	self.item.Button_select:show()
			-- else
			-- 	self.item.data.used = 0
			-- 	self.item.Button_cancels:show()
			-- 	self.item.Button_select:hide()
			-- end
			-- print('183')
			-- printLog(reader)
		-- 	for i,v in ipairs(AdventureCache.leasereader.leaselist) do
		-- 		if v.heroid == reader.playerid then
		-- 			if self.operation == 0 then
		-- 				v.used = 0
		-- 			else
		-- 				v.used = 1
		-- 			end
		-- 		else
		-- 			v.used = 0
		-- 		end
		-- 	end
		-- 	-- print('196')
		-- 	-- printLog(AdventureCache.leasereader.leaselist)
		-- 	self.leaselist = AdventureCache.leasereader.leaselist
		-- -- end
		-- print('200')
		-- printLog(self.leaselist)
		-- self:uiTouchHandler(self.Button_assist)

	elseif msgId == msg_pb.MSGID_NFRIEND_SETLEASELIST_RESP and reader.returncode == 0 then 
		if self.item then
			self.item.Button_cancels:show()
			self.item.Button_select:hide()
			self.leaseheroid = self.item.data.id
			AdventureCache.setleaseid = self.leaseheroid
			if g_manager:find('UIAdventureTrial') then
				g_manager:find('UIAdventureTrial'):refReddot()
			end

			local leasehero = nil
			local Panel_my_hero_go = g_seekWidgetByName(self._root, 'Panel_my_hero_go')
			for i,v in ipairs(HeroCache.heroInfo) do
				if v.id == self.leaseheroid then
					leasehero = v
					break
				end
			end
			if leasehero == nil then
				Panel_my_hero_go:hide()
			else
				Panel_my_hero_go:show()
				local localData = g_tab('TAB_Hero', leasehero.configid)
				local Item = G_ItemAll:icon({configid = leasehero.configid, netData = {star = leasehero.star, lv = leasehero.lv}})
				Item:setScale(1)
				g_seekWidgetByName(Panel_my_hero_go, 'Panel_hero'):removeAllChildren()
				g_seekWidgetByName(Panel_my_hero_go, 'Panel_hero'):addChild(Item)
				g_seekWidgetByName(Panel_my_hero_go, 'Image_type'):loadTexture(self.raceImgs[localData.HeroRace],1)
				g_seekWidgetByName(Panel_my_hero_go, 'Text_name'):setString(localData.s_Name)
				g_seekWidgetByName(Panel_my_hero_go, 'Text_job'):setString('['..localData.s_HeroTypeShow..']')
				g_seekWidgetByName(Panel_my_hero_go, 'Text_power'):setString(leasehero.fight)
			end

			if reader.award and #reader.award > 0 then
				-- g_openDlgWithName("UIReward", nil, reader.award)
				for i,v in ipairs(reader.award) do
					local goods = g_tab("TAB_Item",v.configid)
					local str
					if v.configid == 8001 then
						str = string.format(g_getStrById(1647),v.count)
					else
						str = string.format(g_getStrById(1646),goods.s_Name,v.count)
					end
					-- print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-材料",str)
					g_openDlgWithName("UITipsList"):addMsg(str,nil,0)
				end
			end
			self:uiTouchHandler(self.Button_help)
			self:refReddot()
		end
	end
end

function UIAdventureTrialHelp:update()
	-- if self.ListView_can_select then
	-- 	local innerSize = self.ListView_can_select:getInnerContainerSize()
 --        local listviewSize = self.ListView_can_select:getContentSize()
 --        local direct = self.ListView_can_select:getDirection()
 --        local posY = self.ListView_can_select:getInnerContainer():getPositionY()
 --        if posY ~= self.ListView_can_select.posY then
	--         for i,item in ipairs(self.ListView_can_select:getItems()) do
	--             local itemSize = item:getContentSize()
	--             local itemPosY = item:getPositionY()
	--             -- aa = bb +cc 
	--             if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
	--                 item:reload()
	--             else
	--                 item:unload()
	--             end
	--         end
	--         self.ListView_can_select.posY = self.ListView_can_select:getInnerContainer():getPositionY()
 --        end
 --    end
end

function UIAdventureTrialHelp:drawHelp()  --我的支援
	local leasehero = nil
	local Panel_my_hero_go = g_seekWidgetByName(self._root, 'Panel_my_hero_go')
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.id == self.leaseheroid then
			leasehero = v
			break
		end
	end
	if leasehero == nil then
		Panel_my_hero_go:hide()
	else
		Panel_my_hero_go:show()
		Panel_my_hero_go.data = leasehero
		UIBase:addTouchEventListenerWithType(Panel_my_hero_go, handler(self, self.showDetails))
		local localData = g_tab('TAB_Hero', leasehero.configid)
		local Item = G_ItemAll:icon({configid = leasehero.configid, netData = leasehero})
		Item:setScale(1)
		g_seekWidgetByName(Panel_my_hero_go, 'Panel_hero'):removeAllChildren()
		g_seekWidgetByName(Panel_my_hero_go, 'Panel_hero'):addChild(Item)
		g_seekWidgetByName(Panel_my_hero_go, 'Image_type'):loadTexture(self.raceImgs[localData.HeroRace],1)
		g_seekWidgetByName(Panel_my_hero_go, 'Text_name'):setString(localData.s_Name)
		g_seekWidgetByName(Panel_my_hero_go, 'Text_job'):setString('['..localData.s_HeroTypeShow..']')
		g_seekWidgetByName(Panel_my_hero_go, 'Text_power'):setString(leasehero.fight)
	end

	local cacheinfo = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.id ~= self.leaseheroid then
			table.insert(cacheinfo, v)
		end
	end
	table.sort(cacheinfo, function (a, b)
		if a.fight ~= b.fight then
			return a.fight > b.fight
		end
	end)
	self.ListView_can_select:removeAllChildren()
	if #cacheinfo > 0 then
		self.Image_no_list:hide()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_can_select, -- 列表
		    num = 1, --每行多少列
		    datas = cacheinfo, --所有数据
		    item = self.Panel_hero_help, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawHelpItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #cacheinfo, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
		-- g_createListViewItem(self, self.ListView_can_select, 1, cacheinfo, self.Panel_hero_help, handler(self, self.drawHelpItem), #cacheinfo, nil, nil, nil, nil, false, false)
		-- for i,v in ipairs(cacheinfo) do
		-- 	local item = ListCell:create(self.Panel_hero_help, v, i, 5, handler(self,self.drawHelpItem))
		-- 	self.ListView_can_select:pushBackCustomItem(item)
		-- end
	elseif #HeroCache.heroInfo > 0 then
		self.Image_no_list:hide()
	else
		self.Image_no_list:show()
	end
end

function UIAdventureTrialHelp:drawHelpItem(item)
	local Panel_hero = g_seekWidgetByName(item, 'Panel_hero')
	local Image_type = g_seekWidgetByName(item, 'Image_type')
	local Text_job = g_seekWidgetByName(item, 'Text_job')
	local Text_name = g_seekWidgetByName(item, 'Text_name') 
	local Text_power = g_seekWidgetByName(item, 'Text_power') 
	local Text_from_friend = g_seekWidgetByName(item, 'Text_from_friend') 
	local Button_cancels = g_seekWidgetByName(item, 'Button_cancels', handler(self, self.buttonChoose)) 
	Button_cancels.data = item.data
	Button_cancels.item = item
	local Button_select = g_seekWidgetByName(item, 'Button_select', handler(self, self.buttonChoose)) 
	Button_select.data = item.data
	Button_select.item = item
	local Text_cancels = g_seekWidgetByName(item, 'Text_cancels') 
	local Text_beyond = g_seekWidgetByName(item, 'Text_beyond') 
	item.Button_cancels = Button_cancels
	item.Button_select = Button_select

	local localData = g_tab('TAB_Hero', item.data.configid)
	local Item = G_ItemAll:icon({configid = item.data.configid, netData = item.data})
	Item:setScale(1)
	Panel_hero:addChild(Item)
	Panel_hero.data = item.data
	UIBase:addTouchEventListenerWithType(Panel_hero, handler(self, self.showDetails))
	Image_type:loadTexture(self.raceImgs[localData.HeroRace],1)
	Text_name:setString(localData.s_Name)
	Text_job:setString('['..localData.s_HeroTypeShow..']')
	Text_power:setString(item.data.fight)
	Text_from_friend:setString('')
	Text_beyond:hide()

	if item.data.id == self.leaseheroid then 
		Button_cancels:show()
		Button_select:hide()
	else
		Button_cancels:hide()
		Button_select:show()
	end
end

function UIAdventureTrialHelp:showDetails(sender)
	if g_is_ios_check then
	else
		g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
	end
end

function UIAdventureTrialHelp:buttonChoose(sender)
	if self.leaseheroid == 0 then
		self.item = sender.item
		local reader = nfriend_pb.MSG_NFRIEND_SETLEASELIST_REQ()
		reader.playertype = self.playertype
		reader.heroid = sender.data.id
		NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_SETLEASELIST_REQ, reader)
	else
		g_showTipsById(722)
	end
end

return UIAdventureTrialHelp
