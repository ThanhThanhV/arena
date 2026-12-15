local UISupportOpen = class('UISupportOpen', UIBase)

function UISupportOpen:onInit()
	self.csbPath = 'res/ccs/UISupportOpen.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.startLearn))
	local Source = g_tab('TAB_Source', self._args.Sourceid)
	self.nodes.Text_name:setString(Source.s_Name)
	self.nodes.Text_tip:setString(Source.s_Describe)
	g_loadTextureByCode(self.nodes.Image_support, 'res/icon/UIOpenSystemBig/open_systembig_icon_'..Source.Icon..'.png',self)

	NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_INFO_REQ) -- 机甲
end

function UISupportOpen:startLearn()
	if self._args.Sourceid == 113 then
		local uiline = g_manager:findMore("UILine",0)
		if not uiline then
			for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
				uiline = g_manager:findMore("UILine",v.FightType)
				if uiline then
					break
				end
			end
		end
		if uiline then
			self.nodes.Text_tip:hide()
			self.nodes.Panel_support:runAction(
				cc.Spawn:create(
					cc.FadeOut:create(0.3),
					cc.Sequence:create(
						cc.MoveTo:create(0.3, cc.p(uiline:getHelpLocationPos())),
						cc.CallFunc:create(function ()
							self:close()
							uiline:initReliefer()
						end)
					)
				)
			)
		else
			self:close()
		end
	else
		self:close()
	end
	g_checkNeedGuildTask()
end

return UISupportOpen