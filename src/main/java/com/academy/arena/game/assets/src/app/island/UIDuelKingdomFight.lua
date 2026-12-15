local UIDuelKingdomFight = class("UIDuelKingdomFight",UIBase)

function UIDuelKingdomFight:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomFight.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_change",handler(self,self.showChange))
	g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	self.Image_bg_1 = g_seekWidgetByName(self._root,"Image_bg_1")
	self.Text_17 = g_seekWidgetByName(self._root,"Text_17")
	self.Panel_team = g_seekWidgetByName(self._root,"Panel_team")
	self.Panel_data = g_seekWidgetByName(self._root,"Panel_data")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.curLevel = self._args.curLevel
	self.curIndex = self._args.curIndex
	self.alllevel = self._args.alllevel
	self.grade = self._args.grade
	dump(self.curLevel)
	dump(self.curIndex)
	DuelkingCache.curIndex = self._args.curIndex
	DuelkingCache.curLevel = self._args.curLevel
	self:drawUI()
	
end

function UIDuelKingdomFight:drawUI()
	self.Text_17:setString(self.alllevel[self.curIndex].s_Name)
	self.Monster = {}
	for i,v in ipairs(self.alllevel) do
		if i == self.curIndex then
			self.kingminstar = v.u_Star
			self.Monster = v.u_Monster
		end
	end
	for i,v in ipairs(self.Monster) do
		dump(v)
		local Panel_team = self.Panel_team:clone()
		local ListView_hero = g_seekWidgetByName(Panel_team,"ListView_hero")
		local Text_team = g_seekWidgetByName(Panel_team,"Text_team")
		local power = 0
		for _i,_v in ipairs(v) do
			local item = self.Panel_hero:clone()
			local monster =  table.clone( g_tab("TAB_Monster",_v[1]))
            monster.star = monster.InitialStar
            power = power + monster.MonsterFightValue
			local nitem = G_ItemAll:icon({configid = _v[1],netData = monster})
			item:addChild(nitem)
			ListView_hero:pushBackCustomItem(item)
		end
		local Text_zhanli = g_seekWidgetByName(Panel_team,"Text_zhanli")
		Text_zhanli:setString(power)
		Text_team:setString(g_getStrById(3598 + i))
		self.nodes.ListView_team_data:pushBackCustomItem(Panel_team)
	end
	local Panel_data = self.Panel_data:clone()
	for i=1,5 do
		local Text_data = g_seekWidgetByName(Panel_data,"Text_data_"..i)
		if i == 1 and DuelkingCache.duelking[self.curLevel].randskill[i] then
			local Image_random_bg = g_seekWidgetByName(Panel_data,"Image_base_bg")
			Image_random_bg:loadTexture("ui_duelkingdomfight_3.png",1)
			local Text_random = g_seekWidgetByName(Image_random_bg,"Text_base")
			Text_random:setString(g_getStrById(3531))
			Text_data:setColor(g_getColorOfRGB("BB5103"))
			local des = g_tab("TAB_Skill",DuelkingCache.duelking[self.curLevel].randskill[i],"s_Describe")
			Text_data:setString(des)
		else
			dump(i)
			local Image_random_bg = g_seekWidgetByName(Panel_data,"Image_random_bg_"..i - 1)
			local Text_random = g_seekWidgetByName(Image_random_bg,"Text_random")
			if DuelkingCache.duelking[self.curLevel].randskill[i] then
				Image_random_bg:loadTexture("ui_duelkingdomfight_4.png",1)
				Text_random:setString(g_getStrById(3532))
				Text_data:setColor(g_getColorOfRGB("BB5103"))
				local des = g_tab("TAB_Skill",DuelkingCache.duelking[self.curLevel].randskill[i],"s_Describe")
				Text_data:setString(des)
			else
				Image_random_bg:loadTexture("ui_duelkingdomfight_5.png",1)
				Text_data:setColor(g_getColorOfRGB("686868"))
				Text_random:setString(g_getStrById(3533))
				Text_data:setString(g_getStrById(3569))
			end
		end
		g_setLabelScale(Text_data)
	end
	self.nodes.ListView_team_data:pushBackCustomItem(Panel_data)
end

function UIDuelKingdomFight:updateItem(item)

end

function UIDuelKingdomFight:showChange()
	dump("挑战层数",self.curLevel)
	dump("挑战关卡",self.curIndex)
	g_openDlgWithNameMore("UILine",DlgManager._ui,{
        _type = GameConst.FIGHT_TYPE_17000,
        line_type = 23,
        linein = true,
        uifrom = 'UIDuelKingdom',
        rightName = self.alllevel[self.curIndex].s_Name,
        uifromZOrder = DlgManager._ui,
        curIndex = self.curIndex,
        curLevel = self.curLevel,
        monsterNum = DuelkingCache.getduiwu(),
        kingminstar = self.kingminstar
    })
    self:close()
end

function UIDuelKingdomFight:getHero(id)
	dump(id)
	 for i,v in ipairs(HeroCache.heroInfo) do
		if v.id == id then
			return v.configid
		elseif id == 0 then
			return 0
		end
	end
end


function UIDuelKingdomFight:fight()
	dump("挑战层数",self.curLevel)
	dump("挑战关卡",self.curIndex)
	if not DuelkingCache.isHeroLine(g_player.lineups[23]) then
		self:showChange()
		return
	end
	self.monsterNum = DuelkingCache.getduiwu()

	if DuelkingCache.duelking[self.curLevel].levelid == 0 then
		for _i,_v in ipairs(g_player.lineups[23]) do
			if _i > self.monsterNum then
				break
			end
			dump("发送次数",_i)
	        local reader = duelking_pb.MSG_DUELKING_SAVELINE_REQ()
	        reader.floorid = self._args.curLevel
	        dump("发送的英雄数量",#_v.heroid)
	        dump(_v.heroid)
	        for i,v in ipairs(_v.heroid) do
	        	local configid = DuelkingCache.getHero(v)
	            reader.lines.heroid:append(configid)
	            if DuelkingCache.duelking[self.curLevel].reliefer  and DuelkingCache.duelking[self.curLevel].reliefer == configid and DuelkingCache.ishelpHero then
	            	reader.lines.reliefer = configid
	            	reader.lines.relieferpos = i
	            end
	        end
	        reader.lines.formationid = _v.formationid
	        reader.lines.index = _v.index
	        reader.lines.linetype = 1
	        NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SAVELINE_REQ,reader)
		end
	else
		local reader = duelking_pb.MSG_DUELKING_CHALLENGE_REQ()
		reader.floorid = self.curLevel
		reader.levelid = self.curIndex
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_CHALLENGE_REQ,reader)
	end
end

function UIDuelKingdomFight:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_DUELKING_GETLINELIST_RESP and reader.returncode == 0 then
		-- printLog(reader)
    elseif msgid == msg_pb.MSGID_DUELKING_SAVELINE_RESP and reader.returncode == 0 then
    	local reader = duelking_pb.MSG_DUELKING_CHALLENGE_REQ()
		reader.floorid = self.curLevel
		reader.levelid = self.curIndex
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_CHALLENGE_REQ,reader)

    elseif msgid == msg_pb.MSGID_DUELKING_CHALLENGE_RESP and reader.returncode == 0 then
    	print(reader.result)
    	printLog(reader.death)
    	print(reader.round)
    	for i,v in ipairs(reader.death) do
    		printLog(v)
    	end
    	for i,v in ipairs(reader.round) do
    		printLog(v)
    	end
    	if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_17000) then
            return
        end
        g_manager:find("UIMainHome"):show()
        -- g_closeDlgWithName('UIAllHeroFight')
        if g_manager:find("UIDuelKingdomFight") then
            g_manager:find("UIDuelKingdomFight"):hide()
        end
        self:hide()
        local datalist = {}
        for i,v in ipairs(reader.data) do
            table.insert(datalist, UILine:getBattleData({data = v}))
        end
    	FightCache.calFightTimes(
            datalist[1],
            GameConst.FIGHT_TYPE_17000,
            g_player.name,
            g_player.name,
            self.alllevel[self.curIndex].s_Name,
            reader.award,
            {
                datalist = datalist,
                dataIndex = 1,
                award = reader.award
            },
            datalist,
            1
        )
        FightCache.setBattleData(datalist[1],1,1,datalist,1)
    	g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_17000,
            line_type = 23,
            uifrom = 'UIDuelKingdom',
            uifromZOrder = DlgManager._ui,
            uifromZedOrder = 9999,
            rightname = nil,
            curIndex = self.curIndex,
	        curLevel = self.curLevel,
	        award = reader.award,
			score = reader.score,
			death  = reader.death,
		    round = reader.round,
			result = reader.result,
			complete = reader.complete,
	        monsterNum = DuelkingCache.getduiwu(),
	        kingminstar = self.kingminstar
        })
        self:close()
	end

end

return UIDuelKingdomFight