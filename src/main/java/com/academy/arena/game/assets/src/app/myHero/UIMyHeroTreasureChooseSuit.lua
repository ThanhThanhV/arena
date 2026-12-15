local UIMyHeroTreasureChooseSuit = class('UIMyHeroTreasureChooseSuit', UIBase)

function UIMyHeroTreasureChooseSuit:onInit()
	self.csbPath = 'res/ccs/UIMyHeroTreasureChooseSuit.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:drawList()
end

function UIMyHeroTreasureChooseSuit:drawList()
	self.nodes.ListView_plan:removeAllChildren()

	for i,v in ipairs(TreasureCache.schemelist) do
		local Panel_plan = self.nodes.Panel_plan:clone()
		local Text_suit_name_2 = g_seekWidgetByName(Panel_plan, 'Text_suit_name_2')
		if string.find(FAXINGNAME,"obt") or FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
			Text_suit_name_2:setString(g_tab('TAB_TreasureSuit',i,'s_Name'))
		else
			Text_suit_name_2:setString(v.name)
			
		end
		
		local Button_choose_2 = g_seekWidgetByName(Panel_plan, 'Button_choose_2', handler(self, self.choosePlan))
		Button_choose_2.data = v
		self.nodes.ListView_plan:pushBackCustomItem(Panel_plan)
	end
end

function UIMyHeroTreasureChooseSuit:choosePlan(sender)
	if self._args.SchemeDress and self._args.SchemeDress.configid == sender.data.configid then
		return g_showTipsById(2828)
	end

	local replaceSchme = {}
	for i,v in ipairs(TreasureCache.schemelist) do
		for j,k in ipairs(v.itemid) do
			if k > 0 and table.indexof(self._args.treasure, k) then
				table.insert(replaceSchme, {schme = TreasureCache.schemelist[i], itemid = k})
			end
		end
	end
	local tre_remind_else = GameUserDefault.getString('tre_remind_'..g_player.id)
	if #replaceSchme == 0 or tre_remind_else == 'true' then
		for i,v in ipairs(replaceSchme) do
			local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
			reader.configid = v.schme.configid
			dump(v.schme.itemid)
			for j,k in ipairs(v.schme.itemid) do
				local cid
				if k == v.itemid then
					cid = 0
				else
					cid = k
				end
				reader.treasureid:append(cid)
				replaceSchme[i].schme.itemid[j] = cid --同套多次保存
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
		end
		local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
		reader.configid = sender.data.configid
		for i,v in ipairs(self._args.treasure) do
			reader.treasureid:append(v)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
	else
		for i,v in ipairs(TreasureCache.schemelist) do
			if sender.data.configid == v.configid then
				g_openDlgWithName('UIMyHeroTreasureRemind', nil, {scheme = sender.data, treasure = self._args.treasure, replaceSchme = replaceSchme})
				break
			end
		end
	end
	self:close()
end

return UIMyHeroTreasureChooseSuit