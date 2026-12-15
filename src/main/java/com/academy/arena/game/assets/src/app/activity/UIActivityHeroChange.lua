local UIActivityHeroChange = class("UIActivityHeroChange",ActBase)

function UIActivityHeroChange:uiInit()
	self.csbPath = "res/ccs/UIActivityHeroChange.csb"
	self:createNode()
	self.Button_hero = g_seekWidgetByName(self._root,"Button_hero",handler(self,self.goToHero))
	self.Button_details = g_seekWidgetByName(self._root,"Button_details",handler(self,self.openHelp))
	self.Button_exchange = g_seekWidgetByName(self.nodes.Panel_inform,"Button_exchange",handler(self,self.changeHero))
	g_seekWidgetByName(self._root,"Button_change",handler(self,self.chooseHero))
	self.Button_save = g_seekWidgetByName(self._root,"Button_save",handler(self,self.heroSave))
	self.raceImgs = { 
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}

	self.HeroTypes = {
		"common_28.png",
		"common_29.png",
		"common_30.png",
		"common_31.png",
	}
	self.nodes.Text_star:setString(g_getStrById(402))
	self.nodes.Text_hero:setString(g_getStrById(2387))
	self.nodes.Text_change:setString(g_getStrById(4385))
	local selectIndex = tonumber(GameUserDefault.getString('UIActivityHeroChange'..'_'.."selectIndex_"..g_player.id))
	self.selectIndex = selectIndex or 1
	self.costid = tonumber(g_tab("TAB_GlobleValue",10430,"Value"))
end

function UIActivityHeroChange:drawUI()
	dump(self.data)
	self.allHeros = {}
	for i,v in ipairs(self.data.rule) do
		self.allHeros[v.index] = v
	end
	if self.selectIndex > #self.data.rule then
		self.selectIndex = 1
	end
	self:DrawSelectHero(self.selectIndex)
end

function UIActivityHeroChange:calCostItem()
	local hero = self.haveHero
	self.cost = {}
	local data = {}
	data.configid = self.allHeros[self.selectIndex].condition[1]
	data.count = 1
	if hero then
		data.star = hero.star
	end
	table.insert(self.cost,data)
	local item = {}
	item.configid = self.costid
	item.count = self:calItemNum(hero)
	if item.count <= 0 then
		item.count = tonumber(g_tab("TAB_GlobleValue",10438,"Value"))
	end
	table.insert(self.cost,item)
	self:drawCost(hero)
end

function UIActivityHeroChange:calTargetItemNum(hero)
	local num = 0
	local value = self:getHeroValue(3)
	num = num + value
	num = num + self:getHeroStarValue(hero,3) * value
	num = num + self:getHeroAidValue(hero) * value
	return num
end

function UIActivityHeroChange:calItemNum(hero)
	local num = 0
	local value = self:getHeroValue(1)
	num = num + value
	num = num + self:getHeroStarValue(hero,1) * value
	num = num + self:getHeroAidValue(hero) * value
	num = self:calTargetItemNum(hero) - num
	return num
end

function UIActivityHeroChange:DrawSelectHero(index,hero)
	self.selectIndex = index
	self.haveHero = hero
	local v = self.allHeros[index]
	local configid = v.condition[3]
	local heroData = g_tab("TAB_Hero",configid)
	self.nodes.Image_faction:loadTexture(self.raceImgs[heroData.HeroRace],1)
	self.nodes.Text_name:setString(heroData.s_Name)
	self.nodes.Image_job:loadTexture(self.HeroTypes[heroData.HeroType],1)
	self.nodes.Text_discrib:setString(heroData.s_HeroTypeInfo)
	local starMd = LocalData.getHeroBaseInfo(configid,5)
	g_loadTextureByCode(self.nodes.Image_big_bg,"res/icon/HeroDraw/herodraw_"..starMd.PictureID..".png",self)
	self:calCostItem()
end

function UIActivityHeroChange:drawCost(hero)
	local panel = {self.nodes.Panel_hero,self.nodes.Panel_item}
	UIBase:addTouchEventListenerWithType(self.nodes.Panel_hero,function()
		g_openDlgWithName("UIActivityHeroCost",nil,{selectIndex = self.selectIndex,data = self.allHeros,selectHeroData = self.haveHero,aviewbase =self.aviewbase})
	end)
	for i,v in ipairs(self.cost) do
	 	local nitem = G_ItemAll:icon({configid = v.configid,netData = v}) 
	 	panel[i]:removeAllChildren()
	 	panel[i]:addChild(nitem)
	 	if not hero then
	 		nitem.Image_icon:getVirtualRenderer():setState(1)
	 	else
	 		nitem.Image_icon:getVirtualRenderer():setState(0)
	 	end
	 	if panel[i] == self.nodes.Panel_item then
		 	g_showItemTips(panel[i], {configid = v.configid})
		end
	end
	local Text_num_hero = g_seekWidgetByName(self.nodes.Panel_hero,"Text_num")
	local Text_num = g_seekWidgetByName(self.nodes.Panel_item,"Text_num")
	local Panel_star = g_seekWidgetByName(self.nodes.Panel_hero,"Panel_star")
 	local Panel_star_high = g_seekWidgetByName(self.nodes.Panel_hero,"Panel_star_high")
	if self.haveHero then
 		Panel_star:show()
 		Panel_star_high:show()
		Text_num_hero:setString(1 .. "/".. 1)
		Text_num:setString(ItemCache.getItemCount(self.costid) .."/"..self.cost[2].count)
	else
		Panel_star:hide()
 		Panel_star_high:hide()
		Text_num_hero:setString(0 .. "/".. 1)
		Text_num:setString(ItemCache.getItemCount(self.costid) .."/".."???")
	end
end

function UIActivityHeroChange:openHelp( ... )
	if self.data.des then
		g_openDlgWithName("UIRule",DlgManager._border,{nil,self.data.des})
	else
		g_openDlgWithName("UIRule",DlgManager._border,{11})
	end	
end

function UIActivityHeroChange:goToHero()
	local heroId = self.allHeros[self.selectIndex]
	local configid = heroId.condition[3]
	self.herodata = LocalData.getHeroBaseInfo(configid, g_tab("TAB_Hero", configid, 'InitialStar'))
	g_openDlgWithName("UIHandbook",DlgManager._ui,{single = true, selectRaceType = 1, starMod = self.herodata, isHide = true, allDatas = {self.herodata},aviewbase = self.aviewbase}, 9999)
	g_closeActivityView()
end

function UIActivityHeroChange:update( ... )
	if g_server_time >= self.data.endtime then
		self.nodes.Text_star_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.nodes.Text_star_time:setString(str)
	end
end

function UIActivityHeroChange:heroSave( )
	
end

function UIActivityHeroChange:chooseHero()
	g_openDlgWithName("UIActivityHeroChoose",nil,{selectIndex = self.selectIndex,allHeros = self.allHeros})
end

--英雄兑换
function UIActivityHeroChange:changeHero()
	if not self.haveHero then
		g_showTipsById(4453)
	else
		if ItemCache.getItemCount(self.costid) < self.cost[2].count then
			g_showItemNotEnough(self.costid)
			return
		end
		local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		reader.gmid = self.data.gmid
		reader.param:append(self.haveHero.id)
		reader.index = self.selectIndex
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
	end
end

function UIActivityHeroChange:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP and reader.returncode == 0 then
		self.haveHero = nil
		g_award(reader)
		self:calCostItem()
	end
end

function UIActivityHeroChange:onExit()
	GameUserDefault.setString('UIActivityHeroChange'..'_'.."selectIndex_"..g_player.id,self.selectIndex)
end

function UIActivityHeroChange:getHeroValue(index)
	local value = 0
	for i,v in ipairs(g_tabSrc("TAB_ActivityHeroExchange")) do
		if v.HeroID == self.allHeros[self.selectIndex].condition[index] then
			value = v.Value
		end
	end
	return value
end

function UIActivityHeroChange:getHeroStarValue(hero,index)
	if not hero then
		return 0
	end
	local num = 0
	local body = {} 
	local StarID = g_tab("TAB_Hero", self.allHeros[self.selectIndex].condition[index], "StarID")
	for i,v in ipairs(g_tabSrc("TAB_ElevateStar")) do
		if v.StarID == StarID and hero.star > v.StarLevel then
			for _i,_v in ipairs(v.u_Consume1) do
				if _v[1] == 0 then
					body[_v[2]] = _v[3] + (body[_v[2]] or 0)
				end
			end
		end
	end
	
	for i,v in pairs(body) do
		if i == 5 then
			num = num + v * tonumber(g_tab("TAB_GlobleValue",10436,"Value"))
		elseif i == 6 then
			num = num + tonumber( g_tab("TAB_GlobleValue",10437,"Value")) * v
		end
	end
	return num
end

function UIActivityHeroChange:getHeroAidValue(hero)
	if not hero then
		return 0
	end
	local aid = g_tab("TAB_Hero",hero.configid,"AidProject")
	local num = 0
	for i,v in ipairs(g_tabSrc("TAB_AidProject")) do
		if v.GroupId == aid and hero.starid >= v.StarId then
			for _i,_v in ipairs(v.u_Consume1) do
				num = num + _v[3]
			end
		end
	end
	num = num * tonumber( g_tab("TAB_GlobleValue",10437,"Value"))
	return num
end


return UIActivityHeroChange