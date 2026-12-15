local UIGuildSelectIcon = class("UIGuildSelectIcon",UIBase)

function UIGuildSelectIcon:onInit()
	self.csbPath = "res/ccs/UIGuildSelectIcon.csb"
	self:createNode()

	self.from_type = self._args[1] 
	self.parentUI = self._args[2]
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_close")
	g_seekWidgetByName(self._root,"Text_revise_badge_title")


	self.Image_icon_bg = g_seekWidgetByName(self._root,"Image_icon_bg"):hide()

	self.ListView_revise_badge_hero = g_seekWidgetByName(self._root,"ListView_revise_badge_hero")
	self.icon = 0

	local num = 4
	local boder = 0
	local layout = nil
	for i=1,16 do
		local cell = self.Image_icon_bg:clone():show()
		local Image_icon = g_seekWidgetByName(cell,"Image_icon")
		g_loadTextureByCode(Image_icon,"res/icon/UIGuild/guild_head_icon_".. (i-1) .. ".png",self)
		if boder == 0 then
			boder = (self.ListView_revise_badge_hero:getContentSize().width - num*cell:getContentSize().width) / (num - 1)
		end
		if i % num  == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_revise_badge_hero:getContentSize().width,cell:getContentSize().height)
		end

		local index = i%num
		if i % num == 0 then
			index = num
		end
    	cell:setPosition((index-1)*(cell:getContentSize().width+ boder) +cell:getContentSize().width/2 ,cell:getContentSize().height/2)
		layout:addChild(cell)
		if not layout:getParent() then
			self.ListView_revise_badge_hero:pushBackCustomItem(layout)
		end
		cell.icon = i -1
		UIBase:addTouchEventListenerWithType(cell,handler(self,self.selectIcon))
	end
end

function UIGuildSelectIcon:sureChangeIcon()
	local reader = faction_pb.MSG_FACTION_ICON_REQ()
	reader.icon = self.icon
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_ICON_REQ,reader)
	self:close()
end

function UIGuildSelectIcon:selectIcon(sender)
	self.icon = sender.icon
	if self.from_type == 1 then
		self.parentUI:setGuildIcon(sender.icon)
		self:close()
	else
		g_openDlgWithName("UISureAgainCommon"):setData(g_getStrById(479),handler(self,self.sureChangeIcon))
	end
end

return UIGuildSelectIcon