local UIStandChange = class("UIStandChange",UIBase)

function UIStandChange:onInit()
	self.csbPath = "res/ccs/UIStandChange.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_mis",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_choose",handler(self,self.sure))
	dump(self._args.data)
	self.heroData = self._args.heroData
	self.heroStandDate = HeroCache.getHeroStandByid(self.heroData.id)
	self.StandGradeData = g_tabSrc("TAB_StandGrade")
	for i,v in ipairs(g_tabSrc("TAB_Stand")) do
		if v.Hero == self.heroData.configid then
			self.standData = v
		end
	end
	self.curStandLevelData = self._args.curStandLevelData or self:getCurLevelInfo()
	self.nodes.Image_diamond:hide()
	self.nodes.Text_num:hide()
	self.nodes.Text_choose:hide()
	g_gray(self.nodes.Button_choose)
	-- self.nodes.Text_select_num:setString()
	local Text_select_num_rich = g_createRichLabelByCopy(self.nodes.Text_select_num,string.format( g_getStrById(4345),g_tab("TAB_Hero",self.heroData.configid,"s_Name")))
	Text_select_num_rich:setContentSize(self.nodes.Text_select_num:getContentSize().width, 0)
	Text_select_num_rich:ignoreContentAdaptWithSize(false)
	Text_select_num_rich:formatText()
	if next(self.curStandLevelData.u_ReturnCost) then
		self.costId = self.curStandLevelData.u_ReturnCost[1][1]
		self.costNum = self.curStandLevelData.u_ReturnCost[1][2]
		g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",self.costId ,"Icon")..".png",self)
		self.nodes.Text_num:setString(g_getBigNumString(self.curStandLevelData.u_ReturnCost[1][2]))
	else
		self.nodes.Image_diamond:hide()
		self.nodes.Text_num:hide()
		self.nodes.Text_choose:setPosition(self.nodes.Button_choose:getContentSize().width / 2 , self.nodes.Button_choose:getContentSize().height / 2)
	end
	self.entertime = g_server_time + 3
	local data = self:calReProp()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_hero, -- 列表
	    num = 5, --每行多少列
	    datas = data, --所有数据
	    item = self.nodes.Panel_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #data -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIStandChange:upDateList(item)
	local data = item.data
	local nItem = G_ItemAll:icon({configid = data.configid,netData = data })
	item:addChild(nItem)
	g_showItemTips(item,data)
end

function UIStandChange:sure()
	if self.costId and ItemCache.getItemCount(self.costId) < self.costNum then
		g_showItemNotEnough(self.costId)
		return
	end
	local reader = stand_pb.MSG_STAND_RESET_REQ()
	reader.heroid = self.heroData.id
	NetWorkManager.sendMsg(msg_pb.MSGID_STAND_RESET_REQ,reader)
end

function UIStandChange:getCurLevelInfo()
	for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
		if v.LvType == self.standData.LvType and self.heroStandDate.rushcount == v.Level then
			return v
		end
	end
end

function UIStandChange:calReProp()
	local data = {}
	for i,v in ipairs(self.standData.u_ActivateCost) do
		data[v[1]] = data[v[1]] or {}
		data[v[1]].configid = v[1]
		data[v[1]].count = v[2] + (data[v[1]].count or 0)
	end
	for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
		if v.LvType == self.standData.LvType and self.heroStandDate.rushcount > v.Level then
			for _i,_v in ipairs (v.u_Cost) do
				data[_v[1]] = data[_v[1]] or {}
				data[_v[1]].configid = _v[1]
				data[_v[1]].count = _v[2] + (data[_v[1]].count or 0)
			end
		end
	end
	for i,v in ipairs(self.StandGradeData) do
		if v.Stand == self.standData.id then
			if v.Grade < self.heroStandDate.grade then
				for _i,_v in ipairs (v.u_Cost) do
					data[_v[1]] = data[_v[1]] or {}
					data[_v[1]].configid = _v[1]
					data[_v[1]].count = _v[2] + (data[_v[1]].count or 0)
				end
			end
		end
	end
	local info = {}
	for i,v in pairs(data) do
		table.insert(info,v)
	end
	return info
end

function UIStandChange:update()
	if self.entertime and g_server_time < self.entertime then
		self.nodes.Text_time:setString(string.format(g_getStrById(4472), (self.entertime - g_server_time)))
	else
		if self.nodes.Text_time:isVisible() then
			self.nodes.Text_time:hide()
			self.nodes.Image_diamond:show()
			self.nodes.Text_num:show()
			self.nodes.Text_choose:show()
			g_disGray(self.nodes.Button_choose)
			self.nodes.Button_choose:setEnabled(true)
			if not self.costId then
				self.nodes.Image_diamond:hide()
				self.nodes.Text_num:hide()
			end
		end
	end
end

function UIStandChange:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_STAND_RESET_RESP and reader.returncode == 0 then
		local data,index = HeroCache.getHeroStandByid(self.heroData.id)
        if HeroCache.StandData[index] then
            table.remove(HeroCache.StandData,index)
        end
        self:close()
	end
end

return UIStandChange
