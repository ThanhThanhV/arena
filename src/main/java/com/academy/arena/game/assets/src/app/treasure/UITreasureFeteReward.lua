local UITreasureFeteReward = class('UITreasureFeteReward', UIBase)

function UITreasureFeteReward:onInit()
	self.csbPath = 'res/ccs/UITreasureFeteReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_1, handler(self, self.close))
	local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	effect:setPosition(self.nodes.Panel_title_effect:getContentSize().width/2,self.nodes.Panel_title_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.nodes.Panel_title_effect)
	self._reader = self._args.award
	self.ListView_Rank = self.nodes.ListView_reward
	self.Panel_goods = self.nodes.Panel_goods
	self:updateDraw()
	if self._args.luckcount == 10 then
		self.nodes.Text_again:setString(g_getStrById(2607))
	else
		self.nodes.Text_again:setString(g_getStrById(2606))
	end
	self.lottery = g_tab('TAB_TreasureLotteryType', 10)
    self.mynum = ItemCache.getItemCount(self.lottery.u_Item[1])
	if TreasureCache.adventureNumTen > 10 and self.mynum < self.lottery.u_Item[2] then 
      self.nodes.Button_1_0:hide()
      self.nodes.Button_1:setPositionX(self.nodes.Panel_action:getContentSize().width / 2)
	end
	self:addTouchEventListenerWithType(self.nodes.Button_1_0, handler(self, self.luckagain))
	AudioUtils.playEffect("ui_getgoodsmall")
end

function UITreasureFeteReward:luckagain(sender)
	local reader = treasure_pb.MSG_TREASURE_LUCKDRAW_REQ()
	local costdata, ltype = self:getCosterType(self._args.luckcount)
	if ItemCache.getItemCount(costdata[1]) < costdata[2] then
		g_showItemNotEnough(costdata[1])
	else
		reader.count = self._args.luckcount
		reader.itemid = costdata[1]
		reader.itemnum = costdata[2]
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_LUCKDRAW_REQ, reader)
	end
	self:close()
end

function UITreasureFeteReward:getCosterType(ltype)
	local lottery = g_tab('TAB_TreasureLotteryType', ltype)
	if ItemCache.getItemCount(lottery.u_Item[1]) >= lottery.u_Item[2] then
		return lottery.u_Item, 1
	else
		return lottery.u_Cost, 2
	end
end

function UITreasureFeteReward:updateDraw()
	local rewardData = self._reader
	local layout = nil
	local num = 4
	local boder = 0 
	self.cells = {}

	for i,v in ipairs(rewardData) do
		print(i,v)
	end

	local rewardDataNum = #rewardData
	local needCenter = false
	if rewardDataNum < num then
		needCenter = true
	end
	local margin = self.ListView_Rank:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_Rank:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
	if needCenter then
		for i,v in ipairs(rewardData) do
			dump(v)
			local cell = self.Panel_goods:clone()
			local data = {}
			data.count = v.count
			data.configid = v.configid
			data.u_SkinID = {}
			local star = v.star
			if star and star ~= 0 then
				data.star = star
			end
			cell.data = data
			
			local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
			g_setLabelScale(Text_name)
			local Panel_item = g_seekWidgetByName(cell,"Panel_item")
			local itemData = g_tab("TAB_Item",v.configid)
			if #itemData.u_SkinID >0 then
				table.insert( self.pifu,v.configid )
				data.u_SkinID = itemData.u_SkinID
			end
			if itemData.ButtonType == 1 or itemData.ButtonType == 3 or itemData.ItemType == 1023 or itemData.ItemType == 5001 then
				-- body
				if not star or star == 0 then
					data.star = itemData.Star
				else
					data.star = star	
				end
			end
		
			dump(data)
			if v.lv then
				data.lv = v.lv
			end
			local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
			local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_Rank:getContentSize().width,self.Panel_goods:getContentSize().height)
					self.ListView_Rank:addChild(layout)
			end
			if nitem.Image_floorShow then
	            nitem:Image_floorShow()
	        end
			Panel_item:addChild(nitem)
			if itemData.ButtonType == 4 then
				UIBase:addTouchEventListenerWithType(Panel_item,function ( ... )
					local runData = ItemCache.getItemInfo(v.id)
				
					local data  = {score = runData.score, configid = runData.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = runData.count,data = runData}
					g_openDlgWithName("UITipsRunes",DlgManager._tips,data)
				end)
				
			else
				if itemData.ItemType == 5001 then
					UIBase:addTouchEventListenerWithType(Panel_item,function ( ... )
						local heroData = {}
						for ii,vv in ipairs(g_tabSrc("TAB_StarModel")) do
							if g_tab("TAB_Item",v.configid,"HeroID") == vv.HeroId  then
								heroData = vv
								heroData.StarID =vv.HeroId
								heroData.StarLevel =vv.Star
								-- dump(heroData)
								break
							end
						end
						--dump(heroData)
						g_openDlgWithName("UIHeroMessage",DlgManager._border,{heroData = heroData}, 999) 
					end)
				else
					g_showItemTips(Panel_item,{configid = v.configid,star = data.star})
				end
			end
			local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
				cell:setPosition(cc.p(x,-40))
			layout:addChild(cell)
			self:addItemEff(cell)
		end	
	else
		g_createListViewItem(self,self.ListView_Rank,5,rewardData,self.Panel_goods,handler(self,self.updateItem),#rewardData,nil,nil,nil,nil)
	end

	if #rewardData >4 and #rewardData <= 8 then
		self:delayFunc(function (  )
			self.ListView_Rank:scrollToBottom(0.3,false)
		end,1)
	elseif #rewardData > 8 then
		self:delayFunc(function (  )
			self.ListView_Rank:scrollToBottom(0.3,false)
		end,1)
	end
end

function UITreasureFeteReward:updateItem(item)
	-- local Panel_item = cell.root
	-- if not Panel_item then
	-- 	return
	-- end
	-- local data = cell.data
	-- dump(data)
	-- local Icon = 0
	-- local name = g_tab("TAB_Item",data.configid,"s_Name")
	-- local Quality = g_tab("TAB_Item",data.configid,"Quality")
	-- -- local Category = g_tab("TAB_Item",data.configid,"Category")

	-- local Text_num = g_seekWidgetByName(Panel_item,"Text_num")
	-- g_creatItem(nil,Panel_item,data.configid)
	-- g_setString(Text_num,data.itemNum)
	-- local Image_icon_type = g_seekWidgetByName(Panel_item,"Image_icon_type")
	-- if Category == 0 then
		-- Image_icon_type:hide()
	-- else
	-- 	Image_icon_type:show()
	-- 	Image_icon_type:loadTexture("common_".. Category..".png",1)
	-- end
	local _root = item
	local data = {}
	data.configid = item.data.configid
	data.count = item.data.count
	data.award_type = item.data.award_type
	data.id = item.data.id
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	local itemData = g_tab("TAB_Item",data.configid)
	if itemData then
		-- dump(itemData.ItemType == 8001)
		if #itemData.u_SkinID >0 then
			table.insert( self.pifu,data.configid )
		end
		if itemData and (itemData.ButtonType == 1 or itemData.ButtonType == 3 or itemData.ItemType == 1023 or itemData.ItemType == 5001) then
			-- body
			if not data.star then
				data.star = itemData.Star
			else
				data.star = data.star	
			end
		end
		local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		g_seekWidgetByName(item,"Text_name"):setString(g_tab("TAB_Item",data.configid,"s_Name"))
		g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
 
		dump(g_seekWidgetByName(item,"Text_name"):getScale())
		if nitem.Image_floorShow then
			nitem:Image_floorShow()
		end
		_root:addChild(nitem)
		if itemData.ButtonType == 4 then

		else
			g_showItemTips(_root,{configid = data.configid})
		end
		nitem:setPositionY(30)
	else
		print('奖励无配置 configid = ', data.configid)
	end


		
end


function UITreasureFeteReward:addItemEff(node)
	local data = node.data
	local Panel_show_effect = g_seekWidgetByName(node,"Panel_show_effect")
	if Panel_show_effect then
		local Quality = g_tab("TAB_Item",data.configid,"Quality")
		local effect  = GameEffect.createEffect(self,4,5,nil,nil,false,false)
	    effect:addTo(Panel_show_effect)
		effect:setPosition(Panel_show_effect:getContentSize().width/2,Panel_show_effect:getContentSize().height/2 )
		if Quality == 4 then
			effect:setAnimation(0,"org_1",false)
			-- g_delayTrigger(1,function ()
			-- 	effect.effect:setAnimation(0,"org_2",true)
			-- end)
			self:delayFunc(function ()
				effect:setAnimation(0,"org_2",true)
			end,1)
		elseif Quality == 5 then
			effect:setAnimation(0,"red_1",false)
			-- g_delayTrigger(1,function ()
			-- 	effect.effect:setAnimation(0,"red_2",true)
			-- end)
			self:delayFunc(function ()
				effect:setAnimation(0,"red_2",true)
			end,1)
		else
			effect:setAnimation(0,"nor",false)
		end
	end
end

return UITreasureFeteReward