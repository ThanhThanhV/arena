local UITreasureChoose = class('UITreasureChoose', UIBase)

function UITreasureChoose:onInit()
	self.csbPath = 'res/ccs/UITreasureChoose.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_150.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.trelist = {}
	self.baseTreas = g_tab('TAB_Treasure', self._args.tredata.configid)
	local baseGrade = g_tab("TAB_TreasureRule", 1, 'ExchangeGrade')
	for i,v in ipairs(g_tabSrc("TAB_Treasure")) do
		if v.Grade >= baseGrade and v.Star == self.baseTreas.Star then
			if v.id ~= self._args.tredata.configid then
				if not self.trelist[v.Position] then
					self.trelist[v.Position] = {}
				end
				table.insert(self.trelist[v.Position], v)
			end
		end
	end
	for i,v in ipairs(self.trelist) do
		table.sort(v, function(a, b)
			if a.Type ~= b.Type then
				return a.Type > b.Type
			end
			if a.Star ~= b.Star then
				return a.Star > b.Star
			end
			local qa = g_tab("TAB_Item", a.id, 'Quality')
			local qb = g_tab("TAB_Item", b.id, 'Quality')
			if qa ~= qb then
				return qa > qb
			end
		end)
	end
	local defType
	for i,v in pairs(self.trelist) do
		local Panel_star_level = self.nodes.Panel_star_level:clone()
		local Text_week = g_seekWidgetByName(Panel_star_level, 'Text_week')
		local Button_week = g_seekWidgetByName(Panel_star_level, 'Button_week')
		Text_week:setString(g_getStrById(2642 + i - 1))
		Button_week.type = i
		self:addTouchEventListenerWithType(Button_week, handler(self, self.changeTreasure))
		self.nodes.ListView_star_level:pushBackCustomItem(Panel_star_level)
		if not defType then
			defType = i
		end
	end
	self:changeTreasure({type = defType})
end

function UITreasureChoose:changeTreasure(sender)
	self.selectType = sender.type
	self:updatePageBtns()
	self:drawList()
end

function UITreasureChoose:updatePageBtns(sender)
	for i,v in ipairs(self.nodes.ListView_star_level:getItems()) do
		local Button_week = g_seekWidgetByName(v, 'Button_week')
		local Text_week = g_seekWidgetByName(v, 'Text_week')
		if i == self.selectType then
            Button_week:setBright(false)
            Text_week:setColor(cc.c3b(113,49,11 ))
        else
            Button_week:setBright(true)
            Text_week:setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UITreasureChoose:drawList()
	self:stopAllActions()
	self.nodes.ListView_commodity:removeAllChildren()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_commodity, -- 列表
	    num = 1, --每行多少列
	    datas = self.trelist[self.selectType], --所有数据
	    item = self.nodes.Panel_rune, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.trelist[self.selectType], --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UITreasureChoose:updateItem(panel)
	local Text_qualityS = g_seekWidgetByName(panel, 'Text_qualityS')
	local Panel_treasure_item = g_seekWidgetByName(panel, 'Panel_treasure_item')
	Panel_treasure_item:addChild(G_ItemAll:icon({configid = panel.data.id}))
	g_showItemTips(Panel_treasure_item, {configid = panel.data.id})
	g_setBaoWuName(Text_qualityS, panel.data.id)
	Text_qualityS:setColor(g_convertColor(g_tab("TAB_Color",g_tab("TAB_Item", panel.data.id, 'Quality') + 1,"s_Color")))
	local Button_choose = g_seekWidgetByName(panel, 'Button_choose', handler(self, self.suitChange))
	Button_choose.data = panel.data
	local ListView_base = g_seekWidgetByName(panel, 'ListView_base')
	ListView_base:pushBackCustomItem(self:drawAttrItem(self.nodes.Panel_skill:clone(), panel.data.u_BaseAtt))
	local ListView_random = g_seekWidgetByName(panel, 'ListView_random')
	-- if self.baseTreas.Type == panel.data.Type then
	-- 	for i,v in ipairs(self._args.tredata.prop) do
	-- 		local atts = {g_tab("TAB_TreasureRandomAtt", v.id, 'AttType'), v.value}
	-- 		ListView_random:pushBackCustomItem(self:drawAttrItem(self.nodes.Panel_skill:clone(), atts ))
	-- 	end
	-- else
		ListView_random:pushBackCustomItem(self:drawAttrItem(self.nodes.Panel_skill:clone(), nil))
	-- end
end

function UITreasureChoose:drawAttrItem(panel, data)
	local Text_data_head = g_seekWidgetByName(panel, 'Text_data_head')
	local Text_data = g_seekWidgetByName(panel, 'Text_data')
	if data then
		Text_data_head:setString(g_tab("TAB_Attribute",data[1],"s_Describe"))
		if g_tab("TAB_Attribute",data[1],"Percent") == 2 then
			Text_data:setString((data[2]/100).."%")
		else
			Text_data:setString(data[2])
		end
	else
		Text_data_head:setString('???')
		Text_data:hide()
	end
	return panel
end

function UITreasureChoose:suitChange(sender)
	self._args.callBack(sender.data)
	self:close()
end

return UITreasureChoose