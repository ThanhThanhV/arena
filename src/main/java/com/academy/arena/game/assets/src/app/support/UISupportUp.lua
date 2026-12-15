 local UISupportUp = class('UISupportUp', UIBase)

function UISupportUp:onInit()
	self.csbPath = 'res/ccs/UISupportUp.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch , handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Panel_beauty , handler(self, self.closeUI))
	self.nodes.Text_name:setString(g_tab('TAB_Hearten', self._args.hearten.configid, 's_Name'))
	if self._args.activate then
		self.nodes.Image_up_bg:hide()
		self.nodes.Image_up_bg_max:show()
		self.nodes.Text_now_lv_max:setString(string.format(g_getStrById(361), self._args.hearten.lv))
		AudioUtils.stopEffect()
		for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
			if v.SceneType == 6 and v.HeartenID == self._args.hearten.configid then
				AudioUtils.playEffect(v.s_VoiceId, nil, true)
				self.nodes.Text_chat:setString(v.s_Voice)
				break
			end
		end
	else
		self.nodes.Image_up_bg:show()
		self.nodes.Image_up_bg_max:hide()
		self.nodes.Text_now_lv:setString(string.format(g_getStrById(361), self._args.curlv))
		self.nodes.Text_next_lv:setString(string.format(g_getStrById(361), self._args.nxtlv))
		self.voiceGroup = {}
		for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
			if v.SceneType == 2 and v.HeartenID == self._args.hearten.configid then
				table.insert(self.voiceGroup, v)
			end
		end
		self.voiceId = math.random(#self.voiceGroup)
		self.nodes.Text_chat:setString(self.voiceGroup[self.voiceId].s_Voice)
		AudioUtils.stopEffect()
		AudioUtils.playEffect(self.voiceGroup[self.voiceId].s_VoiceId, nil, true)
	end
	g_loadTextureByCode(self.nodes.Image_name, 'res/icon/Support/support_name_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	g_loadTextureByCode(self.nodes.Image_big_bg, 'res/images/support_main_'..g_tab('TAB_Hearten', self._args.hearten.configid, 'Icon')..'.png',self)
	
	local effect = GameEffect.createEffect(self,4, g_tab('TAB_Hearten', self._args.hearten.configid, 'EffcetId'), nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_beauty:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_beauty)

	local effect = GameEffect.createEffect(self,4, 122, nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_heart_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_heart_effect)
end

function UISupportUp:closeUI()
	if HeartenCache.heartennum == 0 then
		g_openDlgWithName('UISupportOpen', nil, {Sourceid = 41})
	end
	if self._args.activate then
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_LIST_REQ)
	end
	self:close()
end

return UISupportUp 