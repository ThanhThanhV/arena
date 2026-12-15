--
-- Author: lxx
--充值
-- Date: 2019-06-04 15:37:34
--[[
	enum GiftLimit
	{
		GL_Day = 1,
		GL_Week = 2,
		GL_Mon = 3,
		GL_Forever = 4,
	};

	终身限购
周限购
日限购
月限购
限时礼包

	----
  GC_Rmb = 1,
  GC_Diamond = 2,
  GC_Gold = 3


CE_ChargeShow,  //充值面板显示 
			CE_Charge, //充值面板不显示
			CE_980,     //980礼包
			CE_Investment, //投资计划

]]


local RechargeCache = {}
RechargeCache.rechargelist = {}
RechargeCache.cardlist = {}
RechargeCache.giftlist = {}
RechargeCache.openGiftList = {}
RechargeCache.storeTypeList = {}
RechargeCache.vipgiftlist = {}
RechargeCache.vipweekgiftlist = {}
RechargeCache.fastSpace = false
RechargeCache.chaosVip = false
RechargeCache.risksVip = false
RechargeCache.risksVip1 = false
RechargeCache.RECHANGE_6 = 6
RechargeCache.bargaingift = {}

RechargeCache.RECHANGE_6_NEW = {}

function RechargeCache.initData(reader)
	RechargeCache.rechargelist = {}
	for i,v in ipairs(reader.rechargelist) do
		local data = {}
	    data.product      = v.product -- 商品id
	    data.price =  tonumber(v.price)
	    data.diamond      = v.diamond
	    data.rechargecount= v.rechargecount
	    data.rechargetype = v.rechargetype
	    data.icon          = v.icon
		data.title         = g_str_i188n(v.title)
		data.describe      = g_str_i188n(v.describe)
		data.currency      = v.currency
		data.isdouble = v.isdouble
		data.rechargeproduct = v.rechargeproduct -- anzhuo 档位
		data.commodityid     = v.commodityid--ios 档位
		data.activityid		= v.activityid
		data.cashcoupon = v.cashcoupon
		-- printLog(v)
	    table.insert(RechargeCache.rechargelist, data)
		
	end

	RechargeCache.cardlist = {}
	for i,v in ipairs(reader.cardlist) do
		local data = {}
        data.product      = v.product
	    data.price =  tonumber(v.price)
	    data.card         = v.card
	    data.expiretime   = v.expiretime
	    data.keepime      = v.keepime
	    data.icon      = v.icon
	    data.title      = g_str_i188n(v.title)
	    data.describe      = g_str_i188n(v.describe)
	    data.currency      = v.currency
		data.rechargeproduct = v.rechargeproduct -- anzhuo 档位
		data.commodityid     = v.commodityid--ios 档位
		data.addexp = v.addexp
	    table.insert(RechargeCache.cardlist, data)
	    data.rewardlist = {}
	    for _,_reward in ipairs(v.rewardlist) do
	    	table.insert(data.rewardlist, {goodsId = _reward.objid, goodsNum = _reward.num})
	    end

	end

	RechargeCache.giftlist = {}
	RechargeCache.fastSpace = false
	RechargeCache.chaosVip = false
	RechargeCache.risksVip = false
	RechargeCache.risksVip1 = false
	RechargeCache.dueldisk = false

	for i,v in ipairs(reader.giftlist) do
		local data = {}
	    data.product         = v.product
	    data.costtype        = v.costtype
	    data.costnum =  tonumber(v.costnum)
	    data.giftid          =v.giftid
	    data.buycount        =v.buycount
	    data.buymax          =v.buymax
	    data.surplustime     =v.surplustime
	    data.gifttype = v.gifttype
	    data.icon      = v.icon
	    data.title      = g_str_i188n(v.title)
	    data.describe      = g_str_i188n(v.describe)
	    data.currency      = v.currency
		data.rechargeproduct = v.rechargeproduct -- anzhuo 档位
		data.commodityid     = v.commodityid--ios 档位
		data.activityid		= v.activityid
		data.lv = v.lv
		data.viplv = v.viplv
		data.needvip = v.needvip
		data.poptitle = v.poptitle
		data.cashcoupon = v.cashcoupon
		
		data.award = {}
		if data.giftid == 22001 and data.buycount >0 then
			RechargeCache.fastSpace = true
		end
		if data.giftid == 22002 and data.buycount >0 then
			RechargeCache.dueldisk = true
		end
		if data.giftid == 22002 then
            if not DueldiskCache.initprivilegeopen then
                if data.buycount >0 then
                    DueldiskCache.initprivilegeopen = 2
                else
                    DueldiskCache.initprivilegeopen = 1
                end
            else
                if DueldiskCache.initprivilegeopen == 1 and data.buycount >0 then
                    DueldiskCache.initprivilegeopen = 2
                    DueldiskCache.privilegeopen = true
                end
            end
        end
		if data.giftid == 22003 and data.buycount > 0 then
			RechargeCache.chaosVip = true
		end
		if data.giftid == 22004 and data.buycount > 0  then
			RechargeCache.risksVip = true
		end
		if data.giftid == 22005 and data.buycount > 0  then
			RechargeCache.risksVip1 = true
		end
	    for _,aw in ipairs(v.award) do
	    	local goods = {}
	    	goods.objid = aw.objid
	    	goods.num = aw.num
	    	table.insert(data.award, goods)
	    end
	    data.rechargetype = v.rechargetype
		
	    table.insert(RechargeCache.giftlist, data)
	end

end

function RechargeCache.initGiftData( reader)
	RechargeCache.openGiftList = {}
	for i,v in ipairs(reader.giftlist) do
		local data = RechargeCache.initGift(v)
	    RechargeCache.openGiftList[data.rechargetype] = RechargeCache.openGiftList[data.rechargetype] or {}
	    table.insert(RechargeCache.openGiftList[data.rechargetype], data)
	end
end

function RechargeCache.getRechargeDataByChargeid(activityid)
    for k,m in ipairs(RechargeCache.rechargelist) do
        if m.activityid == activityid then
            return m
        end
    end
    for k,m in ipairs(RechargeCache.giftlist) do
        if m.activityid == activityid then
        	m.price = m.costnum
            return m
        end
    end
end

function RechargeCache.getPaydatabyrecharId(recharId)
	for k,m in ipairs(RechargeCache.rechargelist) do
        if m.product == recharId then
            return m
        end
    end
    for k,m in ipairs(RechargeCache.giftlist) do
        if m.product == recharId then
        	m.price = m.costnum
            return m
        end
    end

end

function RechargeCache.getGuildRedPack()
	local datas = {}
	local types = {32,33,34}
	for i,v in ipairs(RechargeCache.giftlist) do
		-- print('___________table.indexof(types,v.rechargetype)____________', v.rechargetype)
		if table.indexof(types,v.rechargetype) then
			table.insert(datas,v)
		end
	end

	table.sort( datas, function (a,b)
		return a.rechargetype < b.rechargetype
	end)
	return datas
end

function RechargeCache.getPaydataPack(_index)
	for i,v in ipairs(RechargeCache.rechargelist) do
		if _index == v.rechargetype then
			return v,1
		end
	end

	for i,v in ipairs(RechargeCache.giftlist) do
		if _index == v.rechargetype then
			return v,2
		end
	end
end

function RechargeCache.getActivatePack()
	local datas = {}
	local types = {8,9}
	for i,v in ipairs(RechargeCache.rechargelist) do
		if table.indexof(types,v.rechargetype) then
			table.insert(datas,v)
		end
	end

	table.sort( datas, function (a,b)
		return a.rechargetype < b.rechargetype
	end)
	return datas
end

function RechargeCache.initGift(v)
	local data = {}
    data.product         = v.product
    data.costtype        = v.costtype
    data.costnum =  tonumber(v.costnum )
    data.giftid          =v.giftid
    data.buycount        =v.buycount
    data.buymax          =v.buymax
    data.surplustime     =v.surplustime
    data.gifttype = v.gifttype
    data.icon      = v.icon
    data.title      = v.title
    data.describe      = v.describe
    data.currency      = v.currency
    data.popid      = v.popid
    data.award = {}
	data.rechargeproduct = v.rechargeproduct -- anzhuo 档位
	data.commodityid     = v.commodityid--ios 档位
	data.lv = v.lv
	data.poptitle = v.poptitle
    for _,aw in ipairs(v.award) do
    	local goods = {}
    	goods.objid = aw.objid
    	goods.num = aw.num
    	table.insert(data.award, goods)
    end
    data.rechargetype = v.rechargetype
    return data
end

function RechargeCache.getOpenTypeByType( _type )
	return RechargeCache.openGiftList[_type] or {}
end

function RechargeCache.getLvPack()
	local datas = {}

	

	local sellFinish = {}
	local noFinish = {}
	local canReward = {}
	table.sort( RechargeCache.giftlist, function (a,b)
		return a.lv < b.lv
	end )
	for i,v in ipairs(RechargeCache.giftlist) do
		if g_server_time >= v.surplustime and v.surplustime ~= 0 and v.commodityid ~= "" then
		else
			if v.lv > 0 then
				if g_player.lv >= v.lv and v.buycount < v.buymax and v.commodityid == "" then
					table.insert(canReward,v)
				elseif v.buycount >= v.buymax then
					table.insert(sellFinish,v)
				else
					table.insert(noFinish,v)
				end
			end
		end
	end
	for i,v in ipairs(canReward) do
		table.insert(datas,v)
	end	

	for i,v in ipairs(noFinish) do
		table.insert(datas,v)
	end	
	
	for i,v in ipairs(sellFinish) do
		table.insert(datas,v)
	end


	return datas
end

function RechargeCache.getDataById(id)
	for i,v in ipairs(RechargeCache.rechargelist) do
		if v.product == id then
			return v
		end
	end
end

function RechargeCache.getOpenInfoByType( _type )
	for i,v in ipairs(g_tabSrc("TAB_GiftPop")) do
		if _type == v.RechargeType then
			return v
		end
	end
	assert(false,"找不到TAB_GiftPop  id:::".._type)
end

--普通卡
function RechargeCache.getSilverCardTime()
	local cardlist = RechargeCache.cardlist or {}
	for i,v in ipairs(cardlist) do
		if v.card == 2 then
			return v.expiretime
		end
	end
	return 0
end

--终身卡
function RechargeCache.getGoldCardTime()
	local cardlist = RechargeCache.cardlist or {}
	for i,v in ipairs(cardlist) do
		if v.card == 4 then
			return v.expiretime
		end
	end
	return 0
end


function RechargeCache.getShopList()
	local list = {}
	for i,v in ipairs(RechargeCache.rechargelist) do
		if v.rechargetype == 0 then
			table.insert(list, v)
		end
	end

	return list
end

function RechargeCache.get980List()
	for i,v in ipairs(RechargeCache.rechargelist) do
		if v.rechargetype == 2 then
			return v
		end
	end
end

function RechargeCache.getRecharByType(_type)
	for i,v in ipairs(RechargeCache.rechargelist) do
		if v.rechargetype == _type then
			return v
		end
	end
end

function RechargeCache.pushStoreData(_type, giftlist)
	-- dump(giftlist)
	if RechargeCache.openGiftList[RechargeCache.RECHANGE_6] and #RechargeCache.openGiftList[RechargeCache.RECHANGE_6] > 0 then
		RechargeCache.storeTypeList = giftlist
		g_scheduleNodeAction(g_manager , RechargeCache.pushGift, 1.0, true, 1000123)
		RechargeCache.pushGift()
		
	end
	if _type == RechargeCache.RECHANGE_6 then
		table.insert(RechargeCache.RECHANGE_6_NEW, {})
		PushManager.push()
	end
end

function RechargeCache.pushGift()
	if g_is_ios_check then
        return
    end

	if g_manager:find('UIGuildTask') then
		return
	end

	for i,v in ipairs(g_tabSrc('TAB_FightGround')) do
		if g_manager:findMore("UILine", v.id) then
		    return
		end
	end

	if g_manager:find('UIActivityLimit') then
		g_manager:stopActionByTag(1000123)
		return
	end

	if g_manager:find('UIGuildTask') then
		return
	end

	if g_manager:find('UIMagicShow') then
		return
	end

	-- if g_manager:find('UICall') then
	-- 	return
	-- end

	RechargeCache.showGiftpakNow()
end

function RechargeCache.showGiftpakNow()
	if RechargeCache.storeTypeList and #RechargeCache.storeTypeList > 0 then
		local describe = g_str_i188n(RechargeCache.storeTypeList[1].describe)
		local popid = RechargeCache.storeTypeList[1].popid
		local GiftPop = g_tab('TAB_GiftPop', popid)
		table.remove(RechargeCache.storeTypeList, 1)
		if GiftPop.GiftBg == 2 then
		-- g_openDlgWithName("UISureAgain"):setData(describe, function()
			g_manager:stopActionByTag(1000123)
			if GiftPop.Type == 8 then
				g_closeDlgWithName('UITreasureFete')
				g_closeDlgWithName('UIReward')
				g_closeDlgWithName('UITreasureFeteReward')
			end
			g_openDlgWithName("UIActivityLimit", DlgManager._window, {popid = popid})
		-- end, nil, nil, nil, function()
		-- 	g_manager:stopActionByTag(1000123)
		-- end)
		else
			g_openDlgWithName("UISureAgain"):setData(describe, function()
				g_manager:stopActionByTag(1000123)
				if GiftPop.Type == 8 then
					g_closeDlgWithName('UITreasureFete')
					g_closeDlgWithName('UIReward')
					g_closeDlgWithName('UITreasureFeteReward')
				end
				g_openDlgWithName("UIActivityLimit", DlgManager._window, {popid = popid})
			end, nil, nil, nil, function()
				g_manager:stopActionByTag(1000123)
			end)
		end
	end
end


function RechargeCache.delLimitGiftPack(_type)
	RechargeCache.openGiftList[_type] = nil
end

function RechargeCache.initVIPGiftData( reader )
	RechargeCache.vipgiftlist = {}
	RechargeCache.vipweekgiftlist = {}

	for i,v in ipairs(reader.vipgiftlist) do
		local data = {}
		data.vipid = v.vipid
	    data.status = v.status
	    data.giftid = v.giftid
	    data.award  ={}
	    for _,reward in ipairs(v.award) do
	    	local _t = {}
    		_t.objid       = reward.objid
		    _t.num         = reward.num
		    table.insert(data.award, _t)
	    end

	    data.costlist  ={}
	    for _,reward in ipairs(v.costlist) do
	    	local _t = {}
    		_t.objid       = reward.objid
		    _t.num         = reward.num
		    table.insert(data.costlist, _t)
	    end
	    table.insert(RechargeCache.vipgiftlist, data)
	end

	for i,v in ipairs(reader.weekgiftlist) do
		local data = {}
		data.vipid = v.vipid
	    data.status = v.status
	    data.giftid = v.giftid
	    data.award  ={}
	    for _,reward in ipairs(v.award) do
	    	local _t = {}
    		_t.objid       = reward.objid
		    _t.num         = reward.num
		    table.insert(data.award, _t)
	    end

	    data.costlist  ={}
	    for _,reward in ipairs(v.costlist) do
	    	local _t = {}
    		_t.objid       = reward.objid
		    _t.num         = reward.num
		    table.insert(data.costlist, _t)
	    end

	    table.insert(RechargeCache.vipweekgiftlist, data)
	end

end


function RechargeCache.getRewardsByVipLevel(level)
	for i,v in ipairs(RechargeCache.vipgiftlist) do
		if v.vipid == level then
			return v.award
		end
	end

end


function RechargeCache.getRewardsByCard(id)
	for i,v in ipairs(RechargeCache.cardlist) do
		if v.card == id then
			return v.rewardlist
		end
	end

end

function RechargeCache.onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RECHARGE_GETRECHARGELIST_RESP then  
		RechargeCache.initData(reader)
	elseif msgid == msg_pb.MSGID_RECHARGE_LIMITGIFTPACK_RESP then
		if reader.returncode == 0 then
			RechargeCache.initGiftData(reader)
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_UPDATE_LIMITGIFTPACK_RESP then
		print("+++++++++++++++++++")
			-- printLog(reader)
			print("+++++++++++++++++++")
		if reader.optype == 0 then  --del
			if reader.rechargetype == 6 or reader.rechargetype == 7 then  --活动礼包改变状态
				if RechargeCache.openGiftList and RechargeCache.openGiftList[reader.rechargetype] then
					for i,v in ipairs(RechargeCache.openGiftList[reader.rechargetype]) do
						if v.giftid == reader.giftid then
							RechargeCache.openGiftList[reader.rechargetype][i].buycount = RechargeCache.openGiftList[reader.rechargetype][i].buycount + 1
							if RechargeCache.openGiftList[reader.rechargetype][i].buycount == RechargeCache.openGiftList[reader.rechargetype][i].buymax then
								table.remove(RechargeCache.openGiftList[reader.rechargetype], i)
								if #RechargeCache.openGiftList[reader.rechargetype] == 0 then
									RechargeCache.openGiftList[reader.rechargetype] = nil
								end
							end
							break
						end
					end
				end
			else--限购礼包直接删掉
				RechargeCache.openGiftList[reader.rechargetype] =RechargeCache.openGiftList[reader.rechargetype] or {}
				for i,v in ipairs(RechargeCache.openGiftList[reader.rechargetype]) do
					if v.giftid == reader.giftid then
						table.remove(RechargeCache.openGiftList[reader.rechargetype], i)
						if #RechargeCache.openGiftList[reader.rechargetype] == 0 then
							RechargeCache.openGiftList[reader.rechargetype] = nil
						end
						break
					end
				end

			end
			if g_manager:find('UICityActivity') then
				g_manager:find('UICityActivity'):drawEventsAct()
			end
		else
			--add
			for i,v in ipairs(reader.giftlist) do
				local data = RechargeCache.initGift(v)
				RechargeCache.openGiftList[reader.rechargetype] = RechargeCache.openGiftList[reader.rechargetype] or {}
				table.insert(RechargeCache.openGiftList[reader.rechargetype], data)
			end
			if g_manager:find('UICityActivity') then
				g_manager:find('UICityActivity'):drawEventsAct()
			end
			--添加一个弹出礼包
			RechargeCache.pushStoreData(reader.rechargetype, reader.giftlist)
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_VIPGIFT_RESP then
		if reader.returncode == 0 then
			RechargeCache.initVIPGiftData( reader )
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_GETVIPGIFT_RESP then
		if reader.returncode == 0 then
			-- printLog(reader)
			if reader.gifttype == 0 then
				for i,v in ipairs(RechargeCache.vipgiftlist) do
					if v.vipid == reader.vipid then
						RechargeCache.vipgiftlist[i].status = reader.status
					end
				end
			elseif reader.gifttype == 1 then
				for i,v in ipairs(RechargeCache.vipweekgiftlist) do
					if v.vipid == reader.vipid then
						RechargeCache.vipweekgiftlist[i].status = reader.status
					end
				end
			end
			HistoryCache.checkAward(reader.award)
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_BARGAINGIFT_RESP and reader.returncode == 0 then
		RechargeCache.bargaingift = {}
		for i,v in ipairs(reader.list) do
			local gift = {}
			gift.type = v.type
			gift.curlevel = v.curlevel
			table.insert(RechargeCache.bargaingift, gift)
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_BUYBARGAINGIFT_RESP and reader.returncode == 0 then
		for i,v in ipairs(RechargeCache.bargaingift) do
			if v.type == reader.type then
				v.curlevel = reader.curlevel
				break
			end
		end
		PushManager.push()
	elseif msgid == msg_pb.MSGID_RECHARGE_BUY_RESP and reader.returncode == 0 then
		if (FAXINGNAME == "kaibu2" or FAXINGNAME == "kaibu3" or FAXINGNAME == "kaibu4" or FAXINGNAME == "kaibu6") and sdk_PaymentStatistics and reader.configid and reader.configid > 0 then
			sdk_PaymentStatistics(reader)
		end
	end

end

function RechargeCache.reddotPrivilegeGift()

	for i,v in ipairs(RechargeCache.giftlist) do
		if v.rechargetype == 4 and v.costtype == 2 then
			if g_player.vipLv >= v.viplv and v.buycount == 0 and ItemCache.getItemCount(8002) >= v.costnum then
				return true
			end
		end
	end
end

-- function RechargeCache.reddotPrivilegeGiftbtn()
-- 	for i,v in ipairs(RechargeCache.giftlist) do
-- 		if v.rechargetype == 4 and v.costtype == 2 then
-- 			if g_player.vipLv >= v.viplv and v.buycount == 0 and ItemCache.getItemCount(8002) >= v.costnum then
-- 				return true
-- 			end
-- 		end
-- 	end
-- end
function RechargeCache.reddotBargaingift()
	for i,v in ipairs(RechargeCache.bargaingift) do
		if RechargeCache.reddotBargainType(1, v.type) then
			return true
		end
	end
end

function RechargeCache.reddotBargainType(pushtype, Type)
	
	for i,v in ipairs(RechargeCache.bargaingift) do
		if v.type == Type then
			for i,g in ipairs(g_tabSrc('TAB_ExtraGift')) do
				if g.Type == Type and g.Level == v.curlevel then
					if g.Discount == 0 then
						return true
					end
					break
				end
			end
			break
		end
	end
end

function RechargeCache.vipRedDot()
	if not vipCache or not vipCache.info or not vipCache.info.vipgiftlist then
		return
	end
	local vipData = {}
	for i,v in ipairs(vipCache.info.vipgiftlist) do
		if v.vipid == g_getPlayerVipLevel() then
			vipData = v
			break
		end
	end
    local vipgiftlist = vipData
    if g_player.vipcardlow ~= 0 and os.time() <= g_player.vipcardlow and vipgiftlist.status == 0  then
        return true
    end

    return false
end

function RechargeCache.reddotLimitgift()
	return #RechargeCache.RECHANGE_6_NEW > 0
end

return RechargeCache

