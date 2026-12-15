local UILuckyReward = class("UILuckyReward",UIBase)

function UILuckyReward:onInit()
	self.csbPath = "res/ccs/UILuckyReward.csb"
	self:createNode()
	-- dump(self._args)
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeFunc))
	g_seekWidgetByName(self._root, "Button_sure",  handler(self, self.closeFunc))
	self.reward = self._args.reward
	self.chooseType = self._args.chooseType
	self.typeIndex = self._args.indexType 
	self.Panel_title = g_seekWidgetByName(self._root, "Panel_title_effect")
	

	self.ListView_sprite = g_seekWidgetByName(self._root, "ListView_reward")
    self.Panel_sureBoard = g_seekWidgetByName(self._root, "Panel_sureBoard")
    -- self.Panel_other = g_seekWidgetByName(self._root, "Panel_other")
    -- self.Panel_other_one = g_seekWidgetByName(self._root, "Panel_other_one")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Button_go = g_seekWidgetByName(self._root, "Button_1_0", handler(self, self.goFunc))
    -- self.Text_go_num = g_seekWidgetByName(self._root, "Text_2")
    self.Text_2 = g_seekWidgetByName(self._root,"Text_2")
    self.Text_go = g_seekWidgetByName(self._root, "Text_again")
    self.Text_sure = g_seekWidgetByName(self._root, "Button_1",handler(self,self.close))
    
    self:updateUI()
    AudioUtils.playEffect("ui_getgoodsmall")
	g_manager:find("UILucky").isPlaying = false
	dump(g_manager:find("UILucky").isPlaying)
end


function UILuckyReward:updateUI()
	self.Panel_title:removeAllChildren()
	-- local effect = g_playUIeffect(6, nil, nil, false, -1)
	-- -- effect:getAnimation():playWithIndex(0, -1, 0)
	-- effect:setPosition(self.Panel_title:getContentSize().width/2, self.Panel_title:getContentSize().height/2)
	-- self.Panel_title:addChild(effect)
	local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	effect:setPosition(self.Panel_title:getContentSize().width/2,self.Panel_title:getContentSize().height/2)
	effect.effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.Panel_title)

    local _size = self.Panel_goods:getContentSize()
    -- if #self.reward>1 then--多个奖励
    	-- self.Panel_other_one:hide()
    	self.ListView_sprite:show()
    	self.ListView_sprite:removeAllItems()
    	local rewardData = self._reader
		local layout = nil
		local num = 4
		local boder = 0 
		self.cells = {}
		
		
		
    	local rewards = {}
    	for i,v in ipairs(self.reward) do
  
			local data = {}
			data.configid = v.configid
			data.count = v.count
			data.id = v.id
			data.award_type = v.award_type
			table.insert(rewards,data)
		end

    	dump(rewards)
    	local rewardDataNum = #rewards
	
		local margin = self.ListView_sprite:getItemsMargin()
		local allMargin = (rewardDataNum - 1)*margin
		boder = (self.ListView_sprite:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
	
		if #rewards  <= 4 then
			for i,v in ipairs(rewards) do
				local goodsInfo = g_tab("TAB_Item", v.configid)
				local item = self.Panel_goods:clone()
				local Panel_item = g_seekWidgetByName(item,"Panel_item")

				-- g_creatItem(nil, item, v.configid)
				local nitem =  G_ItemAll:icon({configid = v.configid,netData = v})
				Panel_item:addChild(nitem)
				g_showItemTips(Panel_item,{configid = v.configid})
				local Text_name = g_seekWidgetByName(item, "Text_name")
				Text_name:setString(goodsInfo.s_Name)
				g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
				if not layout then
					layout = ccui.Layout:create()
					layout:setContentSize(self.ListView_sprite:getContentSize().width,self.Panel_goods:getContentSize().height)
					self.ListView_sprite:addChild(layout)
				end
				layout:addChild(item)
				local x = (i-1)*(Panel_item:getContentSize().width + margin +20) + boder
				item:setPosition(cc.p(x,0))

						-- self.ListView_sprite:pushBackCustomItem(layout)
			end	
		else
			g_createListViewItem(self,self.ListView_sprite,4,rewards,self.Panel_goods,handler(self,self.updateItem),#rewards,nil,nil,nil,nil)
			self:delayFunc(function (  )
	            self.ListView_sprite:scrollToBottom(0.3,false)
	        end,1)
		end

    -- else
		-- self.Panel_other_one:show()
    	-- self.ListView_sprite:hide()
    	-- local v = self.reward[1]
    	-- local goodsInfo = g_tab("TAB_Item", v.configid)
		-- local item = self.Panel_other_one
		-- g_creatItem(nil, item, v.configid)
		-- local Text_name = g_seekWidgetByName(item, "Text_name")
		-- Text_name:setString(goodsInfo.s_Name)
		-- Text_name:setColor(g_getColor(goodsInfo.Quality))
		-- local Text_num = g_seekWidgetByName(item, "Text_num")
		-- Text_num:setString(v.count)

		-- self.Panel_sureBoard:setPositionY(350)
    -- end

    if self.chooseType == 1 then
		local goodsId = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1][2]
		local icon = g_tab("TAB_Item",goodsId,"Icon")
		local haveNum = ItemCache.getItemCount(goodsId)--拥有道具数量
		self.Button_go.haveSum = haveNum
		if  self.typeIndex == 1 then--抽单次
			-- self.Text_go_num:setString(1)
			self.Text_go:setString(string.format(g_getStrById(119), 1))
			self.Button_go.needNum = 1
			self.Button_go.need = 1
		else--多抽
			-- if g_player.vipLv < g_tab("TAB_GlobleValue",10131,"Value") then
			-- 	g_openTips(string.format(g_getStrById(1787),g_tab("TAB_GlobleValue",10131,"Value") ))
			-- 	return 
			-- end
			local needSum2 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1]
			local needSum3 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[2]
			-- if haveNum>=needSum3.Itemnum then
			-- 	-- self.Text_go_num:setString(needSum3.Itemnum)
			-- 	self.Text_go:setString(string.format(g_getStrById(1216), needSum3.Num))
			-- 	self.Button_go.needNum = needSum3.Num
			-- 	self.Button_go.need = needSum3[2]
			-- else
				-- self.Text_go_num:setString(needSum2.Itemnum)
				self.Text_go:setString(string.format(g_getStrById(119), needSum3[1]))
				self.Button_go.needNum = needSum3[1]
				self.Button_go.need = needSum3[3]
			-- end

		end
		self.Button_go.goodsId = goodsId

	elseif self.chooseType == 2 then
		local goodsId = g_tab("TAB_Turnbox", 2, "u_ItemNum")[1][2]
		self.Button_go.goodsId = goodsId
		local icon = g_tab("TAB_Item",goodsId,"Icon")
		local haveNum = ItemCache.getItemCount(goodsId)--拥有道具数量
		self.Button_go.haveSum = haveNum
		if  self.typeIndex == 1 then--抽单次
			-- self.Text_go_num:setString(1)
			self.Text_go:setString(string.format(g_getStrById(119), 1))
			self.Button_go.needNum = 1
			self.Button_go.need = 1
		else--多抽
			-- if g_player.vipLv < g_tab("TAB_GlobleValue",10131,"Value") then
			-- 	g_openTips(string.format(g_getStrById(1787),g_tab("TAB_GlobleValue",10131,"Value") ))
			-- 	return 
			-- end
			local needSum2 = g_tab("TAB_Turnbox", 2, "u_ItemNum")[1]
			local needSum3 = g_tab("TAB_Turnbox", 2, "u_ItemNum")[2]
			-- if haveNum>=needSum3.Itemnum then
				-- self.Text_go_num:setString(needSum3.Itemnum)
				self.Text_go:setString(string.format(g_getStrById(119), needSum3[1]))
				self.Button_go.needNum = needSum3[1]
				self.Button_go.need = needSum3[3]
			-- else
			-- 	-- self.Text_go_num:setString(needSum2.Itemnum)
			-- 	self.Text_go:setString(string.format(g_getStrById(1216), needSum2.Num))
			-- 	self.Button_go.needNum = needSum2.Num
			-- 	self.Button_go.need = needSum2.Itemnum
			-- end

		end
	-- elseif self.chooseType == 3 then  --许愿池单抽
	-- 	local ui = g_manager:find("UIWish")
	-- 	if ui then
	-- 		self.Text_go_num:setString(ui.Text_onewish_num:getString())
	-- 		print(ui.Image_wishcoin.path)
	-- 		self.Image_go_ball:loadTexture(ui.Image_wishcoin.path,1)
	-- 	end
		
	-- elseif self.chooseType == 4 then  --许愿池多抽
	-- 	local ui = g_manager:find("UIWish")
	-- 	if ui then
	-- 		self.Text_go_num:setString(ui.Text_tenwish_num:getString())
	-- 		self.Image_go_ball:loadTexture(ui.Image_wishcoin_ten.path,1)
	-- 	end
		
	end


end

function UILuckyReward:updateItem( item)
	local data = item.data
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local nitem =  G_ItemAll:icon({configid = data.configid,netData = data})
	Panel_item:addChild(nitem)
	g_showItemTips(Panel_item,{configid = data.configid})
	local Text_name = g_seekWidgetByName(item, "Text_name")
	local goodsInfo = g_tab("TAB_Item", data.configid)
	Text_name:setString(goodsInfo.s_Name)
	g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
end

function UILuckyReward:goFunc( sender )
	print(sender.haveSum, sender.needNum,sender.goodsId,sender.need)
	if self.chooseType==1 or self.chooseType==2 then--转盘
		if ItemCache.getItemCount(sender.goodsId) <sender.need then
			print("--------self.chooseType----",self.chooseType,sender.needNum,ItemCache.getItemCount(sender.goodsId))
			if #self.reward == 1 then
				g_showItemNotEnough(sender.goodsId)
			else
				g_showItemNotEnough(sender.goodsId,nil,sender.need)
			end
		else
			dump(sender.needNum)
			local reader = turntable_pb.MSG_TURNTABLE_RURN_REQ()
			reader.ttype = self.chooseType
			reader.count = sender.needNum
			NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RURN_REQ, reader)
			if g_manager:find("UILucky") then
				g_manager:find("UILucky").isPlaying = true
			end
		end
	-- elseif self.chooseType == 3 or self.chooseType== 4 then --许愿池
	-- 	if self.chooseType == 3 then
	-- 		g_manager:find("UIWish"):oneFunc()
	-- 		self:close()
	-- 	else
	-- 		g_manager:find("UIWish"):tenFunc()
	-- 		self:close()
	-- 	end
	end
end


function UILuckyReward:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TURNTABLEREWARD_RESP then --转盘结果

	elseif msgid == msg_pb.MSGID_TURNTABLE_RURN_RESP then --转盘结果
		if reader.returncode == 0 then
			self.reward = reader.award
			self:updateUI()
		end
	end
end

function UILuckyReward:closeFunc()
	
	self:close()

end

return UILuckyReward