local FavorCache = {}

function FavorCache.initData(reader)
	FavorCache.favour = {}
	FavorCache.charm = reader.charm
	FavorCache.charmlv = reader.charmlv
  -- printLog(reader)
	for i,v in ipairs(reader.favour) do
		local data = {}
		data.configid = v.configid
		data.favorability = v.favorability
		data.favorabilitylv = v.favorabilitylv
		data.getaward = v.getaward
    data.star = v.star
    data.Quality = g_tab("TAB_Hero",v.configid,"Quality")
    data.itemSend = {}
    for k,m in ipairs(v.itemSend) do
      local t = {}
      t.configid = m.configid
      t.num = m.num
      t.maxNum = m.maxNum
      table.insert(data.itemSend,t)
    end
		table.insert(FavorCache.favour,data)
	end	
end

function FavorCache.getHeroInfo(configid)
	for i,v in ipairs(FavorCache.favour) do
		if v.configid == configid then
			return v
		end
	end
end

function FavorCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_FAVOUR_LIST_RESP then
    	FavorCache.initData(reader)
    elseif msgId == msg_pb.MSGID_FAVOUR_SEND_PROP_RESP then
    	if reader.returncode == 0 then
  			local hero = FavorCache.getHeroInfo(reader.configid)
  			hero.favorability   = reader.favorability
  			FavorCache.charm          = reader.charm
  			if #reader.award > 0 then
  				-- g_award(reader)
  			end
        hero.itemSend = {}
        for i,m in ipairs(reader.itemSend) do
            local t = {}
            t.configid = m.configid
            t.num = m.num
            t.maxNum = m.maxNum
            table.insert(hero.itemSend,t)
        end
        
    	end
    elseif msgId == msg_pb.MSGID_FAVOUR_CHARM_UP_RESP then
    	if reader.returncode == 0 then
  			FavorCache.charm = reader.new.charm
  			FavorCache.charmlv = reader.new.charmlv
    	end
    elseif msgId == msg_pb.MSGID_FAVOUR_UP_RESP then
      if reader.returncode == 0 then
      	 local info = FavorCache.getHeroInfo(reader.newfavour.configid)
      	 info.favorability = reader.newfavour.favorability
    	   info.favorabilitylv = reader.newfavour.favorabilitylv
      end
    elseif msgId == msg_pb.MSGID_FAVOUR_GET_AWARD_RESP then
    	if reader.returncode == 0 then
    		local info = FavorCache.getHeroInfo(reader.configid)
    		g_award(reader)
    		info.getaward = reader.getaward
    	end

    end
end

function FavorCache.checkHavePush()

    if not FavorCache.favour then
      return 
    end

    local openLv =  g_tab("TAB_GlobleValue",10322,"Value")
    if g_player.lv < openLv then
    
     return
    end

    for i,v in ipairs(ItemCache.itemInfo) do
      if v.ItemType == 1200 and v.count > 0 then
        return true
      end
    end
    if FavorCache.canLevelUp() then
      return true
    end

    if FavorCache.allCanGetReward() then
      return true
    end

end


function FavorCache.canLevelUp()
  if not FavorCache.charm then
    return
  end
  if not FavorCache.charmlv then
    return
  end

  local nowProcess = FavorCache.charm
  local charm = g_tab("TAB_PlayerFavorLv",FavorCache.charmlv,"Charm")
  return nowProcess>= charm
end

function FavorCache.allCanGetReward()
  if not FavorCache.favour then
    return
  end
  for i,favorInfo in ipairs(FavorCache.favour) do
      for k,v in ipairs(g_tabSrc("TAB_HeroFavorLv")) do
        if favorInfo.favorabilitylv >= k and not g_isFinishByIndex(favorInfo.getaward,v.id)  and v.DropID ~= 0 then
          return true
        end
      end
  end
end

function FavorCache.canGetReward(configid)
  if not FavorCache.charm then
    return
  end
  if not FavorCache.charmlv then
    return
  end
  local favorInfo = FavorCache.getHeroInfo(configid)
  if not favorInfo then
    return
  end
  for i,v in ipairs(g_tabSrc("TAB_HeroFavorLv")) do
    if favorInfo.favorabilitylv >= i and not g_isFinishByIndex(favorInfo.getaward,v.id) and v.DropID ~= 0  then
      return true
    end
  end
end

return FavorCache