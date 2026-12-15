 local UISupportMain = class('UISupportMain', UIBase)

function UISupportMain:onInit()
	self.csbPath = 'res/ccs/UISupportMain.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	local maxHeart = {}
	local sameid = nil
	for i,v in ipairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == self._args.support.configid then
			sameid = true
			maxHeart = v
		elseif sameid then
			break
		end
	end
	local support = {}
	support.configid = self._args.support.configid
	support.exp = maxHeart.Exp
	support.lv = maxHeart.Lv
	support.skilllv = maxHeart.MaxSkillLv
	support.refinelv = maxHeart.MaxRefineLv
	support.sealcount = maxHeart.MaxSealNumber
	self._args.maxsup = support
	if self._args.look == true then
		self._args.support = support
	end
	
	self.nodes.Text_introduce:setString(g_tab('TAB_Hearten', self._args.support.configid, 's_Des'))
	self.nodes.Text_name:setString(g_tab('TAB_Hearten', self._args.support.configid, 's_Name'))
	self:addTouchEventListenerWithType(self.nodes.Panel_date, handler(self, self.openOprate))
	self:addTouchEventListenerWithType(self.nodes.Panel_gift, handler(self, self.openOprate))
	self:addTouchEventListenerWithType(self.nodes.Panel_skill, handler(self, self.openOprate))
	self:addTouchEventListenerWithType(self.nodes.Panel_favour, handler(self, self.openOprate))
	self:addTouchEventListenerWithType(self.nodes.Button_pet,handler(self,self.openpet))
	g_loadTextureByCode(self.nodes.Image_name, 'res/icon/Support/support_name_'..g_tab('TAB_Hearten', self._args.support.configid, 'Icon')..'.png',self)
	g_loadTextureByCode(self.nodes.Image_big_bg, 'res/images/support_main_'..g_tab('TAB_Hearten', self._args.support.configid, 'Icon')..'.png',self)
	self.nodes.Text_date_lv:setString(string.format(g_getStrById(1447), self._args.support.lv))
	self.nodes.Text_gift_lv:setString(string.format(g_getStrById(1448), self._args.support.sealcount))
	self.nodes.Text_skill_lv:setString(string.format(g_getStrById(1449), self._args.support.skilllv))
	self.nodes.Text_favour_lv:setString(string.format(g_getStrById(1450 ), self._args.support.refinelv))
	self:initpetData()
	if self._args.look == true then
		self.peteffectid = 226
	end
	local iceffect = GameEffect.createEffect(self,4, self.peteffectid, nil, nil, false, true)
	iceffect:setPosition(cc.p(self.nodes.Panel_petbtn_effect:getContentSize().width / 2, self.nodes.Panel_petbtn_effect:getContentSize().height / 2))
	iceffect:setAnimation(0,"animation",true)
	iceffect:addTo(self.nodes.Panel_petbtn_effect)
	local effect = GameEffect.createEffect(self,4, g_tab('TAB_Hearten', self._args.support.configid, 'EffcetId'), nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_beauty:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_beauty)
	local Text_chat = self.nodes.Text_chat
	local voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 1 and v.HeartenID == self._args.support.configid then
			table.insert(voiceGroup, v)
		end
	end
	local voiceId = math.random(#voiceGroup)
	Text_chat:setString(voiceGroup[voiceId].s_Voice)
	AudioUtils.stopEffect()
	AudioUtils.playEffect(voiceGroup[voiceId].s_VoiceId, nil, true)
	self:addTouchEventListenerWithType(self.nodes.Panel_beauty, function()
		while true do 
			local id = math.random(#voiceGroup)
			if id ~= voiceId then
				voiceId = id
				break
			end
		end
		Text_chat:setString(voiceGroup[voiceId].s_Voice)
		AudioUtils.stopEffect()
		AudioUtils.playEffect(voiceGroup[voiceId].s_VoiceId, nil, true)
	end)

	if self._args.look == true then
	else
		self:addReddot(self.__cname, self.nodes.Panel_date, -32, -3, HeartenCache.reddotHeartenDate, 1, self._args.support.configid)
		self:addReddot(self.__cname, self.nodes.Panel_gift, -32, -3, HeartenCache.reddotHeartenGift, 1, self._args.support.configid)
		self:addReddot(self.__cname, self.nodes.Panel_skill, -32, -3, HeartenCache.reddotHeartenSkill, 1, self._args.support.configid)
		self:addReddot(self.__cname, self.nodes.Panel_favour, -32, -3, HeartenCache.reddotHeartenGood, 1, self._args.support.configid)
		self:showReddot()
	end
end

function UISupportMain:initpetData()
	self.peteffectid = 53
	if HeartenCache.hearten[self._args.support.configid] and  HeartenCache.hearten[self._args.support.configid].achivesprite ~= 0 then
		self.spriteConfig = HeartenCache.hearten[self._args.support.configid].achivesprite
		self.spriteData = g_tab("TAB_HeartenSprite",self.spriteConfig)
		self.peteffectid = 226
		self.nodes.Text_pet:setString(self.spriteData.s_Name..string.format(g_getStrById(3759),self.spriteData.Star))
		g_disGray(self.nodes.Image_pet)
	else
		self.spriteData = {}
		self.spriteData.Star = 0
		for i,v in ipairs(g_tabSrc("TAB_HeartenSprite")) do
			if v.HeartenID == self._args.support.configid then
				self.spriteData.s_Name = v.s_Name
				self.spriteData.Skill = v.Skill
				self.spriteData.Icon = v.Icon
				self.spriteData.Draw = v.Draw
				self.spriteData.id = v.id
				break
			end
		end
		g_gray(self.nodes.Image_pet)
		self.nodes.Text_pet:setString(string.format(g_getStrById(689)))
	end
	if self._args.look then
		self.nodes.Text_pet:setString(self.spriteData.s_Name..string.format(g_getStrById(3759),HeartenCache.spriteMaxLv(self._args.support.configid)))
		g_disGray(self.nodes.Image_pet)
	end
	g_loadTextureByCode(self.nodes.Image_pet,"res/icon/Support/support_pet_"..self.spriteData.Icon..".png")
end

function UISupportMain:openOprate(sender)
	printLog(self._args.support)
	if sender == self.nodes.Panel_date then
		g_openDlgWithName('UISupportDate', nil, {support = self._args.support, look = self._args.look, maxsup = self._args.maxsup})
	elseif sender == self.nodes.Panel_gift then
		g_openDlgWithName('UISupportGift', nil, {support = self._args.support, look = self._args.look, maxsup = self._args.maxsup})
	elseif sender == self.nodes.Panel_skill then
		g_openDlgWithName('UISupportSkill', nil, {support = self._args.support, look = self._args.look, maxsup = self._args.maxsup})
	elseif sender == self.nodes.Panel_favour then
		g_openDlgWithName('UISupportGood', nil, {support = self._args.support, look = self._args.look, maxsup = self._args.maxsup})
	end
end

function UISupportMain:openpet()
	-- g_openDlgWithName("UISupportElf",nil,{data = self.spriteData,support = self._args.support})
	-- NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_LIST_REQ)
	g_openDlgWithName("UISupportElf",nil,{data = self.spriteData,support = self._args.support,look = self._args.look})
end

function UISupportMain:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		if reader.hearten.configid == self._args.support.configid then
			self._args.support = reader.hearten
			self.nodes.Text_date_lv:setString(string.format(g_getStrById(1447), self._args.support.lv))
			self.nodes.Text_gift_lv:setString(string.format(g_getStrById(1448), self._args.support.sealcount))
			self.nodes.Text_skill_lv:setString(string.format(g_getStrById(1449), self._args.support.skilllv))
			self.nodes.Text_favour_lv:setString(string.format(g_getStrById(1450 ), self._args.support.refinelv))
		end
		-- self:showReddot()
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		-- self:showReddot()
	elseif msgid == msg_pb.MSGID_HEARTEN_LIST_RESP and reader.returncode == 0 then
		printLog(reader)
		-- self:initpetData()
		-- g_openDlgWithName("UISupportElf",nil,{data = self.spriteData,support = self._args.support,look = self._args.look})
	end
end

return UISupportMain 