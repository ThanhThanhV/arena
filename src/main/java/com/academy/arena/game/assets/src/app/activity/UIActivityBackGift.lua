local UIActivityBackGift = class("UIActivityBackGift",UIBase)

function UIActivityBackGift:onInit( ... )
    self.csbPath = "res/ccs/UIActivityBackGift.csb"
	self:createNode()
    self.data = self._args.data
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_box = g_seekWidgetByName(self._root,"Panel_box")
    self.ListView_boxs = g_seekWidgetByName(self._root,"ListView_boxs")
    self:initData(self.data)
    g_loadTextureByCode(self.nodes.Image_gift,"res/icon/UITitle/title_130.png",self)
    
end



function UIActivityBackGift:initData( data )
    for i,v in ipairs(data) do
        if  v.condition[1] > v.progress then
            v.sort = -1
        else
            v.sort = 1  
        end
    end
    table.sort( data, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )

    local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_boxs, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.Panel_box, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 4 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivityBackGift:setItem(item)
    local data = item.data
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Text_rmb = g_seekWidgetByName(item,"Text_rmb")
    local Image_rmb_bg = g_seekWidgetByName(item,"Image_rmb_bg")
    local Text_last = g_seekWidgetByName(item,"Text_last")
    Text_last:setString(g_getStrById(527)..data.condition[1] - data.progress)
    local paydata = RechargeCache.getRechargeDataByChargeid(data.condition[2])
    local Button_qian = g_seekWidgetByName(item,"Button_qian")
    Button_qian.data = paydata
    UIBase:addTouchEventListenerWithType(Button_qian,handler(self,self.goPay))
    local Text_qian = g_seekWidgetByName(item,"Text_qian")
    Text_qian:setString(g_getChannelPaypriceByPaydata(paydata) )
    if data.condition[1] <= data.progress then
        g_gray(Button_qian)
    end
    for i_,v_ in ipairs(data.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        ListView_item:pushBackCustomItem(item)
    end
end


function UIActivityBackGift:goPay(sender)
    -- dump(sender.d)
    -- if   device.platform == "windows" then
    --     return 
    -- end
    local info = sender.data
    self.index = sender.index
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

return UIActivityBackGift