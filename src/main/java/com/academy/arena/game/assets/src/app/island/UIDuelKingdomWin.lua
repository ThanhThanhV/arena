local UIDuelKingdomWin = class("UIDuelKingdomWin",UIBase)

function UIDuelKingdomWin:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomWin.csb"
	self:createNode()
	self.curLevel = self._args.curLevel or DuelkingCache.curLevel
	self.score = self._args.score or DuelkingCache.fightendinfo.score
	self.award = self._args.award or DuelkingCache.fightendinfo.award
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_now_level_num = g_seekWidgetByName(self._root,"Text_now_level_num")
	self.Text_now_num = g_seekWidgetByName(self._root,"Text_now_num")
	self.Text_history_num = g_seekWidgetByName(self._root,"Text_history_num")
	self.Text_close_time = g_seekWidgetByName(self._root,"Text_close_time")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
	self.Text_no_reward = g_seekWidgetByName(self._root,"Text_no_reward")
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	self.endtime = 3 + os.time()
	local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation_2",false)
    AudioUtils.playEffect("win") 
    
    self:drawUI()
end

function UIDuelKingdomWin:drawUI()
	self.Text_now_level_num:setString(self.curLevel)
	-- self.Text_now_num:setString(DuelkingCache.settlement.rankid)
	local rankid = DuelkingCache.getCurfloorRankid()
	if DuelkingCache.settlement and DuelkingCache.settlement.rankid then
		rankid = DuelkingCache.settlement.rankid
	end
	self.Text_now_num:setString(rankid)
	self.Text_history_num:setString(self.score)
	if DuelkingCache.duelking[self.curLevel].complete == 1 then
    	self.Text_no_reward:show()
    else
    	self.Text_no_reward:hide()
    	local rewardData = self._reader
		local layout = nil
		local num = 3
		local boder = 0 
		local margin = self.nodes.ListView_reward:getItemsMargin()
		local allMargin = (#self.award - 1)*margin
		boder = (self.nodes.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*#self.award)/2

		for i,v in ipairs(self.award) do
			local goods = self.Panel_goods:clone()
			local Item = G_ItemAll:icon({configid = v.configid, netData = {count = v.count}})
			Item:setScale(1)
			goods:addChild(Item)
			g_showItemTips(goods, {configid = v.configid, netData = {count = v.count}})
			local Text_name = g_seekWidgetByName(goods,"Text_name")
			Text_name:setString(g_tab("TAB_Item", v.configid,"s_Name"))
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.nodes.ListView_reward:getContentSize().width,self.Panel_goods:getContentSize().height)
				self.nodes.ListView_reward:addChild(layout)
			end
			layout:addChild(goods)
			-- self.nodes.ListView_reward:pushBackCustomItem(goods)
			local x = (i-1)*(goods:getContentSize().width + margin +20) + boder
			goods:setPosition(cc.p(x,0))

		end
    end
	

end

function UIDuelKingdomWin:update()
	local leveTime = math.floor(self.endtime - os.time())
    if leveTime <= 0 then
        self.Text_close_time:hide()
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

function UIDuelKingdomWin:sure()
	
	self:close()
end

function UIDuelKingdomWin:onExit()
	-- if g_manager:find("UIDuelKingdom") then
	-- 	g_openDlgWithName("UIDuelKingdom"):openPrafight()
	-- end
	local UIDuelKingdom = g_manager:find("UIDuelKingdom")
    if UIDuelKingdom then
        UIDuelKingdom.losePage = nil
    end
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)

end

return UIDuelKingdomWin                    