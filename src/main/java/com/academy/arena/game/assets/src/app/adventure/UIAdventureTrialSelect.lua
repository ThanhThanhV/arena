local UIAdventureTrialSelect = class('UIAdventureTrialSelect', UIBase)

function UIAdventureTrialSelect:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialSelect.csb'
	self:createNode()

	GameUserDefault.setString('adv_chooseskill'..g_player.id, 'true')

	self.canclose = self._args.canclose
	if self._args.canclose == nil then
		self.canclose = true
	end
	self.canclose = false

	self.tabChoose = g_tab('TAB_EndlessChose', 1)
	if self._args.lines ~= nil then
		self.lineups = self._args.lines[1].heroid
	else
		self.lineups = g_player.lineups[5][1].heroid
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_45.png",self)
	self.curhp, self.maxhp = AdventureCache.getCurchapterHp()
	self.ctype = AdventureCache.getCurchapterData()

	self.lineheros = (function()
		local heros = {}
		for i,v in ipairs(self.lineups) do
			if v > 0 then
				table.insert(heros, v)
			end
		end
		return heros
	end)()

	self.skills = (function()
		local skils = {}
		local randoms = {}
		math.randomseed(os.time())
		for i=1,self.tabChoose.ChoseNum do
			local isseed = false
			repeat
				local seed = math.random(#self.tabChoose.u_Skillid)
				local issame = false
				for i=1,#randoms do
					if randoms[i] == seed then
						issame = true
						break
					end
				end
				if not issame then
					table.insert(randoms, seed)
					table.insert(skils, self.tabChoose.u_Skillid[seed])
					isseed = true
				end
			until(isseed)
		end
		return skils
	end)()

	local seqs = {}
	local ccdelay = cc.DelayTime:create(60)
	local cccall = cc.CallFunc:create(function() 

		local skillid = self.skills[math.random(#self.skills)]

		AdventureCache.openData.skillids = {}
		table.insert(AdventureCache.openData.skillids, skillid)

		local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHOSESKILL_REQ()
		reader.skillids:append(skillid)
		NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHOSESKILL_REQ,reader)	
	end)
	table.insert(seqs, ccdelay)
	table.insert(seqs, cccall)
	local seq = cc.Sequence:create(seqs)
	self:runAction(seq)

	self:initUI()
	self:drawUI()
end

function UIAdventureTrialSelect:initUI()
	if self.canclose then
		g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))
	end
	g_seekWidgetByName(self.nodes.Panel_action, 'Image_2'):hide()
	self.Text_61_1 = g_seekWidgetByName(self._root, 'Text_61_1')
	self.Text_61_0 = g_seekWidgetByName(self._root, 'Text_61_0')
	self.Image_87 = g_seekWidgetByName(self._root, 'Image_87')
	self.Text_61_0:hide()
	self.Image_87:hide()
	g_seekWidgetByName(self._root, 'Text_61')
	self.ListView_equip_0 = g_seekWidgetByName(self._root, 'ListView_equip_0')
	self.Panel_shards = g_seekWidgetByName(self._root, 'Panel_shards')

	self.ListView_equip = g_seekWidgetByName(self._root, 'ListView_equip')
	self.Panel_equip = g_seekWidgetByName(self._root, 'Panel_equip')
	g_seekWidgetByName(self._root, 'Text_61_2')
end

function UIAdventureTrialSelect:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_INFINITETRIAL_CHOSESKILL_RESP and reader.returncode == 0 then --选择精灵技能
		GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')
		local ctype, curchapterid, maxchapterid, over
		if self.ctype ~= nil then
			ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(self.ctype)  --连续请求战斗 ||  重新战斗
		else
			if AdventureCache.openData.ctype == 0 then
				ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[1])
			else
				ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()  --连续请求战斗 ||  重新战斗
			end
		end
		
		local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()
		local reset = 0
		if first == 0 then
			reset 		= 1 							--无尽试炼重置
		else
			reset 		= 0
		end
		print(self.__cname, 'ctype, curchapterid, maxchapterid, over, reset', ctype, curchapterid, maxchapterid, over, reset)
		local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
		if self._args.isreset and self._args.isreset == 1 then
			reader.reset = 1
		else
			reader.reset = 0
		end
		reader.ctype = ctype
		NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader)	
		self:stopAllActions()
		-- 1、在开始界限挑战时，选完buff后跳转至战斗界面的跳转不变
		-- 2、界限挑战开始后，选完buff停留在当前界面
		--       若玩家在战斗界面里选择buff，则选完后停留在战斗界面
		--       若玩家在主界面或其他界面，点击了选择buff弹窗而选择了buff，选完后停留在原界面，不跳转至战斗界面
		-- if self._args.openline == true then
		-- 	g_openDlgWithNameMore("UILine",DlgManager._ui,{
		-- 		_type = GameConst.FIGHT_TYPE_3001, 
		-- 		line_type = 5,
		-- 		leasehero = AdventureCache.leasehero
		-- 	})
		-- end
		self:close()
	end
end

function UIAdventureTrialSelect:drawUI()
	for i,v in ipairs(self.skills) do
		local item = self.Panel_equip:clone()
		local skillInfo = g_tab('TAB_Skill', v)
		local Panel_equip_item = g_seekWidgetByName(item, 'Panel_equip_item')
		local Image_81 = g_seekWidgetByName(Panel_equip_item, 'Image_81')
		Image_81:loadTexture("quality_bg_" .. skillInfo.Quality .. ".png",1)
		if GAME_NAME == "xiyou" then
			Image_81:hide()
		end
		local Image_82 = g_seekWidgetByName(Panel_equip_item, 'Image_82')
		g_loadTextureByCode(Image_82,"res/icon/Skill/skill_"..skillInfo.Icon ..".png",self)
		local Text_equip_name = g_seekWidgetByName(item, 'Text_equip_name')
		Text_equip_name:setString(skillInfo.s_Name)
		local Text_equip_name_0 = g_seekWidgetByName(item, 'Text_equip_name_0')
		Text_equip_name_0:setString(skillInfo.s_Describe)
		local Text_equip_name_0 = g_seekWidgetByName(item, 'Text_equip_name_0')
		local Button_puton = g_seekWidgetByName(item, 'Button_puton')
		Button_puton.data = v
		local Text_puton = g_seekWidgetByName(item, 'Text_puton')
		UIBase:addTouchEventListenerWithType(Button_puton, handler(self, self.chooseHero))
		self.ListView_equip:addChild(item)
	end
	local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid
	if self.ctype ~= nil then
		ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getTypchapterData(self.ctype)  --连续请求战斗 ||  重新战斗
	else
		ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()  --连续请求战斗 ||  重新战斗
	end
	print('-=-=-=-=-UIAdventureTrialSelect=-=-=-=-=-=-=-=-ctype, curchapterid, maxchapterid, over:', ctype, curchapterid, maxchapterid, over)
	if self._args.isreset and self._args.isreset == 1 then
		self.Text_61_1:setString(string.format(g_getStrById(649), initchapterid))
	else
		self.Text_61_1:setString(string.format(g_getStrById(649), curchapterid))
	end
	for i,v in ipairs(self.curhp) do
			print(i,v)
		end
		for i,v in ipairs(self.maxhp) do
			print(i,v)
		end
	g_createListViewItemWidth(self, self.ListView_equip_0, 1, self.lineheros, self.Panel_shards, handler(self,self.drawItem), #self.lineheros,nil,nil,nil,nil)
end

function UIAdventureTrialSelect:drawItem(item)
	local heroindex = nil
	for i,v in ipairs(self.lineups) do
		if item.data == v then
			heroindex = i
			break
		end
	end
	if heroindex ~= nil and self.curhp ~= nil then
		local percent = 100
		if #self.curhp > 0 then
			if self.maxhp[heroindex] == 0 then
				percent = 0 --新上阵的100%
			else
				percent = math.ceil(self.curhp[heroindex] / self.maxhp[heroindex] * 100) 
			end
		end
		if self._args.isreset and self._args.isreset == 1 then
			percent = 100
		end
		local Panel_heroitem = g_seekWidgetByName(item, 'Panel_heroitem')
		Panel_heroitem:removeAllChildren()
		local Image_killed = g_seekWidgetByName(item, 'Image_killed')
		if percent == 0 then
			Image_killed:show()
		else
			Image_killed:hide()
		end
		local cache = HeroCache.getHeroInfo(item.data)
		if AdventureCache.leasehero and AdventureCache.leasehero.id == item.data then
			cache = AdventureCache.leasehero
		end
		if cache then
			Panel_heroitem:addChild(G_ItemAll:icon({configid = cache.configid, netData = cache}))
			local LoadingBar_num = g_seekWidgetByName(item, 'LoadingBar_num')
			LoadingBar_num:setPercent(percent)
		else
			print('武将不存在 item.data:', item.data)
		end
	else
		print("上阵武将不存在")
	end
end

function UIAdventureTrialSelect:chooseHero(sender)
	self:stopAllActions()

	AdventureCache.openData.skillids = {}
	table.insert(AdventureCache.openData.skillids, sender.data)

	AdventureCache.trialSkill.choosecooltime = g_now_time() + 10
	AdventureCache.trialSkill.skill = nil

	local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHOSESKILL_REQ()
	reader.skillids:append(sender.data)
	NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHOSESKILL_REQ,reader)
end

function UIAdventureTrialSelect:closeUI()
	AdventureCache.setTrialSkills()
	self:stopAllActions()
	self:close()
end

return UIAdventureTrialSelect

