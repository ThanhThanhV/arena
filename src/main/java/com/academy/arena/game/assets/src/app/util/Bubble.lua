--
-- Author: lxx
-- Date: 2019-03-22 14:57:17
--
local Bubble = class("Bubble", UIBase)

function Bubble:ctor(...)
    self.csbPath = "res/ccs/Bubble.csb"
	self:createNode()
	self._args = {...}
	self.des = self._args[2].des
	self.data = self._args[2].data

	for i=1,4 do
		local Panel_effect_guide = g_seekWidgetByName(self._root,"Panel_effect_guide"..i)
		local ef = g_playUIeffect(1064)
		ef:setPosition(Panel_effect_guide:getContentSize().width/2,Panel_effect_guide:getContentSize().height/2)
		ef:addTo(Panel_effect_guide)
	end

	self:updateBubble()
end

function Bubble:updateBubble()
	self.Panel_up = g_seekWidgetByName(self._root, "Panel_up"):hide()
	self.Panel_down = g_seekWidgetByName(self._root, "Panel_down"):hide()
	self.Panel_left = g_seekWidgetByName(self._root, "Panel_left"):hide()
	self.Panel_right = g_seekWidgetByName(self._root, "Panel_right"):hide()

	local Direction = self.data.Direction
	if Direction == 1 then
		self.board = self.Panel_up
		local move1 = cc.MoveBy:create(2,cc.p(0,8) )  
		local move2 = cc.MoveBy:create(1.5,cc.p(0,-8)) 
		local seq = cc.Sequence:create(move1,move2)
		self.board:runAction(cc.RepeatForever:create(seq))
	elseif Direction == 2 then
		self.board = self.Panel_down
		local move1 = cc.MoveBy:create(2,cc.p(0,8) )  
		local move2 = cc.MoveBy:create(1.5,cc.p(0,-8)) 
		local seq = cc.Sequence:create(move1,move2)
		self.board:runAction(cc.RepeatForever:create(seq))
	elseif Direction == 3 then
		self.board = self.Panel_left
		local move1 = cc.MoveBy:create(2,cc.p(8,0) )  
		local move2 = cc.MoveBy:create(1.5,cc.p(-8,0)) 
		local seq = cc.Sequence:create(move1,move2)
		self.board:runAction(cc.RepeatForever:create(seq))
	elseif Direction == 4 then
		self.board = self.Panel_right
		local move1 = cc.MoveBy:create(2,cc.p(8,0) )  
		local move2 = cc.MoveBy:create(1.5,cc.p(-8,0)) 
		local seq = cc.Sequence:create(move1,move2)
		self.board:runAction(cc.RepeatForever:create(seq))
	end
	self.board:show()

	local Text_Event = g_seekWidgetByName(self.board, "Text_Event")
    Text_Event:setString(self.des)
    local image = g_seekWidgetByName(self.board, "Image_Head")
    g_loadTextureByCode(image,string.format("res/icon/UITaskDialogue/task_bubble_%d.png", self.data.CallPicture),self)


end

function UIGuildMatch:runActionNode(node)
	
end

return Bubble