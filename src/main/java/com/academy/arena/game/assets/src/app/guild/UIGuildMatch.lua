--
-- Author: lxx
-- Date: 2019-02-15 11:19:44
-- 联盟战斗

local UIGuildMatch = class("UIGuildMatch", UIBase)

function UIGuildMatch:onInit()
	if g_main_home_title then
		g_main_home_title:hide()
	end
	self.csbPath = "res/ccs/UIGuildMatch.csb"
	self:createNode()
	self.Button_back = g_seekWidgetByName(self._root, "Button_back", handler(self, self.closeFunc))
	self.Button_help = g_seekWidgetByName(self._root, "Button_help", handler(self, self.helpFunc))
	self.Button_reward = g_seekWidgetByName(self._root, "Button_reward", handler(self, self.rewardFunc))
	self.Button_log = g_seekWidgetByName(self._root, "Button_log", handler(self, self.logFunc))
	self.Text_fight_num = g_seekWidgetByName(self._root, "Text_fight_num")
	g_seekWidgetByName(self._root, "Button_add", handler(self, self.addRewardTimes))
	g_seekWidgetByName(self._root, "Text_time")
	g_seekWidgetByName(self._root, "Text_title")
	g_seekWidgetByName(self._root, "Text_fight")
	g_seekWidgetByName(self._root, "Text_reward")
	g_seekWidgetByName(self._root, "Text_log")
	
	
	
	self.ListView_mainBoard = g_seekWidgetByName(self._root, "ListView_mainBoard")
	self.ListView_mainBoard:jumpToPercentVertical(100)

	self:initData()  --初始化战斗数据
	self:initList()
	self:updateList()

end

function UIGuildMatch:initData()
	self.levelData = {}
	local index = 1
	local tbData = g_tabSrc("TAB_GuildLevel")
	for k,v in ipairs(tbData) do  
		local _data = v
		
		if _data.Difficulty == index then
			index = index + 1
			table.insert(self.levelData, {name =_data.s_Name, rewards =  _data.u_BloodReward, monster = _data.u_Monster})
		end
	end
end

function UIGuildMatch:initList()
	self.itemLists = {}
	for k,v in pairs(self.levelData) do
		local index = k
		local item = g_seekWidgetByName(self.ListView_mainBoard, "Panel_hero"..k, handler(self, self.touchRoleFunc)) 
		item.index = index
		item.levelid = GuildCache.myGuildData.GuildCopy[index].configid--v.levelid
		item.panel_node = g_seekWidgetByName(item, "Panel_node")
		item.LoadingBar = g_seekWidgetByName(item, "LoadingBar")
		item.Text_load_num = g_seekWidgetByName(item, "Text_load_num")
		item.finishPanel = g_seekWidgetByName(item, "Panel_black")
		item.Panel_no_hero = g_seekWidgetByName(item, "Panel_no_hero")
		item.Text_name = g_seekWidgetByName(item, "Text_name")
		item.reward1 = g_seekWidgetByName(item, "Image_reward1", handler(self, self.getRewardFunc))
		item.reward1.difficulty = index
		item.reward1:ignoreContentAdaptWithSize(true)
		item.reward2 = g_seekWidgetByName(item, "Image_reward2", handler(self, self.getRewardFunc))
		item.reward2.difficulty = index
		item.reward2:ignoreContentAdaptWithSize(true)
		item.reward3 = g_seekWidgetByName(item, "Image_reward3", handler(self, self.getRewardFunc))
		item.reward3.difficulty = index
		item.reward3:ignoreContentAdaptWithSize(true)
		item.Panel_effect1 = g_seekWidgetByName(item, "Panel_effect1")
		local effect = g_playUIeffect(1068, nil, nil, true, -1)
		effect:setScale(1.5)
		effect:setPosition(item.Panel_effect1:getContentSize().width/2, item.Panel_effect1:getContentSize().height/2)
		item.Panel_effect1:addChild(effect)
		item.Panel_effect2 = g_seekWidgetByName(item, "Panel_effect2")
		local effect = g_playUIeffect(1068, nil, nil, true, -1)
		effect:setScale(1.5)
		effect:setPosition(item.Panel_effect2:getContentSize().width/2, item.Panel_effect2:getContentSize().height/2)
		item.Panel_effect2:addChild(effect)
		item.Panel_effect3 = g_seekWidgetByName(item, "Panel_effect3")
		local effect = g_playUIeffect(1068, nil, nil, true, -1)
		effect:setScale(1.5)
		effect:setPosition(item.Panel_effect3:getContentSize().width/2, item.Panel_effect3:getContentSize().height/2)
		item.Panel_effect3:addChild(effect)

		item.Panel_effect_open = g_seekWidgetByName(item, "Panel_effect_open")
		local effect = g_playUIeffect(1112, nil, nil, true, -1)
		effect:setPosition(item.Panel_effect_open:getContentSize().width/2, item.Panel_effect_open:getContentSize().height/2)
		item.Panel_effect_open:addChild(effect)
		self:runActionNode(item)
		table.insert(self.itemLists, item)
	end
	
end


function UIGuildMatch:runActionNode(node)
	local move1 = cc.MoveBy:create(2,cc.p(0,8) )  --cc.EaseRateAction:create()
	local move2 = cc.MoveBy:create(2,cc.p(0,-8)) --cc.EaseRateAction:create()
	local delay = cc.DelayTime:create(math.random(0.1, 0.5))
	local seq = cc.Sequence:create(delay,move1,move2)
	node.action = node:runAction(cc.RepeatForever:create(seq))

end


function UIGuildMatch:updateList()
	for k,v in pairs(self.levelData) do
		local index = k
		local item = self.itemLists[k]
		local _info = GuildCache.getGuildCopyInfoByIndex(index)
		if _info then
			item.Text_name:setString(self.levelData[index].name)
			local _curPercent = 100*_info.progress/10000
			item.LoadingBar:setPercent(100 - _curPercent)
			item.Text_load_num:setString(string.format("%.02f%%", 100 - _info.progress/100) )--
			item.finishPanel:setVisible(_info.progress == 10000)
			item.LoadingBar:setVisible(_info.progress ~= 10000)
			item.Text_load_num:setVisible(_info.progress ~= 10000)
			local isShow = index >GuildCache.myGuildData.curLevel
			item.Panel_no_hero:setVisible(isShow)

			local maxTime = g_tab("TAB_GlobleValue", 112, "Value")
			-- maxTime + GuildCache.myGuildData.buyLevel - g_player.factionlevel_count -- 每天固定次数+购买次数-以挑战次数
			local curTime = g_player.factionlevel_count--剩余次数
			if curTime<0 then
				curTime = 0
			end
			self.Text_fight_num:setString(string.format("%d/%d", curTime, maxTime))
			if isShow then
				item.Text_name:setString("???")
			end

			item.Panel_effect_open:setVisible(index== GuildCache.myGuildData.curLevel )
			

			-- if not isShow and _info.progress ~= 10000  then
			-- 	self:runActionNode(item.panel_node)
			-- end
			

			local percent1 = v.rewards[1][1][1]
			local percent2 = v.rewards[2][1][1]
			local percent3 = v.rewards[3][1][1]
			local isGet1 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3+1)
			local isGet2 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +2)
			local isGet3 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +3)

			if _curPercent>=percent1 then
				item.reward1:setVisible(true)
				if not isGet1 then
					item.reward1:loadTexture("UIGuild (26).png", 1)
					item.Panel_effect1:setVisible(true)
				else
					item.reward1:loadTexture("UIGuild (42).png", 1)
					item.Panel_effect1:setVisible(false)
				end
				item.reward1.isReward = isGet1
			else
				item.reward1:setVisible(false)
				item.Panel_effect1:setVisible(false)
			end
			
			if _curPercent>=percent2 then
				item.reward2:setVisible(true)
				if not isGet2 then
					item.reward2:loadTexture("UIGuild (27).png", 1)
					item.Panel_effect2:setVisible(true)
				else
					item.reward2:loadTexture("UIGuild (43).png", 1)
					item.Panel_effect2:setVisible(false)
				end
				item.reward2.isReward = isGet2
			else
				item.reward2:setVisible(false)
				item.Panel_effect2:setVisible(false)
			end
			
			if _curPercent>=percent3 then
				item.reward3:setVisible(true)
				if not isGet3 then
					item.reward3:loadTexture("UIGuild (28).png", 1)
					item.Panel_effect3:setVisible(true)
				else
					item.reward3:loadTexture("UIGuild (44).png", 1)
					item.Panel_effect3:setVisible(false)
				end
				item.reward3.isReward = isGet3
			else
				item.reward3:setVisible(false)
				item.Panel_effect3:setVisible(false)
			end
		end
	end

end

function UIGuildMatch:getRewardFunc( sender )
	if sender.isReward then
		return
	end
	local name = sender:getName()
	local reader = faction_pb.MSG_FACTION_LEVEL_AWARD_REQ()
	reader.difficulty = sender.difficulty
	if name == "Image_reward1"  then
		reader.index=1
	elseif name == "Image_reward2" then
		reader.index=2
	elseif name == "Image_reward3" then
		reader.index=3
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_AWARD_REQ, reader)
end


function UIGuildMatch:touchRoleFunc(sender)
	self.fightIndex = sender.index
	-- print(self.levelData[self.fightIndex].name)
	local progress = GuildCache.getGuildCopyInfoByIndex(sender.index).progress
	if sender.index== GuildCache.myGuildData.curLevel and progress ~= 10000 then
		local maxTime = g_tab("TAB_GlobleValue", 112, "Value")
		local curTime = g_player.factionlevel_count
		if curTime ==0  then
			g_showTipsById(539)
		else
			print("发起战斗：：：：", sender.levelid, sender.index)
			g_openDlgWithName("UILineup",nil,{7, GuildCache.myGuildData.GuildCopy[sender.index].configid})
		end
		
	else
		print("没有开启或完成的关卡")
	end

end

function UIGuildMatch:helpFunc()
	g_openDlgWithName("UIGuildRule", nil, {8})
end

function UIGuildMatch:rewardFunc()
	g_openDlgWithName("UIGuildReward")
end

function UIGuildMatch:logFunc()
	g_openDlgWithName("UIGuildLog")
end

function UIGuildMatch:closeFunc()
	self:close()
end

function UIGuildMatch:onExit()
	if g_main_home then
		g_main_home:show()
	end
end

function UIGuildMatch:addRewardTimes()
	g_openDlgWithName("UIGuildHint")
end

function UIGuildMatch:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_LEVEL_RESP then
		if reader.returncode == 0 then
			-- g_loadingFightRes(reader.data)
			g_main_home:hide()
			g_main_home_title:hide()
			local fightdes = self.levelData[self.fightIndex].name

			local args = {
				battteData = {reader.data},
				parentUI = self,
				isReplay = false,
				award = {},
				fightDes = fightdes,
				otherReward = otherReward,
				otherData = otherData
			}
			g_showFightUI(args)
		end
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_UPDATE_RESP then --联盟战斗刷新
		if reader.returncode == 0 then
			self:updateList()
		end
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_AWARD_RESP then --领取奖励
			if reader.returncode == 0 then
				HistoryCache.checkAward(reader.award)
				self:updateList()
			end
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_BUY_RESP then
		self:updateList()
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self:updateList()
	end
end

return UIGuildMatch
