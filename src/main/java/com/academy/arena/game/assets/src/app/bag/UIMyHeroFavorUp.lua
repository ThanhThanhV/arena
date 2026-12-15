local UIMyHeroFavorUp = class("UIMyHeroFavorUp",UIBase)


function UIMyHeroFavorUp:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorUp.csb"
	self:createNode()
	self.old = self._args.old
	self.new = self._args.new	


	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_lvup_now = g_seekWidgetByName(self._root,"Text_lvup_now")
	self.Text_lvup_next = g_seekWidgetByName(self._root,"Text_lvup_next")
	self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	self.ListView_att_up = g_seekWidgetByName(self._root,"ListView_att_up")
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.Panel_att_up = g_seekWidgetByName(self._root,"Panel_att_up")
	self.Panel_lvup_effect = g_seekWidgetByName(self._root,"Panel_lvup_effect")
	self:initData()
	self:drawUI()

end

function UIMyHeroFavorUp:drawUI( ... )
	printLog(self.old)
	self.Text_lvup_now:setString("Lv"..self.old.charmlv)
	self.Text_lvup_next:setString("Lv"..self.new.charmlv)
	local effect = GameEffect.createEffect(self,4,219,nil,nil,false)
	effect:setPosition(self.Panel_lvup_effect:getContentSize().width/2,self.Panel_lvup_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.Panel_lvup_effect)
	

	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_att, -- 列表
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
		if #v.u_ExtraAttributes ~= 0 and v.u_ExtraAttributes[1][1] then
			table.insert(datas,v)
		end
	end


	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_att_up, -- 列表
		    num = 1, --每行多少列
		    datas = datas, --所有数据
		    item = self.Panel_att_up, -- 需要多次创建的控件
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

function UIMyHeroFavorUp:updateLevel(item)
	if item == "nil" then
		return
	end
	local Text_att = g_seekWidgetByName(item,"Text_att")
	local Text_att_now = g_seekWidgetByName(item,"Text_att_now")
	local Text_att_next = g_seekWidgetByName(item,"Text_att_next")
	Text_att:setString(string.format(g_getStrById(3660) ,item.data.id))
	
	local texts = {Text_att_now,Text_att_next}
	for i,v in ipairs(item.data.u_ExtraAttributes) do
		local attData = g_tab("TAB_Attribute",v[1])
		if attData.Percent == 1 then
			texts[i]:setString(attData.s_Describe.. "+"..v[2])
		else
			texts[i]:setString(attData.s_Describe.."+"..v[2]/100 .. "%")
		end
		if item.data.id <= FavorCache.charmlv then
			texts[i]:setColor(cc.c3b(0,211,0))
			Text_att:setColor(cc.c3b(0,211,0))
		else
			texts[i]:setColor(cc.c3b(157,157,157))
			Text_att:setColor(cc.c3b(157,157,157))
		end
	end
end

function UIMyHeroFavorUp:initData( ... )
	local attrsNext = {}
	local attrs = {}
	self.attrsNexts = {}
	self.attrs = {}
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if self.new.charmlv >= i then
			for k,m in ipairs(v.u_Attributes) do
				if m[1] then
					if not attrsNext[m[1]] then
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
					if not attrsNext[m[1]] then
						attrsNext[m[1]] = {}
						attrsNext[m[1]].attType = m[1]
						attrsNext[m[1]].value = m[2]
					else
						attrsNext[m[1]].value = attrsNext[m[1]].value + m[2]
					end
				end
			end	
		end

		if self.old.charmlv >= i then
			for k,m in ipairs(v.u_Attributes) do
				if m[1] then
					if not attrs[m[1]] then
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
					if not attrs[m[1]] then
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
	
	for i,v in pairs(attrsNext) do
		table.insert(self.attrsNexts,v)
	end

	for i,v in pairs(attrs) do
		local nextValue = self:getNextValue(v.attType)
		if nextValue == 0 or nextValue - v.value == 0 then
		else
			table.insert(self.attrs,v)
		end
	end
	table.sort( self.attrs, function (a,b)
		return a.attType < b.attType
	end)



	


end



function UIMyHeroFavorUp:updatebaseAtt(item)
	if item == "nil" then
		return
	end
	local Image_icon = g_seekWidgetByName(item,"Image_icon")
	local Text_att = g_seekWidgetByName(item,"Text_att")
	local Text_att_now = g_seekWidgetByName(item,"Text_att_now")
	local attData = g_tab("TAB_Attribute",item.data.attType)
	g_loadTextureByCode(Image_icon,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
	local Text_att_now = g_seekWidgetByName(item,"Text_att_now")
	local Text_att_next = g_seekWidgetByName(item,"Text_att_next")
	
	Text_att:setString(attData.s_Describe)
	if attData.Percent == 1 then
		Text_att_now:setString("+"..item.data.value)
	else
		Text_att_now:setString("+"..item.data.value/100 .. "%")
	end

	local nextValue = self:getNextValue(item.data.attType)
	if nextValue == 0 or nextValue - item.data.value == 0 then
		Text_att_next:setString("")
	else
		if attData.Percent == 1 then
			Text_att_next:setString(nextValue)
		else
			Text_att_next:setString(nextValue/100 .."%")
		end
	end
end


function UIMyHeroFavorUp:getNextValue(_type)
	for i,v in ipairs(self.attrsNexts) do
		if v.attType == _type then
			return v.value
		end
	end
	return 0
end


return UIMyHeroFavorUp