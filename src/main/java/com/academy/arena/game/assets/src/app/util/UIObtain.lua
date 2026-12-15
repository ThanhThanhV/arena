
local UIObtain = class("UIObtain",UIBase)

function UIObtain:onInit()
	self.csbPath = "res/ccs/UIObtain.csb"
	self.rewardData = self._args[1]
	dump(self.rewardData)
	self.otherData = self._args[2]
	-- dump(self.otherData)
	self.isSpecil = self._args[3]
	self:createNode()
	g_manager:find("MapRoad"):lockUI()
	self.Image_Obtain_Bg = g_seekWidgetByName(self._root,"Image_Obtain_Bg")
	self.Panel_obtain = g_seekWidgetByName(self._root,"Panel_obtain"):hide()
	self.Panel_effect_open = g_seekWidgetByName(self._root,"Panel_effect_open",handler(self,self.openReward))
	self.Panel_card_show = g_seekWidgetByName(self._root,"Panel_card_show")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Panel_item_reward = g_seekWidgetByName(self._root,"Panel_item_reward"):hide()
	self.Panel_warcraft_reward = g_seekWidgetByName(self._root,"Panel_warcraft_reward"):hide()
	self.Panel_hero_reward = g_seekWidgetByName(self._root,"Panel_hero_reward"):hide()
	self.Panel_effect_title = g_seekWidgetByName(self._root,"Panel_effect_title")
	g_seekWidgetByName(self._root,"Button_Share")
	g_seekWidgetByName(self._root,"Text_Share_des")
	g_seekWidgetByName(self._root,"Text_title_des")

	self.Text_Bonus_des = g_seekWidgetByName(self._root,"Text_Bonus_des")
	self.Text_Get_des = g_seekWidgetByName(self._root,"Text_Get_des")
	self.Button_Bonus = g_seekWidgetByName(self._root,"Button_Bonus",handler(self,self.getOtherReward))
	self.Button_Get = g_seekWidgetByName(self._root,"Button_Get",handler(self,self.getReward))
	self.Button_Share = g_seekWidgetByName(self._root,"Button_Share",handler(self,self.share))
	if UserDataCache.playinfo.canGetShopOtherRewardCount == 0 then
		g_gray(self.Button_Bonus)
	else
		g_disGray(self.Button_Bonus)
	end
	self.reawrdIndex = 1
	self:updateDraw()
	local str = string.format(g_getStrById(30),UserDataCache.playinfo.canGetShopOtherRewardCount,g_tab("TAB_GlobleValue",17,"f_Value"))
	self.Text_Bonus_des:setString(str)
	self:drawRewardAfter()


	if g_manager:find("UIShop") then
		self.Image_Obtain_Bg:loadTexture(g_getdecode("res/images/shop_buy_bg.png"))
	end
end

function UIObtain:massage( )
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_OPEN_BOX_REQ)
end

function UIObtain:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
	if eventName == "action_over" then
		print("窗口开启动画完毕")
		self:openReward()
    end  
end

function UIObtain:openReward(sender,time)
	time = time or 0
	
	-- self.Panel_card_show:stopAllActions()
	-- local delay = cc.DelayTime:create(time)
	-- local seq = cc.Sequence:create(delay,cc.CallFunc:create(function ( ... )
		self.Panel_card_show:removeAllChildren()
		-- dump(self.rewardData)
		local reard = self.rewardData[self.reawrdIndex]
		if not self.rewardData[self.reawrdIndex] then
			print("----------11111111111")
			self.Panel_obtain:show()
			self.Panel_effect_open:hide()
			self.Panel_card_show:hide()
			return
		end
		self._actions:play("animation",false)
		if self.isSpecil then
			self.rewardEffect.effect:setAnimation(0,"spr_3",false)
		else
			self.rewardEffect.effect:setAnimation(0,"nor_3",false)
		end

		local item = self:drawItem(reard)
		item:setPosition(0,0)
		self.Panel_card_show:addChild(item)
		self.reawrdIndex = self.reawrdIndex + 1
	-- end))
	-- self.Panel_card_show:runAction(seq)
end

function UIObtain:drawRewardAfter( ... )
	
	self.rewardEffect = nil
	if g_manager:find("UIShop")  then
		self.rewardEffect = GameEffect.createEffect(self,4,44,nil,handler(self,self.endActions))
	else
		self.rewardEffect = GameEffect.createEffect(self,4,28)
	end
	self.rewardEffect:setPosition(self.Panel_effect_open:getContentSize().width/2,self.Panel_effect_open:getContentSize().height/2)
	self.rewardEffect:addTo(self.Panel_effect_open,10)
	if self.isSpecil then
		self.rewardEffect.effect:setAnimation(0,"spr_2",true)
	else
		if g_manager:find("UIShop")  then
			self.rewardEffect.effect:setAnimation(0,"nor_1",false)
		else
			self.rewardEffect.effect:setAnimation(0,"nor_2",false)
		end
	end
end

function UIObtain:endActions( ... )
	self.rewardEffect.effect:setAnimation(0,"nor_2",true)
end

function UIObtain:share( ... )
	g_showTipsById(108)
end

function UIObtain:getOtherReward()
	if device.platform == "windows" then
		for i,v in ipairs(self.otherData) do
			table.insert(self.rewardData,v)
		end
		self:updateDraw()
	else
		for i,v in ipairs(self.otherData) do
			table.insert(self.rewardData,v)
		end
		self:updateDraw()
	end
	self.Button_Bonus:hide()
	UserDataCache.playinfo.canGetShopOtherRewardCount = UserDataCache.playinfo.canGetShopOtherRewardCount - 1
end

function UIObtain:getReward()
	if #self.rewardData == 0 then
		self:closeUI()
		return
	end
	self:closeUI()
end


function UIObtain:drawHeroReward(data)
	local Panel_hero_reward = self.Panel_hero_reward:clone():show()
	
	local Text_hero_name = g_seekWidgetByName(Panel_hero_reward,"Text_hero_name")
	local Text_item_num = g_seekWidgetByName(Panel_hero_reward,"Text_item_num")
	local Image_hero_icon = g_seekWidgetByName(Panel_hero_reward,"Image_hero_icon")
	local LoadingBar_Shards = g_seekWidgetByName(Panel_hero_reward,"LoadingBar_Shards")
	local Text_shards_num = g_seekWidgetByName(Panel_hero_reward,"Text_shards_num")
	local Text_lv_num = g_seekWidgetByName(Panel_hero_reward,"Text_lv_num")
	local Panel_effect_up = g_seekWidgetByName(Panel_hero_reward,"Panel_effect_up")
	local upEffect = GameEffect.createEffect(self,4,20) 
	upEffect:setPosition(Panel_effect_up:getContentSize().width/2,Panel_effect_up:getContentSize().height/2)
	upEffect:addTo(Panel_effect_up)
	upEffect.effect:setAnimation(0,"animation",true)

	local itemData = g_tab("TAB_Item",data.configid)
	Text_hero_name:setString(itemData.s_Name)
	Text_item_num:setString("x"..data.itemNum)
	local Image_show_Bg = g_seekWidgetByName(Panel_hero_reward,"Image_show_Bg")
	Image_show_Bg:loadTexture("quality_"..itemData.Quality..".png",1)
	if itemData.TowerClass > 0 then
		local have = UserDataCache.getItemCount(data.configid) + data.itemNum
		local star = UserDataCache.getHeroStar(itemData.TowerType,itemData.TowerClass)
		local heroData = UserDataCache.getHeroData(star,itemData.TowerType,itemData.TowerClass)
		Text_shards_num:setString(have.."/"..heroData.u_Need[2])
		Text_lv_num:setString(star)
		Image_hero_icon:loadTexture(g_getdecode("res/icon/HerowarHead/herowarhead_"..itemData.TowerType.."_"..itemData.TowerClass..".png"))
		if have >= heroData.u_Need[2] then
			Panel_effect_up:show()
		else
			Panel_effect_up:hide()
		end
	else
		local have = UserDataCache.getItemCount(data.configid) + data.itemNum
		Text_shards_num:setString(have.."/"..UserDataCache.getNowBaseTowerData().u_Need[2])
		Image_hero_icon:loadTexture(g_getdecode("res/icon/itemBig/item_big_"..itemData.Icon..".png"))
		Text_lv_num:setString(UserDataCache.playinfo.towerBaseLv)

		if have >= UserDataCache.getNowBaseTowerData().u_Need[2] then
			Panel_effect_up:show()
		else
			Panel_effect_up:hide()
		end

	end
	return Panel_hero_reward
end

function UIObtain:drawItemReward(data)
	local Panel_item_reward = self.Panel_item_reward:clone():show()
	g_creatItem(nil,Panel_item_reward,data.configid)
	local Text_lv = g_seekWidgetByName(Panel_item_reward,"Text_lv")
	local Text_num = g_seekWidgetByName(Panel_item_reward,"Text_num")
	local Image_icon_type = g_seekWidgetByName(Panel_item_reward,"Image_icon_type")
	Text_num:setString(data.itemNum)
	Text_lv:setString("")
	local Text_item_name = g_seekWidgetByName(Panel_item_reward,"Text_item_name")
	local Text_item_des = g_seekWidgetByName(Panel_item_reward,"Text_item_des")
	Text_item_name:setString(g_tab("TAB_Item",data.configid,"s_Name"))
	Text_item_des:setString(g_tab("TAB_Item",data.configid,"s_Des"))

	local Image_icon_type = g_seekWidgetByName(Panel_item_reward,"Image_icon_type")
	local Category = g_tab("TAB_Item",data.configid,"Category")
	local Quality = g_tab("TAB_Item",data.configid,"Quality")
	local Image_show_Bg = g_seekWidgetByName(Panel_item_reward,"Image_show_Bg")
	Image_show_Bg:loadTexture("quality_"..Quality..".png",1)
	if Category == 0 then
		Image_icon_type:hide()
	else
		Image_icon_type:show()
		Image_icon_type:loadTexture("common_".. Category..".png",1)
	end

	return Panel_item_reward
end

function UIObtain:drawWarcraftReward(data)
	local Panel_warcraft_reward = self.Panel_warcraft_reward:clone():show()
	local Text_item_name = g_seekWidgetByName(Panel_warcraft_reward,"Text_item_name")
	Text_item_name:setString(g_tab("TAB_Item",data.configid,"s_Name"))
	local Image_warskill_icon = g_seekWidgetByName(Panel_warcraft_reward,"Image_warskill_icon")
	local Icon = g_tab("TAB_Item",data.configid,"Icon")
	Image_warskill_icon:loadTexture(g_getdecode("res/icon/Item/item_"..Icon..".png"))
	
	local Image_skill_lv = g_seekWidgetByName(Panel_warcraft_reward,"Image_skill_lv")
	local Text_item_num = g_seekWidgetByName(Panel_warcraft_reward,"Text_item_num")
	Text_item_num:setString("x"..data.itemNum)
	local Text_warcraft_des = g_seekWidgetByName(Panel_warcraft_reward,"Text_warcraft_des")
	Text_warcraft_des:setString(g_tab("TAB_Item",data.configid,"s_Des"))
	local Quality = g_tab("TAB_Item",data.configid,"Quality")
	local Image_show_Bg = g_seekWidgetByName(Panel_warcraft_reward,"Image_show_Bg")
	Image_show_Bg:loadTexture("quality_"..Quality..".png",1)
	local Type = g_tab("TAB_Item",data.configid,"Type")
	local Level = g_tab("TAB_Technology",data.configid,"Level")
	Image_skill_lv:loadTexture("type_"..Type.."_"..Level..".png",1)
	local Image_warcraft = g_seekWidgetByName(Panel_warcraft_reward,"Image_warcraft")
	Image_warcraft:loadTexture("common_"..(60 + tonumber(Type))..".png",1)
	return Panel_warcraft_reward
end

function UIObtain:drawItem(data)
	local Type = g_tab("TAB_Item",data.configid,"Type")
	if Type == 1 then
		return self:drawHeroReward(data)
	elseif Type == 2 or Type == 3 or Type == 4 or Type == 5 then
		return self:drawWarcraftReward(data)
	else
		return self:drawItemReward(data)
	end
end

function UIObtain:updateDraw()
	local rewardData = self.rewardData
	local layout = nil
	local num = 3
	local boder = 0 
	self.cells = {}
	local scale = 1
	local rewardDataNum = #rewardData
	if rewardDataNum >= 9 then
		num = 4
		scale = 0.8
	end
	self.ListView_reward:removeAllItems()
	local margin = self.ListView_reward:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_item_reward:getContentSize().width*num*scale)/2
	-- dump(rewardData)
	
	for i,v in ipairs(rewardData) do
		local item = self:drawItem(v):setScale(scale)
		if i%num == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_reward:getContentSize().width,item:getContentSize().height*scale)
			self.ListView_reward:pushBackCustomItem(layout)
		end
		local index = i%num
		if i%num == 0 then
			index = num
		end
		local x = (index-1)*(item:getContentSize().width*scale + margin) + boder
		item:setPosition(cc.p(x,0))
		layout:addChild(item)
  		
    	table.insert(self.cells,item)

	end
	-- dump(self.ListView_reward:getItems())
end

function UIObtain:onExit( ... )
	if g_manager:find("UIShop") then
		return
	end
	if g_manager:find("UIMap") then
		return 
	end
	g_manager:find("MapRoad"):unlockUI()
end

function UIObtain:closeUI()
	local rewardData = self.rewardData
	self:close()
	g_closeDlgWithName("UIRewardPanel")
	if g_manager:find("UIMap") then
		g_manager:find("UIMap"):show()
	end
	for i,v in ipairs(rewardData) do
		local _type = g_tab("TAB_Item",v.configid,"Type")
		if _type == 1 and v.configid ~= 5001 and not UserDataCache.playinfo.itemInfo[v.configid] and v.configid ~= 1001 then
			if g_manager:find("UIShop") then
				g_shopShowNewHero = v.configid
			else
				g_openDlgWithName("UIGetNewHero",nil,{v.configid})
			end
		end
	end
	-- UserDataCache.updateItemInfos(rewardData)
	g_checkNeedGuildTask()
end

return UIObtain