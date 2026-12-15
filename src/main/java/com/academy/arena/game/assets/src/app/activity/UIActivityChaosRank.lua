local UIActivityChaosRank = class("UIActivityChaosRank",UIBase)

function UIActivityChaosRank:onInit()
	self.csbPath = "res/ccs/UIActivityChaosRank.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.rankdata = self._args.rankdata
	self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self:drawList()
end

function UIActivityChaosRank:drawList()
	local args = {
		parentUI = self, -- 父节点
		listView = self.nodes.ListView_chapter_reward, -- 列表
		num = 1, --每行多少列
		datas = self.rankdata, --所有数据
		item = self.Panel_get_item, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		maxNum = #self.rankdata,
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 10-- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivityChaosRank:updateItem(item)
	local Image_rank = g_seekWidgetByName(item,"Image_rank")
	local Text_rank = g_seekWidgetByName(item,"Text_rank")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Text_num = g_seekWidgetByName(item,"Text_num")
	if item.data.rankmax == item.data.rankmin then
		Text_rank:hide()
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.data.rankmax..'.png', 1)
	else
		Text_rank:show()
		Text_rank:setString(item.data.rankmin.."-"..item.data.rankmax)
		Image_rank:hide()
	end
	local width = 0
	local awardAll = self:getsequence(item.data.award)
	for i,v in ipairs(item.data.award) do
		local award = self.Panel_goods:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
		award:addChild(nitem)
		ListView_reward:pushBackCustomItem(award)
		g_showItemTips(award, {configid = v.configid, netData = {count = v.count}})
		width = width + award:getContentSize().width
	end
	ListView_reward:setContentSize(width + 20,ListView_reward:getContentSize().height)
	Text_num:setString(item.data.parameter)
end

function UIActivityChaosRank:getsequence(award)
	local data = {}
	for i,v in ipairs(award) do
		local info = {}
		info.count = v.count
		info.configid = v.configid
		info.sort = i
		table.insert(data,info)
	end
	 table.sort(data,function (a,b)
		return a.sort > b.sort
	end)
	 return data

end

return UIActivityChaosRank