local UIBulletin = class("UIBulletin",UIBase)

function UIBulletin:onInit()
    self.csbPath = "res/ccs/UIBulletin.csb"
    self:createNode()

    self.Panel_cut = g_seekWidgetByName(self._root,"Panel_cut")
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")

    self.Text_des = g_createRichLabelByCopy(self.Text_des,"",OUTLINE_FLAG,cc.c3b(19,19,19))
    
    self:hide()
end
function UIBulletin:playActions(str)
	self.strList = self.strList or {}
	table.insert(self.strList,str)
	-- dump(self.strList)
	if self.isHaveAction then
		return
	end
	self:beginRun()
end

function UIBulletin:update()
	if g_manager:find("UILoading") then
		self:hide()
		return
	end
	if g_manager:find("UILoginMain") then
		self:hide()
		return
	end
	if g_manager:find("UIFirstFight") then
		self:hide()
		return
	end

	if g_manager:find("UILoadingFirstFight") then
		self:hide()
		return
	end

	self:show()
end

function UIBulletin:beginRun()
	if not self.strList[1] then
		return
	end
	self._root:show()
	self.isHaveAction = true

	self.Text_des:setString(self.strList[1])
	self.Text_des:formatText()

	local speed = self.Panel_cut:getContentSize().width / 4

	local width = self.Text_des:getContentSize().width + self.Panel_cut:getContentSize().width

	local time = width/speed

	local moveAction = cc.MoveBy:create(time,cc.p(-width ,0))

	local call = cc.CallFunc:create(function ()
		self.Text_des:setPositionX(self.Panel_cut:getContentSize().width)
		table.remove(self.strList,1)
		-- dump(self.strList)
		if #self.strList > 0 then
			local delay = cc.DelayTime:create(1)
			local call2 = cc.CallFunc:create(function ()
				self.isHaveAction = false
				self:beginRun()
			end)
			local seq = cc.Sequence:create(delay,call2)
			self._root:runAction(seq)
		else
			self.isHaveAction = false
			self._root:hide()
		end
	end)

	local seq = cc.Sequence:create(moveAction,call)
	self.Text_des:runAction(seq)
end

return UIBulletin