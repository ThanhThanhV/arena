--超值基金
local UIWelfareOver = class('UIWelfareOver', ActBase)

function UIWelfareOver:uiInit( ... )
    self.csbPath = 'res/ccs/UIWelfareOver.csb'
    self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))
	print("====------------",self.gmid,#ActivityCache.datacaches[self.gmid])
	-- printLog(ActivityCache.datacaches[self.gmid])
	-- self:chooseActivity(1)
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ)
end

function UIWelfareOver:createTablist()
	self.nodes.ListView_title:removeAllChildren()
	for i,v in ipairs(self.welfareData.list) do
		local activityid
		local picture
		local activityname
		local gmid
		if v.sinfo ~= nil then
			activityid        		= v.sinfo.activityid
			picture            		= v.sinfo.picture
			activityname            = v.sinfo.activityname
			gmid            		= v.sinfo.gmid
		end
		print('v.gmid', gmid, 'v.activityname', activityname, 'v.activityid', activityid, 'v.picture', picture)
		-- printLog(v.sinfo)
		local tab 					= ActivityCache.getActivityDesp(activityid, picture)
		local Item 					= self.nodes.Panel_type:clone()
		local Text_type 			= g_seekWidgetByName(Item, 'Text_type')
		local Image_type 			= g_seekWidgetByName(Item, 'Image_type')
		local Button_crossing 		= g_seekWidgetByName(Item, 'Button_crossing', handler(self, self.tabbuttonSelected))
		Button_crossing.gmid  		= gmid
		Button_crossing.inside      = v.sinfo.inside
		Item.data 					= v
		Item.gmid 					= gmid
		Item.activityid 			= activityid
		Item.picture 				= picture
		Item.tab  					= tab
		Item.Button_crossing        = Button_crossing
		Item.Panel_select_effect	= g_seekWidgetByName(Item, 'Panel_select_effect')
		Item.Image_select 			= g_seekWidgetByName(Item, 'Image_select')
		Text_type:setString(activityname)
		g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..tab.Buttonid..".png",self)
		self.nodes.ListView_title:pushBackCustomItem(Item)
	end
	
	local itemcells = self.nodes.ListView_title:getItems()
	local posindex = nil
	for i,v in ipairs(self.welfareData.list) do
		local gmid = v.gmid
		if v.sinfo then
			gmid = v.sinfo.gmid
		end
		if self.now_gmid then
			if gmid == self.now_gmid then
				posindex = i
				break
			end
		else
			if gmid == self.gmid then
				posindex = i
				break
			end
		end
	end
	if not posindex then
		if #itemcells > 0 then
			self:tabbuttonSelected(itemcells[1].Button_crossing)
		end
	else
		self:tabbuttonSelected(itemcells[posindex].Button_crossing)
	end
	self:refInsertReddot()
end

function UIWelfareOver:refInsertReddot()
	for i,v in ipairs(self.welfareData.list) do
		local activityid        		= v.sinfo.activityid
		local picture            	= v.sinfo.picture
		local activityname          = v.sinfo.activityname
		local gmid            		= v.sinfo.gmid
		local Button_crossing = self.nodes.ListView_title:getItems()[i].Button_crossing
		self:remReddot(Button_crossing)
		for j,gain in ipairs(v.reward) do
			if gain.status == 1 or gain.day > v.day then
			else
				self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 1, {gmid = gmid}, activityid..picture, 'noinsert')
				break
			end
		end
	end
end

function UIWelfareOver:tabbuttonSelected(sender)
	self.now_gmid = sender.gmid
	self.now_inside = sender.inside
	local openitem = nil
	for i,Item in ipairs(self.nodes.ListView_title:getItems()) do
		print("-----------------",sender.gmid,Item.gmid,sender.inside)
		if sender.gmid == Item.gmid then
			if self.actui and self.actui.__cname then
				g_closeDlgWithName(self.actui.__cname)
			end
			Item.Image_select:show()
			Item.Panel_select_effect:removeAllChildren()
			if Item.tab.Effectid > 0 then
				local Effect = GameEffect.createEffect(self,4,Item.tab.Effectid,nil,nil,true,false)
			    Effect:addTo(Item.Panel_select_effect)
			    Effect:setPosition(Item.Panel_select_effect:getContentSize().width/2,Item.Panel_select_effect:getContentSize().height/2)
			    Effect:setAnimation(0,"animation",true)
			end
			openitem = sender.inside

			if self.Text_1 then
		        self.Text_1:removeFromParent()
		    end
		    if self.Text_2 then
		        self.Text_2:removeFromParent()
		    end
			if openitem == 1 then
				print("-----------------------------rich",string.format(g_getStrById(1752),8002,g_tab("TAB_local",2008,"s_Describe_cn",true)))

				self.Text_1 = g_createRichLabelByCopy(self.nodes.Text_20,string.format(g_getStrById(1752),8002,g_tab("TAB_local",2008,"s_Describe_cn",true)))
				self.Text_2 = g_createRichLabelByCopy(self.nodes.Text_20_0,string.format(g_getStrById(1753),8002,g_tab("TAB_local",2009,"s_Describe_cn",true)))
			else
				self.Text_1 = g_createRichLabelByCopy(self.nodes.Text_20,string.format(g_getStrById(1752),8002,g_tab("TAB_local",2010,"s_Describe_cn",true)))
				self.Text_2 = g_createRichLabelByCopy(self.nodes.Text_20_0,string.format(g_getStrById(1753),8002,g_tab("TAB_local",2011,"s_Describe_cn",true)))
			end
		else
			Item.Image_select:hide()
			Item.Panel_select_effect:removeAllChildren()
		end
	end
	print("=============",openitem)
	if openitem then
		self:chooseActivity(openitem)
	end
end

function UIWelfareOver:chooseActivity( _type )
	self.type = _type
	self.act_endtime = nil
	local data = {}
	for i,v in ipairs(self.welfareData.list) do
		if v.sinfo.inside == _type then
			self.rechargeId = v.rechargeid
			for k,m in ipairs(v.reward) do
				local reward = {}
				reward.day = m.day
				reward.status = m.status
				reward.configid = m.award[1].configid
				reward.count = m.award[1].count
				table.insert(data,reward)
			end
			self.now_gmid = v.sinfo.gmid
			printLog(v)
			self.now_day = v.day
			if v.activation == 1 then
				g_gray(self.nodes.Button_charge)
				self.nodes.Text_buy_des:setString(g_getStrById(2160))
				self.nodes.Text_buy_num:setString(string.format(g_getStrById(1264), v.day, #v.reward))
			else
				self.act_endtime = v.sinfo.endimte
				self.nodes.Text_buy_des:setString(g_getStrById(2159))
    			self:addTouchEventListenerWithType(self.nodes.Button_charge,handler(self, self.buy))
				g_disGray(self.nodes.Button_charge)
			end
			local payData = RechargeCache.getRechargeDataByChargeid(self.rechargeId)
    		self.nodes.Text_charge:setString(g_getChannelPaypriceByPaydata(payData) )
    		self.nodes.Button_charge.data = payData
		end
	end

	

-- dump(payData)

	self:stopAllActions()
	self.nodes.ListView_1:removeAllItems()
	-- dump(data)
	g_createListViewItem(self,self.nodes.ListView_1,5,data,self.nodes.Panel_item,handler(self,self.drawList))
end

function UIWelfareOver:update()
	if self.act_endtime then
		if g_server_time > self.act_endtime then
			self.nodes.Text_buy_num:setString(g_getStrById(1097))
		else
			self.nodes.Text_buy_num:setString(g_getTimeLoadString(self.act_endtime, nil, true))
		end
	end
end

function UIWelfareOver:drawList(item)
	local Panel_reward = g_seekWidgetByName(item,"Panel_reward")
	local Text_day = g_seekWidgetByName(item,"Text_day")

	if not item.nitem then
		local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count}})
		Panel_reward:addChild(nitem)
		item.nitem = nitem
	end

	Text_day:setString(string.format(g_getStrById(1093),item.data.day))

	item.day = item.data.day
	if item.data.status == 1 or item.data.day > self.now_day then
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
print("=====================================item.data.status",item.data.status)
	if item.data.status == 1 then
		item.nitem:setSelect(true)
	end
end

function UIWelfareOver:getReward( sender )
	print("----------------------------",sender.day,self.now_gmid)
	local reader = activity_pb.MSG_ACTIVITY_GETBARGAINFUND_REQ()
	reader.index = sender.day
	reader.gmid = self.now_gmid
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_REQ,reader)
end

function UIWelfareOver:getActExitTimes(reader)
	for g,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.sinfo then
			if gmdata.sinfo.activityid == ActBase.ACTID6007 then
				if #gmdata.list == 1 then
					if gmdata.list[1].activation == 1 then
						return 0
					else
						return gmdata.list[1].sinfo.endimte
					end
				else
					if gmdata.list[1].activation == 1 and gmdata.list[2].activation == 1 then
						return 0
					elseif gmdata.list[1].activation == 1 and gmdata.list[2].activation == 0 then
						return gmdata.list[2].sinfo.endimte
					elseif gmdata.list[1].activation == 0 and gmdata.list[2].activation == 1 then
						return gmdata.list[1].sinfo.endimte
					else
						return math.min(gmdata.list[1].sinfo.endimte, gmdata.list[2].sinfo.endimte)
					end
				end
			end
		end
	end
	return 0
end

function UIWelfareOver:buy(sender)
	print("=============time",g_player.vipcardhigh,os.time())
	if g_player.vipcardhigh < os.time() then
		g_showTipsById(2020)
		-- g_openDlgWithName("UISureAgain"):setData(g_getStrById(2161),function ()
  -- 			-- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3, aviewbase = aviewbase},9999)
  -- 			g_openDlgWithName("UIWelfareSilverCard", DlgManager._ui, nil, 9999) --ActBase
		-- end)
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

function UIWelfareOver:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ACTIVITY_GETBARGAINFUND_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			for i,v in ipairs(self.nodes.ListView_1.cells) do
				if v.data.day == reader.index then
					v.data.status = 1
					self:drawList(v)
					for k,m in ipairs(self.welfareData.list) do
						if m.sinfo.inside == self.type and m.sinfo.inside == self.type then
							if m.day == reader.index then
								v.status = 1
							end
						end
					end
				end 
			end
			for i,v in ipairs(self.welfareData.list) do
				if v.sinfo.inside == self.type then
					for j,gain in ipairs(v.reward) do
						if gain.day == reader.index then
							gain.status = 1
						end
					end
				end
			end
			for i,v in ipairs(ActivityCache.datacaches[self.gmid]) do
				if v.sinfo.inside == self.type then
					for j,gain in ipairs(v.reward) do
						if gain.day == reader.index then
							gain.status = 1
						end
					end
				end
			end
			self:refInsertReddot()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			-- g_gray(self.nodes.Button_charge)
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BARGAINFUND_REQ,reader)
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_BARGAINFUND_RESP then
		if reader.returncode == 0 then
			self.welfareData = {}
			self.welfareData = reader
			for i,v in ipairs(reader.list) do
				for i,v in ipairs(v.reward) do
					print(i,v.status)
				end
			end
			self:createTablist()
		end
	end
end

return UIWelfareOver