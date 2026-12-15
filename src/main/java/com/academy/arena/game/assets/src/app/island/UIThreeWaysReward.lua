local UIThreeWaysReward = class('UIThreeWaysReward', UIBase)

function UIThreeWaysReward:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysReward.csb'
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	-- dump(g_tabSrc("TAB_StoneOceanCommon"))
	local data = {}
	for k,v in ipairs(g_tabSrc("TAB_StoneOceanCommon")) do
		if v.Difficulty == ThreeWaysCache.info.difficulty then

			table.insert(data,v)
		end	
	end
	table.sort(data,function ( a,b )
		return a.id <b.id
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_first, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.nodes.Panel_get_item, -- 需要多次创建的控件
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

	local maxLevel = ThreeWaysCache.getMaxLevel()
	if  maxLevel then
		local data = g_manager:find("UIThreeWays"):getLevelData(maxLevel.level,maxLevel.road,ThreeWaysCache.info.difficulty,maxLevel.mould)
		-- dump(data)
		self.nodes.Text_tips_num_2:setString(data.s_Name)
	else
		self.nodes.Text_tips_num_2:setString(g_getStrById(517))
	end		
	self.nodes.Text_tips_num_1:setString(ThreeWaysCache.info.difficulty)
end

function UIThreeWaysReward:updateItem(item)
	local Text_4 = g_seekWidgetByName(item,"Text_4")
	Text_4:setString(item.data.s_Name)
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local dropId = item.data.LevelReward
	local award = g_getRewardByDropId(dropId)
	for i,v in ipairs(award) do
		local Panel_item = self.nodes.Panel_goods:clone()
		v.count = v.itemNum
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        Panel_item:addChild(nitem)
       	ListView_reward:pushBackCustomItem(Panel_item)
	end
end

return UIThreeWaysReward	