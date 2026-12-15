local UIResonanceHeroSelect = class("UIResonanceHeroSelect",UIBase)

function UIResonanceHeroSelect:onInit()
	self.csbPath = 'res/ccs/UIResonanceSelect.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_83.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.sureFunc))
	self.data = self._args.data
	self.baseHero = {}
	self.sunHero = {}
	dump(ResonanceCache.equipInfo)
	for i,v in ipairs(ResonanceCache.equipInfo) do
		if v.hero.heroid ~= 0 then
			table.insert(self.baseHero,v.hero.heroid)
		end
		for k,p in ipairs(v.sun) do
			if p.heroid > 0 then
				table.insert(self.sunHero,p.heroid)
			end	
		end	
	end
	self.herolist = {}
	local noHero = self.sunHero
	dump(noHero)
	local star = g_tab("TAB_GlobleValue",10364,"Value")
	if self._args._type == 2 then
		noHero = self.baseHero
		star = g_tab("TAB_GlobleValue",10365,"Value")
	end	
	for i,v in ipairs(HeroCache.heroInfo) do
		if not table.indexOf(noHero, v.id) and v.star >= star then
			table.insert(self.herolist, v)
		end
	end
	self.alllineid = {}
	for i,v in ipairs(g_player.lineups) do
		for j,k in ipairs(v[1].heroid) do
			if k > 0 and not table.indexOf(self.alllineid, k) then
				table.insert(self.alllineid, k)
			end
		end
	end
	table.sort(self.herolist, function(a, b)
		local ina = table.indexOf(self.alllineid, a.id)
		if ina == nil then
			ina = 0
		end
		local inb = table.indexOf(self.alllineid, b.id)
		if inb == nil then
			inb = 0
		end
		if ina ~= inb then
			return ina > inb
		end
		if a.lv ~= b.lv then
			return a.lv > b.lv
		end
		if a.star ~= b.star then
			return a.star > b.star
		end
		local racea = g_tab("TAB_Hero", a.configid, 'HeroRace')
		local raceb = g_tab("TAB_Hero", b.configid, 'HeroRace')
		if racea ~= raceb then
			return raceb > raceb
		end
		if a.configid ~= b.configid then
			return a.configid > b.configid
		end
	end)

	for i=1,7 do
		self:addTouchEventListenerWithType(self.nodes['Button_type_'..i], handler(self, self.drawHeroList))
	end
	if not g_racetype_seven_open() then
		self.nodes['Button_type_'..7]:hide()
	end
	self:drawHeroList(self.nodes.Button_type_6) 
end

function UIResonanceHeroSelect:drawHeroList(sender)
	self.choosehero = nil
	local racetype = tonumber(string.split(sender:getName(), '_')[3])
	for i=1,7 do
		local index = tonumber(string.split(self.nodes['Button_type_'..i]:getName(), '_')[3])
		-- print('==index == racetype==', index == racetype, index , racetype)
		if index == racetype then
			g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):show()
		else
			g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):hide()
		end
	end
	local herodata = {}
	if racetype == 6 then
		herodata = self.herolist
	else
		for i,v in ipairs(self.herolist) do
			if g_tab("TAB_Hero", v.configid, 'HeroRace') == racetype then
				table.insert(herodata, v )
			end
		end
	end
	if #herodata == 0 then
		self.nodes.Image_no_list:show()
	else
		self.nodes.Image_no_list:hide()
	end
	self:stopAllActions()
	self.nodes.ListView_goods:removeAllChildren()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_goods, -- 列表
	    num = 5, --每行多少列
	    datas = herodata, --所有数据
	    item = self.nodes.Panel_item_hero, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	-- g_createListViewItem(self, self.nodes.ListView_goods, 5, herodata, self.nodes.Panel_item_hero, handler(self, self.drawItem), #herodata)
end

function UIResonanceHeroSelect:drawItem(Panel_item_hero)
	Panel_item_hero.item = G_ItemAll:icon({configid = Panel_item_hero.data.configid, netData = Panel_item_hero.data})
	Panel_item_hero:addChild(Panel_item_hero.item)
	if self._args._type == 1 then
		if table.indexOf(self.baseHero, Panel_item_hero.data.id) ~= nil then
			Panel_item_hero.item:show_Image_lock()
			Panel_item_hero.item.isBase = true
		else
			self:addTouchEventListenerWithType(Panel_item_hero, handler(self, self.chooseHero))
		end
	else
		if table.indexOf(self.sunHero, Panel_item_hero.data.id) ~= nil then
			Panel_item_hero.item:show_Image_lock()
			Panel_item_hero.item.isSun = true
		else
			self:addTouchEventListenerWithType(Panel_item_hero, handler(self, self.chooseHero))
		end
	end	
end


function UIResonanceHeroSelect:chooseHero(item)
	if item.item.isBase then
		return
	end
	if item.item.isSun then
		return
	end	
	local func = function (  )
		if self.choosehero and self.choosehero.item then
			self.choosehero.item:setSelect(false)
		end
		if self.choosehero == item then
			item.item:setSelect(false)
			self.choosehero = nil
		else
			item.item:setSelect(true)
			self.choosehero = item
		end
	end
	 if UISureAgainUnloads:checkIsLineBase(self._args.baseid,item.data.id) then
        
        g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {item.data.id}, allline = true,baseid = self._args.baseid,callfun = function (  )
            -- g_showListTips(1660)
            func()
        end})
    else
        func()    
    end
	
end

function UIResonanceHeroSelect:addCost( ... )
	local cost = {}
	local needCostData = {}
	for k,p in ipairs(self.lastHero.soul_hole) do
		 for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
	        if k == v.Position and v.Level == p and p ~= -1 then	          
	           table.insert(cost,v.u_Recast)
	           break
	        end
	    end
	end
   	local giftData = {}
    for k,p in ipairs(self.lastHero.learn_skill) do
    	for i,v in ipairs(g_tabSrc("TAB_LearnSkill")) do
	        if v.SkillId == p then
	            -- for a,b in ipairs(v.u_Forget) do
	            -- 	table.insert(cost,b)
	            -- end
	            for a,b in ipairs(v.u_Cost) do
	            	table.insert(cost,b)
	            end
	            break
	        end
	    end
    end
    cost = self:merge(cost)
    
    return cost
end

function UIResonanceHeroSelect:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

function UIResonanceHeroSelect:sureFunc()
	if self.choosehero ~= nil then
		self.lastHero = table.clone(self.choosehero.data)
		-- dump(self.lastHero)
		local cost1 = self:addCost()
		dump(cost1)
		local func = function (  )
			local reader = resonate_pb.MSG_RESONATE_EXTENDSUP_REQ()
			local cost = reader.hero:add() 
			
			if self.data.OriginPost == 0 then
				cost.heroid = self.choosehero.data.id
			else
				if next(cost1) then
					reader.isrestart = 1	
					print("------1")
				else
					reader.isrestart = 0
					print("------2")
				end			

				-- a = 1+w
				cost.baseid = self._args.baseid
				cost.heroid = self.choosehero.data.id
			end	
			cost.index = self.data.Position
			NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_EXTENDSUP_REQ, reader)
		end
	    if self.data.OriginPost == 0 then
	    	cost1 = {}
	    end	
	    if next(cost1) then
	    	
	    	  g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(1326),8002,cost1[1][2] ),function ()
		        for k,v in ipairs(cost1) do
		        	if ItemCache.getItemCount(v[1]) < v[2] then
		        		return g_showItemNotEnough(v[1])
		        	end	
		        end
		       	func()
		    end,nil,1,3)	
	    else
    		func()
	    end	
		
		
	else
		self:close()
	end
end

function UIResonanceHeroSelect:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RESONATE_EXTENDSUP_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
		if self._args._type == 2 then
			local hero = HeroCache.getHeroInfo(self.lastHero.id)
			if reader.award then
				g_award(reader)
			end	
			-- printLog(reader)
			dump(self.lastHero)
			dump(hero)
			g_openDlgWithName("UIResonanceEquip",nil,{lastHeroData = self.lastHero,newHeroData = hero})
		end	
		self:close()
	end
end

return UIResonanceHeroSelect