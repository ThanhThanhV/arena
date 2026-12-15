--公会副本排名
local UIGuildCopiesRank = class("UIGuildCopiesRank", UIBase)

function UIGuildCopiesRank:onInit()
	self.csbPath = 'res/ccs/UIGuildCopiesRank.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_26.png",self)
	self.loglist = self._args.loglist

	self:initUI()
	self:drawList()
end

function UIGuildCopiesRank:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))


	g_seekWidgetByName(self._root, 'Text_des_1')
	g_seekWidgetByName(self._root, 'Text_des_2')
	g_seekWidgetByName(self._root, 'Text_des_3')
	g_seekWidgetByName(self._root, 'Text_des_4')

	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, g_seekWidgetByName(self._root, 'Panel_hero_'..i))
	end

	self.Panel_guild_my = g_seekWidgetByName(self._root, 'Panel_guild_my')
	self.ListView_guild_rank = g_seekWidgetByName(self._root, 'ListView_guild_rank')
	self.Panel_guild_show = g_seekWidgetByName(self._root, 'Panel_guild_show')
	self.Image_rank_my = g_seekWidgetByName(self._root, 'Image_rank_my')
	self.Text_rank_my = g_seekWidgetByName(self._root, 'Text_rank_my')
	self.Text_my_name = g_seekWidgetByName(self._root, 'Text_my_name')
	self.Text_fight_my = g_seekWidgetByName(self._root, 'Text_fight_my')
	self.Image_no_list = g_seekWidgetByName(self._root, 'Image_no_list')
end

function UIGuildCopiesRank:drawList()
	self.Image_rank_my:hide()
	self.Text_rank_my:show()
	self.Text_rank_my:setString(g_getStrById(624))
	self.Text_my_name:setString(g_player.name)
	self.Text_fight_my:setString(0)
	for i=1,3 do
		g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
	end
	if self.loglist ~= nil and #self.loglist > 0 then
		self.Image_no_list:hide()
		g_createListViewItem(self,self.ListView_guild_rank,1,self.loglist,self.Panel_guild_show,handler(self,self.updateItem),#self.loglist,nil,nil,nil,nil)
	else
		self.Image_no_list:show()
	end
end

function UIGuildCopiesRank:updateItem(item)
	-- dump(item.data)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Text_player_lv = g_seekWidgetByName(item, 'Text_player_lv')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_fight_num = g_seekWidgetByName(item, 'Text_fight_num')
	local Button_click = g_seekWidgetByName(item, 'Button_click')
	local Text_click = g_seekWidgetByName(item, 'Text_click')
	local Button_replay = g_seekWidgetByName(item, 'Button_replay')
	local Button_data = g_seekWidgetByName(item, 'Button_data')

	Button_replay.data = item.data
	Button_data.data = item.data
	Button_click.data = item.data
	Button_click.index = item.index
	self:addTouchEventListenerWithType(Button_replay, handler(self, self.replayTouch))
	self:addTouchEventListenerWithType(Button_data, handler(self, self.dataTouch))
	self:addTouchEventListenerWithType(Button_click, handler(self, self.clickTouch))

	print("-=-==-=-=-=-=-=-==-gray",item.data.praised)

	if Button_click:getChildByTag(99999) then
		Button_click:getChildByTag(99999):removeFromParent()
	end
	if item.data.praised > 0 then
		local click = Button_click:clone()
		click:setTag(99999)
		click:setLocalZOrder(999)
		click:setAnchorPoint(0.5, 0.5)
		click:setPosition(Button_click:getContentSize().width / 2, Button_click:getContentSize().height / 2)
		click:addTo(Button_click)
		click:setOpacity(1)
		self:addTouchEventListenerWithType(click, function()
			g_showTipsById(1173)
		end)
		g_gray(Button_click)
	else
		g_disGray(Button_click)
	end

	local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
		Button_click:show()
		Text_click:setString(item.data.praise)
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
		Button_click:hide()
	end
	Text_player_lv:setString(item.data.lv)
	-- g_loadTextureByCode(Image_player_head, 'res/icon/HeroHead/herohead_'..item.data.headid..'.png')
	-- g_loadTextureByCode(Image_player_head, 'res/icon/HeroHead/herohead_1001.png')
	g_setPlayerIcon(self,Image_player_head, item.data.headid, item.data.headframe)
	Text_all_name:setString(g_name_decode(item.data.name))
	Text_fight_num:setString(g_getBigNumString(item.data.hurtsum))

	--三甲
	if item.index <= #self.Panel_hero then
		local Panel_hero = g_seekWidgetByName(self.Panel_hero[item.index], 'Panel_hero')
		local Text_guild_name = g_seekWidgetByName(self.Panel_hero[item.index], 'Text_guild_name')
		Panel_hero:removeAllChildren()
		local effect = GameEffect.createEffect(self,0, g_Modelid(item.data.modelid), nil, nil, false, true)
		-- local effect = GameEffect.createEffect(self,3, 1001, nil, nil, false, true)
		effect:setScale(0.3)
		effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
		effect:setAnimation(0,"holdon",true)
		effect:addTo(Panel_hero)
		Text_guild_name:setString(g_name_decode(item.data.name))
	end

	--自己
	if item.data.playerid == g_player.id then
		if item.index <= 3 then
			self.Image_rank_my:show()
			self.Image_rank_my:loadTexture('number_'..item.index..'.png', 1)
			self.Text_rank_my:hide()
		else
			self.Image_rank_my:hide()
			self.Text_rank_my:show()
			self.Text_rank_my:setString(item.index)
		end
		self.Text_my_name:setString(g_name_decode(item.data.name))
		self.Text_fight_my:setString(g_getBigNumString(item.data.hurtsum))
	end
end

function UIGuildCopiesRank:replayTouch(sender)
	-- local reader = faction_pb.MSG_FACTION_LEVEL_PLAY_BACK_REQ()
	-- reader.battleid = sender.data.battleid
	-- NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_PLAY_BACK_REQ, reader)
	g_fightVideo(sender.data.battleid)
end

function UIGuildCopiesRank:dataTouch(sender)
	g_openDlgWithName("UIFightData",nil,{battleid = sender.data.battleid, notes = sender.data.note,leftName = sender.data.name, rightName = g_tab('TAB_GuildLevel', sender.data.levelid, 's_Name')})
end

function UIGuildCopiesRank:clickTouch(sender)
	if sender.data.playerid == g_player.id then
		g_showTipsById(1185)
		return
	end

	if sender.data.praised == 1 then
		g_showTipsById(1173)
		return
	end
	sender:setTouchEnabled(false)

	local reader = faction_pb.MSG_FACTION_LEVELPRAISE_REQ()
	reader.ptype = 70001
	reader.roleid = sender.data.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVELPRAISE_REQ, reader)
end

function UIGuildCopiesRank:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_LEVEL_PLAY_BACK_RESP then
		if reader.returncode == 0 then
			self.battleData = reader.data
			g_openDlgWithNameMore("UIFight",DlgManager._ui,{battleData = reader.data})
			self:close()
		end
	elseif msgId == msg_pb.MSGID_FACTION_LEVELPRAISE_RESP then
		if reader.returncode == 0 then
			-- g_openDlgWithName("UIReward", nil, reader.award)
			for i,v in ipairs(reader.award) do
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end
			for i,v in ipairs(self.ListView_guild_rank.cells) do
				if v.data.playerid == reader.roleid then
					v.data.praise = v.data.praise + 1
					v.data.praised = 1
					g_seekWidgetByName(v, 'Text_click'):setString(v.data.praise)
					self:updateItem(v)

					for i,v in ipairs(GuildCache.myGuildData.GuildCopy) do
						if v.levelid == GuildCache.myGuildData.curLevel then
							for i_,v_ in ipairs(v.loglist) do
								if v_.playerid == reader.roleid then
									v_.praise = v_.praise + 1
									break
								end
							end
							break
						end
					end

					break
				end
			end
		else
			-- g_showTipsById(1173)
		end
	end
end

function UIGuildCopiesRank:closeUI()
	g_openDlgWithName('UIGuildCopies')
	self:close()
end

return UIGuildCopiesRank