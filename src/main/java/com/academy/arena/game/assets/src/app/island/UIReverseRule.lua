local UIReverseRule = class('UIReverseRule', UIBase)

function UIReverseRule:onInit()
	self.csbPath = 'res/ccs/UIReverseRule.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_73.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Bosslevel = g_tab('TAB_BossLevel', self._args.bossindex)
	self.nodes.Text_title:setString(g_tab('TAB_Monster', self.Bosslevel.u_Monster[1][1], 's_Name'))
	local Text_des = self.nodes.Text_des:clone()
	local Rellen, ZHlen, ENlen = g_strRellen(self.Bosslevel.s_Des)
	local Gmatch = 0
	for word in string.gmatch(self.Bosslevel.s_Des, "\n") do 
		Gmatch = Gmatch + 1
	end
	Text_des:setString(self.Bosslevel.s_Des)
	Text_des:setPosition(cc.p(0, 0))
	Text_des:setContentSize(Text_des:getContentSize().width, (Gmatch + 1 + (ZHlen + ENlen / 2) * self.nodes.Text_des:getFontSize() / Text_des:getContentSize().width) * self.nodes.Text_des:getFontSize())
	self.nodes.ListView_des:addChild(Text_des)
end

return UIReverseRule