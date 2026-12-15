--觉醒试炼
local UIActivityTitleTrial = class('UIActivityTitleTrial', ActBase)

function UIActivityTitleTrial:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleTrial.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.openHelp))
	self:addTouchEventListenerWithType(self.nodes.Button_video, handler(self, self.openVideo))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, function()
		g_closeActivityView()
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.openLineup), nil, 1)
	self.hard = {}
	table.insert(self.hard, self.nodes.Panel_nomel)
	table.insert(self.hard, self.nodes.Panel_hard)
	table.insert(self.hard, self.nodes.Panel_nightmare)
	for i,v in ipairs(self.hard) do
		self:addTouchEventListenerWithType(v, handler(self, self.changeSelect))
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)
	self.traCache = TrainingCache.TrainingCacheData
	g_setDefaultLinetype(12)
	self:showReddot()
end

function UIActivityTitleTrial:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_RESP then
		for i,v in ipairs(reader.chapterlist) do
			self.maxChapterid = v.chapterid
		end
		self:updateInfo()
	elseif msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_CHALLENGE_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_GETREWARD_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)
	end
end

function UIActivityTitleTrial:updateInfo( ... )
	if not self.traCache.chapterid then
		return
	end
	local u_ShowMonster = g_tab("TAB_ExtremeTraining",self.traCache.chapterid,"u_ShowMonster")
	self.selectBossIndex = self.traCache.bossindex
	if self.selectBossIndex == 0 then
		self.selectBossIndex = 3
	end
	if self.selectBossIndex == 4 then 
		self.selectBossIndex = 3
	end
	for i,v in ipairs(u_ShowMonster) do
		local Panel_hero = self.hard[i]
		Panel_hero.index = i
		UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.changeSelect))
		local Image_kill = g_seekWidgetByName(Panel_hero,"Image_kill")
		local Image_selected = g_seekWidgetByName(Panel_hero,"Image_select")
		local Image_hero_head = g_seekWidgetByName(Panel_hero,"Image_hero_head")
		g_loadTextureByCode(Image_hero_head, 'res/icon/ActivityHeroHead/activityherohead_'..g_tab("TAB_Monster",v, 'PictureID')..'.png',self)
		if self.traCache.bossindex == 0 then
			Image_kill:show()
		elseif self.traCache.bossindex > i then
			Image_kill:show()
		else
			Image_kill:hide()
		end
		if i == self.selectBossIndex then
			Image_selected:show()
		else
			Image_selected:hide()
		end
	end
	self._updateTime = true
	self:drawinfoBySelectIndex()
end

function UIActivityTitleTrial:getActExitTimes()
	if TrainingCache.TrainingCacheData.chapterid then
		return TrainingCache.getEndTimeByChapterId(TrainingCache.TrainingCacheData.chapterid)
	end
	return 0
end

function UIActivityTitleTrial:openLineup()
	-- if self.traCache.bossindex == 0 and self.traCache.chapterid ~= 7 then
	-- 	self:getReward()
	-- elseif self.traCache.bossindex == 0 and self.traCache.chapterid == 7 then
	-- 	self:getReward()
	-- else
		if self.nodes.Text_times:getString() == g_getStrById(1841) then
			return g_showTipsById(1841)
		end
		if self.traCache.bossindex == 0 then
			if self.selectBossIndex == 3 then
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_GETREWARD_REQ)
			else
				g_showTipsById(1785)
			end
		elseif self.traCache.bossindex == 4 then
			if self.selectBossIndex == 3 then
				g_showTipsById(2214)
			else
				g_showTipsById(1785)
			end
		elseif self.selectBossIndex > self.traCache.bossindex then
			g_showTipsById(1701)
		elseif self.selectBossIndex < self.traCache.bossindex then
			g_showTipsById(1785)
		else
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
					_type = GameConst.FIGHT_TYPE_8000, 
					rightname = self.s_Name,
					line_type = 12,
					selectBossIndex = self.selectBossIndex,
					aviewbase = {
						__cname = self.__cname
					}
				})
			-- g_closeDlgWithName(self.aviewbase.__cname)
			g_closeActivityView()
		end
	-- end
end

function UIActivityTitleTrial:update()
	if self._updateTime then
		local endTime = TrainingCache.getEndTimeByChapterId(self.traCache.chapterid)
		local str, senconds = g_getTimeLoadString(endTime)
		if endTime - g_server_time + g_init_zone_time > 0 then
			self.nodes.Text_times:setString(str)
		elseif endTime - g_server_time + g_init_zone_time <= 0 then
			self._updateTime = nil
			-- print('#self.maxChapterid == self.traCache.chapterid', self.maxChapterid, self.traCache.chapterid)
			if self.maxChapterid == self.traCache.chapterid then
				self.nodes.Text_times:setString(g_getStrById(1841))
				ActivityCache.remSpicialSinfo(self.traCache.sinfo)
				-- g_showTipsById(1097)
				-- g_closeActivityView()
			else
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_REQ)
			end
		end
		local begintime = endTime - g_tab('TAB_ExtremeTraining', self.traCache.chapterid, 'Time')*3600 + g_init_zone_time
		local starttime = begintime + g_tab('TAB_ExtremeTraining', self.traCache.chapterid, 'StartTime')*3600
		if starttime  >= g_server_time  then
			local str, senconds = g_getTimeLoadString(starttime)
			self.nodes.Text_1_0:setString(str)
			self.nodes.Button_challenge:hide()
			self.nodes.Image_lock:show()
		else
			self.nodes.Button_challenge:show()
			self.nodes.Image_lock:hide()
		end
	end
end

function UIActivityTitleTrial:changeSelect(sender)
	if self.selectBossIndex == sender.index then
		return
	end
	self.selectBossIndex = sender.index
	self:drawinfoBySelectIndex()
end

function UIActivityTitleTrial:drawinfoBySelectIndex( ... )
	for i,v in ipairs(self.hard) do
		local Image_kill = g_seekWidgetByName(v,"Image_kill")
		local Image_hero_head = g_seekWidgetByName(v,"Image_hero_head")
		local Image_selected = g_seekWidgetByName(v,"Image_select")
		local Panel_hero = g_seekWidgetByName(v,"Panel_hero")
		local Text_des_2 = g_seekWidgetByName(v,"Text_des")
		print(i,v,Text_des_2)
		if v.index == self.selectBossIndex then
			Image_selected:show()
			Text_des_2:setFontSize(24)
			Image_hero_head:setScale(1.1)
		else
			Image_selected:hide()
			Text_des_2:setFontSize(24 * 0.8)
			Image_hero_head:setScale(1)
		end

		if self.traCache.bossindex == 0 then
			Image_kill:show()
			-- Panel_hero.item:setGray()
		elseif self.traCache.bossindex > v.index then
			Image_kill:show()
			-- Panel_hero.item:setGray()
		else
			Image_kill:hide()
		end
	end
	-- local u_ResDrop = g_tab("TAB_ExtremeTraining",self.traCache.chapterid,"u_ResDrop")
	local u_ShowMonster = g_tab("TAB_ExtremeTraining",self.traCache.chapterid,"u_ShowMonster")
	-- local u_Level = g_tab("TAB_ExtremeTraining",self.traCache.chapterid,"u_Level")
	local RoleShapesID = 0
	local heroData = g_tab("TAB_Hero",u_ShowMonster[self.selectBossIndex])
	if heroData then
		RoleShapesID = LocalData.getHeroBaseInfo(u_ShowMonster[self.selectBossIndex],heroData.InitialStar).RoleShapesID
	end
	if not heroData then
		heroData = g_tab("TAB_Monster",u_ShowMonster[self.selectBossIndex])
		RoleShapesID = heroData.RoleShapesID
	end
	-- print(self.selectBossIndex, u_ShowMonster[self.selectBossIndex])
	self.nodes.Text_hero_name:setString(heroData.s_Name)
	self.s_Name = heroData.s_Name
	-- g_loadTextureByCode(self.nodes.Image_hero_show, 'res/icon/HeroSee/herosee_'..heroData.Icon..'.png')
	self.nodes.Panel_hero_model:removeAllChildren()
	local effect = GameEffect.createEffect(self,0, RoleShapesID, nil, nil, false, true)
	effect:setScale(0.8)
	effect:setPosition(cc.p(self.nodes.Panel_hero_model:getContentSize().width / 2, 0))
	effect:setAnimation(0,"holdon",true)
	effect:addTo(self.nodes.Panel_hero_model)


	for i,v in ipairs(self.traCache.chapterlist) do
		if v.chapterid == self.traCache.chapterid and v.bossindex == self.selectBossIndex then
			self:drawDropReward(v.reward)
			break
		end
	end
	
	
	if self.traCache.bossindex == 0 and self.selectBossIndex == 3 then
		self.nodes.Button_challenge:setBright(true)
	elseif self.traCache.bossindex == self.selectBossIndex then
		self.nodes.Button_challenge:setBright(true)
	else
		self.nodes.Button_challenge:setBright(false)
	end
	if self.traCache.bossindex == 0 and self.selectBossIndex == 3 then
		self.nodes.Text_challenge:setString(g_getStrById(2213))
	elseif self.traCache.bossindex == 4 and self.selectBossIndex == 3 then
		self.nodes.Text_challenge:setString(g_getStrById(2212))
	else
		self.nodes.Text_challenge:setString(g_getStrById(98))
	end

	local u_Monster = g_tab("TAB_ExtremeTraining",self.traCache.chapterid,"u_Monster")
	local pow = 0
	for i,v in ipairs(u_Monster[self.selectBossIndex]) do
		local fight = g_tab("TAB_Monster",v[1],"MonsterFightValue")
		pow = pow + fight
	end
	self.fightPow = pow
	self.nodes.Text_power:setString(pow)
end

function UIActivityTitleTrial:drawDropReward(rewardData)
	self.reward = rewardData
	local layout = nil
	local num = 3
	local boder = 0 
	local margin = self.nodes.ListView_item:getItemsMargin()
	local allMargin = (#self.reward - 1)*margin
	boder = (self.nodes.ListView_item:getContentSize().width - allMargin - self.nodes.Panel_item:getContentSize().width*#self.reward)/2
	self.nodes.ListView_item:removeAllItems()
	if #self.reward  <=3 then
		for i,v in ipairs(self.reward) do
			-- print(i,v, v.configid)
			-- print('---')
			-- printLog(v)
			local goodsInfo = g_tab("TAB_Item", v.configid)
			local item = self.nodes.Panel_item:clone()

			-- g_creatItem(nil, item, v.configid)
			local nitem =  G_ItemAll:icon({configid = v.configid,netData = v})
			item:addChild(nitem)
			g_showItemTips(item,{configid = v.configid})
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.nodes.ListView_item:getContentSize().width,self.nodes.Panel_item:getContentSize().height)
				self.nodes.ListView_item:addChild(layout)
			end
			layout:addChild(item)
			local x = (i-1)*(item:getContentSize().width + margin) + boder
			item:setPosition(cc.p(x,0))
		end	
	else
		g_createListViewItemWidth(self,self.nodes.ListView_item,1,self.reward,self.nodes.Panel_item,handler(self,self.updateItem),#self.reward)
	end
end

function UIActivityTitleTrial:updateItem(item)
	dump(item.data)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count}})
	g_showItemTips(item,{configid = item.data.configid})
	item:addChild(nitem)
end

function UIActivityTitleTrial:openVideo( ... )
	g_openDlgWithName("UIActivityVideo",nil,{self.selectBossIndex})
end

function UIActivityTitleTrial:getReward( ... )
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_EXTREMETRAINING_GETREWARD_REQ)
end

function UIActivityTitleTrial:openHelp()
	g_openDlgWithName("UIRule", nil, {51, self.traCache.sinfo.des})
end

return UIActivityTitleTrial