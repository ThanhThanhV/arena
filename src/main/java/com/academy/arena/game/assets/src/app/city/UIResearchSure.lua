local UIResearchSure = class("UIResearchSure",UIBase)

function UIResearchSure:onInit()
    self.csbPath = "res/ccs/UIResearchSure.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_one_key, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_4.png",self)
    self:addTouchEventListenerWithType(self.nodes.Button_choose, handler(self, self.sendBack))
	self.newHero = {}
	self.raceAutoNum = {
		10105,
		10106,
		10107,
		10108,
		10109
	   }
	if self._args.auto then
	   self:auto()
	   
	   self.nodes.Text_select_num:setString(g_getStrById(1549))
	else
		self.newHero = self._args.backId
		self.nodes.Text_select_num:setString(g_getStrById(1702))
	end

	local reward = {}
	local itemId = {}
	if #self.newHero <= 0 then
		
	else
		for i,v in ipairs(self.newHero) do
			if v.configid then
				for k,m in ipairs(LocalData.getElevateStarInfo(v.configid,v.star).u_Sacrifice) do
					local add = true
					for a,b in ipairs(reward) do
						if b.itemId == m[1] then
							add = false
							b.itemNum = b.itemNum + m[2]
						end
					end
					if add then
					 	local data = {}
					 	data.itemId = m[1]
					 	data.itemNum = m[2]
					 	table.insert(reward,data)
					end
				end
			end
		end
	end
   
    if #reward > 0 then
    	self.nodes.Image_no_list:hide()
    	g_createListViewItem(self,self.nodes.ListView_hero,5,reward,self.nodes.Panel_item,handler(self,self.drawBack))
    else
    	self.nodes.Image_no_list:show()
    end
end

function UIResearchSure:auto( ... )
	self.magic = {}
	self.god = {}
	self.science = {}
	self.combat = {} -- 格斗
	self.devil = {} --魔
	for i,v in ipairs(HeroCache.heroInfo) do
		if not UISureAgainUnloads:GcheckSureAgain({v.id}) then
			local hero = g_tab("TAB_Hero",v.configid)
			if v.star == 3 then
				if hero.HeroRace == 1 then
					table.insert(self.science,v)
				elseif hero.HeroRace == 2 then
					table.insert(self.magic,v)
				elseif hero.HeroRace == 3 then
					table.insert(self.combat,v)
				elseif hero.HeroRace == 4 then
					table.insert(self.god,v)
				elseif hero.HeroRace == 5 then
					table.insert(self.devil,v)
				end
			elseif v.star < 3 then
				table.insert(self.newHero,v)
			end
		end
	end
	self:addHero(self.magic,2)
	self:addHero(self.god,4)
	self:addHero(self.science,1)
	self:addHero(self.combat,3)
	self:addHero(self.devil,5)
end

function UIResearchSure:addHero( data,race)
	local num = g_tab("TAB_GlobleValue",self.raceAutoNum[race],"Value")
	if #data > num then
		for i,v in ipairs(data) do
			if i >num then
				table.insert(self.newHero,v)
			end
		end
	end
	dump(#self.newHero)
end

function UIResearchSure:drawBack( item )
	local nitem = G_ItemAll:icon({configid = item.data.itemId,netData = {count = item.data.itemNum}})
	item:addChild(nitem)
	g_showItemTips(item,{configid = item.data.itemId})
end

function UIResearchSure:sendBack( sender )
	local jump = GameUserDefault.getString(g_player.id.."researchAction")

	local reader = hero_pb.MSG_HERO_RESOLVE_REQ()
	local hightStar = false
	local heroid = {}
	for i,v in ipairs(self.newHero) do
		if v.configid then
			if v.star >= 5 then
				hightStar = true
			end
			reader.heroid:append(v.id)
			table.insert( heroid,v.id )
		end
	end
	dump(reader.heroid)
	-- if true then
	-- 	return 
	-- end
	if #reader.heroid <= 0 then
	else
		if hightStar then
			g_openDlgWithName("UISureAgain"):setData(g_getStrById(1703), function()
				if jump == "1" then
					NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
				else
					g_manager:find("UIResearch"):sendEff()
				end
				
			end,nil,nil,5)
		else
			-- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
			-- g_manager:find("UIResearch"):sendEff()
			if jump == "1" then
				NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESOLVE_REQ,reader)
			else
				g_manager:find("UIResearch"):sendEff()
			end
		end
		self:close()
	end
end

return UIResearchSure