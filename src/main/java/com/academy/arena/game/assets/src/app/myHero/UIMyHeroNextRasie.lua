local UIMyHeroNextRasie = class("UIMyHeroNextRasie",UIBase)

function UIMyHeroNextRasie:onInit()
	self.csbPath = "res/ccs/UIMyHeroNextRasie.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.heroData = self._args.heroData
	self._type = self._args._type
	self.index = self._args.index
	self.hero = g_tab("TAB_Hero",self.heroData.configid)
	self.selectSkillIndex = self.heroData.shapeid
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }
   
    self.Panel_draw = nil
    print("11111111111111",self._type)
    	self.Panel_draw = g_seekWidgetByName(self.nodes.Panel_unlock,"Panel_draw")
    	self.nodes.Panel_change:hide()
    	self.nodes.Panel_unlock:show()
    	self.Image_race = g_seekWidgetByName(self.nodes.Panel_unlock,"Image_race")
	    self.Text_name = g_seekWidgetByName(self.nodes.Panel_unlock,"Text_name")
	    self.Text_star_lv = g_seekWidgetByName(self.nodes.Panel_unlock,"Text_star_lv")
    	self.Text_tips_1 = g_seekWidgetByName(self.nodes.Panel_unlock,"Text_tips_1")
    	self:drawUnLock()


    	local effect = GameEffect.createEffect(self,4,247,nil,nil,false,true)
		-- effect:setScale(0.8)
	    effect:setPosition(cc.p(self.nodes.Panel_fire_effect:getContentSize().width / 2, self.nodes.Panel_fire_effect:getContentSize().height / 2))
	    if self.heroData.star <= 17 then
	    	effect:setAnimation(0,"animation_2",true)

	    else
	    	effect:setAnimation(0,"animation_1",true)
	    end		
	    effect:addTo(self.nodes.Panel_fire_effect)
    -- elseif self._type == 2 then
    -- 	self.Panel_draw = g_seekWidgetByName(self.nodes.Panel_liberate,"Panel_draw")
    -- 	self.nodes.Panel_liberate:show()
    -- 	self.nodes.Panel_change:hide()
    -- 	self.nodes.Panel_unlock:hide()

    -- 	self.Image_race = g_seekWidgetByName(self.nodes.Panel_liberate,"Image_race")
	   --  self.Text_name = g_seekWidgetByName(self.nodes.Panel_liberate,"Text_name")
	   --  self.Text_star_lv = g_seekWidgetByName(self.nodes.Panel_liberate,"Text_star_lv")

    -- 	self:drawLiberate()
   	-- else
   	-- 	self.Panel_draw = g_seekWidgetByName(self.nodes.Panel_change,"Panel_draw")
    -- 	self.nodes.Panel_liberate:hide()
    -- 	self.nodes.Panel_change:show()
    -- 	self.nodes.Panel_unlock:hide()

    -- 	self.Image_race = g_seekWidgetByName(self.nodes.Panel_change,"Image_race")
	   --  self.Text_name = g_seekWidgetByName(self.nodes.Panel_change,"Text_name")
	   --  self.Text_star_lv = g_seekWidgetByName(self.nodes.Panel_change,"Text_star_lv")

    -- 	self:drawChange()
   	-- end 	
   	if self.heroData.configid == 61503 then
		self.isChangepng = true
		-- self.nodes.Text_tips:setString(g_getStrById(4223))
		self.nodes.Image_next_skill_2:loadTexture('common_402.png',1)
	end
 	local modelid
	if self.heroData.skinid ~= 0 then
		local skinid = g_tab("TAB_Skin",self.heroData.skinid,"s_ModelId")
	    modelid = LocalData.getHeroBaseInfo(self.heroData.configid, self.heroData.star).RoleShapesID
	    for i,v in pairs(SkinCache.skinList) do
	        if g_tab("TAB_Skin",v.configid,"HeroId") == self.heroData.configid and self.heroData.skinid == v.configid then
	            modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
	        end
	    end
	else
		local RoleShapesID = LocalData.getHeroBaseInfo(self.heroData.configid, g_tab("TAB_Hero",self.heroData.configid, 'InitialStar')).RoleShapesID
		modelid = RoleShapesID
    end
    self.Image_race:loadTexture(self.raceImgs[self.hero.HeroRace],1)
    self.Text_name:setString(self.hero.s_Name)
    self.Text_star_lv:setString(self.heroData.star-10)

    local hero = GameEffect.createEffect(self,0,modelid,nil,nil,false)
    self.Panel_draw:removeAllChildren()
	self.Panel_draw:stopAllActions()
	local effect = GameEffect.createEffect(self,0,modelid, nil, nil, false, true)
    effect:setScale(0.5)
    effect:setPosition(cc.p(self.Panel_draw:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_draw)


    UIBase:addTouchEventListenerWithType(self.nodes.Image_next_skill_1,function (  )
    	g_openDlgWithName("UIMyHeroNextSelect",nil,{heroData = self.heroData,skillIndex = 1})
    end)
    UIBase:addTouchEventListenerWithType(self.nodes.Image_next_skill_2,function (  )
    	g_openDlgWithName("UIMyHeroNextSelect",nil,{heroData = self.heroData,skillIndex = 2 })
    end)

end	

function UIMyHeroNextRasie:drawUnLock(  )
	dump(self.heroData.star)
	dump(self._args.index)
	local data
	if self.heroData.star <=17 then
		data = LocalData.getElevateStarInfo(self.heroData.configid,12 + self._args.index)
	else
		data = LocalData.getElevateStarInfo(self.heroData.configid,17 + self._args.index)	 
	end	
	-- g_seekWidgetByName(self.nodes.Panel_unlock,"Text_level_num_1"):setString(self.heroData.lv)
	-- g_seekWidgetByName(self.nodes.Panel_unlock,"Text_level_num_2"):setString(data.MaxLevel)
	local num = 0
	if self.heroData.star <= 17 then
		num = self.heroData.star - 13
	else
		num = self.heroData.star - 18
	end	
	-- for i=1,4 do
	-- 	if  g_isFinishByIndex(self.heroData.stepbits,i) then
	-- 		num = num + 1
	-- 	end	
	-- end

	dump(num)
	if num == 0 then
		self.nodes.Image_circle:hide()
		self.Text_tips_1:setString(string.format(g_getStrById(4052),string.format(g_getStrById(4154),(self.index))) )
		-- self.nodes.Text_tips_2:setString(string.format(g_getStrById(4154),(num+1)))
		self.nodes.Text_tips_2:setString(string.format(g_getStrById(4053),string.format(g_getStrById(4154),(self.index))) )
	else
		self.nodes.Image_circle:loadTexture("ui_myheronextrasie_"..num..".png",1)
		-- self.Text_tips_1:setString(string.format(g_getStrById(4154),num))
		self.Text_tips_1:setString(string.format(g_getStrById(4052),string.format(g_getStrById(4154),(self.index))) )
		-- self.nodes.Text_tips_2:setString(string.format(g_getStrById(4154),num))
		self.nodes.Text_tips_2:setString(string.format(g_getStrById(4053),string.format(g_getStrById(4154),(self.index))) )
	end		
	
	if g_isFinishByIndex(self.heroData.stepbits,self.index) then
		g_gray(g_seekWidgetByName(self.nodes.Panel_unlock,"Button_unlock"))
		g_seekWidgetByName(self.nodes.Panel_unlock,"Button_unlock"):setEnabled(false)
	end	
	self.nodes.Text_unlock:hide()
	if self._args.isnotUp then
		g_seekWidgetByName(self.nodes.Panel_unlock,"Button_unlock"):hide()
		self.nodes.Text_unlock:show()
	end
	g_seekWidgetByName(self.nodes.Panel_unlock,"Button_unlock",handler(self,self.lock1))
	self.starUpNeedHeros = {}
	self.starUpNeedHeros[1] = {}
	self.starUpNeedHeros[2] = {}
	self.starUpNeedHeros[3] = {}
	-- local args = {
	--     parentUI = self, -- 父节点
	--     listView = self.nodes.ListView_next_att, -- 列表
	--     num = 2, --每行多少列
	--     datas = data.u_Attribute, --所有数据
	--     item = self.nodes.Panel_text, -- 需要多次创建的控件
	--     updateFunc = handler(self,self.updateattbasicnum), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	--     maxNum = #data.u_Attribute, --最大数据  应该跟datas 长度 一样
	--     itemAction = nil, -- 控件效果 有默认的
	--     parentLayer = nil, -- 默认参数 可以不传
	--     boder = nil, -- 默认参数 可以不传 会自动计算
	--     index = nil, -- 默认参数 可以不传 默认从1 开始
	--     haveAction = nil, -- 是否要动画
	--     showNum = #data.u_Attribute -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	-- }
	-- g_createListViewItemNew(args)
	-- dump(data)
	self.nodes.Text_level_next_plus:setString(data.s_Explain)
	
	-- local cost = {
	-- 	data.u_Consume1[1],data.u_Consume2[1]
	-- }
	self.consume1 = data.u_Consume1
	self.consume2 = data.u_Consume2
	self.Expends_Num = #data.u_Consume1 + #data.u_Consume2
	self.cost = cost
	self:drawStarHeroNum()
	-- for i=1,2 do
	-- 	local item = g_seekWidgetByName(self.nodes.Panel_unlock,"Image_cost_"..i)
	-- 	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	-- 	local Text_num = g_seekWidgetByName(item,"Text_num")

	-- end
	
end

function UIMyHeroNextRasie:drawStarHeroNum()
	local nowaddeds = {}
	local nowitemss = {}
	local allEnough = true

	local rewardDataNum = self.Expends_Num
    local margin = self.nodes.ListView_1:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_1:getContentSize().width - allMargin - self.nodes.Panel_usehero_1:getContentSize().width*rewardDataNum)/2
    local layout = nil
    self.nodes.ListView_1:removeAllChildren()
    self.nodes.ListView_1.cells = {}
   for i=1,self.Expends_Num do
        local Panel_item = self.nodes.Panel_usehero_1:clone()
        table.insert(self.nodes.ListView_1.cells,Panel_item)
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_1:getContentSize().width,self.nodes.Panel_usehero_1:getContentSize().height)
            self.nodes.ListView_1:addChild(layout)
        end
        local x = (i-1)*(Panel_item:getContentSize().width + margin) + boder
        Panel_item:setPosition(cc.p(x,0))
        layout:addChild(Panel_item)
    end

	-- for i=1,self.Expends_Num do
	-- 	local item = self.nodes.Panel_usehero_1:clone()
	-- 	self.nodes.ListView_1:pushBackCustomItem(item)
	-- end
	for i=1,self.Expends_Num do
		
		local v = self.nodes.ListView_1.cells[i]
		if i <= #self.consume1 then
			local needData =self.consume1[i]
			if needData and needData[1] then
				v:show()
				local needRace = needData[1]
				local needStar = needData[2]
				local needNum  = needData[3]
				local needQuality  = needData[4]
				local Image_expends_bg 			= g_seekWidgetByName(v,"Image_expends_bg"):show()
				local Image_expends_icon 		= g_seekWidgetByName(v,"Image_expends_icon"):show()
				local Image_expends_special_lv 	= g_seekWidgetByName(v,"Image_expends_special_lv"):show()
				local Text_expends_num 			= g_seekWidgetByName(v,"Text_expends_num"):show()
				local Panel_expends_star 		= g_seekWidgetByName(v,"Panel_expends_star"):show()
				local Panel_expends_star_high 	= g_seekWidgetByName(v,"Panel_expends_star_high"):show()
				local Text_star_lv 				= g_seekWidgetByName(v,"Text_star_lv"):show()
				local Text_usehero_name 		= g_seekWidgetByName(v,"Text_usehero_name"):show()
			
				Text_usehero_name:setString('')
				Image_expends_bg:removeAllChildren()
				Image_expends_bg:setTouchEnabled(false)
				Image_expends_bg:loadTexture("quality_bg_" .. needQuality .. ".png",1)
				if needRace == -1 then
					g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_0.png",self)
					Image_expends_special_lv:loadTexture(self.raceImgs[6],1)
				elseif needRace == 0 then
					local needConfigid = self.heroData.configid
					local Icon = LocalData.getHeroBaseInfo(needConfigid,needStar).Icon
					Text_usehero_name:setString(g_tab('TAB_Hero', needConfigid, 's_Name'))
					g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. Icon ..".png",self)
					local race = g_tab("TAB_Hero",self.heroData.configid,"HeroRace")
					dump(race)
					Image_expends_special_lv:loadTexture(self.raceImgs[race],1)

					if #self.starUpNeedHeros[i] == 0 then
						for j,k in ipairs(HeroCache.heroInfo) do
							if k.lock == 0 and k.configid == self.heroData.configid and k.id ~= self.heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
								if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
									local temp = {}
									temp._type = 1
									temp.id = k.id
									temp.lv = k.lv
									temp.configid = k.configid
									table.insert(self.starUpNeedHeros[i], temp)
									table.insert(nowaddeds, k.id)
								end
							end
						end
					end

				elseif needRace >= 1 and needRace <= 5 then
					g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_0.png",self)
					Image_expends_special_lv:loadTexture(self.raceImgs[needRace],1)
					
					if needStar == 3 and #self.starUpNeedHeros[i] == 0 then
						for j,k in ipairs(HeroCache.heroInfo) do
							if k.lock == 0 and k.id ~= self.heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'HeroRace') == needRace and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
								if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
									local temp = {}
									temp._type = 1
									temp.id = k.id
									temp.lv = k.lv
									temp.configid = k.configid
									table.insert(self.starUpNeedHeros[i], temp)
									table.insert(nowaddeds, k.id)
								end
							end
						end
					end
				else
					local needConfigid = needRace
					local Icon = LocalData.getHeroBaseInfo(needConfigid,needStar).Icon
					Text_usehero_name:setString(g_tab('TAB_Hero', needConfigid, 's_Name'))
					g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. Icon ..".png",self)
					local race = g_tab("TAB_Hero",needConfigid,"HeroRace")
					Image_expends_special_lv:loadTexture(self.raceImgs[race],1)

					if #self.starUpNeedHeros[i] == 0 then
						for j,k in ipairs(HeroCache.heroInfo) do
							if k.lock == 0 and k.configid == needConfigid and k.id ~= self.heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
								if #self.starUpNeedHeros[i] < needNum and not table.indexOf(nowaddeds, k.id) then
									local temp = {}
									temp._type = 1
									temp.id = k.id
									temp.lv = k.lv
									temp.configid = k.configid
									table.insert(self.starUpNeedHeros[i], temp)
									table.insert(nowaddeds, k.id)
								end
							end
						end
					end
				end

				local haveNum = #self.starUpNeedHeros[i]
				if haveNum == 0 then
					g_gray(Image_expends_icon)
				else
					g_disGray(Image_expends_icon)
					-- dump(self.starUpNeedHeros)
					if self.starUpNeedHeros[i][1]._type == 0 then
						local a = g_tab("TAB_Item",ItemCache.getItemInfo(self.starUpNeedHeros[i][1].id).configid)
						g_loadTextureByCode(Image_expends_icon,"res/icon/Item/item_".. a.Icon ..".png",self)
					else
						local a = g_tab("TAB_Item",HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).configid)
						local d = LocalData.getHeroBaseInfo(HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).configid,a.Star)
						local skinid = HeroCache.getHeroInfo(self.starUpNeedHeros[i][1].id).skinid
						local icon = d.Icon
						if skinid > 0 then
							icon = icon..g_tab('TAB_Skin', skinid, 's_ModelId')
						end
						g_loadTextureByCode(Image_expends_icon,"res/icon/HeroHead/herohead_".. icon ..".png",self)
					end
				end
				Text_expends_num:setString(haveNum.."/"..needNum)
				if haveNum < needNum then
					allEnough = false
				end

				self:remReddot(v)
				if haveNum < needNum then
					local _canadd, _nowaddeds, _nowitemss = HeroCache.reddotHeroStar(1, self.heroData, nil, nil, nil, i, nowaddeds, nowitemss)
                    if _nowaddeds then
						nowaddeds = _nowaddeds
						nowitemss = _nowitemss
					end
                    if _canadd and not self._args.isnotUp then
                        self:addReddot(self.__cname, v, -2, -2, nil, 1, self.heroData.id, nil, 'noinsert')
                    end
				end

				g_setStar(Panel_expends_star,Panel_expends_star_high,needStar)
				v.needRace = needRace 
				v.needStar = needStar 
				v.needNum  = needNum  
				v.index = i
				v.heroData = self.heroData
				UIBase:addTouchEventListenerWithType(v,handler(self,self.touchStarUpSelect))
			else
				v:hide()
			end
		else
			local needData =self.consume2[i -#self.consume1 ]
			for i,v in ipairs(v:getChildren()) do
				if v:getName() == 'Image_expends_bg' then
					v:removeAllChildren()
					local Item = G_ItemAll:icon({configid = needData[1]})
					Item:setScale(0.87)
					Item:hideCount()
					v:addChild(Item)
					if ItemCache.getItemCount(needData[1]) < needData[2] then
						Item:setGray()
					end
					g_showItemTips(v, {configid = needData[1]})
				elseif v:getName() == 'Panel_1' then
					local Text_expends_num = g_seekWidgetByName(v,"Text_expends_num")
					-- Text_expends_num:setAnchorPoint(0.5,0.5)
					-- Text_expends_num:setTextHorizontalAlignment(cc.TEXT_ALIGNMENT_RIGHT)
					Text_expends_num:setString(g_getBigNumString(ItemCache.getItemCount( needData[1]))..'/'..g_getBigNumString(needData[2]))
					if Text_expends_num:getContentSize().width > Text_expends_num:getParent():getContentSize().width then
						Text_expends_num:setTextHorizontalAlignment(cc.TEXT_ALIGNMENT_LEFT)
						local diff = Text_expends_num:getContentSize().width - Text_expends_num:getParent():getContentSize().width
						local posx = Text_expends_num:getPositionX() + diff
						Text_expends_num:setPositionX(Text_expends_num:getPositionX() + diff)
						local fadeIn = cc.FadeIn:create(0.5)
						local fadeOut = cc.FadeOut:create(0.5)
						local move = cc.MoveTo:create(Text_expends_num:getParent():getContentSize().width / 50,cc.p(Text_expends_num:getPositionX() - 50,Text_expends_num:getPositionY()))
						local callFunc = cc.CallFunc:create(function()
							Text_expends_num:setPosition(cc.p(posx,Text_expends_num:getPositionY()))
						end) 
						local delay = cc.DelayTime:create(0.5)
						local seq = cc.Sequence:create(fadeIn,move,fadeOut,callFunc)
						local repet = cc.RepeatForever:create(seq)
						Text_expends_num:runAction(repet)
					end
				else
					v:hide()
				end
			end	
		end	
	end
	-- dump(self.cost)
end

function UIMyHeroNextRasie:isHeroenough()
	local starlvlimit = true
	local localHeroData = self.hero
	local num = 0
	for j, heroData in ipairs(HeroCache.heroInfo) do
		local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID, heroData.star)
        if heroData.id == self.heroData.id then
			local funcstarnums = function(u_NeedStar)
		        for i, v in ipairs(u_NeedStar) do
		            local uppnum = 0
		            for m, k in ipairs(HeroCache.starNum) do
		                if m >= v[1] then
		                    uppnum = uppnum + k
		                end
		            end
		            if uppnum < v[2] then
		            	num = uppnum
		                return false
		            end
		        end
		        return true
		    end
		    if heroData.star >= 10 and heroData.star <= 22 then
	            starlvlimit = funcstarnums(nowStarData.u_NeedStar)
		    end
		end
	end
	return not starlvlimit,num
end

function UIMyHeroNextRasie:lock1()
	for i,v in ipairs(self.consume1) do
		for k,m in ipairs(v) do
			if v[3] > #self.starUpNeedHeros[i] then
				print("道具不足22")
				g_showTipsById(271)
				return
			end
		end
	end
	for i,v in ipairs(self.consume2) do
		for k,m in ipairs(v) do
			if v[2] > ItemCache.getItemCount(v[1]) then
				g_showItemNotEnough(v[1])
				return
			end
		end
	end
	local isenoughero,num = self:isHeroenough()
	if isenoughero then
		g_openTips(string.format(g_getStrById(4384),num))
		return
	end
	local reader = hero_pb.MSG_HERO_UP_STAR_REQ()
	reader.hero_id = self.heroData.id
	-- reader.starstep = self.index
	for i,v in ipairs(self.starUpNeedHeros) do
		if #v ~= 0 then
			local cost = reader.cost:add() -- 数组中的元素是对象，用add来添加
			for k,m in ipairs(v) do
				local costdata = cost.costdata:add()
				costdata.ctype = m._type
				costdata.id = m.id
				
			end
		end
	end
	-- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_STAR_STEP_REQ,reader)
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_UP_STAR_REQ,reader)
end

function UIMyHeroNextRasie:touchStarUpSelect(sender)
	if g_isFinishByIndex(self.heroData.stepbits,self.index) then
		return
	end	
	g_openDlgWithName("UIMyHeroUp",nil,{index = sender.index,needRace = sender.needRace,needStar = sender.needStar,needNum = sender.needNum,selectDatas = self.starUpNeedHeros,heroData =self.heroData,from = "UIMyHeroNextRasie"})
end

function UIMyHeroNextRasie:setStarUpNeedHeros(datas)
	self.starUpNeedHeros = datas
end

function UIMyHeroNextRasie:updateattbasicnum( item )
	local text = g_seekWidgetByName(item,"Text_level_next_plus")

	local name = g_tab("TAB_Attribute",item.data[1],"s_Describe")
	local str 
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		str =  g_tab("TAB_Attribute",item.data[1],"s_Describe").."+"..item.data[2]/100 .."%"
	else
		str =  g_tab("TAB_Attribute",item.data[1],"s_Describe").."+"..item.data[2]
	end
	text:setString(str)
end

function UIMyHeroNextRasie:drawLiberate( ... )
	local data = LocalData.getElevateStarInfo(self.heroData.configid,self.heroData.star+1,1)
	g_seekWidgetByName(self.nodes.Panel_liberate,"Text_level_num_1"):setString(self.heroData.lv)
	g_seekWidgetByName(self.nodes.Panel_liberate,"Text_level_num_2"):setString(data.MaxLevel)

	local Panel_star_high_old =  g_seekWidgetByName(self.nodes.Panel_liberate,"Panel_star_high_old")
	local Panel_star_high_new = g_seekWidgetByName(self.nodes.Panel_liberate,"Panel_star_high_new")

	g_seekWidgetByName(Panel_star_high_old,"Text_star_lv"):setString(self.heroData.star-10)
	g_seekWidgetByName(Panel_star_high_new,"Text_star_lv"):setString(self.heroData.star-10 + 1)
	for i=1,4 do
		local item = g_seekWidgetByName(self.nodes.Panel_liberate,"Text_level_next_plus_"..i):hide()
		if i <= #data.u_Attribute then
			item:show()
			local name = g_tab("TAB_Attribute",data.u_Attribute[i][1],"s_Describe")
			local str 
			if g_tab("TAB_Attribute",data.u_Attribute[i][1],"Percent") == 2 then
				str =  g_tab("TAB_Attribute",data.u_Attribute[i][1],"s_Describe").."+"..data.u_Attribute[i][2]/100 .."%"
			else
				str =  g_tab("TAB_Attribute",data.u_Attribute[i][1],"s_Describe").."+"..data.u_Attribute[i][2]
			end
			item:setString(str)
		end	
	end
	g_seekWidgetByName(self.nodes.Panel_liberate,"Text_reset"):setString(g_getStrById(1))
	g_seekWidgetByName(self.nodes.Panel_liberate,"Image_next_skill_1",handler(self,self.choseSkill))
	g_seekWidgetByName(self.nodes.Panel_liberate,"Image_next_skill_2",handler(self,self.choseSkill))
	if self.heroData.star <= 13 then
		g_seekWidgetByName(self.nodes.Panel_liberate,"Image_next_skill_2"):hide()
		g_seekWidgetByName(self.nodes.Panel_liberate,"Image_next_skill_1"):setPositionX(180)
	end	
	g_seekWidgetByName(self.nodes.Panel_liberate,"Button_unlock",handler(self,self.lock))

	if self.heroData.stepbits <4 then
		g_seekWidgetByName(self.nodes.Panel_liberate,"Text_tips"):show()
	else
		g_seekWidgetByName(self.nodes.Panel_liberate,"Text_tips"):hide()	
	end
end

function UIMyHeroNextRasie:lock( ... )
	if not g_isFinishByIndex(self.heroData.stepbits,4) then
		return
	end
	
	local reader = hero_pb.MSG_HERO_STAR_LIBERATE_REQ()
	reader.hero_id = self.heroData.id 
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_STAR_LIBERATE_REQ,reader)	
end

function UIMyHeroNextRasie:choseSkill( sender )
	if self._type == 2 then
		if sender == g_seekWidgetByName(self.nodes.Panel_liberate,"Image_next_skill_1") then
			self.selectSkillIndex = 1
		else
			self.selectSkillIndex = 2
		end	
	elseif self._type == 3 then
		if sender == g_seekWidgetByName(self.nodes.Panel_change,"Button_next_skill_1") then
			self.selectSkillIndex = 1

		else
			self.selectSkillIndex = 2
		end	
	end	
end

function UIMyHeroNextRasie:drawChange( ... )
	g_seekWidgetByName(self.nodes.Panel_change,"Button_next_skill_1",handler(self,self.choseSkill))
	g_seekWidgetByName(self.nodes.Panel_change,"Button_next_skill_1_0",handler(self,self.choseSkill))

	self.data = LocalData.getElevateStarInfo(self.heroData.configid,self.heroData.star,1)

	g_seekWidgetByName(self.nodes.Panel_change,"Button_save",handler(self,self.changeSkill))
end

function UIMyHeroNextRasie:changeSkill()
	if self.data.u_Rune[self.selectSkillIndex] == self.heroData.shapeid then
	else
		local reader = hero_pb.MSG_HERO_STAR_SHAPE_REQ()
		reader.hero_id = self.heroData.id
		reader.shapeid = self.data.u_Rune[self.selectSkillIndex]
		-- dump(self.data.u_Rune[self.selectSkillIndex])
		NetWorkManager.sendMsg(msg_pb.MSGID_HERO_STAR_SHAPE_REQ,reader)
	end		
end

function UIMyHeroNextRasie:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_STAR_LIBERATE_RESP and reader.returncode == 0 then
		self:close()
	elseif msgId == msg_pb.MSGID_HERO_STAR_STEP_RESP and reader.returncode == 0 then
		self:close()
	elseif msgId == msg_pb.MSGID_HERO_STAR_SHAPE_RESP and reader.returncode == 0 then
		self:close()
	elseif msgId == msg_pb.MSGID_HERO_UP_STAR_RESP 	and reader.returncode == 0 then
		self:close()
	end
end

return UIMyHeroNextRasie