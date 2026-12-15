local UIHeroUniqueRaise = class("UIHeroUniqueRaise",UIBase)

function UIHeroUniqueRaise:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueRaise.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_ques, function()
		g_openDlgWithName("UIRule",nil,{92})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_overview, function()
		g_openDlgWithName("UIHeroUniqueDataList",nil,{item = self._args.item})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_anew, function()
		if self._args.unactive then
			g_showTipsById(689)
		else 
			g_openDlgWithName("UIHeroUniqueSell",nil,{item = self._args.item, heroid = self._args.heroid})
		end
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_save, handler(self, self.onBtnClickHandler))
	self.touch_Button_up = g_seekWidgetByName(self.nodes.Panel_cost, 'Button_up')
	self.touch_Button_up:onTouch(function(event)
		if event.name == "began" then
			AudioUtils.playButtonEffect()
			self.Button_lv_up_touch = true
			self.lv_up_time = g_server_time + 0.2
			self.touch_Button_up:setScale(1.1)
		elseif event.name == "ended" then
			self.Button_lv_up_touch = false
			self.touch_Button_up:setScale(1)
			self:onBtnupHandler()
		elseif event.name == "cancelled" then
			self.Button_lv_up_touch = false
			self.touch_Button_up:setScale(1)
		end
	end)
	self:addTouchEventListenerWithType(g_seekWidgetByName(self.nodes.Panel_up_star, 'Button_up'), handler(self, self.onStarupHandler))
	self:drawUI()

	local effec2 = GameEffect:create(self,4,209, nil, nil, false, true)
    effec2:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
    effec2:setAnimation(0,"animation",true)
    effec2:addTo(self.nodes.Panel_effect)
end

function UIHeroUniqueRaise:drawUI()
	self._args.item = ExclusiveCache.getExclusive(self._args.item.id, self._args.item.configid)
	local levelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level)
	local tlevelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level + 1)
	local gradecfg = self:getExclsGrade(self._args.item.configid, self._args.item.grade)
	local tgradecfg = self:getExclsGrade(self._args.item.configid, self._args.item.grade + 1)
	self.nodes.Text_score:setString(levelcfg.LevelScore + gradecfg.GradeScore)
	local gitem = g_itemnodes_cp['ItemShow']:clone()
	gitem:setPosition(cc.p(0,0))
	for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
		if  v:getName() == 'Image_icon' or v:getName() == 'Image_bg' or v:getName() == 'eff_panel' then
		else
			v:hide()
		end
	end
	local eff_panel = g_seekWidgetByName(gitem,"eff_panel")
    eff_panel:removeAllChildren()
    local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
    effect:addTo(eff_panel)
    effect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
    if gradecfg.Quality == 4 then
        effect:setAnimation(0,"animation_2",true)
    elseif  gradecfg.Quality >= 5 then  
        effect:setAnimation(0,"animation_1",true) 
    elseif  gradecfg.Quality == 3 then  
        effect:setAnimation(0,"animation_3",true) 
    end
	self.nodes.Text_title_level:setString(string.format(g_getStrById(361), self._args.item.level))
	if self._args.item.grade > 0 then
		self.nodes.Image_class:show()
		self.nodes.Text_class:setString(self._args.item.grade)
	else
		self.nodes.Image_class:hide()
    end
	g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
	g_loadTextureByCode(g_seekWidgetByName(gitem, 'Image_icon'),"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', self._args.item.configid, 'Icon')..".png",self)
	self.nodes.Panel_unique_item:removeAllChildren()
	self.nodes.Panel_unique_item:addChild(gitem)
	self:addTouchEventListenerWithType(self.nodes.Panel_unique_item, function()
		g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = self._args.item, look = true})
	end)
	self.nodes.Image_black:hide()
	if self._args.unactive then
		g_seekWidgetByName(self.nodes.Image_better_now, 'Text_jihuo'):show()
		g_seekWidgetByName(self.nodes.Image_base_now, 'Text_jihuo'):show()
        self.nodes.Button_anew:hide()
        self.nodes.Image_class:hide()
	else
		g_seekWidgetByName(self.nodes.Image_base_now, 'Text_jihuo'):hide()
		g_seekWidgetByName(self.nodes.Image_better_now, 'Text_jihuo'):hide()
		self.nodes.Button_anew:show()
	end
	self.notenoughid = nil
	self.nodes.Panel_jihuo:hide()
	g_seekWidgetByName(self.nodes.Panel_unique, 'Image_title_level_bg'):show()
	if self._args.unactive then
		self.nodes.Panel_jihuo:show()
		self.nodes.Panel_level:hide()
		self.nodes.Image_black:show()
		g_seekWidgetByName(self.nodes.Panel_unique, 'Image_title_level_bg'):hide()
		local u_att = {}
		local grade
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid then
				for m,n in ipairs(v.u_Attitude) do
					if not u_att[n[1]] then
						u_att[n[1]] = 0
					end
					u_att[n[1]] = n[2]
				end
				grade = v
			elseif grade then
				break
			end
		end
		local maxlevel
		local lvtyppe = g_tab('TAB_Exclusive', self._args.item.configid, 'LvType')
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
			if v.LvType == lvtyppe then
				maxlevel = v
			elseif maxlevel then
				break
			end
		end
		for i,n in ipairs(maxlevel.u_Attitude) do
			if not u_att[n[1]] then
				u_att[n[1]] = 0
			end
			u_att[n[1]] = u_att[n[1]] + n[2]
		end
		local argsdata = {}
		for k,v in pairs(u_att) do
			table.insert(argsdata, {tonumber(k), tonumber(v)})
		end
		-- g_seekWidgetByName(self.nodes.Image_base_now, 'Text_jihuo'):setString()
		-- g_seekWidgetByName(self.nodes.Image_better_now, 'Text_jihuo'):setString()
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
			if v.LvType == g_tab('TAB_Exclusive', self._args.item.configid, 'LvType') and v.Level == 1 then
				local args = {
				    parentUI = self, -- 父节点
				    listView = self.nodes.ListView_datas, -- 列表
				    num = 1, --每行多少列
				    datas = argsdata, --所有数据
				    item = self.nodes.Panel_skill, -- 需要多次创建的控件
				    updateFunc = handler(self,self.updataUnActiveAttr), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				    maxNum = #argsdata, --最大数据  应该跟datas 长度 一样
				    itemAction = nil, -- 控件效果 有默认的
				    parentLayer = nil, -- 默认参数 可以不传
				    boder = nil, -- 默认参数 可以不传 会自动计算
				    index = nil, -- 默认参数 可以不传 默认从1 开始
				    haveAction = nil, -- 是否要动画
				    showNum = #argsdata -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
				}
				g_createListViewItemNew(args)
				break
			end
		end
		local desctab = {}
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid then
				table.insert(desctab, v)
			end
		end
		-- local args = {
		--     parentUI = self, -- 父节点
		--     listView = self.nodes.ListView_better, -- 列表
		--     num = 1, --每行多少列
		--     datas = desctab, --所有数据
		--     item = self.nodes.Panel_better_data, -- 需要多次创建的控件
		--     updateFunc = handler(self,self.updataUnActiveDesc), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		--     maxNum = #desctab, --最大数据  应该跟datas 长度 一样
		--     itemAction = nil, -- 控件效果 有默认的
		--     parentLayer = nil, -- 默认参数 可以不传
		--     boder = nil, -- 默认参数 可以不传 会自动计算
		--     index = nil, -- 默认参数 可以不传 默认从1 开始
		--     haveAction = nil, -- 是否要动画
		--     showNum = #desctab -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		-- }
		self.nodes.ListView_better:stopAllActions()
		self.nodes.ListView_better:removeAllChildren()
		-- g_createListViewItemNew(args)
		for i,v in ipairs(desctab) do
			local item = self.nodes.Panel_better_data:clone()
			item.data = v
			self:updataUnActiveDesc(item)
			self.nodes.ListView_better:pushBackCustomItem(item)
		end

		-- self.nodes.Image_better_now:hide()
		self.nodes.Panel_better_data:hide()
		self.nodes.Panel_up_star:hide()
		-- self.nodes.Text_max:hide()
		self.nodes.Panel_use_item:removeAllChildren()
		self.nodes.Panel_use_item_1:hide()
		self.nodes.Panel_use_item_2:hide()
		self.nodes.Panel_up_star:hide()
		local u_ActivateCost = g_tab('TAB_Exclusive', self._args.item.configid, 'u_ActivateCost')
		local gitem = G_ItemAll:icon({configid = u_ActivateCost[1], netData = {count = u_ActivateCost[2]}})
		gitem:setCount(ItemCache.getItemCount(u_ActivateCost[1]), u_ActivateCost[2])
		if ItemCache.getItemCount(u_ActivateCost[1]) >= u_ActivateCost[2] then
			gitem:setCountColor('00ff04')
		else
			self.notenoughid = u_ActivateCost[1]
			gitem:setCountColor('FF221D')
		end
		self.nodes.Panel_cost:hide()
		self.nodes.Panel_use_item:addChild(gitem)
		g_showItemTips(self.nodes.Panel_use_item, {configid = u_ActivateCost[1], netData = {count = u_ActivateCost[2]}})
		self.nodes.Text_save:setString(g_getStrById(231))
        self.nodes.Panel_max:hide()
        g_seekWidgetByName(self.nodes.Panel_jihuo, 'Text_max'):setString(g_getStrById(3562))
		self.nodes.Text_unique_name:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Name')..string.format('(%s)', g_getStrById(689)))
        self.nodes.Button_save.type = 1
        self.nodes.Button_save:show()
	else
		local u_Attitude = {}
		local u_cost = nil
		local maxgrade = self:getMaxExclsGrade(self._args.item.configid)
		self.nodes.Panel_level:show()
		-- self.nodes.Text_max:hide()
		self.nodes.Panel_up_star:hide()
		self.nodes.Text_class_num:setString(self._args.item.grade)
		self.nodes.Text_level_num:setString(self._args.item.level)
		-- g_seekWidgetByName(self.nodes.Image_base_now, 'Text_jihuo'):hide()
		-- g_seekWidgetByName(self.nodes.Image_better_now, 'Text_jihuo'):hide()
		self.nodes.Image_3:hide()
		if self._args.item.grade > 0 then
			self.nodes.Text_unique_name:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Name').." " .. string.format(g_getStrById(1699), self._args.item.grade) )
		else
			self.nodes.Text_unique_name:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Name'))
		end
		self.nodes.Text_better:setString(gradecfg.s_AttDes)

		-- local setempty = function(attr, attr1, attr2, attr3)
		-- 	if attr == nil or #attr == 0 then
		-- 		if attr1 and #attr1 > 0 then
		-- 			return {attr1[1], 0}
		-- 		end
		-- 		if attr2 and #attr2 > 0 then
		-- 			return {attr2[1], 0}
		-- 		end
		-- 		if attr3 and #attr3 > 0 then
		-- 			return {attr3[1], 0}
		-- 		end
		-- 	end
		-- 	return attr
		-- end
		self.levelup = nil
		self.gradeup = nil
		self.nodes.Panel_max:hide()
		if self._args.item.level < gradecfg.MaxLevel then
			-- for i,v in ipairs(levelcfg.u_Attitude) do
			-- 	table.insert(u_Attitude, {
			-- 		setempty(v, v, gradecfg.u_Attitude[i], tlevelcfg.u_Attitude[i]),
			-- 		setempty(gradecfg.u_Attitude[i], v, gradecfg.u_Attitude[i], tlevelcfg.u_Attitude[i]),
			-- 		setempty(tlevelcfg.u_Attitude[i], v, gradecfg.u_Attitude[i], tlevelcfg.u_Attitude[i])
			-- 	})
			-- end
			u_cost = levelcfg.u_Cost
			self.nodes.Panel_cost:show()
			self.nodes.Panel_jihuo:hide()
			self.nodes.Panel_up_star:hide()
            self.nodes.Button_save.type = 2
            self.nodes.Button_save:show()
			self.nodes.Text_save:setString(g_getStrById(132))
			self.levelup = true
			dump('升级')
		elseif self._args.item.grade < maxgrade then
			-- for i,v in ipairs(levelcfg.u_Attitude) do
			-- 	table.insert(u_Attitude, {
			-- 		setempty(gradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i]),
			-- 		setempty(v, gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i]),
			-- 		setempty(tgradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i])
			-- 	})
			-- end
			if HeroCache.getHeroInfo(self._args.heroid).star < gradecfg.HeroStar then
				self.nodes.Panel_up_star:show()
				g_seekWidgetByName(self.nodes.Panel_up_star, 'Text_use_2'):setString(string.format(g_getStrById(3558), gradecfg.HeroStar))
			else
				self.nodes.Panel_jihuo:show()
                g_seekWidgetByName(self.nodes.Panel_jihuo, 'Text_max'):setString(g_getStrById(3557))
				g_seekWidgetByName(self.nodes.Panel_jihuo, 'Text_save'):setString(g_getStrById(3110))
			end
			self.nodes.Panel_cost:hide()
			-- u_cost = tgradecfg.u_Cost
            self.nodes.Button_save.type = 3
            self.nodes.Button_save:show()
			self.gradeup = true
			self.Button_lv_up_touch = false
			dump('升阶')
			-- self.nodes.Image_3:show()
			-- self.nodes.Text_save:setString(g_getStrById(3110))
		else
			-- for i,v in ipairs(levelcfg.u_Attitude) do
			-- 	table.insert(u_Attitude, {
			-- 		setempty(gradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, gradecfg.u_Attitude[i]),
			-- 		setempty(v, gradecfg.u_Attitude[i], v, gradecfg.u_Attitude[i]),
			-- 		setempty(gradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, gradecfg.u_Attitude[i])
			-- 	})
			-- end
			-- self.nodes.Text_max:show()
			self.nodes.Button_save:hide()
			self.nodes.Panel_use:hide()
			self.nodes.Panel_max:show()
			self.nodes.Panel_cost:hide()
			self.Button_lv_up_touch = false
		end


		local u_att = {}
		local grade
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid and v.Grade == self._args.item.grade then
				for m,n in ipairs(v.u_Attitude) do
					if not u_att[n[1]] then
						u_att[n[1]] = 0
					end
					u_att[n[1]] = u_att[n[1]] + n[2]
				end
				grade = v
			elseif grade then
				break
			end
		end
		local maxlevel
		local lvtyppe = g_tab('TAB_Exclusive', self._args.item.configid, 'LvType')
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
			if v.LvType == lvtyppe and v.Level <= self._args.item.level then
				maxlevel = v
			end
		end
		for i,n in ipairs(maxlevel.u_Attitude) do
			if not u_att[n[1]] then
				u_att[n[1]] = 0
			end
			u_att[n[1]] = u_att[n[1]] + n[2]
		end
		local argsdata = {}
		if self.levelup then
			for k,v in pairs(u_att) do
				table.insert(argsdata, {tonumber(k), tonumber(v), levelcfg.u_Attitude, tlevelcfg.u_Attitude})
			end
		elseif self.gradeup then
			local gradGet = {} --进阶提升属性
		      gradGet.u_Attitude = {}
		        if self._args.item.grade == 0 then 
                      gradGet.u_Attitude = tgradecfg.u_Attitude
                else
                	for i,v in ipairs(tgradecfg.u_Attitude) do 
                        for k,n in ipairs(gradecfg.u_Attitude) do 
                     	  if i == k and v[1] == n[1] then 
	                          local data = {}
	                          data[1] = v[1]
	                          data[2] = v[2] - n[2]
	                          table.insert(gradGet.u_Attitude,data)
                          end 
                       end
				    end
		        end
			for k,v in pairs(u_att) do
				table.insert(argsdata, {tonumber(k), tonumber(v), gradGet.u_Attitude})
			end
		else
			for k,v in pairs(u_att) do
				table.insert(argsdata, {tonumber(k), tonumber(v)})
			end
		end

		local desctab = {}
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid then
				table.insert(desctab, v)
			end
		end
		self.nodes.ListView_better:stopAllActions()
		self.nodes.ListView_better:removeAllChildren()
		-- local args = {
		--     parentUI = self, -- 父节点
		--     listView = self.nodes.ListView_better, -- 列表
		--     num = 1, --每行多少列
		--     datas = desctab, --所有数据
		--     item = self.nodes.Panel_better_data, -- 需要多次创建的控件
		--     updateFunc = handler(self,self.updataOnActiveDesc), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		--     maxNum = #desctab, --最大数据  应该跟datas 长度 一样
		--     itemAction = nil, -- 控件效果 有默认的
		--     parentLayer = nil, -- 默认参数 可以不传
		--     boder = nil, -- 默认参数 可以不传 会自动计算
		--     index = nil, -- 默认参数 可以不传 默认从1 开始
		--     haveAction = nil, -- 是否要动画
		--     showNum = #desctab -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		-- }
		-- -- self:delayFunc(function ()
		-- -- 	self.nodes.ListView_better:jumpToPercentVertical(1)
		-- -- 	self.nodes.ListView_better.jumpToIndexFunc(1)
		-- -- 	self.nodes.ListView_better:getInnerContainer():setPositionY(1)
		-- -- end)
		-- g_createListViewItemNew(args)
		print('#desctab', #desctab)
		for i,v in ipairs(desctab) do
			local item = self.nodes.Panel_better_data:clone()
			item.data = v
			item.index = i
			self:updataOnActiveDesc(item)
			self.nodes.ListView_better:pushBackCustomItem(item)
		end

		self.nodes.Panel_use_item_1:show()
		self.nodes.Panel_use_item_2:show() 
		self.nodes.Panel_use_item:hide()
		if u_cost then
			for i=1,2 do
				local Image_use_ = g_seekWidgetByName(self.nodes.Panel_cost, 'Image_use_'..i)
				local Image_item_ = g_seekWidgetByName(Image_use_, 'Image_item_'..i)
				local Text_num_ = g_seekWidgetByName(Image_use_, 'Text_num_'..i)
				g_createClickIcon(Image_item_, u_cost[i][1], self)
				Text_num_:setColor(cc.c3b(0,255,5))
				Text_num_:setString(string.format(g_getStrById(1218), g_getBigNumString(ItemCache.getItemCount(u_cost[i][1])), g_getBigNumString(u_cost[i][2])))
				if ItemCache.getItemCount(u_cost[i][1]) < u_cost[i][2] then
					Text_num_:setColor(g_convertColor('#FF221D'))
					self.notenoughid = u_cost[i][1]
				end
			end
		end
		self.nodes.ListView_datas:stopAllActions()
		self.nodes.ListView_datas:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_datas, -- 列表
		    num = 1, --每行多少列
		    datas = argsdata, --所有数据
		    item = self.nodes.Panel_skill, -- 需要多次创建的控件 
		    updateFunc = handler(self,self.updataOnActiveAttr), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #argsdata, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #argsdata -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)

		-- self:addReddot(self.__cname, g_seekWidgetByName(self.nodes.Panel_cost, 'Button_up'), -8, -6, HeroCache.reddotExclusiveUpper, 1, HeroCache.getHeroInfo(self._args.heroid))
		-- self:addReddot(self.__cname, g_seekWidgetByName(self.nodes.Panel_jihuo, 'Button_save'), -8, -6, HeroCache.reddotExclusiveActive, 1, HeroCache.getHeroInfo(self._args.heroid))
		-- self:showReddot()
	end
end

function UIHeroUniqueRaise:onBtnClickHandler(sender)
	print('self._args.heroid', self._args.heroid)
	if sender.type == 1 then
		g_openDlgWithName('UIHeroUniqueUp', nil, {item = self._args.item, unactive = self._args.unactive, heroid = self._args.heroid})
	elseif sender.type == 2 then
		
	elseif sender.type == 3 then
		g_openDlgWithName('UIHeroUniqueUp', nil, {item = self._args.item, heroid = self._args.heroid})
	end
end

function UIHeroUniqueRaise:update()
	if self.Button_lv_up_touch and g_server_time - self.lv_up_time >0  then
		local levelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level)
		local u_cost = levelcfg.u_Cost
		if u_cost then
			for i=1,2 do
				if ItemCache.getItemCount(u_cost[i][1]) < u_cost[i][2] then
					self.notenoughid = u_cost[i][1]
				end
			end
		end
		self.lv_up_time = g_server_time + 0.05
		self:onBtnupHandler()
	end
	
end

function UIHeroUniqueRaise:onBtnupHandler()
	if self.notenoughid then
		self.Button_lv_up_touch = false
		g_showItemNotEnough(self.notenoughid)
	else
		local reader = exclusive_pb.MSG_EXCLUSIVE_LEVEL_REQ()
		reader.heroid = self._args.heroid
		NetWorkManager.sendMsg(msg_pb.MSGID_EXCLUSIVE_LEVEL_REQ, reader)
	end
end

function UIHeroUniqueRaise:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_EXCLUSIVE_ACTIVETE_RESP and reader.returncode == 0 then
		self._args.unactive = nil
		self._args.item = ExclusiveCache.getExclusive(reader.exclusive.id)
		self:drawUI()
	elseif msgid == msg_pb.MSGID_EXCLUSIVE_LEVEL_RESP and reader.returncode == 0 then
		self._args.item = ExclusiveCache.getExclusive(reader.exclusive.id)
		self:drawUI()
	elseif msgid == msg_pb.MSGID_EXCLUSIVE_GRADE_RESP and reader.returncode == 0 then
		self._args.item = ExclusiveCache.getExclusive(reader.exclusive.id)
		self:drawUI()
	elseif msgid == msg_pb.MSGID_EXCLUSIVE_RESOLVE_RESP and reader.returncode == 0 then
        self._args.unactive = true
		self:drawUI()
	end
end

function UIHeroUniqueRaise:getExclsGrade(config, grade)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == config and v.Grade == grade then
			return v
		end
	end
end

function UIHeroUniqueRaise:getExclsLevel(config, level)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
			return v
		end
	end
end

function UIHeroUniqueRaise:getMaxExclsGrade(config)
	local grade = 0
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == config then
			if v.Grade > grade then
				grade = v.Grade
			end
		end
	end
	return grade
end

function UIHeroUniqueRaise:updataUnActiveAttr(item)
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	local Text_data_head = g_seekWidgetByName(item, 'Text_data_head')
	Text_data_head:setString(g_tab("TAB_Attribute",item.data[1],"s_Describe"))
	local Text_num_1 = g_seekWidgetByName(item, 'Text_num_1'):show()
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_num_1:setString("+"..item.data[2]/100 .."%")
	else
		Text_num_1:setString("+"..item.data[2])   
	end
	local Image_go = g_seekWidgetByName(item, 'Image_go'):hide()
	local Text_num_2 = g_seekWidgetByName(item, 'Text_num_2'):hide()
end

function UIHeroUniqueRaise:updataOnActiveAttr(item)
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	local Text_data_head = g_seekWidgetByName(item, 'Text_data_head')
	Text_data_head:setString(g_tab("TAB_Attribute",item.data[1],"s_Describe"))
	local Text_num_1 = g_seekWidgetByName(item, 'Text_num_1'):show()
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_num_1:setString("+"..item.data[2]/100 .."%")
	else
		Text_num_1:setString("+"..item.data[2])   
	end
	if self._args.unactive then
		local Image_go = g_seekWidgetByName(item, 'Image_go'):hide()
		local Text_num_2 = g_seekWidgetByName(item, 'Text_num_2'):hide()
	else
		local Image_go = g_seekWidgetByName(item, 'Image_go')
		local Text_num_2 = g_seekWidgetByName(item, 'Text_num_2')
		if self.gradeup then
			if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
				Text_num_2:setString("+"..(item.data[3][item.index][2])/100 .."%")
			else
				Text_num_2:setString("+"..(item.data[3][item.index][2]))   
			end
		elseif self.levelup then
			if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
				Text_num_2:setString("+"..(item.data[4][item.index][2] - item.data[3][item.index][2])/100 .."%")
			else
				Text_num_2:setString("+"..(item.data[4][item.index][2] - item.data[3][item.index][2]))   
			end
		else
			Image_go:hide()
			Text_num_2:hide()
		end
	end
end

function UIHeroUniqueRaise:onStarupHandler()
	if g_manager:find('UIMyHero') then
		g_manager:find("UIMyHero"):showStar()
		self:close()
	end
end

function UIHeroUniqueRaise:updataUnActiveDesc(item)
	local Image_3 = g_seekWidgetByName(item, 'Image_3'):hide()
	local Image_light = g_seekWidgetByName(item, 'Image_light')
	local Text_better = g_seekWidgetByName(item, 'Text_better')
	local Image_318 = g_seekWidgetByName(item,"Image_318")
	Text_better:setString(item.data.s_AttDes)
	Text_better:getVirtualRenderer():setMaxLineWidth(Text_better:getContentSize().width)
        -- Text_better:setContentSize(Text_better:getContentSize().width,0)
		Text_better:ignoreContentAdaptWithSize(true)
        -- Text_better:setString(self.itemData.s_Describe)
            Text_better:setPositionY(Text_better:getContentSize().height + (item:getContentSize().height - Text_better:getContentSize().height)/2)
            Image_318:setContentSize(Image_318:getContentSize().width,Text_better:getContentSize().height + 8)
	Text_better:setColor(g_convertColor('822F19'))
	item:show()
end

function UIHeroUniqueRaise:updataOnActiveDesc(item)
	local Image_3 = g_seekWidgetByName(item, 'Image_3'):hide()
	local Image_light = g_seekWidgetByName(item, 'Image_light')
	local Text_better = g_seekWidgetByName(item, 'Text_better')
	local Image_318 = g_seekWidgetByName(item,"Image_318")
	if item.data.Grade > self._args.item.grade then
		Image_light:hide()
		if item.data.Grade == self._args.item.grade + 1 then
			if self.gradeup then
				Text_better:setColor(g_convertColor('008000'))
			else
				Text_better:setColor(g_convertColor('7F7F7F'))
			end
		else
			Text_better:setColor(g_convertColor('7F7F7F'))
		end
	else
		Text_better:setColor(g_convertColor('822F19'))
	end
	
	Text_better:setString(item.data.s_AttDes)
	Text_better:getVirtualRenderer():setMaxLineWidth(Text_better:getContentSize().width)
        -- Text_better:setContentSize(Text_better:getContentSize().width,0)
		Text_better:ignoreContentAdaptWithSize(true)
        -- Text_better:setString(self.itemData.s_Describe)
            dump()
            Text_better:setPositionY(Text_better:getContentSize().height + (item:getContentSize().height - Text_better:getContentSize().height)/2)
            Image_318:setContentSize(Image_318:getContentSize().width,Text_better:getContentSize().height + 8)

	item:show()
end

return UIHeroUniqueRaise