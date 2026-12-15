local ShopCache = {}

ShopCache.shopAllInfo = {}

function ShopCache.initData(reader)
	-- print("---------------------")
	-- printLog(reader)
	ShopCache.shopAllInfo = {}
	for i,v in ipairs(reader.shop) do
		local data = {}
		data.id = v.id
		data.configid	= v.configid	
		data.reset_cost	= v.reset_cost	
		data.reset_count= v.reset_count
		data.reset_time	= v.reset_time	
		data.nextfreetime = v.nextfreetime
		data.freecount = v.freecount
		data.maxfreecount = v.maxfreecount
		data.goods = {}

		for k,good in ipairs(v.goods) do
			local goodData = {}
			goodData.id			= good.id		
			goodData.configid	= good.configid
			goodData.num		= good.num
			goodData.buy_count	= good.buy_count	
			goodData.itemId		= good.itemId	
			goodData.costid		= good.costid
			goodData.price		= good.price
			goodData.max_buy	= good.max_buy	
			goodData.discount	= good.discount
			goodData.ishot		= good.ishot	
			goodData.isnew		= good.isnew	
			goodData.position   = good.position
			goodData.limit		= good.limit
			goodData.buylvmin	= good.buylvmin
			goodData.buylvmax	= good.buylvmax
			goodData.buystarmin	= good.buystarmin
			goodData.label		= good.label
			goodData.limitshow 	= good.limitshow
			goodData.buyvipmin	= good.buyvipmin
			goodData.showid		= good.showid
			table.insert(data.goods,goodData)
		end
		table.sort( data.goods, function (a,b)
			return a.position < b.position
		end )
		table.insert(ShopCache.shopAllInfo,data)
	end
	-- dump(ShopCache.shopAllInfo)
end

function ShopCache.getFastByGoodData(itemId)
	for i,v in ipairs(ShopCache.shopAllInfo) do
		if v.configid == 7 then
			for k,m in ipairs(v.goods) do
				if m.itemId == itemId then
					return m
				end
			end
		end
	end
end

function ShopCache.getShopData(shopType)
    for i,v in ipairs(ShopCache.shopAllInfo) do
        -- print(v.configid)
		if v.configid == shopType then
			return v
		end
	end
end

function ShopCache.updateGood(reader)
	local goods = reader.goods
	for i,v in ipairs(ShopCache.shopAllInfo) do
		for k,m in ipairs(v.goods) do
			if m.id == goods.id then
				m.configid		= goods.configid
				m.num			= goods.num
				m.buy_count		= goods.buy_count	
				m.itemId		= goods.itemId	
				m.costid		= goods.costid	
				m.price			= goods.price
				m.max_buy		= goods.max_buy	
				m.discount		= goods.discount
				m.ishot			= goods.ishot	
				m.isnew			= goods.isnew	
				m.position   	= goods.position
				m.limit			= goods.limit
				m.buylvmin		= goods.buylvmin
				m.buylvmax		= goods.buylvmax
				m.buystarmin	= goods.buystarmin
				m.label			= goods.label
				m.limitshow 	= goods.limitshow
				m.buyvipmin		= goods.buyvipmin
				m.showid		= goods.showid
			end
		end
	end
end

function ShopCache.updateShop(reader)
	local shop = reader.shop
	for i,v in ipairs(ShopCache.shopAllInfo) do
		if v.id == shop.id then
			v.configid	= shop.configid	
			v.reset_cost	= shop.reset_cost	
			v.reset_count = shop.reset_count
			v.reset_time	= shop.reset_time	
			v.nextfreetime = shop.nextfreetime
			v.freecount = shop.freecount
			v.goods = {}
			for k,good in ipairs(shop.goods) do
				local goodData = {}
				goodData.id			= good.id		
				goodData.configid	= good.configid
				goodData.num		= good.num
				goodData.buy_count	= good.buy_count	
				goodData.itemId		= good.itemId	
				goodData.costid		= good.costid
				goodData.price		= good.price
				goodData.max_buy	= good.max_buy	
				goodData.discount	= good.discount
				goodData.ishot		= good.ishot	
				goodData.isnew		= good.isnew	
				goodData.position   = good.position
				goodData.limit		= good.limit
				goodData.buylvmin	= good.buylvmin
				goodData.buylvmax	= good.buylvmax
				goodData.buystarmin	= good.buystarmin
				goodData.label		= good.label
				goodData.limitshow 	= good.limitshow
				goodData.buyvipmin	= good.buyvipmin
				goodData.showid		= good.showid
				table.insert(v.goods,goodData)
			end
			table.sort( v.goods, function (a,b)
				return a.position < b.position
			end )
		end
	end
end

function ShopCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_SHOP_INIT_RESP then
		ShopCache.initData(reader)
		-- printLog(reader)
	elseif msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
		if reader.returncode == 0 then
			ShopCache.updateGood(reader)
			if reader.award and #reader.award >0 then
				HistoryCache.checkAward(reader.award)
			end
		end
	elseif msgId == msg_pb.MSGID_SHOP_RENOVATE_RESP then
		ShopCache.updateShop(reader)
	elseif msgId == msg_pb.MSGID_SHOP_UPDATE_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(ShopCache.shopAllInfo) do
				if v.configid == reader.configid then
					v.freecount = reader.freecount
					v.nextfreetime = reader.nextfreetime
				end
			end
		end
	end
end

--免费刷新
function ShopCache.reddotShopFree()
	if not ShopCache.getShopData(1) then
		return false
	end
	return ShopCache.getShopData(1).freecount == g_tab("TAB_Shop",1,"u_Param")[1]
end

--每天上线提示一次
function ShopCache.reddotFirstLogin()
	local reddotalive = GameUserDefault.getString('UICity'..'_'..'Button_mall'..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[1]) ~= tonumber(os.date("%j",g_now_time()))
	if enters then
		return true
	end
end

function ShopCache.reddothunterShop()
	for i,v in ipairs(ShopCache.getShopData(40).goods) do
		local limitid = 0
		-- print('item.data.configid', item.data.configid)
		if g_tab('TAB_Goods', v.configid, 'GoodsLimitid') > 0 then
			limitid = g_tab('TAB_Goods', v.configid, 'GoodsLimitid')
			limitid = g_tab('TAB_GoodsLimit', limitid, 'u_TypeParameter')[1]
		end
		if limitid <= PlayerCache.htrialRecord.floor - 1 and v.buy_count < v.max_buy then
			return true
		end
	end
end

return ShopCache