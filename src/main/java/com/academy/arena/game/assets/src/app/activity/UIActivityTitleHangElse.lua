local UIActivityTitleHangElse = class("UIActivityTitleHangElse",ActBase)
function UIActivityTitleHangElse:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleHangElse.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_exchange, handler(self, self.toExchange))
	self:showReddot()
end

function UIActivityTitleHangElse:drawUI()
	self.nodes.Text_rule:setString(self.reader.des)
	printLog(self.reader)
	-- local str,senconds = g_getTimeLoadString(self.reader.endtime - g_now_time())
	-- self.nodes.Text_over_time:setString(str)
	-- self.nodes.Text_item_num:setString(self:getMoneyCount(self.reader.rule[1].cost[1].configid))
	-- if g_tab('TAB_Item', self.reader.rule[1].cost[1].configid, 'Icon') then
	-- 	-- g_loadTextureByCode(self.nodes.Image_item, 'res/icon/Item/item_'.. g_tab('TAB_Item', self.reader.rule[1].cost[1].configid, 'Icon') ..'.png')
	-- 	g_createClickIcon(self.nodes.Image_item, self.reader.rule[1].cost[1].configid,self)
	-- else
	-- 	print('展示奖励配置不存在')
	-- 	dump(self.reader.rule)
	-- 	return
	-- end
	-- local herosee = g_tab('TAB_Item', self.reader.rule[1].award[1].configid, 'Icon')
	-- if herosee then
		-- g_loadTextureByCode(self.nodes.Image_pic, 'res/icon/HeroMvp/heromvp_'..herosee..'.png',self)
	-- end
	-- self.nodes.ListView_reward:removeAllChildren()
	-- for i=1,4 do
	-- 	local rule = self.reader.rule[i]
	-- 	-- printLog(rule)
	-- 	local Panel_item = self.nodes.Panel_item:clone()
	-- 	Panel_item:addChild(G_ItemAll:icon({configid = rule.award[1].configid}))
	-- 	g_showItemTips(Panel_item, {configid = rule.award[1].configid, netData = {count = rule.award[1].count}})
	-- 	self.nodes.ListView_reward:pushBackCustomItem(Panel_item)
	-- end
	-- if g_manager:find('UIActivityShop') then
	-- 	g_manager:find('UIActivityShop'):updateShopList()
	-- end
end

function UIActivityTitleHangElse:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		-- self.nodes.Text_item_num:setString(self:getMoneyCount(self.reader.rule[1].condition[2]))
	end
end

function UIActivityTitleHangElse:update()
	if g_now_time() >= self.reader.endtime then
		self.nodes.Text_time_des:setString(g_getStrById(1383))
		self.nodes.Text_over_time:setString(g_getStrById(1841))
	else
		self.nodes.Text_time_des:setString(g_getStrById(1383))
		self.nodes.Text_over_time:setString(g_getTimeLoadString(self.reader.endtime, nil, true))
	end
end

function UIActivityTitleHangElse:toExchange()
	-- GameUserDefault.setString('UIActivityTitle'..'_'..'Button_crossing'..self.reader.activityid..self.reader.picture..'_'..g_player.id, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
	self:showReddot()
	-- g_openDlgWithName('UIActivityShop', nil, {activityid = self.reader.activityid})
	g_openUIBySouceType(368)
end

function UIActivityTitleHangElse:getMoneyCount(configid)
	if not g_player.active_money[configid - 80030] then
		return ItemCache.getItemCount(configid)
	end
	return g_player.active_money[configid - 80030]
end

return UIActivityTitleHangElse