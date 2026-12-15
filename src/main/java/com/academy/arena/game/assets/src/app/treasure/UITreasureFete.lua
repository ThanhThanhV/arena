local UITreasureFete = class('UITreasureFete', UIBase)

function UITreasureFete:onInit()
	self.csbPath = 'res/ccs/UITreasureFete.csb'
	self:createNode()
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_GRAIL_WAR_INFO_REQ)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_151.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_one, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_ten, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_click, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.touchHandler))
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
	self.Text_num_times = g_seekWidgetByName(self._root,"Text_num_times")
	self.Text_tips:setString(string.format(g_getStrById(2605),g_tab('TAB_GlobleValue', 10455, 'Value')))
	local str = string.format(g_getStrById(4517), TreasureCache.adventureNumTen.."",g_tab('TAB_GlobleValue', 10455, 'Value'))
	self.rich_Text_num_times = g_createRichLabelByCopy(self.Text_num_times, str)
	g_setLabelScale(self.Text_tips)

	self.capeffect = GameEffect.createEffect(self,4, 169, nil, function(event)
		if event.animation == 'animation_2' then
			if self.luckreader then
				g_openDlgWithName('UITreasureFeteReward', nil, {award = self.luckreader, luckcount = self.radluckcount})
				self.luckreader = nil
			end
			self.isplaying = nil
			self.capeffect:setAnimation(0,"animation_1",true)
		end
	end, false, true)
	self.capeffect:addTo(self.nodes.Panel_cup_effect)
	self.capeffect:setPosition(self.nodes.Panel_cup_effect:getContentSize().width / 2, 0)
	self.capeffect:setAnimation(0,"animation_1",true)
	self:drawView()
	g_price_sell2off(self.nodes.Text_discount, 9)
end

function UITreasureFete:drawView()
	self.isclick = false
	self.nodes.Text_num_1:setString(ItemCache.getItemCount(g_tab('TAB_TreasureLotteryType', 1, 'u_Item')[1]))
 	g_createClickIcon(self.nodes.Image_icon, g_tab('TAB_TreasureLotteryType', 1, 'u_Item')[1],self)
 	self.nodes.Text_num:setString(TreasureCache.luckdraw.totalcount)
 	if self.copytext then
 		self.copytext:setString(string.format(g_getStrById(2624), g_tab('TAB_GlobleValue', 10222, 'Value') - TreasureCache.luckdraw.luckycount) )
 	else
 		self.copytext = g_createRichLabelByCopy(self.nodes.Text_must, string.format(g_getStrById(2624), g_tab('TAB_GlobleValue', 10222, 'Value') - TreasureCache.luckdraw.luckycount))
 	end
 	self:remReddot(self.nodes.Button_one)
 	if TreasureCache.luckdraw.free == 0 then
 		self:addReddot(self.__cname, self.nodes.Button_one, -10, -6, nil, 1, nil, nil, 'noinsert')
 		self.nodes.Text_free:show()
 		self.nodes.Image_use_1:hide()
 	else
 		self.nodes.Text_free:hide()
 		self.nodes.Image_use_1:show()
 	end
 	local costdata, ltype = self:getCosterType(1)
 	g_createClickIcon(self.nodes.Icon_use_1, costdata[1],self)
 	self.nodes.Text_num_2:setString(costdata[2])
 	costdata, ltype = self:getCosterType(10)
 	g_createClickIcon(self.nodes.Icon_use_2, costdata[1],self)
 	if ltype == 1 then
 		self.nodes.Image_discount:hide()
 		self.nodes.Text_num_3:setString(costdata[2])
 	else
 		self.nodes.Image_discount:show()
 		self.nodes.Text_num_3:setString(costdata[2])
 	end
 	dump({self.nodes.Text_svr_log_1, self.nodes.Text_svr_log_2})
 	for i,Text_soul in ipairs({self.nodes.Text_svr_log_1, self.nodes.Text_svr_log_2}) do
 		if i <= #TreasureCache.luckdraw.slog then
 			local log = TreasureCache.luckdraw.slog[i]
 			local u_Price = g_tab('TAB_TreasureLotteryWeight', log.rewardid, 'u_Price')
 			local logitem = g_tab("TAB_Item", u_Price[1])
 			local s_Name = logitem.s_Name
 			if logitem.ItemType == 10001 then
 				local quil = {
			        2773,2774,2775
			    }
				local attData = g_tab("TAB_Treasure",u_Price[1])
			    s_Name = "["..g_getStrById(quil[attData.Grade]).."]"..s_Name
 			end
 			local logstr = string.format(g_getStrById(2771), log.name, g_tab("TAB_Color",logitem.Quality + 1,"s_Color"), s_Name..'*'..u_Price[2])
 			if Text_soul.copy then
 				Text_soul.copy:setString(logstr)
 			else
 				Text_soul.copy = g_createRichLabelByCopy(Text_soul, logstr)
 			end
 			g_setLabelScale(Text_soul.copy)
 		else
 			if Text_soul.copy then
 				Text_soul.copy:setString('')
 			else
 				Text_soul:setString('')
 			end
 		end
 	end
 	self.nodes.ListView_reward:removeAllChildren()
 	for i,v in ipairs(g_tab('TAB_TreasureRule', 1, 'u_Show')) do
 		local Panel_thing = self.nodes.Panel_thing:clone()
 		Panel_thing:addChild(G_ItemAll:icon({configid = v}))
 		self:addTouchEventListenerWithType(Panel_thing, function()
 			if  g_tab("TAB_Item", v, 'ItemType') == 10000 then
 				g_openDlgWithName('UITipsTreasureDetail', DlgManager._tips, {configid = v})
 			else
 				g_openDlgWithName('UITipsItem', DlgManager._tips, {configid = v})
 			end
 		end)
 		self.nodes.ListView_reward:pushBackCustomItem(Panel_thing)
 	end
 	self:drawBox()
end

function UITreasureFete:drawBox()
	for i,v in ipairs(g_tabSrc('TAB_TreasureLotteryReward')) do
 		local Image_box = g_seekWidgetByName(self.nodes.Panel_box, 'Image_box_'..i)
 		local Image_box_open = g_seekWidgetByName(Image_box, 'Image_box_open'):hide()
 		local Image_box_close = g_seekWidgetByName(Image_box, 'Image_box_close'):hide()
 		local Panel_effect = g_seekWidgetByName(Image_box, 'Panel_effect')
 		local Text_num = g_seekWidgetByName(self.nodes.Panel_box, 'Text_num_'..i)
 		Panel_effect:removeAllChildren()
 		Image_box.pos = i
		Image_box.onreward = nil
		Text_num:setString(v.RewardNum)
 		if g_isFinishByIndex(TreasureCache.luckdraw.boxstatus, i) then
 			Image_box_open:show()
 		else
	 		if TreasureCache.luckdraw.totalcount >= v.RewardNum then
	 			Image_box_close:hide()
	 			local GameEffect = GameEffect.createEffect(self,4, 163, nil, nil, false, true)
				GameEffect:addTo(Panel_effect)
				GameEffect:setPosition(cc.p(Panel_effect:getContentSize().width / 2, Panel_effect:getContentSize().height / 2))
				GameEffect:setAnimation(0,"box_1",true)
				GameEffect:setScale(0.8)
				Image_box.onreward = true
	 		else
	 			Image_box_close:show()
	 		end
	 	end
	 	if i == 4 then
	 		self.nodes.LoadingBar_1:setPercent(math.min(100, 100 * TreasureCache.luckdraw.totalcount / v.RewardNum))
	 	end
	 	self:addTouchEventListenerWithType(Image_box, handler(self, self.onGetRewards))
 	end
end

function UITreasureFete:onGetRewards(sender)
	if sender.onreward then
		local reader = treasure_pb.MSG_TREASURE_LUCKDRAW_BOX_REQ()
		reader.pos = sender.pos
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_LUCKDRAW_BOX_REQ, reader)
	else
        local lot = g_tab('TAB_TreasureLotteryReward', sender.pos)
        -- g_openDlgWithName('UIRewardBox', nil, {{{configid = lot.u_Reward[1], netData = {count = lot.u_Reward[2]}}}})
        local rewards = {}
        if next(lot.u_Reward) then
            for i,v in ipairs(lot.u_Reward) do
                dump(v)
                local reward = {
                        configid = v[1],
                        count = v[2]
                }
                table.insert(rewards,reward)
            end
        end
        dump(rewards)
        g_openDlgWithName('UIRewardBox', nil, { rewards })
	end
end

function UITreasureFete:touchHandler(sender)
	if sender == self.nodes.Button_one then
		if not self.isplaying then
			local reader = treasure_pb.MSG_TREASURE_LUCKDRAW_REQ()
			local costdata, ltype = self:getCosterType(1)
			if TreasureCache.adventureNumTen == 20 and TreasureCache.luckdraw.free ~= 0 and costdata[1] ~= 1060 then 
		            g_showListTips(g_getStrById(4515))
		            return
		    end
			self.luckcount = 1
			if TreasureCache.luckdraw.free == 0 then
				self.isclick = true
				reader.count = 1
				reader.itemid = costdata[1]
				reader.itemnum = costdata[2]
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_LUCKDRAW_REQ, reader)
			else
				if ItemCache.getItemCount(costdata[1]) < costdata[2] then
					g_showItemNotEnough(costdata[1])
				else
					self.isclick = true
					reader.count = 1
					reader.itemid = costdata[1]
					reader.itemnum = costdata[2]
					NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_LUCKDRAW_REQ, reader)
				end
			end
		end
	elseif sender == self.nodes.Button_ten then
		
		if not self.isplaying then
			local reader = treasure_pb.MSG_TREASURE_LUCKDRAW_REQ()
			local costdata, ltype = self:getCosterType(10)
			if TreasureCache.adventureNumTen == 20 and costdata[1] ~= 1060 then 
            g_showListTips(g_getStrById(4515))
            return
			end
			local nums = 20 - TreasureCache.adventureNumTen
			if nums > 0 and nums < 10 and costdata[1] ~= 1060 then 
	            g_showListTips(g_getStrById(4516))
	            return
		    end  
			self.luckcount = 10
			if ItemCache.getItemCount(costdata[1]) < costdata[2] then
				g_showItemNotEnough(costdata[1])
			else
				self.isclick = true
				reader.count = 10
				reader.itemid = costdata[1]
				reader.itemnum = costdata[2]
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_LUCKDRAW_REQ, reader)
			end
		end
	elseif sender == self.nodes.Button_add then
		g_showItemNotEnough(g_tab('TAB_TreasureLotteryType', 1, 'u_Item')[1])
	elseif sender == self.nodes.Button_click then
		g_openDlgWithName("UIITreasureRecord", nil, {})
	elseif sender == self.nodes.Button_details then
		local Weight = {}
		local TolWeight = 0
		for i,v in ipairs(g_tabSrc('TAB_TreasureLotteryWeight')) do
			if v.Show > 0 and v.Group == 1 then
				TolWeight = TolWeight + v.Weight
			end
			if not Weight[v.Show] then
				Weight[v.Show] = 0
			end
			Weight[v.Show] = Weight[v.Show] + v.Weight
		end
		local wdata = {}
		for k,v in pairs(Weight) do
			wdata[k] = math.floor(v/TolWeight*100 + 0.5)
		end
		g_openDlgWithName("UIRule", nil, {76, nil, wdata})
	end
end

function UITreasureFete:getCosterType(ltype)
	local lottery = g_tab('TAB_TreasureLotteryType', ltype)
	if ItemCache.getItemCount(lottery.u_Item[1]) >= lottery.u_Item[2] then
		return lottery.u_Item, 1
	else
		return lottery.u_Cost, 2
	end
end

function UITreasureFete:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_BOX_RESP and reader.returncode == 0 then
		g_award(reader)
		self:drawView()
	elseif msgid == msg_pb.MSGID_TREASURE_GRAIL_WAR_INFO_RESP and reader.returncode == 0 then
    	    TreasureCache.adventureNumTen = reader.diamond_play_count
    	    if self.adventureNumTenUpdate then 
               g_openDlgWithName('UITreasureFeteReward', nil, {award = self.luckreader, luckcount = self.radluckcount})
               self.adventureNumTenUpdate = false
			   self.luckreader = nil
			   self.isclick = false
			   self.isplaying = nil
			end 
		    if self.rich_Text_num_times then
		        self.rich_Text_num_times:removeFromParent()
		        self.rich_Text_num_times = nil
		     end
    	    local str = string.format(g_getStrById(4517), TreasureCache.adventureNumTen.."",g_tab('TAB_GlobleValue', 10455, 'Value'))
	        self.rich_Text_num_times = g_createRichLabelByCopy(self.Text_num_times, str)
	elseif msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_RESP and reader.returncode == 0 then
		self.isplaying = true
		self.luckreader = reader.award
		self.radluckcount = self.luckcount

		if self.isclick then
			self.capeffect:setAnimation(0,"animation_2",true)
			self.isclick = false
		else
			self.adventureNumTenUpdate = true
		end
     	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_GRAIL_WAR_INFO_REQ)
		
		
		self:drawView()
	end
end

function UITreasureFete:onExit()
	if self.luckreader then
		g_award({award = self.luckreader})
	end
end

return UITreasureFete