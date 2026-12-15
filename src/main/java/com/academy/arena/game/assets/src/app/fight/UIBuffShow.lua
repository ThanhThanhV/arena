local UIBuffShow = class('UIBuffShow', UIBase)

function UIBuffShow:onInit()
	self.csbPath = 'res/ccs/UIBuffShow.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.btns = {self.nodes.Button_treatment, self.nodes.Button_now, self.nodes.Button_now_0}
	for i,v in ipairs(self.btns) do
		self:addTouchEventListenerWithType(v, handler(self, self.touchTypeHandler))
	end
	self.costerid = self._args.costerid
	self.battleData = self._args.battleData
	self:updateAction(self._args.roundIndex, self._args.fireIndex, self._args.actionIndex)
	self:touchTypeHandler(self.btns[1])
end

function UIBuffShow:updateAction(roundIndex, fireIndex, actionIndex)
	-- 初始化参战列表
	if not self.initEntiyInfo then
		self.initEntiyInfo = {}
		for i,v in ipairs(self.battleData.atk.warrior) do
			self.initEntiyInfo[v.id] = {}
		end
		for i,v in ipairs(self.battleData.def.warrior) do
			self.initEntiyInfo[v.id] = {}
		end
	end
	-- 初始化到回合,动作
	if not self.runtoRoundAction then
		self.runtoRoundAction = true
		local Round = {}
		for i,v in ipairs(self.battleData.round) do
			if v.round == roundIndex then
				Round = v
				break
			end
		end
		-- 执行到回合
		for i,warrior in ipairs(Round.warrior) do
			self.initEntiyInfo[warrior.id].buffer = warrior.buffer
		end
		-- 执行到动作
		local Actindex = 0
		local Fireindex = 1
		for i,action in ipairs(Round.action) do
			if Fireindex ~= action.fireindex then
				Actindex = 1
				Fireindex = action.fireindex
			else
				Actindex = Actindex + 1
			end
			if Fireindex == fireIndex and Actindex == actionIndex then
				break
			else
				self:doneWarriorByActtion(action)
			end
		end
	end
	local Action = self:getActionBy(roundIndex, fireIndex, actionIndex)
	if Action then
		self:doneWarriorByActtion(Action)
	end
	self:drawBuffList()
end

function UIBuffShow:doneWarriorByActtion(action)
	for i,Target in ipairs(action.target) do
		self.initEntiyInfo[Target.id] = Target.buffer
	end
end

function UIBuffShow:getActionBy(roundIndex, fireIndex, actionIndex)
	for i,v in ipairs(self.battleData.round) do
		if v.round == roundIndex then
			local actindex = 1
			for k,l in ipairs(v.action) do
				if l.fireindex == fireIndex then
					if actindex == actionIndex then
						return l
					end
					actindex = actindex + 1
				end
			end
		end
	end
end

function UIBuffShow:touchTypeHandler(sender)
	self:updatePageBtns(sender)
	self.typeidx = table.indexOf(self.btns, sender)
	self:drawBuffList()
end

function UIBuffShow:drawBuffList()
	local buffer = self.initEntiyInfo[self.costerid]
	local Buffer = {}
	for i,v in ipairs(buffer) do
		local buff = g_tab("TAB_Buffer", v.configid)
		if self.typeidx == 1 then
			if buff.Flagshow == 1 or buff.Flagshow == 2 then
				table.insert(Buffer, v)
			end
		elseif self.typeidx == 2 then
			if buff.Flagshow == 1 then
				table.insert(Buffer, v)
			end
		elseif self.typeidx == 3 then
			if buff.Flagshow == 2 then
				table.insert(Buffer, v)
			end
		end
	end
	self.nodes.ListView_atk:removeAllItems()
	local bufflsit = {id = {}, num = {}}
	for i,v in ipairs(Buffer) do
		local buff = g_tab("TAB_Buffer", v.configid)
		if not table.indexOf(bufflsit.id, buff.EffectShow) then
			table.insert(bufflsit.id, buff.EffectShow)
			bufflsit.num[#bufflsit.id] = v.layers
			local BuffIcon = buff.BuffIcon
			local Flagshow = buff.Flagshow
			local Panel_item_left = self.nodes.Panel_item_left:clone()
			local Image_buff_icon = g_seekWidgetByName(Panel_item_left, 'Image_buff_icon')
			if Flagshow == 1 or Flagshow == 2 then
				if BuffIcon and BuffIcon ~= 0 then
					local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png")
					if not frame then
						display.loadSpriteFrames("res/plist/buff.plist","res/plist/buff.png")
					end
					if not cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png") then
						print("[UIBuff] 没有找到buffIcon图片 configid:", buffer.configid)
					else
						local effectShow = g_tab('TAB_EffectShow', buff.EffectShow)
						Image_buff_icon:loadTexture("buff_" .. BuffIcon .. ".png",1)
						local Text_buff_name = g_seekWidgetByName(Panel_item_left, 'Text_buff_name')
						Text_buff_name:setString(effectShow.s_EffectName..'x'..bufflsit.num[#bufflsit.id])
						local Text_buff_des = g_seekWidgetByName(Panel_item_left, 'Text_buff_des')
						Text_buff_des:setString(effectShow.s_Describe)
						Panel_item_left.id = buff.EffectShow
						self.nodes.ListView_atk:pushBackCustomItem(Panel_item_left)
					end
				end
			end
		else
			local index = table.indexOf(bufflsit.id, buff.EffectShow)
			bufflsit.num[index] = bufflsit.num[index] + v.layers
			for i,item in ipairs(self.nodes.ListView_atk:getItems()) do
				if item.id == buff.EffectShow then
					local effectShow = g_tab('TAB_EffectShow', buff.EffectShow)
					local Text_buff_name = g_seekWidgetByName(item, 'Text_buff_name')
					Text_buff_name:setString(effectShow.s_EffectName..'x'..bufflsit.num[index])
					break
				end
			end
		end
	end
end

function UIBuffShow:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

return UIBuffShow