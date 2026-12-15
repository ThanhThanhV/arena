local UIMyHeroTreasureRemind = class('UIMyHeroTreasureRemind', UIBase)

function UIMyHeroTreasureRemind:onInit()
	self.csbPath = 'res/ccs/UIMyHeroTreasureRemind.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.suitSure))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_today, handler(self, self.noNotice))
	self.nodes.Image_no_list:hide()
	self.nodes.Text_select_num:setString(string.format(g_getStrById(2480), self._args.scheme.name))
	self.nodes.CheckBox_today.select = false
	self.nodes.CheckBox_today:setSelected(false)
	GameUserDefault.setString('tre_remind_'..g_player.id, 'false')
	local award = self._args.replaceSchme
	local rewardDataNum = #self._args.replaceSchme
	local listView = self.nodes.ListView_treasure
	local panelitem = self.nodes.Panel_treasure
    local margin = listView:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (listView:getContentSize().width - allMargin - panelitem:getContentSize().width*rewardDataNum)/2
    local layout = nil
    listView:removeAllChildren()
    for i,v in ipairs(award) do
        local Panel_item = panelitem:clone()
        local Item = g_seekWidgetByName(Panel_item, 'Panel_item')
        local Text_10 = g_seekWidgetByName(Panel_item, 'Text_10')
        Text_10:setString(v.schme.name)
        local localdata = ItemCache.getItemInfo(v.itemid)
        g_showItemTips(Item, {configid = localdata.configid, netData = localdata})
        local nitem = G_ItemAll:icon({configid = localdata.configid, netData = localdata})
        Item:addChild(nitem)
        local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(listView:getContentSize().width,panelitem:getContentSize().height)
            listView:addChild(layout)
        end
        local x = (i-1)*(Panel_root:getContentSize().width + margin) + boder
        Panel_item:setPosition(cc.p(x,0))
        layout:addChild(Panel_item)
    end
end

function UIMyHeroTreasureRemind:noNotice()
	self:delayFunc(function ()
		if self.nodes.CheckBox_today.select then
			self.nodes.CheckBox_today:setSelected(false)
			self.nodes.CheckBox_today.select = false
			GameUserDefault.setString('tre_remind_'..g_player.id, 'false')
		else
			self.nodes.CheckBox_today:setSelected(true)
			self.nodes.CheckBox_today.select = true
			GameUserDefault.setString('tre_remind_'..g_player.id, 'true')
		end
		dump(GameUserDefault.getString('tre_remind_'..g_player.id))
	end)
end

function UIMyHeroTreasureRemind:suitSure()
	for i,v in ipairs(self._args.replaceSchme) do
		local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
		reader.configid = v.schme.configid
		for j,k in ipairs(v.schme.itemid) do
			local cid
			if k == v.itemid then
				cid = 0
			else
				cid = k
			end
			reader.treasureid:append(cid)
			self._args.replaceSchme[i].schme.itemid[j] = cid --同套多次保存
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
	end
	local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
	reader.configid = self._args.scheme.configid
	for i,v in ipairs(self._args.treasure) do
		reader.treasureid:append(v)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
	self:close()
end

return UIMyHeroTreasureRemind