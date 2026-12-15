local UILucky = class("UILucky", UIBase)

function UILucky:onInit()
	self.csbPath = "res/ccs/UILucky.csb"
	self:createNode()
	if GAME_NAME == "xiyou" then
		g_manager:find("UIMainHome"):hide()
	end
	g_seekWidgetByName(self._root, "Button_close", handler(self, self.closeFunc))
	self.index = 1
	self.Text_countdown = g_seekWidgetByName(self._root, "Text_countdown")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    -- self.Button_tips2 = g_seekWidgetByName(self._root, "Button_tips2", handler(self, self.rule2Func))
	self.Button_look_more = g_seekWidgetByName(self._root,"Button_look_more",handler(self,self.lookMore))
	if g_player.lv >= g_tab("TAB_GlobleValue",10462,"Value") then
		g_seekWidgetByName(self._root,"Image_activtiyBg",handler(self,self.endPlayFunc))
	end
	self.Panel_refresh_effect = g_seekWidgetByName(self._root,"Panel_refresh_effect")
	self.delTime = 0
    self.Panel_effect_boxs = {}
    self.Panel_pray = g_seekWidgetByName(self._root, "Panel_pray")

	self.Panel_effect_box = g_seekWidgetByName(self._root,"Panel_effect_box"):hide()

   	self.ListView_get_tips = g_seekWidgetByName(self._root, "ListView_get_tips")
   	self.Panel_playLog = g_seekWidgetByName(self._root, "Panel_playLog")
   	
	self.Panel_probability = g_seekWidgetByName(self._root,"Panel_probability",handler(self,self.proHide)):hide()

    self.Text_totalpoints = g_seekWidgetByName(self._root, "Text_totalpoints")
    
    self.LoadingBar_Activity = g_seekWidgetByName(self.Panel_pray, "LoadingBar_Activity")
    self.Image_have_icon  = g_seekWidgetByName(self._root, "Image_have_icon")
    self.Text_have_num = g_seekWidgetByName(self._root, "Text_have_num")
    self.Image_cost = g_seekWidgetByName(self._root, "Image_cost")
    self.Text_cost = g_seekWidgetByName(self._root, "Text_cost")
	self.Button_ordinary = g_seekWidgetByName(self._root, "Button_ordinary", handler(self, self.chooseOrdinary), nil, 1.0)
	self.Button_ordinary.isRefush = false
    self.Text_ordinary = g_seekWidgetByName(self.Button_ordinary, "Text_ordinary")
	self.Button_high = g_seekWidgetByName(self._root, "Button_high", handler(self, self.choosehigh), nil, 1.0)
	self.Button_high.isRefush = false
    self.Text_advanced = g_seekWidgetByName(self.Button_high, "Text_advanced")
    self.Button_refresh = g_seekWidgetByName(self._root, "Button_refresh", handler(self, self.refreshFunc))
    self.Text_beFresh = g_seekWidgetByName(self._root, "Text_beFresh")
    self.Text_next = g_seekWidgetByName(self._root, "Text_next")
    self.Text_next_time = g_seekWidgetByName(self._root, "Text_next_time")
    self.Image_activtiyBg = g_seekWidgetByName(self._root,"Image_activtiyBg")
    self.Panel_high_effect  = g_seekWidgetByName(self._root,"Panel_high_effect")

	self.Images = {
		"quality_small_0.png",
		"quality_small_1.png",
		"quality_small_2.png",
		"quality_small_3.png",
		"quality_small_4.png",
		"quality_small_5.png",
		"quality_small_6.png"
	}
	 if GAME_NAME == "xiyou" then
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))


        self.Text_coins_num_2 = g_seekWidgetByName(self._root,"Text_coins_num_2")
        self.Button_coins_add_2 = g_seekWidgetByName(self._root,"Button_coins_add_2",handler(self,self.openGoldUI))
        self.Image_coins_1 = g_seekWidgetByName(self._root,"Image_coins_1")
        self.Image_coins_2 = g_seekWidgetByName(self._root,"Image_coins_2")

    end
    self.Button_one = g_seekWidgetByName(self._root, "Button_one", handler(self, self.btnOneFunc))
    self.Image_item_icon = g_seekWidgetByName(self.Button_one, "Image_item_icon")
    self.Button_ten = g_seekWidgetByName(self._root, "Button_ten", handler(self, self.btnTenFunc))
    self.Image_item_icon2 = g_seekWidgetByName(self.Button_ten, "Image_item_icon")
	self.Text_ten_num = g_seekWidgetByName(self.Button_ten, "Text_ten_num")
	self.Text_ten = g_seekWidgetByName(self.Button_ten, "Text_ten")
	self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.gotoShop))
	g_seekWidgetByName(self._root,"Text_one"):setString(string.format(g_getStrById(554),1 ))
	self.Panel_probability_item = g_seekWidgetByName(self._root,"Panel_probability_item")
	self.ListView_probability = g_seekWidgetByName(self._root,"ListView_probability")
	self.Panel_rotary = {}
	for i=1,8 do
		self.Panel_rotary[i] = g_seekWidgetByName(self._root, "Panel_rotary"..i)
	
		self.Panel_rotary[i].Image_select = g_seekWidgetByName(self.Panel_rotary[i], "Image_select")
		self.Panel_rotary[i].Panel_item = g_seekWidgetByName(self.Panel_rotary[i], "Panel_item")
		self.Panel_rotary[i].Panel_effect = g_seekWidgetByName(self.Panel_rotary[i], "Panel_effect")
		
	end
	self:addReddot(self.__cname, self.nodes.Button_ordinary, -3, -4, ActivityCache.reddotLuckyTabs, 1, 1)
	self:addReddot(self.__cname, self.nodes.Button_high, -3, -4, ActivityCache.reddotLuckyTabs, 1, 2)
	self:chooseOrdinary({isRefush = false})
	self:updateLog()
	-- self:setProbability()


end

function UILucky:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{9})
end

function UILucky:setProbability()
	local str = g_tab("TAB_Turnbox",self.chooseType,"s_ShowPro")
	local data = string.split(str,"|")
	dump(data)
	self.ListView_probability:stopAllActions()
	self.ListView_probability:removeAllChildren()
	local datas = {}
	for i=1,#data do
		local d = {}
		if i%2 == 0 then
			d.probability = data[i]
			d.name = data[i-1]
			table.insert( datas,d )
		end
		
		-- self.ListView_probability:pushBackCustomItem(item)
	end
	dump(datas)
	g_createListViewItem(self.ListView_probability,self.ListView_probability,2,datas,self.Panel_probability_item,handler(self,self.updateItem),#datas)
end
function UILucky:updateItem(item)
	local Text_item_name_show = g_seekWidgetByName(item,"Text_item_name_show")
	Text_item_name_show:setString(item.data.name)
	local Text_item_pro = g_seekWidgetByName(item,"Text_item_pro")
	Text_item_pro:setString(item.data.probability)
end
function UILucky:proHide(  )
	self.Panel_probability:hide()
end
function UILucky:lookMore(  )
	self.Panel_probability:show()
	self:setProbability()
end

function UILucky:gotoShop(  )
	-- g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,4})
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{2,nil,7})
end

function UILucky:ruleFunc( ... )
	if self.isPlaying then
		return 
	end
	g_openDlgWithName("UIRule", nil, {13})
end

function UILucky:rule2Func( ... )
	if self.isPlaying then
		return 
	end
	g_openDlgWithName("UIRule", nil, {12})
end


--刷新转盘上的物品
function UILucky:refreshGoodsList(goodsList)
	-- dump(goodsList)
	-- for i,v in pairs(self.Panel_rotary) do
	-- 	local data = {}
	-- 	data.configid = goodsList[i].itemid
	-- 	data.count = goodsList[i].count
	-- 	dump(data)
	-- 	local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
	-- 	local itemPanel = g_seekWidgetByName(v,"Panel_item")
	-- 	itemPanel:addChild(nitem)
	-- 	if goodsList[i].black == 1 then
	-- 		g_gray(itemPanel)
	-- 		g_gray(nitem)
	-- 		g_gray(v)
	-- 	end
	-- end
	for i,v in ipairs(goodsList) do
		self:delayFunc(function ( ... )
			local data = {}
			data.configid = v.itemid
			data.count = v.count
			local itemData = g_tab("TAB_Item",v.itemid)
			if itemData.ButtonType == 1 or itemData.ItemType == 6001 then
				data.star = itemData.Star
			end
			local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
			local itemPanel = g_seekWidgetByName(self.Panel_rotary[i],"Panel_item")
			itemPanel:removeAllChildren()
			itemPanel:addChild(nitem)
			self.Panel_rotary[i].nitem = nitem
			self.Panel_rotary[i]:show()
			g_showItemTips(itemPanel,{configid = data.configid})
			
			local Image_rotary_bg = g_seekWidgetByName(self.Panel_rotary[i],"Image_rotary_bg")
			local Image_select = g_seekWidgetByName(self.Panel_rotary[i],"Image_select")
			if GAME_NAME == "xiyou" then
				g_seekWidgetByName(nitem, "Image_bg"):hide()
				if self.chooseType == 1 then
					Image_rotary_bg:loadTexture("ui_lucky_12.png",1)
					Image_select:loadTexture("ui_lucky_2.png",1)
				else
					Image_rotary_bg:loadTexture("ui_lucky_11.png",1)
					Image_select:loadTexture("ui_lucky_1.png",1)
				end
			end
			

			if v.black == 1 then
				print("-------")
				g_gray(itemPanel)
				g_gray(nitem)
				g_gray(self.Panel_rotary[i])
				g_gray(g_seekWidgetByName(nitem, "Image_bg"))
				g_gray(g_seekWidgetByName(nitem, "Image_icon"))
				-- g_gray(g_seekWidgetByName(nitem, "Image_quality"))
				-- g_gray(g_seekWidgetByName(nitem, "Image_race_type"))
				if g_seekWidgetByName(nitem, "Image_race_type") then
					g_disGray(g_seekWidgetByName(nitem, "Image_race_type"))
				end
				g_seekWidgetByName(nitem, "eff_panel"):hide()
			else
				g_disGray(g_seekWidgetByName(nitem, "Image_bg"))
				g_disGray(g_seekWidgetByName(nitem, "Image_icon"))
				-- g_disGray(g_seekWidgetByName(nitem, "Image_quality"))
				if g_seekWidgetByName(nitem, "Image_race_type") then
					g_disGray(g_seekWidgetByName(nitem, "Image_race_type"))
				end
					
				g_seekWidgetByName(nitem, "eff_panel"):show()
			end
		end,0.01*(i-1))
		
	end
	-- self:updateGray()
end

function UILucky:updateGray()
	-- if ActivityCache.luckTurnTable and ActivityCache.luckTurnTable.invalidpos then
		-- print("========================================================================")
		local data 
		if self.chooseType == 1 then
			data = ActivityCache.luckTurnTable.lowboxreward[1].reward
		else
			data = ActivityCache.luckTurnTable.higboxreward[1].reward
		end
		for i,v in pairs(self.Panel_rotary) do
			local index = i
			if data[index].black == 1 then
				g_gray(g_seekWidgetByName(self.Panel_rotary[i],"Panel_item"))
				g_gray(v.nitem)
				g_gray(v)
				g_gray(g_seekWidgetByName(v.nitem, "Image_bg"))
				g_gray(g_seekWidgetByName(v.nitem, "Image_icon"))
				-- g_gray(g_seekWidgetByName(nitem, "Image_quality"))
				if g_seekWidgetByName(v.nitem, "Image_race_type") then
					g_gray(g_seekWidgetByName(v.nitem, "Image_race_type"))
				end
				-- g_gray(g_seekWidgetByName(v.nitem, "Image_race_type"))
				g_seekWidgetByName(v.nitem, "eff_panel"):hide()
			else
				g_disGray(g_seekWidgetByName(v.nitem, "Image_bg"))
				g_disGray(g_seekWidgetByName(v.nitem, "Image_icon"))
				-- g_disGray(g_seekWidgetByName(nitem, "Image_quality"))
				-- g_disGray(g_seekWidgetByName(v.nitem, "Image_race_type"))	
				if g_seekWidgetByName(v.nitem, "Image_race_type") then
					g_disGray(g_seekWidgetByName(v.nitem, "Image_race_type"))
				end
				g_seekWidgetByName(v.nitem, "eff_panel"):show()
			end
		end
	-- end

end

function UILucky:chooseOrdinary(sender)

	if self.isPlaying or self.isRefresh then
		return 
	end
	self.index = 1
	self.chooseType = 1
	self.Button_ordinary:setBright(false)
	self.Button_high:setBright(true)
	if GAME_NAME == "xiyou" then
	else
		self.Text_ordinary:setColor(cc.c3b(113,49,11))
		self.Text_advanced:setColor(cc.c3b(242,226,176))
	end
	g_loadTextureByCode(self.Image_activtiyBg,"res/images/UILucky/lucky_bg_1.png")

	for i,v in ipairs(self.Panel_rotary) do
		-- v.Image_ordinary:show()
		-- v.Image_high:hide()
		v.Image_select:hide()
		v.Panel_item:removeAllChildren()
	end
	self.Panel_high_effect:removeAllChildren()
	self.Panel_rotary[1].Image_select:show()
	local data = ActivityCache.luckTurnTable.lowboxreward[1].reward
	self:refreshGoodsList(data)
	self:updateTitleBoard()
	if  not sender.isRefush then
		self:setBox()
	end
	

end


function UILucky:choosehigh(sender)
	if self.isPlaying or self.isRefresh then
		return 
	end
	self.index = 1
	self.chooseType = 2
	self.Button_ordinary:setBright(true)
	self.Button_high:setBright(false)
	if GAME_NAME == "xiyou" then
	else
		self.Text_advanced:setColor(cc.c3b(113,49,11))
		self.Text_ordinary:setColor(cc.c3b(242,226,176))
	end
	self:addEffect(self.Panel_high_effect,43)
	g_loadTextureByCode(self.Image_activtiyBg,"res/images/UILucky/lucky_bg_2.png",self)

	for i,v in ipairs(self.Panel_rotary) do
		-- v.Image_ordinary:hide()
		-- v.Image_high:show()
		v.Image_select:hide()

	end
	self.Panel_rotary[1].Image_select:show()
	local data = ActivityCache.luckTurnTable.higboxreward[1].reward
	self:refreshGoodsList(data)
	self:updateTitleBoard()
	print("====================",sender.isRefush)
	if not sender.isRefush then
		self:setBox()
	end
end

function UILucky:addEffect(node,id)
	local effect  = GameEffect.createEffect(self,4,id,nil,nil,false,false)
    effect:addTo(node)
	effect:setPosition(node:getContentSize().width/2,node:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
end

function UILucky:setBox( ... )
	for i,v in ipairs(self.Panel_effect_boxs) do
		if v then
			v:removeFromParent()
		end
		
	end
	self.Panel_effect_boxs = {}
	local data = {}
	local _percent = 0
	if self.chooseType == 1 then
		data = ActivityCache.luckTurnTable.lowboxreward
		-- self.Text_totalpoints:setString(g_getStrById(552)..":".. data[1].boxscore)
		self.Text_totalpoints:setString( data[1].boxscore.."/".. 1000)
		_percent = (data[1].boxscore/1000)*100
	elseif self.chooseType == 2 then
		data = ActivityCache.luckTurnTable.higboxreward
		-- self.Text_totalpoints:setString(g_getStrById(552)..":".. data[1].boxscore)
		self.Text_totalpoints:setString( data[1].boxscore.."/".. 1000)
		_percent = (data[1].boxscore/1000)*100
	end
	self.LoadingBar_Activity:setPercent(_percent)
	local posx = self.Panel_pray:getContentSize().width/10
	
	local size = self.Panel_pray:getContentSize()
	 for i,v in ipairs(g_tab("TAB_Turnbox", self.chooseType, "u_PointReward")) do
    	local Panel_effect_box = self.Panel_effect_box:clone():show()
		table.insert(self.Panel_effect_boxs,Panel_effect_box)
		local dataValue = {}
		for k,p in ipairs(g_tabSrc("TAB_Drop")) do
			if p.DropID == v[2] then
				dataValue = p
				break
			end
		end
    	local Text_num_item = g_seekWidgetByName(Panel_effect_box,"Text_num_item")
		Text_num_item:setString(dataValue.MinDropNum)
		local Text_num = g_seekWidgetByName(Panel_effect_box,"Text_num")
		Text_num:setString(v[1])
		local Image_33 = g_seekWidgetByName(Panel_effect_box,"Image_33")
		dump(dataValue.DropItemID)
		g_loadTextureByCode(Image_33,"res/icon/Item/item_"..g_tab("TAB_Item",dataValue.DropItemID,"Icon")..".png",self)
    	local Button_Chest = g_seekWidgetByName(Panel_effect_box,"Button_Chest")
    	Button_Chest.index = i
		Panel_effect_box.index = i
		Panel_effect_box.configid = dataValue.DropItemID
		if GAME_NAME == "xiyou" then
		else
			Button_Chest:loadTexture(self.Images[g_tab("TAB_Item",dataValue.DropItemID,"Quality")+1],1)
		end
		UIBase:addTouchEventListenerWithType(Button_Chest,function()
			if not	g_isFinishByIndex(data[1].boxmark, i) and  data[1].boxscore >= v[1] then
				self:getRewardFunc(i)
			else
				self:showRewardsFunc(dataValue.DropItemID)
			end	
		end)
		Panel_effect_box:addTo(self.Panel_pray)
		Panel_effect_box:setPosition(posx*v[1]/100,0)

		-- if self.Text_totalpoints < v[1] then
		-- 	g_gray(Panel_effect_box)
		-- else
		-- 	g_disGray(Panel_effect_box)	
		-- end
		if g_isFinishByIndex(data[1].boxmark, i)    then
			g_gray(Panel_effect_box)
			g_gray(Image_33)
			g_gray(Button_Chest)

			if GAME_NAME == "xiyou" then
				g_seekWidgetByName(Panel_effect_box,"Image_nowshow"):show()
			end
			
		-- elseif data[1].boxscore < v[1] then
		-- 	g_gray(Panel_effect_box)
		-- 	g_gray(Image_33)
		else
			g_disGray(Panel_effect_box)
			g_disGray(Image_33)
			g_disGray(Button_Chest)
			if GAME_NAME == "xiyou" then
				g_seekWidgetByName(Panel_effect_box,"Image_nowshow"):hide()
			end
		end
		self:addReddot(self.__cname, Button_Chest, -16, -19, ActivityCache.reddotLuckyStage, 1, {luckytype = self.chooseType, index = i, score = v[1]})
    end
    self:showReddot()
end

function UILucky:updateTitleBoard()
	
	-- dump(data)
    local data = {}
	local _percent = 0
	local Image_title = g_seekWidgetByName(self._root,"Image_title")
	local Image_luckynum_bg = g_seekWidgetByName(self._root,"Image_luckynum_bg")
	local Image_Activity = g_seekWidgetByName(self._root,"Image_Activity")
	local LoadingBar_Activity = g_seekWidgetByName(self._root,"LoadingBar_Activity")
	local Image_nowshow_bg = g_seekWidgetByName(self._root,"Image_nowshow_bg")
	local Image_nowshow = g_seekWidgetByName(self._root,"Image_nowshow")
	
	self:addReddot(self.__cname, self.Button_refresh, -10, -8, ActivityCache.reddotLuckyRaffle, 1, self.chooseType)
	if self.chooseType == 1 then
		data = ActivityCache.luckTurnTable.lowboxreward
		-- self.Text_totalpoints:setString(g_getStrById(552)..":".. data[1].boxscore)
		self.Text_totalpoints:setString( data[1].boxscore.."/".. 1000)

		if GAME_NAME == "xiyou" then
			Image_title:loadTexture("ui_lucky_22.png",1)
			Image_luckynum_bg:loadTexture("ui_lucky_4.png",1)
			Image_Activity:loadTexture("ui_lucky_5.png",1)
			LoadingBar_Activity:loadTexture("ui_lucky_6.png",1)
			Image_nowshow_bg:loadTexture("ui_lucky_18.png",1)
			Image_nowshow:loadTexture("ui_lucky_17.png",1)

		end

	elseif self.chooseType == 2 then
		data = ActivityCache.luckTurnTable.higboxreward
		-- self.Text_totalpoints:setString(g_getStrById(552)..":".. data[1].boxscore)
		self.Text_totalpoints:setString( data[1].boxscore.."/".. 1000)
		if GAME_NAME == "xiyou" then
			Image_title:loadTexture("ui_lucky_21.png",1)
			Image_luckynum_bg:loadTexture("ui_lucky_3.png",1)
			Image_Activity:loadTexture("ui_lucky_13.png",1)
			LoadingBar_Activity:loadTexture("ui_lucky_14.png",1)
			Image_nowshow_bg:loadTexture("ui_lucky_16.png",1)
			Image_nowshow:loadTexture("ui_lucky_15.png",1)
		end
	end


	if GAME_NAME == "xiyou" then
		if self.chooseType == 1 then
			self.Text_coins_num_2:setString(g_getBigNumString(ItemCache.getItemCount(1004)))
		    self.Text_coins_num_1:setString(g_getBigNumString(ItemCache.getItemCount(8002)))

		    local icon1 = g_tab("TAB_Item",8002,"Icon")
		    local icon2 = g_tab("TAB_Item",1004,"Icon")
		    g_loadTextureByCode(self.Image_coins_1,"res/icon/Item/item_"..icon1..".png",self)
		    g_loadTextureByCode(self.Image_coins_2,"res/icon/Item/item_"..icon2..".png",self)
		elseif self.chooseType == 2 then
			self.Text_coins_num_2:setString(g_getBigNumString(ItemCache.getItemCount(1005)))
		    self.Text_coins_num_1:setString(g_getBigNumString(ItemCache.getItemCount(8002)))

		    local icon1 = g_tab("TAB_Item",8002,"Icon")
		    local icon2 = g_tab("TAB_Item",1005,"Icon")
		    g_loadTextureByCode(self.Image_coins_1,"res/icon/Item/item_"..icon1..".png",self)
		    g_loadTextureByCode(self.Image_coins_2,"res/icon/Item/item_"..icon2..".png",self)
		end
	end
	
	
	local haveNum = 0
	if self.chooseType == 1 then
		local goodsId = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1][2]
		local icon = g_tab("TAB_Item",goodsId,"Icon")
		-- self.Image_have_icon:loadTexture("item_"..icon..".png",1)
		-- self.Image_item_icon:loadTexture("item_"..icon..".png",1)
		-- self.Image_item_icon2:loadTexture("item_"..icon..".png",1)
		g_loadTextureByCode(self.Image_item_icon2,"res/icon/Item/item_"..goodsId..".png",self)
		g_loadTextureByCode(self.Image_item_icon,"res/icon/Item/item_"..goodsId..".png",self)
		g_createClickIcon(self.Image_have_icon,goodsId,self)
		if GAME_NAME == "xiyou" then
			self.Text_fresh = g_seekWidgetByName(self.Button_refresh,"Text_fresh"):show()
		end
		haveNum = ItemCache.getItemCount(goodsId)
	    self.Text_have_num:setString(ItemCache.getItemCount(goodsId))
	    self.Button_ten.haveNum = haveNum
		self.Button_one.haveNum = haveNum
		self.Button_one.goodsId = goodsId
		self.Button_ten.goodsId = goodsId
		self.Button_ten.count = 15
	    if data[1].refreshtime == 0 then--免费刷新
	    	self.Text_beFresh:show()
	    	self.Text_next:hide()
	    	self.Image_cost:hide()
	    	self.Text_next_time:hide()
	    	self.Text_cost:hide()
			self.Text_cost.num = 0
			self.Button_refresh.num = 0
			if GAME_NAME == "xiyou" then
				self.Text_fresh:hide()
			end
	    else
	    	self.Text_beFresh:hide()
	    	self.Text_next:show()
	    	self.Text_cost:show()
	    	self.Image_cost:show()
	    	self.Text_next_time:show()
			self.Text_cost.num = data[1].refreshcost
			self.Button_refresh.num = data[1].refreshcost
	    end
	    self.Text_cost:setString(self.Text_cost.num)
	    
	elseif self.chooseType == 2 then
		local goodsId = g_tab("TAB_Turnbox", 2, "u_ItemNum")[1][2]
		local icon = g_tab("TAB_Item",goodsId,"Icon")
		g_loadTextureByCode(self.Image_item_icon2,"res/icon/Item/item_"..goodsId..".png",self)
		g_loadTextureByCode(self.Image_item_icon,"res/icon/Item/item_"..goodsId..".png",self)
		g_createClickIcon(self.Image_have_icon,goodsId,self)
		haveNum = ItemCache.getItemCount(goodsId)
	    self.Text_have_num:setString(ItemCache.getItemCount(goodsId))
	    self.Button_ten.haveNum = haveNum
		self.Button_one.haveNum = haveNum
		self.Button_one.goodsId = goodsId
		self.Button_ten.goodsId = goodsId
	    if data[1].refreshtime == 0 then--免费刷新
	    	self.Text_beFresh:show()
	    	self.Text_next:hide()
	    	self.Image_cost:hide()
	    	self.Text_next_time:hide()
	    	self.Text_cost:hide()
			self.Text_cost.num = 0
			self.Button_refresh.num = 0
			if GAME_NAME == "xiyou" then
				self.Text_fresh:hide()
			end
	    else
	    	self.Text_beFresh:hide()
	    	self.Text_next:show()
	    	self.Text_cost:show()
	    	self.Image_cost:show()
	    	self.Text_next_time:show()
			self.Text_cost.num = data[1].refreshcost
			self.Button_refresh.num = data[1].refreshcost
	    end
	    self.Text_cost:setString(self.Text_cost.num )
	end

	if self.chooseType == 1 then
		local needSum2 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1]
		local needSum3 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[2]
		-- if haveNum>=needSum3[3] then
		-- 	self.Text_ten_num:setString(needSum3[3])
		-- 	self.Text_ten:setString(string.format(g_getStrById(554), needSum3.Num))
		-- else
			self.Text_ten_num:setString(needSum3[3])
			self.Text_ten:setString(string.format(g_getStrById(554), needSum3[1]))
		-- end
		self.Button_ten.haveNum = haveNum
		self.Button_one.haveNum = haveNum
		self.Button_one.goodsId = needSum2[2]
	    self.Button_ten.goodsId = needSum3[2]
	else
		local needSum2 = g_tab("TAB_Turnbox", 2, "u_ItemNum")[1]
		local needSum3 = g_tab("TAB_Turnbox", 2, "u_ItemNum")[2]
		-- if haveNum>=needSum3.Itemnum then
		-- 	self.Text_ten_num:setString(needSum3.Itemnum)
		-- 	self.Text_ten:setString(string.format(g_getStrById(554), needSum3.Num))
		-- else
			self.Text_ten_num:setString(needSum3[3])
			self.Text_ten:setString(string.format(g_getStrById(554), needSum3[1]))
		-- end
		self.Button_ten.haveNum = haveNum
		self.Button_one.haveNum = haveNum
		self.Button_one.goodsId = needSum2[2]
	    self.Button_ten.goodsId = needSum3[2]
	end
	
end


function UILucky:updateLog()
	local data = {}
	if self.chooseType == 1 then
		data = ActivityCache.luckTurnTable.lowboxreward[1].log
	elseif self.chooseType == 2 then
		data = ActivityCache.luckTurnTable.higboxreward[1].log
	end
	
	if data then
		self.ListView_get_tips:removeAllItems()
		for i,v in ipairs(data) do
			local item = self.Panel_playLog:clone()
			local Text_playLog = g_replaceRichText(g_seekWidgetByName(item, "Text_playLog"))
			local itemInfo = g_tab("TAB_Item", v.configid)
			local text = string.format("#C(#39EB22)%s #C(#FFFFFF)%s#C(#%s)%s*%s", g_name_decode(v.name), g_getStrById(789), g_tab("TAB_Color", itemInfo.Quality+1, "s_Color"),  itemInfo.s_Name, v.num)
			Text_playLog:setString(text)
			if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
				local width = Text_playLog:getContentSize().width + 20
				width = self.ListView_get_tips:getContentSize().width
				Text_playLog:setContentSize(width,0)
				Text_playLog:ignoreContentAdaptWithSize(false)
				Text_playLog:formatText()
				item:setContentSize(width, Text_playLog:getContentSize().height + 10)
			end
			self.ListView_get_tips:pushBackCustomItem(item)
		end
		self.ListView_get_tips:jumpToPercentVertical(100)
	end
	
end

function UILucky:showRewardsFunc(configid)
	if self.isPlaying or self.isRefresh then
		return 
	end
	-- local index = sender.index
	-- print("dropId::::::", index)
	-- g_openDlgWithName("UIAdvAchieve", nil, {index,nil,self.chooseType})
	g_openDlgWithName("UITipsItem",DlgManager._tips,{configid = configid})
end

function UILucky:getRewardFunc( index )
	if self.isPlaying or self.isRefresh then
		return 
	end
	local reader = turntable_pb.MSG_TURNTABLE_GETBOXREWARD_REQ()
	reader.ttype = self.chooseType
	reader.boxpos = index
	NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_GETBOXREWARD_REQ, reader)
end

function UILucky:update()
	local data = {} 
	-- dump(self.isPlaying)
	if not self.isPlaying and not self.isRefresh and self.index and g_now_time()-self.delTime >0.5 then
		
		-- self:delayFunc(function ( ... )
			-- dump(self.index)
			self.index = self.index + 1
			if self.index >8  then
				self.index = 1
			end
			self.delTime = g_now_time()
			self:lightItemByIndex(self.index)
		-- end,1)
		
	end
	if not ActivityCache.luckTurnTable.lowboxreward or not ActivityCache.luckTurnTable.higboxreward then
		return 
	end
	if self.chooseType == 1 then
		data = ActivityCache.luckTurnTable.lowboxreward[1]
	elseif self.chooseType == 2 then
		data = ActivityCache.luckTurnTable.higboxreward[1]
	end

	if data and self.Text_next_time and data.refreshtime ~= 1  then
		-- local strTime = g_getTimeLoadString()
		self.Text_next_time:setString(g_getLeaveTimeH(data.refreshtime - g_server_time + g_init_zone_time))
		if data.refreshtime - g_now_time() + g_init_zone_time <= 0 then
			self.Text_beFresh:show()
	    	self.Text_next:hide()
	    	self.Image_cost:hide()
	    	self.Text_next_time:hide()
	    	self.Text_cost:hide()
			self.Text_cost.num = 0
			self.Button_refresh.num = 0
		end
	end

	-- if self.Text_next_time and self.chooseType == 1 and ActivityCache.luckTurnTable.lowbefree == 0 then
	-- 	local strTime = g_getTimeLoadString( ActivityCache.luckTurnTable.lowfreshtime)
	-- 	self.Text_next_time:setString(strTime)
	-- elseif self.Text_next_time and self.chooseType == 2 and ActivityCache.luckTurnTable.highbefree == 0 then
	-- 	local strTime = g_getTimeLoadString( ActivityCache.luckTurnTable.highfreshtime)
	-- 	self.Text_next_time:setString(strTime)
	-- end

	if self.chooseType == 1 then
		if data and data.free == 0 and data.refreshtime + g_init_zone_time - g_server_time <= 0 then
			data.free = 1
			self:updateTitleBoard()
		end
	else
		if data and data.free == 0 and data.refreshtime + g_init_zone_time - g_server_time <= 0 then
			data.free = 1
			self:updateTitleBoard()
		end
	end

	-- if not self.isPlaying and self.index then
	-- 	self.index = self.index + 1
	-- 	if self.index >8  then
	-- 		self.index = 1
	-- 	end
	-- 	-- self:lightItemByIndex(self.index)
	-- end

end

function UILucky:btnOneFunc( sender )
	dump(self.isPlaying)
	if self.isPlaying or self.isRefresh then
		return
	end
	self.typeIndex = 1
	if ItemCache.getItemCount(sender.goodsId) == 0 then
		-- g_showTipsById(272)
		g_showItemNotEnough(sender.goodsId)
		return 
	end

	local reader = turntable_pb.MSG_TURNTABLE_RURN_REQ()
	reader.ttype = self.chooseType
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RURN_REQ, reader)
end


function UILucky:btnTenFunc( sender )
	if self.isPlaying or self.isRefresh then
		-- self:endPlayFunc()
		return
	end
	self.typeIndex = 2
	if g_player.vipLv < g_tab("TAB_GlobleValue",10131,"Value") then
		-- g_showTipsById()
		g_openTips(string.format(g_getStrById(1787),g_tab("TAB_GlobleValue",10131,"Value") ))
		return 
	end
	dump(sender.goodsId)
	
	local haveNum = ItemCache.getItemCount(sender.goodsId)

	if self.chooseType == 1 then
		local need1 = g_tab("TAB_Turnbox", 1, "u_ItemNum")[1]
		local need2= g_tab("TAB_Turnbox", 1, "u_ItemNum")[2]
		if haveNum <need2[3]  then
			-- g_showTipsById(272)
			g_showItemNotEnough(sender.goodsId,nil,need2[3])
		-- elseif haveNum>=need1[3] and haveNum<need2[3] then
		-- 	local reader = turntable_pb.MSG_TURNTABLE_RURN_REQ()
		-- 	reader.ttype = self.chooseType
		-- 	reader.count = need1.Num
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RURN_REQ, reader)
		else
			local reader = turntable_pb.MSG_TURNTABLE_RURN_REQ()
			reader.ttype = self.chooseType
			reader.count = need2[1]
			NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RURN_REQ, reader)
		end
	elseif self.chooseType == 2 then
		local need1 = g_tab("TAB_Turnbox", 2, "u_ItemNum")[1]
		local need2= g_tab("TAB_Turnbox", 2, "u_ItemNum")[2]
		if haveNum <need2[3]  then
			-- g_showTipsById(272)
			g_showItemNotEnough(sender.goodsId,nil,need2[3])
		
		else
			dump(need2[1])
			local reader = turntable_pb.MSG_TURNTABLE_RURN_REQ()
			reader.ttype = self.chooseType
			reader.count = need2[1]
			NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RURN_REQ, reader)
		end
	end


	

end

--刷新
function UILucky:refreshFunc(sender)
	if self.isPlaying or self.isRefresh then
		return 
	end

	print(self.Text_cost.num, ItemCache.getItemCount(8002),self.chooseType)
	if ItemCache.getItemCount(8002) < self.Text_cost.num then
		g_showItemNotEnough(8002)
		return 
	end
	for i,v in pairs(self.Panel_rotary) do
		v:hide()
	end	
	self.isRefresh = true
	if self.Text_cost.num == 0 then--免费刷新
		local effect  = GameEffect.createEffect(self,4,129,nil,function()
			
			self.isRefresh = false
		end,true)    
		effect:addTo(self.Panel_refresh_effect)
		effect:setPosition(self.Panel_refresh_effect:getContentSize().width/2,self.Panel_refresh_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",false)
		self:delayFunc(function (  )
			self.isRefresh = false
			local reader = turntable_pb.MSG_TURNTABLE_RESET_REQ()
			reader.ttype = self.chooseType
			NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RESET_REQ, reader)
		end,0.76)
	elseif self.Text_cost.num <= ItemCache.getItemCount(8002) then--消耗
		local effect  = GameEffect.createEffect(self,4,129,nil,function()
			self.isRefresh = false
		end,true)    
		effect:addTo(self.Panel_refresh_effect)
		effect:setPosition(self.Panel_refresh_effect:getContentSize().width/2,self.Panel_refresh_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",false)
		self:delayFunc(function (  )
			self.isRefresh = false
			local reader = turntable_pb.MSG_TURNTABLE_RESET_REQ()
			reader.ttype = self.chooseType
			NetWorkManager.sendMsg(msg_pb.MSGID_TURNTABLE_RESET_REQ, reader)
		end,0.76)
	else
		g_showTipsById(128)
	end
end


function UILucky:playActionOneTime(jumpTime)
	-- if self.index == 8 then
	-- 	self.index
	-- end
	self.itemSum = 8  --跳转数量
	self.runTime = jumpTime[1]+1 + 8*5 -- 跳动次数
	self.curRunTime = self.index --目前跳转的次数
	local maxSpaceTime = 0.05  --最大间隔
	local minSpaceTime = 0.01  --最小间隔
	local lastSpaceNum = 5 --最后减慢的格子数
	local lastSpaceTime = 0.3 --最后减慢的时间
	
	local timeList = {}
	for i=1,self.runTime do
		if i<=2 then
			table.insert(timeList, lastSpaceTime)
		elseif i+lastSpaceNum >= self.runTime and i ~= self.runTime  then
			table.insert(timeList, lastSpaceTime)
		elseif i == self.runTime then
			table.insert(timeList, 0.5)
		else
			table.insert(timeList, (maxSpaceTime-minSpaceTime )/self.runTime*(self.runTime-i))
		end
		
	end
	dump(self.index)
	self:lightItemByIndex(self.index)
	
	self.isPlaying = true
	g_scheduleNodeAction(self, function()
		if self.runCurAction then
			return
		end

		self.curRunTime = self.curRunTime + 1 
		self:runOneTime(self.curRunTime, timeList[self.curRunTime])	
		if self.curRunTime == self.runTime then
			self:stopActionByTag(1002)
			self:endPlayFunc()
			return
		end
	end, 0.01, true, 1002)
	
end

function UILucky:endPlayFunc( )
	if self.isPlaying then
		self:stopAllActions()
		--展示奖励
		-- HistoryCache.checkAward(self.reward)
		g_scheduleNodeAction(self, function()
			-- dump(self.reward)
			self:lightItemByIndex(self.jumpTime[1] + 1)

			g_openDlgWithName("UILuckyReward", DlgManager._border, {reward = self.reward, chooseType = self.chooseType,indexType = self.typeIndex})
			self:updateLog()
			self.reward = {}
			
			self:updateGray()--刷新置灰
			self:updateLog()--刷新log
			self.isPlaying = false
			self.runCurAction = nil
			self.delTime = 0
		end, 0.5)
		-- g_openDlgWithName("UILuckyReward", nil, {reward = self.reward, chooseType = self.chooseType})
		
	end
end


function UILucky:runOneTime(curLightIndex, _t, isJump)
	self.runCurAction = g_scheduleNodeAction(self, function()
		self:lightItemByIndex(curLightIndex%self.itemSum + 1)
		if self.curRunTime == self.runTime or isJump then
			g_scheduleNodeAction(self, function()
				--展示奖励
				-- HistoryCache.checkAward(self.reward)
				-- g_openDlgWithName("UIActivityGet", nil, {reward = self.reward, chooseType = self.chooseType})
				print("===============")
				self:updateLog()
				self:updateGray()--刷新置灰
				self.isPlaying = false
				self.runCurAction = nil
				self.reward = {}
			end, 0.3)
		else
			self.runCurAction = nil
		end
	end, _t)
end


function UILucky:lightItemByIndex(index)
	for i,v in ipairs(self.Panel_rotary) do
		v.Image_select:setVisible(index == i)
	end
end


function UILucky:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TURNTABLE_RESET_RESP then--刷新
		if reader.returncode == 0 then
			-- ActivityCache.reLukyTurnTableList(reader)
			if self.chooseType == 1 then
				self:chooseOrdinary({isRefush = true})
			elseif self.chooseType == 2 then
				self:choosehigh({isRefush = true})
			end
		end
	elseif msgid == msg_pb.MSGID_TURNTABLE_GETBOXREWARD_RESP then--领取宝箱
		if reader.returncode == 0 then
			-- self:updateTitleBoard()
			printLog(reader)
			if self.chooseType == 1 then
				ActivityCache.luckTurnTable.lowboxreward[1].boxscore = reader.score
			
			elseif self.chooseType == 2 then
				ActivityCache.luckTurnTable.higboxreward[1].boxscore = reader.score
			
			end
			self:setBox()
			local data = {}
			for i,v in ipairs(reader.award) do
				local d = {}
				d.configid = v.configid
				d.count = v.count
				table.insert( data,d )
			end
			g_openDlgWithName("UIReward",nil,data)
			
		end
	elseif msgid == msg_pb.MSGID_TURNTABLE_RURN_RESP then --转盘结果
		if reader.returncode == 0 then
			-- self.index = reader.pos
			if  g_manager:find("UILuckyReward") then
				g_closeDlgWithName("UILuckyReward")
				g_scheduleNodeAction(self, function()
					g_openDlgWithName("UILuckyReward", DlgManager._border, {reward = reader.award, chooseType = self.chooseType,indexType = self.typeIndex})
				end, 0.1)
				-- for i,v in ipairs(reader.award) do
				-- 	if g_tab("TAB_Hero",v.configid) then
				-- 		--HistoryCache.checkAward(v)
				-- 		g_openDlgWithName("UISpriteNew",DlgManager._border,{v.configid, v.id, nil})
				-- 	end
				-- end
				self:updateTitleBoard()--刷新卷和按钮.log
				self:updateLog()
				self:updateGray()
				
			else
				local jumpTime = {}
				local index = 0
				for i,v in ipairs(reader.pos) do
					table.insert(jumpTime, v-1)
					index = v
				end
				self.jumpTime = jumpTime
				-- dump(jumpTime)

				self:playActionOneTime(jumpTime)
				self.index = index
				self.reward = reader.award
				self:updateTitleBoard()--刷新卷和按钮.log
				
				-- for i,v in ipairs(self.reward) do
				-- 	if g_tab("TAB_Hero",v.configid) then
				-- 		g_openDlgWithName("UISpriteNew",DlgManager._border,{v.configid, v.id, nil})
				-- 	end
				-- end

			end
			self:setBox()
			-- self:showReddot()
			
		end
	elseif msgid == msg_pb.MSGID_ITEM_CREATE_RESP then -- 增加物品
		if self.chooseType == 1 then
			self.Text_have_num:setString(ItemCache.getItemCount(1004))
		end
		if self.chooseType == 2 then
			self.Text_have_num:setString(ItemCache.getItemCount(1005))
		end
	elseif msgid == msg_pb.MSGID_ITEM_UPDATE_RESP then -- 更新物品
		if self.chooseType == 1 then
			self.Text_have_num:setString(ItemCache.getItemCount(1004))
		end
		if self.chooseType == 2 then
			self.Text_have_num:setString(ItemCache.getItemCount(1005))
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_REFRESHTURNTABLE_RESP then
		-- if reader.returncode == 0 then
		-- 	if self.chooseType == 1 then
		-- 		self:chooseOrdinary()
		-- 	elseif self.chooseType == 2 then
		-- 		self:choosehigh()
		-- 	end
		-- end
	end

end


function UILucky:closeFunc( ... )
	if self.isPlaying then
		self:endPlayFunc()
	end

	if g_manager:find("UILuckyReward") then
		local ui = g_manager:find("UILuckyReward")
		ui.Button_go:setEnabled(false)
		g_gray(ui.Button_go)
	end

	self:close()
end

function UILucky:onExit()
	if self.isPlaying then
		g_openDlgWithName("UILuckyReward", DlgManager._border, {reward = self.reward, chooseType = self.chooseType,indexType = self.typeIndex}) 
	end

	if GAME_NAME == "xiyou" then
		g_manager:find("UIMainHome"):show()
	end

	-- PushManager.checkPushs()
end


return UILucky