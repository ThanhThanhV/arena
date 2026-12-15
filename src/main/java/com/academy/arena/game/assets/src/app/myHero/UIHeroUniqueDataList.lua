local UIHeroUniqueDataList = class("UIHeroUniqueDataList",UIBase)

function UIHeroUniqueDataList:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueDataList.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.grades = {}
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.item.configid then
			table.insert(self.grades, v)
		end
	end
	local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_data, -- 列表
        num = 1, --每行多少列
        datas = self.grades, --所有数据
        item = self.nodes.Panel_unique_data, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.grades, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #self.grades -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIHeroUniqueDataList:updateItem(item)
	local Image_now = g_seekWidgetByName(item, 'Image_now'):hide()
	if item.data.Grade == self._args.item.grade and self._args.item.id > 0 then
		Image_now:show()
	end
	local Text_class = g_seekWidgetByName(item, 'Text_class')
	Text_class:setString(string.format(g_getStrById(3540), g_tab('TAB_Exclusive', item.data.Type, 's_Name'), item.data.Grade))
	local Text_level = g_seekWidgetByName(item, 'Text_level') 
	Text_level:setString(string.format(g_getStrById(3541), item.data.MaxLevel))
	local Image_light = g_seekWidgetByName(item, 'Image_light'):hide() 
	local Text_describe = g_seekWidgetByName(item, 'Text_describe') 
	Text_describe:setString(item.data.s_AttDes)
	if item.data.Grade <= self._args.item.grade and self._args.item.id > 0 then
		Image_light:show()
		Text_describe:setColor(g_convertColor('822F19'))
	else
		Text_describe:setColor(g_convertColor('7F7F7F'))
	end
end

return UIHeroUniqueDataList