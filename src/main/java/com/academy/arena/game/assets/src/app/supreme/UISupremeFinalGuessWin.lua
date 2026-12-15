local UISupremeFinalGuessWin = class("UISupremeFinalGuessWin",UIBase)

function UISupremeFinalGuessWin:onInit()
    self.csbPath = "res/ccs/UISupremeFinalGuessWin.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local effect = GameEffect.createEffect(self,4,6,nil,nil,false)
	effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation_1",false)
	effect:addTo(self.nodes.Panel_win_effect)
	AudioUtils.playEffect("ui_getgoodsmall")

	self._reader = self._args
	self.sen_round = TopCompetitionCache.final.round
    if TopCompetitionCache.final.stage == 2 then
        self.sen_round = self.sen_round + 3
    elseif TopCompetitionCache.final.stage == 3 then
        self.sen_round = self.sen_round + 3 + 2
    end
	self.nodes.Text_gongxi:setString(string.format(g_getStrById(2551), self.sen_round))

	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.ListView_Rank = g_seekWidgetByName(self._root,"ListView_reward")
	self:updateDraw()
end

function UISupremeFinalGuessWin:updateDraw()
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
			-- g_setLabelScale(Text_name)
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

function UISupremeFinalGuessWin:updateItem(item)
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
		-- g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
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
		else
			g_showItemTips(_root,{configid = data.configid})
		end
		nitem:setPositionY(30)
	else
		print('奖励无配置 configid = ', data.configid)
	end


		
end

function UISupremeFinalGuessWin:addItemEff(node)
	local data = node.data
	local Panel_show_effect = g_seekWidgetByName(node,"Panel_show_effect")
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

return UISupremeFinalGuessWin