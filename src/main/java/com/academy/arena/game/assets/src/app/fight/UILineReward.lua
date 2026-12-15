local UILineReward = class("UILineReward",UIBase)

function UILineReward:onInit()
    self.csbPath = "res/ccs/UILineReward.csb"
    self:createNode()

    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Text_today_fight_des = g_seekWidgetByName(self._root,"Text_today_fight_des")
    self.Text_today_fight_num = g_seekWidgetByName(self._root,"Text_today_fight_num")
	g_loadTextureByCode(self.nodes.Image_22,"res/icon/UITitle/title_14.png",self)
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item",handler(self,self.getReward))

	self:drawRewardList()
end

function UILineReward:drawRewardList( ... )
	self.ListView_goods:stopAllActions()
	self.ListView_goods:removeAllChildren()
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_HangupTime")) do
		table.insert(datas,v)
	end
	g_createListViewItem(self.ListView_goods,self.ListView_goods,4,datas,self.Panel_item,handler(self,self.updateCell))
	-- PushManager.checkPushs()
end

function UILineReward:getReward(sender)
	print("sender.cantGetReward",sender.cantGetReward)
	if not sender.cantGetReward then
		if sender.idIndex == 3 then
			if g_tab("TAB_Item",sender.data.u_Itemid[1]).ButtonType ~= 5 then
		        local data = table.clone(g_tab("TAB_Item",sender.data.u_Itemid[1]))
		        data.configid = sender.data.u_Itemid[1]
		        data.nogetway = true
		        g_openDlgWithName("UITipsItem",nil,data)
		    end
		end
		return
	end

	local reader = player_pb.MSG_PLAYER_ONLINE_AWARD_REQ()
	reader.configid = sender.id
	reader.is_auto = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_ONLINE_AWARD_REQ,reader)
end

function UILineReward:updateCell(item)
	local Image_get = g_seekWidgetByName(item,"Image_get")
	local Panel_effect = g_seekWidgetByName(item,"Panel_get_effect")
	Panel_effect:removeAllChildren()
	local Panel_item_1 = g_seekWidgetByName(item,"Panel_item_1")
	Panel_item_1:removeAllChildren()
	item.id = item.index

	for i,v in ipairs(item:getChildren()) do 
		if v:getName() == 'Image_get' then
			Image_get = v
		end
	end

	local time = PlayerCache.getOnlineTime()

	local itemData = {}
	itemData.count = item.data.u_Itemid[2]
	-- itemData.star = itemData.Star
	itemData.star = g_tab("TAB_Item",item.data.u_Itemid[1],"Star")
	local nitem = G_ItemAll:icon({configid = item.data.u_Itemid[1],netData = itemData})
	Panel_item_1:addChild(nitem)

-- print("******************",g_isFinishByIndex(PlayerCache.onlinetimeflag,item.index),time,item.data.Time)
	if g_isFinishByIndex(PlayerCache.onlinetimeflag,item.index) then -- 已经领取
		item.cantGetReward = false
		item.idIndex = 1
		Image_get:show()
		-- print("-=-=-=-=--=-=-=-已经领取", item.index)
		-- Image_get:setZOrder(88)
		g_gray(nitem.Image_bg)
		g_gray(nitem.Image_icon)
	end
	if time >= item.data.Time and not g_isFinishByIndex(PlayerCache.onlinetimeflag,item.index) then -- 可以领取
		item.cantGetReward = true
		Image_get:hide()
		-- print("-=-=-=-=-")
		item.idIndex = 2
		local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
	    effect:addTo(Panel_effect)
	    effect:setPosition(Panel_effect:getContentSize().width/2,Panel_effect:getContentSize().height/2)
	    effect:setAnimation(0,"animation",true)
	end
	if time < item.data.Time then-- 不可领取
		-- print("=-=-=-=-=-=-=-=不可")
		item.cantGetReward = false
		Image_get:hide()
		item.idIndex = 3
	end
end

function UILineReward:update()
	local id = 0
	local time = PlayerCache.getOnlineTime()
	for i,v in ipairs(g_tabSrc("TAB_HangupTime")) do  --下一个倒计时id
		if time < v.Time then
			id = v.id
			break
		elseif time == v.Time then
		self:drawRewardList()
-- print("-=-=-=-=-=-=-time-=-=-",v.Time,time)
		end
	end

	if id == 0 then
		self.Text_today_fight_num:hide()
		self.Text_today_fight_des:hide()
		return
	end

	local data = g_tab("TAB_HangupTime",id)
	local str = self:getLeaveTime(data.Time - time)

	-- if data.Time - time == 0 then
		-- for i,v in ipairs(self.ListView_goods.cells) do
		-- 	self:updateCell(v)
		-- end
	-- end
	if str == "" then
		self.Text_today_fight_num:hide()
		self.Text_today_fight_des:hide()
	else
		self.Text_today_fight_num:show()
		self.Text_today_fight_des:show()
	end
	self.Text_today_fight_num:setString(str)
end


function UILineReward:getLeaveTime(leaveSecond)
    local str = ""

    local senconds = leaveSecond
    local day = math.floor(senconds/(24*60*60))
    local hour = math.floor((senconds - day*24*60*60)/(60*60))
    local min = math.floor((senconds - day*24*60*60 - hour*60*60)/60)
    senconds = math.floor(senconds - day*24*60*60 - hour*60*60 - min*60)
    if day > 0 then
        str = string.format("%s%s%s%s%s%s", day, g_getStrById(403),hour,g_getStrById(404), min,g_getStrById(405))
    elseif day == 0 and hour>0 then
        str = string.format("%s%s%s%s", hour, g_getStrById(404),min,g_getStrById(405))
    elseif day == 0 and hour ==0 and min > 0 then
        str = string.format("%s%s%s%s", min, g_getStrById(405),senconds,g_getStrById(406))
    elseif day == 0 and hour ==0 and min == 0 and senconds>0 then
        str = string.format("%s%s", senconds, g_getStrById(406))
    else
        str = ""
    end
    return str
end

function UILineReward:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_ONLINE_AWARD_RESP and reader.returncode == 0 then
		-- self:drawRewardList()
		for i,v in ipairs(self.ListView_goods.cells) do
			self:updateCell(v)
		end
		-- g_openDlgWithName("UIReward",DlgManager._border,reader.award)
		g_award(reader)
	end
end

return UILineReward