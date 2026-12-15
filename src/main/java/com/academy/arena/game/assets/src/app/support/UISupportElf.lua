local UISupportElf = class("UISupportElf",UIBase)

function UISupportElf:onInit()
	self.csbPath = 'res/ccs/UISupportElf.csb'
	self:createNode()
	self.data = self._args.data
	self.support = self._args.support
	g_seekWidgetByName(self._root,"Panel_touch", handler(self, self.close))
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.Text_level_num = g_seekWidgetByName(self._root,"Text_level_num")
	self.Text_next_level_num = g_seekWidgetByName(self._root,"Text_next_level_num")
	self.Text_skill_detail_des = g_seekWidgetByName(self._root,"Text_skill_detail_des")
	g_seekWidgetByName(self._root,"Button_up",handler(self,self.goupStar))
	-- self.configid = HeartenCache.hearten[self.data.configid].achivesprite
	self:drawUI()
end

function UISupportElf:drawUI()
	self.Text_name:setString(self.data.s_Name)
	dump(HeartenCache.spriteMaxLv(self.support.configid))
	g_loadTextureByCode(self.nodes.Image_pet,"res/icon/Support/support_big_pet_".. self.data.Draw ..".png")
	self.nodes.Text_max:hide()
	self.nodes.Text_tips:show()
	self.nodes.Button_up:show()
	if self.data.Star == 0 then
		self.nodes.Text_skill_des:setString(g_getStrById(3799))
		self.Text_level_num:setString(g_getStrById(3799))
		self.nodes.Text_tips:setString(g_getStrById(3793))
	else
		self.nodes.Text_tips:setString(g_getStrById(3794))
	end
	local star = self.data.Star
	if self._args.look then
		star = HeartenCache.spriteMaxLv(self.support.configid)
	end
	local GroupID = nil
	for i,v in ipairs(g_tabSrc("TAB_Skill")) do
		
		if self.data.Skill == v.id then
			GroupID = v.GroupID
		end
		if GroupID == v.GroupID and star == v.Level then
			self.nodes.Text_skill_des:setString(v.s_Describe)
			self.Text_level_num:setString(v.Level)
		end
		if GroupID == v.GroupID and  math.min( star + 1,v.Level)  == v.Level then
			self.nodes.Text_skill_des_0:setString(v.s_Describe)
			self.nodes.Text_next_level_num:setString(v.Level)
		end
	end
	if HeartenCache.spriteMaxLv(self.support.configid) == star then
		self.nodes.Text_tips:hide()
		self.nodes.Button_up:hide()
		self.nodes.Text_max:show()
		self.nodes.Text_skill_des_0:setString(g_getStrById(3801))
		self.nodes.Text_next_level_num:setString(g_getStrById(3801))
	end
end

function UISupportElf:goupStar()
	if g_manager:find("UISupportMain") then
		g_manager:find("UISupportMain"):close()
	end
	g_openDlgWithName("UISupport",nil):showSupportPanel(g_manager:find("UISupport").nodes.Button_equip)
	self:close()
end

return UISupportElf