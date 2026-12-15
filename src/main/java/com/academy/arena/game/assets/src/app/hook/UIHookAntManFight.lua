local UIHookAntManFight = class("UIHookAntManFight",UIBase)

function UIHookAntManFight:onInit()
	self.csbPath = "res/ccs/UIHookAntManFight.csb"
	self:createNode()
	self.level = self._args.level
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	self.Panel_mine = g_seekWidgetByName(self._root,"Panel_mine")
	self.CheckBox = g_seekWidgetByName(self._root,"CheckBox",handler(self,self.jumpAction))
	self.Button_changes = {}
	for i=1,2 do
		local btn = g_seekWidgetByName(self._root,"Button_change_"..i,handler(self,self.changeLine))
		if not CrosspvpCache.islinehasHero(33) then
			btn:hide()
		end
		btn.index = i
		table.insert(self.Button_changes,btn)
	end
	self.skillbg = {}
	for i=1,3 do
		local Image_ant_skill_bg = g_seekWidgetByName(self.nodes.Panel_enemy,"Image_ant_skill_bg_"..i)
		local Image_ant_bg      = g_seekWidgetByName(self.nodes.Panel_enemy,"Image_ant_bg_"..i)
		local Image_ant_head = g_seekWidgetByName(Image_ant_bg,"Image_ant_head")
		g_loadTextureByCode(Image_ant_head,"res/icon/HeroHead/herohead_"..(107 + i)..".png",self)
		table.insert(self.skillbg,Image_ant_skill_bg)
	end
	self.isJump = false
    if GameUserDefault.getString(g_player.id.."UIHookAntManFight") ~= "" and GameUserDefault.getString(g_player.id.."UIHookAntManFight") == "1" then
        self.isJump = true
    end
    dump(self._args.levelDate)
    self.CheckBox:setSelected(self.isJump)
	self:initLineup()
	self:drawUI()
	self:setPlayerHero()
end

function UIHookAntManFight:initLineup()
	local isHaveLine = true
	local linetype = 33
	g_player.lineups[33][1].index = 0
	for m=1,3 do
		if #g_player.lineups[33] < m then
			g_player.lineups[linetype][m] = PlayerCache.getEmptyLine() 
			g_player.lineups[linetype][m].lineuptype = 33
			g_player.lineups[linetype][m].index = m - 1
		end
	end
end

function UIHookAntManFight:drawUI()
	self.nodes.Text_1:setString(string.format( g_getStrById(614),self.level))
	for i,v in ipairs(self.skillbg) do
		local Image_skill = g_seekWidgetByName(v,"Image_skill")
		local skillid = g_tab("TAB_HunterAnt",self.level,"u_Skill")
		local localskill = g_tab("TAB_Skill",skillid[i][1])
		g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..localskill.Icon..".png",self)
		UIBase:addTouchEventListenerWithType(v,function()
				g_openDlgWithName("UITipsSkill",DlgManager._tips,{localskill.GroupID,localskill.Level})
			end)
	end
	if not self:islinehasHero(33) then
		g_gray(self.Button_fight)
	end
end

function UIHookAntManFight:setPlayerHero()
	local allHeroListView ={}
	self.ListViews = {}
	self.Text_powers = {}
	for i=1,3 do
		local line = {}
		local ListView = g_seekWidgetByName(self.Panel_mine,"ListView_"..i + 3)
		local Button = g_seekWidgetByName(self.Panel_mine,"Button_"..i)
		local Text_num = g_seekWidgetByName(self.Panel_mine,"Text_num_"..i)
		local power = 0
		Button.index = i
		UIBase:addTouchEventListenerWithType(Button,function(sender)
			dump(sender.index)
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
		        _type = GameConst.FIGHT_TYPE_2004,
		        line_type = 33,
		        uifrom = 'UIHookAntManFight',
		        page = 1,
		        levelData = self._args.levelData,
		        level = self.level,
		        dataIndex = 1,
		        line_index = i,
		        uifromZOrder = DlgManager._border,
		        uifromParams = {level = self.level,levelData = self._args.levelData},
		        monsterNum = sender.index
		    })
		    self:close()
		end)
		if not self:islinehasHero(33) then
			local data = {}
			for i=1,6 do
				local info = {}
				info.configid = 11202
				info.block = true
				table.insert(data,info)
			end
			Text_num:setString(0)
			self:drawHero(self.nodes.Panel_hero,ListView,data)
		else
			if g_player.lineups[33][i] then
				local linehero = g_player.lineups[33][i]
				for _i,_v in ipairs(linehero.heroid) do
					if _v ~= 0 then
						local hero = HeroCache.getHeroInfo(_v)
						power = hero.fight + power
						table.insert(line,hero)
					end
				end
				if linehero.relieferid ~= 0 then
					local hero = HeroCache.getHeroInfo(linehero.relieferid)
					power = hero.fight + power
					hero.relieferid = linehero.relieferid
					table.insert(line,hero)
				end

				self:drawHero(self.nodes.Panel_hero,ListView,line)
			end
			Text_num:setString(power)
			ListView.power = power
			ListView.Text_num = Text_num
			if #self.ListViews < 3 then
				table.insert(self.Text_powers,Text_num)
				table.insert(self.ListViews,ListView)
			end
		end
	end

end

function UIHookAntManFight:drawHero(item,listView,data)
	local args = {
	    parentUI = self, -- 父节点
	    listView = listView, -- 列表
	    num = 3, --每行多少列
	    datas = data, --所有数据
	    item = item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIHookAntManFight:jumpAction()
	-- if CrosspvpCache.challenge_count < g_tab("TAB_GlobleValue",10378,"Value") then
	-- 	self.CheckBox:setSelected(true)
	-- 	g_showTipsById(4208)
	-- 	return
	-- end
	self.isJump = not self.isJump
    self:delayFunc(function ()
        self.CheckBox:setSelected(self.isJump)
	    if self.isJump then
	        GameUserDefault.setString(g_player.id.."UIHookAntManFight","1")
	    else
	        GameUserDefault.setString(g_player.id.."UIHookAntManFight","0")    
	    end
    end)

end


function UIHookAntManFight:upDateList(item)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData =  item.data,reliefer = item.data.relieferid})
	if item.data.relieferid or item.data.wtype == 5 then
		nitem.nodes.Image_help_player:show()
	end
	if item.data.block then
		nitem.Image_race_type:hide()
		nitem.Text_lv:hide()
		nitem.Panel_star:hide()
		nitem.Image_bg:loadTexture("quality_bg_0.png",1)
		g_gray(nitem.Image_icon)
		g_loadTextureByCode(nitem.Image_icon,"res/icon/HeroHead/herohead_0.png",self)
	end
	item:addChild(nitem)
end

function UIHookAntManFight:changeLine(sender)
	if self.isRun then
		return
	end
	if not self:islinehasHero(33) then
		g_getStrById(2846)
		return
	end
	self.isRun = true
	local move1 = cc.MoveTo:create(0.5,cc.p( self.ListViews[sender.index + 1]:getPosition()))
	local move2 = cc.MoveTo:create(0.5,cc.p(self.ListViews[sender.index]:getPosition()))
	local func = cc.CallFunc:create(function ( ... )
		-- body
		local tempLines = table.clone(g_player.lineups[33])
		if sender.index == 1 then
			tempLines[1] = g_player.lineups[33][2]
			tempLines[1].index = 0
			tempLines[2] = g_player.lineups[33][1]
			tempLines[2].index = 1
		else
			tempLines[2] = g_player.lineups[33][3]
			tempLines[2].index = 1
			tempLines[3] = g_player.lineups[33][2]
			tempLines[3].index = 2
		end
		local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
		reader.lineuptype = 33
		reader.level = self._args.level
		for i,v in ipairs(tempLines) do
			local lineups = reader.lineups:add()
			lineups.lineuptype = 33
			lineups.index = v.index
			lineups.formationid = v.formationid
			lineups.weaponid = v.weaponid
			lineups.heartenid = v.heartenid
			lineups.relieferid = v.relieferid
			for _i,_v in ipairs(v.heroid) do
				lineups.heroid:append(_v)
			end
			for _i,_v in ipairs(v.cards) do
				lineups.cards:append(_v)
			end
		end
		-- printLog(reader)
		local temp = self.ListViews[sender.index + 1]
		self.ListViews[sender.index + 1] = self.ListViews[sender.index]
		self.ListViews[sender.index] = temp
		self.Text_powers[sender.index]:setString(self.ListViews[sender.index].power)
		self.Text_powers[sender.index + 1]:setString(self.ListViews[sender.index + 1].power)
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
	end)
	local se = cc.Sequence:create(move1,func)
	self.ListViews[sender.index]:runAction(se)
	self.ListViews[sender.index +1]:runAction(move2)
end

function UIHookAntManFight:fight()
	if FightCache.battleData[GameConst.FIGHT_TYPE_2004] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_2004) then
			return
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 33,_type = GameConst.FIGHT_TYPE_2004,back = true})
		self:close()
		return
	end	
	if not self:islinehasHero(33) then
		g_showTipsById(2846)
		return
	end
	if self.isfighting then
		return
	end
	self.isfighting = true
	local reader = multiple_pb.MSG_MULTIPLE_CHALLENGE_REQ()
	reader.lever = self.level
	NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_CHALLENGE_REQ,reader)
end

function UIHookAntManFight:islinehasHero(type)
	local  ishasHreo = {}
	for i,v in ipairs(g_player.lineups[type]) do
		local isHero = false
		for _i,_v in ipairs(v.heroid) do
			if _v ~= 0 then
				isHero = true
			end
		end
		ishasHreo[i] = isHero
	end
	local count = 0 
	for i,v in ipairs(ishasHreo) do
		if v then
			count = count + 1
		end
	end
	return count >= #ishasHreo

end

function UIHookAntManFight:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MULTIPLE_CHALLENGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_MULTIPLE_GETINFO_REQ)
		self.otherData = {}
		self.otherData.datalist = {}
		self.otherData.battleids = {}
		self.otherData.dataIndex = 1
		for i,v in ipairs(reader.data) do
			table.insert(self.otherData.datalist,UILine:getBattleData({data = v}))
		end
		self.isfighting = false
		if not self.isJump then
			-- FightCache.calFightTimes(data,_type,fight_des,leftName,rightName,award,otherData,datalist,dataIndex)
			self:delayFunc(function ( ... )
				FightCache.calFightTimes(
					self.otherData.datalist[self.otherData.dataIndex], 
					GameConst.FIGHT_TYPE_2004, 
					self.otherData.datalist[self.otherData.dataIndex].def.name,
					g_player.name,
					string.format( g_getStrById(614),self.level), 
					reader.award,
					{
		                datalist = self.otherData.datalist[self.otherData.dataIndex],
		                dataIndex = 1,
		                award = reader.award,
		                heroData = self.heroData,
		            },
		            self.otherData.datalist,
		            1
	            )
				FightCache.setBattleData(self.otherData.datalist[self.otherData.dataIndex],1,1,self.otherData.datalist,1)
				local args = {
					line_type = 33,
					_type = GameConst.FIGHT_TYPE_2004,
					leftName = g_player.name,
					rightName = string.format( g_getStrById(614),self.level),
					award = reader.award,
					battleData = self.otherData.datalist[self.otherData.dataIndex],
					datalist = self.otherData.datalist,
					dataIndex = self.otherData.dataIndex,
					battleids = self.otherData.battleids,
					levelData = self._args.levelData
				}
				g_openDlgWithNameMore("UILine",DlgManager._ui,args)
				if g_main_home then
					g_main_home:show()
				end
				self:close()
			end,0.8)
		else
			local args = {
				fight_type = GameConst.FIGHT_TYPE_2004,
				battleData = self.otherData.datalist,
				award = reader.award,
				fight_des =  g_player.name,
				leftName = g_player.name,
				rightName = string.format( g_getStrById(614),self.level),
				-- fightdata = self.otherData.datalist[self.otherData.dataIndex],
				datalist = self.otherData.datalist,
				dataIndex = self.otherData.dataIndex,
				battleids = self.otherData.battleids,
				isMangLine = true,
				-- position = self.fightPosition,
				-- planewar_g_type = self.g_type
			}
			local wincount = 0
			for i,v in ipairs(self.otherData.datalist) do
				if v.returncode == 1 then
					wincount = wincount + 1
				end
			end
			local openclass = "UIWin"
			if wincount >= 3 then
			else
				openclass = "UILose"
			end
			g_openDlgWithName(openclass, nil,args)
			self:close()
		end
	elseif msgId == msg_pb.MSGID_LINEUP_LIST_RESP and reader.returncode == 0 then
		-- self:setPlayerHero()
		self:drawUI()
		self.isRun = false
	end
end

return UIHookAntManFight