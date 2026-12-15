local UIActivityNewHero = class("UIActivityNewHero",ActBase)


function UIActivityNewHero:uiInit()
	self.csbPath = "res/ccs/UIActivityNewHero.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UIActivityNewHero/activitynewhero_title_525101.png",self)
	g_loadTextureByCode(self.nodes.Image_earth,"res/icon/UIActivityNewHero/activitynewhero_name_525101.png",self)
end

return UIActivityNewHero