local SkeletonCache = {}

SkeletonCache.cacheType = 2
SkeletonCache.caches 	= {}
SkeletonCache.ctypes 	= {}

function SkeletonCache:startCache(msgid)
	-- if device.platform == "ios" then
	-- 	return
	-- end
	if true then -- 因为小包 资源肯定是不全的。所以不做预先缓存了
		return 
	end
	if not GameUserDefault.isHighPic then
		return
	end
	if true and not SkeletonCache.ctypes[msgid] and msgid == msg_pb.MSGID_LINEUP_LIST_RESP then  --阵型英雄
		for k,v in pairs(g_player.lineups) do
			for _i,_v in ipairs(v) do
				if _v.lineuptype == 1 then
					local heroid = table.clone(_v.heroid)
					table.insert(heroid, _v.relieferid)
					for k_,v_ in pairs(heroid) do
						if v_ > 0 then
							local heroData = HeroCache.getHeroInfo(v_)
							local shapesid = Hero:getResId(false, heroData.configid,heroData.star,heroData.skinid)
							local fileTitle = "sanim"	
							local path = fileTitle.."/"..fileTitle .."_".. shapesid
							if not table.indexof(SkeletonCache.caches, path) then
								table.insert(SkeletonCache.caches, path)
								g_isFileExist(path..".atlas")
								g_isFileExist(path..".png")
								g_isFileExist(path..".json")
								if not g_isFileExist(path..".atlas") then
									g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
								else
									if GAME_NAME == "xiyou" then
										local effect = GameEffect.createEffect(nil,0,shapesid)
										effect = nil
									else
										if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
											sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
										end
									end
									
									
								end
							end
						end
					end
				end
			end
		end
	end
	if false and not SkeletonCache.ctypes[msgid] and msgid == msg_pb.MSGID_HERO_BAG_RESP then --精灵背包
		for k,v in pairs(HeroCache.heroInfo) do
			local shapesid = Hero:getResId(false, v.configid,v.star)
			local fileTitle = "sbody"	
			local path = fileTitle.."/"..fileTitle .."_".. shapesid
			if not table.indexof(SkeletonCache.caches, path) then
				table.insert(SkeletonCache.caches, path)
				g_isFileExist(path..".atlas")
				g_isFileExist(path..".png")
				g_isFileExist(path..".json")
				if not g_isFileExist(path..".atlas") then
					g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
				else
					if GAME_NAME == "xiyou" then
						local effect = GameEffect.createEffect(nil,0,shapesid)
						effect = nil
					else
						if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
							sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
						end
					end
					
				end
			end
		end
	end
	if false and not SkeletonCache.ctypes[msgid] and msgid == msg_pb.MSGID_LINEUP_LIST_RESP then --升星表
		local index = 0
		for k,v in pairs(g_tabSrc('TAB_StarModel')) do
			local shapesid = v.RoleShapesID
			local fileTitle = "sbody"	
			local path = fileTitle.."/"..fileTitle .."_".. shapesid
			if not table.indexof(SkeletonCache.caches, path) then
				table.insert(SkeletonCache.caches, path)
				g_isFileExist(path..".atlas")
				g_isFileExist(path..".png")
				g_isFileExist(path..".json")
				index = index + 1
				if not g_isFileExist(path..".atlas") then
					g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
				else
					if GAME_NAME == "xiyou" then
						local effect = GameEffect.createEffect(nil,0,shapesid)
						effect = nil
					else
						g_scheduleNodeAction(g_manager, function()
							if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
								sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
						 	end
						end, 0.02 * index)
					end
					
					
				end
			end
		end
		local index = 0
		for k,v in pairs(g_tabSrc('TAB_StarModel')) do
			local shapesid = v.RoleShapesID
			local fileTitle = "sanim"	
			local path = fileTitle.."/"..fileTitle .."_".. shapesid
			if not table.indexof(SkeletonCache.caches, path) then
				table.insert(SkeletonCache.caches, path)
				g_isFileExist(path..".atlas")
				g_isFileExist(path..".png")
				g_isFileExist(path..".json")
				index = index + 1
				if not g_isFileExist(path..".atlas") then
					g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
				else
					if GAME_NAME == "xiyou" then
						local effect = GameEffect.createEffect(nil,0,shapesid)
						effect = nil
					else
						g_scheduleNodeAction(g_manager, function()
							if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
								sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
						 	end
						end, 0.02 * index)
					end
					
					
				end
			end
		end
	end
	if false and not SkeletonCache.ctypes[msgid] and msgid == msg_pb.MSGID_LINEUP_LIST_RESP then --Monster
		for k,v in pairs(g_tabSrc('TAB_Monster')) do
			local shapesid = v.RoleShapesID
			local fileTitle = "sbody"	
			local path = fileTitle.."/"..fileTitle .."_".. shapesid
			if not table.indexof(SkeletonCache.caches, path) then
				table.insert(SkeletonCache.caches, path)
				g_isFileExist(path..".atlas")
				g_isFileExist(path..".png")
				g_isFileExist(path..".json")
				if not g_isFileExist(path..".atlas") then
					g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
				else
					
					if GAME_NAME == "xiyou" then
						local effect = GameEffect.createEffect(nil,0,shapesid)
						effect = nil
					else
						if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
							sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
						end
					end
				end
			end
		end
	end
	SkeletonCache.ctypes[msgid] = true
end

function SkeletonCache:getCachebyShapesID(shapesid, fileTitle)
	if GAME_NAME == "xiyou" then
		return GameEffect.createEffect(nil,3,shapesid)
	else
		
		fileTitle = fileTitle or 'sanim'
		local path = fileTitle.."/"..fileTitle .."_".. shapesid
		if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
			sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
		end
		return sp.SkeletonAnimation:createFromCache(fileTitle .."_".. shapesid)
	end
end

function SkeletonCache:cacheShapes(shapesid, fileTitle)
	if GAME_NAME == "xiyou" then
		local effect = GameEffect.createEffect(nil,3,shapesid)
		effect = nil
	else
		fileTitle = fileTitle or 'sanim'
		if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid) then
			local path = fileTitle.."/"..fileTitle .."_".. shapesid
			g_isFileExist(path..".atlas")
			g_isFileExist(path..".png")
			g_isFileExist(path..".json")
			if not g_isFileExist(path..".atlas") then
				g_print('[SkeletonCache]', debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..shapesid)
			else
				sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. shapesid, path..".json", path..".atlas", 1)
			end
		end
	end
	
end

function SkeletonCache:iscached(shapesid, fileTitle)
	if GAME_NAME == "xiyou" then
		fileTitle = fileTitle or 'sanim'
		return GameEffect.createEffect(nil,3,shapesid)
	else
		if SkeletonCache.cacheType == 'off' then 
			return true 
		end
		fileTitle = fileTitle or 'sanim'
		return sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. shapesid)
	end
	
end

return SkeletonCache
