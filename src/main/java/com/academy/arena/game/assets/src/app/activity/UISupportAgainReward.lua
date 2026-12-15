local UISupportAgainReward = class("UISupportAgainReward",UIBase)

function UISupportAgainReward:onInit( ... )
	
self.csbPath = "res/ccs/UISupportAgainReward.csb"
	self._reader = self._args.award
	self.itemConfigid = self._args.itemConfigid
	self.index = self._args.index
	self.costItem = self._args.costItem
	-- self.func = self._args.func
	self:createNode()
	self.pifu = {}
	self.ListView_Rank = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Panel_effect_title = g_seekWidgetByName(self._root,"Panel_title_effect")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Button_sure = g_seekWidgetByName(self._root,"Button_1",handler(self,self.closeUI))
	self.Button_1_0 = g_seekWidgetByName(self._root,"Button_1_0",handler(self,self.again))
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Image_cost_icon = g_seekWidgetByName(self._root,"Image_cost_icon")
	self.Image_close = g_seekWidgetByName(self._root,"Image_close")
	-- self.Text_num:setString(g_getBigNumString(ItemCache.getItemCount(1008)).."/".. 1)
	self.Text_use_num = g_seekWidgetByName(self._root,"Text_use_num")
	self.Image_use_icon = g_seekWidgetByName(self._root,"Image_use_icon")
	if self.index < 5 then
		self.nodes.Text_again:setString(string.format(g_getStrById(3442),1))
	else
		self.nodes.Text_again:setString(string.format(g_getStrById(3442),5))
	end	
	if self.index == 2 then
		g_loadTextureByCode(self.Image_use_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8002,"Icon")..".png",self)
		self.Text_use_num:setString(g_getBigNumString(ItemCache.getItemCount(self.costItem[2].condition[2])).."/".. self.costItem[2].condition[4])
		-- if self.costItem[2].condition[1] - self.costItem[2].progress <= 1 then
		-- 	g_loadTextureByCode(self.Image_use_icon,"res/icon/Item/item_"..g_tab("TAB_Item",self.costItem[1].condition[2],"Icon")..".png",self)
		-- 	self.Text_use_num:setString(g_getBigNumString(ItemCache.getItemCount(self.costItem[1].condition[2])).."/".. 1)
		-- 	if ItemCache.getItemCount(self.costItem[1].condition[2]) < 1 then
		-- 		self.Text_use_num:setColor(g_getColorOfRGB("DC143C"))
		-- 	end
		-- end
	else
		g_loadTextureByCode(self.Image_use_icon,"res/icon/Item/item_"..g_tab("TAB_Item",self.itemConfigid,"Icon")..".png",self)
		self.Text_use_num:setString(g_getBigNumString(ItemCache.getItemCount(self.itemConfigid)).."/".. self.index)
		if ItemCache.getItemCount(self.costItem[1].condition[2]) < self.index then
			self.Text_use_num:setColor(g_getColorOfRGB("DC143C"))
		end
	end	
	
	
	self:updateDraw()
	
	for i,v in ipairs(self.cells) do
		local delay = cc.DelayTime:create((i-1)*0.05)
		local showCall = cc.CallFunc:create(function ()
    		self.cells[i]:show()
		end)
		local scale = self.cells[i]:getScale()
		local scaleAction1 = cc.ScaleTo:create(0.1,scale*1.1)
		local scaleAction2 = cc.ScaleTo:create(0.1,scale)
		local seq = cc.Sequence:create(delay,showCall,scaleAction1,scaleAction2)
		self.cells[i]:runAction(seq)
	end
	self:playActions()
	AudioUtils.playEffect("ui_getgoodsmall")
end

function UISupportAgainReward:hightCall()
	if g_manager:find("UIHighCall") then
		g_manager:find("UIHighCall"):callHero(true)
	end
	self:closeUI()
end

function UISupportAgainReward:playActions()
	local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	effect:setPosition(self.Panel_effect_title:getContentSize().width/2,self.Panel_effect_title:getContentSize().height/2)
	effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.Panel_effect_title)
end


function UISupportAgainReward:updateItem(item)
	
	local _root = item
	local data = table.clone(item.data)  --LUA ERROR: [string ".\protobuf.lua"]:865: star not foundstack traceback:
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
		if itemData.ButtonType == 6 then
			g_setBaoWuName(g_seekWidgetByName(item,"Text_name"),data.configid)					
		end
		g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
		dump(g_seekWidgetByName(item,"Text_name"):getScale())
		if nitem.Image_floorShow then
			nitem:Image_floorShow()
		end
		_root:addChild(nitem)
		if itemData.ButtonType == 4 then
			UIBase:addTouchEventListenerWithType(_root,function ( ... )
				local runData = ItemCache.getItemInfo(data.id)
			
				local data  = {score = runData.score, configid = runData.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = runData.count,data = runData}
				g_openDlgWithName("UITipsRunes",DlgManager._tips,data)
			end)
		elseif itemData.ButtonType == 6 and data.id and ItemCache.getItemInfo(data.id) then
			g_showItemTips(_root,{configid = data.configid, netData = ItemCache.getItemInfo(data.id)})
		elseif itemData.ItemType == 11001 then
			self:addTouchEventListenerWithType(_root, function()
              	g_openDlgWithName("UITipsCard",DlgManager._tips,{ data = CardCache.getCard(g_tab("TAB_Item", data.configid, 'TotemID'))})
          end)
		else
			g_showItemTips(_root,{configid = data.configid})
		end
		nitem:setPositionY(30)
	else
		print('奖励无配置 configid = ', data.configid)
	end


		
end

function UISupportAgainReward:updateWarItem(item)

end


function UISupportAgainReward:updateDraw()
	local rewardData = self._reader
	local layout = nil
	local num = 4
	local boder = 0 
	self.cells = {}
	

	local rewardDataNum = #rewardData
	local needCenter = false
	if rewardDataNum < num then
		needCenter = true
	end
	local margin = self.ListView_Rank:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_Rank:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
	
	if needCenter then
		printLog(rewardData.award)
		for i,v in ipairs(rewardData) do
			dump(v)
			local cell = self.Panel_goods:clone()
			local data = {}
			data.count = v.count
			data.configid = v.configid
			data.id = v.id
			data.u_SkinID = {}
			local star = v.star
			if star and star ~= 0 then
				data.star = star
			end
			cell.data = data
			local itemData = g_tab("TAB_Item",v.configid)
			local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
			if itemData.ButtonType == 6 then
				g_setBaoWuName(Text_name,v.configid)					
			end
			g_setLabelScale(Text_name)
			local Panel_item = g_seekWidgetByName(cell,"Panel_item")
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
			elseif itemData.ButtonType == 6 and data.id and ItemCache.getItemInfo(data.id) then
				g_showItemTips(Panel_item,{configid = data.configid, netData = ItemCache.getItemInfo(data.id)})
			elseif itemData.ItemType == 11001 then
				self:addTouchEventListenerWithType(Panel_item, function()
              g_openDlgWithName("UITipsCard",DlgManager._tips,{data = CardCache.getCard(g_tab("TAB_Item", v.configid, 'TotemID'))})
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
		g_createListViewItem(self,self.ListView_Rank,4,rewardData,self.Panel_goods,handler(self,self.updateItem),#rewardData,nil,nil,nil,nil)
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

function UISupportAgainReward:again( ... )
	if self.index == 2 then
		
		-- if self.costItem[2].condition[1] - self.costItem[2].progress <= 1  then
		-- 	g_manager:find("UIActivitySupportFloor"):getOne({index = 1,costNum = self.costItem[1].condition[4]})
		-- else
			g_manager:find("UIActivitySupportFloor"):costOne()	
		-- end
	else
		if self.index == 1 then
			g_manager:find("UIActivitySupportFloor"):getOne({index = self.index,costNum = self.costItem[1].condition[4]})
		else
			g_manager:find("UIActivitySupportFloor"):getOne({index = self.index,costNum = self.costItem[1].condition[5]})
		end	
	end	
end

function UISupportAgainReward:onExit()
	if self.func then
		self.func()
	end
end

function UISupportAgainReward:addItemEff(node)
	local data = node.data
	local Panel_show_effect = g_seekWidgetByName(node,"Panel_show_effect")
	local Quality = g_tab("TAB_Item",data.configid,"Quality")
	if g_tab('TAB_Item', data.configid, 'ItemType') == 11001 then
		local effect  = GameEffect.createEffect(self,4,13,nil,nil,false,false)
    effect:addTo(Panel_show_effect)
		effect:setPosition(Panel_show_effect:getContentSize().width/2,Panel_show_effect:getContentSize().height/2 )
		effect:setAnimation(0,"animation",true)
	else
		local effect  = GameEffect.createEffect(self,4,5,nil,nil,false,false)
	    effect:addTo(Panel_show_effect)
		effect:setPosition(Panel_show_effect:getContentSize().width/2,Panel_show_effect:getContentSize().height/2 )
		if Quality == 4 then
			effect:setAnimation(0,"org_1",false)
			
			self:delayFunc(function ()
				effect:setAnimation(0,"org_2",true)
			end,1)
		elseif Quality == 5 then
			effect:setAnimation(0,"red_1",false)
			
			self:delayFunc(function ()
				effect:setAnimation(0,"red_2",true)
			end,1)
		else
			effect:setAnimation(0,"nor",false)
		end
	end
end

function UISupportAgainReward:closeUI()
	collectgarbage("collect")
	self:close()
end



return UISupportAgainReward