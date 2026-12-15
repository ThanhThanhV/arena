local UIMyHeroFavor = class("UIMyHeroFavor",UIBase)


function UIMyHeroFavor:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavor.csb"
	self:createNode()
	self.selectRacePage = 6
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openHelp))
	self.LoadingBar_favor = g_seekWidgetByName(self._root,"LoadingBar_favor",handler(self,self.openCharm))
	self.Text_favor_num = g_seekWidgetByName(self._root,"Text_favor_num")
	self.ListView_base = g_seekWidgetByName(self._root,"ListView_base")
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.Text_up_active = g_seekWidgetByName(self._root,"Text_up_active")
	self.ListView_up = g_seekWidgetByName(self._root,"ListView_up")
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Button_up = g_seekWidgetByName(self._root,"Button_up",handler(self,self.levelup))
	self.btns = {}
	for i=1,7 do
		local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeRace))
		btn.index = i
		table.insert(self.btns,btn)
	end
	self.isFrist = true
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }

	NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_LIST_REQ)

	
end

function UIMyHeroFavor:changeRace( sender )

	if sender.index == self.selectPage and not self.isFrist then
		return
	end	
	for i,v in ipairs(self.btns) do
		if v == sender then
			g_seekWidgetByName(v,"Image_select"):show()
		else
			g_seekWidgetByName(v,"Image_select"):hide()	
		end	
	end
	self.isFrist = false
	self.selectRacePage = sender.index

	self:drawUI()
end

function UIMyHeroFavor:levelup( ... )
	if 	FavorCache.charm < g_tab("TAB_PlayerFavorLv",self:getFavorLevel(),"Charm") then
		g_showTipsById(3704)
		return
	end
	if self.levelupclick then
		return
	end
	self.levelupclick = true
	if not self.isinitok then
		return
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_CHARM_UP_REQ)
end

function UIMyHeroFavor:initData( ... )
	-- if not FavorCache.favour then
	-- 	FavorCache.favour = {}
	-- 	FavorCache.charm = 10
	-- 	FavorCache.charmlv = 1
	-- 	local index = 1
	-- 	for i=1,50 do
	-- 		local data = {}
	-- 		data.configid = g_tabSrc("TAB_Hero")[i].id
	-- 		local localData = g_tab("TAB_Hero",data.configid)
	-- 	    local star = localData.InitialStar
	-- 		local baseInfo = LocalData.getHeroBaseInfo(data.configid,localData.InitialStar)
	-- 		if baseInfo then
	-- 			data.favorability = 20
	-- 			data.favorabilitylv = 1
	-- 			data.getaward = 0
	-- 			data.star = g_tab("TAB_Hero",data.configid,"InitialStar")
	--     		data.Quality = g_tab("TAB_Hero",data.configid,"Quality")
	-- 			FavorCache.favour[index] = data
	-- 			data.itemSend = {}

	-- 			for k,m in ipairs(g_tabSrc("TAB_HeroFavorItem")) do
	-- 				local t = {}
	-- 				t.configid = m.id
	-- 				t.num = 5
	-- 				t.maxNum = 10
	-- 				table.insert(data.itemSend,t)
	-- 			end


	-- 			index = index + 1
	-- 		end
	-- 	end	
	-- end
	table.sort( FavorCache.favour,function (a,b)
		return g_sort_table_max(a,b,{"favorabilitylv","star","Quality"})
	end)

	local attrs = {}
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if self:getFavorLevel() >= i then

			for k,m in ipairs(v.u_Attributes) do
				if m[1] then
					if not attrs[m[1]] then
						attrs[m[1]] = {}
						attrs[m[1]].attType = m[1]
						attrs[m[1]].value = m[2]
					else
						attrs[m[1]].value = attrs[m[1]].value + m[2]
					end
				end
			end
			for k,m in ipairs(v.u_ExtraAttributes) do
				if m[1] then
					if not attrs[m[1]] then
						attrs[m[1]] = {}
						attrs[m[1]].attType = m[1]
						attrs[m[1]].value = m[2]
					else
						attrs[m[1]].value = attrs[m[1]].value + m[2]
					end
				end
			end	
		end
	end
	self.attrs = {}
	for i,v in pairs(attrs) do
		table.insert(self.attrs,v)
	end

	table.sort( self.attrs, function (a,b)
		return a.attType < b.attType
	end)
end

function UIMyHeroFavor:openCharm( ... )
	g_openDlgWithName("UIMyHeroFavorTips")
end

function UIMyHeroFavor:updatePerent( ... )
	
	self.Text_favor_num:setString(self:getFavorLevel())
	self.LoadingBar_favor:setPercent(self:getProcess())
	if 	FavorCache.charm < g_tab("TAB_PlayerFavorLv",self:getFavorLevel(),"Charm") then
		self.Button_up:setBright(false)
	else
		self.Button_up:setBright(true)
	end
end

function UIMyHeroFavor:drawUI( ... )
	self:updatePerent()
	local level = self:getNextActiveLevel()
	if level == 0 then
		self.Text_up_active:setString(g_getStrById(1454))
	else
		self.Text_up_active:setString(string.format(g_getStrById(3641),level))
	end

	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_base, -- 列表
		    num = 2, --每行多少列
		    datas = self.attrs, --所有数据
		    item = self.Panel_att, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updatebaseAtt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.attrs, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)

	if level ~= 0 then
		local u_ExtraAttributes = g_tab("TAB_PlayerFavorLv",level,"u_ExtraAttributes")
		local args = {
			    parentUI = self, -- 父节点
			    listView = self.ListView_up, -- 列表
			    num = 2, --每行多少列
			    datas = u_ExtraAttributes, --所有数据
			    item = self.Panel_att, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateUpAtt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #u_ExtraAttributes, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)
	end

	local data = {}
	if self.selectRacePage == 6 then
		data = FavorCache.favour
	else	
		for i,v in ipairs(FavorCache.favour) do
			if g_tab("TAB_Hero",v.configid,"HeroRace") == self.selectRacePage then
				table.insert(data,v)
			end	
		end
	end	
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_hero, -- 列表
		    num = 4, --每行多少列
		    datas = data, --所有数据
		    item = self.Panel_hero, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateFavor), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)

end

function UIMyHeroFavor:updateFavor(item)
	if item == "nil" then
		return
	end
	local nitem = g_seekWidgetByName(item,"Panel_hero")
	local Panel_effect_quality_box = g_seekWidgetByName(item,"Panel_effect_quality_box")
	local Panel_effect_quality = g_seekWidgetByName(item,"Panel_effect_quality")
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Text_hero_num  = g_seekWidgetByName(item,"Text_hero_num")
	local Image_hero  = g_seekWidgetByName(item,"Image_hero")
	local Panel_star  = g_seekWidgetByName(item,"Panel_star")
	local Panel_star_high  = g_seekWidgetByName(item,"Panel_star_high")
	local Image_type  = g_seekWidgetByName(item,"Image_type")
	local Image_hero_bg  = g_seekWidgetByName(item,"Image_hero_bg")
	local Text_star_lv = g_seekWidgetByName(item,"Text_star_lv")
	local Text_hero_name = g_seekWidgetByName(item,"Text_hero_name")
	local localData = g_tab("TAB_Hero",item.data.configid)
    local star = item.data.star
	local baseInfo = LocalData.getHeroBaseInfo(item.data.configid,localData.InitialStar)
    Text_hero_name:setString(localData.s_Name)
    g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..baseInfo.Icon..".png",self)

    local advancelv = 0
    Image_type:loadTexture(self.raceImgs[localData.HeroRace],1)
    Text_star_lv:setString(star)

    Text_hero_num:setString(item.data.favorabilitylv)

    g_setStar(Panel_star,Panel_star_high,star)
    nitem.configid = item.data.configid

	self:addSingleReddot(item,-6,-13,function ()
		return self:checkHeroPush(item.data.configid)
	end)

	UIBase:addTouchEventListenerWithType(nitem,handler(self,self.touchHeroFunc), nil, 1.0)

end

function UIMyHeroFavor:checkHeroPush(configid)
    for i,v in ipairs(FavorCache.favour) do
      if g_tab("TAB_HeroFavorLv",v.favorabilitylv,"Favour") ~= 0 and v.configid == configid then
        for k,m in ipairs(v.itemSend) do
          if ItemCache.getItemCount(m.configid) > 0 and m.maxNum > m.num then
            return true
          end
        end
      end
    end

    if FavorCache.canGetReward(configid) then
    	return true
    end
end

function UIMyHeroFavor:touchHeroFunc(sender)	
	if not self.isinitok then
		return
	end
	if socket.gettime() -  g_last_receivekeep > 4 then
		return
	end
	
	g_openDlgWithName("UIMyHeroFavorGift",nil,{configid = sender.configid})
end

function UIMyHeroFavor:updateUpAtt(item)
	if item == "nil" then
		return
	end
	dump(item.data)
	local Image_att = g_seekWidgetByName(item,"Image_att")
	local Text_att = g_seekWidgetByName(item,"Text_att")
	local Text_att_num = g_seekWidgetByName(item,"Text_att_num")
	local attData = g_tab("TAB_Attribute",item.data[1])
	g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
	Text_att:setString(attData.s_Describe)
	if attData.Percent == 1 then
		Text_att_num:setString("+"..item.data[2])
	else
		Text_att_num:setString("+"..item.data[2]/100 .. "%")
	end
	Text_att_num:setColor(cc.c3b(155,155,155))
end

function UIMyHeroFavor:updatebaseAtt(item)
	if item == "nil" then
		return
	end
	local Image_att = g_seekWidgetByName(item,"Image_att")
	local Text_att = g_seekWidgetByName(item,"Text_att")
	local Text_att_num = g_seekWidgetByName(item,"Text_att_num")
	local attData = g_tab("TAB_Attribute",item.data.attType)
	g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
	Text_att:setString(attData.s_Describe)
	if attData.Percent == 1 then
		Text_att_num:setString("+"..item.data.value)
	else
		Text_att_num:setString("+"..item.data.value/100 .. "%")
	end
	Text_att_num:setColor(cc.c3b(0,211,0))
end

function UIMyHeroFavor:getFavorLevel( ... )
	return 	FavorCache.charmlv 
end

function UIMyHeroFavor:updateAllFavor()
	for i,item in ipairs(self.ListView_hero.cells) do
		self:updateFavor(item)
	end
end

function UIMyHeroFavor:getNextActiveLevel( ... )
	local nextLevel = 0
	for i,v in ipairs(g_tabSrc("TAB_PlayerFavorLv")) do
		if self:getFavorLevel() >= i then
		else
			if i%10 == 0 then
				nextLevel = i
				break
			end
		end
	end
	return nextLevel
end

function UIMyHeroFavor:getProcess( ... )
	local nowProcess = FavorCache.charm
	local Charm = g_tab("TAB_PlayerFavorLv",self:getFavorLevel(),"Charm")
	return math.floor(nowProcess*100/Charm)
end

function UIMyHeroFavor:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{96})
end

function UIMyHeroFavor:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FAVOUR_CHARM_UP_RESP then
		self.levelupclick = false
		if reader.returncode == 0 then
			local old = reader.old
			local new = reader.new
			self:initData()
			-- self:drawUI()
			self:changeRace(self.btns[self.selectRacePage])
			self:updatePerent()
			g_openDlgWithName("UIMyHeroFavorUp",nil,{old = old,new = new})
		end

	elseif msgId == msg_pb.MSGID_FAVOUR_SEND_PROP_RESP then
    	if reader.returncode == 0 then
  			self:updateAllFavor()
  			self:updatePerent()
    	end
    elseif msgId == msg_pb.MSGID_FAVOUR_UP_RESP then
    	self:updateAllFavor()
    elseif msgId == msg_pb.MSGID_FAVOUR_GET_AWARD_RESP then
    	if reader.returncode == 0 then
    		self:updateAllFavor()
    	end
    elseif msgId == msg_pb.MSGID_FAVOUR_LIST_RESP then
    	self.isinitok = true
    	self:initData()
	    self:addReddot(self.__cname, self.Button_up, -5, -5, FavorCache.canLevelUp, 1)
	    self:showReddot()
		-- self:drawUI()
		self:changeRace(self.btns[self.selectRacePage])
	end
end


return UIMyHeroFavor