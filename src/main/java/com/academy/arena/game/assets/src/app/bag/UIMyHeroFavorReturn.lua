local UIMyHeroFavorReturn = class("UIMyHeroFavorReturn",UIBase)


function UIMyHeroFavorReturn:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorReturn.csb"
	self:createNode()

	self.configid = self._args.configid
	self.award = self._args.award

	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_lvup_effect = g_seekWidgetByName(self._root,"Panel_lvup_effect")
	self.Text_hero = g_seekWidgetByName(self._root,"Text_hero")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Text_hero:setString(g_tab("TAB_Hero",self.configid,"s_Name"))
	self.Text_hero_chat = g_seekWidgetByName(self._root,"Text_hero_chat")
	local nitem = G_ItemAll:icon({configid = self.configid})
	self.Panel_hero:addChild(nitem)
	local u_Receive = g_tab("TAB_HeroFavorGift",self.configid,"u_Send")
	local receive = u_Receive[math.random(1,#u_Receive)]
	self.Text_hero_chat:setString(g_getStrById(receive))
	local effect = GameEffect.createEffect(self,4,218,nil,nil,false)
	effect:setPosition(self.Panel_lvup_effect:getContentSize().width/2,self.Panel_lvup_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.Panel_lvup_effect)
	
	self.ListView_att_up = g_seekWidgetByName(self._root,"ListView_att_up")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	print('------configid-----',self.award.configid)
	local nitem = G_ItemAll:icon({configid = self.award[1].configid,netData = {count = self.award[1].count}})
	print('nitem',nitem)
	self.ListView_att_up:addChild(nitem)

end

function UIMyHeroFavorReturn:onExit( ... )
	if g_manager:find("UIMyHeroFavorGift") then
		g_manager:find("UIMyHeroFavorGift"):needShowUpUI()
	end
end

return UIMyHeroFavorReturn