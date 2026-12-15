 local UIResonanceUnloads = class('UIResonanceUnloads', UIBase)

function UIResonanceUnloads:onInit()
	self.csbPath = 'res/ccs/UIResonanceUnloads.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_Close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.sureFunc))
	self:addTouchEventListenerWithType(self.nodes.Button_look, handler(self, self.lookInfo))
	if self._args.configid > #g_tabSrc("TAB_Resonance") then
		self.nodes.Text_times:setString(string.format(g_getStrById(1479), g_getLeaveTimeH(g_tab('TAB_Resonance', #g_tabSrc("TAB_Resonance"), 'ColdDown') * 60)))
	else	
		self.nodes.Text_times:setString(string.format(g_getStrById(1479), g_getLeaveTimeH(g_tab('TAB_Resonance', self._args.configid, 'ColdDown') * 60)))
	end	
	
	local reader = resonate_pb.MSG_RESONATE_PRE_DEATTACH_REQ()
	reader.heroid = self._args.heroid
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_PRE_DEATTACH_REQ, reader)
end

function UIResonanceUnloads:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RESONATE_PRE_DEATTACH_RESP and reader.returncode == 0 then
		local hero = HeroCache.getHeroInfo(self._args.heroid)
		
		g_seekWidgetByName(self.nodes.Panel_hero, 'Panel_hero_item'):addChild(G_ItemAll:icon({configid = hero.configid, netData = hero}))
		g_seekWidgetByName(self.nodes.Panel_hero, 'Text_hero_lv'):setString('Lv.'..hero.lv)
		local basehero = table.clone(hero)
		basehero.lv = reader.reallv
		self.heroData = basehero
		dump(self.heroData)
		local Item = G_ItemAll:icon({configid = basehero.configid, netData = basehero})
		Item:resetTextCol()
		g_seekWidgetByName(self.nodes.Panel_hero_back, 'Panel_hero_item'):addChild(Item)
		g_seekWidgetByName(self.nodes.Panel_hero_back, 'Text_hero_lv'):setString('Lv.'..basehero.lv)
	elseif msgid == msg_pb.MSGID_RESONATE_DEATTACH_RESP and reader.returncode == 0 then
		printLog(reader)
		g_award(reader)
		self:close()
	end
end

function UIResonanceUnloads:sureFunc(sender)
	-- if UISureAgainUnloads:GcheckSureAgain({self._args.heroid}, 'UIResonance') then
	-- 	local heroid = self._args.heroid
	-- 	g_openDlgWithName('UISureAgainUnloads', nil, {heroids = {self._args.heroid}, callfun = function() 
	-- 		local reader = resonate_pb.MSG_RESONATE_DEATTACH_REQ()
	-- 		reader.heroid = heroid
	-- 		NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_DEATTACH_REQ, reader)
	-- 	end, from = 'UIResonance'})
	-- 	self:close()
	-- else
	-- for i,v in ipairs(self.heroData.rune_hole) do
	-- 	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	-- 	if v and v ~= 0 and localHeroData.u_Rune[i][2] > self.heroData.lv then
	-- 		local reader = hero_pb.MSG_HERO_DETTACH_RUNE_REQ()
	-- 	    reader.heroid = self.heroData.id
	-- 		reader.index = i
	-- 	    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_RUNE_REQ,reader)
	-- 	end
	-- end

	local reader = resonate_pb.MSG_RESONATE_DEATTACH_REQ()
	reader.heroid = self._args.heroid
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_DEATTACH_REQ, reader)
	
	-- end
end

function UIResonanceUnloads:lookInfo(sender)
	g_openDlgWithName("UIMyHero",DlgManager._ui,{
		uifrom = 'UIResonanceUnloads', 
		allDatas = {HeroCache.getHeroInfo(self._args.heroid)},
		heroData = HeroCache.getHeroInfo(self._args.heroid),
		selectRaceType = g_tab("TAB_Hero", HeroCache.getHeroInfo(self._args.heroid).configid, 'HeroRace')
	})
	self:close()
end

return UIResonanceUnloads