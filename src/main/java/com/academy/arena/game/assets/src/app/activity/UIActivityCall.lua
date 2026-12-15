--8日登陆
local UIActivityCall = class('UIActivityCall', ActBase)

function UIActivityCall:uiInit()
	self.csbPath = 'res/ccs/UIActivityCall.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Button_details",handler(self,self.openHelp))
	self.Text_tip = g_seekWidgetByName(self._root,"Text_tip") -- 剩余几次
	self.Panel_item_next = g_seekWidgetByName(self._root,"Panel_item_next",handler(self,self.showRewardBox))
	self.Panel_item_effect_1 = g_seekWidgetByName(self._root,"Panel_item_effect_1")
	self.Panel_item_certain = g_seekWidgetByName(self._root,"Panel_item_certain")
	self.Panel_item_effect_2 = g_seekWidgetByName(self._root,"Panel_item_effect_2")
	g_seekWidgetByName(self._root,"Text_next")

	self.Image_floor = g_seekWidgetByName(self._root,"Image_floor",handler(self,self.selectHero))
	self.Text_star = g_seekWidgetByName(self._root,"Text_star")
	self.Button_one_call = g_seekWidgetByName(self._root,"Button_one_call",handler(self,self.oneCall))
	self.Button_ten_call = g_seekWidgetByName(self._root,"Button_ten_call",handler(self,self.tenCall))
	self.Image_one_free = g_seekWidgetByName(self._root,"Image_one_free")
	self.Image_one = g_seekWidgetByName(self._root,"Image_one")
	self.Image_ten_damion = g_seekWidgetByName(self._root,"Image_ten_damion")
	self.Text_ten_cost = g_seekWidgetByName(self._root,"Text_ten_cost")

	self.Image_one_damion = g_seekWidgetByName(self._root,"Image_one_damion")
	self.Text_one_cost = g_seekWidgetByName(self._root,"Text_one_cost")

	self.Panel_hero_1 = g_seekWidgetByName(self._root,"Panel_hero_1")
	self.isChangeOne = false
	self.isChangeTen = false
	self.Button_refresh_one = g_seekWidgetByName(self._root,"Button_refresh_one",handler(self,self.rereshOne))
	self.Button_refresh_ten = g_seekWidgetByName(self._root,"Button_refresh_ten",handler(self,self.rereshten))
	self.Button_refresh_one.pos = self.Button_refresh_one:getPosition()
	self.Button_refresh_ten.pos = self.Button_refresh_ten:getPosition()
	self.Text_number = g_seekWidgetByName(self._root,"Text_number")
	self.Text_next_num = g_seekWidgetByName(self._root,"Text_next_num")
	self.LoadingBar_1 = g_seekWidgetByName(self._root,"LoadingBar_1")
	self.Panel_three = g_seekWidgetByName(self._root,"Panel_three")
	self.Panel_four = g_seekWidgetByName(self._root,"Panel_four")
	self.Panel_five = g_seekWidgetByName(self._root,"Panel_five")
	g_seekWidgetByName(self._root,"Button_probability",handler(self,self.openProbability))
	self.PanelMain = {}
	for i=1,5 do
		local hero_panel =  g_seekWidgetByName(self._root,"Panel_hero_"..i)
		hero_panel.Image_mian = g_seekWidgetByName(hero_panel,"Image_mian")
		table.insert( self.PanelMain, hero_panel )
	end
	self.poss = {
		{self.PanelMain[1]:getPositionX(),self.PanelMain[1]:getPositionY()},
		{self.PanelMain[2]:getPositionX(),self.PanelMain[2]:getPositionY()},
		{self.PanelMain[3]:getPositionX(),self.PanelMain[3]:getPositionY()},
		{self.PanelMain[4]:getPositionX(),self.PanelMain[4]:getPositionY()},
		{self.PanelMain[5]:getPositionX(),self.PanelMain[5]:getPositionY()}
	}

	for i,v in ipairs(self.PanelMain) do
		self:moveAction(v,i)

	end
	
end

function UIActivityCall:openProbability()
	g_openDlgWithName("UIProbability",nil,{chooseType = 6005})
	
end

function UIActivityCall:moveAction(node,i)
	local x = self.poss[i][1]
	local y = self.poss[i][2]
    local action1 = cc.MoveTo:create(1.2,cc.p(x,y+12))
    local action2 = cc.MoveTo:create(1.2,cc.p(x,y))
    local callfunc = cc.CallFunc:create(function (  )
    	-- self:moveAction(node,i)
    end)
    local seq = cc.Sequence:create(action1,action2,callfunc)
    local RepeatForever = cc.RepeatForever:create(seq)
	
	node:stopAllActions()
    node:runAction(RepeatForever)
	-- node:setPosition()
end

function UIActivityCall:showRewardBox( ... )

	for i,v in ipairs(self.reader.bostlist) do
		if not g_isFinishByIndex(self.reader.boxstatus,i) and self.reader.totalsummoncount >= self.reader.bostlist[i].score then
			local reader = activity_pb.MSG_ACTIVITY_SUMMONBOX_REQ()
			reader.index = i
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMONBOX_REQ,reader)
			return
		end
	end

	g_openDlgWithName("UIActivityCallReward",nil,{reader = self.reader})
end

function UIActivityCall:oneCall( ... )
	dump(self.isChangeOne)

	if self.reader.free == 1 then
		local reader = activity_pb.MSG_ACTIVITY_SUMMON_REQ()
		reader.count = 1 
		reader.costid = 1003
		reader.costnum = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMON_REQ,reader)
	else
		local summData = self:getNowSummonData()
		if not self.isChangeOne then
			if ItemCache.getItemCount(summData.costid[2]) >= summData.costnum[2] then
				local reader = activity_pb.MSG_ACTIVITY_SUMMON_REQ()
				reader.count = 1 
				reader.costid = summData.costid[2]
				reader.costnum = 1
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMON_REQ,reader)
			else
				-- g_showItemNotEnough(summData.costid[2])
				if self.reader.diamondmax - self.reader.diamondcount < 1 and self.isChangeOne then
					g_showTipsById(3167)
				else
					g_showItemNotEnough(summData.costid[2])
				end
			end
		else
			if self.reader.diamondmax - self.reader.diamondcount < 1  then
				return  g_showTipsById(3167)
			end
			if ItemCache.getItemCount(summData.costid[1]) >= summData.costnum[1] then
				local reader = activity_pb.MSG_ACTIVITY_SUMMON_REQ()
				reader.count = 1 
				reader.costid = summData.costid[1]
				reader.costnum = summData.costnum[1]
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMON_REQ,reader)
			else
				g_showItemNotEnough(summData.costid[1])
			end
		end
		-- if ItemCache.getItemCount(summData.costid[2]) >0 then
			
		-- elseif ItemCache.getItemCount(summData.costid[1]) >= summData.costnum[1] then
		-- 	if self.reader.diamondmax - self.reader.diamondcount < 1 then
		-- 		g_showTipsById(2083)
		-- 		return
		-- 	end

			
		-- else
		-- 	g_showItemNotEnough(summData.costid[1])
		-- end
	end
	-- optional uint32 count                  = 1;
	-- optional uint32 costid                 = 2;
	-- optional uint32 costnum                = 3;
end

function UIActivityCall:tenCall( ... )
	dump(self.isChangeTen)
	local summData = self:getNowSummonData()
	if  not self.isChangeTen then
		if ItemCache.getItemCount(summData.costid[4]) >= summData.costnum[4] then
			local reader = activity_pb.MSG_ACTIVITY_SUMMON_REQ()
			reader.count = 10
			reader.costid = summData.costid[4]
			reader.costnum = summData.costnum[4]
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMON_REQ,reader)
		else
			if self.reader.diamondmax - self.reader.diamondcount < 10 and self.isChangeTen then
				g_showTipsById(3167)
			else
				g_showItemNotEnough(summData.costid[2])
			end
		end
	else
		if self.reader.diamondmax - self.reader.diamondcount < 10  then
			return  g_showTipsById(3167)
		end
		if ItemCache.getItemCount(summData.costid[3]) >= summData.costnum[3] then
			local reader = activity_pb.MSG_ACTIVITY_SUMMON_REQ()
			reader.count = 10
			reader.costid = summData.costid[3]
			reader.costnum = summData.costnum[3]
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SUMMON_REQ,reader)
			print("222")			
		else
			g_showItemNotEnough(summData.costid[3])
		end
	end
end

function UIActivityCall:selectHero(sender)
	local heroConfigids = {}
	local nowIndex = 0
	for i,v in ipairs(self.reader.summlist) do
		table.insert(heroConfigids,v.upheroid)
		if v.id == self.reader.id then
			nowIndex = i
		end
	end
	print("===nowIndex==",nowIndex,self.reader.id)
	g_openDlgWithName("UIActivityCallChoice",nil,{heroConfigids = heroConfigids,selectIndex = nowIndex,func = handler(self,self.changeUpHero)})
end

function UIActivityCall:drawUI()
	-- printLog(self.reader)
	-- if not self.costid then
	-- 	self.costid = self:getNowSummonCostid()
	-- 	-- g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",self.costid,"Icon")..".png")
	-- 	g_createClickIcon(self.nodes.Image_diamond, self.costid,self)
	-- 	self:addTouchEventListenerWithType(self.nodes.Button_increase, function()
	-- 		g_openDlgWithName("UIGetAway",DlgManager._border,{self.costid})
	-- 	end)
	-- end

	-- self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.costid))
	self:addReddot(self.__cname, self.Button_one_call, -20, -10, function ( ... )
		return self.reader.free == 1
	end)
	self:showReddot()
	local sumNum = #self.reader.summlist

	-- for i,v in pairs(self.PanelMain) do
	-- 	if i == sumNum then
	-- 		v:show()
	-- 	else
	-- 		v:hide()
	-- 	end
	-- end
	local index = 0
	local selectData = {}
	for i,v in ipairs(self.reader.summlist) do
		if self.reader.id == v.id then
			index = i
			selectData = v
		end
	end
	if not self.PanelHeros then
		self.PanelHeros = {g_seekWidgetByName(self._root,"Panel_hero_1",handler(self,self.selectHero))}
		self.PanelHeros[1].index = 1
		self.PanelHeros[1].data = nil

		
		self.PanelHeros[1].data = self.reader.summlist[index]
		self.PanelHeros[1] = g_seekWidgetByName(self._root,"Panel_hero_"..1,handler(self,self.selectHero))
		self.PanelHeros[1].data = self.reader.summlist[index]
		
	end
	
	if self.lastSenderIndex then
		-- local tempData = self.PanelHeros[1].data
		-- self.PanelHeros[1].data = self.PanelHeros[self.lastSenderIndex].data
		-- self.PanelHeros[self.lastSenderIndex].data = tempData
		-- self.lastSenderIndex = nil
		-- index = self.lastSenderIndex
	end

	for i,v in ipairs(self.PanelHeros) do
		-- local Image_mian_bg = g_seekWidgetByName(v,"Image_mian_bg_"..i)
		-- local Image_head_main = g_seekWidgetByName(v,"Image_head_main_"..i)
		local Image_mian = g_seekWidgetByName(v,"Image_mian")
		local baseInfo = LocalData.getHeroBaseInfo(selectData.upheroid,5)
		v.data = selectData
		g_loadTextureByCode(Image_mian,"res/icon/ActivityWishHero/activitytitlecall_"..baseInfo.Icon..".png",self)

		-- g_showItemTips(v, {configid = v.data.upheroid})
	end
	local summData = self:getNowSummonData()
	-- self.Text_tip:setString(string.format(g_getStrById(1997),summData.upcount - self.reader.summoncount))
	if self.Text_chat_info_content then
		self.Text_chat_info_content:removeFromParent()
		self.Text_chat_info_content = nil
	end
	self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.Text_tip,string.format(string.format(g_getStrById(3156))))
	-- local width = math.min(self.Text_tip:getContentSize().width,self.calWidth + 20)
	-- self.Text_chat_info_content:setContentSize(width,0)
	-- self.Text_chat_info_content:ignoreContentAdaptWithSize(false)
	-- self.Text_chat_info_content:formatText()

	self.nodes.Text_num:setString(math.max(summData.upcount - self.reader.summoncount, 0))

	self.Text_next_num:setString(self.reader.totalsummoncount.."/"..self:getNowBoxCount())
	

	self.Panel_item_next:removeAllChildren()
	local rewardId ,count = self:getNowBoxRewardConfigid()
	local nitem = G_ItemAll:icon({configid = rewardId,netData = {count = count}})
	self.Panel_item_next:addChild(nitem)

	local needEff = false
	for i,v in ipairs(self.reader.bostlist) do
		if not g_isFinishByIndex(self.reader.boxstatus,i) and self.reader.totalsummoncount >= v.score then
			needEff = true
		end
	end

	self.Panel_item_effect_1:removeAllChildren()
	if needEff then
		local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
		effect:setPosition(self.Panel_item_effect_1:getContentSize().width/2,self.Panel_item_effect_1:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(self.Panel_item_effect_1)
		effect:setScale(0.8)
	end

	local nitem = G_ItemAll:icon({configid = summData.upheroid})
	self.Panel_item_certain:addChild(nitem)
	g_showItemTips(self.Panel_item_certain, {configid = summData.upheroid})

	self.Panel_item_effect_2:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
	effect:setPosition(self.Panel_item_effect_2:getContentSize().width/2,self.Panel_item_effect_2:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
	effect:setScale(0.6)
	effect:addTo(self.Panel_item_effect_2)

	self.Text_number:setString(g_getStrById(2076)..self.reader.diamondcount.."/"..self.reader.diamondmax)

	if self.reader.free == 1 then
		self.Image_one:hide()
		self.Image_one_free:show()

	else
		self.Image_one:show()
		self.Image_one_free:hide()
	end

	self:updateGems()

	local percents = {10,30,52,74,100}
	local scores = {self.reader.bostlist[1].score,self.reader.bostlist[2].score,self.reader.bostlist[3].score,self.reader.bostlist[4].score,self.reader.bostlist[5].score}

	local totalsummoncount = self.reader.totalsummoncount
	local nowScore = 0
	local maxScore = 0
	local nowPercent = 0
	for i,v in ipairs(self.reader.bostlist) do
		if totalsummoncount < v.score then
			self.LoadingBar_1:setPercent((totalsummoncount-nowScore)*100/(v.score - nowScore))
			if totalsummoncount >= self:getNowBoxCount() then
				self.LoadingBar_1:setPercent(100)
			end

			return
		elseif totalsummoncount == v.score then
			if not g_isFinishByIndex(self.reader.boxstatus,i) then
				self.LoadingBar_1:setPercent(100)
			else
				self.LoadingBar_1:setPercent(0)
			end
			return
		end
		nowScore = v.score
	end
	self.LoadingBar_1:setPercent(100)
end

function UIActivityCall:rereshOne()
	self.Text_one_cost:setColor(cc.c3b(242,210,164))

	self.isChangeOne = not self.isChangeOne
	local summData = self:getNowSummonData()
	if  self.isChangeOne then
		self.Button_refresh_one:setPositionX(self.Text_one_cost:getPositionX() + self.Text_one_cost:getContentSize().width + 5)
		local Icon = g_tab("TAB_Item",summData.costid[1],"Icon")
		g_loadTextureByCode(self.Image_one_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_one_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[1])).."/"..summData.costnum[1])
		self.Button_refresh_one:setPositionX(self.Text_one_cost:getPositionX() + self.Text_one_cost:getContentSize().width + 5)
		if ItemCache.getItemCount(summData.costid[1]) < summData.costnum[1] then
			self.Text_one_cost:setColor(cc.c3b(255,96,96))
		end
	else
		local Icon = g_tab("TAB_Item",summData.costid[2],"Icon")
		g_loadTextureByCode(self.Image_one_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_one_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[2])).."/"..summData.costnum[2])
		if ItemCache.getItemCount(summData.costid[2]) < summData.costnum[2] then
			-- self.Text_one_cost:setColor(cc.c3b(255,96,96))
		end
		
	end

	self.Button_refresh_one:setPositionX(self.Text_one_cost:getPositionX() + self.Text_one_cost:getContentSize().width + 5)
end
function UIActivityCall:rereshten()
	self.isChangeTen = not self.isChangeTen
	self.Text_ten_cost:setColor(cc.c3b(242,210,164))

	local summData = self:getNowSummonData()
	if not self.isChangeTen then
		local Icon = g_tab("TAB_Item",summData.costid[4],"Icon")
		g_loadTextureByCode(self.Image_ten_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_ten_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[4])).."/"..summData.costnum[4])
		if ItemCache.getItemCount(summData.costid[4]) < summData.costnum[4] then
			-- self.Text_ten_cost:setColor(cc.c3b(255,96,96))
		end
		self.Button_refresh_ten:setPositionX(self.Text_ten_cost:getPositionX() + self.Text_ten_cost:getContentSize().width + 5)
	else
		local Icon = g_tab("TAB_Item",summData.costid[3],"Icon")
		g_loadTextureByCode(self.Image_ten_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_ten_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[3])).."/"..summData.costnum[3])
		if ItemCache.getItemCount(summData.costid[3]) < summData.costnum[3] then
			self.Text_ten_cost:setColor(cc.c3b(255,96,96))
		end
		self.Button_refresh_ten:setPositionX(self.Text_ten_cost:getPositionX() + self.Text_ten_cost:getContentSize().width + 5)

	end

end

function UIActivityCall:updateGems()
	local summData = self:getNowSummonData()
	for i,v in ipairs(summData.costid) do
		dump(v)
	end

	self.Text_one_cost:setColor(cc.c3b(242,210,164))
	self.Text_ten_cost:setColor(cc.c3b(242,210,164))
	if (ItemCache.getItemCount(summData.costid[4]) >= summData.costnum[4] or self.reader.diamondmax - self.reader.diamondcount < 10 ) and not self.isChangeTen then
		local Icon = g_tab("TAB_Item",summData.costid[4],"Icon")
		g_loadTextureByCode(self.Image_ten_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_ten_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[4])).."/"..summData.costnum[4])
		-- self.isChangeTen = true
	else
		local Icon = g_tab("TAB_Item",summData.costid[3],"Icon")
		g_loadTextureByCode(self.Image_ten_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_ten_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[3])).."/"..summData.costnum[3])
		if ItemCache.getItemCount(summData.costid[3]) < summData.costnum[3] then
			self.Text_ten_cost:setColor(cc.c3b(255,96,96))
		end
		self.isChangeTen = true
	end


	if (ItemCache.getItemCount(summData.costid[2]) >= summData.costnum[2] or self.reader.diamondmax - self.reader.diamondcount < 1 ) and not self.isChangeOne then
		local Icon = g_tab("TAB_Item",summData.costid[2],"Icon")
		g_loadTextureByCode(self.Image_one_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_one_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[2])).."/"..summData.costnum[2])
		-- self.isChangeOne = true
	else
		local Icon = g_tab("TAB_Item",summData.costid[1],"Icon")
		g_loadTextureByCode(self.Image_one_damion,"res/icon/Item/item_"..Icon..".png",self)
		self.Text_one_cost:setString(g_getBigNumString(ItemCache.getItemCount(summData.costid[1])).."/"..summData.costnum[1])

		if ItemCache.getItemCount(summData.costid[1]) < summData.costnum[1] then
			self.Text_one_cost:setColor(cc.c3b(255,96,96))
		end
		self.isChangeOne = true
	end
	self.Button_refresh_one:setPositionX(self.Text_one_cost:getPositionX() + self.Text_one_cost:getContentSize().width + 5)
	self.Button_refresh_ten:setPositionX(self.Text_ten_cost:getPositionX() + self.Text_ten_cost:getContentSize().width + 5)

end

function UIActivityCall:update( ... )
	if self.reader.sinfo then
		local str,senconds = g_getTimeLoadString(self.reader.sinfo.endimte)
		self.nodes.Text_star_time:setString(str)
	end
end

function UIActivityCall:getNowBoxRewardConfigid()
	local configid = 0
	local count = 0
	for i,v in ipairs(self.reader.bostlist) do
		configid = v.reward[1].configid
		count = v.reward[1].count
		if v.score >= self.reader.totalsummoncount or not g_isFinishByIndex(self.reader.boxstatus,i) then
			return v.reward[1].configid,v.reward[1].count
		end
	end
	return configid , count
end


function UIActivityCall:getNowBoxCount()
	local score = 0
	for i,v in ipairs(self.reader.bostlist) do
		score = v.score
		print("v.score > self.reader.totalsummoncount",v.score, self.reader.totalsummoncount)
		if v.score > self.reader.totalsummoncount or not g_isFinishByIndex(self.reader.boxstatus,i) then
			return v.score
		elseif v.score == self.reader.totalsummoncount and g_isFinishByIndex(self.reader.boxstatus,i) then
			if self.reader.bostlist[i+1] then
				return self.reader.bostlist[i+1].score
			else
				return self.reader.bostlist[i].score
			end
		end
	end
	return score
end

function UIActivityCall:getNowSummonData()
	for i,v in ipairs(self.reader.summlist) do
		if self.reader.id == v.id then
			return v
		end
	end
end

function UIActivityCall:getNowSummonCostid()
	for ij,summ in ipairs(self.reader.summlist) do
		for i,v in ipairs(summ.costid) do
			if v ~= 8002 then
				return v
			end
		end
	end
end


function UIActivityCall:changeUpHero(index)
	local sender = self.reader.summlist[index]
	
	self.lastSenderIndex = index
	local reader = activity_pb.MSG_ACTIVITY_SELECTSUMMON_REQ()
	reader.id = self.reader.summlist[index].id
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SELECTSUMMON_REQ,reader)
	g_showTipsById(1969)


	local effect = GameEffect.createEffect(self,4,176,nil,nil,true)
	effect:setPosition(self.nodes.Panel_change_effect:getContentSize().width/2,self.nodes.Panel_change_effect:getContentSize().height/2 + 50)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.nodes.Panel_change_effect)
	-- effect:setScale(0.8)
	-- 
end

function UIActivityCall:openHelp()
	g_openDlgWithName("UIRule",nil,{65})
end

function UIActivityCall:openGetHeroOne(data)
    local configid 
    for i,v in pairs(data) do
        if v.configid then
            configid = v.configid
        end        
    end
    if GAME_NAME == "xiyou" then
    	g_openDlgWithName("UIObtainNew",nil,{heroconfigIds = {configid},callType = 3,callIndex = 4})
    else
    	g_openDlgWithName("UIObtain",nil,{index= self.index,_type = 1,configid = {configid}})
    end
end

function UIActivityCall:openGetHeroTen(data)
	self.tenCall = {}
    local configid 
    for i,v in pairs(data) do
        if v.configid then
            configid = v.configid
            table.insert( self.tenCall,configid )
        end
                
    end  

    local random_array = function(arr)
        local tmp, index
        for i=1, #arr-1 do
            index = math.random(i, #arr)
            if i ~= index then
                tmp = arr[index]
                arr[index] = arr[i]
                arr[i] = tmp
            end
        end
        return arr
    end
    if GAME_NAME == "xiyou" then
    	g_openDlgWithName("UIObtainNew",nil,{heroconfigIds = random_array(self.tenCall),callType = 3,callIndex = 4})
    else
    	g_openDlgWithName("UIObtain",nil,{index= self.index,_type = 10,configid = random_array(self.tenCall)})
    end
    self.tenCall = {}
    -- 
end

function UIActivityCall:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
	if eventName == "effect_action_over" then
		-- self:drawUI()
    end  
end

function UIActivityCall:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_SELECTSUMMON_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6005])
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_OPENSUMMON_RESP then
		if reader.returncode == 0 then
			self.reader = reader
			ActivityCache.datacaches[self.reader.sinfo.gmid] = reader
			-- if self.lastSenderIndex then
			-- 	self._actions:play("effect_action",false)
			-- else
				self:drawUI()
			-- end
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_SUMMON_RESP then
		if reader.returncode == 0 then
			if #reader.award == 1 then
				-- self:openGetHeroOne(reader.award)
				g_award(reader)
			else
				g_award(reader)
				-- self:openGetHeroTen(reader.award)
			end
			NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6005])
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_SUMMONBOX_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[6005])
		end
	elseif msgid == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self:updateGems()
	end
end


return UIActivityCall