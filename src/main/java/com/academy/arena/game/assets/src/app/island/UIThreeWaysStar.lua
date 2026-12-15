local UIThreeWaysStar = class('UIThreeWaysStar', UIBase)

function UIThreeWaysStar:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysStar.csb'
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	local data = {}
	for i,v in ipairs( g_tabSrc("TAB_StoneOceanBoss")) do
		-- print(v.Difficulty)
		if ThreeWaysCache.info.difficulty == v.Difficulty then
			table.insert(data,v)
		end	
	end
	self.MaxLevel = ThreeWaysCache.getMaxLevel()
	-- dump(data)
	dump(self.MaxLevel)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.nodes.Panel_record, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 9 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	
	g_createListViewItemNew(args)
end

function UIThreeWaysStar:updateItem(item)
	local Text_time = g_seekWidgetByName(item,"Text_time")
	Text_time:setString(item.data.s_Name)
	local Text_num = g_seekWidgetByName(item,"Text_num")
	local LoadingBar_star = g_seekWidgetByName(item,"LoadingBar_star")
	local Button_go = g_seekWidgetByName(item,"Button_go"):hide()
	Button_go.data = item.data
    local Image_lock = g_seekWidgetByName(item, "Image_lock"):hide()
    local Text_gang = g_seekWidgetByName(item, "Text_gang")
    local Image_gang = g_seekWidgetByName(item,"Image_gang"):hide()
    local Text_go = g_seekWidgetByName(item,"Text_go",handler(self,self.goPlay))
    Text_go.data = item.data
    Text_gang:hide()

	local boss = ThreeWaysCache.getCurr(item.data.Module,nil,nil,true)
	local star = 0
	if boss then
		star = boss.boss_star
		Button_go:show()
	else
		if self.MaxLevel and item.data.Module == self.MaxLevel.mould + 1 and ThreeWaysCache.getBossMaxStar(self.MaxLevel.mould) ~= 0 and ThreeWaysCache.getBossMaxStar(self.MaxLevel.mould).boss_id ~= 0 then
			Button_go:show()
		else
			Image_lock:show()	
		end
	end		
	local MaxCount = 0
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
		for _i,_v in ipairs(item.data.u_AddBuff) do
			if v.AttType == _v and MaxCount < #v.u_StarSkill then
				MaxCount = #v.u_StarSkill
			end
		end
	end
	local isNotMonster = true
	for i=1,3 do
		if not ThreeWaysCache.getCurr(item.data.Module,i,4,false) then
			isNotMonster = false
			break
		end
	end
	if star >= item.data.MaxCount*MaxCount and isNotMonster then
		Image_gang:show()
		Text_go:setString(g_getStrById(1261))
		Text_go:setPositionX(Text_go:getPositionX() + 10)
		Image_gang:setPositionX(Image_gang:getPositionX() + 10)
		Text_go:setColor(g_getColorOfRGB("4D4D4D"))
		Button_go:hide()
	else
		if not Image_lock:isVisible() then
			Text_go:setString(g_getStrById(150))
			Text_go:setColor(g_getColorOfRGB("008000"))
		end
	end
	Text_num:setString(star.."/"..item.data.MaxCount*MaxCount)
	LoadingBar_star:setPercent(star/(item.data.MaxCount*MaxCount)*100)
end

function UIThreeWaysStar:goPlay(sender)
	g_manager:find("UIThreeWays"):changeMoudl(sender.data.Module)
	self:close()
end

return UIThreeWaysStar