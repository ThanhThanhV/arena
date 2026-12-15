local UITreasureMixChoose = class('UITreasureMixChoose', UIBase)

function UITreasureMixChoose:onInit()
	self.csbPath = 'res/ccs/UITreasureMixChoose.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_152.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.suitSure))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.suitSure))
	self.trelist = {}
	self.trelist[0] = {}
	for i,v in ipairs(ItemCache.itemInfo) do
		if v.heroid == 0 and g_tab("TAB_Item", v.configid, 'ButtonType') == 6 and #g_tab("TAB_Treasure", v.configid, 'u_Synthesis') > 0 then
			local tre = g_tab('TAB_Treasure', v.configid)
			if not self.trelist[tre.Type] then
				self.trelist[tre.Type] = {}
			end
			table.insert(self.trelist[tre.Type], v)
			table.insert(self.trelist[0], v)
		end
	end
	for i,v in pairs(self.trelist) do
		table.sort(v, function(a, b)
			local tra = g_tab("TAB_Treasure", a.configid)
			local trb = g_tab("TAB_Treasure", b.configid)
			if tra.Type ~= trb.Type then
				return tra.Type < trb.Type
			end
			if tra.Grade ~= trb.Grade then
				return tra.Grade < trb.Grade
			end
			if tra.Star ~= trb.Star then
				return tra.Star < trb.Star
			end
			if tra.Position ~= trb.Position then
				return tra.Position < trb.Position
			end
		end)
	end
	for i=0,12 do
		local Panel_star_level = self.nodes.Panel_star_level:clone()
		local Text_week = g_seekWidgetByName(Panel_star_level, 'Text_week')
		local Button_week = g_seekWidgetByName(Panel_star_level, 'Button_week')
		if i == 0 then
			Text_week:setString(g_getStrById(984))
		else
			Text_week:setString(g_getStrById(2630 + i - 1)..g_getStrById(2776))
		end
		Button_week.type = i
		self:addTouchEventListenerWithType(Button_week, handler(self, self.changeTreasure))
		self.nodes.ListView_star_level:pushBackCustomItem(Panel_star_level)
	end
	self:changeTreasure({type = 0})
	self.nodes.Text_tips:setString(string.format(g_getStrById(349), #self._args.selectTre, 3))
	dump(self._args.selectTre)
end

function UITreasureMixChoose:changeTreasure(sender)
	self.selectType = sender.type
	self:updatePageBtns()
	self:drawList()
end

function UITreasureMixChoose:updatePageBtns(sender)
	for i,v in ipairs(self.nodes.ListView_star_level:getItems()) do
		local Button_week = g_seekWidgetByName(v, 'Button_week')
		local Text_week = g_seekWidgetByName(v, 'Text_week')
		if Button_week.type == self.selectType then
            Button_week:setBright(false)
            Text_week:setColor(cc.c3b(113,49,11 ))
        else
            Button_week:setBright(true)
            Text_week:setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UITreasureMixChoose:drawList()
	self.nodes.ListView_commodity:stopAllActions()
	self.nodes.ListView_commodity.cells = {}
	self.nodes.ListView_commodity:removeAllChildren()
	if self.trelist[self.selectType] and #self.trelist[self.selectType] > 0 then
		self.nodes.Image_no_list:hide()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_commodity, -- 列表
		    num = 5, --每行多少列
		    datas = self.trelist[self.selectType], --所有数据
		    item = self.nodes.Panel_content, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.trelist[self.selectType], --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 30 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	else
		self.nodes.Image_no_list:show()
	end
end

function UITreasureMixChoose:updateItem(panel)
	local Panel_item = g_seekWidgetByName(panel, 'Panel_item')
	Panel_item:addChild(G_ItemAll:icon({configid = panel.data.configid}))
	g_showItemTips(Panel_item, {configid = panel.data.configid, netData = panel.data})
	local CheckBox_1 = g_seekWidgetByName(panel, 'CheckBox_1', handler(self,self.chooseTre))
	CheckBox_1.data = panel.data
	panel.CheckBox_1 = CheckBox_1
	for i,v in ipairs(self._args.selectTre) do
		if v.id == panel.data.id then
			CheckBox_1.isSelect = true
			break
		end
	end
end

function UITreasureMixChoose:chooseTre(sender)
	dump(#self._args.selectTre)
	dump(sender.isSelect)
	if sender.isSelect then
		for i,v in ipairs(self._args.selectTre) do
			print(v.id , sender.data.id)
			if v.id == sender.data.id then
				table.remove(self._args.selectTre, i)
				sender.isSelect = false
				-- sender:setSelected(false)
				break
			end
		end
	else
		if #self._args.selectTre > 0 then
			local base = g_tab('TAB_Treasure', self._args.selectTre[1].configid)
			local add = g_tab('TAB_Treasure', sender.data.configid)
			if base.Type ~= add.Type or base.Grade ~= add.Grade or base.Star ~= add.Star or base.Position ~= add.Position then
				-- sender:setSelected(false)
				sender.isSelect = false
				return g_showTipsById(2649) --同类型
			end 
		end
		if #self._args.selectTre < 3 then
			-- sender:setSelected(true)
			sender.isSelect = true
			table.insert(self._args.selectTre, sender.data)
		else
			-- sender:setSelected(false)
			sender.isSelect = false
			g_showTipsById(2648)
		end
	end
	self.nodes.Text_tips:setString(string.format(g_getStrById(349), #self._args.selectTre, 3))
	dump(sender.isSelect)
	dump(#self._args.selectTre)
end

function UITreasureMixChoose:update()
	for i,v in ipairs(self.nodes.ListView_commodity.cells) do
		if v and v ~= 'nil' and v.CheckBox_1 then
			if v.CheckBox_1.isSelect then
				v.CheckBox_1:setSelected(true)
			else
				v.CheckBox_1:setSelected(false)
			end
		end
	end
end

function UITreasureMixChoose:suitSure(sender)
	dump(self._args.selectTre)
	self._args.callBack()
	self:close()
end

return UITreasureMixChoose