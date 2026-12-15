local UIActivitySeven = class("UIActivitySeven",ActBase)

function UIActivitySeven:uiInit()
	self.csbPath = "res/ccs/UIActivitySeven.csb"
	self:createNode()
    self.nodes.Button_back = g_seekWidgetByName(self._root, "Button_back", handler(self, self.close))
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    -- g_createScrollViewByCopy(self.nodes.ListView_reward, cc.Layout.Type.VERTICAL, true, nil, true, true)
    -- g_createScrollViewByCopy(self.nodes.ListView_btn, cc.Layout.Type.HORIZONTAL, nil, true, true, true)
    self.nodes.Button_left = g_seekWidgetByName(self._root, "Button_left", handler(self, self.changeReward))
    self.nodes.Button_right = g_seekWidgetByName(self._root, "Button_right", handler(self, self.changeReward))
    self.nodes.Button_buy = g_seekWidgetByName(self._root, "Button_buy", handler(self, self.goPay))
    self.Text_buy = g_seekWidgetByName(self.Button_buy,"Text_buy")
    self.nodes.Text_buy_day = g_seekWidgetByName(self._root, "Text_buy_day")
    self.index = 1
    self.btnIndex = 1
    self.Panel_icons = {}
    self.Image_seven_lights = {}
    self.data = self._args[1]
    for i=1,7 do
    	g_seekWidgetByName(self._root,"Text_day_"..i):setString(string.format(g_getStrById(1093), g_getStrById(3132 + i)))
    end
end

function UIActivitySeven:drawUI()
    -- dump(self.data)
    self.getindex = {}
    local picture = ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid
    -- self.nodes.Image_Sure_Gg:loadTexture('UIActivitySeven_' .. picture..".png",1)
    g_loadTextureByCode(self.nodes.Image_main_gift, "res/icon/UIActivitySeven/seven_" .. picture .. ".png", self)
    g_loadTextureByCode(self.nodes.Image_title, "res/icon/UIActivitySeven/seven_title_" .. picture .. ".png", self)
    for i,v in ipairs(self.data.rule)do
        if v.rewardstatus > 0 then
            if self.index < 7 then
                self.index = i
            else
                self.index = 7
            end
            table.insert(self.getindex,i)
        end
        local Panel_icon = g_seekWidgetByName(self._root, "Panel_icon_" .. i)
        local Image_seven_light = g_seekWidgetByName(self._root, "Image_seven_light_".. i,handler(self,self.changeReward))
        local Image_select = g_seekWidgetByName(Panel_icon, "Image_select"):hide()
        local Image_got = g_seekWidgetByName(Panel_icon, "Image_got"):hide()
        local Image_get = g_seekWidgetByName(Image_got, "Image_get"):hide()
        Panel_icon.index = i
        Image_seven_light.index = i
        self.Panel_icons[i] = Panel_icon
        self.Image_seven_lights[i] = Image_seven_light 
        if v.rewardstatus ~= 0 then
        	Image_got:setZOrder(1)
        	Image_get:show()
        	Image_got:show()
        end
        if i == self.index then
            Image_select:show()
            self.Image_seven_lights[i]:loadTexture('ui_activityseven_3.png',1)
        else 
            Image_select:hide()
            self.Image_seven_lights[i]:loadTexture('ui_activityseven_2.png',1)
        end
        local nitem = G_ItemAll:icon({ configid = (v.award[1].configid), netData = { count = (v.award[1].count),star = g_tab("TAB_Item",v.award[1].configid,"Star")} })
        local text = g_seekWidgetByName(nitem, "Text_num"):hide()
        self.Panel_icons[i]:addChild(nitem)
        self:addTouchEventListenerWithType(self.Panel_icons[i], handler(self, self.changeReward))
    end
    -- // if ( self.notdraw == true ){  //领奖后，屏蔽cache的主动刷新
    -- //     self.notdraw = false
    -- //     return
    -- // }
    self:changeReward(self.Panel_icons[self.index])

    if #self._args > 1 then
        self:drawBtn()
        self.nodes.ListView_btn:show()
    else
        self.nodes.ListView_btn:hide()
    end
end

function UIActivitySeven:goPay(sender) 
    local info = sender.data
    local args = {
        recharId = info.product, --商品id
        productName = info.title, --商品名
        productDes = info.describe, --商品描述
        price = info.price, -- 价格
        currency = info.currency, --币种 cyn  usd
        rechargeproduct = info.rechargeproduct,
        commodityid = info.commodityid,
    }
    g_payFunc(args)
end

function UIActivitySeven:onMessage(msgid, reader) 
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            for i,v in ipairs(self.data.rule) do
                if(i == (reader.index))then
                    self.data.rule[i].rewardstatus = 1
                end
            end
            self:drawUI()
        end
    end
end

function UIActivitySeven:changeReward(button)
    if (button == self.nodes.Button_right) then
        self.index = self.index + 1
        if (self.index >= 7) then
            self.index = 7
        end
    elseif (button == self.nodes.Button_left) then
        self.index = self.index - 1
        if (self.index <= 1) then
            self.index = 1
        end
    else
        self.index = button.index or 1
    end
    if (self.index == 7) then
        g_gray(self.nodes.Button_right)
        g_disGray(self.nodes.Button_left)
    elseif (self.index == 1) then
        g_gray(self.nodes.Button_left)
        g_disGray(self.nodes.Button_right)
    else
        g_disGray(self.nodes.Button_right)
        g_disGray(self.nodes.Button_left)
    end
    local Image_select
    for i = 1, 7 do
        Image_select = g_seekWidgetByName(self.Panel_icons[i], "Image_select")
        if (i == self.index) then
            Image_select:show()
            self.Image_seven_lights[i]:loadTexture('ui_activityseven_3.png',1)
        else 
            Image_select:hide()
            self.Image_seven_lights[i]:loadTexture('ui_activityseven_2.png',1)
        end
    end
    -- if self.getindex and self.getindex >= self.index then
        -- self.nodes.Button_buy:hide()
        -- self.nodes.Button_get:show()
        -- self.nodes.Text_buy:setString(g_getStrById(846))
    -- else
        -- self.nodes.Button_buy:show()
        -- self.nodes.Button_get:hide()
    -- end
    self:drawReward(self.index)
end

function UIActivitySeven:drawReward(index)
    local data = self.data.rule[index]
    local payData = RechargeCache.getRechargeDataByChargeid(data.condition[2])
    self.nodes.Button_buy.data = payData
    self.nodes.Text_buy:setString(g_getChannelPaypriceByPaydata(payData))
    local reward = data.award
    -- self.nodes.Text_buy_day.getComponent(cc.RichText).string=(cc.js.formatStr(myapp.g_getStrById(4821),data.condition[5]))
    local str = string.format(g_getStrById(4821),data.condition[5])
    self.rich_Text_buy_day = self.rich_Text_buy_day or g_createRichLabelByCopy(self.nodes.Text_buy_day,str,OUTLINE_FLAG)
    self.rich_Text_buy_day:setString(str)
    self:countSvrOpenday()
    
    if(self.svropenday < data.condition[5])then
        g_gray(self.nodes.Button_buy)
    else
        g_disGray(self.nodes.Button_buy)
    end
    if table.indexOf(self.getindex,self.index) then 
        g_gray(self.nodes.Button_buy)
        self.nodes.Text_buy:setString(g_getStrById(846))
    end
    -- table.insert(reward,reward[1])
    self.nodes.ListView_reward:removeAllItems()
    -- local args = {
    --     parentUI = self, -- 父节点
    --     listView = self.nodes.ListView_reward, -- 列表
    --     num = #reward, --每行多少列
    --     datas = reward, --所有数据
    --     item = self.nodes.Panel_item, -- 需要多次创建的控件
    --     updateFunc = handler(self, self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
    --     maxNum = #reward, --最大数据  应该跟datas 长度 一样
    --     itemAction = nil, -- 控件效果 有默认的
    --     parentLayer = nil, -- 默认参数 可以不传
    --     boder = nil, -- 默认参数 可以不传 会自动计算
    --     index = nil, -- 默认参数 可以不传 默认从1 开始
    --     haveAction = nil, -- 是否要动画
    --     showNum = #reward -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    -- }
    -- g_createListViewItemNew(args)
    -- g_centerDrawAward(reward,self.nodes.ListView_reward,self.nodes.Panel_item)
    -- self.nodes.ListView_reward:jumpToLeft()
    -- self.nodes.ListView_reward.offScrollEvent()
    if #reward >= 4 then
	    for i,v in ipairs(reward) do
	    	local item = self.nodes.Panel_item:clone()
	    	item.data = v
	    	self:drawItem(item)
	    	self.nodes.ListView_reward:pushBackCustomItem(item)
	    end
	else
		local layout = ccui.Layout:create()
		local margin = (self.nodes.ListView_reward:getContentSize().width - 4*self.nodes.Panel_item:getContentSize().width) / (4 - 1)
		layout:setContentSize(self.nodes.ListView_reward:getContentSize().width,self.nodes.ListView_reward:getContentSize().height)
		local startPos = self.nodes.ListView_reward:getContentSize().width / 2 - (#reward / 2) * self.nodes.Panel_item:getContentSize().width - margin
		for i,v in ipairs(reward) do
			local Panel_goods = self.nodes.Panel_item:clone()
			Panel_goods:setAnchorPoint(0,0)
			Panel_goods.data = v
			self:drawItem(Panel_goods)
			Panel_goods:setPosition(startPos + Panel_goods:getContentSize().width * (i - 1) + margin * ( i - 1) ,self.nodes.ListView_reward:getContentSize().height / 2 -  Panel_goods:getContentSize().width / 2)
			layout:addChild(Panel_goods)
		end
		self.nodes.ListView_reward:pushBackCustomItem(layout)
	end
end

function UIActivitySeven:drawItem(item) 
    local data = item.data
    local sdata = { configid = (data.configid), netData = { count = (data.count)} }
    local nitem = G_ItemAll:icon({ configid = (data.configid), netData = { count = (data.count),star = g_tab("TAB_Item",data.configid,"Star")  } })
    item:addChild(nitem)
    g_showItemTips(item, sdata)
end

function UIActivitySeven:drawBtn()
    if #self.nodes.ListView_btn:getChildren() <= 0 then
    	self.Button_btns = {}
        self.nodes.ListView_btn:removeAllItems()
        if #self._args < 5 then
        	g_centerNewDrawAward(self._args,self.nodes.ListView_btn,self.nodes.Panel_btn,handler(self,self.drawBtnItem))
        else
	        for i,v in ipairs(self._args) do
	            local item = self.nodes.Panel_btn:clone()
	            item.data = v
	            item.index = i
	            self:drawBtnItem(item)
	            self.nodes.ListView_btn:pushBackCustomItem(item)
	        end
       	end
    else
    	for i,v in ipairs(self.Button_btns) do
    		local Image_select = g_seekWidgetByName(v, "Image_select"):hide()
    		if i == self.btnIndex then
    			Image_select:show()
    		end
    	end
    end
end

function UIActivitySeven:countSvrOpenday()
    local svropenday = 0
    local date = g_FormatUnixTime2Date(g_player.open_time)
    local formatTime = {date.day, date.month, date.year}
    local openNighttime = g_getAppointTimestamp(59, 59, 23, (formatTime[1]), (formatTime[2]), (formatTime[3]))
    if (g_server_time < openNighttime) then
        svropenday = 1
    else
        svropenday = svropenday + 1
        local fullday = math.floor((g_server_time - openNighttime) / (24 * 60 * 60))
        svropenday = svropenday + fullday
        if (g_server_time - openNighttime - fullday * 24 * 60 * 60 > 0) then
            svropenday = svropenday + 1
        end
    end
    self.svropenday = svropenday
end

function UIActivitySeven:drawBtnItem(item)
	local v = item.data
	local i = item.index
	local Button_btn = g_seekWidgetByName(item, "Button_btn", handler(self, self.touchBtn))
    local Text_btn = g_seekWidgetByName(item, "Text_btn")
    Text_btn:setString(v.activityname)
    local Image_select = g_seekWidgetByName(item, "Image_select"):hide()
    Button_btn.data = v
    Button_btn.index = i
    Button_btn.Image_select = Image_select
    if (self.btnIndex == i) then
        Image_select:show()
    end
    local data = ActivityCache.getActivityDesp(item.data.activityid, item.data.picture)
    -- Button_btn:loadTexture('activity_' .. data.Buttonid..".png", 1)
    -- g_loadTextureByCode(Button_btn, "res/icon/UIActivitySeven/seven_btn_" .. data.Pictureid .. ".png", self)
    Button_btn:loadTextureNormal(g_getdecode('res/icon/UIActivitySeven/seven_btn_' .. data.Pictureid ..
                '.png'), 0)
    Button_btn:loadTexturePressed(g_getdecode('res/icon/UIActivitySeven/seven_btn_' ..
        data.Pictureid .. '.png'), 0)
    table.insert(self.Button_btns,item)
    -- local data = ActivityCache.getActivityDesp(item.data.activityid, item.data.picture)
    -- local Button_btn = g_seekWidgetByName(item, "Button_btn", handler(self, self.drawUI))
    -- Button_btn:loadTexture('activity_' .. data.Buttonid..".png", 1)
end

function UIActivitySeven:touchBtn(item)
    self.data = item.data
    self.btnIndex = item.index
    self.data = item.data
    self:drawUI()
end

return UIActivitySeven