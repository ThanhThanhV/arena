local UIMyHeroFavorTips = class("UIMyHeroFavorTips",UIBase)


function UIMyHeroFavorTips:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorTips.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.Text_favor_num = g_seekWidgetByName(self._root,"Text_favor_num")
	self.Text_own_favor = g_seekWidgetByName(self._root,"Text_own_favor")
	self.LoadingBar_favor = g_seekWidgetByName(self._root,"LoadingBar_favor")
	self.ListView_base = g_seekWidgetByName(self._root,"ListView_base")

	self.Text_favor_num:setString(FavorCache.charmlv )
	self.LoadingBar_favor:setPercent(self:getProcess())
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.Text_up = g_seekWidgetByName(self._root,"Text_up")
	self.ListView_up = g_seekWidgetByName(self._root,"ListView_up")
	self.Panel_level = g_seekWidgetByName(self._root,"Panel_level")
	

	self.Text_own_favor:setString(string.format(g_getStrById(3661),FavorCache.charm,g_tab("TAB_PlayerFavorLv",FavorCache.charmlv ,"Charm")))
	self:initData()
	self:drawUI()
end


function UIMyHeroFavorTips:drawUI( ... )


	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_base, -- 列表
		    num = 1, --每行多少列
		    datas = self.attrs, --所有数据
		    item = self.Panel_att, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updatebaseAtt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.attrs, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)


	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if #v.u_ExtraAttributes[1] ~= 0 then
			table.insert(datas,v)
		end
	end

	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_up, -- 列表
		    num = 1, --每行多少列
		    datas = datas, --所有数据
		    item = self.Panel_level, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateLevel), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #datas, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)


end

function UIMyHeroFavorTips:updateLevel(item)
	if item == "nil" then
		return
	end
	local Text_level = g_seekWidgetByName(item,"Text_level")
	local Text_att_num = g_seekWidgetByName(item,"Text_att_num")
	local Text_next_num = g_seekWidgetByName(item,"Text_next_num")
	Text_level:setString(string.format(g_getStrById(3660) ,item.data.id))
	
	local texts = {Text_att_num,Text_next_num}
	for i,v in ipairs(item.data.u_ExtraAttributes) do
		local attData = g_tab("TAB_Attribute",v[1])
		if attData.Percent == 1 then
			texts[i]:setString(attData.s_Describe.. "+"..v[2])
		else
			texts[i]:setString(attData.s_Describe.."+"..v[2]/100 .. "%")
		end
		if item.data.id <= FavorCache.charmlv then
			texts[i]:setColor(cc.c3b(0,128,0))
			Text_level:setColor(cc.c3b(0,128,0))
		else
			texts[i]:setColor(cc.c3b(157,157,157))
			Text_level:setColor(cc.c3b(157,157,157))
		end
	end
	
end

function UIMyHeroFavorTips:updatebaseAtt(item)
	if item == "nil" then
		return
	end
	local Image_att = g_seekWidgetByName(item,"Image_att")
	local Text_att = g_seekWidgetByName(item,"Text_att")
	local Text_att_num = g_seekWidgetByName(item,"Text_att_num")
	local attData = g_tab("TAB_Attribute",item.data.attType)
	g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
	Text_att:setString(attData.s_Describe)
	if attData.Percent == 1 then
		Text_att_num:setString("+"..item.data.value)
	else
		Text_att_num:setString("+"..item.data.value/100 .. "%")
	end
	Text_att_num:setColor(cc.c3b(0,211,0))

	local nextValue = self:getNextValue(item.data.attType)
	local Text_next_num = g_seekWidgetByName(item,"Text_next_num")
	if nextValue == 0 or nextValue - item.data.value == 0 then
		Text_next_num:setString("")
	else
		Text_next_num:setString(string.format(g_getStrById(3659),nextValue - item.data.value))
	end
end

function UIMyHeroFavorTips:getNextValue(_type)
	for i,v in ipairs(self.attrsNexts) do
		if v.attType == _type then
			return v.value
		end
	end
	return 0
end

function UIMyHeroFavorTips:initData( ... )
	local attrs = {}
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if FavorCache.charmlv >= i then

			for k,m in ipairs(v.u_Attributes) do
				if m[1] then
					if m[1] and not attrs[m[1]] then
						attrs[m[1]] = {}
						attrs[m[1]].attType = m[1]
						attrs[m[1]].value = m[2]
					else
						attrs[m[1]].value = attrs[m[1]].value + m[2]
					end
				end
			end
			for k,m in ipairs(v.u_ExtraAttributes) do
				if m[1] then
					if m[1] and not attrs[m[1]] then
						attrs[m[1]] = {}
						attrs[m[1]].attType = m[1]
						attrs[m[1]].value = m[2]
					else
						attrs[m[1]].value = attrs[m[1]].value + m[2]
					end
				end
			end	
		end
	end
	self.attrs = {}
	for i,v in pairs(attrs) do
		table.insert(self.attrs,v)
	end


	local attrsNext = {}
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if FavorCache.charmlv + 1>= i then

			for k,m in ipairs(v.u_Attributes) do
				if m[1] then
					if m[1] and not attrsNext[m[1]] then
						attrsNext[m[1]] = {}
						attrsNext[m[1]].attType = m[1]
						attrsNext[m[1]].value = m[2]
					else
						attrsNext[m[1]].value = attrsNext[m[1]].value + m[2]
					end
				end
			end
			for k,m in ipairs(v.u_ExtraAttributes) do
				if m[1] then
					if m[1] and not attrsNext[m[1]] then
						attrsNext[m[1]] = {}
						attrsNext[m[1]].attType = m[1]
						attrsNext[m[1]].value = m[2]
					else
						attrsNext[m[1]].value = attrsNext[m[1]].value + m[2]
					end
				end
			end	
		end
	end
	self.attrsNexts = {}
	for i,v in pairs(attrsNext) do
		table.insert(self.attrsNexts,v)
	end

	table.sort( self.attrs, function (a,b)
		return a.attType < b.attType
	end)



end



function UIMyHeroFavorTips:getProcess( ... )
	local nowProcess = FavorCache.charm
	local Charm = g_tab("TAB_PlayerFavorLv",FavorCache.charmlv ,"Charm")
	return math.floor(nowProcess*100/Charm)
end


return UIMyHeroFavorTips