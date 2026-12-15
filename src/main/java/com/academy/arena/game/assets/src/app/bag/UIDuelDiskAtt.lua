local UIDuelDiskAtt = class('UIDuelDiskAtt', UIBase)

function UIDuelDiskAtt:onInit()
	self.csbPath = "res/ccs/UIDuelDiskAtt.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local datas = table.clone(g_tabSrc('TAB_DueldiskGrade'))
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_att, -- 列表
	    num = 1, --每行多少列
	    datas = datas, --所有数据
	    item = self.nodes.Panel_att_1, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateattnum), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #datas -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self.nodes.ListView_att.jumpToIndexFunc(DueldiskCache.dueldisk.breaklv)
	dump(DueldiskCache.dueldisk.attribute)
end

function UIDuelDiskAtt:updateattnum(item)
	local Text_level = g_seekWidgetByName(item, 'Text_level')
	Text_level:setString(string.format(g_getStrById(3397), item.data.Grade, item.data.MaxLevel))
	local Image_now = g_seekWidgetByName(item, 'Image_now')
	if item.data.Grade == DueldiskCache.dueldisk.breaklv then
		Image_now:show()
	else
		Image_now:hide()
	end
	local ListView_base = g_seekWidgetByName(item, 'ListView_base')
	local u_Attitude = table.clone(g_tab('TAB_DueldiskLevel', item.data.MaxLevel, 'u_Attitude'))
	for i,v in ipairs(u_Attitude) do
		u_Attitude[i][3] = item.data.Grade
		if item.data.Grade == DueldiskCache.dueldisk.breaklv then
			for ij,vj in ipairs(DueldiskCache.dueldisk.attribute) do
				if vj.id == v[1] then
					u_Attitude[i][2] = vj.value
				end
			end
		elseif item.data.u_Attitude[i] then
			u_Attitude[i][2] = u_Attitude[i][2] + item.data.u_Attitude[i][2]
		end
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = ListView_base, -- 列表
	    num = 2, --每行多少列
	    datas = u_Attitude, --所有数据
	    item = self.nodes.Panel_basic_att, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateattbasicnum), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #u_Attitude, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #u_Attitude -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args) 

	local addattribute = {}
	for i,v in ipairs(table.clone(DueldiskCache.dueldisk.attribute)) do
		if v.id >= 6 and v.id <= 9 then
			table.insert(addattribute, v)
		end
	end
	table.sort(addattribute, function(a, b)
		if a.id ~= b.id then
			return a.id < b.id
		end
	end)
	for i,v in ipairs(addattribute) do
		addattribute[i].grade = item.data.Grade
		addattribute[i].value = math.floor(0.5 + v.value / (g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'AttRatio') / 10000) * item.data.AttRatio / 10000)
	end
	local ListView_inherit = g_seekWidgetByName(item, 'ListView_inherit')
	-- dump(addattribute)
	local args = {
	    parentUI = self, -- 父节点
	    listView = ListView_inherit, -- 列表
	    num = 2, --每行多少列
	    datas = addattribute, --所有数据
	    item = self.nodes.Panel_basic_att, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateattbasicvalue), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #addattribute, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #addattribute -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args) 
end

function UIDuelDiskAtt:updateattbasicvalue(Panel_basic_att)
	local v = Panel_basic_att.data
	local Image_att_type = g_seekWidgetByName(Panel_basic_att, 'Image_att_type')
	g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.id,"Icon")..".png",self)
	local Text_basic_name = g_seekWidgetByName(Panel_basic_att, 'Text_basic_name')
	Text_basic_name:setString(g_tab("TAB_Attribute",v.id,"s_Describe"))
	local Text_basic_num = g_seekWidgetByName(Panel_basic_att, 'Text_basic_num')
	if g_tab("TAB_Attribute",v.id,"Percent")  == 1 then
	 	Text_basic_num:setString(v.value)
	else
	 	Text_basic_num:setString((v.value / 100) .."%")
	end
	if DueldiskCache.dueldisk.breaklv == v.grade then
		Text_basic_num:setColor(g_convertColor('28a106'))
		Text_basic_name:setColor(g_convertColor('28a106'))
	elseif DueldiskCache.dueldisk.breaklv < v.grade then
		Text_basic_num:setColor(g_convertColor('817f82'))
		Text_basic_name:setColor(g_convertColor('817f82'))
	else
		Text_basic_num:setColor(g_convertColor('775e40'))
		Text_basic_name:setColor(g_convertColor('775e40'))
	end
end

function UIDuelDiskAtt:updateattbasicnum(Panel_basic_att)
	local v = Panel_basic_att.data
	local Image_att_type = g_seekWidgetByName(Panel_basic_att, 'Image_att_type')
	g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
	local Text_basic_name = g_seekWidgetByName(Panel_basic_att, 'Text_basic_name')
	Text_basic_name:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
	local Text_basic_num = g_seekWidgetByName(Panel_basic_att, 'Text_basic_num')
	if g_tab("TAB_Attribute",v[1],"Percent")  == 1 then
	 	Text_basic_num:setString(v[2])
	else
	 	Text_basic_num:setString((v[2] / 100) .."%")
	end
	Text_basic_num:setPositionX(Text_basic_name:getPositionX() + Text_basic_name:getContentSize().width + 10)
	if DueldiskCache.dueldisk.breaklv == v[3] then
		Text_basic_num:setColor(g_convertColor('28a106'))
		Text_basic_name:setColor(g_convertColor('28a106'))
	elseif DueldiskCache.dueldisk.breaklv < v[3] then
		Text_basic_num:setColor(g_convertColor('817f82'))
		Text_basic_name:setColor(g_convertColor('817f82'))
	else
		Text_basic_num:setColor(g_convertColor('775e40'))
		Text_basic_name:setColor(g_convertColor('775e40'))
	end
end

return UIDuelDiskAtt