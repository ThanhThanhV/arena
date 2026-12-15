local UIReward = class("UIReward",UIBase)

function UIReward:onInit()
	self.csbPath = "res/ccs/UIReward.csb"
	if self._args.moreui then
			self.moreUIType  = self._args.moreui
			self._args = self._args.award
	end
	self._reader = self._args
	self.isShow = self._reader.isShow
	-- self.func = self._args.func
	if self._args.func then
		 self._reader = self._args.award
	end
	self:createNode()
	if g_manager:find("UIGuildTask") then
		
		g_closeDlgWithName("UIGuildTask")
		-- g_openDlgWithName("UIGuildTask")
		-- g_checkLearnTaskEnd()
	end
	self.pifu = {}
	self.ListView_Rank = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Panel_effect_title = g_seekWidgetByName(self._root,"Panel_title_effect")
	self.Panel_warcraft_reward = g_seekWidgetByName(self._root,"Panel_warcraft_reward")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Text_2 = g_seekWidgetByName(self._root,"Text_title"):hide()
	self.Panel_high_call = g_seekWidgetByName(self._root,"Panel_high_call"):hide()
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.hightCall))
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Image_cost_icon = g_seekWidgetByName(self._root,"Image_cost_icon")
	self.Image_close = g_seekWidgetByName(self._root,"Image_close")
	g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_1008.png",self)
	self.Text_num:setString(g_getBigNumString(ItemCache.getItemCount(1008)).."/".. 1)
	if ItemCache.getItemCount(1008) <=0 then
		self.Text_num:setColor(g_getColorOfRGB("DC143C"))
	end
	if self.isShow and g_manager:find("UIHighCall") then
		self._reader = self._reader.award
		self.Panel_high_call:show()
		self.Image_close:setPositionY(self.Image_close:getPositionY() - self.Panel_high_call:getContentSize().height)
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

function UIReward:hightCall()
	if g_manager:find("UIHighCall") then
		g_manager:find("UIHighCall"):callHero(true)
	end
	self:closeUI()
end

function UIReward:playActions()
	local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	effect:setPosition(self.Panel_effect_title:getContentSize().width/2,self.Panel_effect_title:getContentSize().height/2)
	effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.Panel_effect_title)
end


function UIReward:updateItem(item)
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

function UIReward:updateWarItem(item)
	-- local item = item.root
	-- if not item then
	-- 	return
	-- end
	-- local data = cell.data
	-- local itemLocalData = g_tab("TAB_Item",data.configid)
	-- local Level = g_tab("TAB_Technology",data.configid,"Level")
	-- local Image_warcraft = g_seekWidgetByName(item,"Image_warcraft")
	-- local Image_warskill_icon = g_seekWidgetByName(item,"Image_warskill_icon")
	-- Image_warskill_icon:loadTexture(g_getdecode("res/icon/Item/item_"..itemLocalData.Icon..".png"))
	-- Image_warcraft:loadTexture("common_6"..itemLocalData.Type..".png",1)
	-- local Image_skill_lv = g_seekWidgetByName(item,"Image_skill_lv")
	-- Image_skill_lv:loadTexture("type_".. itemLocalData.Type.."_"..Level ..".png",1)
	-- local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
	-- Text_item_num:setString("x"..data.itemNum)
	-- local Text_warcraft_des = g_seekWidgetByName(item,"Text_warcraft_des")
	-- Text_warcraft_des:setString(itemLocalData.s_Des)
end


function UIReward:updateDraw()
	local rewardData = self._reader
	local layout = nil
	local num = 4
	local boder = 0 
	self.cells = {}
	

	local rewardDataNum = #rewardData
	for i,v in ipairs(rewardData) do
		if v.configid == 1999 then
			rewardDataNum = rewardDataNum - 1
		end
	end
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
		if v.configid == 1999 then
		else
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
						for ii,vv in ipairs(table.clone(g_tabSrc("TAB_StarModel"))) do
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

function UIReward:onExit()
	if self.func then
		self.func()
	end

	if self._args.func then
		self._args.func()
	end
end

function UIReward:addItemEff(node)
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

function UIReward:closeUI()
	collectgarbage("collect")
	if #self.pifu ~= 0 then
		local data = ItemCache.getItemInfoByConfigid(self.pifu[1])
		g_openDlgWithName('UIMyHeroSkinMax', nil, {configid = g_tab("TAB_Item",self.pifu[1], 'u_SkinID')[1], id = data.id, itemid = self.pifu[1]})
	end

	if self.moreUIType then
		g_closeMoreDlgWithName('UIReward', self.moreUIType)
	else
		self:close()
	end
	
	-- g_checkLevelUp()
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver()
	end
	if g_manager:find("UIGuildTask") then
		g_checkLearnTaskEnd()
	end
	if g_manager:find("UICity") and not g_manager:find("UIEquip")  then
		if not g_is_ios_check then
			g_manager:find('UICity'):drawTask(true)
		end
	end
end

function UIReward:update()
  --   if self.ListView_Rank and self.cells then
		-- local innerSize = self.ListView_Rank:getInnerContainerSize()
  --       local listviewSize = self.ListView_Rank:getContentSize()
  --       local posX = self.ListView_Rank:getInnerContainer():getPositionX()
  --       if posX ~= self.ListView_Rank.posX then
	 --        for i,item in ipairs(self.cells) do
	 --            local itemSize = item:getContentSize()
	 --            local itemPosX = item:getPositionX()
	 --            -- aa = bb +cc 
	 --            if 0 <= itemPosX + posX + itemSize.width*2 and listviewSize.width + itemSize.width*2 >= itemPosX + posX then
	 --                item:reload()
	 --            else
	 --                item:unload()
	 --            end
	 --        end
	 --        self.ListView_Rank.posX = self.ListView_Rank:getInnerContainer():getPositionX()
  --       end
  --   end
end

return UIReward