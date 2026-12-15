local UIActivityTitlePrivateChoose = class("UIActivityTitlePrivateChoose",UIBase)

function UIActivityTitlePrivateChoose:onInit()
    self.csbPath = "res/ccs/UIActivityTitlePrivateChoose.csb"
	self:createNode(nil,false)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.rule = self._args.rule
	dump(self.rule)
	self.gmid = self._args.gmid
	self.temp = self._args.temp or 1
	self.Panel_items = {}
	self.chooseitem = {}
	self.selectItem = {}
	self.selectindex = 1
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item_0",handler(self,self.addItem))
	dump(self.Panel_item)
	for i=1,3 do
		local Panel_unfixed = g_seekWidgetByName(self._root,"Panel_unfixed_"..i)
		local Image_choose = g_seekWidgetByName(Panel_unfixed,"Image_choose"):hide()
		local Panel_item = g_seekWidgetByName(Panel_unfixed,"Panel_item",handler(self,self.selectbox))
		Panel_item.index = i
		table.insert(self.chooseitem,Image_choose)
		table.insert(self.Panel_items,Panel_item)
	end
	self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip")
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
		for i,v in ipairs(self.rule.award) do
			if i > 1 then
				for _i,_v in ipairs(self.rule.rewardpool[i-1].award) do
					if v.configid == _v.configid then
						self.selectItem[i-1] = _i
						self.selectindex = i - 1
						self:drawItem({configid = v.configid,count = v.count})
					end
				end

			end
		end
	self:selectbox({index = self.temp})
end

function UIActivityTitlePrivateChoose:drawUI()
	self.awardItem = {}
	local data = self.rule.rewardpool[self.selectindex]
	if not data.award and #data.award < 1 then
		return
	end
	self.ListView_equip:removeAllChildren()
	self.ListView_equip:stopAllActions()
	dump(data.award)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_equip, -- 列表
	    num = 5, --每行多少列
	    datas = data.award, --所有数据
	    item = self.Panel_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data.award, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #data.award -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end
function UIActivityTitlePrivateChoose:drawItem(sender)
	self.Panel_items[self.selectindex]:removeAllChildren()
	local nItem = G_ItemAll:icon({configid = sender.configid,netData = {count = sender.count}})
	self.Panel_items[self.selectindex]:addChild(nItem)
end

function UIActivityTitlePrivateChoose:ishasCard(id)
	for i,v in ipairs(CardCache.info) do
        if id == v.configid then
            return v
        end
    end
end

function UIActivityTitlePrivateChoose:setItem(item)
	local Image_black = g_seekWidgetByName(item,"Image_black"):hide()
	local Panel_icon = g_seekWidgetByName(item,"Panel_icon",handler(self,self.addItem))
	local Image_own_black = g_seekWidgetByName(item,"Image_own_black"):hide()
	local cardData = g_tab("TAB_Item", item.data.configid)
	 if self:ishasCard(cardData.TotemID) and tonumber( cardData.ItemType) == 11001 then
	 	Image_own_black:show()
	 else
	 	Image_own_black:hide()
	 end
	 if self.selectItem[self.selectindex] == item.index then
		Image_black:show()
		if self:ishasCard(cardData.TotemID) and tonumber( cardData.ItemType) == 11001 then
			Image_own_black:hide()
		end
	end
	local nItem = G_ItemAll:icon({configid = item.data.configid , netData = item.data})
	Panel_icon.index = item.index
	Panel_icon.configid = item.data.configid
	Panel_icon.count = item.data.count
	Panel_icon.Image_own_black = Image_own_black
	Panel_icon:addChild(nItem)
	table.insert(self.awardItem,item)
    Panel_icon:onTouch(function(state)
		if state.name == "began" then
			self.tipdata = {}
			self.item = Panel_icon
			self.tipdata.data = item.data
			self.starTime = g_server_time
		elseif state.name == "ended" then
			self.starTime = nil
			if not g_manager:find("UITipsItem") then
				self:addItem(Panel_icon)
			end
		elseif state.name == "cancelled" then
			self.starTime = nil
		end
	end)
end

function UIActivityTitlePrivateChoose:update()
	if self.starTime and g_server_time - self.starTime > 0.5 then
		-- g_showItemTips(self.item,{configid = self.tipdata.configid,netData = {count = self.tipdata.count} })
		if  tonumber( g_tab("TAB_Item",self.tipdata.data.configid,"ItemType")) == 11001 then
			g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", self.tipdata.data.configid, 'TotemID'), grade = 1, lv = 1}})
		elseif tonumber(g_tab("TAB_Item",self.tipdata.data.configid,"ItemType")) == 12001 then
			g_openDlgWithName("UITipsDuelCard",DlgManager._tips, {data = {configid = self.tipdata.data.configid}, hidetabs = true})
		else
			g_openDlgWithName("UITipsItem",DlgManager._tips,{configid = self.tipdata.data.configid,netData = self.tipdata.data })
		end
		self.starTime = nil
	end
end

function UIActivityTitlePrivateChoose:addItem(sender)
	-- dump(self.awardItem)
	-- dump(sender.index)
	if self.selectItem[self.selectindex] then
		g_seekWidgetByName(self.awardItem[self.selectItem[self.selectindex]],"Image_black"):hide()
		local configid = self.awardItem[self.selectItem[self.selectindex]].data.configid
		if self:ishasCard(g_tab("TAB_Item", configid, 'TotemID')) and tonumber( g_tab("TAB_Item",configid,"ItemType")) == 11001 then
			g_seekWidgetByName(self.awardItem[self.selectItem[self.selectindex]],"Image_own_black"):show()
		end
	end
	self.selectItem[self.selectindex] = sender.index
	g_seekWidgetByName(self.awardItem[sender.index],"Image_black"):show()
	if self:ishasCard(g_tab("TAB_Item", sender.configid, 'TotemID')) and tonumber( g_tab("TAB_Item",sender.configid,"ItemType")) == 11001 then
		sender.Image_own_black:hide()
	end
	self:drawItem(sender)
	dump(self.selectItem)
end

function UIActivityTitlePrivateChoose:selectbox(sender)
	if self.frist and self.selectindex == sender.index then
		return
	end
	if self.selectindex then
		self.chooseitem[self.selectindex]:hide()
	end
	self.chooseitem[sender.index]:show()
	self.selectindex = sender.index
	self.frist = true

	self:drawUI()

end

function UIActivityTitlePrivateChoose:sure()
	dump("选中个数",#self.selectItem)
	dump(self.selectItem)
	local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
	reader.gmid = self.gmid
	reader.index = self.rule.index
	for i=1,3 do
		if self.selectItem[i] then
			reader.param:append(self.selectItem[i])
		else
			reader.param:append(0)
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
end

function UIActivityTitlePrivateChoose:onMessage(msgId,reader)

	if msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
		if reader.returncode == 0 then
			self:close()
			-- g_manager:find("UIActivityTitlePrivate"):drawUI()
		end
	end
end

return UIActivityTitlePrivateChoose