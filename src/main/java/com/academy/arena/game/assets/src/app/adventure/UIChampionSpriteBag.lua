local UIChampionSpriteBag = class("UIChampionSpriteBag",UIBase)

function UIChampionSpriteBag:onInit()
	self.csbPath = "res/ccs/UIChampionSpriteBag.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touth",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_des")

	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Panel_myhero = g_seekWidgetByName(self._root,"Panel_myhero")
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_83.png",self)
	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_HIRE_LIST_REQ)
end

-- function UIChampionSpriteBag:updateDraw(item)
-- 	-- dump(item.data)
-- 	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item",handler(self,self.look))
-- 	Panel_myhero_item.data = item.data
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
-- 	LoadingBar_blood:setPercent(curr_hp/max_hp*100)
-- 	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
-- 	nitem.nodes.Image_help:hide()
-- 	if curr_hp > 0 then
-- 		if nitem.Image_dead then
-- 			nitem.Image_dead:hide()
-- 		end
-- 	else
-- 		if nitem.Image_dead then
-- 			nitem.Image_dead:show()
-- 		end
-- 	end
-- 	if item.data.lease == true then
-- 		nitem.nodes.Image_help:show()
-- 	end
-- 	Panel_myhero_item:addChild(nitem)
-- end
function UIChampionSpriteBag:updateDraw(item)
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item",handler(self,self.look))
	Panel_myhero_item.data = item.data
	local Image_blood = g_seekWidgetByName(item,"Image_blood")
	local LoadingBar_blood = g_seekWidgetByName(item,"LoadingBar_blood")
	-- LoadingBar_blood:setPercent(item.data.hp_percent or 100)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	nitem.nodes.Image_help:hide()
	local hp_percent = item.data.hp_percent or 100
	LoadingBar_blood:setPercent(hp_percent)
	if hp_percent > 0  then 
		if nitem.Image_dead then
			nitem.Image_dead:hide()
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

function UIChampionSpriteBag:look(sender)
	if g_is_ios_check then
	else
		-- g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
	end
end

function UIChampionSpriteBag:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_HERO_LIST_RESP and reader.returncode == 0 then
		if reader.returncode == 0 then
			printLog(reader)

			-- for i,v in ipairs(reader.heroes) do
			-- 	ConquerCache.updateHeroList(v)
			-- end
			table.sort(ConquerCache.heros, function ( a,b)
				return g_sort_table_max(a,b,{"star","fight"})
			end )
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
			    showNum = 30 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			dump(#ConquerCache.heros)
			g_createListViewItemNew(args)
			-- g_createListViewItem(self.ListView_hero,self.ListView_hero,5,PlanewarCache.heroData,self.Panel_myhero,handler(self,self.updateDraw),#PlanewarCache.heroData)
		end
	end
end

return UIChampionSpriteBag