--超值基金NEW
local UIWelfareOverNew = class('UIWelfareOverNew', ActBase)

function UIWelfareOverNew:uiInit( ... )
    self.csbPath = 'res/ccs/UIWelfareOverNew.csb'
    self:createNode()
    -- self.nodes.Button_back:hide()
	-- self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))
	print("====------------",self.gmid,#ActivityCache.datacaches[self.gmid])
    g_seekWidgetByName(self._root,"Button_charge",handler(self,self.buy))
    g_seekWidgetByName(self._root,"Button_gift_new",handler(self,self.dayGifts))
    self.nodes.Button_gift_new:hide()

	-- printLog(ActivityCache.datacaches[self.gmid])
	-- self:chooseActivity(1)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ)
end

function UIWelfareOverNew:giftShow( ... )
	return true
end

function UIWelfareOverNew:getActExitTimes()
    for g,gmdata in pairs(ActivityCache.datacaches) do
        if gmdata.activityid == ActBase.ACTID1035 and gmdata.picture == 1 then

            return gmdata.endtime
        end
    end
    return 0
end
-- function UIWelfareOverNew:createTablist()
-- 	self.nodes.ListView_title:removeAllChildren()
-- 	for i,v in ipairs(self.welfareData.list) do
-- 		local activityid
-- 		local picture
-- 		local activityname
-- 		local gmid
-- 		if v.sinfo ~= nil then
-- 			activityid        		= v.sinfo.activityid
-- 			picture            		= v.sinfo.picture
-- 			activityname            = v.sinfo.activityname
-- 			gmid            		= v.sinfo.gmid
-- 		end
-- 		print('v.gmid', gmid, 'v.activityname', activityname, 'v.activityid', activityid, 'v.picture', picture)
-- 		-- printLog(v.sinfo)
-- 		local tab 					= ActivityCache.getActivityDesp(activityid, picture)
-- 		local Item 					= self.nodes.Panel_type:clone()
-- 		local Text_type 			= g_seekWidgetByName(Item, 'Text_type')
-- 		local Image_type 			= g_seekWidgetByName(Item, 'Image_type')
-- 		local Button_crossing 		= g_seekWidgetByName(Item, 'Button_crossing', handler(self, self.tabbuttonSelected))
-- 		Button_crossing.gmid  		= gmid
-- 		Button_crossing.inside      = v.sinfo.inside
-- 		Item.data 					= v
-- 		Item.gmid 					= gmid
-- 		Item.activityid 			= activityid
-- 		Item.picture 				= picture
-- 		Item.tab  					= tab
-- 		Item.Button_crossing        = Button_crossing
-- 		Item.Panel_select_effect	= g_seekWidgetByName(Item, 'Panel_select_effect')
-- 		Item.Image_select 			= g_seekWidgetByName(Item, 'Image_select')
-- 		Text_type:setString(activityname)
-- 		g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..tab.Buttonid..".png")
-- 		self.nodes.ListView_title:pushBackCustomItem(Item)
-- 	end
	
-- 	local itemcells = self.nodes.ListView_title:getItems()
-- 	local posindex = nil
-- 	for i,v in ipairs(self.welfareData.list) do
-- 		local gmid = v.gmid
-- 		if v.sinfo then
-- 			gmid = v.sinfo.gmid
-- 		end
-- 		if self.now_gmid then
-- 			if gmid == self.now_gmid then
-- 				posindex = i
-- 				break
-- 			end
-- 		else
-- 			if gmid == self.gmid then
-- 				posindex = i
-- 				break
-- 			end
-- 		end
-- 	end
-- 	if not posindex then
-- 		if #itemcells > 0 then
-- 			self:tabbuttonSelected(itemcells[1].Button_crossing)
-- 		end
-- 	else
-- 		self:tabbuttonSelected(itemcells[posindex].Button_crossing)
-- 	end
-- 	self:refInsertReddot()
-- end

-- function UIWelfareOverNew:refInsertReddot()
-- 	for i,v in ipairs(self.welfareData.list) do
-- 		local activityid        		= v.sinfo.activityid
-- 		local picture            	= v.sinfo.picture
-- 		local activityname          = v.sinfo.activityname
-- 		local gmid            		= v.sinfo.gmid
-- 		local Button_crossing = self.nodes.ListView_title:getItems()[i].Button_crossing
-- 		self:remReddot(Button_crossing)
-- 		for j,gain in ipairs(v.reward) do
-- 			if gain.status == 1 or gain.day > v.day then
-- 			else
-- 				self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 1, {gmid = gmid}, activityid..picture, 'noinsert')
-- 				break
-- 			end
-- 		end
-- 	end
-- end

-- function UIWelfareOverNew:tabbuttonSelected(sender)
-- 	self.now_gmid = sender.gmid
-- 	self.now_inside = sender.inside
-- 	local openitem = nil
-- 	for i,Item in ipairs(self.nodes.ListView_title:getItems()) do
-- 		print("-----------------",sender.gmid,Item.gmid,sender.inside)
-- 		if sender.gmid == Item.gmid then
-- 			if self.actui and self.actui.__cname then
-- 				g_closeDlgWithName(self.actui.__cname)
-- 			end
-- 			Item.Image_select:show()
-- 			Item.Panel_select_effect:removeAllChildren()
-- 			if Item.tab.Effectid > 0 then
-- 				local Effect = GameEffect.createEffect(self,4,Item.tab.Effectid,nil,nil,true,false)
-- 			    Effect:addTo(Item.Panel_select_effect)
-- 			    Effect:setPosition(Item.Panel_select_effect:getContentSize().width/2,Item.Panel_select_effect:getContentSize().height/2)
-- 			    Effect:setAnimation(0,"animation",true)
-- 			end
-- 			openitem = sender.inside

-- 			if self.Text_1 then
-- 		        self.Text_1:removeFromParent()
-- 		    end
-- 		    if self.Text_2 then
-- 		        self.Text_2:removeFromParent()
-- 		    end
-- 			if openitem == 1 then
-- 				print("-----------------------------rich",string.format(g_getStrById(1752),8002,g_tab("TAB_local",2008,"s_Describe_cn",true)))

-- 				self.Text_1 = g_createRichLabelByCopy(self.nodes.Text_20,string.format(g_getStrById(1752),8002,g_tab("TAB_local",2008,"s_Describe_cn",true)))
-- 				self.Text_2 = g_createRichLabelByCopy(self.nodes.Text_20_0,string.format(g_getStrById(1753),8002,g_tab("TAB_local",2009,"s_Describe_cn",true)))
-- 			else
-- 				self.Text_1 = g_createRichLabelByCopy(self.nodes.Text_20,string.format(g_getStrById(1752),8002,g_tab("TAB_local",2010,"s_Describe_cn",true)))
-- 				self.Text_2 = g_createRichLabelByCopy(self.nodes.Text_20_0,string.format(g_getStrById(1753),8002,g_tab("TAB_local",2011,"s_Describe_cn",true)))
-- 			end
-- 		else
-- 			Item.Image_select:hide()
-- 			Item.Panel_select_effect:removeAllChildren()
-- 		end
-- 	end
-- 	print("=============",openitem)
-- 	if openitem then
-- 		self:chooseActivity(openitem)
-- 	end
-- end

function UIWelfareOverNew:drawUI(  )
	local data = {}
    self.isBuy = false
    self.day = 0
    -- dump(self.data)
    self:addReddot(self.__cname, self.nodes.Button_gift_new, -60, -45, self.giftShow, 1)

    local reader = activity_pb.MSG_ACTIVITY_REWARD_CONFIG_INFO_REQ()
    reader.gmid = self.data.gmid
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_INFO_REQ, reader)
    if self.data.picture == 1 then
    	g_seekWidgetByName(self._root,"Image_title"):hide()
    	g_seekWidgetByName(self._root,"Image_character"):show()
    else
    	g_seekWidgetByName(self._root,"Image_title"):show()
    	g_seekWidgetByName(self._root,"Image_character"):hide()
    end

	for i,v in ipairs(self.data.rule) do
       
        if v.ruletype == 1035 then
            local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
            self.nodes.Text_charge:setString(g_getChannelPaypriceByPaydata(payData) )
            self.nodes.Button_charge.data = payData
            local time = ArenaHighCache.FormatUnixTime2Date(self.data.starttime)
            local newHour = time.hour
            local newMin = time.minute
            local newSecond = time.second
            -- self.endTime = self.data.starttime -newHour*3600 - newMin*60 - newSecond  + 3600*24*30
           
            self.day = math.ceil((g_server_time - self.data.starttime +newHour*3600 + newMin*60 + newSecond)/(3600*24))
            dump(self.day )
            self.endTime = self.data.starttime -newHour*3600 - newMin*60 - newSecond  +3600*24*30*math.ceil( self.day/30)
            print(self.endTime,g_server_time)
            self.day = math.fmod( self.day,30 )
            if self.day == 0 then
                self.day = 30
            end
            self.nodes.Image_tip:show()
            if v.progress ~= 0 then
                g_gray(self.nodes.Button_charge)
                self.isBuy = true
                self.nodes.Image_tip:hide()
            end
        elseif v.ruletype == 1002 then
          
            local reward = {}
            reward.day = v.progress
            reward.state = v.rewardstatus
            reward.configid = v.award[1].configid
            reward.count = v.award[1].count
            reward.index = v.index
            table.insert(data,reward)
        end
       
	end
	self.listdatas = data
    dump(self.day)
    if self.Text_1 then
        self.Text_1:removeFromParent()
    end
    if self.Text_2 then
        self.Text_2:removeFromParent()
    end
    print(self.data.des,"wenben")
    local text = string.split(self.data.des,"|")
    self.Text_1 = g_createRichLabelByCopy(self.nodes.Text_20,text[1])
    self.Text_2 = g_createRichLabelByCopy(self.nodes.Text_20_0,text[2])
    if not self.isBuy then
        self.nodes.Image_5:hide()
        self.nodes.Image_5_0:show()
        self.nodes.Text_buy_des:setString(g_getStrById(2159))
    else
        self.nodes.Image_5:show()
        self.nodes.Image_5_0:hide()
        self.nodes.Text_buy_num:setString(data[1].day.."/"..#data)   
        self.nodes.Text_buy_des:setString(g_getStrById(2160))
    end

-- dump(payData)

	self:stopAllActions()
	self.nodes.ListView_1:removeAllItems()
	g_createListViewItem(self,self.nodes.ListView_1,5,data,self.nodes.Panel_item,handler(self,self.drawList))
end

function UIWelfareOverNew:update()
	if not self.isBuy then
		-- if g_server_time > self.data.endtime then
		-- 	self.nodes.Text_buy_num:setString(g_getStrById(1097))
		-- else
        local str,senconds = g_getTimeLoadString(self.endTime)
		self.nodes.Text_buy_num_5:setString(str)
		-- end
	end
end

function UIWelfareOverNew:drawList(item)
	local Panel_reward = g_seekWidgetByName(item,"Panel_reward")
	local Text_day = g_seekWidgetByName(item,"Text_day")
    local Image_get_bg = g_seekWidgetByName(item,"Image_get_bg"):hide()
    local Text_get = g_seekWidgetByName(item,"Text_get")
    local Image_frame = g_seekWidgetByName(item,"Image_frame"):hide()
    local Panel_best_reward = g_seekWidgetByName(self._root,"Panel_best_reward")
    local Image_4 = g_seekWidgetByName(item,"Image_4")
     
	if not item.nitem then
		local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count}})
		Panel_reward:addChild(nitem)
		item.nitem = nitem
		if item.index == 10 then
			Panel_best_reward:setOpacity(0)
			local item_1 = G_ItemAll:icon({configid = item.data.configid})
			item_1.Image_bg:hide()

			Panel_best_reward:addChild(item_1)
			g_showItemTips(Panel_best_reward,{configid = item.data.configid})
			-- dump(Panel_best_reward)
	    end
	end

	Text_day:setString(string.format(g_getStrById(1093),item.index))
	if item.index % 5 == 0 then
		Image_frame:show()
		Image_4:hide()
	end

	
	if item.data.state ~= 0 or item.index > item.data.day  then
		g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count}})
		if Panel_reward.effect then
			Panel_reward.effect:removeFromParent()
			Panel_reward.effect = nil
		end
	else

		Panel_reward.effect = GameEffect.createEffect(self,4,39,nil,nil,false)
		Panel_reward.effect:setPosition(Panel_reward:getContentSize().width/2,Panel_reward:getContentSize().height/2)
		Panel_reward.effect:setAnimation(0,"animation",true)
		Panel_reward.effect:addTo(Panel_reward)
		Panel_reward.effect:setScale(1)
		UIBase:addTouchEventListenerWithType(item, handler(self, self.getReward))
	end
    if item.index <= self.day then
        Text_day:hide()
        Image_get_bg:show()
        -- Panel_reward.effect = GameEffect.createEffect(self,4,39,nil,nil,false)
		-- Panel_reward.effect:setPosition(Panel_reward:getContentSize().width/2,Panel_reward:getContentSize().height/2)
		-- Panel_reward.effect:setAnimation(0,"animation",true)
		-- Panel_reward.effect:addTo(Panel_reward)
		-- Panel_reward.effect:setScale(1)
    end
	if item.data.state ~= 0 then
		item.nitem:setSelect(true)
        Text_day:show()
        Image_get_bg:hide()
        if Panel_reward.effect then
			Panel_reward.effect:removeFromParent()
			Panel_reward.effect = nil
		end
	end
end

function UIWelfareOverNew:dayGifts(...)
        local reader = activity_pb.MSG_ACTIVITY_REWARD_CONFIG_REQ()
	    reader.gmid = self.data.gmid
	    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_REQ, reader)
end

function UIWelfareOverNew:getCanOpenAwardData()
	self.Canawrad = {}
	dump(self.listdatas)
	for i,v in ipairs(self.listdatas) do
		if v.state ~= 0 or i > v.day then
		else
			table.insert(self.Canawrad,v)
		end
	end
	
end

function UIWelfareOverNew:getReward( sender )
	print("----------------------------",sender.index,self.gmid)
	if self.isGetReward then
		return
	end
	self.isGetReward = true
	self:getCanOpenAwardData()
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_LIST_REQ()
	for i,v in ipairs(self.Canawrad) do
		local activitdata = reader.reward_list:add()
		activitdata.gmid = self.gmid
		activitdata.index = v.index
		activitdata.count = 1
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_LIST_REQ,reader)
	-- local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	-- reader.index = sender.data.index
	-- reader.gmid = self.gmid
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)

end


function UIWelfareOverNew:buy(sender)
	if g_player.vipcardhigh < os.time() then
		g_showTipsById(2020)
        g_closeDlgWithName("UIWelfareTitle")
        g_openDlgWithName("UIWelfareTitle", DlgManager._ui, { outside = 1,gmid = 10090701 }, 9999) 
        g_closeDlgWithName("UIWelfareOverNew")
		return
	end
	local info = sender.data
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
        -- dump(args)
    g_payFunc(args)


end
-- award {
--     id: 0
--     configid: 1600056
--     award_type: 1
--     count: 50
-- }
-- award {
--     id: 0
--     configid: 1400112
--     award_type: 1
--     count: 1
-- }
-- award {
--     id: 0
--     configid: 1400412
--     award_type: 1
--     count: 1
-- }
function UIWelfareOverNew:award()
	local data = {}
	data.award = {}
	local count = 1
	for i,v in ipairs(reader.award) do
		if data.award then
			local isHave = false
			for _i,_v in ipairs(data.award) do
				if v.configid == _v.configid then
					_v.count = _v.count + v.count
					isHave = true
				end
			end
			if not isHave then
				if not data.award[count] then
					data.award[count] = {}
				end
				data.award[count].id = v.id
				data.award[count].configid = v.configid
				data.award[count].count = v.count
				data.award[count].award_type = v.award_type
				count = count + 1
			end
		else
			if not data.award[count] then
				data.award[count] = {}
			end
			data.award[count].id = v.id
			data.award[count].configid = v.configid
			data.award[count].count = v.count
			data.award[count].award_type = v.award_type
			count = count + 1
		end
	end
end

function UIWelfareOverNew:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_LIST_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.isGetReward = false
		local data = {}
		data.award = {}
		local count = 1
		for i,v in ipairs(reader.award) do
			if data.award then
				local isHave = false
				for _i,_v in ipairs(data.award) do
					if v.configid == _v.configid then
						_v.count = _v.count + v.count
						isHave = true
					end
				end
				if not isHave then
					if not data.award[count] then
						data.award[count] = {}
					end
					data.award[count].id = v.id
					data.award[count].configid = v.configid
					data.award[count].count = v.count
					-- data.award[count].award_type = v.award_type
					count = count + 1
				end
			else
				if not data.award[count] then
					data.award[count] = {}
				end
				data.award[count].id = v.id
				data.award[count].configid = v.configid
				data.award[count].count = v.count
				-- data.award[count].award_type = v.award_type
				count = count + 1
			end
		end
		g_award(data)
	end
	if msgId == msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_RESP and reader.returncode == 0 then 
       --请求正常
       self.nodes.Button_gift_new:hide()
        g_award(reader)
       	local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ() 
		reader.gmid:append(self.data.gmid)
		NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)

	end
	if msgId == msg_pb.MSGID_ACTIVITY_REWARD_CONFIG_INFO_RESP and reader.returncode == 0 then 
       --判断今日礼包是否领取
       if reader.is_reward == 0 and self.isBuy ~= true then 
          self.nodes.Button_gift_new:show()
       else 
          self.nodes.Button_gift_new:hide()
       end
	end
	-- if msgId == msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_RESP then
	-- 	if reader.returncode == 0 then
	-- 		g_award(reader)
	-- 		for i,v in ipairs(self.nodes.ListView_1.cells) do
	-- 			if v.data.day == reader.index then
	-- 				v.data.status = 1
	-- 				self:drawList(v)
	-- 				for k,m in ipairs(self.welfareData.list) do
	-- 					if m.sinfo.inside == self.type and m.sinfo.inside == self.type then
	-- 						if m.day == reader.index then
	-- 							v.status = 1
	-- 						end
	-- 					end
	-- 				end
	-- 			end 
	-- 		end
	-- 		for i,v in ipairs(self.welfareData.list) do
	-- 			if v.sinfo.inside == self.type then
	-- 				for j,gain in ipairs(v.reward) do
	-- 					if gain.day == reader.index then
	-- 						gain.status = 1
	-- 					end
	-- 				end
	-- 			end
	-- 		end
	-- 		for i,v in ipairs(ActivityCache.datacaches[self.gmid]) do
	-- 			if v.sinfo.inside == self.type then
	-- 				for j,gain in ipairs(v.reward) do
	-- 					if gain.day == reader.index then
	-- 						gain.status = 1
	-- 					end
	-- 				end
	-- 			end
	-- 		end
	-- 		self:refInsertReddot()
	-- 		self:showReddot()
	-- 	end
	-- elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
	-- 	if reader.returncode == 0 then
	-- 		g_award(reader)
	-- 		-- g_gray(self.nodes.Button_charge)
	-- 		-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ,reader)
	-- 	end
	-- elseif msgId == msg_pb.MSGID_ACTIVITY_BARGAINFUND_RESP then
	-- 	if reader.returncode == 0 then
	-- 		self.welfareData = {}
	-- 		self.welfareData = reader
	-- 		for i,v in ipairs(reader.list) do
	-- 			for i,v in ipairs(v.reward) do
	-- 				print(i,v.status)
	-- 			end
	-- 		end
	-- 		self:createTablist()
	-- 	end
	-- end
end

return UIWelfareOverNew