local UITreasureList = class('UITreasureList', UIBase)

function UITreasureList:onInit()
	self.csbPath = 'res/ccs/UITreasureList.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_133.png",self)
	self.ListView_star_level = g_seekWidgetByName(self._root,"ListView_star_level")
	self.Panel_star_level = g_seekWidgetByName(self._root,"Panel_star_level")
	self.ListView_commodity = g_seekWidgetByName(self._root,"ListView_commodity")
	self.Panel_content = g_seekWidgetByName(self._root,"Panel_content")
	self.BtnItems = {}
	for i=1,4 do
		local levelItem = self.Panel_star_level:clone()
		local Button_week = g_seekWidgetByName(levelItem,"Button_week",handler(self,self.selectLevel))
		Button_week.index = i
		table.insert(self.BtnItems,Button_week)
		local Text_week = g_seekWidgetByName(Button_week,"Text_week")
		Text_week:setString(g_getStrById(2725 + i))
		self.ListView_star_level:pushBackCustomItem(levelItem)
	end
	self:drawList()
end

function UITreasureList:drawList()
	self.starlevel1 = {}
	self.starlevel2 = {}
	self.starlevel3 = {}
	self.starlevel4 = {}
	for i,v in ipairs(g_tabSrc("TAB_Treasure")) do
		local index = v.Star
		if v.Grade == 3 then
			if index == 1 then
				table.insert(self.starlevel1,v)
			elseif index == 2 then
				table.insert(self.starlevel2,v)
			elseif index == 3 then
				table.insert(self.starlevel3,v)
			elseif index == 4 then
				table.insert(self.starlevel4,v)
			end
		end
	end
	self.stars = {self.starlevel1,self.starlevel2,self.starlevel3,self.starlevel4}
	self:selectLevel({index = 1})
end

function UITreasureList:setItem(item)
	local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
	g_loadTextureByCode(Image_diamond,"res/icon/UITreasureSuit/treasuresuit_"..item.data.Type..".png",self)
	g_seekWidgetByName(item,"Image_mask"):hide()
	-- g_seekWidgetByName(item,"Text_name"):setString(g_tab("TAB_Item", item.data.id, 's_Name'))
	g_setBaoWuName(g_seekWidgetByName(item,"Text_name"),item.data.id)
	g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
	local Panel_commodity = g_seekWidgetByName(item,"Panel_commodity")
	local Text_race = g_seekWidgetByName(item,"Text_race")
	if string.find(FAXINGNAME,"obt") then
		Text_race:setString(g_getStrById(2629 + item.data.Type))
	else
		Text_race:setString(g_getStrById(2629 + item.data.Type)..g_getStrById(2776))
	end
    local nitem = G_ItemAll:icon({configid = item.data.id})
    Panel_commodity:addChild(nitem)
    g_showItemTips(item,{configid = item.data.id})
    g_showItemTips(Panel_commodity,{configid = item.data.id})
    g_setLabelScale(Text_race)
end
function UITreasureList:updatePageBtns()
	for i,v in ipairs(self.BtnItems) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(242,226,176 ))
		end
	end
end
function UITreasureList:selectLevel(sender)
	if self.selectPage then
		self.BtnItems[self.selectPage]:setBright(true)
	end
	self.BtnItems[sender.index]:setBright(false)
	self.selectPage = sender.index
	self:updatePageBtns()
	self:stopAllActions()
	self.ListView_commodity:removeAllChildren()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_commodity, -- 列表
	    num = 2, --每行多少列
	    datas = self.stars[sender.index], --所有数据
	    item = self.Panel_content, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.stars[sender.index], --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

return UITreasureList