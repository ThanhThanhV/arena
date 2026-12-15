local UIChampionRevive = class("UIChampionRevive",UIBase) --生命结晶

function UIChampionRevive:onInit()
	self.csbPath = "res/ccs/UIChampionRevive.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_des_1")
	g_seekWidgetByName(self._root,"Text_des_2")
	g_seekWidgetByName(self._root,"Text_close")

	self.costItem = 1016

	self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
	self.Text_need_money = g_seekWidgetByName(self._root,"Text_need_money")
	self.Button_shopbuy = g_seekWidgetByName(self._root,"Button_shopbuy")
	self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.rule))
	self.Panel_myhero = g_seekWidgetByName(self._root,"Panel_myhero")
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
	self.Image_need_money = g_seekWidgetByName(self._root,"Image_need_money")
	g_loadTextureByCode(self.Image_need_money,"res/icon/Item/item_".. self.costItem ..".png",self)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_46.png",self)
	self:updateData()

end

function UIChampionRevive:rule( ... )
	g_openDlgWithName("UIRule",nil,{44})
end

function UIChampionRevive:updateData( ... )
	self.Text_need_money:setString(ItemCache.getItemCount(self.costItem))
	NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_HIREHEROLIST_REQ)
end

function UIChampionRevive:sure( ... )
	if ItemCache.getItemCount(self.costItem) <= 0 then
		g_showItemNotEnough(self.costItem)
		return
	end
	if self.needAddHp then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(1876),function ()
			local reader = planewar_pb.MSG_PLANEWAR_USEITEM_REQ()
			reader.configid = self.costItem
			reader.num = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_USEITEM_REQ,reader)
		end,nil)
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(1698),function ()
	       	local reader = planewar_pb.MSG_PLANEWAR_USEITEM_REQ()
			reader.configid = self.costItem
			reader.num = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_USEITEM_REQ,reader)
	    end,nil)
	end
end

function UIChampionRevive:look(sender)
	g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
end

function UIChampionRevive:updateDraw(item)
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item",handler(self,self.look))
	Panel_myhero_item.data = item.data
	local Image_blood = g_seekWidgetByName(item,"Image_blood")
	local LoadingBar_blood = g_seekWidgetByName(item,"LoadingBar_blood")
	local curr_hp
	for a,b in ipairs(item.data.attribute) do
		if b.id == 1 then
			curr_hp = b.value
		end
	end
	local max_hp
	for a,b in ipairs(item.data.attribute) do
		if b.id == 18 then
			max_hp = b.value
		end
	end
	if curr_hp < max_hp then
		self.needAddHp = true
	end

	LoadingBar_blood:setPercent(curr_hp/max_hp*100)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = item.data})
	nitem.nodes.Image_help:hide()
	if item.data.lease == true then
		nitem.nodes.Image_help:show()
	end

	if curr_hp > 0 then
	else
		nitem:showDead()
	end

	Panel_myhero_item:addChild(nitem)
end

function UIChampionRevive:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLANEWAR_HIREHEROLIST_RESP then
		if reader.returncode == 0 then
			PlanewarCache.updateHeroData( reader )
			self.ListView_goods:removeAllItems()
			self.ListView_goods:stopAllActions()
			self.needAddHp = false
			table.sort( PlanewarCache.heroData, function ( a,b)
				return g_sort_table_max(a,b,{"star","fight"})
			end )
			-- dump(PlanewarCache.heroData)
			local args = {
			    parentUI = self, -- 父节点
			    listView = self.ListView_goods, -- 列表
			    num = 5, --每行多少列
			    datas = PlanewarCache.heroData, --所有数据
			    item = self.Panel_myhero, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateDraw), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #PlanewarCache.heroData, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
			-- g_createListViewItem(self.ListView_goods,self.ListView_goods,5,PlanewarCache.heroData,self.Panel_myhero,handler(self,self.updateDraw))
		end
	elseif msgId == msg_pb.MSGID_PLANEWAR_USEITEM_RESP then
		if reader.returncode == 0 then
			g_showTipsById(1119)
			self:updateData()
		end
	end
end

return UIChampionRevive