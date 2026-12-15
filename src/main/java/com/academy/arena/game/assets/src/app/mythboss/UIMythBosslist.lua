--
-- Author: lxx
-- Date: 2019-03-15 15:37:23
-- 神兽试炼攻略
--

local UIMythBosslist = class("UIMythBosslist", UIBase)



function UIMythBosslist:onInit()
	self.csbPath = "res/ccs/UIMythBosslist.csb"
	self:createNode()
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeFunc))
	self.bossIndex = self._args.bossIndex
	self.note = self._args.note
	self.isEasy = self._args.isEasy
	self.bossData = g_tab("TAB_MythBoss", self.bossIndex)
	self.Text_skillDescribeN = g_seekWidgetByName(self._root, "Text_skillDescribeN")
	self.Panel_Sprite_item = g_seekWidgetByName(self._root, "Panel_Sprite_item")
	self.ListView_reward = g_seekWidgetByName(self._root, "ListView_reward")

	self.ListView_noteList = g_seekWidgetByName(self._root, "ListView_noteList")
	self.Panel_player_item = g_seekWidgetByName(self._root, "Panel_player_item")
	self.Panel_title_line = g_seekWidgetByName(self._root, "Panel_title_line")
	self.Text_apply_title = g_seekWidgetByName(self._root, "Text_apply_title")
	g_seekWidgetByName(self._root,"Text_Bossdescribe")
	g_seekWidgetByName(self._root,"Text_recommend")
	g_seekWidgetByName(self._root,"Text_Playback")
	g_seekWidgetByName(self._root,"Text_close")


	if self.isEasy == 1 then
		self.Text_apply_title:setString(g_getStrById(694))
	elseif self.isEasy == 2 then
		self.Text_apply_title:setString(g_getStrById(695))
	else
		self.Text_apply_title:setString(g_getStrById(1534))
	end

	table.sort( self.note, function( a,b )
		return a.power < b.power
	end )

	self:updateBoard()
end



function UIMythBosslist:updateBoard()
	self.Text_skillDescribeN:setString(self.bossData.s_Introduce)

	self.ListView_reward:removeAllItems()
	dump(self.bossData.u_AdviseHero)
	for i,v in ipairs(self.bossData.u_AdviseHero) do
		local item = self.Panel_Sprite_item:clone()
		print("===v",v)
		g_creatItem(nil, item, v)
		self.ListView_reward:pushBackCustomItem(item)
	end

	self.ListView_noteList:removeAllItems()
	for i,v in ipairs(self.note) do
		if i==1 then
			--添加最低战力1条
			local Panel_title_line = self.Panel_title_line:clone()
			local Text_lowest = g_seekWidgetByName(Panel_title_line, "Text_title")
			Text_lowest:setString(g_getStrById(697))
			self.ListView_noteList:pushBackCustomItem(Panel_title_line)
		elseif i==2 then
			--添加最近2条
			local Panel_title_line = self.Panel_title_line:clone()
			local Text_lowest = g_seekWidgetByName(Panel_title_line, "Text_title")
			Text_lowest:setString(g_getStrById(698))
			self.ListView_noteList:pushBackCustomItem(Panel_title_line)
		end

		local playItem = self.Panel_player_item:clone()
		local Image_icon = g_seekWidgetByName(playItem, "Image_icon")
		local Text_fight_num = g_seekWidgetByName(playItem, "Text_fight_num")
		local Text_name = g_seekWidgetByName(playItem, "Text_name")
		local Image_playFight = g_seekWidgetByName(playItem, "Image_playFight", handler(self, self.playFightFunc))
		local Text_lv = g_seekWidgetByName(playItem, "Text_lv")
		Text_lv:setString(v.lv):setLocalZOrder(10)
		
		Image_playFight.battleid = v.battleid
		g_setPlayerIcon(self,Image_icon, v.configid,v.headframe)
		Text_name:setString(v.name)
		Text_fight_num:setString(v.power)
		print("v.configid",v.configid)

		self.ListView_noteList:pushBackCustomItem(playItem)


	end

end


function UIMythBosslist:playFightFunc( sender )
	print(sender.battleid)
	local reader = boss_pb.MSG_BOSS_PLAY_BACK_REQ()
	reader.battleid = sender.battleid
	NetWorkManager.sendMsg(msg_pb.MSGID_BOSS_PLAY_BACK_REQ, reader)
end


function UIMythBosslist:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_BOSS_PLAY_BACK_RESP then
		if reader.returncode == 0 then
			local fightdes = g_getStrById(578)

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
	end
end


function UIMythBosslist:closeFunc( )
	self:close()
end


return UIMythBosslist