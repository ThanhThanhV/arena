local UIActivityArtifactSelect = class("UIActivityArtifactSelect",ActBase)

function UIActivityArtifactSelect:uiInit()
	self.csbPath = "res/ccs/UIActivityArtifactSelect.csb"
	self:createNode()
	self.dice = 0

	self.dices = {}
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.confirm))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	for i = 1,6 do
		self.dices[i] = g_seekWidgetByName(self._root,"Image_dice_"..i,handler(self,self.selectDice))
		g_seekWidgetByName(self.dices[i],"Image_select"):hide()
		self.dices[i].index = i
	-- 	-- 

	end

end

function UIActivityArtifactSelect:selectDice(sender)
	if self.selectItem then
		g_seekWidgetByName(self.selectItem,"Image_select"):hide()
	end	
	g_seekWidgetByName(sender,"Image_select"):show()
	self.selectItem = sender
	
	self.dice = sender.index

end

function UIActivityArtifactSelect:confirm()
	if	self.dice == 0 then
		return g_showTipsById(2408)
	end	
	g_manager:find("UIActivityArtifact"):redSpeet(self.dice)
	self:close()
end



return UIActivityArtifactSelect