local UISupportFinish = class('UISupportFinish', UIBase)

function UISupportFinish:onInit()
	self.csbPath = 'res/ccs/UISupportFinish.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self.nodes.Panel_send:hide()
	self.nodes.Button_review:hide()
	self.stortlist = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenStory')) do
		if v.StoryGroup == self._args.StoryGroup then 
			table.insert(self.stortlist, v)
		end
	end
	self.stepindex = 1
	self:playStory()
	self.nodes.Button_auto:hide()
	self:addTouchEventListenerWithType(self.nodes.Button_auto, handler(self, self.autoPlay))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.playStory))
	if self._args.supportimp then
		self.nodes.Image_7:hide()
	end
end

function UISupportFinish:playStory()
	-- print('self.stepindex, #self.stortlist :', self.stepindex , #self.stortlist, self._args.StoryGroup)
	AudioUtils.stopEffect()
	if self.stepindex > #self.stortlist then
		self._autoPlay = false
		HeartenCache.operaProgress[self._args.StoryGroup] = 1
		GameUserDefault.setString('supportprogress_'..g_player.id, tableToStr(HeartenCache.operaProgress)) 
		if self._args.StoryGroup == 0 then --邂逅
			local inHearten = HeartenCache.crtInitHearten()
            inHearten.configid = 101
            g_openDlgWithName('UISupportLvUp', nil, {hearten = inHearten, activate = true})
			NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_OPEN_REQ)
		elseif self._args.supportimp then
			if self._args.callfunc then
				self._args.callfunc()
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_MOLEST_REQ)
		else
			g_openDlgWithName('UISupportPlotMain', DlgManager._ui, {heartennum = self._args.heartennum})
		end 
		self:delayFunc(function ()
			self:close()
		end)
	else
		self.story = self.stortlist[self.stepindex]
		g_loadTextureByCode(self.nodes.Image_7, 'res/images/UISupportFinish/supportfinish_bg_'..self.story.Background..'.png',self)
		if self.story.s_Sound and self.story.s_Sound ~= '' and self.story.s_Sound ~= "no" then
			AudioUtils.playEffect(self.story.s_Sound)
		end
		if self.story.Type == 2 then
			self._autoPlay = false
			self.nodes.Text_next:setString(g_getStrById(1385))
			g_seekWidgetByName(self.nodes.Button_select_1, 'Text_select'):setString(self.story.s_Des1)
			g_seekWidgetByName(self.nodes.Button_select_2, 'Text_select'):setString(self.story.s_Des2)
			self.nodes.Panel_select:show()
			self.nodes.Panel_touch:setTouchEnabled(false)
			self:addTouchEventListenerWithType(self.nodes.Button_select_1, handler(self, self.playStory))
			self:addTouchEventListenerWithType(self.nodes.Button_select_2, handler(self, self.playStory))
			self.nodes.Panel_plot:hide()
		else
			self.nodes.Panel_touch:setTouchEnabled(true)
			if self.story.s_RoleName == '0' then
				self.nodes.Text_guide_name:setString('')
			else
				self.nodes.Text_guide_name:setString(self.story.s_RoleName)
			end
			self.nodes.Text_guide_des:setString(self.story.s_Des1)
			if self.story.RoleDrawing == 0 then
				self.nodes.Image_pic:hide()
				self.nodes.Image_pic_my:hide()
			else
				if self.story.RoleDrawing == 1 then
					self.nodes.Image_pic:show()
					self.nodes.Image_pic_my:hide()
					g_loadTextureByCode(self.nodes.Image_pic, 'res/icon/Support/support_daily_1.png',self)
				elseif self.story.RoleDrawing == 3 then
					self.nodes.Image_pic:show()
					self.nodes.Image_pic_my:hide()
					g_loadTextureByCode(self.nodes.Image_pic, 'res/icon/Support/support_npc_1.png',self)
				else
					self.nodes.Image_pic:hide()
					self.nodes.Image_pic_my:show()
					if g_player.gender == 1 then --1男 2女
						g_loadTextureByCode(self.nodes.Image_pic_my, 'res/icon/Support/support_boy.png',self)
					else
						g_loadTextureByCode(self.nodes.Image_pic_my, 'res/icon/Support/support_girl.png',self)
					end
				end
				
			end
			self.nodes.Panel_select:hide()
			self.nodes.Panel_plot:show ()
		end
		self.outplaytime = g_now_time() + self.story.AutoTime
		self.stepindex = self.stepindex + 1
	end
end

function UISupportFinish:autoPlay()
	self._autoPlay = true
	self.nodes.Text_next:setString(g_getStrById(1519))
	self.outplaytime = g_now_time() + self.story.AutoTime
end

function UISupportFinish:update()
	if self._autoPlay == true and self.outplaytime <= g_now_time() then
		self:playStory()
	end
end

return UISupportFinish