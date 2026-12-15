local UISureAgainUnloads = class("UISureAgainUnloads", UIBase)

-- {...args}

-- @heroids
-- 待检索id列表

-- @callfun
-- 确认回调

function UISureAgainUnloads:onInit()
	self.csbPath = 'res/ccs/UISureAgainUnloads.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.sureFunc))

	self.initY = self.nodes.ListView_line:getPositionY()
	self.initH = self.nodes.ListView_line:getContentSize().height

	-- if #GameConst.GameLineTypeCK1 ~= #GameConst.GameLineTypeCKR1 then
	-- 	print('请检查GameConst!!!')
	-- end
	local sysstr = {}
	local strLineType = {}
	local formTypes = {}
	local notShowLine = {8,11,20,31}   ---废弃阵容
	self.defFromtypes = {}
	GameConst.GameLineTypeCK1 = {}
	GameConst.GameLineTypeCKR1 = {}
	if self._args.baseid then
		for i,v in ipairs(g_tabSrc("TAB_Arrang")) do
			if v.IsResonance == 0 then
				-- formTypes[v] = v.s_Explain
				table.insert(GameConst.GameLineTypeCK1,v.id)
				-- self.defFromtypes[v.id] = v.s_Explain
				table.insert(GameConst.GameLineTypeCKR1,v.s_Explain)
			end	
		end
	else	
		for i,v in ipairs(g_tabSrc("TAB_Arrang")) do
			-- if v.IsDelete == 0 then
				-- formTypes[v] = v.s_Explain
				table.insert(GameConst.GameLineTypeCK1,v.id)
				-- self.defFromtypes[v.id] = v.s_Explain
				table.insert(GameConst.GameLineTypeCKR1,v.s_Explain)
			-- end	
		end
		
	end	
	for i,v in ipairs(GameConst.GameLineTypeCK1) do
		-- if GameConst.GameLineNeedShow[i] then
			formTypes[v] = GameConst.GameLineTypeCKR1[i]
			self.defFromtypes[v] = GameConst.GameLineTypeCKR1[i]
		-- end
	end
	if self._args.allline then
		for i=1,lineup_pb.MAX do
			if not formTypes[i] then
				formTypes[i] = g_getStrById(3320)
			end
		end
	end
	self.formTypes = formTypes

	local heroinline = {}
	local heros = table.clone(self._args.heroids)
	if self._args.baseid then
		heros = {self._args.baseid}
		self.nodes.Text_tips:setString(g_getStrById(4178))
	end	
	for i,v in ipairs(g_player.lineups) do
		if self._args.baseid then
			local isLineHaveBase = false
			for p,q in ipairs(v) do
				for j,k in ipairs(q.heroid) do
					if k == self._args.baseid then
						if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
							isLineHaveBase = true
						end
						break
					end
				end
				if q.relieferid == self._args.baseid then
					if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
						isLineHaveBase = true
					end
				end
				if isLineHaveBase then
					for j,k in ipairs(q.heroid) do
						if k == self._args.heroids[1] then
							if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
								table.insert(sysstr, formTypes[q.lineuptype])
								table.insert(strLineType, q.lineuptype)
							end
							break
						end
					end
					if q.relieferid == self._args.heroids[1] then
						if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
							table.insert(sysstr, formTypes[q.lineuptype])
							table.insert(strLineType, q.lineuptype)
						end
					end
				end	
			end
		else	
			for p,q in ipairs(v) do
				for j,k in ipairs(q.heroid) do
					if table.indexOf(heros, k) then
						if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
							table.insert(sysstr, formTypes[q.lineuptype])
							table.insert(strLineType, q.lineuptype)
						end
						break
					end
				end
				if table.indexOf(heros, q.relieferid) then
					if formTypes[q.lineuptype] and not table.indexOf(sysstr, formTypes[q.lineuptype]) then
						table.insert(sysstr, formTypes[q.lineuptype])
						table.insert(strLineType, q.lineuptype)
					end
				end
			end
		end	
	end
	if not self._args.baseid then
		if self._args.from ~= 'UIResonance' then  --共鸣塔本身卸载不提示
			for i,v in ipairs(self._args.heroids) do
				if ResonanceCache.isResonateHero(v) then
					table.insert(sysstr, g_getStrById(651))
					break
				end
			end
		end
	end
	local unData,sunData = ResonanceCache.getBaseHero(self._args.heroids[1])
	if unData then
		if sunData then
			table.insert(sysstr,g_getStrById(4260))
		else
			table.insert(sysstr,g_getStrById(4259))
		end	
	end	
	self.nodes.ListView_line:removeAllChildren()
	-- dump(sysstr)
	for i,v in ipairs(sysstr) do
		if not table.indexOf(notShowLine,strLineType[i]) then
			local Panel_line = self.nodes.Panel_line:clone()
			g_seekWidgetByName(Panel_line, 'Text_line'):setString(v)
			self.nodes.ListView_line:pushBackCustomItem(Panel_line)
		end
	end
	local num = math.min(#sysstr,6)
	self.nodes.ListView_line:setPositionY(self.initY - self.initH / 2 + self.nodes.Panel_line:getContentSize().height * num / 2)
	self.nodes.Text_tips:setPositionY(self.initY + self.initH / 2 + self.nodes.Panel_line:getContentSize().height * num / 2 + self.nodes.Text_tips:getContentSize().height)
	self.nodes.Text_des:setPositionY(self.initY + self.initH / 2 -  self.nodes.Panel_line:getContentSize().height * num / 2 - self.nodes.Text_des:getContentSize().height)
end

--检测是否需弹出该界面
function UISureAgainUnloads:GcheckSureAgain(heroids, from, allline)
	GameConst.GameLineTypeCK1 = {}
	GameConst.GameLineTypeCKR1 = {}
	GameConst.GameLineNeedShow1 = {}
	for i,v in ipairs(g_tabSrc("TAB_Arrang")) do
		table.insert(GameConst.GameLineTypeCK1,v.id)
		table.insert(GameConst.GameLineTypeCKR1,v.s_Explain)
		table.insert(GameConst.GameLineNeedShow1,v.IsShow)
	end
	for i,v in ipairs(heroids) do
		if from == nil and ResonanceCache.isResonateHero(v) then
			return true
		elseif from ~= 'UIResonance' and ResonanceCache.isResonateHero(v) then
			return true
		end
		-- if HeroCache.getHeroInfo(v).lock and HeroCache.getHeroInfo(v).lock == 1 then
	    --     g_showListTips(1724)
	    --     return 
	    -- end
	end
	local linetype = GameConst.GameLineTypeCK1
	for i,v in ipairs(g_player.lineups) do
		for j,m in ipairs(v) do
			for _i,heroid in ipairs(m.heroid) do
				if table.indexOf(heroids,heroid) then
					return true
				end
			end
			if table.indexOf(heroids,m.relieferid) then
				return true
			end
		end
	end
	local unData,sunData = ResonanceCache.getBaseHero(heroids[1])
	if unData then
		return true
	end	
end

function UISureAgainUnloads:checkIsLineBase(id,sunid)
	local baseid = id
	GameConst.GameLineTypeCK1 = {}
	GameConst.GameLineTypeCKR1 = {}
	for i,v in ipairs(g_tabSrc("TAB_Arrang")) do
		-- if v.IsDelete == 0 then
			-- formTypes[v] = v.s_Explain
			table.insert(GameConst.GameLineTypeCK1,v.id)
			-- self.defFromtypes[v.id] = v.s_Explain
			table.insert(GameConst.GameLineTypeCKR1,v.s_Explain)
		-- end	
	end
	if baseid then
		local linetype = GameConst.GameLineTypeCK1
		for i,v in ipairs(g_player.lineups) do
			for p,q in ipairs(v) do
				local isLineHaveBase = false
				for j,k in ipairs(q.heroid) do
					if k == baseid then
						isLineHaveBase = true
					end
				end
				if q.relieferid == baseid then
					isLineHaveBase = true
				end
				if isLineHaveBase then
					for j,k in ipairs(q.heroid) do
						if k == sunid then
							print(k)
							return true
						end
					end
					if q.relieferid == sunid then
						return true
					end
				end	
			end
		end
	end	
end

function UISureAgainUnloads:sureFunc()
	if self._args.baseid then
		local sysstr = {}
		for i,v in ipairs(g_player.lineups) do
			for p,q in ipairs(v) do
				local isLineHaveBase = false
				local isDownLine = false
				for j,k in ipairs(q.heroid) do
					if k == self._args.baseid then
						if self.formTypes[q.lineuptype] and not table.indexOf(sysstr, self.formTypes[q.lineuptype]) then
							isLineHaveBase = true
						end
						break
					end
				end
				if q.relieferid == self._args.baseid then
					if self.formTypes[q.lineuptype] and not table.indexOf(sysstr, self.formTypes[q.lineuptype]) then
						isLineHaveBase = true
					end
				end
				if isLineHaveBase then
					for j,k in ipairs(q.heroid) do
						if k == self._args.heroids[1] then
							if self.formTypes[q.lineuptype] and not table.indexOf(sysstr, self.formTypes[q.lineuptype]) then
								isDownLine = true
								table.insert(sysstr, self.formTypes[q.lineuptype])
							end
							break
						end
					end
					if q.relieferid == self._args.heroids[1] then
						if self.formTypes[q.lineuptype] and not table.indexOf(sysstr, self.formTypes[q.lineuptype]) then
							isDownLine = true
							table.insert(sysstr, self.formTypes[q.lineuptype])
						end
					end
					if isDownLine then
						local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
						readerline.index = 0
						readerline.lineuptype = q.lineuptype
						readerline.formationid = q.formationid
						readerline.weaponid = q.weaponid
						readerline.heartenid = q.heartenid
						readerline.relieferid = q.relieferid
						for i_,v_ in ipairs(q.heroid) do
							for i__,v__ in ipairs(self._args.heroids) do
								if v_ == v__ then
									q.heroid[i_] = 0
								end
							end
							readerline.heroid:append(q.heroid[i_])
						end
						for i_,v_ in ipairs(q.cards) do
							readerline.cards:append(v_)
						end
						for i__,v__ in ipairs(self._args.heroids) do
							if v__ == q.relieferid then
								readerline.relieferid = 0
								break
							end
						end
						NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline) --卸阵容
					end	
				end	
			end
		end	
	else	
		local linetype = GameConst.GameLineTypeCK1
		if self._args.allline then
			linetype = {}
			for i=1,lineup_pb.MAX do
				linetype[i] = i
			end
		end
		local unloadsLineType = {}
		for i,v in ipairs(g_player.lineups) do
			for p,q in ipairs(v) do
				local hasOther = false
				local matchSelf = false
				for j,k in ipairs(q.heroid) do
					if table.indexOf(self._args.heroids,k) then
						if table.indexOf(linetype, q.lineuptype) then
							matchSelf = true
						end
					elseif k > 0 then
						hasOther = true
					end
				end
				if table.indexOf(self._args.heroids,q.relieferid) and table.indexOf(linetype, q.lineuptype) then
					matchSelf = true
				end
				if matchSelf and self.defFromtypes[q.lineuptype] then
					if not hasOther and g_tab("TAB_Arrang",q.lineuptype,"IsDelete") ~= 1 then
						g_openTips(self.formTypes[q.lineuptype]..g_getStrById(413)) --阵容只有该英雄，操作不合法
						self:close()
						return 
					else
						table.insert(unloadsLineType, q.lineuptype)
					end
				end
			end
		end
		for i,v in ipairs(self._args.heroids) do
			local reader = resonate_pb.MSG_RESONATE_DEATTACH_REQ() --卸共鸣塔
			reader.heroid = v
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_DEATTACH_REQ, reader)
		end
		local NotSaveLine = {0,23}
		for i,v in ipairs(g_player.lineups) do
			if table.indexOf(NotSaveLine,v[1].lineuptype) then
			elseif v[1].lineuptype == 36 or v[1].lineuptype == 37  then
				self:unLineups(v[1].lineuptype)
			else
				if table.indexOf(unloadsLineType, v[1].lineuptype) and not table.indexOf(GameConst.GameManyLinetype,v[1].lineuptype) then
					local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
					readerline.index = 0
					readerline.lineuptype = v[1].lineuptype
					readerline.formationid = v[1].formationid
					readerline.weaponid = v[1].weaponid
					readerline.heartenid = v[1].heartenid
					readerline.relieferid = v[1].relieferid
					for i_,v_ in ipairs(v[1].heroid) do
						for i__,v__ in ipairs(self._args.heroids) do
							if v_ == v__ then
								v[1].heroid[i_] = 0
							end
						end
						readerline.heroid:append(v[1].heroid[i_])
					end
					for i_,v_ in ipairs(v[1].cards) do
						readerline.cards:append(v_)
					end
					for i__,v__ in ipairs(self._args.heroids) do
						if v__ == v[1].relieferid then
							readerline.relieferid = 0
							break
						end
					end
					NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline) --卸阵容
				else
					local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
					reader.lineuptype = v[1].lineuptype
					if v[1].lineuptype == 33 then
						reader.level = 1
					end
					for j,m in ipairs(v) do
						dump(m)
						local lineups = reader.lineups:add()
						lineups.lineuptype = v[1].lineuptype
						lineups.index = m.index
						lineups.formationid = m.formationid
						lineups.weaponid = m.weaponid
						lineups.heartenid = m.heartenid
						lineups.relieferid = m.relieferid
						for i_,v_ in ipairs(m.heroid) do
							for i__,v__ in ipairs(self._args.heroids) do
								if v_ == v__ then
									m.heroid[i_] = 0
								end
							end
							lineups.heroid:append(m.heroid[i_])
						end
						for i_,v_ in ipairs(m.cards) do
							lineups.cards:append(v_)
						end
						for i__,v__ in ipairs(self._args.heroids) do
							if v__ == m.relieferid then
								lineups.relieferid = 0
								break
							end
						end
					end
					NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
				end
			end

		end
	end	
	local unData,sunData = ResonanceCache.getBaseHero(self._args.heroids[1])
	if unData then
		local reader = resonate_pb.MSG_RESONATE_EXTENDSDOWN_REQ()
        local cost = reader.hero:add() 
        if  not sunData then
            cost.baseid = unData.hero.heroid
            cost.index = unData.hero.index
            print("111")
        else    
            -- cost.baseid = sender.heroData.hero.heroid
            cost.heroid = self._args.heroids[1]
            -- cost.index = sender.index
            print("222")
        end 
        NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_EXTENDSDOWN_REQ, reader)
	end	
	if self._args.callfun then
		self._args.callfun()
	end
	self:close()
end

function UISureAgainUnloads:unLineups(type)
	local lineup = g_player.lineups[type][1]
	local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
	readerline.lineuptype = type
	readerline.index = 0
	readerline.formationid = lineup.formationid
	readerline.weaponid = lineup.weaponid
	readerline.heartenid = lineup.heartenid
	readerline.relieferid = lineup.relieferid
	local relieferIndex = nil
	local suppId = nil
	local newline = self:checkIsLine(lineup)
	for i,v in ipairs(newline) do
		readerline.heroid:append(v)
	end
	for i,v in ipairs(lineup.cards) do --临时阵容无法镶嵌卡片
		readerline.cards:append(v)
	end
	readerline.stone_ocean_module = 1
	if type == 36 then
		readerline.stone_ocean_level = 1
		readerline.stone_ocean_road = 2
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
end

function UISureAgainUnloads:checkIsLine(lineup)
	local data = g_tab("TAB_StoneOceanLimit",16)
	local cacheinfo = {}
	for i,v in ipairs(HeroCache.heroInfo) do
		local heroData = g_tab("TAB_Hero",v.configid) 
		if data.u_HeroType[1] == 0 and data.u_HeroRace[1] ~= 0 and (table.indexOf(data.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
			table.insert(cacheinfo,v)
		end	
		if data.u_HeroType[1] ~= 0 and data.u_HeroRace[1] == 0 and (table.indexOf(data.u_HeroType,heroData.HeroType) or heroData.HeroRace == 7) then
			table.insert(cacheinfo,v)
		end	
		if data.u_HeroType[1] ~= 0 and data.u_HeroRace[1] ~= 0 and (table.indexOf(data.u_HeroType,heroData.HeroType) or table.indexOf(data.u_HeroRace,heroData.HeroRace) or heroData.HeroRace == 7) then
			table.insert(cacheinfo,v)
		end
		if data.u_HeroType[1] == 0 and data.u_HeroRace[1] == 0 then
			table.insert(cacheinfo,v)
		end
	end
	table.sort( cacheinfo, function (a,b)
		return a.fight > b.fight or a.fight == b.fight and a.id > b.id
	end )
	local hrace = {}
	local htype = {}
	local hcommon = {}
	local raceNum = 0
	local typeNum = 0
	local heroindex = {}
	local heroConfigs = {}
	local count = 0
	local nowHeroIds = {}
	local newlineup = {}
	newlineup.heroid = {}
	newlineup.relieferid = {}
	for i_,hero in ipairs(cacheinfo) do
		if not table.indexOf(heroConfigs,hero.configid) and not table.indexOf(self._args.heroids,hero.id) then
			local heroData = g_tab("TAB_Hero",hero.configid)
			local hdata = table.clone(hero)
			hdata.upLineType = {}
			hdata.upLineType.limit = {}
			local isline_race = false
			local isline_type = false
			local hasInsert = false
			for j,m in ipairs(data.u_HeroNumber) do
				if m[1] == 1 and heroData.HeroRace == m[2] then
					hdata.upLineType.race = 1 
					if raceNum < m[3] then
						isline_race = true
						hdata.upLineType.setLine = 2
					else
						isline_race = false
						if m[4] == 2 and not isline_type then
							hdata.upLineType.setLine = nil
						elseif m[4] == 1 then
							hdata.upLineType.setLine = 1
						end
						if isline_type and heroindex[typeNum] then
							hrace[heroindex[raceNum]] = hdata
							heroConfigs[heroindex[raceNum]] = hdata.configid
							hasInsert = true
						end
					end
				elseif m[1] == 2 and heroData.HeroType == m[2] then
					hdata.upLineType.type = 1
					if typeNum < m[3] then
						isline_type = true
						hdata.upLineType.setLine = 2
					else
						isline_type = false
						if m[4] == 2 and not isline_race then
							hdata.upLineType.setLine = nil
						elseif m[4] == 1 then
							hdata.upLineType.setLine = 1
						end
						if isline_race and heroindex[typeNum] then
							hrace[heroindex[typeNum]] = hdata
							heroConfigs[heroindex[typeNum]] = hdata.configid
							hasInsert = true
						end
					end
				else
					if hdata.upLineType.setLine then
					else
						hdata.upLineType.setLine = 1
					end
				end
			end
			
			if isline_race then
				raceNum = raceNum + 1
			end
			if isline_type then
				typeNum = typeNum + 1
			end

			if hdata.upLineType.setLine and not hasInsert then
				print("================>",heroData.s_Name,"  "..heroData.s_HeroTypeShow,"  "..heroData.HeroType.." "..hdata.upLineType.setLine)
				count = count + 1
				if isline_type then
					heroindex[typeNum] = count
				end
				if isline_race then
					heroindex[raceNum] = count
				end
				table.insert(hrace,hdata)
				table.insert(heroConfigs,hdata.configid)
			end
		end
	end
	local num = 0
	local heroConfigs = {}
	table.sort( hrace, function (a,b)
		if  a.upLineType.setLine ~= b.upLineType.setLine then
			return  a.upLineType.setLine > b.upLineType.setLine
		else
			return a.fight > b.fight
		end
	end )
	local race7 = 0
	for i,v in ipairs(hrace) do
		if v.upLineType.setLine ~= 2 then
			break
		end
		local heroData = g_tab("TAB_Hero",v.configid)
		if g_tab("TAB_Arrang",self.line_type,"IsResonance") == 1 then
			if v.id ~= lineup.relieferid  then
				if race7 >= data.Limit and heroData.HeroRace == 7 then
				else
					if heroData.HeroRace == 7 then
						race7 = race7 + 1
					end
					table.insert(nowHeroIds,v.id)
				end
			end
		else
			if v.id ~= lineup.relieferid and not ResonanceCache.checkLineSunAndBase({id = v.id},lineup) and not ResonanceCache.checkLineSunAndBase({id = v.id},newlineup) then
				if race7 >= data.Limit and heroData.HeroRace == 7 then
				else
					if heroData.HeroRace == 7 then
						race7 = race7 + 1
					end
					table.insert(nowHeroIds,v.id)
					table.insert(newlineup.heroid,v.id)
				end
			end
		end	
	end
	local u_Point = g_tab("TAB_Arrangment",lineup.formationid,"u_Point")
	return self:gotoBattlePoint(nowHeroIds, u_Point)
end

function UISureAgainUnloads:gotoBattlePoint(nowHeroIds, u_Point)
	local newLineHeros = {
		0,0,0,0,0,0,0,0,0
	}
	for g,HeroArrange in ipairs(g_tabSrc("TAB_GotoBattle")) do
		local TypeHeros = self:getHerosByHeroType(nowHeroIds,HeroArrange.HeroType)
		for i,heroid in ipairs(TypeHeros) do
			for i_,arrangeid in ipairs(HeroArrange.u_Arrange) do      --2023/6/28 改回读u_Arrange
 			-- for arrangeid=1,10 do
				if table.indexof(u_Point,arrangeid) and newLineHeros[arrangeid] == 0 then
					newLineHeros[arrangeid] = heroid
					break
				end
			end
		end
	end
	return newLineHeros
end

function UISureAgainUnloads:getHerosByHeroType(datas,_type)
	local d = {}
	for k,v in ipairs(datas) do
		local vHero = HeroCache.getHeroInfo(v)
		if vHero then
			local vHeroType = g_tab("TAB_Hero",vHero.configid,"HeroType")
			if vHeroType == _type then
				table.insert(d,v)
			end
		end
	end
	return d
end

return UISureAgainUnloads