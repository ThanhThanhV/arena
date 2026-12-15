local UIMyHeroBag = class("UIMyHeroBag",UIBase)

function UIMyHeroBag:onInit()
	self.csbPath = "res/ccs/UIMyHeroBag.csb"
	self:createNode()
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
    }
    self:drawlist()
end

function UIMyHeroBag:drawlist()
	table.sort( HeroCache.heroInfo, function(a, b) 
		return g_sort_table_min(a,b,{"fight","star"})
	end)
	for i=1,5 do
		local data = HeroCache.heroInfo[i]
		local Image_card_bg = g_seekWidgetByName(self.nodes.Panel_root1, 'Image_card_bg_'..i)
		local Panel_hero = g_seekWidgetByName(Image_card_bg, 'Panel_hero')
		if data then
			Panel_hero:show()
			local Image_icon = g_seekWidgetByName(Panel_hero, 'Image_icon')
			local Image_race_type = g_seekWidgetByName(Panel_hero, 'Image_race_type')
			local Text_lv = g_seekWidgetByName(Panel_hero, 'Text_lv')
			local Panel_star = g_seekWidgetByName(Panel_hero, 'Panel_star')
			local Panel_star_high = g_seekWidgetByName(Panel_hero, 'Panel_star_high')
			local Text_aptitude = g_seekWidgetByName(Panel_hero, 'Text_aptitude')
			local Text_star_lv = g_seekWidgetByName(Panel_hero, 'Text_star_lv')
			local Image_line = g_seekWidgetByName(Panel_hero, 'Image_line'):hide()
			local localData = g_tab("TAB_Hero",data.configid)
			local baseInfo = LocalData.getHeroBaseInfo(data.configid,data.star)
			local Quality = baseInfo.Quality or 1
		    g_loadTextureByCode(Image_card_bg, 'res/icon/CallCard/quality_'..Quality..'.png')
		    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
		    Text_lv:setString(data.lv)
		    if data.star then
		        g_setStar(Panel_star,Panel_star_high,data.star)
		    else
		        Text_star_lv:setString("")
		        Panel_star_high:hide()
		    end
		    Text_aptitude:setString(g_getStrById(2918)..g_tab("TAB_Hero", data.configid, 'Quality'))
		    g_loadTextureByCode(Image_icon,"res/icon/HeroRewardHead/herorewardhead_"..baseInfo.Icon..".png",self)
		    local line = g_player.lineups[1][1]
			if table.indexOf(line.heroid,data.id) or data.id == line.relieferid then
				Image_line:show()
			end
			self:addTouchEventListenerWithType(Image_card_bg, function()
				g_openDlgWithName("UIMyHero",DlgManager._ui,{allDatas = HeroCache.heroInfo,heroData = data,selectRaceType = 6})
			end, nil, 1.0)
	   	else
	   		Panel_hero:hide()
	   		Image_card_bg:setTouchEnabled(false)
	   	end
	end
end

return UIMyHeroBag