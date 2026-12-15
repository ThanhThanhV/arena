local UIHookAntMan = class("UIHookAntMan",UIBase)

function UIHookAntMan:onInit()
	self.csbPath = "res/ccs/UIHookAntMan.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Image_enemy = {}
	for i=1,3 do
		local Image_enemy = g_seekWidgetByName(self._root,"Image_enemy_"..i)
		table.insert(self.Image_enemy,Image_enemy)
	end
	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.Button_rward = g_seekWidgetByName(self._root,"Button_rward",handler(self,self.openRewards)):hide()
    self:addReddot(self.__cname, self.Button_rward, -16, -24, self.rward, 1)
	NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_GETINFO_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_GETLIST_REQ)
end

function UIHookAntMan:openRewards()
      g_openUIBySouceType(362)
end

function UIHookAntMan:rward()
      for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.Activityid == ActBase.ACTID1048 and v.Difference == 10488 then
			if ActivityCache.allAcFundPush(ActBase.ACTID1048, v.Photoid) then
				return true
			end
		end
	end
end

function UIHookAntMan:drawUI()
	for i,v in ipairs(self.Image_enemy) do
		local ListView_describe = g_seekWidgetByName(v,"ListView_describe")
		local Panel_text = g_seekWidgetByName(v,"Panel_text")
		local Text_describe = g_seekWidgetByName(Panel_text,"Text_describe")
		Text_describe:setString(g_getStrById(4325 + i))
		-- ListView_describe:pushBackCustomItem(Panel_text)
	end
	self.data = g_tab("TAB_HunterAnt",self.level)
	if self.data then
		local reward = {}
		for i,v in ipairs(g_tabSrc("TAB_Drop")) do
			if self.data.Reward == v.DropID then
				local data = {}
				data.configid = v.DropItemID
				data.count = v.MaxDropNum
				table.insert(reward,data)
			end
		end
		self.nodes.ListView_reward:show()
		self.nodes.Text_clean:hide()
		-- for i,v in ipairs(reward) do
		-- 	local item = self.nodes.Panel_item:clone()
		-- 	local item_ = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
		-- 	item:addChild(item_)
		-- 	g_showItemTips(item, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
		-- 	self.nodes.ListView_reward:addChild(item)
		-- end
		g_centerDrawAward(reward,self.nodes.ListView_reward,self.nodes.Panel_item)
		self._floor = math.min(PlayerCache.htrialRecord.floor - 1, #g_tabSrc('TAB_HunterTrial'))
		if self._floor >= self.data.NeedLv then
			g_disGray(self.Button_fight)
			self.nodes.Text_tips:hide()
		else
			g_gray(self.Button_fight)
			self.nodes.Text_tips:show()
			local str = string.format(g_getStrById(4392),self.data.NeedLv,self._floor)
			self.Text_tips_rich = self.Text_tips_rich or g_createRichLabelByCopy(self.nodes.Text_tips,str,OUTLINE_FLAG)
			-- self.nodes.Text_tips:setString(string.format(g_getStrById(4287),self.data.NeedLv))
		end
		self.nodes.Text_fight:setString(string.format(g_getStrById(4286),self.level))
		if self.level >1 then 
           self.Button_rward:show()
		end
	else
		self.nodes.ListView_reward:hide()
		self.nodes.Text_clean:show()
		self.nodes.Text_clean:setString(g_getStrById(4340))
		if self:rward() then
			self.Button_rward:show()
		end
		g_gray(self.Button_fight)
		self.nodes.Text_fight:setString(g_getStrById(3801))
		self.nodes.Text_tips:hide()
		self.Button_fight:setTouchEnabled(false)
	end
	self.headData = {}
	for i,v in pairs(g_tabSrc("TAB_RoleHead")) do
		if v.u_Rule[1] == 10 then
			table.insert(self.headData,v)
		end
	end
	local headInfo = self:getCurShowHead()
	if headInfo then
		g_loadTextureByCode(self.nodes.Image_head,"res/icon/HeroHead/herohead_".. headInfo.s_HeadIcon ..".png",self)
		self.nodes.Image_head_bg_1:loadTexture("quality_bg_" .. headInfo.Quality .. ".png",1)
		self.nodes.Text_tips_1:setString(string.format(g_getStrById(4285),headInfo.u_Rule[2]))
	else
		self.nodes.Image_head:hide()
		self.nodes.Image_head_bg_1:hide()
		self.nodes.Text_tips_1:hide()
	end
end

function UIHookAntMan:openRank()
	g_openDlgWithName('UIHookAntManRank', nil, {rankdata = self.rankdata})
end

function UIHookAntMan:openRule()
	g_openDlgWithName("UIRule",nil,{110})
end

function UIHookAntMan:getCurShowHead()
	table.sort( self.headData, function(a,b)
		return a.u_Rule[2] < b.u_Rule[2]
	end )
	for i,v in ipairs(self.headData) do
		if v.u_Rule[2] > self.level then 
			return v
		end
	end
end

function UIHookAntMan:fight()
	g_openDlgWithName("UIHookAntManFight",nil,{level = self.level,levelData = self.data})
	self:close()
end

function UIHookAntMan:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MULTIPLE_GETINFO_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.level = reader.lever + 1
		self:drawUI()
	elseif msgId == msg_pb.MSGID_MULTIPLE_GETLIST_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.rankdata = reader
	end
end

return UIHookAntMan