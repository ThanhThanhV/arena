local UIHandbookStory = class("UIHandbookStory", UIBase)

function UIHandbookStory:onInit()
	self.csbPath = 'res/ccs/UIHandbookStory.csb'
	self:createNode()

	self.heroid = self._args.HeroId
	self.getreward = self._args.Getreward
	self.tab = g_tab("TAB_Biography", self.heroid)

	self:initUI()
	self:drawUI()
end

function UIHandbookStory:initUI()
	self.Text_explain = g_seekWidgetByName(self._root, 'Text_explain'):hide()
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item",handler(self,self.getReward))
	self.ListView_explain = g_seekWidgetByName(self._root, 'ListView_explain')
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
end

function UIHandbookStory:drawUI()
	local story = self.Text_explain:clone();
	story:show()
	story:setString(self.tab.s_Biography)
	story:setContentSize(600, math.ceil(g_getWigthForFont(self.tab.s_Biography,18)/580 + 1)*30)
	self.ListView_explain:addChild(story)
	if HandbookCache.getBookvalueByKV(self.heroid, 'getreward') == 0 then
		local nitem = G_ItemAll:icon({configid = self.tab.u_Reward[1][1], netData = {count =self.tab.u_Reward[1][2]} })
		local Panel_item_1 = g_seekWidgetByName(self.Panel_item, 'Panel_item_1')
		Panel_item_1:removeAllChildren()
		Panel_item_1:addChild(nitem)
		local effect = GameEffect.createEffect(self,4,26,nil,nil,false)
		local Panel_get_effect = g_seekWidgetByName(self.Panel_item, 'Panel_get_effect')
	    effect:addTo(Panel_get_effect)
	    effect:setPosition(Panel_get_effect:getContentSize().width/2,Panel_get_effect:getContentSize().height/2)
	    effect:setAnimation(0,"animation",true)
	end
end

function UIHandbookStory:getReward()
	if HandbookCache.getBookvalueByKV(self.heroid, 'getreward') == 0 then
		local reader = hero_pb.MSG_HERO_HANDBOOKREWARD_REQ()
		reader.configid = self.heroid
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_HANDBOOKREWARD_REQ,reader)
	end
end

function UIHandbookStory:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_HERO_HANDBOOKREWARD_RESP and reader.returncode == 0 then
        self.Panel_item:hide()
        HandbookCache.setBookvalueByKV(self.heroid, 'getreward', 1)
        g_openDlgWithName("UIReward", nil, {{configid = self.tab.u_Reward[1][1], count = self.tab.u_Reward[1][2]}})
    end
end

return UIHandbookStory