local UIActivityDivineReward = class('UIActivityDivineReward', UIBase)

function UIActivityDivineReward:onInit()
	self.csbPath = 'res/ccs/UIActivityDivineReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	-- table.sort(self._args.rewardpool, function(a, b)
	-- 	if g_tab("TAB_Item", a.configid, 'ButtonType') ~= g_tab("TAB_Item", b.configid, 'ButtonType') then
	-- 		return g_tab("TAB_Item", a.configid, 'ButtonType') > g_tab("TAB_Item", b.configid, 'ButtonType')
	-- 	end
	-- 	if g_tab("TAB_Item", a.configid, 'Quality') ~= g_tab("TAB_Item", b.configid, 'Quality') then
	-- 		return g_tab("TAB_Item", a.configid, 'Quality') > g_tab("TAB_Item", b.configid, 'Quality')
	-- 	end
	-- end)
	g_loadTextureByCode(self.nodes.Image_22,"res/icon/UITitle/title_44.png",self)
	-- g_createListViewItem(self, self.nodes.ListView_goods, 4, self._args.rewardpool, self.nodes.Panel_item, handler(self, self.drawItem), #self._args.rewardpool)
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_goods, -- 列表
		    num = 4, --每行多少列
		    datas = self._args.rewardpool, --所有数据
		    item = self.nodes.Panel_item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self._args.rewardpool, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
end

function UIActivityDivineReward:drawItem(item)
	item:addChild(G_ItemAll:icon({configid = item.data.configid, netData = {count = item.data.num}}))
	g_showItemTips(item, {configid = item.data.configid, netData = {count = item.data.num}})
end

return UIActivityDivineReward