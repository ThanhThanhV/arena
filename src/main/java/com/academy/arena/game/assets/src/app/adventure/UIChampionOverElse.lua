local UIChampionOverElse = class("UIChampionOverElse",UIBase)

function UIChampionOverElse:onInit()
	self.csbPath = "res/ccs/UIChampionOverElse.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Button_over",handler(self,self.close))
	self.award = self._args.award
	self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
	self.Panel_win_effect:removeAllChildren()
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	local effect = GameEffect.createEffect(self,4,59, nil, nil, false, false)
    effect:setPosition(cc.p(self.Panel_win_effect:getContentSize().width / 2,self.Panel_win_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.Panel_win_effect)
  self:drawUI()
end

function UIChampionOverElse:drawUI()
	if math.floor(ConquerCache.floor / 100) ~= 8 then
		self.nodes.Text_des:setString(g_getStrById(4060))
	else
		self.nodes.Text_des:setString(g_getStrById(4061))
	end
	if self._args.isSaodang then
		self.nodes.Text_des:hide()
	end
	if #self.award < 4 then
		local layout = ccui.Layout:create()
		local margin = (self.ListView_reward:getContentSize().width - 4*self.Panel_goods:getContentSize().width) / (4 - 1)
		layout:setContentSize(self.ListView_reward:getContentSize().width,self.ListView_reward:getContentSize().height)
		local startPos = self.ListView_reward:getContentSize().width / 2 - (#self.award / 2) * self.Panel_goods:getContentSize().width - margin
		for i,v in ipairs(self.award) do
			local Panel_goods = self.Panel_goods:clone()
			Panel_goods.data = v
			self:updateDraw(Panel_goods)
			Panel_goods:setPosition(startPos + Panel_goods:getContentSize().width * (i - 1) + margin * ( i - 1) ,self.ListView_reward:getContentSize().height / 2 -  Panel_goods:getContentSize().width / 2)
			layout:addChild(Panel_goods)
		end
		self.ListView_reward:pushBackCustomItem(layout)
	else
		self.ListView_reward:stopAllActions()
		self.ListView_reward:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_reward, -- 列表
		    num = 4, --每行多少列
		    datas = self.award, --所有数据
		    item = self.Panel_goods, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateDraw), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.award, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #self.award -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	end
end

function UIChampionOverElse:updateDraw(item)
	local Text_name = g_seekWidgetByName(item,"Text_name")
	local  Panel_item = g_seekWidgetByName(item,"Panel_item")
	Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
	local nItem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	Panel_item:addChild(nItem)
	g_showItemTips(Panel_item,{configid = item.data.configid})
end

return UIChampionOverElse