local UIActivityHeroReward = class("UIActivityHeroReward",ActBase)
function UIActivityHeroReward:uiInit()
	self.csbPath = "res/ccs/UICallShowTips.csb"
	self:createNode()
	self.award = self._args.award
	-- dump(self._args.award)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.Panel_hero_0 = g_seekWidgetByName(self._root,"Panel_hero_0")
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_hero, -- 列表
	    num = 4, --每行多少列
	    datas = self.award, --所有数据
	    item = self.Panel_hero_0, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.award, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

end

function UIActivityHeroReward:setItem(item)
	-- dump(item.data)
	local data = {}
    data.cofigid = item.data.configid
    -- data.star = g_tab("TAB_Item",item.data[1],"Star")
    data.count = item.data.count
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = data})
    item:addChild(nitem)
    nitem:setScale(1)
    g_showItemTips(item,{configid = item.data.configid})
end

return UIActivityHeroReward