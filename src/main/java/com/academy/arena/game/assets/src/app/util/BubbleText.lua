--
-- Author: lxx
-- Date: 2019-03-22 14:57:28
--
local BubbleText = class("BubbleText", UIBase)

function BubbleText:ctor(...)
    self.csbPath = "res/ccs/BubbleText.csb"
	self:createNode()
	self._args = {...}
	self.des = self._args[2].des
	self.data = self._args[2].data
	self:updateBubbleText()
end

function BubbleText:updateBubbleText()
	self.Panel_up = g_seekWidgetByName(self._root, "Panel_up"):hide()
	self.Panel_down = g_seekWidgetByName(self._root, "Panel_down"):hide()
	self.Panel_left = g_seekWidgetByName(self._root, "Panel_left"):hide()
	self.Panel_right = g_seekWidgetByName(self._root, "Panel_right"):hide()

	local Direction = self.data.Direction
	if Direction == 1 then
		self.board = self.Panel_up
	elseif Direction == 2 then
		self.board = self.Panel_down
	elseif Direction == 3 then
		self.board = self.Panel_left
	elseif Direction == 4 then
		self.board = self.Panel_right
	end
	self.board:show()

	local Text_Event = g_seekWidgetByName(self.board, "Text_Event")
    Text_Event:setString(self.des)
end

return BubbleText