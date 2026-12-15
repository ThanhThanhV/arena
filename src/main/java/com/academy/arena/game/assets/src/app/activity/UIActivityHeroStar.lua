local UIActivityHeroStar = class("UIActivityHeroStar",ActBase)

function UIActivityHeroStar:uiInit()
	self.csbPath = "res/ccs/UIActivityHeroStar.csb" 
	self:createNode()
	self.heros = {}
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	self.star = 5
	for i=1,5 do
		local hero = self.Panel_hero:clone()
		local Panel_hero = g_seekWidgetByName(self._root,"Panel_hero_"..i)
		Panel_hero:addChild(hero)
		hero:setPosition(0,0)
		table.insert(self.heros,hero)
	end
end

function UIActivityHeroStar:drawUI()
	-- dump(self.data.rule)
	self.award = {}
	self:getCurStar()
	local count = 1
	self.nodes.Text_tips:setString(g_getStrById(3924))
	dump(self.drawInfo)
	for i,v in pairs(self.drawInfo) do

		-- if v.condition[2] == self.star then
			local hero = self.heros[count]
			local Image_hero = g_seekWidgetByName(hero,"Image_hero")
			local Image_black = g_seekWidgetByName(hero,"Image_black"):hide()
			local Image_camp = g_seekWidgetByName(hero,"Image_camp")
			local Image_star_bg = g_seekWidgetByName(hero,"Image_star_bg")
			local Text_get_tips = g_seekWidgetByName(hero,"Text_get_tips")
			local Image_star = g_seekWidgetByName(hero,"Image_star")
			local Image_star_bg1 = g_seekWidgetByName(hero,"Image_star_bg1")
			Text_get_tips:setString(v.describe)
			g_setLabelScale(Text_get_tips)
			-- dump(v.condition[3])
			local heroData = g_tab("TAB_Hero",v.condition[3])
			local localHeroconfig =  self:getMaxstar(heroData.HeroRace)
			-- self:getCardStar(Image_star_bg,v.condition[2])
			dump(localHeroconfig)
			g_setStar(Image_star_bg,Image_star_bg1,v.condition[2])
			if v.progress >= v.condition[1] and localHeroconfig ~= 0 then
				Image_black:hide()
				g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..LocalData.getHeroBaseInfo(localHeroconfig,heroData.InitialStar).PictureID..".png",self)
			else
				Image_black:show()
				g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_1001.png",self)
				
			end
			Image_camp:loadTexture('common_'..32 + g_tab("TAB_Item",v.condition[3],"HeroRace")..'.png',1)
			v.award[1].HeroRace = heroData.HeroRace
			v.award[1].rewardstatus = v.rewardstatus
			v.award[1].isGet = v.rewardstatus == 0 and v.progress >= v.condition[1] 
			v.award[1].index = v.index
			table.insert(self.award,v.award[1])
			count = count + 1
		-- end
	end
	self.ListView_1:stopAllActions()
	self.ListView_1:removeAllChildren()
	for i,v in ipairs(self.award) do
		local localData = g_tab("TAB_Item",v.configid)
		local item = self.Panel_item:clone()
		local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
		local Image_get = g_seekWidgetByName(item,"Image_get"):hide()
		local Image_item = g_seekWidgetByName(item,"Image_item")
		local Image_item_bg = g_seekWidgetByName(item,"Image_item_bg")
		local Panel_get_effect = g_seekWidgetByName(item,"Panel_get_effect")
		local Image_reward_camp = g_seekWidgetByName(item,"Image_reward_camp")
		local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
		local Panel_item = g_seekWidgetByName(item,"Panel_item_0")
		-- g_loadTextureByCode(Image_item,"res/icon/Item/item_"..v.configid..".png")
		-- Image_item_bg:loadTexture("quality_bg_" .. localData.Quality .. ".png",1)
		local nItem = G_ItemAll:icon({configid = v.configid})
		-- for i,v in ipairs(nItem:getChildren()) do
		-- 	for _i,_v in ipairs(v:getChildren()) do
		-- 		dump(_v:getName())
		-- 	end
		-- end
		Panel_item:addChild(nItem)
		Image_reward_camp:loadTexture('common_'..32 + v.HeroRace..'.png',1)
		Text_item_num:setString(v.count)
		Panel_item.index = v.index
		if v.isGet then
			Image_lock:hide()
			Image_get:hide()
			local Effect = GameEffect.createEffect(self,4,39,nil,nil,false,false)
			Effect:addTo(Panel_get_effect)
			Effect:setPosition(Panel_get_effect:getContentSize().width/2,Panel_get_effect:getContentSize().height/2)
			Effect:setAnimation(0,"animation",true)
			self:addTouchEventListenerWithType(Panel_item,function(sender)
				local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
				reader.index = sender.index
				reader.gmid = self.data.gmid
				reader.count = 1
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)
			end)
		elseif v.rewardstatus ~= 0 then
			g_showItemTips(Panel_item,{configid = v.configid})
			Image_get:show()
		else
			g_showItemTips(Panel_item,{configid = v.configid})
			Image_lock:show()
			Image_get:hide()
		end
		self.ListView_1:pushBackCustomItem(item)
	end
end

-- function UIActivityHeroStar:getCardStar(Panel_star,nowStar)
-- 	if nowStar <= 9 then
--         local oldStar = nowStar
--         if nowStar >= 6 then
--             nowStar = nowStar - 5
--         end
--         for i,v in ipairs(Panel_star:getChildren()) do
--             -- if oldStar >= 6 then
--             --     v:loadTexture("star_2.png",1)
--             -- else
--             --     v:loadTexture("star_1.png",1)
--             -- end
--             if i > nowStar then
--                 v:hide()
--             else
--                 v:show()
--             end
--             if notNeedSetPos or oldStar == 5 then
--             else
--                 local index = (5 - nowStar) /2  + i
--                 v:setPositionX((index - 1) * (Panel_star:getContentSize().width / 5) + v:getContentSize().width/2)
--             end
--         end
--     end
-- end

function UIActivityHeroStar:getMaxstar(race)
	local  maxStar = 0
	local configid = 0
	for i,v in ipairs(HeroCache.heroInfo) do
		if g_tab("TAB_Item",v.configid,"HeroRace") == race and v.star > maxStar then
			maxStar = v.star
			configid = v.configid
		end

	end
	return configid
end

function UIActivityHeroStar:getCurStar()
	self.drawInfo = {}
	for i,v in ipairs(self.data.rule) do
		if self.drawInfo[v.condition[3]] then
			if  self.drawInfo[v.condition[3]].condition[2] < v.condition[2] and self.drawInfo[v.condition[3]].rewardstatus ~= 0 and v.rewardstatus == 0 then
				self.drawInfo[v.condition[3]] = v
			else
				if self.drawInfo[v.condition[3]].condition[2] > v.condition[2] and v.rewardstatus == 0 then
					self.drawInfo[v.condition[3]] = v
				end
				if v.rewardstatus ~= 0 and v.condition[2] == 9 then
					self.drawInfo[v.condition[3]] = v
				end
			end
		else
			self.drawInfo[v.condition[3]] = v
		end
	end
end


function UIActivityHeroStar:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_REQ and reader.returncode == 0 then

	end

end


return UIActivityHeroStar