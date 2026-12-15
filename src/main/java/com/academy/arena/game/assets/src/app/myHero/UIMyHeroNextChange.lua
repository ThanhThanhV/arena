local UIMyHeroNextChange = class("UIMyHeroNextChange",UIBase)

function UIMyHeroNextChange:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroNextChange.csb"
    self:createNode()
    self.hero = self._args.hero

    if self.hero.star < 19 then
    	self.nodes.Image_show_bg:loadTexture("ui_myheronextchange_1.png",1)
    	self.nodes.Image_2:loadTexture("ui_myheronextchange_3.png",1)
    else
    	self.nodes.Image_show_bg:loadTexture("ui_myheronextchange_2.png",1)
    	self.nodes.Image_2:loadTexture("ui_myheronextchange_4.png",1)
    end	
end
function UIMyHeroNextChange:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "end" then
    	self:close()
    end  
end
return UIMyHeroNextChange