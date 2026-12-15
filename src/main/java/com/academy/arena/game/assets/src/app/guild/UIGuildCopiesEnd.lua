--公会副本挑战
local UIGuildCopiesEnd = class("UIGuildCopiesEnd", UIBase)

function UIGuildCopiesEnd:onInit()
	self.csbPath = 'res/ccs/UIGuildCopiesEnd.csb'
	self:createNode()
	self.u_delayTime = 0.2 + g_now_time()
	self.award = self._args.award
	self.leveleid = self._args.leveleid
	self.sweepHurt = self._args.sweepHurt
	self.notes = self._args.notes

	if self.sweepHurt then --扫荡弹框
		self.nodes.Button_data:hide()
	end

	self:initUI()
	
	-- local reader = faction_pb.MSG_FACTION_LEVEL_LIST_REQ() 
	-- reader.levelid:append(self.leveleid)
 --    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ,reader)

    self:drawUI(GuildCache.levelLog[self.leveleid])

 	local time = g_tab("TAB_GlobleValue",10001,"Value")
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        self:closeUI()
    end)
    self:runAction(cc.Sequence:create(delay,cal))

 	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.Panel_win_effect)
    AudioUtils.playEffect("win") 
end

function UIGuildCopiesEnd:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))
	g_seekWidgetByName(self._root, 'Button_data', handler(self, self.showLoglist))

	g_seekWidgetByName(self._root, 'Text_des')
	g_seekWidgetByName(self._root, 'Text_data')

	self.Text_fight_fun = g_seekWidgetByName(self._root, 'Text_fight_fun')
	self.Text_hurt_num = g_seekWidgetByName(self._root, 'Text_hurt_num')
	self.Text_devotion_num = g_seekWidgetByName(self._root, 'Text_devotion_num')
	self.Text_gold_num = g_seekWidgetByName(self._root, 'Text_gold_num')
	self.Image_devotion = g_seekWidgetByName(self._root, 'Image_devotion')
	self.Image_gold = g_seekWidgetByName(self._root, 'Image_gold')
	self.Panel_hero = g_seekWidgetByName(self._root, 'Panel_hero')
	
	self.Panel_win_effect = g_seekWidgetByName(self._root, 'Panel_win_effect')

	g_loadTextureByCode(self.Image_devotion, 'res/icon/Item/item_8007.png',self)
	g_loadTextureByCode(self.Image_gold, 'res/icon/Item/item_8001.png',self)
end

function UIGuildCopiesEnd:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTION_LEVEL_LIST_RESP and reader.returncode == 0 then --请求副本进度
		self:drawUI(reader.level[1])
	end
end

function UIGuildCopiesEnd:drawUI(level)
	
	if level == nil then
		print('无副本数据')
		return
	end

	local log = nil
	for i,v in ipairs(level.loglist) do
		if v.playerid == g_player.id then
			log = v
			break
		end
	end
	if log == nil then
		print('无最佳数据')
		if #g_tabSrc("TAB_GuildLevel") <= self.leveleid then
			self:close()
		end
		return
	end
	self.log = log

	self.Text_fight_fun:setString(string.format(g_getStrById(179), g_getStrById(636)))
	if self.sweepHurt then
		self.Text_hurt_num:setString(self.sweepHurt)
	else
		local tolhurt = 0
		for i,v in ipairs(self.notes) do
			if v.atk == 1 then
				tolhurt = tolhurt + v.hurt
			end
		end
		self.Text_hurt_num:setString(tolhurt)
	end
	
	self.Text_devotion_num:setString(0)
	self.Text_gold_num:setString(0)

	for i,v in ipairs(self.award) do
		if v.configid == 8007 then
			self.Text_devotion_num:setString(v.count)
		elseif v.configid == 8001 then
			self.Text_gold_num:setString(v.count)
		end
	end

	local note = nil
	for i,v in ipairs(log.note) do
		if v.atk == 1 then
			if note == nil then
				note = v
			elseif v.hurt > note.hurt then
				note = v
			end
		end
	end
	print('最佳输出：', 'configid:', note.configid, 'note.star:', note.star, 'note.lv:', note.lv)
	self.Panel_hero:removeAllChildren()
	self.Panel_hero:addChild(G_ItemAll:icon({configid = note.configid,netData = {star = note.star, lv = note.lv}}))
end

function UIGuildCopiesEnd:showLoglist()
	g_openDlgWithName("UIFightData",nil,{battledata = self._args.battleData, notes = self.log.note, leftName = g_player.name, rightName = g_tab('TAB_GuildLevel', self.leveleid, 's_Name')})
end

function UIGuildCopiesEnd:closeUI()
	if g_now_time() < self.u_delayTime then
        return
    end
	if GuildCache.myGuildData.killed == true then
		g_openTips(string.format(g_getStrById(1179), g_tab('TAB_GuildLevel', self.leveleid, 's_Name')))
	end

	self:close()
end

return UIGuildCopiesEnd