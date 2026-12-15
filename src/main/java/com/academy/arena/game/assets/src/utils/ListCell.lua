local ListCell = class("ListCell",function ()
	return ccui.Layout:create()
end)


function ListCell:ctor(item,data,i,index,updateFunc,touchFunc)
	self.itemCopy = item
	self.index = i
	self.data = data
	self.updateFunc = updateFunc
	self.touchFunc = touchFunc
	self.isSelected = false
	-- self.isAddtouch = false
	self:setContentSize(item:getContentSize())
	if self.index < index then
		self:onInit()
	end
end


function ListCell:onInit()
	self.root = self.itemCopy:clone():show()
	self.root:setPosition(0,0)
	-- self.root:setAnchorPoint(0.5,0.5)
	self:addChild(self.root)
	self.root.cell = self
	if self.updateFunc then
		self.updateFunc(self)
	end
	if self.touchFunc then
		UIBase:addTouchEventListenerWithType(self.root,self.touchFunc)
	end
end

function ListCell:reload()
	if not self.root then
		self.root = self.itemCopy:clone():show()
		self.root.cell = self
		self.root:setPosition(0,0)
		self:addChild(self.root)
		if self.updateFunc then
			self.updateFunc(self)
		end
		-- if not self.isAddtouch then
		-- 	self.isAddtouch = true
		if self.touchFunc then
			UIBase:addTouchEventListenerWithType(self.root,self.touchFunc)
		end
	end
end


function ListCell:unload()
	if self.root then
		if self.Image_selected then
			self.Image_selected = nil
		end
		self.root:removeAllChildren()
		self.root:removeFromParent()
		self.root = nil
	end
end

return ListCell