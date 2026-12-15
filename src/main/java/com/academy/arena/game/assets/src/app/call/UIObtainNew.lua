local UIObtainNew = class("UIObtainNew",UIBase)
function UIObtainNew:onInit()
	self.csbPath = "res/ccs/UIObtainNew.csb"
	self:createNode()
	self.heroconfigIds = self._args.heroconfigIds
    self.callType = self._args.callType or 3 --1 单抽 2 十连 3 直接调用
    self.callIndex = self._args.callIndex -- 1普通抽 2高级抽 3 有情抽 4没有抽

	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))
	self.Button_again = g_seekWidgetByName(self._root,"Button_again",handler(self,self.again))
	self.Panel_ten = g_seekWidgetByName(self._root,"Panel_ten")
	self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
	self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")
	self.Image_cost_bg = g_seekWidgetByName(self._root,"Image_cost_bg")
	self.Text_free = g_seekWidgetByName(self._root,"Text_free"):hide()
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Image_cost_icon = g_seekWidgetByName(self._root,"Image_cost_icon")


	self.data = table.clone(g_tabSrc("TAB_WildCatch"))
	table.sort( self.data,function(a,b)
        return a.Sort<b.Sort
	end )
	local callNum = 1
	self.Panel_call = nil
	if self.callType == 1 then
		self.Panel_ten:hide()
		self.Panel_one:show()
		self.Panel_call = self.Panel_one
		self.Image_cost_bg:loadTexture("ui_obtainnew_1.png",1)
		self.Button_again:loadTextures("ui_obtainnew_3.png","ui_obtainnew_3.png","ui_obtainnew_3.png",1)
		callNum = 1
	elseif self.callType == 2 then
		callNum = 10
		self.Panel_ten:show()
		self.Panel_one:hide()
		self.Panel_call = self.Panel_ten
		self.Image_cost_bg:loadTexture("ui_obtainnew_2.png",1)
		self.Button_again:loadTextures("ui_obtainnew_4.png","ui_obtainnew_4.png","ui_obtainnew_4.png",1)
	else
		self.Button_again:hide()
		self.Panel_cost:hide()
	end

	if self.callIndex == 1 or self.callIndex == 2 or self.callIndex == 3 then
		local Text_chat_info_content , calWidth
		self.Text_num:setColor(cc.c3b(255,255,255))
		if self.callIndex==2 then
			if self.callType == 2 then
				if ItemCache.getItemCount(1003) >=1 then
					g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_1003.png",self)
					if ItemCache.getItemCount(1003) < self.data[self.callIndex*2].u_ItemId[2] then
						Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1003),self.data[self.callIndex*2].u_ItemId[2]))
					else
						self.Text_num:setString( ItemCache.getItemCount(1003).."/".. self.data[self.callIndex*2].u_ItemId[2])
					end
				else
					g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_8002.png",self)
					if ItemCache.getItemCount(8002) < self.data[self.callIndex*2].u_Instead[2]*10 then
						Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8002),self.data[self.callIndex*2].u_Instead[2]*10))
					else
						self.Text_num:setString(ItemCache.getItemCount(8002).."/"..self.data[self.callIndex*2].u_Instead[2]*10)  
					end

				end
			else
				if ItemCache.getItemCount(1003) >=1 then
					g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_1003.png",self)
					if ItemCache.getItemCount(1003) < self.data[self.callIndex*2 - 1].u_ItemId[2] then
						Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1003),self.data[self.callIndex*2 -1].u_ItemId[2]))
					else
						self.Text_num:setString(ItemCache.getItemCount(1003).."/".. self.data[self.callIndex*2 -1].u_ItemId[2])
					end

				else
					g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_8002.png",self)
					if ItemCache.getItemCount(8002) < self.data[self.callIndex*2 ].u_Instead[2] then
						Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8002),self.data[self.callIndex*2-1].u_Instead[2]))
					else
						self.Text_num:setString(ItemCache.getItemCount(8002).."/"..self.data[self.callIndex*2 -1].u_Instead[2])  	
					end

				end
			end
		elseif self.callIndex == 1 then
			if self.callType == 2 then				
				if ItemCache.getItemCount(1002) < self.data[self.callIndex*2].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1002),self.data[self.callIndex*2].u_ItemId[2]))
				else
					self.Text_num:setString(ItemCache.getItemCount(1002).."/"..self.data[self.callIndex*2].u_ItemId[2])  	
				end

			else
				if ItemCache.getItemCount(self.data[self.callIndex*2 -1].u_ItemId[1]) < self.data[self.callIndex*2-1].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1002),self.data[self.callIndex*2-1].u_ItemId[2]))
				else
					self.Text_num:setString(ItemCache.getItemCount(self.data[self.callIndex*2-1].u_ItemId[1]).."/".. self.data[self.callIndex*2 -1].u_ItemId[2])	
				end

			end
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_1002.png",self)

		elseif self.callIndex == 3 then
			if self.callType == 2 then
				if ItemCache.getItemCount(8027) < self.data[self.callIndex*2].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8027),self.data[self.callIndex*2].u_ItemId[2]))
				else
					self.Text_num:setString(self.data[self.callIndex*2].u_ItemId[2].."/".. self.data[self.callIndex*2].u_ItemId[2])	
				end
			else
				if ItemCache.getItemCount(8027) < self.data[self.callIndex*2-1].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8027),self.data[self.callIndex*2-1].u_ItemId[2]))
				else
					self.Text_num:setString(ItemCache.getItemCount(8027).."/".. self.data[self.callIndex*2 -1].u_ItemId[2])
				end
			end
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_8027.png",self)
	    end
	end
	self:drawHero()
end

function UIObtainNew:drawHero( ... )
	self.Panel_cards = {}
	dump(self.heroconfigIds)
	for i,configid in ipairs(self.heroconfigIds) do
		local Panel_card = g_seekWidgetByName(self.Panel_call,"Panel_card_"..i)
		if not Panel_card then
			break
		end
		local Panel_card_effect = g_seekWidgetByName(Panel_card,"Panel_card_effect")

		local heroData = g_tab("TAB_Hero",configid)
		heroData.configid = configid
		local Image_quality_bg = g_seekWidgetByName(Panel_card,"Image_quality_bg")
		print("====",i,Image_quality_bg)
		local quality = g_tab("TAB_Item",configid,"Quality")
		g_loadTextureByCode(Image_quality_bg,"res/icon/CallCard/quality_"..quality..".png",self)
		if quality == 4 then
			local effect = GameEffect.createEffect(self,4,3,nil,nil,false)
			if self.haveNoAllRes then
				return
			end
			effect:addTo(Panel_card_effect)
			effect:setPosition(Panel_card_effect:getContentSize().width/2,Panel_card_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation_1",true)
		elseif quality == 5 then
			local effect = GameEffect.createEffect(self,4,3,nil,nil,false)
			if self.haveNoAllRes then
				return
			end
			effect:addTo(Panel_card_effect)
			effect:setPosition(Panel_card_effect:getContentSize().width/2,Panel_card_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation_2",true)
		end

		local Image_hero = g_seekWidgetByName(Panel_card,"Image_hero")
		local Text_hero_name = g_seekWidgetByName(Panel_card,"Text_hero_name")
		local Panel_star  ={}
		for i=1,5 do
			local star = g_seekWidgetByName(Panel_card,"Panel_star_"..i):hide()
			if i== heroData.InitialStar then
				star:show()
			end
		end
		local Image_22 =  g_seekWidgetByName(Panel_card,"Image_22")
		Image_22:loadTexture("common_"..(heroData.HeroType + 27)..".png",1)

		Text_hero_name:setString(heroData.s_Name)
		local Image_hero_name = g_seekWidgetByName(Panel_card,"Image_hero_name")
		g_loadTextureByCode(Image_hero_name,"res/icon/CallCard/quality_bg_"..quality..".png",self)
		g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..LocalData.getHeroBaseInfo(configid,heroData.InitialStar).PictureID..".png",self)
		local Image_race_type = g_seekWidgetByName(Panel_card,"Image_race_type")
		Image_race_type:loadTexture("common_"..(heroData.HeroRace + 32)..".png",1)
		Panel_card.data = heroData
		
		self.Panel_cards[i] = Panel_card
	end
end

function UIObtainNew:again(  )
	g_closeDlgWithName("UICallShow")
	if self.callType == 1 then
		g_manager:find("UICall"):callOne()
	elseif self.callType == 2 then
		g_manager:find("UICall"):callTen()
	end	
	self:closeUI()
	
end
function UIObtainNew:closeUI( ... )
	g_closeDlgWithName("UICallShow")
	self:close()
end

return UIObtainNew