-- 自选礼包
local UIActivityTitlePrivate = class('UIActivityTitlePrivate', ActBase)

function UIActivityTitlePrivate:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitlePrivate.csb'
	self:createNode()
	self.ListView_rally = g_seekWidgetByName(self._root,"ListView_rally")
	self.Text_residuals = g_seekWidgetByName(self._root,"Text_residuals")
	self.Panel_rally = g_seekWidgetByName(self._root,"Panel_rally")
	self.Image_activity_show = g_seekWidgetByName(self._root,"Image_activity_show")
	-- g_loadTextureByCode(self.Image_activity_show,"res/icon/UIActivity/activtiy_pub_1.png",self)

end

function UIActivityTitlePrivate:drawUI()
	dump(self.data)
	g_loadTextureByCode(self.nodes.Image_activity_show, 'res/icon/UIActivity/activtiy_pub_'..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..'.png',self)
	GameUserDefault.setString('UIActivityTitlePrivate'..'_'..'Button_crossing'..self.data.activityid..self.data.picture..'_'..g_player.id,'false_'..self.data.endtime)
	PushManager.push()
	local data = table.clone(self.data)

	for i,v in ipairs(data.rule) do
		if v.progress >= v.condition[1] then
			v.sort = v.index + #data.rule
		elseif self:isPrice(v.award) then
			v.sort = v.index - #data.rule
		else
			v.sort = v.index
		end

	end

	 table.sort(data.rule, function ( a,b )
        return a.sort < b.sort
    end )
	if g_server_time >= self.data.endtime then
		self.Text_residuals:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_residuals:setString(string.format(g_getStrById(1405),str))
	end
    
    self.ListView_rally:removeAllChildren()
    self.ListView_rally:stopAllActions()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_rally, -- 列表
	    num = 1, --每行多少列
	    datas = data.rule, --所有数据
	    item = self.Panel_rally, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data.rule, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivityTitlePrivate:setItem(item)
	local Panel_fixed = g_seekWidgetByName(item,"Panel_fixed")
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.goPay)):hide()
	local Text_get = g_seekWidgetByName(Button_get,"Text_get")
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo)):show()
	local Image_get = g_seekWidgetByName(item,"Image_get"):hide()
	Button_go.index = item.data.index
	local Text_surplus = g_seekWidgetByName(item,"Text_surplus")
	local Text_mission = g_seekWidgetByName(item,"Text_mission")
	local paydata = RechargeCache.getRechargeDataByChargeid(item.data.condition[2])
	Button_get.data = paydata
	Text_get:setString(g_getChannelPaypriceByPaydata(paydata) )
	Text_surplus:setString(g_getStrById(2202)..item.data.progress.."/"..item.data.condition[1])
	Text_mission:setString(item.data.describe)
	local award = item.data.award[1]
	local nitem = G_ItemAll:icon({configid = award.configid,netData = {count = award.count} })
	Panel_fixed:addChild(nitem)
	g_showItemTips(Panel_fixed, {configid = award.configid, netData = {count = award.count}})
	if self:isPrice(item.data.award) then
		Button_go:hide()
		Button_get:show()
	end
	if item.data.progress >= item.data.condition[1] then
		Button_get:show()
		Button_go:hide()
		g_gray(Button_get)
	end
	for i=1,3 do
		local Panel_unfixed = g_seekWidgetByName(item,"Panel_unfixed_"..i)
		local Button_plus  = g_seekWidgetByName(Panel_unfixed,"Button_plus",handler(self,self.goTo))
		Button_plus.index =  item.data.index
		local Panel_item = g_seekWidgetByName(Panel_unfixed,"Panel_item",handler(self,self.goTo))
		Panel_item.index = item.data.index
		Panel_item.temp = i
		local Button_change = g_seekWidgetByName(Panel_unfixed,"Button_change",handler(self,self.goTo)):hide()
		Button_change.index = item.data.index
		if item.data.award[i+1] and item.data.award[i+1].configid ~= 0  then
			Button_change:show()
			local nitem = G_ItemAll:icon({configid = item.data.award[i+1].configid,netData = item.data.award[i+1] })
			Panel_item:addChild(nitem)
			Panel_item:onTouch(function(state)
				if state.name == "began" then
					self.tipdata = {}
					self.item = Panel_item
					self.tipdata.data = item.data.award[i+1]
					self.starTime = g_server_time
				elseif state.name == "ended" then
					self.starTime = nil
					if not g_manager:find("UITipsItem") then
						self:goTo(Panel_item)
					end
					
				elseif state.name == "cancelled" then
					self.starTime = nil
				end
			end)
		end
	end
end

function UIActivityTitlePrivate:isPrice(data)
	for i,v in ipairs(data) do
		if v.configid == 0 then
			return false
		end
	end
	return true

end

function UIActivityTitlePrivate:goTo(sender)
	dump(sender.index)
	if self.data.rule[sender.index].progress < self.data.rule[sender.index].condition[1] then
		g_openDlgWithName("UIActivityTitlePrivateChoose",nil,{rule = self.data.rule[sender.index],gmid = self.data.gmid,temp = sender.temp})
	else
		g_showTipsById(3327)
	end
end

function UIActivityTitlePrivate:update()
	if self.starTime and g_server_time - self.starTime > 0.7 then
		g_openDlgWithName("UITipsItem",DlgManager._tips,{configid = self.tipdata.data.configid,netData =self.tipdata.data })
		self.starTime = nil
	end
end

function UIActivityTitlePrivate:goPay(sender)
	-- body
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
end

function UIActivityTitlePrivate:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		dump("收到奖励")
		printLog(reader.award)
		-- g_award(reader)
	end
end

return UIActivityTitlePrivate