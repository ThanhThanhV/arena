
local UIObtain = class("UIObtain",UIBase)

function UIObtain:onInit()
	self.csbPath = "res/ccs/UIObtain.csb"
	self:createNode()
	self.typeIndex = self._args.index
	if g_manager:find("UIGuildTask") then
		g_closeDlgWithName("UIGuildTask")
	end
	print(self.typeIndex)
	self._type = self._args._type
	self.configid = self._args.configid
	dump(self.configid)
	self.Panel_one = g_seekWidgetByName(self._root,"Panel_one")
	self.Panel_ten = g_seekWidgetByName(self._root,"Panel_ten")
	g_seekWidgetByName(self._root,"Panel_root1",handler(self,self.removeAction))
	self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")
	self.Button_again = g_seekWidgetByName(self._root,"Button_again",handler(self,self.again))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))
	self.Image_14 = g_seekWidgetByName(self._root,"Panel_title_effect")
	
	self.Text_again = g_seekWidgetByName(self._root,"Text_again")
	self.Text_again:setString(string.format( g_getStrById(119),self._type ))

	self.Image_cost_icon = g_seekWidgetByName(self._root,"Image_cost_icon")
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_free = g_seekWidgetByName(self._root,"Text_free"):hide()
	self.nodes.Text_tips:hide()
	self.data = table.clone(g_tabSrc("TAB_WildCatch"))
	table.sort( self.data,function(a,b)
        return a.Sort<b.Sort
	end )
	self.time = 0
	if self.typeIndex == 2 then
		self.time = g_player.normal_free_time +self.data[3].FreeGive
	elseif self.typeIndex == 1 then	
		self.time = g_player.normal_free_time +self.data[5].FreeGive
	end
	if self.typeIndex == 3 then
		self.Image_cost_icon:show()
		self.Text_num:show()
		self.Text_free:hide()
	end
	if self.typeIndex == 0 then
		self.nodes.Panel_cost:hide()
		self.nodes.Button_again:hide()
	end
	self:initData()
	self:DrawUI()
	self:openRewardTen()

end

function UIObtain:closeUI( ... )
	local typeIndex = self.typeIndex
	self:close()
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver(true)
	end
	if not g_manager:find("UICall") then
		if typeIndex == 0 then
		else
			g_openDlgWithName("UICall",DlgManager._ui)
		end
	end
	-- RechargeCache.showGiftpakNow()
end

function UIObtain:removeAction()
	-- if self.isCardShow then
	-- 	self:endEvent2()
	-- else
		if	self.eff2 and self.eff2.effect and not self.isCardShow then
			-- self._root:setEnabled(false)
			self.eff2.effect:removeFromParent()
			self.eff2.effect = nil
			self.eff2 = nil
			self:endEvent2()

		end	
	-- end
	
end

function UIObtain:DrawUI()
	local Text_chat_info_content , calWidth
	self.Text_num:setColor(cc.c3b(255,255,255))
	if self.typeIndex==2 then
		if self._type == 10 then
			if ItemCache.getItemCount(1003) >=1 then
				g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."1003"..".png",self)
				-- 
				if ItemCache.getItemCount(1003) < self.data[self.typeIndex*2].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1003),self.data[self.typeIndex*2].u_ItemId[2]))
					-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
				else
					self.Text_num:setString( ItemCache.getItemCount(1003).."/".. self.data[self.typeIndex*2].u_ItemId[2])
				end
			else
				g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."8002"..".png",self)
				if ItemCache.getItemCount(8002) < self.data[self.typeIndex*2].u_Instead[2]*10 then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8002),self.data[self.typeIndex*2].u_Instead[2]*10))
					-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+30)
				else
					self.Text_num:setString(ItemCache.getItemCount(8002).."/"..self.data[self.typeIndex*2].u_Instead[2]*10)  
				end

			end
		else
			if ItemCache.getItemCount(1003) >=1 then
				g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."1003"..".png",self)
				-- 
				if ItemCache.getItemCount(1003) < self.data[self.typeIndex*2 - 1].u_ItemId[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1003),self.data[self.typeIndex*2 -1].u_ItemId[2]))
					-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
				else
					self.Text_num:setString(ItemCache.getItemCount(1003).."/".. self.data[self.typeIndex*2 -1].u_ItemId[2])
				end

			else
				g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."8002"..".png",self)
				-- 
				if ItemCache.getItemCount(8002) < self.data[self.typeIndex*2 ].u_Instead[2] then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8002),self.data[self.typeIndex*2-1].u_Instead[2]))
					-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+30)
				else
					self.Text_num:setString(ItemCache.getItemCount(8002).."/"..self.data[self.typeIndex*2 -1].u_Instead[2])  	
				end

			end
		end
	elseif self.typeIndex == 1 then
		if self._type == 10 then
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."1002"..".png",self)
			
			if ItemCache.getItemCount(1002) < self.data[self.typeIndex*2].u_ItemId[2] then
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1002),self.data[self.typeIndex*2].u_ItemId[2]))
				-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
			else
				self.Text_num:setString(ItemCache.getItemCount(1002).."/"..self.data[self.typeIndex*2].u_ItemId[2])  	
			end

		else
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."1002"..".png",self)
			if ItemCache.getItemCount(self.data[self.typeIndex*2 -1].u_ItemId[1]) < self.data[self.typeIndex*2-1].u_ItemId[2] then
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(1002),self.data[self.typeIndex*2-1].u_ItemId[2]))
				-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
			else
				self.Text_num:setString(ItemCache.getItemCount(self.data[self.typeIndex*2-1].u_ItemId[1]).."/".. self.data[self.typeIndex*2 -1].u_ItemId[2])	
			end

		end

	elseif self.typeIndex == 3 then
		if self._type == 10 then
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."8027"..".png",self)
			--   
			if ItemCache.getItemCount(8027) < self.data[self.typeIndex*2].u_ItemId[2] then
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8027),self.data[self.typeIndex*2].u_ItemId[2]))
				-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
			else
				self.Text_num:setString(self.data[self.typeIndex*2].u_ItemId[2].."/".. self.data[self.typeIndex*2].u_ItemId[2])	
			end
		else
			g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_".."8027"..".png",self)
			-- 
			if ItemCache.getItemCount(8027) < self.data[self.typeIndex*2-1].u_ItemId[2] then
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_num,string.format(g_getStrById(2184),ItemCache.getItemCount(8027),self.data[self.typeIndex*2-1].u_ItemId[2]))
				-- Text_chat_info_content:setPositionX(Text_chat_info_content:getPositionX()+50)
			else
				self.Text_num:setString(ItemCache.getItemCount(8027).."/".. self.data[self.typeIndex*2 -1].u_ItemId[2])
			end

		end
    end
	if calWidth then
		local width = calWidth + self.Image_cost_icon:getContentSize().width
		local needLeftWith = (self.Panel_cost:getContentSize().width - width)/2
		self.Image_cost_icon:setPositionX(needLeftWith + self.Image_cost_icon:getContentSize().width/2)
		Text_chat_info_content:setPositionX(needLeftWith + self.Image_cost_icon:getContentSize().width)
	else
		local width = self.Text_num:getContentSize().width + self.Image_cost_icon:getContentSize().width
		local needLeftWith = (self.Panel_cost:getContentSize().width - width)/2
		self.Image_cost_icon:setPositionX(needLeftWith + self.Image_cost_icon:getContentSize().width/2)
		self.Text_num:setPositionX(needLeftWith + self.Image_cost_icon:getContentSize().width)
	end
    
end


function UIObtain:update()
	if self.typeIndex ~= 3 then
		-- self.Text_free:setString(self:getLeaveTimeH(self.time-os.time()))
	end
end



function UIObtain:getLeaveTimeH(leaveSecond,index)
	local newHour = math.floor(leaveSecond/3600)
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60
	local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
	self.Image_cost_icon:show()
	self.Text_num:show()
	self.Text_free:hide()
    if leaveSecond < 0 then
		self.Image_cost_icon:hide()
		self.Text_num:hide()
		self.Text_free:show()
		str = g_getStrById(120)
	end
	return str
end

function UIObtain:initData( ... )
	self.Panel_cost:hide()
	self.Button_again:hide()
	self.Button_sure:hide()
	self.Image_14:hide()

	self.panel_table = {}
	if self._type == 10 then
		for i=1,10 do
			local panel = g_seekWidgetByName(self.Panel_ten,"Panel_card_"..i)
			panel:hide()
			panel:setZOrder(3)
			table.insert( self.panel_table, panel )
		end
		self.Panel_one:hide()
		self:DrawHero()
	else
		self.Panel_card = g_seekWidgetByName(self.Panel_one,"Panel_card")
		self.Panel_card:hide()
		self.Panel_card:setZOrder(3)
		table.insert( self.panel_table, self.Panel_card )	
		self.Panel_ten:hide()

		self:DrawHero()
	end
	
	self.index = 1
	self.effectIndex = 2
end

function UIObtain:DrawHero()
	for i,v in ipairs(self.panel_table) do
		local heroData = g_tab("TAB_Hero",self.configid[i])
		heroData.configid = self.configid[i]
		local Image_quality_bg = g_seekWidgetByName(v,"Image_quality_bg")
		-- Image_quality_bg:loadTexture("quality_"..g_tab("TAB_Item",self.configid[i],"Quality")..".png",1)
		local quality = g_tab("TAB_Item",self.configid[i],"Quality")
		g_loadTextureByCode(Image_quality_bg,"res/icon/CallCard/quality_"..quality..".png",self)
		-- local Image_quality_front_bg = g_seekWidgetByName(v,"Image_quality_front_bg")
		-- g_loadTextureByCode(Image_quality_front_bg,"res/icon/CallCard/quality_front_"..quality..".png")
		local Image_hero = g_seekWidgetByName(v,"Image_hero")
		local Text_hero_name = g_seekWidgetByName(v,"Text_hero_name")
		local Image_more = g_seekWidgetByName(v,"Image_more")
		g_loadTextureByCode(Image_more,"res/icon/UIAttribute/attribute_core.png",self)
		local Panel_star  ={}
		for i=1,5 do
			local star = g_seekWidgetByName(v,"Panel_star_"..i):hide()
			if i== heroData.InitialStar then
				star:show()
			end
		end
		if heroData.InitialStar >= 5 then
			if heroData.IsCoreHero == 1 then
				Image_more:show()
			else
				Image_more:hide()
			end
		else
			Image_more:hide()
		end

		-- if self._type == 10 then
		-- 	Image_hero = g_seekWidgetByName(v,"Image_hero")
		-- 	-- Panel_star= g_seekWidgetByName(v,"Panel_star")
		-- 	Text_hero_name = g_seekWidgetByName(v,"Text_hero_name")

		-- else
		-- 	Image_hero = g_seekWidgetByName(v,"Image_hero")	
		-- 	-- Panel_star = g_seekWidgetByName(v,"Panel_star")
		-- 	Text_hero_name = g_seekWidgetByName(v,"Text_hero_name")
		-- end
		print(heroData.s_Name)
		Text_hero_name:setString(heroData.s_Name)
		g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..LocalData.getHeroBaseInfo(self.configid[i],heroData.InitialStar).PictureID..".png",self)
		
		-- for i=1,5 do
		-- 	local star = g_seekWidgetByName(Panel_star,"Image_star_"..i)
		-- 	star:hide()
		-- 	if i<= heroData.InitialStar then
		-- 		star:show()
		-- 	end
		-- 	if  heroData.InitialStar== 4 or heroData.InitialStar== 2 then
		-- 		Panel_star:setPositionX(Panel_star:getPositionX() +  star:getContentSize().width/12)
		-- 	end
		-- end
		local Image_race_type = g_seekWidgetByName(v,"Image_race_type")
		Image_race_type:loadTexture("common_"..(heroData.HeroRace + 32)..".png",1)
		v.data = heroData
		
		UIBase:addTouchEventListenerWithType(v,function(sender)
			local data  = {score = sender.data.score, configid = self.configid[i],Quality = heroData.Quality,ItemType = heroData.ItemType, star = heroData.Star,type = heroData.ButtonType,count = sender.data.count,data = sender.data}
			g_openDlgWithName("UITipsItem",nil,data)
		end)
	end
	

end

function UIObtain:endEvent()
	if self.effectIndex == 3 then
		-- self._root:setEnabled(true)
		return 
	end
	self.effectIndex = self.effectIndex + 1
	dump(self.effectIndex)
	if self.jump == "1" then

	else
		-- self.eff1.effect:setAnimation(0,"animation_"..self.effectIndex,false)
	end
	
	if self.effectIndex == 3 then
		-- local delay = cc.DelayTime:create(0.)
		local cal = cc.CallFunc:create(function ( ... )
			-- self.eff1:removeFromParent()
			self.Image_14:show()

			self:endEvent2()
			-- self.eff2 = GameEffect.createEffect(self,4,47,nil,handler(self,self.endEvent2),true)
	
			-- if self._type == 10 then
			-- 	self.eff2:addTo(self.Panel_ten,3)
			-- else
			-- 	self.eff2:addTo(self.Panel_one,3)	
			-- end
			-- self.eff2:setPosition(self.Panel_ten:getContentSize().width/2,self.Panel_ten:getContentSize().height/2)
			-- self.eff2.effect:setAnimation(0,"animation",false)
		end)
		local seq = cc.Sequence:create(cal)
   		self._root:runAction(seq)
	end
end

function UIObtain:endEvent2( ... )
	self.isCardShow = true
	local effect = GameEffect.createEffect(self,4,200,nil,nil,false)
	effect:addTo(self.Image_14)
	effect:setPosition(self.Image_14:getContentSize().width/2,self.Image_14:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	self:playCardAction()
end

function UIObtain:cardEffectEnd( ... )
	local heroData = g_tab("TAB_Hero",self.configid[self.index-1])
	if heroData.InitialStar == 5 or heroData.InitialStar == 4 then
		local num = 0
		for i,v in ipairs(HeroCache.heroInfo) do
			if v.configid == self.configid[self.index-1] then
				num = num + 1
			end
		end
		local PictureID = LocalData.starModel[self.configid[self.index-1]][heroData.InitialStar].PictureID

		if (heroData.InitialStar == 4 and num <=1) or heroData.InitialStar == 5 then
			local PictureID = LocalData.starModel[self.configid[self.index-1]][heroData.InitialStar].PictureID
			if not g_isFileExist("res/icon/HeroDraw/herodraw_"..PictureID..".png") then
				self:playCardAction()
				return
			end
			local configid = self.configid[self.index-1]
			-- if self._args.notnew then
			-- else
				g_openDlgWithName("UICallNew",DlgManager._border,{HeroID = configid, Star = g_tab("TAB_Hero",configid, 'InitialStar'), thousand = self._args.thousand},2)
			-- end
		else
			self:playCardAction()
		end
	else
		self:playCardAction()
	end
	
end

function UIObtain:eventCard(eventName)
	if eventName == "stop" then
		-- self.index  = self.index + 1
		local heroData = g_tab("TAB_Hero",self.configid[self.index])

		if heroData.InitialStar == 5 or heroData.InitialStar == 4 then
			local num = 0
			for i,v in ipairs(HeroCache.heroInfo) do
				if v.configid == self.configid[self.index-1] then
					num = num + 1
				end
			end
			if (heroData.InitialStar == 4 and num <=1) or heroData.InitialStar == 5 then
				local PictureID = LocalData.starModel[self.configid[self.index]][heroData.InitialStar].PictureID
				if not g_isFileExist("res/icon/HeroDraw/herodraw_"..PictureID..".png") then
					self:playCardAction()
					return
				end
				local configid = self.configid[self.index-1]
				-- if self._args.notnew then
				-- else
					g_openDlgWithName("UICallNew",DlgManager._border,{HeroID = configid, Star = g_tab("TAB_Hero",configid, 'InitialStar'), thousand = self._args.thousand},2)
				-- end
			end
		else
			self:playCardAction()
		end
	end
end

function UIObtain:playCardAction()
	if not self.panel_table[self.index] then
		-- self.eff1:removeFromParent()
		if self.typeIndex == 0 then
			if self._args.thousand then
				self.nodes.Text_tips:show()
				self.nodes.Text_tips:setString(string.format(g_getStrById(3467), self._args.thousand))
			end
		else
			self.Panel_cost:show()
			self.Button_again:show()
		end
		self.Button_sure:show()
		-- self.Image_14:show()
		print("++++++++++++++++++++")
		-- g_checkNeedGuildTask()
		-- g_checkWeakGuideOver()
		g_cheackNeedWeekGuide()
		return
	end
	-- dump(self.configid[self.index])
	local heroData = g_tab("TAB_Hero",self.configid[self.index])
	local pinzi = g_tab("TAB_Item",self.configid[self.index],"Quality")
	local effect = GameEffect.createEffect(self,4,2,nil,handler(self,self.cardEffectEnd))
	if self.haveNoAllRes then
		return
	end
	effect:addTo(self.panel_table[self.index])
	effect:setPosition(self.panel_table[self.index]:getContentSize().width/2,self.panel_table[self.index]:getContentSize().height/2)
	effect:setAnimation(0,"animation_"..pinzi,false)
	if #self.configid == 1 then
		effect:setScale(1.5)
	end
	self.panel_table[self.index]:show()	
	if heroData.InitialStar == 5 then
		local effect
		if heroData.IsCoreHero == 1 then
			effect = GameEffect.createEffect(self,4,201,nil,nil,false)
		else
			effect = GameEffect.createEffect(self,4,3,nil,nil,false)
		end
		if self.haveNoAllRes then
			return
		end
		effect:addTo(self.panel_table[self.index])
		effect:setPosition(self.panel_table[self.index]:getContentSize().width/2,self.panel_table[self.index]:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		if #self.configid == 1 then
			effect:setScale(1.5)
		end
	end
	self.index  = self.index + 1
	AudioUtils.playEffect('callsecond')

end

function UIObtain:openRewardTen()
	self.jump = GameUserDefault.getString(g_player.id.."callAction")
	if g_manager:find('UIActivityThousand') then
		self.jump = GameUserDefault.getString('thousand_jp_'..g_player.id)
	end
	if self._args.notnew then
		self.jump = "1"
	end
	-- dump(self.jump)
	if g_is_ios_check then
		self.jump = "1"
	end
	AudioUtils.playEffect('callfirst')

	self.starCard = {}
	if self.jump == "1"  then
		-- self:endEvent()
		if self._type == 10 then
			for i,v in ipairs(self.panel_table) do
				v:show()
				local heroData = g_tab("TAB_Hero",self.configid[i])
				
				if heroData.InitialStar >= 5 then
					if self._args.notnew then
					else
						table.insert( self.starCard, self.configid[i] )
					end
				end
				if heroData.InitialStar == 5 then

					if heroData.IsCoreHero == 1 then
						local effect = GameEffect.createEffect(self,4,201,nil,nil,false)
						effect:addTo(v)
						effect:setPosition(v:getContentSize().width/2,v:getContentSize().height/2)
						effect:setAnimation(0,"animation",true)
					else
						local effect = GameEffect.createEffect(self,4,3,nil,nil,false)
						effect:addTo(v)
						effect:setPosition(v:getContentSize().width/2,v:getContentSize().height/2)
						effect:setAnimation(0,"animation",true)
					end
	
					local pinzi = g_tab("TAB_Item",self.configid[i],"Quality")
					local effect = GameEffect.createEffect(self,4,2,nil,nil)
					effect:addTo(v)
					effect:setPosition(v:getContentSize().width/2,v:getContentSize().height/2)
					effect:setAnimation(0,"animation_"..pinzi,false)
				end
			end
		else
			self:endEvent()
		end
		
		self.Button_sure:show()
		if self.typeIndex == 0 then
			if self._args.thousand then
				self.nodes.Text_tips:show()
				self.nodes.Text_tips:setString(string.format(g_getStrById(3467), self._args.thousand))
			end
		else
			self.Button_again:show()
			self.Panel_cost:show()
		end
		self.cardIndex = 0
		self:delayFunc(function (  )
			self:showNewCall()
		end,1)
		
	else
		self.eff1 = GameEffect.createEffect(self,4,1,nil,handler(self,self.endEvent),true)
		-- AudioUtils.playEffect('callfirst')
		if self._type == 10 then
			self.eff1:addTo(self.Panel_ten,2)
		else
			self.eff1:addTo(self.Panel_one,2)	
		end
		self.eff1:setPosition(self.Panel_ten:getContentSize().width/2,-self.Panel_ten:getContentSize().height/5*1)
		self.eff1:setAnimation(0,"lotteryStart",false)
	end
	
end


function UIObtain:showNewCall( ... )
	self.cardIndex = self.cardIndex + 1
	if self.starCard[self.cardIndex ] then
		local PictureID = LocalData.starModel[self.starCard[self.cardIndex ]][5].PictureID
		if not g_isFileExist("res/icon/HeroDraw/herodraw_"..PictureID..".png") then
			return
		end
		local configid = self.starCard[self.cardIndex ]
		-- if self._args.notnew then
		-- else
			g_openDlgWithName("UICallNew",DlgManager._border,{HeroID = configid, Star = g_tab("TAB_Hero",configid, 'InitialStar'), thousand = self._args.thousand},2)
		-- end
	end
end

function UIObtain:again(  )
	-- self:initData()
	-- self:openRewardTen()
	if self.typeIndex == 0 then
	else
		if	self._type == 10 then
			g_manager:find("UICall"):callTen()
		else	
			g_manager:find("UICall"):callOne()
		end	
	end
	self:closeUI()
	
end

return UIObtain