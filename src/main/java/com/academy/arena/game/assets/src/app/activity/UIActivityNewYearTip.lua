local UIActivityNewYearTip = class('UIActivityNewYearTip', UIBase)

function UIActivityNewYearTip:onInit( ... )
    self.csbPath = 'res/ccs/UIActivityNewYearTip.csb'
    self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_choose,handler(self,self.choose))
	self.selectId = self._args.itemid
	self.selectNum = self._args.itemnum
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_44.png",self)
	-- g_createListViewItem(self, self.nodes.ListView_hero, 5, self._args.list, self.nodes.Panel_shards, handler(self, self.drawItem))
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_hero, -- 列表
		    num = 5, --每行多少列
		    datas = self._args.list, --所有数据
		    item = self.nodes.Panel_shards, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
end

function UIActivityNewYearTip:drawItem( item )

	self:addTouchEventListenerWithType(item,handler(self, self.select))

	local Text_heroname = g_seekWidgetByName(item,"Text_heroname")
	local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem")

	Text_heroname:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
	g_setLabelScale(Text_heroname)
	if not item.nitem then
		local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count}})
		Panel_heroitem:addChild(nitem)
		item.nitem = nitem
	end

	if self.selectId == item.data.configid then
		item.nitem:setSelect(true)
	else
		item.nitem:setSelect(false)
	end
end

function UIActivityNewYearTip:select( sender )
	if #self._args.list == 1 then
		return g_showTipsById(2131)
	end
	if self.selectId == sender.data.configid then
		self.selectId = 0
		self.selectNum = 0
	else
		self.selectId = sender.data.configid
		self.selectNum = sender.data.count
	end
	print("-=-=-=-",self.select)
	for i,v in ipairs(self.nodes.ListView_hero.cells) do
		self:drawItem(v)
	end
end

function UIActivityNewYearTip:choose( ... )
	local reader = activity_pb.MSG_ACTIVITY_SETWISH_REQ() 
	reader.index = self._args.index
	reader.itemid = self.selectId
	reader.itemnum = self.selectNum
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SETWISH_REQ,reader)
end

function UIActivityNewYearTip:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_SETWISH_RESP then
		if reader.returncode == 0 then
			self:close()
		end
	end
end

return UIActivityNewYearTip