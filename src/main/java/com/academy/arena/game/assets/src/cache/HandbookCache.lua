local HandbookCache = {}
HandbookCache.bookinfo = {}

function HandbookCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_HANDBOOK_RESP and reader.returncode == 0 then
		HandbookCache.initData(reader)
	end
end

function HandbookCache.initData(reader)
	HandbookCache.bookinfo = {}
	for i,v in ipairs(reader.handlist) do
		--print(i, v)
		table.insert(HandbookCache.bookinfo, HandbookCache.newData(v))
	end
end	

function HandbookCache.checkHeroIsHave( heroid )
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == heroid then
			return true
		end	
	end
end

function HandbookCache.newData(v)
	local data = HandbookCache.getBookinfoByid(v.configid) or {}
	data.configid = v.configid
	data.star = v.star
	data.getreward = v.getreward
	return data
end

function HandbookCache.getBookinfoByid(id)
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == id then
			return v
		end
	end
	return nil
end

function HandbookCache.setBookinfoByid(id, data)
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == id then
			v = data
			break
		end
	end
end

function HandbookCache.getBookvalueByKV(id,val)
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == id then
			return v[val]
		end
	end
	return nil
end

function HandbookCache.setBookvalueByKV(id,val,data)
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == id then
			for i_,v_ in pairs(v) do
				if i_ == val then
					v[val] = data
					return
				end
			end
		end
	end
end


--图鉴红点
function HandbookCache.reddotHandbook()
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.getreward == 0 then
			return true
		end
	end

	-- if FavorCache.checkHavePush() then
	-- 	return true
	-- end
end

function HandbookCache.reddotHandbookRace(pushType, race)
	for i,v in ipairs(HandbookCache.bookinfo) do
		if (g_tab("TAB_Hero", v.configid, 'HeroRace') == race or race == 6) and v.getreward == 0 then
			return true
		end
	end
end

function HandbookCache.reddotHandbookHero(pushType, args)
	local configid = args.HeroId
	local star = args.Star
	local booksin = {}
	for i,v in ipairs(HandbookCache.bookinfo) do
		if v.configid == configid then
			if v.getreward == 0 then
				table.insert(booksin, v)
			end
		end
	end
	if #booksin > 0 then
		local starsin = {}
		for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
			if v.HeroId == args.HeroId and (v.HandbookDisplay == 1 or v.HandbookDisplay == 2) then
				table.insert(starsin, v)
			end
		end
		table.sort(starsin, function(a, b)
			if a.Star ~= b.Star then
				return a.Star > b.Star
			end
		end)
		-- dump(starsin)
		return #starsin > 0 and star == starsin[1].Star
	end
end

return HandbookCache