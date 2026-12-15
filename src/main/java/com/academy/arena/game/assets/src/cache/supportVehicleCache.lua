local supportVehicleCache = {}
supportVehicleCache.info = {}
supportVehicleCache.isReformSec = true
supportVehicleCache.info.streng_level = 0
supportVehicleCache.info.reform_level = 0
supportVehicleCache.info.reform_luck = 0
function supportVehicleCache.init( reader )
	printLog(reader.supportvehicle)
	print(reader.supportvehicle.streng_level)
	supportVehicleCache.info.streng_level = reader.supportvehicle.streng_level
	supportVehicleCache.info.reform_level = reader.supportvehicle.reform_level
	supportVehicleCache.info.reform_luck = reader.supportvehicle.reform_luck

	dump(supportVehicleCache.info)
end

function supportVehicleCache.getSupportVehicleReformLv(lv)
	for i,v in ipairs(g_tabSrc("TAB_SupportReform")) do
		if v.Lv == lv then
			return v
		end	
	end

	return nil
end

function supportVehicleCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_SUPPORTVEHICLE_INFO_RESP and reader.returncode == 0 then
		supportVehicleCache.init( reader )
	elseif msgid == msg_pb.MSGID_SUPPORTVEHICLE_STRENG_RESP	 and reader.returncode == 0 then
		supportVehicleCache.init( reader )
	elseif 	msgid == msg_pb.MSGID_SUPPORTVEHICLE_REFORM_RESP	 and reader.returncode == 0 then
		-- if supportVehicleCache.info.reform_level ~= reader.supportvehicle.reform_level then
		-- 	supportVehicleCache.isReformSec = true
		-- else
			supportVehicleCache.isReformSec = reader.issuccess
		-- end		

		supportVehicleCache.init( reader )
	end	
end

function supportVehicleCache.roddetMecha( ... )
	if supportVehicleCache.roddetReform() then
		return true
	end	
	if supportVehicleCache.roddetSterng() then
		return true
	end	
end

function supportVehicleCache.roddetReform()
	local lv = 	supportVehicleCache.info.reform_level
	local data = supportVehicleCache.getSupportVehicleReformLv(lv)
	-- dump(data)
	-- print(debug.traceback())
	if not data or not next(data) or  not next(data.u_Consume) then
		return false
	end	
	if supportVehicleCache.info.streng_level < data.UpgradeLv then
		return false
	end	
	for i,v in ipairs(data.u_Consume) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			return false
		end	
	end

	return true
end

function supportVehicleCache.roddetSterng()
	local lv = supportVehicleCache.info.streng_level
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_SupportUpgrade")) do
		if lv == v.Lv then
			data = v
		end	
	end
	if not data or not next(data) or  not next(data.u_Consume) then
		return false
	end
	for i,v in ipairs(data.u_Consume) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			return false
		end	
	end

	return true
end

return supportVehicleCache