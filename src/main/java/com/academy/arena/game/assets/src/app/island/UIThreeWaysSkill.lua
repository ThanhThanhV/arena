local UIThreeWaysSkill = class('UIThreeWaysSkill', UIBase)

function UIThreeWaysSkill:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysSkill.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.data = self._args.data
	for i,v in ipairs(self.data) do
		local skillData = g_tab("TAB_Skill",v)
		local Panel_skill = self.nodes.Panel_skill:clone()
		Panel_skill.data = skillData
		self:updateItem(Panel_skill)
		self.nodes.ListView_skill:pushBackCustomItem(Panel_skill)
	end
end

function UIThreeWaysSkill:updateItem(item)
	local data = item.data
	local Panel_icon = g_seekWidgetByName(item,"Panel_icon")
	local Text_skill_name = g_seekWidgetByName(item,"Text_skill_name")
	local Text_skill_des = g_seekWidgetByName(item,"Text_skill_des"):clone()
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local ListView_skill_des = g_seekWidgetByName(item,"ListView_skill_des")
	local skill = Skill:create({skillId = data.GroupID,lv = data.Level,isHide = true,isLock = 0,quality = data.Quality})
	Panel_icon:addChild(skill)
	Text_skill_name:setString(data.s_Name)
	Text_skill_des:setString(data.s_Describe)
	Text_skill_des:getVirtualRenderer():setMaxLineWidth(ListView_skill_des:getContentSize().width)
    Text_skill_des:ignoreContentAdaptWithSize(true)
    Text_skill_des:setContentSize(Text_skill_des:getContentSize().width,Text_skill_des:getContentSize().height   ) 
	ListView_skill_des:pushBackCustomItem(Text_skill_des)
end

return UIThreeWaysSkill	