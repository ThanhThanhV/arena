local UIGuildBossReward = class("UIGuildBossReward", UIBase)

function UIGuildBossReward:onInit()
	self.csbPath = 'res/ccs/UIGuildBossReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	local datas = g_tabSrc('TAB_GuildBossReward')
	table.sort( datas, function(a, b)
		if a.id ~= b.id then
			return a.id > b.id
		end
	end )
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_rank_reward, -- 列表
	    num = 1, --每行多少列
	    datas = datas, --所有数据
	    item = self.nodes.Panel_get_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #datas -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self.nodes.Text_rank_all_my:setString(string.format(g_getStrById(1280), GuildCache.wboosinfo.total_damage))
end

function UIGuildBossReward:updateItem(item)
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	Text_rank:setString(g_getBigNumString(item.data.u_Damage, true))
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	for i,v in ipairs(g_getRewardByDropId(item.data.DamageDrop)) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Image_get_it = g_seekWidgetByName(Panel_goods, 'Image_get_it')
		if GuildCache.wboosinfo.total_damage >= item.data.u_Damage then
			Image_get_it:setZOrder(10)
		end
		Panel_goods:addChild(G_ItemAll:icon({configid = v.configid, netData = v.netData}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = v})
		ListView_reward:pushBackCustomItem(Panel_goods)
	end
end

return UIGuildBossReward