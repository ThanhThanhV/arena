local UIActivityHeroCollect = class("UIActivityHeroCollect",ActBase)
function UIActivityHeroCollect:uiInit()
	self.csbPath = "res/ccs/UIActivityHeroCollect.csb"
    self:createNode()
    self.selectPage = 1
    self.btns = {}
    for i=1,3 do
    	local btn = g_seekWidgetByName(self._root,"Button_"..i,handler(self,self.changeType))
    	btn.index = i
    	-- btn.data = {}
    	btn.data = {}
    	self.btns[i] = btn
    	-- table.insert(self.btns,btn)
    end
    self.ListView_show = g_seekWidgetByName(self._root,"ListView_show")
    self.Panel_show = g_seekWidgetByName(self._root,"Panel_show")
    self.Panel_good = g_seekWidgetByName(self._root,"Panel_good")
    self.Button_qes = g_seekWidgetByName(self._root,"Button_qes",handler(self,self.openRule))
    self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")
    self.Image_title = g_seekWidgetByName(self._root,"Image_title")
    g_loadTextureByCode(self.Image_title,"res/icon/UIActivity/activity_herocollect_1.png",self)

end
    
function UIActivityHeroCollect:drawUI()
	-- self.Text_des:setString(self.data.des)
	local data = {}
	for i,v in ipairs(self.btns) do
		v.data = {}
	end
	for i,v in ipairs(self.data.rule) do
		if v.rewardstatus > 0 then
			v.sort = #self.data.rule + v.index
		elseif v.progress >= v.condition[1] then
			v.sort = -#self.data.rule + v.index
		else
			v.sort = v.index
		end

		if v.ruletype == 1035 then
			v.sort = -999
		end

		table.insert(self.btns[v.subid].data,v)
	end

	for i,v in ipairs(self.btns) do
		if not self:isnext(v.data) then
			self.selectPage = i
			if i ~= 1 and g_player.vipLv < (v.data[1].condition[7] or 0) then
				self.selectPage = i - 1
			end
			break
		end
	end
	-- dump(self.data)
	local str,senconds = g_getTimeLoadString(self.data.endtime)
	if g_server_time >= self.reader.endtime then
		self.Text_last_time:setString(string.format(g_getStrById(1405), g_getStrById(1841)))
	else
		self.Text_last_time:setString(string.format(g_getStrById(1405), str))
	end
	for i,v in ipairs(self.btns) do
		if i == 1 then
			g_seekWidgetByName(v,"Text_1"):show()
			g_seekWidgetByName(v,"Text_2"):hide()
			g_seekWidgetByName(v,"Image_lock"):hide()
		else
			if self:isOpen(self.btns[i-1].data) then
				g_seekWidgetByName(v,"Text_1"):hide()
				g_seekWidgetByName(v,"Image_lock"):show()
				g_seekWidgetByName(v,"Text_2"):show()
			else
				if g_player.vipLv < (v.data[1].condition[7] or 0) then
					g_seekWidgetByName(v,"Text_1"):hide()
					g_seekWidgetByName(v,"Image_lock"):show()
					g_seekWidgetByName(v,"Text_2"):show()
				else
					g_seekWidgetByName(v,"Text_1"):show()
					g_seekWidgetByName(v,"Image_lock"):hide()
					g_seekWidgetByName(v,"Text_2"):hide()
				end
				
			end

			-- if g_player.vipLv < self.btns[sender.index].data[1].condition[7] then
			-- 	g_gray(v)
			-- else
			-- 	g_disGray(v)
			-- end
		end
	end
	self:changeType({index = self.selectPage})
	
	local picture
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if v.s_activity == self.__cname then
			picture = v.Pictureid
			dump(v)
		end
	end
	-- dump(picture)
	g_loadTextureByCode(self.Image_title,"res/icon/UIActivity/activity_herocollect_"..picture..".png",self)

end

-- 判断某轮是否全部领取
function UIActivityHeroCollect:isOpen(data)
	local isTrue = false 
	for i,v in ipairs(data) do
		if v.progress < v.condition[1] then
			isTrue = true
		end
	end
	return isTrue
	
end

function UIActivityHeroCollect:isnext(data)
	local tonext = true
	for i,v in ipairs(data) do
		if v.rewardstatus == 0 then
			tonext = false
		end
	end
	return tonext
end

function UIActivityHeroCollect:updatebtns()
	for i,v in ipairs(self.btns) do
		if self.selectPage == i then
			v:setBright(false)
		else
			v:setBright(true)
			-- g_gray(v)
		end
	end

end

function UIActivityHeroCollect:changeType(sender)
	-- dump(self.btns[sender.index].data)
	local temp = self.selectPage
	self.selectPage = sender.index
	if sender.index ~= 1 and not self:isOpen(self.btns[sender.index - 1].data) and g_player.vipLv >= (self.btns[sender.index].data[1].condition[7] or 0) then

	else
		if sender.index ~= 1 then
			self.selectPage = temp
			g_openTips(string.format(g_getStrById(3165),self.btns[sender.index].data[1].condition[7]))
			return
		end
	end
	table.sort(self.btns[sender.index].data,function(a,b)
		return a.sort < b.sort
	end)
	self:updatebtns()
	self.ListView_show:removeAllChildren()
	self.ListView_show:stopAllActions()
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_show, -- 列表
		    num = 1, --每行多少列
		    datas = self.btns[sender.index].data, --所有数据
		    item = self.Panel_show, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.btns[sender.index].data, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
end

function UIActivityHeroCollect:drawItem(item)
	local Text_get_item = g_seekWidgetByName(item,"Text_get_item")
	local Text_get_item_0 = g_seekWidgetByName(item,"Text_get_item_0")
	local LoadingBar_1 = g_seekWidgetByName(item,"LoadingBar_1")
	local ListView_1 = g_seekWidgetByName(item,"ListView_1")
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goUI))
	local Panel_loading = g_seekWidgetByName(item,"Panel_loading"):show()
	local Panel_lock = g_seekWidgetByName(item,"Panel_lock"):hide()
	local Image_got = g_seekWidgetByName(item,"Image_got")
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getReward))
	Button_get.index = item.data.index
	Button_get.isGetward = false
	Button_get.ruletype = item.data.ruletype
	Text_get_item:setString(item.data.describe)
	-- g_createRichLabelByCopy(Text_get_item,item.data.describe,OUTLINE_FLAG)
	Text_get_item_0:setString(item.data.progress .."/".. item.data.condition[1])
	LoadingBar_1:setPercent(item.data.progress *  100 / item.data.condition[1] )
	ListView_1:setTouchEnabled(false)
	for i,v in ipairs(item.data.award) do
		local Panel_good = self.Panel_good:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {star = g_tab("TAB_Item",v.configid,"Star"),count = v.count}})
		Panel_good:addChild(nitem)
		g_showItemTips(Panel_good, {configid = v.configid, netData = {count = v.count}})
		ListView_1:pushBackCustomItem(Panel_good)
	end
	if item.data.progress >= item.data.condition[1] then
		if item.data.rewardstatus > 0 then
			Image_got:show()
			Button_get:hide()
			Button_go:hide()
			Panel_loading:hide()
			
		else
			Image_got:hide()
			Button_get:show()
			Button_go:hide()

			-- Panel_lock:show()
		end
	else
		Image_got:hide()
		-- g_gray(Button_go)
	end
	if item.data.subid ~= 1 and self:isOpen(self.btns[item.data.subid - 1].data) then
		dump(self:isOpen(self.btns[item.data.subid - 1].data))
		Panel_lock:show()
		Button_get:hide()
		Button_go:hide()
		Panel_loading:hide()
		if item.data.ruletype == 1035 then
			Panel_lock:hide()
			Button_get:show()
			local payData = {}
			payData = RechargeCache.getRechargeDataByChargeid(item.data.condition[2])
			g_seekWidgetByName(Button_get,"Text_32"):setString(g_getChannelPaypriceByPaydata(payData) )
			Button_get.data = payData
			Button_get:getVirtualRenderer():setState(1)
			Button_get:loadTextures("common_11.png","common_11.png","common_11.png",1)
			-- Button_get:setTouchEnabled(false)

		end
	else
		Panel_lock:hide()
		if item.data.ruletype == 1035 and item.data.rewardstatus == 0 then 
			-- g_disGray(Button_get)
			Button_get.isGetward = true
			Button_get:loadTextures("common_9.png","common_9.png","common_9.png",1)
			Panel_loading:hide()
			Button_get:show()
			Button_go:hide()
			local payData = {}
			payData = RechargeCache.getRechargeDataByChargeid(item.data.condition[2])
			g_seekWidgetByName(Button_get,"Text_32"):setString(g_getChannelPaypriceByPaydata(payData) )
			Button_get.data = payData
		end
	end
end

function UIActivityHeroCollect:getReward(sender)
	dump(sender.ruletype)
	if sender.ruletype == 1035 then
		if not sender.isGetward then
			g_showTipsById(3166)
			return
		end
		local info = sender.data
        local args = {
                recharId = info.product, --商品id
                productName =info.title, --商品名
                productDes =info.describe, --商品描述
                price = info.price, -- 价格
                currency =info.currency, --币种 cyn  usd
                rechargeproduct = info.rechargeproduct,
                commodityid     = info.commodityid,
            }
        g_payFunc(args)
    else
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.data.gmid
		reader.index = sender.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	end
end

function UIActivityHeroCollect:goUI()
	if self.data.picture == 1 then
		g_openUIBySouceType(6)
	else
		g_openUIBySouceType(7)
	end
end

function UIActivityHeroCollect:openRule()
	g_openDlgWithName("UIRule",nil,{nil,self.data.des})
end

function UIActivityHeroCollect:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			
			for i,v in ipairs(self.data.rule) do
				if v.index == 7 or v.index == 14 then
					v.progress = 1
					break
				end

			end
			self:drawUI()
		end
	end

end

return UIActivityHeroCollect