local UIChampionRecover = class("UIChampionRecover",UIBase)

function UIChampionRecover:onInit()
	self.csbPath = "res/ccs/UIChampionRecover.csb"
	self:createNode()
	self.position = self._args[1]
	self.mapData = ConquerCache.blocks[self.position]
	dump(self.mapData)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.cancel))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	g_seekWidgetByName(self._root,"Text_sure")
	
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Panel_myhero = g_seekWidgetByName(self._root,"Panel_myhero")
	local Image_item = g_seekWidgetByName(self._root,"Image_item")
	local Text_title = g_seekWidgetByName(self._root,"Text_title")
	local Text_des = g_seekWidgetByName(self._root,"Text_des")
	if self.mapData.block_type == 3 then -- 治疗
		Text_title:setString(g_getStrById(943))
		Text_des:setString(g_getStrById(945))
		g_loadTextureByCode(Image_item,"res/icon/UIChampion/champion_recover_2.png",self)
	elseif self.mapData.block_type == 4 then --复活
		Text_title:setString(g_getStrById(944))
		Text_des:setString(g_getStrById(946))

		g_loadTextureByCode(Image_item,"res/icon/UIChampion/champion_recover_1.png",self)
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_80.png",self)
	if self.mapData.block_state ~= 2 then
		self.Button_sure:hide()
	end
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HERO_LIST_REQ)
end

function UIChampionRecover:sure()
	if  self.mapData.block_type == 4 then
		local reader = conquer_pb.MSG_CONQUER_RELIVE_REQ()
		reader.block_id = self.position
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_RELIVE_REQ,reader)
		return
	end
	if self.needAddHp then
		local reader = conquer_pb.MSG_CONQUER_WATER_REQ()
		reader.block_id = self.position
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_WATER_REQ,reader)
		self:close()
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(1698),function ()
	       	local reader = conquer_pb.MSG_CONQUER_WATER_REQ()
			reader.block_id = self.position
			NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_WATER_REQ,reader)
			self:close()
	    end,nil)
	end
end

function UIChampionRecover:cancel()
	if g_manager:find("UIChampion") then
		-- g_manager:find("UIChampion"):setUserEffectPosition()
	end
	self:close()
end

-- function UIChampionRecover:updateDraw(item)
-- 	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item")
-- 	local Image_blood = g_seekWidgetByName(item,"Image_blood")
-- 	local LoadingBar_blood = g_seekWidgetByName(item,"LoadingBar_blood")
-- 	local curr_hp
-- 	for a,b in ipairs(item.data.attribute) do
-- 		if b.id == 1 then
-- 			curr_hp = b.value
-- 		end
-- 	end
-- 	local max_hp
-- 	for a,b in ipairs(item.data.attribute) do
-- 		if b.id == 18 then
-- 			max_hp = b.value
-- 		end
-- 	end
-- 	if curr_hp < max_hp then
-- 		if self.mapData.block_type == 3 and curr_hp > 0 then
-- 			self.needAddHp = true
-- 		end
-- 		if self.mapData.block_type == 4 then
-- 			self.needAddHp = true
-- 		end
-- 	end
-- 	LoadingBar_blood:setPercent(curr_hp/max_hp*100)
-- 	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
-- 	nitem.nodes.Image_help:hide()
-- 	if item.data.lease == true then
-- 		nitem.nodes.Image_help:show()
-- 	end

-- 	if curr_hp > 0 then
-- 	else
-- 		nitem:showDead()
-- 	end
-- 	Panel_myhero_item:addChild(nitem)
-- end

function UIChampionRecover:updateDraw(item)
	-- dump(item.data)
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item")
	Panel_myhero_item.data = item.data
	local Image_blood = g_seekWidgetByName(item,"Image_blood")
	local LoadingBar_blood = g_seekWidgetByName(item,"LoadingBar_blood")
	
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	nitem.nodes.Image_help:hide()
	local hp_percent = item.data.hp_percent or 100
	LoadingBar_blood:setPercent(hp_percent)
	if hp_percent > 0  then 
		if nitem.Image_dead then
			nitem.Image_dead:hide()
		end
		if hp_percent < 100 then
			self.needAddHp = true
		end
	else
		if nitem.Image_dead then
			nitem.Image_dead:show()
		end
	end
	if item.data.lease == true then
		nitem.nodes.Image_help:show()
	end
	Panel_myhero_item:addChild(nitem)
end

function UIChampionRecover:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_HERO_LIST_RESP then
		if reader.returncode == 0 then
			-- PlanewarCache.updateHeroData( reader )
			for i,v in ipairs(reader.heroes) do
				ConquerCache.updateHeroList(v)
			end
			table.sort(ConquerCache.heros, function ( a,b)
				return g_sort_table_max(a,b,{"star","fight"})
			end )
			self:stopAllActions()
			self.ListView_hero:removeAllChildren()
			local args = {
			    parentUI = self, -- 父节点
			    listView = self.ListView_hero, -- 列表
			    num = 5, --每行多少列
			    datas = ConquerCache.heros, --所有数据
			    item = self.Panel_myhero, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateDraw), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #ConquerCache.heros, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = #ConquerCache.heros -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
			-- g_createListViewItem(self.ListView_hero,self.ListView_hero,5,PlanewarCache.heroData,self.Panel_myhero,handler(self,self.updateDraw))
		end
	elseif msgId == msg_pb.MSGID_CONQUER_WATER_RESP then
		if reader.returncode == 0 then
			g_showTipsById(931)
			self:close()
		end
	elseif msgId == msg_pb.MSGID_CONQUER_RELIVE_RESP then
		if reader.returncode == 0 then
			self:close()
		end
	end
end

return UIChampionRecover