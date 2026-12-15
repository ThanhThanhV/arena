local UIBuff = class('UIBuff', UIBase)

function UIBuff:onInit()
	self.csbPath = 'res/ccs/UIBuff.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_lock, handler(self, self.block))
	self.battleData = self._args.battleData
	self._type = self.battleData._type
	self.isLock = false
	self.nodes.Text_def_camp:setString(self._args.leftName)
	self.nodes.Text_atk_camp:setString(self._args.rightName)
	self:updateAction(self._args.roundIndex, self._args.fireIndex, self._args.actionIndex)
end

function UIBuff:block()
	self.isLock = not self.isLock
	if self.isLock then
		self.nodes.Button_lock:loadTextureNormal(g_getdecode('common_187.png'), 1)
		self.nodes.Button_lock:loadTexturePressed(g_getdecode('common_187.png'), 1)
	else
		self.nodes.Button_lock:loadTextureNormal(g_getdecode('common_260.png'), 1)
		self.nodes.Button_lock:loadTexturePressed(g_getdecode('common_260.png'), 1)
	end

end

--无尽试炼切战斗
function UIBuff:changeBattle(battleData, leftName, rightName, roundIndex, fireIndex, actionIndex)
	self.initEntiyInfo = nil
	self.nodes.ListView_my:removeAllChildren()
	self.nodes.ListView_other:removeAllChildren()
	self.runtoRoundAction = nil
	self.initRoundAction = nil
	self.battleData = battleData
	self.nodes.Text_def_camp:setString(leftName)
	self.nodes.Text_atk_camp:setString(rightName)
	self:updateAction(roundIndex, fireIndex, actionIndex)
end

function UIBuff:updateAction(roundIndex, fireIndex, actionIndex)
	if self.isLock then
		return
	end
	self.roundIndex 	= roundIndex
	self.fireIndex 		= fireIndex
	self.actionIndex 	= actionIndex
	-- 初始化参战列表
	if not self.initEntiyInfo then
		self.initEntiyInfo = {}
		local atkwarrior = table.clone(self.battleData.atk.warrior)
		table.sort(atkwarrior, function(a, b)
			if a.wtype ~= b.wtype then
				return a.wtype < b.wtype
			end
		end)
		for i,v in ipairs(atkwarrior) do
			if v.position > 0 or v.wtype == 5 then
				local Panel_item_left = self.nodes.Panel_item_left:clone()
				local Panel_head = g_seekWidgetByName(Panel_item_left, 'Panel_head')
				local ListView_buff = g_seekWidgetByName(Panel_item_left, 'ListView_buff')
				local Item = G_ItemAll:icon({configid = v.configid, netData = v})
				Panel_head.item = Item
				Panel_head:addChild(Item)
				Panel_item_left.costerid = v.id
				ListView_buff.costerid = v.id
				self.initEntiyInfo[v.id] = Panel_item_left
				self.nodes.ListView_my:pushBackCustomItem(Panel_item_left)
				self:addTouchEventListenerWithType(ListView_buff, handler(self, self.showBuffShow))
			end
		end
		local defwarrior = table.clone(self.battleData.def.warrior)
		table.sort(defwarrior, function(a, b)
			if a.wtype ~= b.wtype then
				return a.wtype < b.wtype
			end
		end)
		for i,v in ipairs(defwarrior) do
			if v.position > 0 or v.wtype == 5 then
				local Panel_item_right = self.nodes.Panel_item_right:clone()
				local Panel_head = g_seekWidgetByName(Panel_item_right, 'Panel_head')
				local ListView_buff = g_seekWidgetByName(Panel_item_right, 'ListView_buff')
				local item = nil
				if self._args._monsterInsts then
					local localData 
					if table.indexOf(FightCache.raceFightGround,self._type) then
						localData = table.clone(g_tab("TAB_MonsterEX",v.configid))
					elseif self._type == GameConst.FIGHT_TYPE_19000 then
						localData = table.clone(g_tab("TAB_MonsterEX",v.configid))
					elseif self._type == GameConst.FIGHT_TYPE_5006 then
						localData = table.clone(g_tab("TAB_MonsterEX",v.configid))
					else
						localData = table.clone(g_tab("TAB_Monster",v.configid))
					end
					v.star = localData.InitialStar
					item = G_ItemAll:icon({configid = v.configid, netData = v, tabdata = {localData = localData, _type = 2}})
				else
					item = G_ItemAll:icon({configid = v.configid, netData = v})
				end
				Panel_head.item = item
				Panel_head:addChild(item)
				Panel_item_right.costerid = v.id
				ListView_buff.costerid = v.id
				self.initEntiyInfo[v.id] = Panel_item_right
				self.nodes.ListView_other:pushBackCustomItem(Panel_item_right)
				self:addTouchEventListenerWithType(ListView_buff, handler(self, self.showBuffShow))
			end
		end
		if self.nodes.Text_atk_camp:getString() == '' then
			local localData = g_tab("TAB_Item",self.battleData.atk.warrior[1].configid)
		 	if localData and localData.ItemType == GameConst.IT_HERO_ITEM then
		        self.nodes.Text_atk_camp:setString(g_tab("TAB_Hero",localData.HeroID, 's_Name'))
		    end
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
			local Panel_item = self.initEntiyInfo[warrior.id]
			if Panel_item then
				local ListView_buff = g_seekWidgetByName(Panel_item, 'ListView_buff')
				local Image_arrow = g_seekWidgetByName(Panel_item, 'Image_arrow')
				local Panel_head = g_seekWidgetByName(Panel_item, 'Panel_head')
				if warrior.curr_hp <= 0 then
					Panel_head.item:showDead()
					self:refBuffItem({}, ListView_buff)
					Image_arrow:hide()
				else
					local buffnum = self:refBuffItem(warrior.buffer, ListView_buff)
					if buffnum > 4 then
						Image_arrow:show()
					else
						Image_arrow:hide()
					end
				end
				Panel_item.warrior = warrior
			end
		end
		-- 执行到动作
		-- print('[UIBuff]', 'roundIndex, fireindex, actionindex', roundIndex, fireIndex, actionIndex)
		if roundIndex == 1 and fireIndex == 1 and actionIndex == 1 then
		else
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
	end
	--初始显示
	if not self.initRoundAction then
		self.initRoundAction = true
		if roundIndex == 1 and fireIndex == 1 and actionIndex == 1 then
		else
			local Action = self:getActionBy(roundIndex, fireIndex, actionIndex)
			if Action then
				self:doneWarriorByActtion(Action)
				if g_manager:find('UIBuffShow') then
					g_manager:find('UIBuffShow'):updateAction(roundIndex, fireIndex, actionIndex)
				end
			end
		end
	else
		local Action = self:getActionBy(roundIndex, fireIndex, actionIndex)
		if Action then
			self:doneWarriorByActtion(Action)
			if g_manager:find('UIBuffShow') then
				g_manager:find('UIBuffShow'):updateAction(roundIndex, fireIndex, actionIndex)
			end
		end
	end
end

function UIBuff:doneWarriorByActtion(action)
	for i,Target in ipairs(action.target) do
		local Panel_item = self.initEntiyInfo[Target.id]
		if Panel_item then
			local ListView_buff = g_seekWidgetByName(Panel_item, 'ListView_buff')
			local Image_arrow = g_seekWidgetByName(Panel_item, 'Image_arrow')
			local Panel_head = g_seekWidgetByName(Panel_item, 'Panel_head')
			local warrior = Panel_item.warrior
			if warrior.curr_hp + Target.off_hp <= 0 then
				warrior.curr_hp = 0 --type_checkers.lua"]:88: Value out of range: -130926stack traceback
			else
				warrior.curr_hp = warrior.curr_hp + Target.off_hp
			end
			if warrior.curr_hp <= 0 then
				Panel_head.item:showDead()
				Image_arrow:hide()
				self:refBuffItem({}, ListView_buff)
			else
				Panel_head.item:hideDead()
				local buffnum = self:refBuffItem(Target.buffer, ListView_buff)
				if buffnum > 4 then
					Image_arrow:show()
				else
					Image_arrow:hide()
				end
			end
		end
	end
end

function UIBuff:refBuffItem(Buffer, ListView_buff)
	ListView_buff:removeAllItems()
	local buffnum = 0
	local bufflsit = {id = {}, num = {}}
	for i,buffer in ipairs(Buffer) do
		local buff = g_tab("TAB_Buffer", buffer.configid)
		if not table.indexOf(bufflsit.id, buff.EffectShow) then
			table.insert(bufflsit.id, buff.EffectShow)
			bufflsit.num[#bufflsit.id] = buffer.layers
			local BuffIcon = g_tab("TAB_Buffer",buffer.configid,"BuffIcon")
			local Flagshow = g_tab("TAB_Buffer",buffer.configid,"Flagshow")
			if Flagshow == 1 or Flagshow == 2 then
				if BuffIcon and BuffIcon ~= 0 then
					local Buff = self.nodes.Image_24:clone()
					local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png")
					if not frame then
						display.loadSpriteFrames("res/plist/buff.plist","res/plist/buff.png")
					end
					if not cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. BuffIcon .. ".png") then
					 	print("[UIBuff] 没有找到buffIcon图片 configid:", buffer.configid)
					else
						print('[UIBuff] Buff:loadTexture(', "buff_" .. BuffIcon .. ".png", ',1)')
						Buff:loadTexture("buff_" .. BuffIcon .. ".png",1)
						Buff.id = buff.EffectShow
						g_seekWidgetByName(Buff, 'Text_buff_num'):setString(bufflsit.num[#bufflsit.id])
						ListView_buff:pushBackCustomItem(Buff)
						buffnum = buffnum + 1
					end
				end
			end
		else
			local index = table.indexOf(bufflsit.id, buff.EffectShow)
			bufflsit.num[index] = bufflsit.num[index] + buffer.layers
			for i,item in ipairs(ListView_buff:getItems()) do
				if item.id == buff.EffectShow then
					g_seekWidgetByName(item, 'Text_buff_num'):setString(bufflsit.num[index])
					break
				end
			end
		end
	end
	ListView_buff:refreshView()
	return buffnum
end

function UIBuff:getActionBy(roundIndex, fireIndex, actionIndex)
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

function UIBuff:showBuffShow(sender)
	g_openDlgWithName('UIBuffShow', DlgManager._border, {costerid = sender.costerid, battleData = self.battleData, roundIndex = self.roundIndex, fireIndex = self.fireIndex, actionIndex = self.actionIndex})
end

return UIBuff