local UITowerRaceMessage = clasee("UITowerRaceMessage",UIBase)

function UITowerRaceMessage:onInit()
	self.csbPath = "res/ccs/UITowerRaceMessage.csb"
	self:createNode()
	self.layer = self._args.layer
	
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_33.png",self)

	g_seekWidgetByName(self._root,"Text_rec_fight")
	g_seekWidgetByName(self._root,"Text_fast")
	g_seekWidgetByName(self._root,"Text_low_fight")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_video")
	g_seekWidgetByName(self._root,"Text_tips")
	g_seekWidgetByName(self._root,"Text_challenge")
	g_seekWidgetByName(self._root,"Text_raiding")
	g_seekWidgetByName(self._root,"Text_raiding_cost_num")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
	self.Button_video = g_seekWidgetByName(self._root,"Button_video",handler(self,self.lookVedio))
	if g_is_ios_check then
		self.Button_video:hide()
	end
	self.vipTime = {}
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == 10022  then
			table.insert( self.vipTime, v )
		end
	end

	local reader = tower_pb.MSG_TOWER_INFO_REQ()
	reader.layer = self.layer
	NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_INFO_REQ,reader)
	self:drawReward()
	self:drawUI()
end

function UITowerRaceMessage:lookVedio( ... )
	g_openDlgWithName("UITowerVideo",nil,{loglist = self.logList})
end

function UITowerRaceMessage:drawPlayerName( ... )
	self.Text_fast_name = g_seekWidgetByName(self._root,"Text_fast_name")
	self.Text_low_name = g_seekWidgetByName(self._root,"Text_low_name")

	if #self.logList == 0 then
		self.Text_fast_name:setString(g_getStrById(517))
		self.Text_low_name:setString(g_getStrById(517))
	else
		self.Text_fast_name:setString(g_name_decode( self.logList[2].name))
		self.Text_low_name:setString(g_name_decode( self.logList[1].name))
	end

	-- if self.logList[1] then
	-- 	self.Text_fast_name:setString(self.logList[1].name)
	-- else
	-- 	self.Text_fast_name:setString(g_getStrById(517))
	-- end

	-- self.Text_low_name:setString(self:getFightMinName() or g_getStrById(517))
end

function UITowerRaceMessage:getFightMinName()
	local fight = 0
	local name = nil
	for i,v in ipairs(self.logList) do
		--printLog(v)
		if fight == 0 then
			fight = v.fightpower
			name = v.name
		else
			fight = math.min(fight,v.fightpower)
			name = v.name
		end
	end

	return name
end

function UITowerRaceMessage:drawReward( ... )
	local FirstDrop = g_tab("TAB_ClimbTower",self.layer,"FirstDrop")
	local ResDrop = g_tab("TAB_ClimbTower",self.layer,"ResDrop")
	
	local data1 = g_getRewardByDropId(FirstDrop)
	local data2 = g_getRewardByDropId(ResDrop)
	local datas = {}
	if self.layer >= g_player.tower_process+1 then
		for i,v in ipairs(data1) do
			v.isFirst = true
			table.insert(datas,v)
		end
		for i,v in ipairs(data2) do
			table.insert(datas,v)
		end
	else
		for i,v in ipairs(data2) do
			table.insert(datas,v)
		end
	end
	
	g_createListViewItemWidth(self.ListView_goods,self.ListView_goods,1,datas,self.Panel_goods,handler(self,self.drawItem))
end

function UITowerRaceMessage:drawItem(item)
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local Image_55 = g_seekWidgetByName(item,"Image_55")
	local nitem = G_ItemAll:icon({configid = item.data.itemId,netData = {count = item.data.itemNum},nogetway = true})
	if item.data.isFirst then
		Image_55:show()
	else
		Image_55:hide()
	end
	g_showItemTips(Panel_item,{configid =item.data.itemId,nogetway = true})

	Panel_item:addChild(nitem)
end

function UITowerRaceMessage:drawUI( ... )
	local Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.openLine)):hide()
	local Button_raiding = g_seekWidgetByName(self._root,"Button_raiding",handler(self,self.raidingFunc)):hide()
	Button_raiding.index = 1
	local Button_raiding_cost = g_seekWidgetByName(self._root,"Button_raiding_cost",handler(self,self.raidingFunc)):hide()
	Button_raiding_cost.index = 2
	local Text_raiding_cost = g_seekWidgetByName(self._root,"Text_raiding_cost")
	local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	local price = u_Price[g_player.tower_buy_count+1] or u_Price[#u_Price]
	Text_raiding_cost:setString(price)
	self.price = price
	if self.layer == g_player.tower_process+1 then -- 当前
		Button_challenge:show()
	elseif self.layer > g_player.tower_process+1 then -- 下一关 锁住
	else
		if g_player.tower_curr_count <= 0 then
			Button_raiding_cost:show()
		else
			Button_raiding:show()
		end
	end
	local Text_rec_fight_num = g_seekWidgetByName(self._root,"Text_rec_fight_num")
	Text_rec_fight_num:setString(g_tab("TAB_ClimbTower",self.layer,"FightValueRecommend"))

end

function UITowerRaceMessage:openLine(sender)
	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2})
	self:close()
end


function UITowerRaceMessage:raidingFunc(sender)
	if g_player.tower_buy_count >= self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1] then
		g_showTipsById(g_getStrById(887))
		return 
	end
	if self.price and ItemCache.getItemCount(8002)<self.price	then
		g_showItemNotEnough(8002)
		return 
	end
	local fuc = function()
		local reader = tower_pb.MSG_TOWER_FASTCHALLENGE_REQ()
		reader.layer = self.layer
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_FASTCHALLENGE_REQ,reader)	
	end
	if sender.index == 2 then
		g_openDlgWithName("UISureAgain"):setData( string.format( g_getStrById(908),8002,self.price,self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1]- g_player.tower_buy_count),function ()
	        fuc()
	    end,nil,1)
	else
		fuc()
	end
	
end

function UITowerRaceMessage:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_INFO_RESP then
		if reader.returncode == 0 then
			self.logList = reader.loglist --1最低 2最近
			self:drawPlayerName()
		end
	elseif msgId == msg_pb.MSGID_TOWER_FASTCHALLENGE_RESP then
		if reader.returncode == 0 then
			self:drawUI()
		end
	end
end


return UITowerRaceMessage