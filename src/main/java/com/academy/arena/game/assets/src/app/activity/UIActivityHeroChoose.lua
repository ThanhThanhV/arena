local UIActivityHeroChoose = class("UIActivityHeroChoose",UIBase)

function UIActivityHeroChoose:onInit( ... )
	self.csbPath = "res/ccs/UIActivityHeroChoose.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.raceImgs = { 
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}
	self.heros = self._args.allHeros
	self.selectIndex = self._args.selectIndex
	self.Button_exchange = g_seekWidgetByName(self._root,"Button_exchange",handler(self,self.exchange))
	self:drawUI()
end

function UIActivityHeroChoose:drawUI()
    self.nodes.ListView_heros:stopAllActions()
    self.nodes.ListView_heros:removeAllChildren()
    self.items = {}
	for i,v in ipairs(self.heros) do
		local heroData = g_tab("TAB_Hero",v.condition[3])
		local heroData_s = g_tab("TAB_Hero",v.condition[1])
		local starMd = LocalData.getHeroBaseInfo(v.condition[3],heroData.InitialStar)
		local starMd_s = LocalData.getHeroBaseInfo(v.condition[1],heroData_s.InitialStar)
		local item = self.nodes.Panel_hero:clone()
		local Text_hero = g_seekWidgetByName(item,"Text_hero")
		local Image_small = g_seekWidgetByName(item,"Image_small")
		local Image_show = g_seekWidgetByName(item,"Image_show")
		local Image_big = g_seekWidgetByName(item,"Image_big")
		g_seekWidgetByName(Image_big,"Image_hero"):hide()
		local Image_hero = g_seekWidgetByName(Image_small,"Image_hero")
		local Image_hero_s = g_seekWidgetByName(Image_show,"Image_hero")
		Image_big:getVirtualRenderer():setState(1)
		Image_small:getVirtualRenderer():setState(1)
		Image_hero:getVirtualRenderer():setState(1)
		Image_hero_s:getVirtualRenderer():setState(1)
		item.Image_big = Image_big
		item.Image_small = Image_small
		item.Image_hero = Image_hero
		item.Image_hero_s = Image_hero_s
		Text_hero:setString(heroData.s_Name)
		g_loadTextureByCode(Image_hero,"res/icon/HeroRoundHead/heroroundhead_"..starMd.PictureID..".png",self)
		g_loadTextureByCode(Image_hero_s,"res/icon/HeroRoundHead/heroroundhead_"..starMd_s.PictureID..".png",self)
		self.nodes.ListView_heros:pushBackCustomItem(item)
		UIBase:addTouchEventListenerWithType(item,handler(self,self.selectHero))
		item.configid = v.condition[3]
		item.index = v.index
		table.insert(self.items,item)
	end
	self:selectHero(self.items[self.selectIndex])
end

function UIActivityHeroChoose:exchange(sender)
	if g_manager:find("UIActivityHeroChange") then
		g_manager:find("UIActivityHeroChange"):DrawSelectHero(self.selectIndex)
	end
	self:close()
end

function UIActivityHeroChoose:drawSourceHero(index)
	self.currHero = self.heros[index]
	self.currData = g_tab("TAB_Hero",self.currHero.condition[1])
	local RoleShapesID = LocalData.getHeroBaseInfo(self.currHero.condition[1], self.currData.InitialStar).RoleShapesID
	self.nodes.Panel_left_effect:stopAllActions()
	self.nodes.Panel_left_effect:removeAllChildren()
    local hero = GameEffect.createEffect(self,0,RoleShapesID,nil,nil,false)
    hero:setScale(0.5)
    hero:setAnimation(0,"holdon",true)
    hero:setPosition(self.nodes.Panel_left_effect:getContentSize().width/2,0)
    hero:addTo(self.nodes.Panel_left_effect)
    self.nodes.Image_leftfaction:loadTexture(self.raceImgs[self.currData.HeroRace],1)
    self.nodes.Text_left:setString(self.currData.s_Name)
    -- self.nodes.Text_tips:setString(g_getStrById())
end

function UIActivityHeroChoose:selectHero( sender )
	if self.selectIndex ~= sender.index then
		self.items[self.selectIndex].Image_big:getVirtualRenderer():setState(1)
		self.items[self.selectIndex].Image_small:getVirtualRenderer():setState(1)
		self.items[self.selectIndex].Image_hero:getVirtualRenderer():setState(1)
		self.items[self.selectIndex].Image_hero_s:getVirtualRenderer():setState(1)
	end
	self.selectIndex = sender.index
	sender.Image_big:getVirtualRenderer():setState(0)
	sender.Image_small:getVirtualRenderer():setState(0)
	sender.Image_hero:getVirtualRenderer():setState(0)
	sender.Image_hero_s:getVirtualRenderer():setState(0)
	self.nodes.Panel_right_effect:stopAllActions()
	self.nodes.Panel_right_effect:removeAllChildren()
	local currHeroData = g_tab("TAB_Hero",sender.configid)
	self.nodes.Panel_right_effect:removeAllChildren()
	local RoleShapesID = LocalData.getHeroBaseInfo(sender.configid, currHeroData.InitialStar).RoleShapesID
    local hero = GameEffect.createEffect(self,0,RoleShapesID,nil,nil,false)
    hero:setScale(0.5)
    hero:setAnimation(0,"holdon",true)
    hero:setPosition(self.nodes.Panel_right_effect:getContentSize().width/2,0)
    hero:addTo(self.nodes.Panel_right_effect)
    self.nodes.Image_rightfaction:loadTexture(self.raceImgs[currHeroData.HeroRace],1)
    self.nodes.Text_right:setString(currHeroData.s_Name)
    self:drawSourceHero(sender.index)
    self.rich_Text_tips = self.rich_Text_tips or g_createRichLabelByCopy(self.nodes.Text_tips,"",OUTLINE_FLAG)
    self.rich_Text_tips:setString(string.format(g_getStrById(4388),currHeroData.s_Name,self.currData.s_Name))
end

return UIActivityHeroChoose