local UIHeroUniqueUp = class("UIHeroUniqueUp",UIBase)

function UIHeroUniqueUp:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueUp.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_overview, function()
		g_openDlgWithName("UIHeroUniqueDataList",nil,{item = self._args.item})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_up, handler(self, self.btnHandler))
	self.nodes.Panel_use_item_1.initx = self.nodes.Panel_use_item_1:getPositionX()
	self.nodes.Text_num_1 = g_seekWidgetByName(self.nodes.Panel_cost, 'Text_num_1')
	self.nodes.Text_num_1.initx = self.nodes.Text_num_1:getPositionX()
	if self._args.unactive then
		g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_186.png",self)
	else
		g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_189.png",self)
	end
	self:drawUI()
end

function UIHeroUniqueUp:emptyGitem(Quality, configid)
	local gitem = g_itemnodes_cp['ItemShow']:clone()
	gitem:setPosition(cc.p(0,0))
	for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
		if v:getName() == 'Image_bg' or v:getName() == 'Image_icon' then
		else
			v:hide()
		end
	end
	g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. Quality .. ".png",1)
	g_loadTextureByCode(g_seekWidgetByName(gitem, 'Image_icon'),"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', configid, 'Icon')..".png",self)
	return gitem
end

function UIHeroUniqueUp:drawUI()
	self.nodes.Text_up_name:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Name'))
	self.nodes.Text_up_num_1:setString(self._args.item.level)
	g_seekWidgetByName(self.nodes.Panel_unique, 'Text_title_level'):setString(string.format(g_getStrById(1638), self._args.item.level))
	g_seekWidgetByName(self.nodes.Panel_unique, 'Text_class'):setString(self._args.item.grade)
	g_seekWidgetByName(self.nodes.Panel_unique, 'Image_black'):hide()
	self.notenoughid = nil
	if self._args.unactive then
		self.nodes.Panel_unique:show()
		self.nodes.Panel_unique_two:hide()
		g_seekWidgetByName(self.nodes.Panel_unique, 'Image_class'):hide()
		local localdata
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid and v.Grade == 0 then
				localdata = v
				break
			end
		end
		local ptyitem = self:emptyGitem(localdata.Quality, self._args.item.configid)
		g_seekWidgetByName(self.nodes.Panel_unique, 'Panel_unique_item'):removeAllChildren()
		g_seekWidgetByName(self.nodes.Panel_unique, 'Panel_unique_item'):addChild(ptyitem)

		self.nodes.Text_up_num_2:setString(localdata.MaxLevel)
		self.nodes.Text_better:setString(localdata.s_AttDes)
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
			if v.LvType == g_tab('TAB_Exclusive', self._args.item.configid, 'LvType') and v.Level == 1 then
				localdata = v
				break
			end
		end
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_datas, -- 列表
		    num = 1, --每行多少列
		    datas = localdata.u_Attitude, --所有数据
		    item = self.nodes.Panel_skill, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updataUnActiveAttr), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #localdata.u_Attitude, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = #localdata.u_Attitude -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)

		self.nodes.Panel_use_item_2:hide()
		self.nodes.Text_num_2:hide()
		self.nodes.Panel_use_item_1:setPositionX(self.nodes.Panel_use_item_1.initx + 115) 
		self.nodes.Text_num_1:setPositionX(self.nodes.Text_num_1.initx + 115) 
		self.nodes.Panel_use_item_1:removeAllChildren()
		localdata = g_tab('TAB_Exclusive', self._args.item.configid)
		local gitem = G_ItemAll:icon({configid = localdata.u_ActivateCost[1], netData = {count = localdata.u_ActivateCost[2]}})
		gitem:hideCount()
		self.nodes.Panel_use_item_1:addChild(gitem)
		g_showItemTips(self.nodes.Panel_use_item_1, {configid = localdata.u_ActivateCost[1], netData = {count = localdata.u_ActivateCost[2]}})
		self.nodes.Text_num_1:setString(string.format(g_getStrById(1218), g_getBigNumString(ItemCache.getItemCount(localdata.u_ActivateCost[1])), g_getBigNumString(localdata.u_ActivateCost[2])))
		self.nodes.Text_num_1:setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(localdata.u_ActivateCost[1]) < localdata.u_ActivateCost[2] then
			self.notenoughid = localdata.u_ActivateCost[1]
			self.nodes.Text_num_1:setColor(g_convertColor('#FF221D'))
		end
		
		g_seekWidgetByName(self.nodes.Button_up, 'Text_1'):setString(g_getStrById(231))
	else
		self.nodes.Panel_use_item_2:show()
		self.nodes.Text_num_2:show()
		self.nodes.Panel_use_item_1:setPositionX(self.nodes.Panel_use_item_1.initx) 
		self.nodes.Text_num_1:setPositionX(self.nodes.Text_num_1.initx) 

		local localdata
		local nextdata
		for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
			if v.Type == self._args.item.configid and v.Grade == self._args.item.grade then
				localdata = v
			end
			if v.Type == self._args.item.configid and v.Grade == self._args.item.grade + 1 then
				nextdata = v
			end
		end
		local ptyitem = self:emptyGitem(localdata.Quality, self._args.item.configid)
		g_seekWidgetByName(self.nodes.Panel_unique_0, 'Panel_unique_item'):removeAllChildren()
		g_seekWidgetByName(self.nodes.Panel_unique_0, 'Panel_unique_item'):addChild(ptyitem)
		g_seekWidgetByName(self.nodes.Panel_unique_0, 'Image_black'):hide()
		local ptyitem = self:emptyGitem(localdata.Quality, self._args.item.configid)
		g_seekWidgetByName(self.nodes.Panel_unique_1, 'Panel_unique_item'):removeAllChildren()
		g_seekWidgetByName(self.nodes.Panel_unique_1, 'Panel_unique_item'):addChild(ptyitem)
		g_seekWidgetByName(self.nodes.Panel_unique_1, 'Image_black'):hide()

		g_seekWidgetByName(self.nodes.Panel_unique_0, 'Text_title_level'):setString(string.format(g_getStrById(1638), self._args.item.level))
		g_seekWidgetByName(self.nodes.Panel_unique_1, 'Text_title_level'):setString(string.format(g_getStrById(1638), self._args.item.level))
		g_seekWidgetByName(self.nodes.Panel_unique_0, 'Text_class'):setString(self._args.item.grade)
		g_seekWidgetByName(self.nodes.Panel_unique_1, 'Text_class'):setString(self._args.item.grade + 1)

		self.nodes.Text_up_num_1:setString(localdata.MaxLevel)
		self.nodes.Text_up_num_2:setString(nextdata.MaxLevel)
		self.nodes.Text_better:setString(nextdata.s_AttDes)
		self.nodes.Text_better:setContentSize(self.nodes.Text_better:getContentSize().width,self.nodes.Text_better:getContentSize().height+10)
		for i,v in ipairs(localdata.u_Cost) do
			local Panel_use_item_ = g_seekWidgetByName(self.nodes.Panel_cost, 'Panel_use_item_'..i)
			local Text_num_ = g_seekWidgetByName(self.nodes.Panel_cost, 'Text_num_'..i)
			local gitem = G_ItemAll:icon({configid = v[1], netData = {count = v[2]}})
			gitem:hideCount()
			Panel_use_item_:addChild(gitem)
			g_showItemTips(Panel_use_item_, {configid = v[1], netData = {count = v[2]}})
			Text_num_:setString(string.format(g_getStrById(1218), g_getBigNumString(ItemCache.getItemCount(v[1])), g_getBigNumString(v[2])))
			Text_num_:setColor(cc.c3b(0,255,5))
			if ItemCache.getItemCount(v[1]) < v[2] then
				self.notenoughid = v[1]
				Text_num_:setColor(g_convertColor('#FF221D'))
			end
		end

		local setempty = function(attr, attr1, attr2, attr3)
			if attr == nil or #attr == 0 then
				if attr1 and #attr1 > 0 then
					return {attr1[1], 0}
				end
				if attr2 and #attr2 > 0 then
					return {attr2[1], 0}
				end
				if attr3 and #attr3 > 0 then
					return {attr3[1], 0}
				end
			end
			return attr
		end
		local levelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level)
		local tlevelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level + 1)
		local gradecfg = self:getExclsGrade(self._args.item.configid, self._args.item.grade)
		local tgradecfg = self:getExclsGrade(self._args.item.configid, self._args.item.grade + 1)
		local u_Attitude = {}
		for i,v in ipairs(levelcfg.u_Attitude) do
			table.insert(u_Attitude, {
				setempty(gradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i]),
				setempty(v, gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i]),
				setempty(tgradecfg.u_Attitude[i], gradecfg.u_Attitude[i], v, tgradecfg.u_Attitude[i])
			})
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

		self.nodes.Panel_unique:hide()
		self.nodes.Panel_unique_two:show()
		g_seekWidgetByName(self.nodes.Button_up, 'Text_1'):setString(g_getStrById(3110))
	end
end

function UIHeroUniqueUp:updataOnActiveAttr(item)
	dump(item.data)
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	local Text_data_head = g_seekWidgetByName(item, 'Text_data_head')
	Text_data_head:setString(g_tab("TAB_Attribute",item.data[1],"s_Describe"))
	local Text_num_1 = g_seekWidgetByName(item, 'Text_num_1'):show()
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_num_1:setString("+"..(item.data[2])/100 .."%")
	else
		Text_num_1:setString("+"..(item.data[2]))   
	end
	local Image_go = g_seekWidgetByName(item, 'Image_go')
	local Text_num_2 = g_seekWidgetByName(item, 'Text_num_2')
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_num_2:setString("+"..(item.data[3][item.index][2])/100 .."%")
	else
		Text_num_2:setString("+"..(item.data[3][item.index][2]))   
	end
end

function UIHeroUniqueUp:updataUnActiveAttr(item)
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

function UIHeroUniqueUp:btnHandler()
	if self.notenoughid then
		return g_showItemNotEnough(self.notenoughid)
	end
	if self._args.unactive then
		local reader = exclusive_pb.MSG_EXCLUSIVE_ACTIVETE_REQ()
		reader.heroid = self._args.heroid
		NetWorkManager.sendMsg(msg_pb.MSGID_EXCLUSIVE_ACTIVETE_REQ, reader)
	else
		local efect = GameEffect.createEffect(self,4,210,nil, function()
    		local reader = exclusive_pb.MSG_EXCLUSIVE_GRADE_REQ()
			reader.heroid = self._args.heroid
			NetWorkManager.sendMsg(msg_pb.MSGID_EXCLUSIVE_GRADE_REQ, reader)
    	end)
		efect:addTo(self.nodes.Panel_up_effect)
		efect:setPosition(self.nodes.Panel_up_effect:getContentSize().width/2, self.nodes.Panel_up_effect:getContentSize().height/2)
		efect:setAnimation(0,"animation",true)
		efect:setTimeScale(2.0)
	end
end

function UIHeroUniqueUp:getExclsGrade(config, grade)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == config and v.Grade == grade then
			return v
		end
	end
end

function UIHeroUniqueUp:getExclsLevel(config, level)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
			return v
		end
	end
end

function UIHeroUniqueUp:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_EXCLUSIVE_ACTIVETE_RESP and reader.returncode == 0 then
		g_openDlgWithName('UIHeroUniqueOpen', nil, self._args)
		self:close()
	elseif msgid == msg_pb.MSGID_EXCLUSIVE_GRADE_RESP and reader.returncode == 0 then
		g_openDlgWithName('UIHeroUniqueRaiseSuc', nil, self._args.item)
		self:close()
	end
end


return UIHeroUniqueUp