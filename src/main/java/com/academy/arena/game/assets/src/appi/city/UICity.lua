local UICity = class("UICity",UIBase)

function UICity:onInit()
	self.csbPath = "res/ccs/UICity.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_exped, handler(self, self.showexped))
	self:addTouchEventListenerWithType(self.nodes.Button_treasure, handler(self, self.showwar))
	self:addTouchEventListenerWithType(self.nodes.Button_chat, handler(self, self.showchat))
	self:addTouchEventListenerWithType(self.nodes.Button_mail, handler(self, self.showmail))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.showshop))
	self:addTouchEventListenerWithType(self.nodes.Button_forge, handler(self, self.showequip))
	self:addTouchEventListenerWithType(self.nodes.Button_left, handler(self, self.turniamge))
	self:addTouchEventListenerWithType(self.nodes.Button_right, handler(self, self.turniamge))
	self:addTouchEventListenerWithType(self.nodes.Image_beauty, handler(self, self.changeworlds))
	self.imageindex = 1000000001
	self.nodes.Panel_banner:setPositionX(0)
	self:changeworlds()
end

function UICity:changeworlds()
	local worlds = {
		g_getStrById(3308), 
		g_getStrById(3309), 
		g_getStrById(3310), 
		g_getStrById(3311), 
		g_getStrById(3312), 
		g_getStrById(3313)
	}
	self.nodes.Text_chat:setString(worlds[math.random(#worlds)])
end

function UICity:drawEffBattleIn()
end

function UICity:updateBtns()
end

function UICity:noticeAdvbuff()
end

function UICity:updateAllFuncOpenState()
end

function UICity:drawTask()
end

function UICity:turniamge(sender)
	if not self.ismoving then
		self.ismoving = true
		if self.imageindex % 2 == 1 then
			if sender == self.nodes.Button_left then
				self.nodes.Panel_banner_0:setPositionX(self.nodes.Panel_banner_0:getContentSize().width)
			else
				self.nodes.Panel_banner_0:setPositionX(-self.nodes.Panel_banner_0:getContentSize().width)
			end
		else
			if sender == self.nodes.Button_left then
				self.nodes.Panel_banner:setPositionX(self.nodes.Panel_banner:getContentSize().width)
			else
				self.nodes.Panel_banner:setPositionX(-self.nodes.Panel_banner:getContentSize().width)
			end
		end
		local createaction = function(nodes, sacel)
			for i,node in ipairs(nodes) do
				node:runAction(cc.Sequence:create(
					cc.MoveBy:create(0.3, cc.p(node:getContentSize().width * sacel, 0)),
					cc.CallFunc:create(function ()
						if i == 2 then
							self.ismoving = nil
						end
					end)
				))
			end
		end
		if sender == self.nodes.Button_left then
			self.imageindex = self.imageindex - 1
			createaction({self.nodes.Panel_banner, self.nodes.Panel_banner_0}, -1)
		else
			self.imageindex = self.imageindex + 1
			createaction({self.nodes.Panel_banner, self.nodes.Panel_banner_0}, 1)
		end
	end
end

function UICity:showexped()
	g_openUIBySouceType(165)
end

function UICity:showwar()
	g_openUIBySouceType(124)
end

function UICity:showchat()
	g_openUIBySouceType(74)
end

function UICity:showmail()
	g_openUIBySouceType(34)
end

function UICity:showshop()
	g_openUIBySouceType(20)
end

function UICity:showequip()
	g_openUIBySouceType(9)
end

return UICity