local UIMyHeroFavorGiftUp = class("UIMyHeroFavorGiftUp",UIBase)


function UIMyHeroFavorGiftUp:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorGiftUp.csb"
	self:createNode()

	self.oldinfo = self._args.oldfavour
	self.newinfo = self._args.newfavour

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	

	self.Text_lvup_now = g_seekWidgetByName(self._root,"Text_lvup_now")
	self.Text_lvup_next = g_seekWidgetByName(self._root,"Text_lvup_next")

	self.Text_hero_tips = g_seekWidgetByName(self._root,"Text_hero_tips")
	self.Text_favor_up = g_seekWidgetByName(self._root,"Text_favor_up")
	self.Text_favor_level = g_seekWidgetByName(self._root,"Text_favor_level")
	self.Text_new_chat = g_seekWidgetByName(self._root,"Text_new_chat")
	self.Text_new_reward = g_seekWidgetByName(self._root,"Text_new_reward")

	self.ListView_att_up = g_seekWidgetByName(self._root,"ListView_att_up")

	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")

	self.Panel_lvup_effect = g_seekWidgetByName(self._root,"Panel_lvup_effect")

	local effect = GameEffect.createEffect(self,4,215,nil,nil,false)
	effect:setPosition(self.Panel_lvup_effect:getContentSize().width/2,self.Panel_lvup_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.Panel_lvup_effect)
	self.Text_lvup_now:setString("Lv "..self.oldinfo.favorabilitylv)
	self.Text_lvup_next:setString("Lv "..self.newinfo.favorabilitylv)

	self.Text_hero_tips:setString(string.format(g_getStrById(3679),g_tab("TAB_Hero",self.newinfo.configid,"s_Name")))
	self.Text_favor_level:setString(g_tab("TAB_HeroFavorLv",self.newinfo.favorabilitylv,"s_Desc"))
	self.Text_new_chat:setString(string.format(g_getStrById(3702),self.newinfo.favorabilitylv))
	self.Text_new_reward:setString(string.format(g_getStrById(3681),self.newinfo.favorabilitylv))


	local DropID = g_tab("TAB_HeroFavorLv",self.newinfo.favorabilitylv,"DropID")
	local dropInfo = g_getRewardByDropId(DropID)[1]
	
	local nitem = G_ItemAll:icon(dropInfo)
	self.Panel_item:addChild(nitem)


end

return UIMyHeroFavorGiftUp