local UIActivityHunterUp = class("UIActivityHunterUp",UIBase)

function UIActivityHunterUp:onInit()
	self.csbPath = "res/ccs/UIActivityHunterUp.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.oldHunterLv = self._args.oldHunterLv or 1
	self.Image_level_old = g_seekWidgetByName(self._root,"Image_level_1")
	self.Text_level_old = g_seekWidgetByName(self.Image_level_old,"Text_level")
	self.Image_level_new = g_seekWidgetByName(self._root,"Image_level_2")
	self.Text_level_new = g_seekWidgetByName(self.Image_level_new,"Text_level")
	self.Image_level_1 = g_seekWidgetByName(self._root,"Image_level_1")
	self.Image_level_2 = g_seekWidgetByName(self._root,"Image_level_2")
	self:drawUI()
end

function UIActivityHunterUp:drawUI()
	local effect  = GameEffect.createEffect(self,4,231,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_win_effect)
	effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	self.nodes.Text_des:setString(g_getStrById(3915))
	if g_player.brave_badge < 11 then
		g_loadTextureByCode(self.Image_level_2,"res/icon/UIActivityHunter/activityhunter_1.png",self)
	elseif g_player.brave_badge < 21 then
		g_loadTextureByCode(self.Image_level_2,"res/icon/UIActivityHunter/activityhunter_2.png",self)
	else
		g_loadTextureByCode(self.Image_level_2,"res/icon/UIActivityHunter/activityhunter_3.png",self)
		if g_player.brave_badge > 30 then
			g_loadTextureByCode(self.Image_level_2,"res/icon/UIActivityHunter/activityhunter_4.png",self)
		end
	end

	if g_player.brave_badge - 1 < 11 then
		g_loadTextureByCode(self.Image_level_1,"res/icon/UIActivityHunter/activityhunter_1.png",self)
	elseif g_player.brave_badge - 1 < 21 then
		g_loadTextureByCode(self.Image_level_1,"res/icon/UIActivityHunter/activityhunter_2.png",self)
	else
		g_loadTextureByCode(self.Image_level_1,"res/icon/UIActivityHunter/activityhunter_3.png",self)
		if g_player.brave_badge - 1 > 30 then
			g_loadTextureByCode(self.Image_level_1,"res/icon/UIActivityHunter/activityhunter_4.png",self)
		end
	end
	local HunterInfo = g_tab("TAB_MainQuest",g_player.brave_badge - 1)
	self.Text_level_old:setString(HunterInfo.s_Title)
	self.Text_level_new:setString(g_tab("TAB_MainQuest",g_player.brave_badge,"s_Title"))
	local award = {}
	award.configid = HunterInfo.u_LvupReward[1]
	award.count = HunterInfo.u_LvupReward[2]
	local data = {}
	table.insert(data,award)
	g_centerDrawAward(data, self.nodes.ListView_reward, self.nodes.Panel_goods)
end

function UIActivityHunterUp:onExit()
	local UIActivityHunter = g_manager:find("UIActivityHunter")
	if UIActivityHunter then
		UIActivityHunter:drawUI()
	end
end
return UIActivityHunterUp