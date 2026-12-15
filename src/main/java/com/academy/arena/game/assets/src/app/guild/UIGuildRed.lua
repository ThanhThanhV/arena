local UIGuildRed = class("UIGuildRed",UIBase)

function UIGuildRed:onInit()
	self.csbPath = "res/ccs/UIGuildRed.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_amount_des")
	g_seekWidgetByName(self._root,"Text_wishes_des")
	g_seekWidgetByName(self._root,"Text_reward_des")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_red_no")
	g_seekWidgetByName(self._root,"Text_num_des")
	g_seekWidgetByName(self._root,"Text_surplus")
	g_seekWidgetByName(self._root,"Text_surplus_time")
	g_seekWidgetByName(self._root,"Text_rank_no")
	

	self.Text_surplus_time_num = g_seekWidgetByName(self._root,"Text_surplus_time_num")
	self.Text_red_num = g_seekWidgetByName(self._root,"Text_red_num")
	self.Panel_red_no = g_seekWidgetByName(self._root,"Panel_red_no")
	self.Panel_rank_no = g_seekWidgetByName(self._root,"Panel_rank_no")
	g_seekWidgetByName(self.Panel_red_no,"Text_go",handler(self,self.selectSendRed))
	g_seekWidgetByName(self.Panel_rank_no,"Text_go",handler(self,self.selectSendRed))
	self.ListView_rob = g_seekWidgetByName(self._root,"ListView_rob")
	self.ListView_player_rob = g_seekWidgetByName(self._root,"ListView_player_rob")
	self.ListView_rank = g_seekWidgetByName(self._root,"ListView_rank")
	self.Panel_player = g_seekWidgetByName(self._root,"Panel_player")
	self.Panel_player_rob = g_seekWidgetByName(self._root,"Panel_player_rob")

	self.Text_wishes = g_seekWidgetByName(self._root,"Text_wishes")
	self.Text_buy = g_seekWidgetByName(self._root,"Text_buy")
	self.Image_goods = {
		{
			icon = g_seekWidgetByName(self._root,"Image_currency_1"),
			num = g_seekWidgetByName(self._root,"Text_currency_num_1")
		},
		{
			icon = g_seekWidgetByName(self._root,"Image_currency_2"),
			num = g_seekWidgetByName(self._root,"Text_currency_num_2")
		}
	}

	self.Panel_red_show = g_seekWidgetByName(self._root,"Panel_red_show",handler(self,self.hideRedShow)):hide()
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	local btnParms = {
		{
			str1 = g_getStrById(387),
			str2 = g_getStrById(387),
			fontName = "font/kuhei.ttf",
			fontColor1 = cc.c3b(31,35,46),
			fontColor2 = cc.c3b(245,223,200),
			fontSize1 = 20,
			fontSize2 = 20,
		},
		{
			str1 = g_getStrById(388),
			str2 = g_getStrById(388),
			fontName = "font/kuhei.ttf",
			fontColor1 = cc.c3b(31,35,46),
			fontColor2 = cc.c3b(245,223,200),
			fontSize1 = 20,
			fontSize2 = 20,
		},
		{
			str1 = g_getStrById(389),
			str2 = g_getStrById(389),
			fontName = "font/kuhei.ttf",
			fontColor1 = cc.c3b(31,35,46),
			fontColor2 = cc.c3b(245,223,200),
			fontSize1 = 20,
			fontSize2 = 20,
		},
	}
	if FAXINGNAME == 'moya' or FAXINGNAME == "moya2" then
		for i,v in ipairs(btnParms) do
			v.fontSize1 = 14
			v.fontSize2 = 14
		end
	end

	self.Button_issue = g_seekWidgetByName(self._root,"Button_issue",handler(self,self.selectSendRed))
	self.Button_issue.text = self.Button_issue:getChildren()[1]
	self.Button_issue.params = btnParms[1]
	self.Button_rob = g_seekWidgetByName(self._root,"Button_rob",handler(self,self.selectRob))
	self.Button_rob.text = self.Button_rob:getChildren()[1]
	self.Button_rob.params = btnParms[2]
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.selectRank))
	self.Button_rank.text = self.Button_rank:getChildren()[1]
	self.Button_rank.params = btnParms[3]
	
	-- PushManager.addPush(self.Button_rob,PushManager.checkGuildRedPack)
	-- g_setPushPostion(self.Button_rob,-10,-10)
	-- self:showPushImages()
	self.Panel_issue = g_seekWidgetByName(self._root,"Panel_issue")
	self.Panel_rob = g_seekWidgetByName(self._root,"Panel_rob")
	self.Panel_rank = g_seekWidgetByName(self._root,"Panel_rank")

	self.Panel_redpocket = g_seekWidgetByName(self._root,"Panel_redpocket")
	self.Panel_redpocket_get = g_seekWidgetByName(self._root,"Panel_redpocket_get")
	self.ListView_red = g_seekWidgetByName(self._root,"ListView_red")

	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.gotoBuy))
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ) 

	self:addReddot(self.__cname, self.nodes.Button_rob, -12, -10, GuildCache.reddotRedbag, 1)
	self:showReddot()

	self:drawSendRed()
	self:selectSendRed()
end

function UIGuildRed:gotoBuy(sender)
	local data = sender.data
	if data.buycount >= data.buymax then
		g_showTipsById(1091)
		return
	end
	local args = {
        recharId = data.product, --商品id
        productName =data.title, --商品名
        productDes =data.describe, --商品描述
        price = data.costnum, -- 价格
        currency =data.currency, --币种 cyn  usd
        rechargeproduct = data.rechargeproduct,
		commodityid     = data.commodityid,
    }
	g_payFunc(args)		
end

function UIGuildRed:drawSendRed( ... )
	self.ListView_red:removeAllItems()
	self.selectSendRedIndex = self.selectSendRedIndex or 1
	for i,v in ipairs(RechargeCache.getGuildRedPack()) do
		local Panel_redpocket = self.Panel_redpocket:clone()
		local Image_type = g_seekWidgetByName(Panel_redpocket,"Image_type")
		local Text_name = g_seekWidgetByName(Panel_redpocket,"Text_name")
		local Image_mask = g_seekWidgetByName(Panel_redpocket,"Image_mask"):hide()
		local Image_soldout = g_seekWidgetByName(Panel_redpocket,"Image_soldout"):hide()
		local Text_buy_num = g_seekWidgetByName(Panel_redpocket,"Text_buy_num")
		Panel_redpocket.Image_select = g_seekWidgetByName(Panel_redpocket,"Image_select")
		Panel_redpocket.Image_select:removeAllChildren()
		-- local ef = g_playUIeffect(1271)
		-- ef:setPosition(Panel_redpocket.Image_select:getContentSize().width/2,Panel_redpocket.Image_select:getContentSize().height/2)
		-- Panel_redpocket.Image_select:addChild(ef)
		local Image_redpocket_bg = g_seekWidgetByName(Panel_redpocket,"Image_redpocket_bg")

		g_loadTextureByCode(Image_redpocket_bg,"res/icon/UIGuild/guild_red_"..v.icon ..".png",self)

		Image_type:loadTexture("ui_guildred_".. v.icon ..".png",1)
		Text_name:setString(v.title)
		Panel_redpocket.data = v
		Panel_redpocket.selectSendRedIndex =i
		Text_buy_num:setString(string.format(g_getStrById(270),v.buymax - v.buycount.."/"..v.buymax))
		UIBase:addTouchEventListenerWithType(Panel_redpocket,handler(self,self.touchSelectPanel))
		if v.buycount >= v.buymax then
			Image_soldout:show()
			Image_mask:show()
		end
		if i == self.selectSendRedIndex then
			self:touchSelectPanel(Panel_redpocket)
			Panel_redpocket.Image_select:show()
			self.Button_buy.data = v
		else
			Panel_redpocket.Image_select:hide()
		end
		self.ListView_red:pushBackCustomItem(Panel_redpocket)
	end
end

function UIGuildRed:getLocalDataByType(_type)
	for i,v in ipairs(g_tabSrc("TAB_GuildRedEnvelope")) do
		if v.TypeId == _type then
			return v
		end
	end
end

function UIGuildRed:getRechargeDataByType(_type)
	for i,v in ipairs(RechargeCache.getGuildRedPack()) do
		if v.rechargetype == _type then
			return v
		end
	end
end

function UIGuildRed:touchSelectPanel(sender)
	if sender.selectSendRedIndex == self.selectSendRedIndex and self.Button_buy.data then
		return
	end
	self.selectSendRedIndex = sender.selectSendRedIndex
	local data = sender.data
	local localData = self:getLocalDataByType(data.rechargetype)
	-- TAB_GuildRedEnvelope[-1] = {'s_Name', 'CountDown', 'Issued', 'ItemId', 'ItemCount', 'Min', 'Parameter', 'ItemFixedId', 'ItemFixedCount', 'Value', 'TypeId'}

	local goods = {
		{
			itemId = localData.ItemId,
			itemNum = localData.ItemCount
		},
		{
			itemId = localData.ItemFixedId,
			itemNum = localData.ItemFixedCount
		},
	}

	for i,v in ipairs(goods) do
		local icon = g_tab("TAB_Item",v.itemId,"Icon")
		g_loadTextureByCode(self.Image_goods[i].icon,"res/icon/Item/item_"..icon..".png",self)
		self.Image_goods[i].num:setString(v.itemNum)
	end
	
	self.Text_wishes:setString(data.describe)
	self.ListView_reward:removeAllItems()
	g_createListViewItemWidth(self, self.ListView_reward, 1, data.award, self.Panel_item, handler(self, self.drawRItem), #data.award)
	
	self.Text_buy:setString(g_getChannelPaypriceByPaydata(data)..g_getStrById(387))

	for i,v in ipairs(self.ListView_red:getItems()) do
		if v.selectSendRedIndex == self.selectSendRedIndex then
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	
	self.Text_red_num:setString(localData.Issued)
	self.Button_buy.data = data
end

function UIGuildRed:drawRItem(item)
	local nitem = G_ItemAll:icon({configid = item.data.objid, netData = {count =item.data.num} })
	item:setScale(0.82)
	nitem:setScale(0.82)
	item:addChild(nitem)
	g_showItemTips(item, {configid = item.data.objid, netData = {count =item.data.num} })
end

function UIGuildRed:selectSendRed( ... )
	self.Panel_issue:show()
	self.Panel_rob:hide()
	self.Panel_rank:hide()

	self.Button_issue:setBright(false)
	self.Button_rob:setBright(true)
	self.Button_rank:setBright(true)
	self:setBtnState1(self.Button_issue)
	self:setBtnState2(self.Button_rob)
	self:setBtnState2(self.Button_rank)

end

function UIGuildRed:selectRob( ... )
	self.Panel_issue:hide()
	self.Panel_rob:show()
	self.Panel_rank:hide()

	self.Button_issue:setBright(true)
	self.Button_rob:setBright(false)
	self.Button_rank:setBright(true)
	self:setBtnState2(self.Button_issue)
	self:setBtnState1(self.Button_rob)
	self:setBtnState2(self.Button_rank)

	self:showRob()
end

function UIGuildRed:updateItem(cell)
	local _root = cell.root
	local data = cell.data 
	if not _root or not data then
		return
	end

	local Image_type = g_seekWidgetByName(_root,"Image_type")
	local Text_name = g_seekWidgetByName(_root,"Text_name")
	local Image_mask = g_seekWidgetByName(_root,"Image_mask"):hide()
	local Image_over = g_seekWidgetByName(_root,"Image_over")
	local Image_get = g_seekWidgetByName(_root,"Image_get")
	local Text_buy_num = g_seekWidgetByName(_root,"Text_buy_num")
	Text_buy_num:setString(g_getStrById(501)..data.playername)
	

	if data.isrob then
		Image_get:show()
	else
		Image_get:hide()
	end

	if data.maxNum - #data.member >0 then
		Image_over:hide()
	else
		Image_over:show()
		Image_get:hide()
	end

	if data.isrob or data.maxNum - #data.member == 0 then
		Image_mask:show()
	else
		Image_mask:hide()
	end
	_root.data = data
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.showRobPack))

	local data = g_tab("TAB_GuildRedEnvelope",data.configid)
	local rechargeData = self:getRechargeDataByType(data.TypeId)

	local Image_redpocket_bg = g_seekWidgetByName(_root,"Image_redpocket_bg")

	g_loadTextureByCode(Image_redpocket_bg,"res/icon/UIGuild/guild_red_"..rechargeData.icon ..".png",self)
	Image_type:loadTexture("ui_guildred_".. rechargeData.icon ..".png", 1)
	Text_name:setString(rechargeData.title)
end

function UIGuildRed:showRobPack(sender)
	dump(sender.data)
	self.robData = sender.data
	print("------",self.robData.maxNum - #self.robData.member , g_server_time , self.robData.endTime)

	if self.robData.maxNum - #self.robData.member > 0 and g_server_time < self.robData.endTime and not self.robData.isrob then
		local reader = faction_pb.MSG_FACTION_REDENVELOPE_ROB_REQ()
		reader.redenvelopeid = self.robData.id 
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REDENVELOPE_ROB_REQ,reader)
		self.Panel_red_show:hide()
	else	
		self:drawRedPackOpenInfo()
	end
end

function UIGuildRed:drawRedPackOpenInfo()
	self.Panel_red_show:show()
	local data = g_tab("TAB_GuildRedEnvelope",self.robData.configid)
	local rechargeData = self:getRechargeDataByType(data.TypeId)

	local Text_name_get = g_seekWidgetByName(self.Panel_red_show,"Text_name_get")
	local Text_red_des = g_seekWidgetByName(self.Panel_red_show,"Text_red_des")
	local Text_player_give = g_seekWidgetByName(self.Panel_red_show,"Text_player_give")
	Text_player_give:setString(self.robData.playername..string.format(g_getStrById(400),''))
	local Image_hero_head = g_seekWidgetByName(self.Panel_red_show,"Image_hero_head")
	local Text_surplus_num = g_seekWidgetByName(self.Panel_red_show,"Text_surplus_num")
	g_setPlayerIcon(self,Image_hero_head,self.robData.headid,self.robData.headframe)

	local Text_lv = g_seekWidgetByName(self.Panel_red_show,"Text_lv")
	
	Text_name_get:setString(rechargeData.title)
	Text_red_des:setString(rechargeData.describe)
	-- Text_lv:setString(self.robData.lv)
	Text_lv:setString("")
	Text_surplus_num:setString(self.robData.maxNum - #self.robData.member.."/"..self.robData.maxNum)

	local str = g_getTimeLoadString(self.robData.endTime)
	self.Text_surplus_time_num:setString(str)


	self.ListView_player_rob:removeAllItems()

	local best = 0
	for i,v in ipairs(self.robData.member) do
		best = math.max(best,v.num)
	end

	local haveBest = false
	for i,v in ipairs(self.robData.member) do
		local Panel_player_rob = self.Panel_player_rob:clone()
		local Image_best = g_seekWidgetByName(Panel_player_rob,"Image_best")
		local Image_my = g_seekWidgetByName(Panel_player_rob,"Image_my")
		local Image_others = g_seekWidgetByName(Panel_player_rob,"Image_others")
		local Image_my_get = g_seekWidgetByName(Panel_player_rob,"Image_my_get")
		local Image_currency_rob_num_1 = g_seekWidgetByName(Panel_player_rob,"Image_currency_rob_num_1")
		local Image_currency_rob_num_2 = g_seekWidgetByName(Panel_player_rob,"Image_currency_rob_num_2"):hide()
		local Image_currency_rob_1 = g_seekWidgetByName(Panel_player_rob,"Image_currency_rob_1")
		local Image_currency_rob_2 = g_seekWidgetByName(Panel_player_rob,"Image_currency_rob_2"):hide()
		local Text_playername_get = g_seekWidgetByName(Panel_player_rob,"Text_playername_get")
		local Text_time_get = g_seekWidgetByName(Panel_player_rob,"Text_time_get")
		local Image_hero_head = g_seekWidgetByName(Panel_player_rob,"Image_hero_head")
		g_setPlayerIcon(self,Image_hero_head,v.headid,v.headframe)
		local timeDa = os.date("*t",v.create_time)
		local timeStr = string.format("%d/%d/%0d %0d:%02d:%02d",timeDa.year,timeDa.month,timeDa.day,timeDa.hour,timeDa.min,timeDa.sec)


		Text_time_get:setString(timeStr)
		Text_playername_get:setString(v.name)
		local Icon = g_tab("TAB_Item",data.ItemId,"Icon")
		g_loadTextureByCode(Image_currency_rob_1, 'res/icon/Item/item_'..Icon..".png",self)
		local Icon2 = g_tab("TAB_Item",data.ItemFixedId,"Icon")
		g_loadTextureByCode(Image_currency_rob_2, 'res/icon/Item/item_'..Icon2..".png",self)
		Image_currency_rob_num_1:setString(v.num)
		Image_currency_rob_num_2:setString(data.ItemFixedCount/data.Issued)
		if v.num == best and self.robData.maxNum - #self.robData.member == 0 and not haveBest then
			Image_best:show()
			haveBest = true
		else
			Image_best:hide()
		end
		if v.id == g_player.id then
			Image_my:show()
			Image_my_get:show()
			Image_others:hide()
		else
			Image_my:hide()
			Image_my_get:hide()
			Image_others:show()
		end
		self.ListView_player_rob:pushBackCustomItem(Panel_player_rob)
	end
end

function UIGuildRed:update()
	if self.robData and self.robData.endTime then
		local str = g_getTimeLoadString(self.robData.endTime)
		self.Text_surplus_time_num:setString(str)
	end
end

function UIGuildRed:updateItems()
	for i,v in ipairs(self.robCells) do
		self:updateItem(v)
	end
end

function UIGuildRed:showRob( ... )
	print("line 402 uildCache.redPackData == ", #GuildCache.redPackData)
	if #GuildCache.redPackData == 0 then
		self.Panel_red_no:show()
	else
		self.Panel_red_no:hide()
	end


	local num = 3
	local boder = 0
	local layout = nil
	local listViewWidth = self.ListView_rob:getContentSize().width
	local hero_bg_width = self.Panel_redpocket_get:getContentSize().width
	local hero_bg_height = self.Panel_redpocket_get:getContentSize().height
	self.ListView_rob:removeAllItems()
	self.robCells = {}
	table.sort( GuildCache.redPackData,function (a,b)
		return a.robSort < b.robSort --and a.maxNum - #a.member > b.maxNum - #b.member
	end)

	local indexNum = 1
	for i,v in ipairs(GuildCache.redPackData) do
		if g_server_time < v.endTime then
			local item = ListCell:create(self.Panel_redpocket_get,v,indexNum,100,handler(self,self.updateItem))
			if boder == 0 then
				boder = (listViewWidth - num*hero_bg_width) / (num - 1)
			end
			if indexNum % num  == 1 then
				layout = ccui.Layout:create()
				layout:setContentSize(listViewWidth,hero_bg_height)
			end
			local index = indexNum%num
			if indexNum % num == 0 then
				index = num
			end
			item:setPosition((index-1)*(hero_bg_width+ boder ),0)
			indexNum = indexNum + 1
			layout:addChild(item)
			table.insert(self.robCells,item)
			if not layout:getParent() then
				self.ListView_rob:pushBackCustomItem(layout)
			end
		end
	end
		
end

function UIGuildRed:selectRank( ... )
	self.Panel_issue:hide()
	self.Panel_rob:hide()
	self.Panel_rank:show()

	self.Button_issue:setBright(true)
	self.Button_rob:setBright(true)
	self.Button_rank:setBright(false)
	self:setBtnState2(self.Button_issue)
	self:setBtnState2(self.Button_rob)
	self:setBtnState1(self.Button_rank)

	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REDENVELOPE_RANK_REQ)
end

function UIGuildRed:showRank()
	if #self.rankInfo == 0 then
		self.Panel_rank_no:show()
	else
		self.Panel_rank_no:hide()
	end
	self.ListView_rank:removeAllItems()
	for i,v in ipairs(self.rankInfo) do
		-- printLog(v)
		local Panel_player = self.Panel_player:clone()
		local Image_first = g_seekWidgetByName(Panel_player,"Image_first")
		local Image_other = g_seekWidgetByName(Panel_player,"Image_other")
		local Image_rank = g_seekWidgetByName(Panel_player,"Image_rank")
		local Text_rank = g_seekWidgetByName(Panel_player,"Text_rank")
		local Image_hero_head = g_seekWidgetByName(Panel_player,"Image_hero_head")
		local Text_player_name = g_seekWidgetByName(Panel_player,"Text_player_name")

		local Text_title_value = g_seekWidgetByName(Panel_player,"Text_title_value")
		local Text_title_red = g_seekWidgetByName(Panel_player,"Text_title_red")
		local Text_title_value_num = g_seekWidgetByName(Panel_player,"Text_title_value_num")
		local Text_title_red_num = g_seekWidgetByName(Panel_player,"Text_title_red_num")
		
		if v.playerid == g_player.id then
			Image_first:show()
			Image_other:hide()
		else
			Image_first:hide()
			Image_other:show()
		end
		Text_title_value_num:setString(v.total)
		Text_title_red_num:setString(v.count)
		Text_player_name:setString(v.playername)
		g_setPlayerIcon(self,Image_hero_head,v.headid,v.headframe)
		if i<4 then
			Image_rank:show()
			Text_rank:hide()
			Image_rank:loadTexture(string.format("number_%d.png", i), 1)
			Image_rank:ignoreContentAdaptWithSize(true)
		else
			Image_rank:hide()
			Text_rank:show()
			Text_rank:setString(i)
		end

		self.ListView_rank:pushBackCustomItem(Panel_player)
	end
end

function UIGuildRed:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
		g_openDlgWithName("UIReward", DlgManager._border, reader.award)
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
	elseif msgId ==msg_pb.MSGID_RECHARGE_GETRECHARGELIST_RESP then
		self:drawSendRed()
	elseif msgId == msg_pb.MSGID_FACTION_REDENVELOPE_ROB_RESP then

		local effect = GameEffect.createEffect(self,4, 52, nil, function() 
			self:drawRedPackOpenInfo()
			g_openDlgWithName("UIReward", DlgManager._border, reader.award)
		end, true, false)
		effect:setPosition(cc.p(self.nodes.Panel_get_effect:getContentSize().width / 2, self.nodes.Panel_get_effect:getContentSize().height / 2))
		effect:setAnimation(0,"animation",true)
		effect:addTo(self.nodes.Panel_get_effect)

		self:updateItems()
	elseif msgId == msg_pb.MSGID_FACTION_REDENVELOPE_RANK_RESP then
		if reader.returncode == 0 then
			self.rankInfo = reader.note
			self:showRank()
		end
	end
end


function UIGuildRed:hideRedShow()
	self.Panel_red_show:hide()
end

return UIGuildRed

