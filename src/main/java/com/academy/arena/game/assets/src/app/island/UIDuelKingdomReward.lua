local UIDuelKingdomReward = class("UIDuelKingdomReward",UIBase)

function UIDuelKingdomReward:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.changeType))
	self.Button_rank.index = 1
	self.Text_rank_week = g_seekWidgetByName(self.Button_rank,"Text_week")
	self.Button_first = g_seekWidgetByName(self._root,"Button_first",handler(self,self.changeType))
	self.Button_first.index = 2
	self.Text_first_week = g_seekWidgetByName(self.Button_first,"Text_week")
	g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Panel_rank_reward = g_seekWidgetByName(self._root,"Panel_rank_reward")
	self.Panel_get_item_1 = g_seekWidgetByName(self.Panel_rank_reward,"Panel_get_item")
	self.ListView_first_1 = g_seekWidgetByName(self.Panel_rank_reward,"ListView_first")
	self.Panel_first_reward = g_seekWidgetByName(self._root,"Panel_first_reward"):hide()
	self.ListView_first_2 = g_seekWidgetByName(self.Panel_first_reward,"ListView_first")
	self.Panel_get_item_2 = g_seekWidgetByName(self.Panel_first_reward,"Panel_get_item")
	self.Panel_goods_2 = g_seekWidgetByName(self._root,"Panel_goods_2")
	self.Text_num_1 = g_seekWidgetByName(self.Panel_rank_reward,"Text_num_1")
	self.Image_light = g_seekWidgetByName(self.Panel_rank_reward,"Image_light")
	self.Text_mine_num = g_seekWidgetByName(self.Panel_rank_reward,"Text_mine_num")
	self.Text_tips = g_seekWidgetByName(self.Panel_rank_reward,"Text_tips")
	self.ListView_mine_reward = g_seekWidgetByName(self.Panel_rank_reward,"ListView_mine_reward")
	self.Text_tips = g_seekWidgetByName(self.Panel_rank_reward,"Text_tips")
	self.selectPage = 1
	self.Drop = g_tabSrc("TAB_Drop")
	self:changeType(self.Button_rank)
end

function UIDuelKingdomReward:changeType(sender)
	dump(sender.index)
	self.selectPage = sender.index
	if sender == self.Button_rank then
		self.Text_rank_week:setColor(cc.c3b(113,49,11 ))
        self.Text_first_week:setColor(cc.c3b(242,226,176 ))
        self.Button_rank:setBright(false)
        self.Button_first:setBright(true)
        self:drawList(sender)
        self:setPlayer()
	else
        self.Button_first:setBright(false)
        self.Button_rank:setBright(true)
        self.Text_first_week:setColor(cc.c3b(113,49,11 ))
        self.Text_rank_week:setColor(cc.c3b(242,226,176 ))
        self:drawList(sender)
	end
end

function UIDuelKingdomReward:drawList(sender)
	
	if self.selectPage == 1 then
		self.Text_num_1:show()
		self.Image_light:show()
		self.Text_mine_num:show()
		self.Text_tips:show()
		self.ListView_mine_reward:show() 
		self.Panel_first_reward:hide()
		self.Panel_rank_reward:show()
		local data =table.clone(g_tabSrc("TAB_DuelPrice")) 
		self.ListView_first_1:stopAllActions()
		self.ListView_first_1:removeAllChildren()
		local args = {
				parentUI = self, -- 父节点
				listView = self.ListView_first_1, -- 列表
				num = 1, --每行多少列
				datas = data, --所有数据
				item = self.Panel_get_item_1, -- 需要多次创建的控件
				updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				maxNum = #data,
				itemAction = nil, -- 控件效果 有默认的
				parentLayer = nil, -- 默认参数 可以不传
				boder = nil, -- 默认参数 可以不传 会自动计算
				index = nil, -- 默认参数 可以不传 默认从1 开始
				haveAction = nil, -- 是否要动画
				showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)

	else
		self.Text_num_1:hide()
		self.Image_light:hide()
		self.Text_mine_num:hide()
		self.Text_tips:hide()
		self.ListView_mine_reward:hide() 

		self.Panel_first_reward:show()
		self.Panel_rank_reward:hide()
		local data = table.clone(g_tabSrc("TAB_DuelgradeFloor"))
		self.ListView_first_2:stopAllActions()
		self.ListView_first_2:removeAllChildren()
		local args = {
				parentUI = self, -- 父节点
				listView = self.ListView_first_2, -- 列表
				num = 1, --每行多少列
				datas = data, --所有数据
				item = self.Panel_get_item_2, -- 需要多次创建的控件
				updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				maxNum = #data,
				itemAction = nil, -- 控件效果 有默认的
				parentLayer = nil, -- 默认参数 可以不传
				boder = nil, -- 默认参数 可以不传 会自动计算
				index = nil, -- 默认参数 可以不传 默认从1 开始
				haveAction = nil, -- 是否要动画
				showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)
	end
	
end

function UIDuelKingdomReward:setPlayer()
	local tank = DuelkingCache.getpalyerRank(true)
	if tank then
		self.Text_num_1:setString(tank)
		self.ListView_mine_reward:stopAllActions()
		self.ListView_mine_reward:removeAllChildren()
		for i,v in ipairs(g_tabSrc("TAB_DuelPrice")) do
			if tank <= v.u_Rank[2] and tank >=  v.u_Rank[1] then
				for _i,_v in ipairs(self.Drop) do
					if _v.DropID == v.PriceDropID then
						local award = self.Panel_goods_2:clone()
						local nitem = G_ItemAll:icon({configid = _v.DropItemID,netData = {count = _v.MaxDropNum}})
						award:addChild(nitem)
						g_showItemTips(award, {configid = _v.DropItemID, netData = {count = _v.MaxDropNum}})
						self.ListView_mine_reward:pushBackCustomItem(award)
					end
				end
			end 
		end
	else
		self.Text_num_1:setString(g_getStrById(624))
		self.Text_tips:setString(g_getStrById(828)..g_getStrById(624))
		self.ListView_mine_reward:hide()
	end
end

function UIDuelKingdomReward:updateItem(item)
	local Text_rank_num = g_seekWidgetByName(item,"Text_rank_num")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Image_top = g_seekWidgetByName(item,"Image_top")
	if item.index <= 3 then
		Image_top:show()
		Text_rank_num:hide()
		Image_top:loadTexture('number_'..item.index..'.png', 1)
	else
		Image_top:hide()
		Text_rank_num:show()
		Text_rank_num:setString(item.data.u_Rank[1].."~"..item.data.u_Rank[2])
	end
	
	ListView_reward:stopAllActions()
	ListView_reward:removeAllChildren()
	for i,v in ipairs(self.Drop) do
		if v.DropID == item.data.PriceDropID then
			local award = self.Panel_goods_2:clone()
			local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = {count = v.MaxDropNum}})
			award:addChild(nitem)
			g_showItemTips(award, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:pushBackCustomItem(award)
		end
	end
end

function UIDuelKingdomReward:updateItem2(item)
	local Text_rank_num = g_seekWidgetByName(item,"Text_rank_num")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Text_4 = g_seekWidgetByName(item,"Text_4")
	Text_4:setString(item.index)
	ListView_reward:stopAllActions()
	ListView_reward:removeAllChildren()
	-- print(item.index)
	-- dump(item.data)
	for i,v in ipairs(self.Drop) do
		if v.DropID == item.data.FirstDrop then
			local award = self.Panel_goods_2:clone()
			local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = {count = v.MaxDropNum}})
			award:addChild(nitem)
			g_showItemTips(award, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:pushBackCustomItem(award)
		end
	end

end

function UIDuelKingdomReward:openRule()
	g_openDlgWithName("UIRule",nil,{93})
end


return UIDuelKingdomReward