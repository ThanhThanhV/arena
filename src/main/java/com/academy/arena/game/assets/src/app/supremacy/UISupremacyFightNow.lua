local UISupremacyFightNow = class("UISupremacyFightNow",UIBase)

function UISupremacyFightNow:onInit()
	self.csbPath = "res/ccs/UISupremacyFightNow.csb"
	self:createNode()
	self.heroData = self._args.heroData
	-- dump(self.heroData)
	if not self.heroData then
		self.heroData = self._args
	end
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Panel_enemy = g_seekWidgetByName(self._root,"Panel_enemy")
	self.Panel_mine = g_seekWidgetByName(self._root,"Panel_mine")
	self.CheckBox = g_seekWidgetByName(self._root,"CheckBox",handler(self,self.jumpAction))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	self.Button_changes = {}
	for i=1,2 do
		local btn = g_seekWidgetByName(self._root,"Button_change_"..i,handler(self,self.changeLine))
		if not CrosspvpCache.islinehasHero(32) then
			btn:hide()
		end
		btn.index = i
		table.insert(self.Button_changes,btn)
	end
	self.isJump = false
    if GameUserDefault.getString(g_player.id.."UISupremacyFightNow") ~= "" and GameUserDefault.getString(g_player.id.."UISupremacyFightNow") == "1" then
        self.isJump = true
    end
    self.CheckBox:setSelected(self.isJump)
    self:setEnemyHero()
    self:setPlayerHero()
end


function UISupremacyFightNow:setEnemyHero()
	local Text_name = g_seekWidgetByName(self.Panel_enemy,"Text_name")
	local Text_num = g_seekWidgetByName(self.Panel_enemy,"Text_num")
	local Image_hand = g_seekWidgetByName(self.Panel_enemy,"Image_hand")
	Text_name:setString('['.. self.heroData.server_title .. ']'.. self.heroData.name)
	-- Text_num:setString(g_getStrById(819)..self.heroData.score)
	g_createRichLabelByCopy(Text_num,string.format(g_getStrById(4219),self.heroData.score),OUTLINE_FLAG)
	g_setPlayerIcon(self,Image_hand,self.heroData.configid or self.heroData.headid, self.heroData.headframe or self.heroData.frameid )
	local allHeroListView ={}
	for i=1,3 do
		if self.heroData.lineups[i] then
			local line = self.heroData.lineups[i].heroes
			local ListView = g_seekWidgetByName(self.Panel_enemy,"ListView_"..i)
			local Text_num = g_seekWidgetByName(self.Panel_enemy,"Text_num_"..i)
			Text_num:setString(self.heroData.lineups[i].fightpower)
			-- for _i,_v in ipairs(line) do
			-- 	local Panel_hero = self.Panel_hero:clone()
			-- 	local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
			-- 	Panel_hero:addChild(nitem)
			-- 	ListView:pushBackCustomItem(Panel_hero)
			-- end
			self:drawHero(self.Panel_hero,ListView,line)
		end
	end
end

function UISupremacyFightNow:setPlayerHero()
	local Image_hand = g_seekWidgetByName(self.Panel_mine,"Image_hand")
	local Text_name = g_seekWidgetByName(self.Panel_mine,"Text_name")
	local Text_num = g_seekWidgetByName(self.Panel_mine,"Text_num")
	Text_name:setString("["..g_player.servername.."]".. g_player.name)
	-- Text_num:setString(g_getStrById(819)..CrosspvpCache.score)
	if not self.Text_num_player then
		self.Text_num_player = g_createRichLabelByCopy(Text_num,string.format(g_getStrById(4219),CrosspvpCache.score),OUTLINE_FLAG)
	end
	g_setPlayerIcon(self,Image_hand,g_player.configid,g_player.head_frame)
	local allHeroListView ={}
	self.ListViews = {}
	self.Text_powers = {}
	for i=1,3 do
		local line = {}
		local ListView = g_seekWidgetByName(self.Panel_mine,"ListView_"..i + 3)
		local Text_text = g_seekWidgetByName(self.Panel_mine,"Text_"..i + 8)
		local Button = g_seekWidgetByName(self.Panel_mine,"Button_"..i)
		local Text_num = g_seekWidgetByName(self.Panel_mine,"Text_num_"..i)
		local power = 0
		Button.index = i
		UIBase:addTouchEventListenerWithType(Button,function(sender)
			dump(sender.index)
			g_openDlgWithName("UILine",DlgManager._ui,{
		        _type = GameConst.FIGHT_TYPE_5004,
		        line_type = 32,
		        uifrom = 'UISupremacyFightNow',
		        rightname = self.heroData.name,
		        page = 1,
		        dataIndex = 1,
		        line_index = i,
		        uifromZOrder = DlgManager._border,
		        uifromParams = self.heroData,
		        monsterDatas = self.heroData,
		        monsterNum = sender.index
		    })
		    self:close()
		end)
		-- for i,v in ipairs(line) do
		-- 	local Panel_hero = self.Panel_hero:clone()
		-- 	local nitem = G_ItemAll:icon({configid = _v.configid,netData = _v})
		-- 	Panel_hero:addChild(nitem)
		-- 	ListView:pushBackCustomItem(Panel_hero)
		-- end
		local nums = 0
		if g_player.lineups[32][i] then
			local linehero = g_player.lineups[32][i]
			if linehero.relieferid ~= 0 then 
               nums = nums + 1
			end 
			for _i,_v in ipairs(linehero.heroid) do
				if _v ~= 0 then
					nums = nums + 1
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

			self:drawHero(self.Panel_hero,ListView,line)
		end
        Text_text:setString(string.format(g_getStrById(4782),nums,CrosspvpCache.heroNum))
		Text_num:setString(power)
		ListView.power = power
		ListView.Text_num = Text_num
		if #self.ListViews < 3 then
			table.insert(self.Text_powers,Text_num)
			table.insert(self.ListViews,ListView)
		end
	end

end

function UISupremacyFightNow:changeLine(sender)
	if not CrosspvpCache.islinehasHero(32) then
		g_getStrById(2846)
		return
	end
	if self.isRun then
		return
	end
	self.isRun = true
	local move1 = cc.MoveTo:create(0.5,cc.p( self.ListViews[sender.index + 1]:getPosition()))
	local move2 = cc.MoveTo:create(0.5,cc.p(self.ListViews[sender.index]:getPosition()))
	local func = cc.CallFunc:create(function ( ... )
		-- body
		local tempLines = table.clone(g_player.lineups[32])
		if sender.index == 1 then
			tempLines[1] = g_player.lineups[32][2]
			tempLines[1].index = 0
			tempLines[2] = g_player.lineups[32][1]
			tempLines[2].index = 1
		else
			tempLines[2] = g_player.lineups[32][3]
			tempLines[2].index = 1
			tempLines[3] = g_player.lineups[32][2]
			tempLines[3].index = 2
		end
		local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
		reader.lineuptype = 32
		for i,v in ipairs(tempLines) do
			local lineups = reader.lineups:add()
			lineups.lineuptype = 32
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
	-- local tempLines = table.clone(g_player.lineups[32])
	-- if sender.index == 1 then
	-- 	tempLines[1] = g_player.lineups[32][2]
	-- 	tempLines[1].index = 0
	-- 	tempLines[2] = g_player.lineups[32][1]
	-- 	tempLines[2].index = 1
	-- else
	-- 	tempLines[2] = g_player.lineups[32][3]
	-- 	tempLines[2].index = 1
	-- 	tempLines[3] = g_player.lineups[32][2]
	-- 	tempLines[3].index = 2
	-- end
	-- local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
	-- reader.lineuptype = 32
	-- for i,v in ipairs(tempLines) do
	-- 	local lineups = reader.lineups:add()
	-- 	lineups.lineuptype = 32
	-- 	lineups.index = v.index
	-- 	lineups.formationid = v.formationid
	-- 	lineups.weaponid = v.weaponid
	-- 	lineups.heartenid = v.heartenid
	-- 	lineups.relieferid = v.relieferid
	-- 	for _i,_v in ipairs(v.heroid) do
	-- 		lineups.heroid:append(_v)
	-- 	end
	-- 	for _i,_v in ipairs(v.cards) do
	-- 		lineups.cards:append(_v)
	-- 	end
	-- end
	-- printLog(reader)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
end

function UISupremacyFightNow:drawHero(item,listView,data)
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


function UISupremacyFightNow:upDateList(item)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData =  item.data,reliefer = item.data.relieferid})
	if item.data.relieferid or item.data.wtype == 5 then
		nitem.nodes.Image_help_player:show()
	end
	item:addChild(nitem)
end

function UISupremacyFightNow:jumpAction()
	if CrosspvpCache.challenge_count < g_tab("TAB_GlobleValue",10378,"Value") then
		self.CheckBox:setSelected(true)
		g_showTipsById(4208)
		return
	end
	self.isJump = not self.isJump
    self:delayFunc(function ()
        self.CheckBox:setSelected(self.isJump)
	    if self.isJump then
	        GameUserDefault.setString(g_player.id.."UISupremacyFightNow","1")
	    else
	        GameUserDefault.setString(g_player.id.."UISupremacyFightNow","0")    
	    end
    end)

end

function UISupremacyFightNow:fight()
	if FightCache.battleData[GameConst.FIGHT_TYPE_5004] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_5004) then
			return
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 32,_type = GameConst.FIGHT_TYPE_5004,back = true})
		return
	end	
	if not CrosspvpCache.islinehasHero(32) then
		g_showTipsById(2846)
		return
	end
	if CrosspvpCache.getLineupHeroNum() then
		g_showListTips(string.format(g_getStrById(4225),CrosspvpCache.heroNum))
		return
	end
	if self.isfighting then
		return
	end
	self.isfighting = true
	local reader = crosspvp_pb.MSG_CROSSPVP_CHALLENGE_REQ()
	reader.rivalid = self.heroData.playerid
	NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_CHALLENGE_REQ,reader)
end

function UISupremacyFightNow:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CROSSPVP_CHALLENGE_RESP and reader.returncode == 0 then
		self.otherData = {}
		self.otherData.datalist = {}
		self.otherData.battleids = {}
		self.otherData.dataIndex = 1
		for i,v in ipairs(reader.data) do
			table.insert(self.otherData.datalist,UILine:getBattleData({data = v}))
		end
		-- for i,v in ipairs(reader.battleids) do
		-- 		if self.otherData.battleids[i] then
		-- 			self.otherData.battleids[i].battleid = v 
		-- 		else
		-- 			self.otherData.battleids[i] = {}
		-- 			self.otherData.battleids[i].battleid = v
		-- 		end
	 --        end
		CrosspvpCache.def_offsetscore = reader.def_score - self.heroData.score 
		CrosspvpCache.atk_offsetscore = reader.atk_score - CrosspvpCache.score
		CrosspvpCache.score = reader.atk_score
		self.heroData.score = reader.def_score
		self.isfighting = false
		if not self.isJump then
			-- FightCache.calFightTimes(data,_type,fight_des,leftName,rightName,award,otherData,datalist,dataIndex)
			self:delayFunc(function ( ... )
				FightCache.calFightTimes(
					self.otherData.datalist[self.otherData.dataIndex], 
					GameConst.FIGHT_TYPE_5004, 
					self.otherData.datalist[self.otherData.dataIndex].def.name,
					g_player.name,
					self.otherData.datalist[self.otherData.dataIndex].def.name, 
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
					line_type = 32,
					_type = GameConst.FIGHT_TYPE_5004,
					leftName = g_player.name,
					rightname = self.heroData.name,
					award = reader.award,
					battleData = self.otherData.datalist[self.otherData.dataIndex],
					datalist = self.otherData.datalist,
					dataIndex = self.otherData.dataIndex,
					battleids = self.otherData.battleids,
					heroData = self.heroData
				}
				g_openDlgWithNameMore("UILine",DlgManager._ui,args)
				if g_main_home then
					g_main_home:show()
				end
				self:close()
			end,0.8)
		else
			local args = {
				fight_type = GameConst.FIGHT_TYPE_5004,
				battleData = self.otherData.datalist,
				award = reader.award,
				fight_des = self.heroData.name,
				leftName = g_player.name,
				rightName =self.heroData.name,
				-- fightdata = self.otherData.datalist[self.otherData.dataIndex],
				datalist = self.otherData.datalist,
				dataIndex = self.otherData.dataIndex,
				battleids = self.otherData.battleids,
				heroData = self.heroData
				-- position = self.fightPosition,
				-- planewar_g_type = self.g_type
			}
			g_openDlgWithName("UISupremacyFight", DlgManager._ui,args)
			self:close()
		end
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_EXTEND_RESP and reader.returncode == 0 then
		-- self:setPlayerHero()
		self.isRun = false
		-- self:drawUI()
	end
end

return UISupremacyFightNow