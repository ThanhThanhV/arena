local UIHeroUniqueSell = class("UIHeroUniqueSell",UIBase)

function UIHeroUniqueSell:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueSell.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure_get, handler(self, self.resolve))

	self.time = g_server_time + 3
	local text = g_createRichLabelByCopy(self.nodes.Text_5, string.format(g_getStrById(3559), 8002, g_tab("TAB_GlobleValue", 10301, 'Value'), '%'))
 	text:setContentSize(self.nodes.Text_5:getContentSize().width,0)
    text:ignoreContentAdaptWithSize(false)
    text:formatText()

	local items = {}
	local active = g_tab('TAB_Exclusive', self._args.item.configid)
	items[active.u_ActivateCost[1]] = active.u_ActivateCost[2]

	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == active.LvType and v.Level < self._args.item.level then
			for m,n in ipairs(v.u_Cost) do
				if not items[n[1]] then
					items[n[1]] = 0
				end
				items[n[1]] = items[n[1]] + n[2]
			end
		end
	end

	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.item.configid and v.Grade < self._args.item.grade then
			for m,n in ipairs(v.u_Cost) do
				if not items[n[1]] then
					items[n[1]] = 0
				end
				items[n[1]] = items[n[1]] + n[2]
			end
		end
	end

	local u_gets = {}
	for k,v in pairs(items) do
		table.insert(u_gets, {configid = k, count = v})
	end
	self.u_gets = u_gets

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_reward, -- 列表
	    num = 5, --每行多少列
	    datas = u_gets, --所有数据
	    item = self.nodes.Panel_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updataUnActiveAttr), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #u_gets, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #u_gets -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIHeroUniqueSell:update()
	if g_server_time >= self.time then
		g_disGray(self.nodes.Button_sure_get)
		self.nodes.Text_sure_get:setString(g_getStrById(254))
	else
		g_gray(self.nodes.Button_sure_get)
		self.nodes.Text_sure_get:setString(g_getStrById(254)..'('..(self.time - g_server_time)..')')
	end 
end

function UIHeroUniqueSell:updataUnActiveAttr(item)
	item:addChild(G_ItemAll:icon({configid = item.data.configid, netData = item.data}))
end

function UIHeroUniqueSell:resolve()
	if g_player.diamond >= g_tab("TAB_GlobleValue", 10301, 'Value') then
		local reader = exclusive_pb.MSG_EXCLUSIVE_RESOLVE_REQ()
		reader.heroid = self._args.heroid
		NetWorkManager.sendMsg(msg_pb.MSGID_EXCLUSIVE_RESOLVE_REQ, reader)
		g_award({award = self.u_gets})
		self:close()
	else
		g_showItemNotEnough(8002)
	end
end

return UIHeroUniqueSell