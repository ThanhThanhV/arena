-- 试炼
local UIActivityTitleFight = class('UIActivityTitleFight', ActBase)

function UIActivityTitleFight:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleFight.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_rank, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.touchHandler))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UIActivity/activity_fight_315141.png",self)
	self.nodes.Image_hero_show:hide()

	local localbosslist = GameUserDefault.getString('activity_bosslist')
	if localbosslist ~= '' then
		local localstr = string.split(localbosslist, '_')
		if tonumber(localstr[1]) == tonumber(os.date("%j",g_server_time)) then
			local activity_bosslist = strToTable(localstr[2])
			local showbossid = 3
			for j,tria in ipairs(g_tabSrc('TAB_Trial')) do
				if tria.GroupId == activity_bosslist[showbossid].groupid and activity_bosslist[showbossid].worldlv >= tria.u_WorldLevelAverage[1] and activity_bosslist[showbossid].worldlv <= tria.u_WorldLevelAverage[2] then
					local SkinId = g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'SkinId')
					if SkinId > 0 then
						g_loadTextureByCode(self.nodes.Image_hero_show, 'res/icon/HeroSee/herosee_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..g_tab('TAB_Skin', SkinId, 's_ModelId')..'.png',self) 
					else
						g_loadTextureByCode(self.nodes.Image_hero_show, 'res/icon/HeroSee/herosee_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..'.png',self) 
					end
					g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UIActivity/activity_fight_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..'.png',self) 
					break
				end
			end
			self.nodes.Image_hero_show:show()
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_REQ)
end

function UIActivityTitleFight:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TRIAL_RESP and reader.returncode == 0 then
		self.reader = reader
		if self.oriargs and self.oriargs.argback then
			if g_manager:find('UIActivityTitleFighting') then
				g_manager:find('UIActivityTitleFighting'):drawUI()
			else
				g_openDlgWithName('UIActivityTitleFighting',DlgManager._ui,{aviewbase = self.aviewbase, argback = self.oriargs.argback},9999)
			end
		end
		self:DrawUI()
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_SAVE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_REQ)
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_BOX_RESP and reader.returncode == 0 then
		self.reader.boxmark = reader.boxmark
		self:DrawUI()
	end
end

function UIActivityTitleFight:DrawUI()
	local sdata = g_FormatUnixTime2Date(self.reader.sinfo.starttime)
	local edata = g_FormatUnixTime2Date(self.reader.sinfo.endimte)
	self.nodes.Text_times:setString(string.format(g_getStrById(2092), sdata.month, sdata.day, edata.month, edata.day))
	if self.reader.myrank.rank > 0 then
		self.nodes.Text_des_num_2:setString(self.reader.myrank.rank..'%')
	else
		self.nodes.Text_des_num_2:setString(g_getStrById(624))
	end
	self.nodes.Text_des_num_1:setString(self.reader.myrank.value)
	self.nodes.ListView_item:removeAllChildren()
	self.nodes.Text_no_reward:show()
	table.sort(self.reader.rankreward, function(a, b)
		if a.rankmax ~= b.rankmax then
			return a.rankmax < b.rankmax
		end
	end)
	if self.reader.myrank.rank > 0 then
		for i,v in ipairs(self.reader.rankreward) do
			local rank = v
			if self.reader.myrank.rank <= rank.rankmax then
				local Panel_item = self.nodes.Panel_item:clone()
				g_showItemTips(Panel_item, {configid = rank.award[1].configid, netData = {count = rank.award[1].count}})
				Panel_item:addChild(G_ItemAll:icon({configid = rank.award[1].configid, netData = {count = rank.award[1].count}}))
				self.nodes.ListView_item:pushBackCustomItem(Panel_item)
				self.nodes.Text_no_reward:hide()
				break
			end
		end
	end
	local bosslist = {}
	for i,v in ipairs(self.reader.bosslist) do
		local trial = {}
		trial.groupid = v.groupid
		trial.worldlv = v.worldlv
		table.insert(bosslist, trial)
	end
	local bossliststr = tableToStr(bosslist)
	local localbosslist = GameUserDefault.getString('activity_bosslist')
	if localbosslist == '' then
		GameUserDefault.setString('activity_bosslist', os.date("%j",g_server_time)..'_'..bossliststr)
	else
		local localstr = string.split(localbosslist, '_')
		if tonumber(localstr[1]) ~= os.date("%j",g_server_time) then
			GameUserDefault.setString('activity_bosslist', os.date("%j",g_server_time)..'_'..bossliststr)
		end
	end
	local showbossid = 3
	for j,tria in ipairs(g_tabSrc('TAB_Trial')) do
		if tria.GroupId == self.reader.bosslist[showbossid].groupid and self.reader.bosslist[showbossid].worldlv >= tria.u_WorldLevelAverage[1] and self.reader.bosslist[showbossid].worldlv <= tria.u_WorldLevelAverage[2] then
			local SkinId = g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'SkinId')
			if SkinId > 0 then
				g_loadTextureByCode(self.nodes.Image_hero_show, 'res/icon/HeroSee/herosee_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..g_tab('TAB_Skin', SkinId, 's_ModelId')..'.png',self) 
			else
				g_loadTextureByCode(self.nodes.Image_hero_show, 'res/icon/HeroSee/herosee_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..'.png',self) 
			end
			g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UIActivity/activity_fight_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..'.png',self) 
			break
		end
	end
	self.nodes.ListView_reward:removeAllChildren()
	g_centerDrawAward(self.reader.previewreward, self.nodes.ListView_reward, self.nodes.Panel_item)
	self.nodes.Text_last_num:setString(self.reader.count - self.reader.remaincount)
	self:remReddot(self.nodes.Button_challenge)
	if ActivityCache.reddotSgmdata(self.reader) then
		self:addReddot(self.__cname, self.nodes.Button_challenge, -2, -2, nil, 1, nil, nil, 'noinsert')
	end
	self:showReddot()
	self.nodes.Image_hero_show:show()
end

function UIActivityTitleFight:touchHandler(sender)
	if sender == self.nodes.Button_tips then
		g_openDlgWithName("UIRule",nil,{28, self.reader.sinfo.des})
	elseif sender == self.nodes.Button_rank then
		g_openDlgWithName('UIActivityTitleFightRank', nil, {type = 1, index = 1})
	elseif sender == self.nodes.Button_challenge then
		g_openDlgWithName('UIActivityTitleFighting',DlgManager._ui,{aviewbase = self.aviewbase},9999)
	end
end

return UIActivityTitleFight