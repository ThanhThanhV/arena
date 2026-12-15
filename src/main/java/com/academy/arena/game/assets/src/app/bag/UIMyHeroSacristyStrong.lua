local UIMyHeroSacristyStrong = class("UIMyHeroSacristyStrong",UIBase)

function UIMyHeroSacristyStrong:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroSacristyStrong.csb"
	self:createNode()
	self.configid = self._args.race
	self.nodes.Text_chaos:hide()
	self.IconData = g_tabSrc("TAB_HallowsRule")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Button_left",handler(self,self.change))
	g_seekWidgetByName(self._root,"Button_right",handler(self,self.change))
	self.Button_cost = g_seekWidgetByName(self._root,"Button_cost")
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.nodes.Panel_item_1.initPosX = self.nodes.Panel_item_1:getPositionX()
	self.nodes.Panel_item_2.initPosX = self.nodes.Panel_item_2:getPositionX()
	self.nodes.Panel_item_3.initPosX = self.nodes.Panel_item_3:getPositionX()
	self.ids = {1,2,3,4,5,7}
	self.titles = {
		166,1630,1631,1632,1633,3483
	}
	self.index = 0
	for i,v in ipairs(self.ids) do
		if v == self.configid then
			self.index = i
		end	
	end
	self:drawUI()
end

function UIMyHeroSacristyStrong:openRule( ... )
	g_openDlgWithName("UIRule",nil,{102})
end

function UIMyHeroSacristyStrong:change( sender )
	if sender == self.nodes.Button_left then
		self.index = self.index - 1
		if self.index <= 0 then
			self.index = 6
		end
	else
		self.index = self.index + 1
		if self.index > 6 then
			self.index = 1
		end
	end
	self.configid = self.ids[self.index]
	self:drawUI()	
end

function UIMyHeroSacristyStrong:update( ... )
	if self.Button_lv_up_touch and self.lv_up_time <= socket.gettime() then
		self.oneStrong = true
		if not self.starTime then
			self:strong()
		elseif self.starTime <= socket.gettime() then
			self:strong()
		end	
	end	
end

function UIMyHeroSacristyStrong:drawUI()
	self.currData = {}
    for i,v in ipairs(SacristyCache.info) do
        if v.configid == self.configid then
            self.currData = v
            break
        end
    end
    self.nodes.Text_max_0:hide()


    self.nodes.Button_cost:onTouch(function(event)
		if event.name == "began" then
			AudioUtils.playButtonEffect()
			self.Button_lv_up_touch = true
			self.lv_up_time = socket.gettime() + 2
			self.Button_cost:setScale(1.1)
		elseif event.name == "ended" then
			-- if self.heroData.lv >= 100 then
				self.Button_lv_up_touch = false
			-- 	if self.lv_up_time and  self.lv_up_time - socket.gettime() <0.29  then
			-- 		self:heroLvUp()
			-- 	end
			-- else
			-- 	self:heroLvUp()
			-- end
			if not self.oneStrong then
				self:strong()
			end	
			self.oneStrong = false
			self.Button_cost:setScale(1)
			
		elseif event.name == "cancelled" then
			self.Button_lv_up_touch = false
			self.Button_cost:setScale(1)
		end
	end)


	local data = self.IconData[self.configid]
	dump(data)
	g_loadTextureByCode(self.nodes.Image_sacristy,"res/icon/Sacristy/sacristy_"..data.Icon..".png",self)
	g_loadTextureByCode(self.nodes.Image_sacristy_wing,"res/icon/Sacristy/sacristy_bg_"..data.Icon..".png",self)
	self.nodes.Image_sacristy:hide()
	self.nodes.Panel_sacristy_effect:hide()
	self.nodes.Panel_sacristy_effect:removeAllChildren()
	self.nodes.Text_att_1:setString(g_getStrById(self.titles[self.index])..g_getStrById(1370))
	local effId = {155,156,157,158,159,156,206}
	local effect  = GameEffect.createEffect(self,4,effId[self.configid],nil,nil,false,false)
	effect:addTo(self.nodes.Panel_sacristy_effect)
	effect:setPosition(self.nodes.Panel_sacristy_effect:getContentSize().width/2,self.nodes.Panel_sacristy_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
	local strongAtt = {}
	local Attribute = {}
	local currLvData = {}
	local nextData = {}
	self.nodes.Button_cost:show()
	if self.configid == 7 then
		self.nodes.Text_att_2:setString(g_getStrById(4036))
	else
		self.nodes.Text_att_2:setString(g_getStrById(3995))
	end	
	if next(self.currData) then
		-- self.Text_title:setString(g_getStrById(self.titles[self.index]).."Lv."..self.currData.lv.." "..g_getStrById(3555).."+"..self.currData.strenglv )
		self.Text_title:setString(g_getStrById(self.titles[self.index]).." "..g_getStrById(4030).."+"..self.currData.strenglv )
		self.nodes.Panel_effect:removeAllChildren()
		local effect = GameEffect.createEffect(self,4,245,nil,nil,false,true) 
	    effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, self.nodes.Panel_effect:getContentSize().height / 2))
	    effect:setAnimation(0,"animation_"..self.index,true)
	    effect:addTo(self.nodes.Panel_effect)
	else
		self.Text_title:setString(g_getStrById(self.titles[self.index]))
		local effect  = GameEffect.createEffect(self,4,166,nil,nil,false,false)
		effect:addTo(self.nodes.Panel_sacristy_effect)
		effect:setPosition(self.nodes.Panel_sacristy_effect:getContentSize().width/2,self.nodes.Panel_sacristy_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)	
		self.nodes.Text_max_0:setString(g_getStrById(4000))
		self.nodes.Text_max_0:show()
		self.nodes.Button_cost:hide()
	end	
	-- self.Unlock = false
	for i,v in ipairs(g_tabSrc("TAB_HallowStrengthen")) do
		if v.Race == self.configid then
			local lv = self.currData.strenglv
			-- lv = 2
			if not lv then
				lv = 0
			end	
			if v.Lv <= lv then
				if next(v.u_RaceAttribute[1]) then
					for k,p in ipairs(v.u_RaceAttribute) do
						table.insert(strongAtt,p)
					end
					
				end	
				if next(v.u_Attribute[1]) then
					for k,p in ipairs(v.u_Attribute) do
						table.insert(Attribute,p)
					end
				end
			end	
			if v.Lv == lv then
				currLvData = v
			end	
			if v.Lv == lv +1 then
				nextData = v
			end	
		end	
	end
	-- dump(currLvData)
	if next(Attribute) then
		print("===========")
		g_loadTextureByCode(self.nodes.Image_sacristy_wing,"res/icon/Sacristy/sacristy_bg_"..data.Icon.."_1.png",self)
	else
		-- g_loadTextureByCode(self.nodes.Image_sacristy_bg,"res/icon/Sacristy/sacristy_bg_"..data.Icon..".png",self)
	end	
	self.nodes.ListView_att_2:removeAllChildren()
	self.nodes.ListView_att_1:removeAllChildren()
	self.nextData = nextData
	self.isShowUp = false
	if next(self.currData) then
		self.nodes.Text_no_1:hide()
		self.nodes.Text_no_2:hide()
		self.nodes.ListView_att_1:show()
		self.nodes.ListView_att_2:show()
		local isStrong = true
		if #SacristyCache.info < 5 then
			isStrong = false
			self.nodes.Text_max_0:setString(g_getStrById(4000))
		else
			for i,v in ipairs(SacristyCache.info) do
				if v.strenglv < currLvData.HallowLevel then
					isStrong = false
					self.nodes.Text_max_0:setString(string.format(g_getStrById(4002),currLvData.HallowLevel))
					break
				end	
			end	

			if self.currData.lv < currLvData.NeedLevel then
				self.nodes.Text_max_0:setString(string.format(g_getStrById(4001),currLvData.NeedLevel))
			end	
		end	

		if self.currData.lv < currLvData.NeedLevel or not isStrong then
			self.nodes.Text_max_0:show()
			self.nodes.Button_cost:hide()
		else
			self.nodes.Button_cost:show()
			self.nodes.Text_max_0:hide()
		end	

		local data1 = self:merge(strongAtt)
		self.showChangeAtt = data1
		if not next(data1) then
			self.nodes.Text_no_1:show()
			self.nodes.ListView_att_1:hide()
		else
			local args = {
			    parentUI = self, -- 父节点
			    listView = self.nodes.ListView_att_1, -- 列表
			    num = 2, --每行多少列
			    datas = data1, --所有数据
			    item = self.nodes.Panel_att, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateAtt1), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #data1, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = #data1 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
		end	
		local data2 = self:merge(Attribute)
		self.showChangeAtt2 = data2
		if not next(data2) and next(self.nextData.u_Attribute[1]) then
			self.isShowUp = true
		end	
		if not next(data2) then
			self.nodes.Text_no_2:show()
			self.nodes.ListView_att_2:hide()
		else
			for i,v in ipairs(data2) do
				local item = self.nodes.Panel_att:clone()
				local Image_att = g_seekWidgetByName(item,"Image_att")
				local Text_att_data = g_seekWidgetByName(item,"Text_att_data")
				local Image_bubble = g_seekWidgetByName(item,"Image_bubble"):hide()
				local Text_bubble = g_seekWidgetByName(item,"Text_bubble")
				if next(self.nextData) and next(self.nextData.u_Attribute[1]) then
					for k,p in ipairs(self.nextData.u_Attribute) do
						if p[1] == v[1] then
							self.isShowUp = true
							dump(item.data)	
							Image_bubble:show()
							local attData = g_tab("TAB_Attribute",p[1])
					        if attData.Percent == 1 then
					           Text_bubble:setString("+"..p[2])
					        else
					           Text_bubble:setString("+"..p[2]/100 .."%")  
					        end
						end	
					end
				end	
				local attData = g_tab("TAB_Attribute",v[1])
		        g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
		        if attData.Percent == 1 then
		           Text_att_data:setString(attData.s_Describe.."+"..v[2])
		        else
		           Text_att_data:setString(attData.s_Describe.."+"..v[2]/100 .."%")  
		        end
		        Text_att_data:setColor(cc.c3b(184,120,6))
		        g_setLabelScale(Text_att_data)
				self.nodes.ListView_att_2:pushBackCustomItem(item)
			end
		end	
	else
		self.nodes.Text_no_1:show()
		self.nodes.Text_no_2:show()
		self.nodes.ListView_att_1:hide()
		self.nodes.ListView_att_2:hide()
	end	
	self.currLvData = currLvData
	if not next(self.nextData) then
		self.nodes.Button_cost:hide()
		self.nodes.Text_max:show()
		self.nodes.Text_chaos:hide()
	end	
	if self.configid >5 then
		self.nodes.Text_chaos:show()
		self.nodes.Panel_cost:hide()
		self.nodes.Text_max:hide()
	else	
		self.nodes.Text_chaos:hide()
		if next(currLvData.u_Cost[1]) then
			-- dump(currLvData.u_Cost)
			local data = table.clone(currLvData.u_Cost)
			if currLvData.u_Extra[1] and next(currLvData.u_Extra[1]) then
				table.insert(data,1,currLvData.u_Extra[1])
			end	
			self.costdata = data
			if not next(currLvData.u_Extra[1]) then
				-- if not self.nodes.Panel_item_1.initPosX then
					
				-- end
				self.nodes.Panel_item_3:hide()
				self.nodes.Panel_item_1:setPositionX(120)
				self.nodes.Panel_item_2:setPositionX(360)
			else
				self.nodes.Panel_item_1:setPositionX(self.nodes.Panel_item_1.initPosX)
				self.nodes.Panel_item_2:setPositionX(self.nodes.Panel_item_2.initPosX)
				self.nodes.Panel_item_3:setPositionX(self.nodes.Panel_item_3.initPosX)
				self.nodes.Panel_item_3:show()
			end	
			self.nodes.Panel_cost:show()
			self.nodes.Text_max:hide()	
			dump(data)
			for i,v in ipairs(data) do
				local item = g_seekWidgetByName(self._root,"Panel_item_"..i)
				local icon = g_seekWidgetByName(item,"Image_item")
				local text = g_seekWidgetByName(item,"Text_deposit")

				g_createClickIcon(icon, v[1],self)
				text:setString(g_getBigNumString(ItemCache.getItemCount(v[1])) .."/"..g_getBigNumString(v[2]))

				if ItemCache.getItemCount(v[1]) < v[2] then
					text:setColor(cc.c3b(255,0,0))
				else
					text:setColor(g_convertColor("00D300"))	
				end	
			end
		else
			self.nodes.Panel_cost:hide()
			self.nodes.Text_max:show()	
		end	
	end	
end

function UIMyHeroSacristyStrong:strong( ... )
	-- self.configid = 7
	if self.configid == 7 then
		--翀哥加的
		return g_openTips("who's your daddy")
	end	
	if not next(self.currData) then
		return 
	end	
	-- if self.currLvData.NeedLevel < self.currData.lv then
	-- 	print("111")
	-- 	return 
	-- end	
	for i,v in ipairs(self.costdata) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			g_showItemNotEnough(v[1])
			return
		end	
	end
	if self.oneStrong then
		self.starTime = socket.gettime()+0.2
	end	
	local reader = hallow_pb.MSG_HALLOW_STRENG_REQ()
	reader.configid = self.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_STRENG_REQ,reader)
end

function UIMyHeroSacristyStrong:updateAtt1( item )
	local Image_att = g_seekWidgetByName(item,"Image_att")
	local Text_att_data = g_seekWidgetByName(item,"Text_att_data")
	local Image_bubble = g_seekWidgetByName(item,"Image_bubble"):hide()
	local Text_bubble = g_seekWidgetByName(item,"Text_bubble")
	local attData = g_tab("TAB_Attribute",item.data[1])
    g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..attData.Icon..".png",self)
    if attData.Percent == 1 then
       Text_att_data:setString(attData.s_Describe.."+"..item.data[2])
    else
       Text_att_data:setString(attData.s_Describe.."+"..item.data[2]/100 .."%")  
    end
    g_setLabelScale(Text_att_data)
	if next(self.nextData) and next(self.nextData.u_RaceAttribute[1]) then
		for i,v in ipairs(self.nextData.u_RaceAttribute) do
			if v[1] == item.data[1] then	
				Image_bubble:show()
				local attData = g_tab("TAB_Attribute",v[1])
				if attData.Percent == 1 then
		           Text_bubble:setString("+"..v[2])
		        else
		           Text_bubble:setString("+"..v[2]/100 .."%")  
		        end
			end	
		end
	end	
end

function UIMyHeroSacristyStrong:merge( data )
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
function UIMyHeroSacristyStrong:onMessage( msgId,reader )
	if msgId == msg_pb.MSGID_HALLOW_STRENG_RESP and reader.returncode == 0 then
		-- if self.isShowUp then
		-- 	g_openDlgWithName("UIMyHeroSacristyStrongUp",nil,{configid = self.configid,currData = self.currLvData,nextdata = self.nextData,showChangeAtt = self.showChangeAtt,showChangeAtt2 = self.showChangeAtt2})
		-- else
			g_closeDlgWithName("UIFightUpNum")
			g_openDlgWithName("UIFightUpNum",nil,{showChangeAtt = self.showChangeAtt,nextData = self.nextData})
		-- end
		-- if not self.Button_lv_up_touch then
			self:drawUI()
		-- end	
	end	
end

return UIMyHeroSacristyStrong