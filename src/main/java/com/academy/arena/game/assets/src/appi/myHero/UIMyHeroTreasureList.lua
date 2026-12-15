local UIMyHeroTreasureList = class('UIMyHeroTreasureList', UIBase)

function UIMyHeroTreasureList:onInit()
	self.csbPath = 'res/ccs/UIMyHeroTreasureList.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_131.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	TreasureCache.setSchemeAvailability()
	self.listContentSize = cc.p(self.nodes.ListView_equip:getContentSize().width, self.nodes.ListView_equip:getContentSize().height)
	self.trelist = {}
	self.tredata = self._args.tredata
	self.position = self._args.position
	self.heroid = self._args.heroid
	self.scheme = self._args.scheme
	dump(self.position)
	if not self.position and self.tredata then
		self.position = g_tab("TAB_Treasure", self.tredata.configid, 'Position')
	end
	if not self.heroid and self.tredata then
		self.heroid = self.tredata.heroid
	end
	for i,v in ipairs(ItemCache.itemInfo) do
		if g_tab("TAB_Item", v.configid, 'ButtonType') == 6 and g_tab("TAB_Treasure", v.configid, 'Position') == self.position then
			if not self.tredata or v.id ~= self.tredata.id then
				if self.scheme then
					table.insert(self.trelist, v)
				elseif v.heroid == 0 then
					table.insert(self.trelist, v)
				end
			end
		end
	end
	table.sort(self.trelist, function(a, b)
		local treaa = g_tab("TAB_Treasure", a.configid)
		local treab = g_tab("TAB_Treasure", b.configid)
		if treaa.Grade ~= treab.Grade then
			return treaa.Grade > treab.Grade
		end
		if treaa.Star ~= treab.Star then
			return treaa.Star > treab.Star
		end
		if treaa.Type ~= treab.Type then
			return treaa.Type > treab.Type
		end
	end)
	if #self.trelist > 0 then
		self.nodes.Image_no_list:hide()
		self:drawList()
	else
		self.nodes.Image_no_list:show()
	end
end

function UIMyHeroTreasureList:drawList()
	self:stopAllActions()
	self.nodes.ListView_equip:removeAllChildren()
	self.nodes.Panel_now_equip:removeAllChildren()
	dump(self.position)
	dump(self.tredata)
	dump(#self.trelist)
	if self.tredata then
		self.nodes.Panel_now_equip:show()
		local Panel_rune = self.nodes.Panel_rune:clone()
		Panel_rune:setPosition(cc.p(0, 0))
		Panel_rune.data = self.tredata
		self:updateItem(Panel_rune)
		self.nodes.Panel_now_equip:addChild(Panel_rune)
		self.nodes.ListView_equip:setContentSize(self.listContentSize.x, self.listContentSize.y - self.nodes.Panel_now_equip:getContentSize().height)
	else
		self.nodes.Panel_now_equip:hide()
		self.nodes.ListView_equip:setContentSize(self.listContentSize.x, self.listContentSize.y)
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_equip, -- 列表
	    num = 1, --每行多少列
	    datas = self.trelist, --所有数据
	    item = self.nodes.Panel_rune, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.trelist, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIMyHeroTreasureList:updateItem(panel)
	local Panel_treasure_item = g_seekWidgetByName(panel, 'Panel_treasure_item')
	Panel_treasure_item:addChild(G_ItemAll:icon({configid = panel.data.configid, netData = panel.data}))
	g_showItemTips(Panel_treasure_item, {configid = panel.data.configid, netData = panel.data})
	local Text_name = g_seekWidgetByName(panel, 'Text_name')
	g_setBaoWuName(Text_name, panel.data.configid)
	Text_name:setColor(g_convertColor('#'..g_tab("TAB_Color", g_tab("TAB_Item", panel.data.configid, 'Quality') + 1, 's_Color')))
	local Image_light = g_seekWidgetByName(panel, 'Image_light')
	local Text_project = g_seekWidgetByName(panel, 'Text_project')
	Text_project:setString('')
	local Scheme
	for i,v in ipairs(TreasureCache.schemelist) do
		if table.indexOf(v.itemid, panel.data.id) then
			Scheme = v
			Text_project:setString(string.format(g_getStrById(2824), v.name))
			break
		end
	end
	local Button_off = g_seekWidgetByName(panel, 'Button_off', handler(self, self.touchHandler))
	Button_off.off = true
	Button_off.data = panel.data
	local Button_dress = g_seekWidgetByName(panel, 'Button_dress', handler(self, self.touchHandler))
	Button_dress.data = panel.data
	Button_dress.Scheme = Scheme
	if self.scheme then
		if self.tredata and self.tredata.id == panel.data.id then
			Button_off:show()
			Image_light:show()
			Button_dress:hide()
		else
			Image_light:hide()
			Button_off:hide()
			Button_dress:show()
			g_seekWidgetByName(Button_dress, 'Text_dress'):setString(g_getStrById(580))
		end
	else
		if panel.data.heroid ~= 0 then
			Button_off:show()
			Image_light:show()
			Button_dress:hide()
		else
			Image_light:hide()
			Button_off:hide()
			Button_dress:show()
		end
	end
	local ListView_base = g_seekWidgetByName(panel, 'ListView_base')
	ListView_base:pushBackCustomItem(self:drawAttrItem(self.nodes.Panel_skill:clone(), g_tab('TAB_Treasure', panel.data.configid, 'u_BaseAtt')))
	local ListView_random = g_seekWidgetByName(panel, 'ListView_random')
	local Text_nodata = g_seekWidgetByName(panel, 'Text_nodata')
	if #panel.data.prop > 0 then
		Text_nodata:hide()
		for i,v in ipairs(panel.data.prop) do
			if v.id then
				local atype = g_tab('TAB_TreasureRandomAtt', v.id).AttType
				local attrs = {atype, v.value}
				ListView_random:pushBackCustomItem(self:drawAttrItem(self.nodes.Panel_skill:clone(), attrs))
			end
		end
	else
		Text_nodata:show()
	end
end

function UIMyHeroTreasureList:drawAttrItem(panel, data)
	local Image_attribute = g_seekWidgetByName(panel, 'Image_attribute')
	local Text_data_head = g_seekWidgetByName(panel, 'Text_data_head')
	local Text_data = g_seekWidgetByName(panel, 'Text_data')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",data[1],"Icon")..".png",self)
	Text_data_head:setString(g_tab("TAB_Attribute",data[1],"s_Describe"))
	if g_tab("TAB_Attribute",data[1],"Percent") == 2 then
		Text_data:setString((data[2]/100).."%")
	else
		Text_data:setString(data[2])
	end
	return panel
end

function UIMyHeroTreasureList:touchHandler(sender)
	if self._args.scheme then
		if sender.Scheme then
			local tre_remind_else = GameUserDefault.getString('tre_remind_'..g_player.id)
			if tre_remind_else == 'true' then
				local replace = {}
				replace.schme = sender.Scheme
				replace.itemid = sender.data.id
				local replaceSchme = {replace}
				for i,v in ipairs(replaceSchme) do
					local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
					reader.configid = v.schme.configid
					for j,k in ipairs(v.schme.itemid) do
						local cid
						if k == v.itemid then
							cid = 0
						else
							cid = k
						end
						reader.treasureid:append(cid)
						replaceSchme[i].schme.itemid[j] = cid --同套多次保存
					end
					NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
				end
				local tres_hole = table.clone(self._args.scheme.itemid)
				local postion = g_tab('TAB_Treasure', ItemCache.getItemInfo(sender.data.id).configid, 'Position')
				tres_hole[postion] = sender.data.id
				local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
				reader.configid = self._args.scheme.configid
				for i,v in ipairs(tres_hole) do
					reader.treasureid:append(v)
				end
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
			else
				local replace = {}
				replace.schme = sender.Scheme
				replace.itemid = sender.data.id
				local tres_hole = table.clone(self._args.scheme.itemid)
				local postion = g_tab('TAB_Treasure', ItemCache.getItemInfo(sender.data.id).configid, 'Position')
				tres_hole[postion] = sender.data.id
				g_openDlgWithName('UIMyHeroTreasureRemind', nil, {scheme = self._args.scheme, treasure = tres_hole, replaceSchme = {replace}})
			end
		else
			local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
			reader.configid = self._args.scheme.configid
			for i,v in ipairs(TreasureCache.schemelist) do
				if v.configid == self._args.scheme.configid then
					for j,k in ipairs(v.itemid) do
						if j == self.position then
							if sender.off then
								reader.treasureid:append(0)
							else
								reader.treasureid:append(sender.data.id)
							end
						else
							reader.treasureid:append(k)
						end
					end 
				end
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
		end
	else
		if sender.off then
			local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
			reader.heroid = sender.data.heroid
			reader.index = g_tab("TAB_Treasure", sender.data.configid, 'Position')
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
		else
			local reader = hero_pb.MSG_HERO_ATTACH_TREASURE_REQ()
			reader.heroid = self.heroid
			reader.itemid = sender.data.id
			reader.index = g_tab("TAB_Treasure", sender.data.configid, 'Position')
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTACH_TREASURE_REQ, reader)
		end
	end
	self:close()
end

return UIMyHeroTreasureList