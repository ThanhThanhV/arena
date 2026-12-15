local UIMyHeroEquip = class("UIMyHeroEquip",UIBase)

function UIMyHeroEquip:onInit()
	self.csbPath = "res/ccs/UIMyHeroEquip.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_15.png",self)
	self.equipIndex = self._args.equipIndex
	self.heroData = self._args.heroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.Panel_now_equip = g_seekWidgetByName(self._root,"Panel_now_equip")
	self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip")
	self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip")
	self.Panel_attr = g_seekWidgetByName(self._root,"Panel_attr")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
	if self.heroData.equip_hole[self.equipIndex] and self.heroData.equip_hole[self.equipIndex] ~= 0 then
		--gh
		self.Panel_equip_now = self.Panel_equip:clone()
		self.Panel_equip_now:setPosition(0,0)
		self.Panel_now_equip:addChild(self.Panel_equip_now)
		self.ListView_equip:setContentSize(self.ListView_equip:getContentSize().width,self.ListView_equip:getContentSize().height - self.Panel_equip:getContentSize().height-5)
		self:setEquipNow()
		g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_15.png",self)
		-- self.Text_title:setString(g_getStrById(116))
	else
		--cd
		g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_19.png",self)
		-- self.Text_title:setString(g_getStrById(135))
	end
	
	
	self:updateDraw()
end

function UIMyHeroEquip:setEquipNow()

	local _root = self.Panel_equip_now
	g_seekWidgetByName(_root,"Button_puton"):hide()
	local data = {}
	data.configid = self._args.configid
	if not _root or not data then
		return
	end
	
	
	local Panel_equip_item = g_seekWidgetByName(_root,"Panel_equip_item")
	local itemData = g_tab("TAB_Item",data.configid)
	local nitem = G_ItemAll:icon({configid = data.configid,netData = {star = itemData.Star}})
	Panel_equip_item:addChild(nitem)
	local Text_equip_name = g_seekWidgetByName(_root,"Text_equip_name")
	Text_equip_name:setString(itemData.s_Name)
	local Text_puton = g_seekWidgetByName(_root,"Text_puton")
	if self.heroData.equip_hole[self.equipIndex] and self.heroData.equip_hole[self.equipIndex] ~= 0 then
		Text_puton:setString(g_getStrById(136))
	else
		Text_puton:setString(g_getStrById(117))
	end
	local Text_equip_lv = g_seekWidgetByName(_root,"Text_equip_lv")
	Text_equip_lv:setString(g_getStrById(20).. "1")

	local Text_score = g_seekWidgetByName(_root,"Text_score")
	-- local score = self:getEquipScore(data.configid)
	Text_score:setString(g_getStrById(118)..g_getEquipScore(self._args.configid) )
	
	-- for i,v in ipairs(ItemCache.getItemAllInfo()) do
	-- 	local itemData = g_tab("TAB_Item",v.configid)
	-- 	if self._args.configid == v.configid then
	-- 		Text_score:setString(g_getStrById(118).. g_getEquipScore(v.configid))
	-- 	end
	-- 	-- if itemData.ButtonType == 1 and v.heroid ~=0 and self._args.configid == v.configid then
	-- 	-- 	dump(v)
	-- 	-- 	print("++++++++++++")
	-- 	-- end
	-- end
	local ListView_attrs = g_seekWidgetByName(_root,"ListView_attrs")
	-- for i,v in ipairs(itemData.u_AttributeID) do
	-- 	local Panel_attr = self.Panel_attr:clone()
	-- 	local Image_attribute = g_seekWidgetByName(Panel_attr,"Image_attribute")
	-- 	local Text_attribute = g_seekWidgetByName(Panel_attr,"Text_attribute")

	-- 	local attData = g_tab("TAB_Attribute",v[1])
	-- 	if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
	-- 		Text_attribute:setString(attData.s_Describe..":" .. (v[2]/100) .."%")
	-- 	else
	-- 		Text_attribute:setString(attData.s_Describe..":" .. v[2])
	-- 	end
	-- 	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
	-- 	ListView_attrs:pushBackCustomItem(Panel_attr)
	-- end

	local args = {
        parentUI = self, -- 父节点
        listView = ListView_attrs, -- 列表
        num = 2, --每行多少列
        datas = itemData.u_AttributeID, --所有数据
        item = self.Panel_attr, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItemAtt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #itemData.u_AttributeID, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #itemData.u_AttributeID -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    if #itemData.u_AttributeID > 2 then
	    ListView_attrs:setPositionY(ListView_attrs:getPositionY()+13)
	end
    g_createListViewItemNew(args)
	local Button_putoff = g_seekWidgetByName(_root,"Button_putoff",handler(self,self.equipUnloads))
	Button_putoff.configid = data.configid	
	_root.data = data
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.openEquipTips))
end

function UIMyHeroEquip:updateItemAtt(item)
	local v = item.data
	local Panel_attr = item
	local Image_attribute = g_seekWidgetByName(Panel_attr,"Image_attribute")
	local Text_attribute = g_seekWidgetByName(Panel_attr,"Text_attribute")

	local attData = g_tab("TAB_Attribute",v[1])
	if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
		Text_attribute:setString(attData.s_Describe..":" .. (v[2]/100) .."%")
	else
		Text_attribute:setString(attData.s_Describe..":" .. v[2])
	end
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
end

function UIMyHeroEquip:openEquipTips(sender)
	g_openDlgWithName("UITipsEquip",nil,{configid =sender.data.configid ,hero = {equipIndex = self.equipIndex,heroData = self.heroData},score = sender.data.score })
end

function UIMyHeroEquip:Exit()
	
end

function UIMyHeroEquip:updateDraw()
	local localHeroData = g_tab("TAB_Hero",self.heroData.configid)
	local equipType = localHeroData.u_Equip[self.equipIndex]
	local datas = {}
	for i,v in ipairs(ItemCache.itemInfo) do
		local itemData = g_tab("TAB_Item",v.configid)
		if itemData.ItemType == equipType and v.heroid == 0 then
			table.insert(datas,v)
		end
	end
	if #datas == 0 then
		self.Image_no_list:show()
	end
	-- dump(datas)
	table.sort( datas, function (a,b)
		return g_sort_table_max(a,b,{"score"})
	end )
	-- for i,v in ipairs(datas) do
	-- 	local cell = ListCell:create(self.Panel_equip, datas[i], i, 10,handler(self,self.updateCell))
	-- 	self.ListView_equip:pushBackCustomItem(cell)
	-- end
	-- self.ListView_equip.posY = self.ListView_equip:getInnerContainer():getPositionY()
	-- dump(datas)
	g_createListViewItem(self,self.ListView_equip,1,datas,self.Panel_equip,handler(self,self.updateCell),#datas,nil,nil,nil,nil)
end

function UIMyHeroEquip:showEquipReddot()
	return true
end

function UIMyHeroEquip:updateCell(item)
	local _root = item
	local data = item.data
	-- dump(data)
	if not _root or not data then
		return
	end
	local Panel_equip_item = g_seekWidgetByName(_root,"Panel_equip_item")
	g_seekWidgetByName(_root,"Button_putoff"):hide()
	local itemData = g_tab("TAB_Item",data.configid)
	local nitem = G_ItemAll:icon({configid = data.configid,netData = {star = itemData.Star, count = ItemCache.getItemCount(data.configid)},needCallBack = false})
	Panel_equip_item:addChild(nitem)
	local Text_equip_name = g_seekWidgetByName(_root,"Text_equip_name")
	Text_equip_name:setString(itemData.s_Name)
	local Text_puton = g_seekWidgetByName(_root,"Text_puton")
	local Button_puton = g_seekWidgetByName(_root,"Button_puton",handler(self,self.wearEquip))
	self:remReddot(Button_puton)
	if self.heroData.equip_hole[self.equipIndex] and self.heroData.equip_hole[self.equipIndex] ~= 0 then
		local equip = g_tab("TAB_Item",self.heroData.equip_hole[self.equipIndex])
		Text_puton:setString(g_getStrById(136))
		if equip.Quality == itemData.Quality and equip.Star < itemData.Star then
			self:addReddot(self.__cname, Button_puton, -6, -6, handler(self,self.showEquipReddot), 1)
		elseif equip.Quality < itemData.Quality then
			self:addReddot(self.__cname, Button_puton, -6, -6, handler(self,self.showEquipReddot), 1)
		end
		self:showReddot()
	else
		Text_puton:setString(g_getStrById(117))
		self:addReddot(self.__cname, Button_puton, -6, -6, handler(self,self.showEquipReddot), 1)
		self:showReddot()
	end

	local Text_equip_lv = g_seekWidgetByName(_root,"Text_equip_lv")
	Text_equip_lv:setString(g_getStrById(20).. "1")

	local Text_score = g_seekWidgetByName(_root,"Text_score")
	-- local score = self:getEquipScore(data.configid)
	Text_score:setString(g_getStrById(118)..g_getEquipScore(data.configid) )
	
	local ListView_attrs = g_seekWidgetByName(_root,"ListView_attrs")
	-- for i,v in ipairs(itemData.u_AttributeID) do
	-- 	local Panel_attr = self.Panel_attr:clone()
	-- 	local Image_attribute = g_seekWidgetByName(Panel_attr,"Image_attribute")
	-- 	local Text_attribute = g_seekWidgetByName(Panel_attr,"Text_attribute")

	-- 	local attData = g_tab("TAB_Attribute",v[1])
	-- 	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
	-- 	if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
	-- 		Text_attribute:setString(attData.s_Describe..":" .. (v[2]/100) .."%")
	-- 	else
	-- 		Text_attribute:setString(attData.s_Describe..":" .. v[2])
	-- 	end
	-- 	ListView_attrs:pushBackCustomItem(Panel_attr)
	-- end
	local args = {
        parentUI = self, -- 父节点
        listView = ListView_attrs, -- 列表
        num = 2, --每行多少列
        datas = itemData.u_AttributeID, --所有数据
        item = self.Panel_attr, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItemAtt), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #itemData.u_AttributeID, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #itemData.u_AttributeID -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    if #itemData.u_AttributeID > 2 then
	    ListView_attrs:setPositionY(ListView_attrs:getPositionY()+13)
	end
    g_createListViewItemNew(args)

	Button_puton.configid = data.configid
	_root.configid = data.configid
	UIBase:addTouchEventListenerWithType(_root,handler(self,self.openEquipTips))
end

function UIMyHeroEquip:wearEquip(sender)
	local reader = hero_pb.MSG_HERO_ATTACH_EQUIPMENT_REQ()
	reader.heroid = self.heroData.id
	reader.itemid = sender.configid
	reader.index = self.equipIndex
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTACH_EQUIPMENT_REQ,reader)
	self:close()
	if g_manager:find("UIMyHero") then
		g_manager:find("UIMyHero"):equipAction()
	end	
end

function UIMyHeroEquip:equipUnloads(sender)
    local reader = hero_pb.MSG_HERO_DETTACH_EQUIPMENT_REQ()
    reader.heroid = self._args.heroData.id
	reader.index = self._args.equipIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_EQUIPMENT_REQ,reader)
    self:close()
end

function UIMyHeroEquip:getEquipScore(configid)
	local itemLocalData = g_tab("TAB_Item",configid)
	local score = 0
	for i,v in ipairs(itemLocalData.u_AttributeID) do
		local attType =	v[1]
		local attVale = v[2]
		local f_Score = g_tab("TAB_Attribute",attType,"f_Score")
		score = score + f_Score * attVale
	end
	score = math.floor(score)
	return score
end



return UIMyHeroEquip