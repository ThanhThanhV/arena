local UIDuelKingdomDetail = class("UIDuelKingdomDetail",UIBase)

function UIDuelKingdomDetail:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomDetail.csb"
	self:createNode()
	self.data = self._args.data
	self.curLevel = self._args.curLevel
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_team = g_seekWidgetByName(self._root,"Panel_team")
	self.Panel_duel_skill = g_seekWidgetByName(self._root,"Panel_duel_skill")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Panel_data = g_seekWidgetByName(self._root,"Panel_data")
	self:drawUI()
end

function UIDuelKingdomDetail:drawUI()
	self.skill = self.data.skillid
	-- dump(self.skill)
	if self.skill and #self.skill > 0  then
		for i=1,5 do
			local Image_random_bg
			local Text_random
			local Text_data = g_seekWidgetByName(self.Panel_data,"Text_data_"..i)
			if i == 1 and self.skill[i] then
				Image_random_bg = g_seekWidgetByName(self.Panel_data,"Image_base_bg")
				Image_random_bg:loadTexture("ui_duelkingdomdetail_3.png",1)
				Text_random = g_seekWidgetByName(Image_random_bg,"Text_base")
				Text_random:setString(g_getStrById(3531))
				Text_data:setColor(g_getColorOfRGB("BB5103"))
				dump(self.skill[i])
				local des = g_tab("TAB_Skill",self.skill[i],"s_Describe")
				Text_data:setString(des)
			else
				Image_random_bg = g_seekWidgetByName(self.Panel_data,"Image_random_bg_"..i - 1)
				Text_random = g_seekWidgetByName(Image_random_bg,"Text_random")
				if self.skill[i] then
					Image_random_bg:loadTexture("ui_duelkingdomdetail_4.png",1)
					Text_random:setString(g_getStrById(3532))
					Text_data:setColor(g_getColorOfRGB("BB5103"))
					local des = g_tab("TAB_Skill",self.skill[i],"s_Describe")
					Text_data:setString(des)
				else
					Image_random_bg:loadTexture("ui_duelkingdomdetail_5.png",1)
					Text_data:setColor(g_getColorOfRGB("686868"))
					Text_random:setString(g_getStrById(3533))
					Text_data:setString(g_getStrById(3530))
				end
			end
		end
	end
	self.heroid = {}
	local info = {}
	local count = 1
	-- for i,v in ipairs(self.data.heroid) do
	-- 	local temp = {}
	-- 	temp.heroid = v
	-- 	if i == 1 then
	-- 		temp.isreliefer = true
	-- 	end
	-- 	if v ~= 0 then
	-- 		if i == 1 then
	-- 			temp.star = self:getzuRelStar(v)
	-- 		else
	-- 			temp.star = self.data.star[i]
	-- 		end
	-- 		table.insert(self.heroid,temp)
	-- 	end
	-- end

	for i,v in ipairs(self.data.star) do
		local temp = {}
		temp.heroid = self.data.heroid[i]
		if v == 0 then
			temp.isreliefer = true
			temp.star = self:getzuRelStar(self.data.heroid[i])
		else
			temp.star = v
		end
		table.insert(self.heroid,temp)
	end
	dump(self.heroid)
	local args = {
			parentUI = self, -- 父节点
			listView = self.nodes.ListView_att, -- 列表
			num = 4, --每行多少列
			datas = self.heroid, --所有数据
			item = self.Panel_hero, -- 需要多次创建的控件
			updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			itemAction = nil, -- 控件效果 有默认的
			parentLayer = nil, -- 默认参数 可以不传
			boder = nil, -- 默认参数 可以不传 会自动计算
			index = nil, -- 默认参数 可以不传 默认从1 开始
			haveAction = nil, -- 是否要动画
			showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
end

function UIDuelKingdomDetail:getzuRelStar(heroid)
	for i,v in ipairs(g_tabSrc("TAB_DuelAssistance")) do
        if v.Floorid == self.curLevel and v.Heroid == heroid then
            return v.HeroStar
        end
    end
end

function UIDuelKingdomDetail:updateItem(item)
	local Image_help = g_seekWidgetByName(item,"Image_help"):hide()
	item:removeAllChildren()
	dump(item.data.heroid)
	local nitem = G_ItemAll:icon({configid = item.data.heroid,netData = item.data})
	if item.data.isreliefer then
		nitem.Image_help:show()
		item:addChild(nitem)
	else
		nitem.Image_help:hide()
		item:addChild(nitem)
	end
end

return UIDuelKingdomDetail