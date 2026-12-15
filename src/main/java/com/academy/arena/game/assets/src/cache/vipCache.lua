local vipCache = {}
vipCache.info = {}
function vipCache.initData(reader)
    vipCache.info = {}
    vipCache.info.vipExp = reader.vipexp
    vipCache.info.vipgiftlist = {}
    vipCache.info.weekgiftlist = {}
    for i,v in ipairs(reader.vipgiftlist) do
        local data = {}
        data.vipid = v.vipid
        data.status = v.status
        data.giftid = v.giftid
        data.award = {}
        for i_,v_ in ipairs(v.award) do
            local award = {}
            award.count = v_.num
            award.configid = v_.objid
            table.insert( data.award, award )
        end
        data.costlist = {}
        for i_,v_ in ipairs(v.costlist) do
            local costlist = {}
            costlist.count = v_.num
            costlist.configid = v_.objid
            table.insert( data.costlist, costlist )
        end
        table.insert( vipCache.info.vipgiftlist, data )
    end

    for i,v in ipairs(reader.weekgiftlist) do
        local data = {}
        data.vipid = v.vipid
        data.status = v.status
        data.giftid = v.giftid
        data.award = {}
        for i_,v_ in ipairs(v.award) do
            local award = {}
            award.count = v_.num
            award.configid = v_.objid
            table.insert( data.award, award )
        end
        data.costlist = {}
        for i_,v_ in ipairs(v.costlist) do
            local costlist = {}
            costlist.count = v_.num
            costlist.configid = v_.objid
            table.insert( data.costlist, costlist )
        end
        table.insert( vipCache.info.weekgiftlist, data )
    end
end

function vipCache.onMessage(msgId,reader )
    -- print("==============================================================111")

    if msgId == msg_pb.MSGID_RECHARGE_VIPGIFT_RESP then
        -- printLog(reader)
        if reader.returncode == 0 then
            
            vipCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_RECHARGE_GETVIPGIFT_RESP then
        if reader.returncode == 0 then
			if reader.gifttype == 0 then
				for i,v in ipairs(vipCache.info.vipgiftlist) do
					if v.vipid == reader.vipid then
						v.status = reader.status
					end
				end
			elseif reader.gifttype == 1 then
				for i,v in ipairs(vipCache.info.weekgiftlist) do
					if v.vipid == reader.vipid then
						v.status = reader.status
					end
				end
			end
		end    
    end
end

return vipCache