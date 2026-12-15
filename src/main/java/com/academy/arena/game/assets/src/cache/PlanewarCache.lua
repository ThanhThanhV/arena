local PlanewarCache = {}
PlanewarCache.mapData = {}
PlanewarCache.heroData = {}
PlanewarCache.MonsterFightValue = 0

function PlanewarCache.initGridData(reader)
	PlanewarCache.mapData = {}
	for i,v in ipairs(reader.gridlist) do
		local data = {}
		data.configid = v.configid
		data.location = v.location --格子位置
		data.monsterlv = v.monsterlv
		data.monstercurhp = v.monstercurhp  
		data.skillids = {} --遗物
		if #v.skillids > 0 then
			for k,m in ipairs(v.skillids) do
			 	table.insert(data.skillids,m)
			end
		end
		data.status = v.status --状态
		-- 	-- gs_black  = 0;    // 黑色
		-- 	-- gs_out    = 1;    // 损坏
		-- 	-- gs_occ    = 2;    // 占领
		-- 	-- gs_select = 3;    // 可选
		-- 	-- gs_show   = 4;    // 显示

		data.gtype = v.gtype --类型
	-- 	gt_empty        = 0; //0、空的
	-- gt_targrt       = 1; //1、对手
	-- gt_hire         = 2; //2、雇佣
	-- gt_pool         = 3; //3、水池
	-- gt_resurrection = 4; //4、复活
	-- gt_relics       = 5; //3、遗物
	-- gt_shop         = 6; //6、商店
	-- gt_mine         = 7; //7、矿洞

		data.rival = {} --对手数据
		if v.rival then
			data.rival.id = v.rival.id
			data.rival.name = v.rival.name
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		        data.rival.name = g_name_decode(v.rival.name)
		    end	
			data.rival.headid = v.rival.headid
			data.rival.headframe = v.rival.headframe
			data.rival.title = v.rival.title
			data.rival.power = v.rival.power
			data.rival.lv = v.rival.lv
			data.rival.modelid = v.rival.modelid
			data.rival.heros = {}
			if #v.rival.heros > 0 then
				for k,m in ipairs(v.rival.heros) do
					local heroData = {}
					heroData.configid = m.configid
					heroData.lv = m.lv
					heroData.power = m.power
					heroData.star = m.star
					heroData.position = m.position or 0
					heroData.skinid = m.skinid
					heroData.relieftype = m.relieftype
					heroData.reliefskills = m.reliefskills
					heroData.bufferid = m.bufferid
					heroData.skillid = {}
					for a,b in ipairs(m.skillid) do
						table.insert(heroData.skillid,b)
					end
					heroData.value = {}
					for a,b in ipairs(m.value) do
						table.insert(heroData.value,b)
					end
					heroData.value2 = {}
					for a,b in ipairs(m.value2) do
						table.insert(heroData.value2,b)
					end
					table.insert(data.rival.heros,heroData)
				end
			end
			if v.rival.reliefer and v.rival.reliefer.configid > 0 then
				local heroData = {}
				local m = v.rival.reliefer
				heroData.configid = m.configid
				heroData.lv = m.lv
				heroData.power = m.power
				heroData.star = m.star
				heroData.position = m.position or 0
				heroData.skinid = m.skinid
				heroData.relieftype = m.relieftype
				heroData.reliefskills = m.reliefskills
				heroData.bufferid = m.bufferid
				heroData.skillid = {}
				for a,b in ipairs(m.skillid) do
					table.insert(heroData.skillid,b)
				end
				heroData.value = {}
				for a,b in ipairs(m.value) do
					table.insert(heroData.value,b)
				end
				heroData.value2 = {}
				for a,b in ipairs(m.value2) do
					table.insert(heroData.value2,b)
				end
				data.rival.reliefer = heroData
			end
		end

		data.goods = {} -- 商店
		if v.goods then
			for k,m in ipairs(v.goods) do
				local goodsData = {}
				goodsData.pos         = m.pos
				goodsData.itemid      = m.itemid
				goodsData.itemnum     = m.itemnum
				goodsData.costid      = m.costid
				goodsData.costnum     = m.costnum
				goodsData.buycount    = m.buycount
				goodsData.limitcount  = m.limitcount
				goodsData.discount  = m.discount
				table.insert(data.goods,goodsData)
			end
		end
		
		data.hirehero = {} --雇佣英雄
		if v.hirehero then
			for k,m in ipairs(v.hirehero) do
				local hireheroData = HeroCache.copyReaderData(m)
				table.insert(data.hirehero,hireheroData)
			end
		end
		table.insert(PlanewarCache.mapData,data)
	end

	PlanewarCache.resettime = reader.resettime --重置时间
	PlanewarCache.item_1 = reader.item_1
	PlanewarCache.item_2 = reader.item_2
	PlanewarCache.layer = reader.layer
	PlanewarCache.bosreward = reader.bosreward

	--||红点重置时间
	local resettime = GameUserDefault.getString('planewar_resettime')
	if resettime ~= '' then
		resettime = tonumber(resettime)
		if g_now_time() >= resettime then
			GameUserDefault.setString('planewar_reddot', 'true')
			GameUserDefault.setString('planewar_resettime', ''..(math.floor(g_now_time()) + reader.resettime))
		end
	else
		GameUserDefault.setString('planewar_resettime', ''..(math.floor(g_now_time()) + reader.resettime))
	end
end

function PlanewarCache.updateGridData(reader)
	for i,v in ipairs(PlanewarCache.mapData) do
		for k,m in ipairs(reader.grid) do
			if m.location == v.location then
				v.configid = m.configid
				v.monstercurhp = m.monstercurhp
				v.location = m.location --格子位置
				v.monsterlv = m.monsterlv  
				if #m.skillids > 0 then
					v.skillids = {}
					for a,b in ipairs(m.skillids) do
					 	table.insert(v.skillids,b)
					end
				end
				v.status = m.status --状态

				v.gtype = m.gtype --类型

				if m.rival then
					v.rival.id = m.rival.id
					v.rival.name = m.rival.name
					if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
				        v.rival.name = g_name_decode(m.rival.name)
				    end	
					v.rival.headid = m.rival.headid
					v.rival.headframe = m.rival.headframe
					v.rival.title = m.rival.title
					v.rival.power = m.rival.power
					v.rival.lv = m.rival.lv
					v.rival.modelid = m.rival.modelid
					v.rival.heros = {}
					if m.rival.heros then
						for a,b in ipairs(m.rival.heros) do
							local heroData = {}
							heroData.configid = b.configid
							heroData.lv = b.lv
							heroData.power = b.power
							heroData.star = b.star
							heroData.position = b.position
							heroData.skillid = {}
							for c,d in ipairs(b.skillid) do
								table.insert(heroData.skillid,d)
							end
							heroData.value = {}
							for c,d in ipairs(b.value) do
								table.insert(heroData.value,d)
							end
							heroData.value2 = {}
							for c,d in ipairs(b.value2) do
								table.insert(heroData.value2,d)
							end
							table.insert(v.rival.heros,heroData)
						end
					end
				end

				v.goods = {} -- 商店
				if m.goods then
					for k,m in ipairs(m.goods) do
						local goodsData = {}
						goodsData.pos         = m.pos
						goodsData.itemid      = m.itemid
						goodsData.itemnum     = m.itemnum
						goodsData.costid      = m.costid
						goodsData.costnum     = m.costnum
						goodsData.buycount    = m.buycount
						goodsData.limitcount  = m.limitcount
						goodsData.discount  = m.discount
						table.insert(v.goods,goodsData)
					end
				end
				
				if m.hirehero then	
					v.hirehero = {} --雇佣英雄
					for a,b in ipairs(m.hirehero) do
						local hireheroData = HeroCache.copyReaderData(b)
						table.insert(v.hirehero,hireheroData)
					end
				end
			end
		end
	end
end

function PlanewarCache.getHeroInfo(id)
	for i,v in ipairs(PlanewarCache.heroData) do
		if v.id == id then
			return v
		end
	end

	-- return nil
end

function PlanewarCache.updateHeroData( reader )
	PlanewarCache.heroData = {}
	for i,v in ipairs(reader.herolist) do
		local data = {}
		data.id 			= v.id 			
		data.configid 		= v.configid 		
		data.lv 			= v.lv 			
		data.fight 			= v.fight 			
		data.star 			= v.star 			
		data.skinid 		= v.skinid
		data.breaklv		= v.breaklv		
		data.rune_hole		= {}
		data.equip_hole		= {}
		data.fixed_skill	= {}
		data.learn_skill	= {}
		data.attribute      = {}
		data.lock			= v.lock
		data.lease             = false	

		for k,m in ipairs(v.rune_hole) do
			table.insert(data.rune_hole,m)
		end
		for k,m in ipairs(v.equip_hole) do
			table.insert(data.equip_hole,m)
		end
		for k,m in ipairs(v.fixed_skill) do
			local tempData = {}
			tempData.unlock = m.unlock
			tempData.lv = m.lv
			table.insert(data.fixed_skill,tempData)
		end
		for k,m in ipairs(v.learn_skill) do
			table.insert(data.learn_skill,m)
		end
		for k,m in ipairs(v.attribute) do
			local tempData = {}
			tempData.id    = m.id
			tempData.value = m.value
			table.insert(data.attribute,tempData)
		end
		table.insert(PlanewarCache.heroData,data)
	end
	for i,v in ipairs(reader.hirelist) do
	 	local data = {}
		data.id 			= v.id 			
		data.configid 		= v.configid 		
		data.lv 			= v.lv 			
		data.fight 			= v.fight 			
		data.star 			= v.star 			
		data.breaklv		= v.breaklv		
		data.rune_hole		= {}
		data.equip_hole		= {}
		data.fixed_skill	= {}
		data.learn_skill	= {}
		data.attribute      = {}
		data.lock			= v.lock
		data.lease             = true	

		for k,m in ipairs(v.rune_hole) do
			table.insert(data.rune_hole,m)
		end
		for k,m in ipairs(v.equip_hole) do
			table.insert(data.equip_hole,m)
		end
		for k,m in ipairs(v.fixed_skill) do
			local tempData = {}
			tempData.unlock = m.unlock
			tempData.lv = m.lv
			table.insert(data.fixed_skill,tempData)
		end
		for k,m in ipairs(v.learn_skill) do
			table.insert(data.learn_skill,m)
		end
		for k,m in ipairs(v.attribute) do
			local tempData = {}
			tempData.id    = m.id
			tempData.value = m.value
			table.insert(data.attribute,tempData)
		end
		table.insert(PlanewarCache.heroData,data)
	 end 
	 -- dump(PlanewarCache.heroData)
	table.sort( PlanewarCache.heroData, function ( a,b )
		-- dump(a)
		return a.lv > b.lv
	end ) 
end


function PlanewarCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLANEWAR_OPEN_RESP then
		if reader.returncode == 0 then
			PlanewarCache.initGridData(reader)
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_UPDATE_GRID_RESP then
		if reader.returncode == 0 then
			PlanewarCache.updateGridData(reader)
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_HIREHEROLIST_RESP then
		if reader.returncode == 0 then
			PlanewarCache.updateHeroData( reader )
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_INFO_RESP then
		PlanewarCache.last_award_time = reader.last_award_time
	elseif msgId == msg_pb.MSGID_PLANEWAR_GET_AWARD_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			PlanewarCache.last_award_time = reader.last_award_time
			g_award(reader)
		end
	end
end

--入侵红点
function PlanewarCache.reddotAdvChampion(...)
	local args = {...}
	-- print('args = {...}')
	-- dump(args)
	if PlanewarCache.bosreward == 1 and PlanewarCache.layer >= 3 then
		return
	end

	-- 未探索完，每天上线提示一次 -- &%&*%&……%……%&……%……@
	-- 每次上线如果没有通关也需要红点提示 点击后消失 2021/3/18
	local reddotalive = GameUserDefault.getString(args[3]..'_'..args[4]..args[5]..'_'..g_player.id) 
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
	if enters then
		dump('return true')
		return true
	end
end

return PlanewarCache