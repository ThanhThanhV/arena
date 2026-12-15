local SdkManager = class("SdkManager")


function sdk_copy(info)
    print("------------------copyText-"..info)
    if FAXINGNAME == "obt" then
    	luaoc.callStaticMethod("AppController", "pybtote", {dof = info})
    else
	    luaoc.callStaticMethod("AppController", "copyText", {info = info})
	end
end


function gameLoginBack(info)
	print("------------sdk_UserLoginResult",info,g_sdkChannelId)
	local infos = string.split(info,",")
	g_sdkAppId = infos[1]
	g_sdkChannelId = infos[2]
	g_sdkUserId = infos[3]
	g_sdkTokenId = infos[4]
	g_sdkNickName = infos[5]
	g_sdkThirdPlatName = infos[6]
	g_sdkThirdPlatUserId = infos[7]
	dump(infos)
	if g_sdkChannelId == "" then
		g_sdkChannelId = 0
	end
    -- user.getUserId();
    -- user.getToken();
    -- user.getDisplayName();//昵称
    -- user.getThirdPlatformName();//第三方平台名字
    -- user.getThirdPlatformUserId();//第三方平台id
    --validationRole
    --validationRoleIOS
 	local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRoleIOS?app_id=%s&channel_id=%s&login_token=%s"

	local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkTokenId)
		g_requestHttpServer(url,function ( returnType, response)
			print("==returnType=",returnType,response)
	    	if string.find(response,"success") then
	    		g_sdkUserId = string.split(response,",")[2]
	    		if NetWorkManager.isConnected() then
	    			if g_manager:find("UILoginMain") then
	    				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	    			end
	    		else
	    			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	    		end

	    	else
	    		 print("后台失败")
	    	end   
	end,false,"POST")


	-- if g_is_ios_check then
 --    	if NetWorkManager.isConnected() then
	-- 		if g_manager:find("UILoginMain") then
	-- 			g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	-- 		end
	-- 	else
	-- 		NetWorkManager.connect(CONNECT_IP_ADDRESS)
	-- 	end
 --    else
	--     local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRoleIOS?app_id=%s&channel_id=%s&login_token=%s"

	--     local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkTokenId,infos[8])
	--     GameHttp:create(url, nil, function(returnType, response)
	--     	if string.find(response,"success") then
	--     		g_sdkUserId = string.split(response,",")[2]
	--     		if NetWorkManager.isConnected() then
	--     			if g_manager:find("UILoginMain") then
	--     				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	--     			end
	--     		else
	--     			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	--     		end

	--     	else
	--     		 print("后台失败")
	--     	end    	
	--     end)
	-- end
end

-- 完成新手引导
function finishBoot()
	if FAXINGNAME == "xmt2" then
		luaoc.callStaticMethod("AppController", "svfpb")
	end
end


function eglrpe(info)
	print("------------sdk_UserLoginResult",info)
	local infos = string.split(info,",")
	g_sdkAppId = infos[1]
	g_sdkChannelId = infos[2]
	g_sdkUserId = infos[3]
	g_sdkTokenId = infos[4]
	g_sdkNickName = infos[5]
	g_sdkThirdPlatName = infos[6]
	g_sdkThirdPlatUserId = infos[7]
	if g_sdkChannelId == "" then
		g_sdkChannelId = 0
	end

	dump(infos)
    -- user.getUserId();
    -- user.getToken();
    -- user.getDisplayName();//昵称
    -- user.getThirdPlatformName();//第三方平台名字
    -- user.getThirdPlatformUserId();//第三方平台id

    if g_is_ios_check then
    	if NetWorkManager.isConnected() then
			if g_manager:find("UILoginMain") then
				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
			end
		else
			NetWorkManager.connect(CONNECT_IP_ADDRESS)
		end
    elseif FAXINGNAME == "xmt2" then
    	g_sdk_phoneversion = infos[10]
    	g_sdk_phoneType = infos[11]
    	g_sdk_ip = infos[12]
    	local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRoleIOS?app_id=%s&channel_id=%s&user_id=%s&login_token=%s&login_uid=%s"
	    local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkUserId,g_sdkTokenId,infos[5])
	    print("url===",url)
	    local m_http = GameHttp:create(url, nil, function(returnType, response)
	    	printLog("response====")
	    	printLog(response)
	    	if string.find(response,"success") then

	    		if NetWorkManager.isConnected() then
	    			if g_manager:find("UILoginMain") then
	    				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	    			end
	    		else
	    			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	    		end

	    	else
	    		 if not g_is_need_re_connect then
			    		g_createLoadingImg()
			    		 print("后台失败")
			    		 xyllre(info)
			    	end
	    	end    	
	    end)
	else
	    local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRole?app_id=%s&channel_id=%s&user_id=%s&login_token=%s"
	    local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkUserId,g_sdkTokenId)
	    local m_http = GameHttp:create(url, nil, function(returnType, response)
	    	if string.find(response,"success") then
	    		if NetWorkManager.isConnected() then
	    			if g_manager:find("UILoginMain") then
	    				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	    			end
	    		else
	    			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	    		end

	    	else
    		 	 if not g_is_need_re_connect then
		    		g_createLoadingImg()
		    		 print("后台失败")
		    		 xyllre(info)
		    	end
	    	end    	
	    end)
	end
end


function sdk_loginAppBack(info)
	print("------------sdk_UserLoginResult",info)
	local infos = string.split(info,",")
	g_sdkAppId = infos[1]
	g_sdkChannelId = infos[2]
	g_sdkUserId = infos[3]
	g_sdkTokenId = infos[4]
	g_sdkNickName = infos[5]
	g_sdkThirdPlatName = infos[6]
	g_sdkThirdPlatUserId = infos[7]
	dump(infos)
	if g_sdkChannelId == "" then
		g_sdkChannelId = 0
	end
    -- user.getUserId();
    -- user.getToken();
    -- user.getDisplayName();//昵称
    -- user.getThirdPlatformName();//第三方平台名字
    -- user.getThirdPlatformUserId();//第三方平台id
    --validationRole
    --validationRoleIOS
	if g_is_ios_check then
    	if NetWorkManager.isConnected() then
			if g_manager:find("UILoginMain") then
				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
			end
		else
			NetWorkManager.connect(CONNECT_IP_ADDRESS)
		end
    else
	    local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRoleIOS?app_id=%s&channel_id=%s&user_id=%s&login_token=%s&timestamp=%s"

	    local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkUserId,g_sdkTokenId,infos[8])
	    GameHttp:create(url, nil, function(returnType, response)
	    	if string.find(response,"success") then
	    		
	    		if NetWorkManager.isConnected() then
	    			if g_manager:find("UILoginMain") then
	    				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	    			end
	    		else
	    			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	    		end

	    	else
	    		 print("后台失败")
	    	end    	
	    end)
	end
end
--obt  loginback
function lerlogack(info)
	print("------------sdk_UserLoginResult",info)
	local infos = string.split(info,",")
	g_sdkAppId = infos[1]
	g_sdkChannelId = infos[2]
	g_sdkUserId = infos[3]
	g_sdkTokenId = infos[4]
	g_sdkNickName = infos[5]
	g_sdkThirdPlatName = infos[6]
	g_sdkThirdPlatUserId = infos[7]
	dump(infos)
	if g_sdkChannelId == "" then
		g_sdkChannelId = 0
	end
    -- user.getUserId();
    -- user.getToken();
    -- user.getDisplayName();//昵称
    -- user.getThirdPlatformName();//第三方平台名字
    -- user.getThirdPlatformUserId();//第三方平台id
    --validationRole
    --validationRoleIOS
	if g_is_ios_check then
    	if NetWorkManager.isConnected() then
			if g_manager:find("UILoginMain") then
				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
			end
		else
			NetWorkManager.connect(CONNECT_IP_ADDRESS)
		end
    else
	    local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRoleIOS?app_id=%s&channel_id=%s&user_id=%s&login_token=%s&timestamp=%s"

	    local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkUserId,g_sdkTokenId,infos[8])
	    GameHttp:create(url, nil, function(returnType, response)
	    	if string.find(response,"success") then
	    		
	    		if NetWorkManager.isConnected() then
	    			if g_manager:find("UILoginMain") then
	    				g_manager:find("UILoginMain"):sdkUserLogin(tostring(g_sdkUserId),g_sdkTokenId)
	    			end
	    		else
	    			NetWorkManager.connect(CONNECT_IP_ADDRESS)
	    		end

	    	else
	    		 print("后台失败")
	    	end    	
	    end)
	end
end



--登出回掉
function sdk_LoginAppOut()
	if g_manager:find("UILoginMain") then
		print("---------------switchAcount")
		g_manager:find("UILoginMain"):switchAcount()
		if g_manager:find("UIRole") then
			g_manager:find("UIRole"):closeUI()
		end
	else
		g_createLoadingImg()
		local delay = cc.DelayTime:create(1)
		local call = cc.CallFunc:create(function ()
			print("---g_manager---------backLogin")
			g_removeLoadingImg()
			g_manager:backLogin()
			-- g_openDlgWithName("UILoginMain")
		end)

		local seq = cc.Sequence:create(delay,call)
		g_manager:runAction(seq)
	end
end

function lithoutgae()
	if g_manager:find("UILoginMain") then
		print("---------------switchAcount")
		g_manager:find("UILoginMain"):switchAcount()
		if g_manager:find("UIRole") then
			g_manager:find("UIRole"):closeUI()
		end
	else
		g_createLoadingImg()
		local delay = cc.DelayTime:create(1)
		local call = cc.CallFunc:create(function ()
			print("---g_manager---------backLogin")
			g_removeLoadingImg()
			g_manager:backLogin()
			-- g_openDlgWithName("UILoginMain")
		end)

		local seq = cc.Sequence:create(delay,call)
		g_manager:runAction(seq)
	end
end

function sdk_UserExit( ... )
	if FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "ledrexte")
	else
		luaoc.callStaticMethod("AppController", "userExit")
	end
end

-- 登陆请求
function sdk_UserLogin()
	if FAXINGNAME == "xmt2" then
		luaoc.callStaticMethod("AppController", "fglpg")
	elseif FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "feiyubt")
	end
end


----登出请求
function sdk_UserLoginOut()
	if FAXINGNAME == "xmt2" then
		luaoc.callStaticMethod("AppController", "sclpu")
	elseif FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "gtrcout")
	end
end

function sdk_Success()
	print("111支付成功回调。。。。")
end

function sdk_Fail()
	print("222222支付失败回调。。。。")
end


--请求更换账号
function sdk_UserChangeLogin()
	print("33333sdk_UserChangeLogin")
end


--提交用户信息（统计）
function sdk_updateUserInfo(_type)	
	if not g_player or not g_player.id then
		return
	end

	print("---------------sdk_updateUserInfo")
	 --  * "CreateRole"   创建角色
	 -- * "EnterServer"  进入区服
	 -- * "LevelUp"      升级
	 -- * "ChangeName"   修改名称
	 -- * "ExitGame"     退出游戏
	 if FAXINGNAME == "xmt2" then
		g_role_create_time = g_role_create_time or os.time()
		g_player.medallv = g_player.medallv or 0
		g_player.diamond = g_player.diamond or 0
		local gameUserId = string.format("%s", g_player.id) 
	    local gameUserName = string.format("%s", g_player.name) 
	    local gameServerId = string.format("%s", g_serverid) 
	    local gameServerName = string.format("%s", g_server_name) 
	    local gameUserLevel = string.format("%s", g_player.lv) 
	    local gameUserVipLevel = string.format("%s", g_getPlayerVipLevel())
	    local gameRoleCreateAt = string.format("%s", g_role_create_time) 
	    local uploadType = string.format("%s", _type) 
	    local money = string.format("%s", g_player.diamond) 
		local args = {
			type = _type,
			gmuipd = gameUserId,
	    	sfupn = gameUserName,
	    	adsipd = gameServerId,
	    	xmgspd = gameServerName,
	    	svugl = gameUserLevel,
	    	gameUserVipLevel = gameUserVipLevel,
	    	gameRoleCreateAt = gameRoleCreateAt,
	    	uploadType = uploadType,
	    	vplvex = g_player.vipexp,
	    	vdlpv=g_getPlayerVipLevel(),
	    	money = money,
	    	fightpow = g_player.fightpower,
	    	 }
	    dump(args)
		luaoc.callStaticMethod("AppController", "sfupi", args)
	elseif FAXINGNAME == "obt" then
		local uploadType = string.format("%s", _type) 
		local gameServerId = string.format("%s", g_serverid) 
		local gameUserId = string.format("%s", g_player.id) 
	    local gameUserName = string.format("%s", g_player.name) 
		local args = {
			typpedl = _type,
			cvberve = gameServerId,
			zxudd = gameUserId,
			vbnmd = gameUserName,
		}
		dump(args)
		luaoc.callStaticMethod("AppController", "hginoup", args)
	end
end
function sdk_setIp(ip )
	g_sdk_ip = ip
	print(ip,"ios ip 地址")
	g_productName = g_sdk_pay_args.productName
	g_amount = g_sdk_pay_args.price
	g_currency = g_sdk_pay_args.currency
	local rechargeproduct = g_sdk_pay_args.rechargeproduct
	local productId = g_sdk_pay_args.recharId                        --商品id
	local productName = g_sdk_pay_args.productName                   --商品名字
	local productDes = g_sdk_pay_args.productDes                     --商品描述
	local amount = g_sdk_pay_args.price							   --价格
	local serverId = g_serverid 						   --服务器id
	local serverName = g_server_name                       --服务器名字
	local gameUserId = g_player.id                         --角色id
	local gameUserName = g_encodeURI(g_player.name)                     --角色名
	local gameCurrency = g_sdk_pay_args.currency
	local gameExtra = g_sdkChannelId .."|".. g_player.id .."|".. g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId
	local gameUserLevel = g_player.lv                      --角色等级
	local guildName = GuildCache.myGuildData.name or "default"
	local g_role_create_time = g_role_create_time or os.time()

	local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=ios&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
    g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
    g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv ..
    "&ip="..g_sdk_ip
    dump(g_sdk_pay_args)
    dump(strHttp)
	
	g_requstReponse(strHttp,
		function(returnType, response)
		if response and #response > 0 then
			local data = string.split(response,",")
			if not data[1] then
				return 
			end
			local orderId = data[1] or ""						   --订单号
			local sign    = data[2] or ""
			local url = sdk_ip_address .. "/master/GM/Payment/jxle7/ios"
			print(response)
			print("====订单号")
			dump(data)

			g_productName = rechargeproduct
			dump(args)
			if FAXINGNAME == "xmt" then
					local args = 
					{	
						playerCmdWithPlayid = orderId,
						serverid = tostring(serverId),
						expansion = gameExtra,
						servername = serverName,
						playername = gameUserName,
						playlevel = gameUserLevel,
						purchasem = string.format("%0.2f",amount),
						playerid = gameUserId,
						purchaseid = g_sdk_pay_args.commodityid


					}
				luaoc.callStaticMethod("AppController", "PlayerCmd",args)
			else
					local args = 
					{
						rpro = g_sdk_pay_args.commodityid,
						pName = productName,
						productDes = productDes,
						count = string.format("%0.2f",amount),
						serverId  = tostring(serverId),
						serverName = serverName,
						gameUId = tostring(gameUserId),
						gameUserName = g_decodeURI(gameUserName),
						gameCurrency = gameCurrency,
						gameExt = gameExtra,
						gameUserLevel = gameUserLevel,
						diamond = g_player.diamond,
						vplv=g_getPlayerVipLevel(),
						deid = orderId,
						line = url,
						guildName = guildName,
						g_role_create_time = g_role_create_time,
						sign = sign,
						sdkUserID = tostring(g_sdkUserId),

					}
				luaoc.callStaticMethod("AppController", "sdkUpdateIAPInfo",args)
			end
		else
			g_showTipsById(1857)
		end
	end,false)
end

function sdk_reportInfo(event )
	if FAXINGNAME == "xmt" then
		local args = 
			{
 				event = event,
 				serverid = g_serverid,
 				servername = g_server_name,
 				playerid = g_player.id,
 				playlevel = g_player.lv,
 				playername = g_player.name,
 				ext = "",
			}

		luaoc.callStaticMethod("AppController", "reportInfo",args)
	end
end

function setDeviceIp(ip )
	g_sdk_ip = ip
	print(ip,"ios ip 地址")
	g_productName = g_sdk_pay_args.productName
	g_amount = g_sdk_pay_args.price
	g_currency = g_sdk_pay_args.currency
	local rechargeproduct = g_sdk_pay_args.rechargeproduct
	local productId = g_sdk_pay_args.recharId                        --商品id
	local productName = g_sdk_pay_args.productName                   --商品名字
	local productDes = g_sdk_pay_args.productDes                     --商品描述
	local amount = g_sdk_pay_args.price							   --价格
	local serverId = g_serverid 						   --服务器id
	local serverName = g_server_name                       --服务器名字
	local gameUserId = g_player.id                         --角色id
	local gameUserName = g_encodeURI(g_player.name)                     --角色名
	local gameCurrency = g_sdk_pay_args.currency
	local gameExtra = g_sdkChannelId .."|".. g_player.id .."|".. g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId
	local gameUserLevel = g_player.lv                      --角色等级
	local guildName = GuildCache.myGuildData.name or "default"
	local g_role_create_time = g_role_create_time or os.time()

	local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=ios&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
    g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
    g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv ..
    "&ip="..g_sdk_ip
    dump(g_sdk_pay_args)
    dump(strHttp)
	
	g_requstReponse(strHttp,
		function(returnType, response)
		if response and #response > 0 then
			local data = string.split(response,",")
			if not data[1] then
				return 
			end
			local orderId = data[1] or ""						   --订单号
			local sign    = data[2] or ""
			local url = sdk_ip_address .. "/master/GM/Payment/jxle7/ios"
			print(response)
			print("====订单号")
			dump(data)

			g_productName = rechargeproduct
			dump(args)
			if FAXINGNAME == "xmt" then
					local args = 
					{	
						playerCmdWithPlayid = tostring(orderId),
						serverid = tostring(serverId),
						expansion = tostring(gameExtra),
						servername = tostring(serverName),
						playername = tostring(g_player.name),
						playlevel = tostring(gameUserLevel),
						purchasem = tostring(string.format("%0.2f",amount)),
						playerid = tostring(gameUserId),
						purchaseid = tostring(g_sdk_pay_args.commodityid)


					}
				luaoc.callStaticMethod("AppController", "PlayerCmd",args)
			else
					local args = 
					{
						rpro = g_sdk_pay_args.commodityid,
						pName = productName,
						productDes = productDes,
						count = string.format("%0.2f",amount),
						serverId  = tostring(serverId),
						serverName = serverName,
						gameUId = tostring(gameUserId),
						gameUserName = g_decodeURI(gameUserName),
						gameCurrency = gameCurrency,
						gameExt = gameExtra,
						gameUserLevel = gameUserLevel,
						diamond = g_player.diamond,
						vplv=g_getPlayerVipLevel(),
						deid = orderId,
						line = url,
						guildName = guildName,
						g_role_create_time = g_role_create_time,
						sign = sign,
						sdkUserID = tostring(g_sdkUserId),

					}
				luaoc.callStaticMethod("AppController", "sdkUpdateIAPInfo",args)
			end
		else
			g_showTipsById(1857)
		end
	end,false)
end

--obt

function setyuiOtepy(ip )
	g_sdk_ip = ip
	print(ip,"ios ip 地址")
	g_productName = g_sdk_pay_args.productName
	g_amount = g_sdk_pay_args.price
	g_currency = g_sdk_pay_args.currency
	local rechargeproduct = g_sdk_pay_args.rechargeproduct
	local productId = g_sdk_pay_args.recharId                        --商品id
	local productName = g_sdk_pay_args.productName                   --商品名字
	local productDes = g_sdk_pay_args.productDes                     --商品描述
	local amount = g_sdk_pay_args.price							   --价格
	local serverId = g_serverid 						   --服务器id
	local serverName = g_server_name                       --服务器名字
	local gameUserId = g_player.id                         --角色id
	local gameUserName = g_encodeURI(g_player.name)                     --角色名
	local gameCurrency = g_sdk_pay_args.currency
	local gameExtra = g_sdkChannelId .."|".. g_player.id .."|".. g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."|"..device.platform
	local gameUserLevel = g_player.lv                      --角色等级
	local guildName = GuildCache.myGuildData.name or "default"
	local g_role_create_time = g_role_create_time or os.time()

	local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=ios&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
    g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
    g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv ..
    "&ip="..g_sdk_ip
    dump(g_sdk_pay_args)
    dump(strHttp)
	
	g_requstReponse(strHttp,
		function(returnType, response)
		if response and #response > 0 then
			local data = string.split(response,",")
			if not data[1] then
				return 
			end
			local orderId = data[1] or ""						   --订单号
			local sign    = data[2] or ""
			local url = sdk_ip_address .. "/master/GM/Payment/"..FAXINGNAME.."/ios"
			print(response)
			print("====订单号")
			dump(data)

			g_productName = rechargeproduct
			dump(args)
			if FAXINGNAME == "obt" then
					local args = 
					{	
						lelunm = gameUserName,
						btbrid = orderId,
						inoedr = productName,
						bbkthsvid = tostring(serverId),
						prchamuot = tostring(amount),
						gecomparid = tostring(g_sdk_pay_args.commodityid),
						brteuidd = tostring(gameUserId),
						portextra = tostring(gameExtra),
					}
				luaoc.callStaticMethod("AppController", "suregeyuo",args)
			else
					local args = 
					{
						rpro = g_sdk_pay_args.commodityid,
						pName = productName,
						productDes = productDes,
						count = string.format("%0.2f",amount),
						serverId  = tostring(serverId),
						serverName = serverName,
						gameUId = tostring(gameUserId),
						gameUserName = g_decodeURI(gameUserName),
						gameCurrency = gameCurrency,
						gameExt = gameExtra,
						gameUserLevel = gameUserLevel,
						diamond = g_player.diamond,
						vplv=g_getPlayerVipLevel(),
						deid = orderId,
						line = url,
						guildName = guildName,
						g_role_create_time = g_role_create_time,
						sign = sign,
						sdkUserID = tostring(g_sdkUserId),

					}
				luaoc.callStaticMethod("AppController", "sdkUpdateIAPInfo",args)
			end
		else
			g_showTipsById(1857)
		end
	end,false)
end

--请求支付
function sdk_payFunc(args)
	g_sdk_pay_args = args
	if FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "koptyte")
	else
		g_productName = g_sdk_pay_args.productName
		g_amount = g_sdk_pay_args.price
		g_currency = g_sdk_pay_args.currency
		local rechargeproduct = g_sdk_pay_args.rechargeproduct
		local productId = g_sdk_pay_args.recharId                        --商品id
		local productName = g_sdk_pay_args.productName                   --商品名字
		local productDes = g_sdk_pay_args.productDes                     --商品描述
		local amount = g_sdk_pay_args.price							   --价格
		local serverId = g_serverid 						   --服务器id
		local serverName = g_server_name                       --服务器名字
		local gameUserId = g_player.id                         --角色id
		local gameUserName = g_encodeURI(g_player.name)                     --角色名
		local gameCurrency = g_sdk_pay_args.currency
		local gameExtra = g_sdkChannelId .."|".. g_player.id .."|".. g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId
		local gameUserLevel = g_player.lv                      --角色等级
		local guildName = GuildCache.myGuildData.name or "default"
		local g_role_create_time = g_role_create_time or os.time()

		local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=ios&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
	    g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
	    g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv
	    dump(g_sdk_pay_args)
	    dump(strHttp)

	    if FAXINGNAME == "xmt2" then
			g_requstReponse(strHttp,
				function(returnType, response)
				if response and #response > 0 then
					local data = string.split(response,",")
					if not data[1] then
						return 
					end
					local orderId = data[1] or ""						   --订单号
					local sign    = data[2] or ""
					local url = sdk_ip_address .. "/master/GM/Payment/xmt2/ios"
					print(response)
					print("====订单号")
					dump(data)
					g_productName = rechargeproduct
					dump(args)
					local args = 
					{
						spdid = g_sdk_pay_args.commodityid,
						deid = orderId,
						sdgme = productName,
						serdrs = productDes,
						spzs = g_sdk_pay_args.price,
						cupnt = 1,
						byet = url,
						getra = gameExtra,
						
						serverId  = tostring(serverId),
						serverName = serverName,
						gameUId = tostring(gameUserId),
						gameUserName = g_decodeURI(gameUserName),
						tony = gameCurrency,
						gameUserLevel = gameUserLevel,
						diamond = g_player.diamond,
						vplv=g_getPlayerVipLevel(),
						
						guildName = guildName,
						g_role_create_time = g_role_create_time,
						sign = sign,
						sdkUserID = tostring(g_sdkUserId),
					}
					luaoc.callStaticMethod("AppController", "dgppf",args)
				else
					g_showTipsById(1857)
				end
			end,false)
		end
	end


	
end

function sdk_showFloatView( ... )
	luaoc.callStaticMethod("AppController", "sdkAppshowFloatView")
end

function sdk_hideFloatView( ... )
	luaoc.callStaticMethod("AppController", "sdkApphideFloatView")
end

function sdk_openUrl(str)
	if FAXINGNAME == "xmt" then
		local args = {
			line = 	str
		}
		luaoc.callStaticMethod("AppController", "openUrl",args)
	elseif FAXINGNAME == "xmt2" then
		local args = {
			lster = 	str
		}
		luaoc.callStaticMethod("AppController", "douolr",args)
	elseif FAXINGNAME == "obt" then
		local args = {
			pbg = 	str
		}
		luaoc.callStaticMethod("AppController", "naobur",args)
	else
		luaoc.callStaticMethod("AppController", "openUrl",str)
	end
end

function sdk_setChannelId(str)
	print("112221111sdk_setChannelId")
end

function sdk_getChannelId()
 print("33344444sdk_getChannelId")
end

function sdk_setDeviceKinds(str)
	local datas = {
		"iPhone 1G",
	    "iPhone 3G",
	    "iPhone 3GS",
	    "iPhone 4",
	    "Verizon iPhone 4",
	    "iPhone 4S",
	    "iPhone 5",
	    "iPhone 5",
	    "iPhone 5C",
	    "iPhone 5C",
	    "iPhone 5S",
	    "iPhone 5S",
	    "iPhone 6 Plus",
	    "iPhone 6",
	    "iPhone 6s",
	    "iPhone 6s Plus",
	    "iPhone SE",
	    "iPhone 7"
	}
	if string.find(str,"iPhone") then
		if table.indexof(datas,str) then
			g_is_low_ios = true
		end
	else
		g_is_low_ios = true
	end

end

function sdk_setIPhoneDeviceType(str)
	local datas = {
		"iPhone 1G",
	    "iPhone 3G",
	    "iPhone 3GS",
	    "iPhone 4",
	    "Verizon iPhone 4",
	    "iPhone 4S",
	    "iPhone 5",
	    "iPhone 5",
	    "iPhone 5C",
	    "iPhone 5C",
	    "iPhone 5S",
	    "iPhone 5S",
	    "iPhone 6 Plus",
	    "iPhone 6",
	    "iPhone 6s",
	    "iPhone 6s Plus",
	    "iPhone SE",
	    "iPhone 7"
	}
	if string.find(str,"iPhone") then
		if table.indexof(datas,str) then
			g_is_low_ios = true
		end
	else
		g_is_low_ios = true
	end

end

function lpphuazi(str)
	if "iPhone1,1" ==  str  then 
		g_is_low_ios = true
    elseif "iPhone1,2" ==  str  then 
	    g_is_low_ios = true  
    elseif "iPhone2,1" ==  str  then 
	    g_is_low_ios = true  
    elseif "iPhone3,1" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone3,2" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone3,3" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone4,1" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone5,1" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone5,2" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone5,3" ==  str  then
    	g_is_low_ios = true  
    elseif "iPhone5,4" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone6,1" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone6,2" ==  str  then
    	g_is_low_ios = true   
    elseif "iPhone7,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone7,2" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone8,1" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone8,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone8,4" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone9,1" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone9,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone10,1" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone10,4" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone10,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone10,5" ==  str  then
	    g_is_low_ios = true 
    elseif "iPhone10,3" ==  str  then
	    g_is_low_ios = true 
    elseif "iPhone10,6" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone11,8" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone11,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone11,4" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone11,6" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone12,1" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone12,3" ==  str  then
	    g_is_low_ios = true   
    elseif "iPhone12,5" ==  str  then
	    g_is_low_ios = true    
    elseif "iPhone13,1" ==  str  then
	    g_is_low_ios = true  
    elseif "iPhone13,3" ==  str  then
	    g_is_low_ios = true    
    elseif "iPhone13,4" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone14,4" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone14,5" ==  str  then
	    g_is_low_ios = true    
    elseif "iPhone14,2" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone14,3" ==  str  then
	    	g_is_low_ios = true
    elseif "iPhone12,8" ==  str  then
	    	g_is_low_ios = true
    elseif "iPod1,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPod2,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPod3,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPod4,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPod5,1" ==  str  then
	    	g_is_low_ios = true
    elseif "iPad1,1" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad2,1" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad2,2" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad2,3" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad2,4" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad2,5" ==  str  then
	    	g_is_low_ios = true
    elseif "iPad2,6" ==  str  then
	    	g_is_low_ios = true
    elseif "iPad2,7" ==  str  then
	    	g_is_low_ios = true
    elseif "iPad3,1" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad3,2" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad3,3" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad3,4" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad3,5" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad3,6" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad4,1" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,3" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,4" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,5" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,6" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,7" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad4,8" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad4,9" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad5,1" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad5,2" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad5,3" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad5,4" ==  str  then
	    g_is_low_ios = true 
    elseif "iPad6,3" ==  str  then
	    g_is_low_ios = true  
    elseif "iPad6,4" ==  str  then
    	g_is_low_ios = true
    elseif "iPad6,7" ==  str  then
    	g_is_low_ios = true
    elseif "iPad6,8" ==  str  then
    	g_is_low_ios = true
    elseif "i386" ==  str  then
    	g_is_low_ios = true
    elseif "x86_64" ==  str  then
    	g_is_low_ios = true
	end
	
end

function sdk_getIosDevice( )
	if FAXINGNAME == "shandian" then
		luaoc.callStaticMethod("AppController", "getDecie")
	elseif FAXINGNAME == "yunding" then
		luaoc.callStaticMethod("AppController", "gameInit")
	-- elseif FAXINGNAME == "obt" then
		-- luaoc.callStaticMethod("AppController", "getDeviceType")
	elseif FAXINGNAME == "xmt" then
		luaoc.callStaticMethod("AppController", "getIPhoneDeviceType")
	elseif FAXINGNAME == "xmt2" then
		luaoc.callStaticMethod("AppController", "shetype")
	elseif FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "mlobfeb")
	else
		luaoc.callStaticMethod("AppController", "getDeviceKinds")
	end
end

function sdk_loginSuccessUpload()
	if FAXINGNAME ~= "shandian" then
		return
	end
	local args = {
		g_sdkUserId = g_sdkUserId,
		gameUserName = g_player.name
	}
	luaoc.callStaticMethod("AppController", "hgsucok",args)
end

function sdk_obteventUp(str)
	-- body
	-- local args = str..","..
	-- 			 g_player.name ..","..
	-- 			 g_serverid ..","
	-- luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "updatafirbaseorAF",{args})

	local  args = {
		vent = str,
		usednm = g_player.name,
		diseve = g_serverid
	}
	luaoc.callStaticMethod("AppController","tichane",args)
end


function sdk_finishTaskUpload()
	if FAXINGNAME ~= "shandian" then
		return
	end
	luaoc.callStaticMethod("AppController", "hgedtsk")
end


function sdk_createRoleUpload()
	if FAXINGNAME ~= "shandian" then
		return
	end
	luaoc.callStaticMethod("AppController", "hgcuser")
end

function sdk_uploadDatas(str)
	if FAXINGNAME ~= "shandian" then
		return
	end
	local datas = {}
	datas["install"] = "eygev4"
	datas["login"] = "kednp2"
	datas["create_character"] = "mt3bw0"
	datas["secondary_retention"] = "b3xji1"
	datas["3days_retention	"] = "jknhka"
	datas["click_store"] = "of2svl"
	datas["marriage"] = "zeonrt"
	datas["Bounty mission"] = "ixnowr"
	datas["Trial lord"] = "tgyl6g"
	datas["level_9"] = "2jocj4"
	datas["level_30"] = "7mfyao"
	datas["level_40"] = "hmxyzz"
	datas["level_50"] = "vwxn7w"
	datas["level_60"] = "c8jd1j"
	datas["level_70"] = "9nfiwg"
	datas["level_80"] = "er5ki8"
	datas["level_90"] = "sjfzal"
	datas["level_100"] = "s8nudn"
	datas["first_charge"] = "mrumv4"
	datas["smallR"] = "62ojx5"
	datas["middleR"] = "hsq254"
	datas["BigR"] = "wv71dm"
	datas["Buy 60 golds"] = "ave0e3"
	datas["Buy 300 golds"] = "i9fhdb"
	datas["Buy 680 golds"] = "gu4im0"
	datas["Buy 980 golds"] = "6iacev"
	datas["Buy 1280 golds"] = "eulmc9"
	datas["Buy 1980 golds"] = "rjkx4s"
	datas["Buy 3280 golds"] = "xul7mb"
	datas["Buy 6480 golds"] = "7ftjiv"
	datas["Buy 120 golds"] = "uup3p0"
	local args = {
		eventName = datas[str]
	}

	print("充值记录事件，只有一次,",args.eventName)
	luaoc.callStaticMethod("AppController", "hgrcodm",args)
end

function sdk_setEnterInfo()
	if FAXINGNAME ~= "shandian" then
		return
	end
	local args = {
		serverName = g_server_name,
		serverId = g_serverid,
		gameUserName = g_player.name
	}
	luaoc.callStaticMethod("AppController", "hgsusr",args)
end
--mai ok
function hgbsok()
	if FAXINGNAME ~= "shandian" then
		return
	end

	local datas = {}
	datas["install"] = "eygev4"
	datas["login"] = "kednp2"
	datas["create_character"] = "mt3bw0"
	datas["secondary_retention"] = "b3xji1"
	datas["3days_retention	"] = "jknhka"
	datas["click_store"] = "of2svl"
	datas["marriage"] = "zeonrt"
	datas["Bounty mission"] = "ixnowr"
	datas["Trial lord"] = "tgyl6g"
	datas["level_9"] = "2jocj4"
	datas["level_30"] = "7mfyao"
	datas["level_40"] = "hmxyzz"
	datas["level_50"] = "vwxn7w"
	datas["level_60"] = "c8jd1j"
	datas["level_70"] = "9nfiwg"
	datas["level_80"] = "er5ki8"
	datas["level_90"] = "sjfzal"
	datas["level_100"] = "s8nudn"
	datas["first_charge"] = "mrumv4"
	datas["smallR"] = "62ojx5"
	datas["middleR"] = "hsq254"
	datas["BigR"] = "wv71dm"
	datas["Buy 60 golds"] = "ave0e3"
	datas["Buy 300 golds"] = "i9fhdb"
	datas["Buy 680 golds"] = "gu4im0"
	datas["Buy 980 golds"] = "6iacev"
	datas["Buy 1280 golds"] = "eulmc9"
	datas["Buy 1980 golds"] = "rjkx4s"
	datas["Buy 3280 golds"] = "xul7mb"
	datas["Buy 6480 golds"] = "7ftjiv"
	datas["Buy 120 golds"] = "uup3p0"

	print("--g_productName----",g_productName)
	print("--g_productName----",g_amount)
	local str="Buy genghuan golds" 
	if not g_productName then
		return
	end
	local getGems = g_getNumberFromString(g_productName)
	str = string.gsub(str,"genghuan",getGems)
	if not g_amount then
		return
	end
	local args = {
		eventName = datas[str],
		amount =string.format("%0.2f",g_amount),
		proName = string.upper(g_currency)
	}
	luaoc.callStaticMethod("AppController", "reDtm",args)
	print("询问服务器是否记录事件:",str)
	g_sdk_uploadDatasByServer(str)
end

function sdk_showUserCenter()
	luaoc.callStaticMethod("AppController", "showUserCenter")
end


function sdk_showService()
	-- local args = {
	-- 	playerName = g_player.name,
	-- 	sdkUserId = g_sdkUserId,
	-- 	serverID = g_serverid
	-- }
	-- luaoc.callStaticMethod("AppController", "showService",args)
end


function getIsLiuhaiping()
	if FAXINGNAME == "xmt" then
		luaoc.callStaticMethod("AppController", "iPhoneHighAuto")
	elseif FAXINGNAME == "xmt2" then
		luaoc.callStaticMethod("AppController", "needpim")
	elseif FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "jkmmdob")
	else
		luaoc.callStaticMethod("AppController", "iPhoneIsNeedAutoLiuhai")
	end
end

function setIPhoneAutoHeight(liuhaiping)
	if liuhaiping == "tooHigh" then
		isliuhaiping = true
	end
end

function ndnollmeiz(hjfg)
	
	if 	"iPhone10,3" == hjfg then
		isliuhaiping = true
	elseif "iPhone10,6" == hjfg then
		isliuhaiping = true
	elseif "iPhone11,8" == hjfg then
		isliuhaiping = true
	elseif "iPhone11,2" == hjfg then
		isliuhaiping = true
	elseif "iPhone11,4" == hjfg then
		isliuhaiping = true
	elseif "iPhone11,6" == hjfg then
		isliuhaiping = true
	elseif "iPhone12,1" == hjfg then 
		isliuhaiping = true
	elseif "iPhone12,3" == hjfg then 
		isliuhaiping = true
	elseif "iPhone12,5" == hjfg then 
		isliuhaiping = true
	elseif "iPhone13,1" == hjfg then  
		isliuhaiping = true
	elseif "iPhone13,2" == hjfg then
		isliuhaiping = true  
	elseif "iPhone13,3" == hjfg then  
		isliuhaiping = true
	elseif "iPhone13,4" == hjfg then 
		isliuhaiping = true 
	elseif "iPhone14,4" == hjfg then  
		isliuhaiping = true
	elseif "iPhone14,5" == hjfg then 
		isliuhaiping = true 
	elseif "iPhone14,2" == hjfg then 
		isliuhaiping = true 
	elseif "iPhone14,3" == hjfg then 
		isliuhaiping = true 
	end
end

function setNeedAutoLiuhai(liuhaiping)
	if liuhaiping == "liuhaiping" then
		isliuhaiping = true
	end
end

function sdk_show_service(data)
	data.url = string.gsub(data.url,"@","s")
	if FAXINGNAME == "obt" then
		luaoc.callStaticMethod("AppController", "feedbokth",{devds = string.format(data.url,data.qq,data.key)})
	else
		luaoc.callStaticMethod("AppController", "showService",{info = string.format(data.url,data.qq,data.key)})
	end
end


function sdk_getBangsSize( ... )
	return 79
end

return SdkManager
