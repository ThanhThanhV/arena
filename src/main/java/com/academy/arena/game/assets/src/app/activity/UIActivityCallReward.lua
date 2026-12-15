local UIActivityCallReward = class("UIActivityCallReward",UIBase)

function UIActivityCallReward:onInit()
	self.csbPath = "res/ccs/UIActivityCallReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.LoadingBar_prog = g_seekWidgetByName(self._root,"LoadingBar_prog")
	self.reader = self._args.reader
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	self:drawUI()
end

function UIActivityCallReward:drawUI()
	self.Panel_items = {}
	for i=1,5 do
		self.Panel_items[i] = g_seekWidgetByName(self._root,"Panel_item_"..i)
		self.Panel_items[i].index = i

		local Panel_item = g_seekWidgetByName(self.Panel_items[i],"Panel_item",handler(self,self.getRewardBox))
		Panel_item.index = i
		local Panel_effect = g_seekWidgetByName(self.Panel_items[i],"Panel_effect_"..i)

		Panel_item:removeAllChildren()
		Panel_effect:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = self.reader.bostlist[i].reward[1].configid,netData = {count = self.reader.bostlist[i].reward[1].count}})
		g_showItemTips(Panel_item, {configid = self.reader.bostlist[i].reward[1].configid})
		Panel_item:addChild(nitem)
		if not g_isFinishByIndex(self.reader.boxstatus,i) and self.reader.totalsummoncount >= self.reader.bostlist[i].score then
			local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
			effect:setPosition(Panel_effect:getContentSize().width/2,Panel_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
			effect:addTo(Panel_effect)
			effect:setScale(0.9)
		end

		local Image_mask = g_seekWidgetByName(self.Panel_items[i],"Image_mask_"..i)
		local Image_get = g_seekWidgetByName(self.Panel_items[i],"Image_get_"..i)

		if g_isFinishByIndex(self.reader.boxstatus,i) then
			Image_mask:show()
			Image_get:show()
		else
			Image_mask:hide()
			Image_get:hide()
		end

		local Text_score = g_seekWidgetByName(self._root,"Text_score_"..i)
		Text_score:setString(self.reader.bostlist[i].score)
	end

	local percents = {10,30,52,74,100}
	local scores = {self.reader.bostlist[1].score,self.reader.bostlist[2].score,self.reader.bostlist[3].score,self.reader.bostlist[4].score,self.reader.bostlist[5].score}
	-- 200：74%   100：52%   50：30%   30：10%
	-- if self.reader.totalsummoncount <= self.reader.bostlist[1].score then
	-- 	self.LoadingBar_prog:setPercent(0.1 * self.reader.totalsummoncount*100/self.reader.bostlist[1].score)
	-- elseif self.reader.totalsummoncount <= self.reader.bostlist[2].score then
	-- 	self.LoadingBar_prog:setPercent(10 + 0.3 * (self.reader.totalsummoncount - self.reader.bostlist[1].score)*100/(self.reader.bostlist[2].score - self.reader.bostlist[1].score))
	-- elseif self.reader.totalsummoncount <= self.reader.bostlist[3].score then
	-- 	self.LoadingBar_prog:setPercent(10 + 30 + 0.52 * (self.reader.totalsummoncount - self.reader.bostlist[1].score - self.reader.bostlist[2].score)*100/(self.reader.bostlist[3].score - self.reader.bostlist[2].score - self.reader.bostlist[1].score))
	-- elseif self.reader.totalsummoncount <= self.reader.bostlist[3].score then
	-- 	self.LoadingBar_prog:setPercent(10 + 30 + 52 +0.74 * (self.reader.totalsummoncount - self.reader.bostlist[1].score - self.reader.bostlist[2].score)*100/(self.reader.bostlist[3].score - self.reader.bostlist[2].score - self.reader.bostlist[1].score))
	-- end

	local totalsummoncount = self.reader.totalsummoncount
	local nowScore = 0
	local maxScore = 0
	local nowPercent = 0
	for i,v in ipairs(self.reader.bostlist) do
		if totalsummoncount <= v.score then
			local addP = percents[i -1 ] or 0
			local p = addP + ((percents[i] - addP)/100) * (totalsummoncount-nowScore)*100/(v.score - nowScore)
			self.LoadingBar_prog:setPercent(addP + ((percents[i] - addP)/100) * (totalsummoncount-nowScore)*100/(v.score - nowScore))
			return
		end
		nowScore = v.score
	end
	self.LoadingBar_prog:setPercent(100)
end

function UIActivityCallReward:getRewardBox(sender)
	if g_isFinishByIndex(self.reader.boxstatus,sender.index) then
		return
	end
	if self.reader.totalsummoncount < self.reader.bostlist[sender.index].score then
		return
	end
	local reader = activity_pb.MSG_ACTIVITY_SUMMONBOX_REQ()
	reader.index = sender.index
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMONBOX_REQ,reader)
end

function UIActivityCallReward:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPENSUMMON_RESP then
		if reader.returncode == 0 then
			self.reader = reader
			self:drawUI()
		end
	end
end

return UIActivityCallReward