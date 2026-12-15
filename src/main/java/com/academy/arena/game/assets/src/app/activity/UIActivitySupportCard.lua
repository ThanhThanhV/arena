--比翼连枝 翻牌
local UIActivitySupportCard = class('UIActivitySupportCard', ActBase)

function UIActivitySupportCard:uiInit()
	self.csbPath = 'res/ccs/UIActivitySupportCard.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_preview, handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_refresh, handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_onekey , handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_question, handler(self, self.showView))
	self:delayFunc(function ()
		if self.oriargs and self.oriargs.open and self.oriargs.open.Mission then
			self:showView(self.nodes.Button_get) --跳转打开任务
		end
	end)

	-- 翻牌
	--1 翻牌前红色特效
	--2 预留红色特效时间
	self.colourbartimenoeff = 0.00 --无特效，点击翻牌到播放彩带的时间
	self.colourbartime = 0.3  --点击翻牌到播放彩带的时间
	--3 牌面缩放时间
	self.scalexMintime = 0.10 --牌面缩放时间
	--4 点亮线，流光
	--5 有奖励 依据奖励情况，延时一定时间，展示
	self.hasRewardEndtime = 0.7  --翻牌后有奖励，弹奖励时间或重新翻到卡背时间
	-- 6 无奖励
	--如果是最后一张，留出翻出卡背时间
	self.noRewardResettime = 0.3  --翻牌后无奖励，重新翻到卡背时间或重新操作
	--不是最后一张
	self.noRewardEndtime = 0.01  --翻牌后无奖励，重新操作间隔

	--牌重置
	-- 1 延时一会，开始缩放排
	-- 无奖励 
	self.resetHidelinetime = 0.6 --重置隐藏线时间
	-- 有奖励
	self.resetAllHidetime = 0.9 --有奖励，全部翻完重置隐藏线时间
	-- 2 开始缩放，时间
	-- self.scalexMintime = 0.2
	-- 3 延时一会儿，重置牌面
	self.resetBackCard  = 0.1 --重置翻转卡背线时间
	self.draw = true
end

function UIActivitySupportCard:drawUI()
	self:remReddot(self.nodes.Button_get)
	for i,v in ipairs(self.reader.rule) do
		if v.ruletype < 9000 then
			if v.rewardstatus == 0 and v.progress >= v.condition[1] then
				self:addReddot(self.__cname, self.nodes.Button_get, -30, -12, nil, 1, nil, nil, 'noinsert')
				break
			end
		end
	end
	dump('drawUI')
	if not self.draw then
		return
	end
	dump('111')
	self.draw = false
	self.rules9000 = {}
	for i,v in ipairs(self.reader.rule) do 
		if v.ruletype >= 9000 then
			if not self.rules9000[v.ruletype] then
				self.rules9000[v.ruletype] = {}
			end
			table.insert(self.rules9000[v.ruletype], v)
		end
	end
	local costitemid = self.rules9000[9009][1].condition[2]
	self.costitemid = costitemid
	self.nodes.Text_time:setString(g_getTimeLoadString(self.reader.endtime, nil, true))
	g_createClickIcon(self.nodes.Image_have_coin, costitemid,self)
	self.nodes.Text_have_des:setString(g_tab('TAB_Item', costitemid, 's_Name'))
	self.nodes.Text_have_num:setString(ItemCache.getItemCount(costitemid))
	g_loadTextureByCode(self.nodes.Image_onekey_coin, "res/icon/Item/item_"..g_tab("TAB_Item",costitemid,"Icon")..".png",self)
	local Photoid = ActivityCache.getActivityDesp(self.reader.activityid, self.reader.picture).Photoid
	g_loadTextureByCode(self.nodes.Image_title, "res/icon/ActivitySupport/activitysupport_title_"..Photoid..".png",self)
	self.nodes.Text_get:setString(g_getStrById(973 )..g_tab('TAB_Item', costitemid, 's_Name'))
	local resetrule = self.rules9000[9001][1] 
	self.resetrule = resetrule
	self.nodes.Text_refresh_num:setString(resetrule.condition[1] - resetrule.progress)
	local resetcost = self.rules9000[9002][1]
	self.nodes.Text_refresh_cost:setString(resetcost.condition[1])
	self.resetcostnum = resetcost.condition[1]
	--特等奖
	table.sort(self.rules9000[9004], function(a, b)
		if a.condition[2] ~= b.condition[2] then
			return a.condition[2] < b.condition[2]
		end
	end)
	for k,v in ipairs(self.rules9000[9005]) do
		if v.condition[1] == 1 then
			local u_Team = nil
			for i,p in ipairs(g_tabSrc("TAB_ActivityHeartenPrice")) do
				if p.PriceType == 1 then
					u_Team = p.u_Team
					break
				end
			end
			for i,u in ipairs(u_Team) do
				local Image_specialcard = g_seekWidgetByName(self.nodes.Image_special, 'Image_specialcard_'..i)
				g_loadTextureByCode(Image_specialcard, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][u].condition[1], 'Icon')..'.png',self)
			end
			break
		end
	end
	self:remReddot(self.nodes.Button_get)
	for i,v in ipairs(self.reader.rule) do
		if v.ruletype < 9000 then
			if v.rewardstatus == 0 and v.progress >= v.condition[1] then
				self:addReddot(self.__cname, self.nodes.Button_get, -30, -12, nil, 1, nil, nil, 'noinsert')
				break
			end
		end
	end
	for i,v in ipairs(self.nodes.Panel_card:getChildren()) do
		v.effect = nil --重置特效标记
		v.cur = nil
	end
	local tolprogress = 0
	for i,v in ipairs(self.rules9000[9006]) do
		if v.progress > 0 then
			tolprogress = tolprogress + 1
		end
	end
	self.tolprogress = tolprogress
	self.cards = self.rules9000[9006]
	--模板id
	if self.reset then
		self:resetOpenedCard() --重置
	elseif self.rewardlist then
		self:openFlipEffectOnReward() --有奖翻牌
	elseif self.operate then
		self:openFlipEffectNoReward() --无奖翻牌 
	else
		self:openInitFlipCard() --初始化
	end
end

function UIActivitySupportCard:resetOpenedCard()
	local _cards = {}
	for j,_card in ipairs(self.nodes.Panel_card:getChildren()) do
		local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..j)
		local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
		local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
		if not Image_cardbg:isVisible() then
			table.insert(_cards, _card)
		end
	end
	local _eventfunc = function()
		for i_,v_ in ipairs(self.nodes.Panel_line:getChildren()) do
			g_seekWidgetByName(v_, 'Image_light_line'):hide()
		end
	end
	local _endfunc = function()
		self.reset = nil
		self:openInitFlipCard()
	end
	self:createCardBackEffect(_cards, self.resetHidelinetime, _eventfunc, self.resetBackCard, _endfunc)
end

function UIActivitySupportCard:openFlipEffectOnReward()
	self.cards = self.rules9000[9006]
	local eventfunc = function()
		for i,v in ipairs(self.cardlist) do
			print(i,v)
			local group = self.groups[v]
			local linekeys = {
				{group[1], group[2]},
				{group[2], group[1]},
				{group[2], group[3]},
				{group[3], group[2]}
			}
			for m,n in ipairs(linekeys) do
				local line = g_seekWidgetByName(self.nodes.Panel_line, 'Image_line_'..n[1]..'_'..n[2])
				if line then
					g_seekWidgetByName(line, 'Image_light_line'):show()
				end
			end
		end
	end
	
	local cards = {}
	if self.tolprogress > 0 then --有未翻牌
		local notopennum = 0
		local nowpostion = {}
		for i,card in ipairs(self.cards) do
			local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
			local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
			local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
			if card.progress > 0 then
				if Image_cardbg:isVisible() then
					table.insert(nowpostion, i)
				end
				g_loadTextureByCode(Image_cardhead, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][self.u_Mould[i]].condition[1], 'Icon')..'.png',self)
			else
				notopennum = notopennum + 1
			end
		end
		local hasinserts = {}
		for i,v in ipairs(self.cardlist) do
			local group = self.groups[v]
			for i_,v_ in ipairs(group) do
				for j_,k_ in ipairs(nowpostion) do
					if v_ == k_ then
						for j,k in ipairs(group) do
							if not hasinserts[k] then
								hasinserts[k] = true
								local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..k)
								Panel_card.effect = true
								table.insert(cards, Panel_card)
							end
						end
					end
				end
			end
		end
		self.notopennum = notopennum
		self.nodes.Text_onekey_num:setString(self.notopennum)
		local endfunc = function()
			if self.rewardlist then
				g_openDlgWithName('UIActivitySupportReward', nil, {rewardlist = self.rewardlist, icons = self.rules9000[9004], tolprogress = self.tolprogress})
			end
			dump('endfunc')
			self.rewardlist = nil
			self.operate = nil
		end
		self:createCardFlipEffect(cards, eventfunc, self.hasRewardEndtime, endfunc, true)
	else --全部翻完需重置
		print('模板')
		dump(self.templateid)
		local u_Mould = g_tab('TAB_ActivityHeartenCard', self.templateid, 'u_Mould')
		local nowpostion = {}
		for i,card in ipairs(u_Mould) do
			local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
			local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
			local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
			if Image_cardbg:isVisible() then
				table.insert(nowpostion, i)
			end
			g_loadTextureByCode(Image_cardhead, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][card].condition[1], 'Icon')..'.png',self)
		end
		local hasinserts = {}
		for i,v in ipairs(self.cardlist) do
			local group = self.groups[v]
			for i_,v_ in ipairs(group) do
				for j_,k_ in ipairs(nowpostion) do
					if v_ == k_ then
						for j,k in ipairs(group) do
							if not hasinserts[k] then
								hasinserts[k] = true
								local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..k)
								Panel_card.effect = true
								table.insert(cards, Panel_card)
							end
						end
					end
				end
			end
		end
		for i,card in ipairs(u_Mould) do
			local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
			local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
			local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
			if not hasinserts[i] and Image_cardbg:isVisible() then
				table.insert(cards, Panel_card)
			end
		end
		endfunc = function()
			if self.rewardlist then
				g_openDlgWithName('UIActivitySupportReward', nil, {rewardlist = self.rewardlist, icons = self.rules9000[9004], tolprogress = self.tolprogress})
			end
			dump('endfunc')
			self.rewardlist = nil
			local _cards = {}
			for j,_card in ipairs(self.nodes.Panel_card:getChildren()) do
				table.insert(_cards, _card)
			end
			local _eventfunc = function()
				for i_,v_ in ipairs(self.nodes.Panel_line:getChildren()) do
					g_seekWidgetByName(v_, 'Image_light_line'):hide()
				end
			end
			local _endfunc = function()
				self.operate = nil
				self:openInitFlipCard()
			end
			self:createCardBackEffect(_cards, self.resetAllHidetime, _eventfunc, self.resetBackCard, _endfunc)
		end
		self:createCardFlipEffect(cards, eventfunc, self.hasRewardEndtime, endfunc, true)
	end
end

function UIActivitySupportCard:openFlipEffectNoReward()
	if self.tolprogress == 0 then --最后一张无奖励
		print('模板')
		dump(self.templateid)
		local u_Mould = g_tab('TAB_ActivityHeartenCard', self.templateid, 'u_Mould')
		local cards = {}
		for i,card in ipairs(u_Mould) do
			local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
			local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
			local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
			if Image_cardbg:isVisible() then
				table.insert(cards, Panel_card)
			end
			g_loadTextureByCode(Image_cardhead, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][card].condition[1], 'Icon')..'.png',self)
		end
		endfunc = function()
			local _cards = {}
			for j,_card in ipairs(self.nodes.Panel_card:getChildren()) do
				table.insert(_cards, _card)
			end
			local _eventfunc = function()
				for i_,v_ in ipairs(self.nodes.Panel_line:getChildren()) do
					g_seekWidgetByName(v_, 'Image_light_line'):hide()
				end
			end
			local _endfunc = function()
				self.operate = nil
				self:openInitFlipCard()
			end
			self:createCardBackEffect(_cards, self.resetHidelinetime, _eventfunc, 0.1, _endfunc)
		end
		self:createCardFlipEffect(cards, nil, self.noRewardResettime, endfunc, nil)
	else --翻牌无奖励
		print('模板')
		dump(self.tempid)
		dump(self.u_Mould)
		local notopennum = 0
		local cards = {}
		for i,card in ipairs(self.cards) do
			local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
			local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
			local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
			if card.progress > 0 then
				if Image_cardbg:isVisible() then
					table.insert(cards, Panel_card)
				end
				g_loadTextureByCode(Image_cardhead, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][self.u_Mould[i]].condition[1], 'Icon')..'.png',self)
			else
				notopennum = notopennum + 1
			end
		end
		self.notopennum = notopennum
		self.nodes.Text_onekey_num:setString(self.notopennum)
		local endfunc = function()
			self.operate = nil
		end
		self:createCardFlipEffect(cards, nil, self.noRewardEndtime, endfunc, nil)
	end
end

function UIActivitySupportCard:openInitFlipCard()
	self.tempid = self.rules9000[9003][1].progress
	self.u_Mould = g_tab('TAB_ActivityHeartenCard', self.tempid, 'u_Mould')
	print('模板')
	dump(self.tempid)
	dump(self.u_Mould)
	self.operate = nil
	local notopennum = 0
	for i,card in ipairs(self.cards) do
		local Panel_card = g_seekWidgetByName(self.nodes.Panel_card, 'Panel_card_'..i)
		local Image_cardhead = g_seekWidgetByName(Panel_card, 'Image_cardhead')
		local Image_cardbg = g_seekWidgetByName(Panel_card, 'Image_cardbg')
		if card.progress > 0 then
			Image_cardbg:hide()
			g_loadTextureByCode(Image_cardhead, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.rules9000[9004][self.u_Mould[i]].condition[1], 'Icon')..'.png',self)
		else
			Image_cardbg:show()
			Image_cardbg.pos = i
			notopennum = notopennum + 1
			self:addTouchEventListenerWithType(Image_cardbg, handler(self, self.flipCard))
		end
	end
	self.groups = self.groups or {
		{1,2,3},
		{4,5,6},
		{7,8,9},
		{1,4,7},
		{2,5,8},
		{3,6,9},
		{1,5,9},
		{3,5,7}
	}
	for i,v in ipairs(self.nodes.Panel_line:getChildren()) do
		g_seekWidgetByName(v, 'Image_light_line'):hide()
	end
	for i,v in ipairs(self.rules9000[9007]) do
		if v.progress > 0 then
			local group = self.groups[i]
			local linekeys = {
				{group[1], group[2]},
				{group[2], group[1]},
				{group[2], group[3]},
				{group[3], group[2]}
			}
			for m,n in ipairs(linekeys) do
				local line = g_seekWidgetByName(self.nodes.Panel_line, 'Image_line_'..n[1]..'_'..n[2])
				if line then
					g_seekWidgetByName(line, 'Image_light_line'):show()
				end
			end
		end
	end
	self.notopennum = notopennum
	self.nodes.Text_onekey_num:setString(self.notopennum)
end

--翻至卡面
function UIActivitySupportCard:createCardFlipEffect(cards, eventfunc, endtime, endfunc, ifeffect)
	for i,card in ipairs(cards) do
		local Image_cardbg = g_seekWidgetByName(card, 'Image_cardbg')
		local effect
		if ifeffect and card.effect then
			effect = GameEffect.createEffect(self,4, 148)
			effect:setPosition(card:getContentSize().width/2,card:getContentSize().height/2)
			effect:setAnimation(0,"animation",false)
			effect:addTo(card)
		end
		local colourbartime = self.colourbartime
		if not effect then
			colourbartime = self.colourbartimenoeff
		end
		if #cards > 1 then
			colourbartime = self.colourbartime
		end
		if not Image_cardbg:isVisible() then  --只播放流光
			local seq = cc.Sequence:create(
		 		cc.DelayTime:create(colourbartime + self.scalexMintime),
		 		cc.CallFunc:create(function ()
		 			if i == #cards and eventfunc then
		 				eventfunc()
		 			end
		 			if effect then
		 				effect:setAnimation(0,"animation2",false)
		 			end
		 			Image_cardbg:hide()
		 		end),
		 		cc.DelayTime:create(endtime),
		 		cc.CallFunc:create(function ()
		 			if i == #cards and endfunc then
		 				endfunc()
		 			end
		 		end)
		 	)
		 	card:runAction(seq)
		else
			local seq = cc.Sequence:create( --翻转+流光
				cc.DelayTime:create(colourbartime),
		 		cc.ScaleTo:create(self.scalexMintime, 0.1, 1),
		 		cc.CallFunc:create(function ()
		 			if i == #cards and eventfunc then
		 				eventfunc()
		 			end
		 			Image_cardbg:hide()
		 			card:setScaleX(1)
		 			if effect then
		 				effect:setAnimation(0,"animation2",false)
		 			end
		 		end),
		 		cc.DelayTime:create(endtime),
		 		cc.CallFunc:create(function ()
		 			if i == #cards and endfunc then
		 				endfunc()
		 			end
		 		end)
		 	)
		 	card:runAction(seq)
		 end
	end
end

--翻至卡背
function UIActivitySupportCard:createCardBackEffect(cards, eventtime, eventfunc, endtime, endfunc)
	for i,card in ipairs(cards) do
		local Image_cardbg = g_seekWidgetByName(card, 'Image_cardbg')
		local seq = cc.Sequence:create(
			cc.DelayTime:create(eventtime),
	 		cc.ScaleTo:create(self.scalexMintime, 0.1, 1),
	 		cc.CallFunc:create(function ()
	 			if i == #cards and eventfunc then
	 				eventfunc()
	 			end
	 			Image_cardbg:show()
	 			card:setScaleX(1)
	 		end),
	 		cc.DelayTime:create(endtime),
	 		cc.CallFunc:create(function ()
	 			if i == #cards and endfunc then
	 				endfunc()
	 			end
	 		end)
	 	)
	 	card:runAction(seq)
	end
end

function UIActivitySupportCard:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_BEAUTYAUTOOPEN_RESP and reader.returncode == 0 then
		self.templateid = reader.templateid --模板id，重置时前置的
		self.cardlist = reader.cardlist --翻过的奖励线id
		dump('奖励')
		dump(#reader.rewardlist)
		if #reader.rewardlist > 0 then
			self.rewardlist = reader.rewardlist
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_BEAUTYOPEN_RESP and reader.returncode == 0 then
		local cards = self.rules9000[9006]
		for i,card in ipairs(cards) do
			if i == reader.pos then
				cards.progress = 1
				break
			end
		end
		self.cardlist = reader.cardlist
		self.templateid = reader.templateid
		dump('奖励')
		dump(#reader.rewardlist)
		if #reader.rewardlist > 0 then
			self.rewardlist = reader.rewardlist
		end
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		if self.costitemid then
			self.nodes.Text_have_num:setString(ItemCache.getItemCount(self.costitemid))
		end
	end
end

function UIActivitySupportCard:showView(sender)
	if sender == self.nodes.Button_get then
		g_openDlgWithName('UIActivitySupportMission', DlgManager._ui, {gmid = self.gmid, aviewbase = self.aviewbase}, 8888)
	elseif sender == self.nodes.Button_preview then
		g_openDlgWithName('UIActivitySupportPrizes', nil, {
			prices = self.rules9000[9004],
			rewards = self.rules9000[9005], 
			cards = self.rules9000[9006],
			tempid = self.rules9000[9003],
			gmdata = self.reader
		})
	elseif sender == self.nodes.Button_refresh then 
		if not self.operate then
			if self.resetrule.condition[1] == self.resetrule.progress then
				g_showTipsById(2298)
			else
				if self.notopennum == #self.cards then
					g_showTipsById(2299)
				else
					if ItemCache.getItemCount(8002) >= self.resetcostnum then
						g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(2297), 8002, self.resetcostnum), function()
							self.reset = true
							self.draw = true
							NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BEAUTYREFRESH_REQ)
						end, nil, 1)
					else
						g_showItemNotEnough(8002)
					end
				end
			end
		end
	elseif sender == self.nodes.Button_onekey then
		if not self.operate then
			if ItemCache.getItemCount(self.costitemid) >= self.notopennum then
				self.operate = true
				self.draw = true
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BEAUTYAUTOOPEN_REQ)
			else
				g_showItemNotEnough(self.costitemid)
			end
		end
	elseif sender == self.nodes.Button_question then
		g_openDlgWithName("UIRule", nil, {nil, self.reader.des})
	end
end

function UIActivitySupportCard:flipCard(sender)
	if not self.operate then
		if ItemCache.getItemCount(self.costitemid) > 0 then
			self.operate = true
			self.draw = true
			local reader = activity_pb.MSG_ACTIVITY_BEAUTYOPEN_REQ()
			reader.pos = sender.pos
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_BEAUTYOPEN_REQ, reader)
		else
			g_showItemNotEnough(self.costitemid)
		end
	end
end

function UIActivitySupportCard:onReset()
	if self.rewardlist then
		g_openDlgWithName('UIActivitySupportReward', nil, {rewardlist = self.rewardlist, icons = self.rules9000[9004], tolprogress = nil})
	end
end

return UIActivitySupportCard