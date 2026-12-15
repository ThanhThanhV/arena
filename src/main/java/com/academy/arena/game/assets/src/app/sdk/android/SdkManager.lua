local SdkManager = class("SdkManager")



function sdk_Init()
	print("------------------sdk_UserLogin")
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "gameInit", {})
end

function sdk_share()
	print("------------------sdk_UserLogin")
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "share", {})
end

function sdk_copy(info)
	print("------------------sdk_UserLogin")
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "copy", {info})
end

function sdk_initResult(info)
	print("------------sdk_initResult",info)
	local infos = string.split(info,",")
	dump(infos)
end

function sdk_video(type)
	print("------------------sdk_UserLogin")
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "copy", {type})
end

function sdk_videoResult(type)
	local infos = string.split(type,",")
	dump(infos)
end

function sdk_UserLogin()
	print("------------------sdk_UserLogin")
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "userLogin", {})
end

--常见问题功能使用 FAQ
function sdk_AIHelpCenter()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "AIHelpCenter")
end


function sdk_AIHelpConversation()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "AIHelpConversation")
end

function sdk_reLogin( ... )
	NetWorkManager.reConnect(true)
end

function sdk_networkstatus( ... )
	if g_manager:find('UILoginMain') then
		return
	end
	if g_manager:find("UITheFirst") then
		return
	end
	NetWorkManager.reConnect()
end

function sdk_UserLoginResult(info)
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
	if g_authentication == 1  then
		-- g_openDlgWithName("UIRealName",nil,{1,g_account})
	end
	-- dump(infos)

	-- user.getUserId();
	-- user.getToken();
	-- user.getDisplayName();//昵称
	-- user.getThirdPlatformName();//第三方平台名字
	-- user.getThirdPlatformUserId();//第三方平台id
	if FAXINGNAME == "jxle7" then
		g_sdk_phoneversion = infos[10]
		g_sdk_phoneType = infos[11]
		g_sdk_ip = infos[12]
		local strHttp = "%s/master/GM/Payment/"..FAXINGNAME.."/validationRole?app_id=%s&channel_id=%s&user_id=%s&login_token=%s&isadult=%s&timestamp=%s"
		local url = string.format(strHttp, sdk_ip_address,g_sdkAppId,g_sdkChannelId,g_sdkUserId,g_sdkTokenId,infos[8],infos[9])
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
				print("[验证账号]后台失败 url = "..url)
			end
		end)
	elseif FAXINGNAME == "obt" then
		g_sdk_phoneversion = infos[10]
		g_sdk_phoneType = infos[11]
		g_sdk_ip = infos[12]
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
				print("[验证账号]后台失败 url = "..url)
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
				print("[验证账号]后台失败 url = "..url)
			end
		end)
	end
end

function sdk_UserLoginOut()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "userLoginOut",{})
end

function sdk_userChangeLoginSuccess(retifo)
	NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
	g_manager:cleanAll()
	g_openDlgWithName("UILoginMain",nil,{switchAcount = true})
	sdk_UserLoginResult(retifo)
end

function sdk_UserLoginOutLoginSuccess()
	print("------------sdk_UserLoginOutLoginSuccess")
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

function sdk_UserChangeLogin()

end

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
	-- * "Pay"          充值
	g_role_create_time = g_role_create_time or os.time()
	g_player.medallv = g_player.medallv or 0
	g_player.vipLv = g_player.vipLv or 0
	g_player.diamond = g_player.diamond or 0
	local guildname = GuildCache.myGuildData.name or "暂无公会"
	local args = {
		g_player.id,
		g_player.name,
		g_serverid,
		g_server_name,
		g_player.lv,
		g_role_create_time,
		g_player.vipLv,
		_type,
		g_player.diamond
	}
	-- dump(args)
	local str = g_player.id ..","..g_player.name..","..g_serverid..","..g_server_name..","..g_player.lv..","..g_role_create_time..","..g_player.vipLv..",".._type..","..g_player.diamond..","..guildname
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "updateUserInfo",{str})
end

function sdk_UserExit()
	print("---------------sdk_UserExit")
	print("---------------sdk_updateUserInfo")
	--  * "CreateRole"   创建角色
	-- * "EnterServer"  进入区服
	-- * "LevelUp"      升级
	-- * "ChangeName"   修改名称
	-- * "ExitGame"     退出游戏
	g_player = g_player or {}
	g_player.id = g_player.id or 0
	g_role_create_time = g_role_create_time or os.time()
	g_player.medallv = g_player.medallv or 0
	g_server_name = g_server_name or ""
	g_player.lv = g_player.lv or 0
	g_player.medallv = g_player.medallv or ""
	g_player.diamond = g_player.diamond or ""
	g_player.name = g_player.name or ""
	g_serverid = g_serverid or 0
	local args = {
		g_player.id,
		g_player.name,
		g_serverid,
		g_server_name,
		g_player.lv,
		g_role_create_time,
		g_player.medallv,
		5,
		g_player.diamond
	}
	-- dump(args)
	local str = g_player.id ..","..g_player.name..","..g_serverid..","..g_server_name..","..g_player.lv..","..g_role_create_time..","..g_player.medallv..",".."5"..","..g_player.diamond
	if FAXINGNAME == 'moya' then
		g_openDlgWithName('UISureAgain'):setData(g_getStrById(3462), function()
			luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "userExitGame",{str})
		end)
	else
		luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "userExitGame",{str})
	end
end


function sdk_KeyBoardShow()
	if g_manager then
		g_manager:setPositionY(300)
	end
end

function sdk_KeyBoardHide()
	if g_manager then
		g_manager:setPositionY(0)
	end
end

-- function sdk_initKeyBoard()
-- 	if g_is_init_key then
-- 		return 
-- 	end
-- 	g_is_init_key = true
-- 	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "setListenerToRootView",{})
-- end

-- function sdk_getTlGamelevelStatus( ... )
-- 	local ok, tlevel = luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "getTlGamelevelStatus", {}, "()Ljava/lang/String;")
-- 	print('[TLGameLevel] tlevel = ', tlevel)
-- 	g_tl_gamelevel_status = tlevel
-- 	if g_tl_gamelevel_status == 'ONE' then
-- 		g_is_ios_check = true
-- 	end
-- end

function sdk_getAndroidIP(ip)
	g_sdk_ip = ip
	print(ip,"android ip 地址")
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

	if FAXINGNAME == "jxle7" then
		local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=android&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
				g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
				g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price*100 .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv ..
				"&ip="..g_sdk_ip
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
						local url = sdk_ip_address .. "/master/GM/Payment/jxle7/android"
						print(response)
						print("====订单号")
						dump(data)

						local str = rechargeproduct ..","
								..productName       ..","
								..productDes 		..","
								..amount * 100	 	..","
								..serverId 			..","
								..serverName 		..","
								..gameUserId 		..","
								..g_decodeURI(gameUserName) 		..","
								..gameCurrency 		..","
								..gameExtra 		..","
								..gameUserLevel 	..","
								..g_player.diamond  ..","
								..g_getPlayerVipLevel()..","
								..orderId           ..","
								..url 				..","
								..guildName 		..","
								..g_role_create_time..","
								..sign

						g_productName = rechargeproduct
						dump(str)
						luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "payFuc",{str})
					else
						g_showTipsById(1857)
					end
				end,false)
	elseif FAXINGNAME == "obt" then
		local strHttp = sdk_ip_address.."/master/GM/Payment/"..FAXINGNAME.."/NewOrdermo?platform=android&extends="..g_sdkChannelId .."|".. g_player.id .."|"..
				g_sdkUserId.."|"..productId .."|" ..g_player.lv .."|" .. g_getPlayerVipLevel().."|" .. rechargeproduct .."|" ..serverId.."&user_id=" .. g_sdkUserId.."&app_id=" ..
				g_sdkAppId.."&title="..g_sdk_pay_args.productName .. "&money=" .. g_sdk_pay_args.price .. "&server=" ..g_server_name.."&role=" .. g_player.name .. "&level="..g_player.lv ..
				"&ip="..g_sdk_ip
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
						local url = sdk_ip_address .. "/master/GM/Payment/obt/android"
						print(response)
						print("====订单号")
						release_print(data)

						local str = g_sdk_pay_args.commodityid ..","
								..productName       ..","
								..productDes 		..","
								..amount      	 	..","
								..serverId 			..","
								..serverName 		..","
								..gameUserId 		..","
								..g_decodeURI(gameUserName) 		..","
								..gameCurrency 		..","
								..gameExtra 		..","
								..gameUserLevel 	..","
								..g_player.diamond  ..","
								..g_getPlayerVipLevel()..","
								..orderId           ..","
								..url 				..","
								..guildName 		..","
								..g_role_create_time..","
								..sign

						g_productName = rechargeproduct
						dump(str)
						luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "payFuc",{str})
					else
						g_showTipsById(1857)
					end
				end,false)

	end
end

function sdk_payFunc(args)
	--[[
     args = {
         recharId = , --后端发货id
         productName =, --商品名
         productDes =, --商品描述
         price =, -- 价格
         currency =, --币种 cyn  usd
         rechargeproduct  --android 渠道商品id
         commodityid  --ios 渠道商品id
     }
 ]]
	g_sdk_pay_args = args
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "getAndroidIP",{})
end

function sdk_openUrl(str)
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "openUrl",{str})
end

function sdk_setChannelId(str)
	g_sdkChannelId = str
	print("--g_sdkChannelId---------",g_sdkChannelId)
	print("--g_sdkChannelId---------",g_sdkChannelId)
	print("--g_sdkChannelId---------",g_sdkChannelId)
	print("--g_sdkChannelId---------",g_sdkChannelId)
	print("--g_sdkChannelId---------",g_sdkChannelId)
	print("--g_sdkChannelId---------",g_sdkChannelId)
end

function sdk_getChannelId()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "getChannelId",{})
end

function sdk_restart()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "restart",{})
end


function sdk_loginSuccessUpload()

end

function sdk_obteventUp(str)
	-- body
	local args = str..","..
			g_player.name ..","..
			g_serverid ..","
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "updatafirbaseorAF",{args})
end

function sdk_uploadDatas(str)
	if FAXINGNAME ~= "shandian" then
		return
	end

	local datas = {}
	datas["install"] = "6qmu6c"
	datas["login"] = "g6c1dx"
	datas["create_character"] = "mul942"
	datas["secondary_retention"] = "2faehd"
	datas["3days_retention	"] = "kibyil"
	datas["click_store"] = "p48x4s"
	datas["marriage"] = "q5rcf6"
	datas["Bounty mission"] = "fmtewc"
	datas["Trial lord"] = "iszg1r"
	datas["level_9"] = "9zhuip"
	datas["level_30"] = "xvpwai"
	datas["level_40"] = "ccdifm"
	datas["level_50"] = "2efabv"
	datas["level_60"] = "7ch9s4"
	datas["level_70"] = "sb92yy"
	datas["level_80"] = "hcqtrl"
	datas["level_90"] = "kzwaec"
	datas["level_100"] = "efi3ns"
	datas["first_charge"] = "ku8q16"
	datas["smallR"] = "u3s45o"
	datas["middleR"] = "syv7ug"
	datas["BigR"] = "imm6sz"
	datas["Buy 60 golds"] = "78vw8z"
	datas["Buy 300 golds"] = "yyaokw"
	datas["Buy 680 golds"] = "cyiurm"
	datas["Buy 980 golds"] = "wg03uq"
	datas["Buy 1280 golds"] = "58gazh"
	datas["Buy 1980 golds"] = "2oyddq"
	datas["Buy 3280 golds"] = "872a10"
	datas["Buy 6480 golds"] = "yfpf99"
	datas["Buy 120 golds"] = "yevirn"
	local args = {
		eventName = datas[str]
	}

	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "uploadDatas",{datas[str]})
end

function sdk_setEnterInfo()
	if FAXINGNAME ~= "shandian" then
		return
	end
	local guiname = GuildCache.myGuildData.name or ""
	local str = 	g_sdkUserId ..","
			..g_player.lv ..","
			..g_player.name ..","
			..g_server_name	 	..","
			..g_player.vipLv	 	..","
			..g_serverid 		..","
			..guiname	..","
			..g_player.diamond
	print("设置角色信息",setRoleInfo)
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "setRoleInfo",{str})
end
--mai ok
function sdk_MisOk()
	if FAXINGNAME ~= "shandian" then
		return
	end

	local datas = {}
	datas["install"] = "6qmu6c"
	datas["login"] = "g6c1dx"
	datas["create_character"] = "mul942"
	datas["secondary_retention"] = "2faehd"
	datas["3days_retention	"] = "kibyil"
	datas["click_store"] = "p48x4s"
	datas["marriage"] = "q5rcf6"
	datas["Bounty mission"] = "fmtewc"
	datas["Trial lord"] = "iszg1r"
	datas["level_9"] = "9zhuip"
	datas["level_30"] = "xvpwai"
	datas["level_40"] = "ccdifm"
	datas["level_50"] = "2efabv"
	datas["level_60"] = "7ch9s4"
	datas["level_70"] = "sb92yy"
	datas["level_80"] = "hcqtrl"
	datas["level_90"] = "kzwaec"
	datas["level_100"] = "efi3ns"
	datas["first_charge"] = "ku8q16"
	datas["smallR"] = "u3s45o"
	datas["middleR"] = "syv7ug"
	datas["BigR"] = "imm6sz"
	datas["Buy 60 golds"] = "78vw8z"
	datas["Buy 300 golds"] = "yyaokw"
	datas["Buy 680 golds"] = "cyiurm"
	datas["Buy 980 golds"] = "wg03uq"
	datas["Buy 1280 golds"] = "58gazh"
	datas["Buy 1980 golds"] = "2oyddq"
	datas["Buy 3280 golds"] = "872a10"
	datas["Buy 6480 golds"] = "yfpf99"
	datas["Buy 120 golds"] = "yevirn"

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
		datas[str],
		string.format("%0.2f",g_amount),
		string.upper(g_currency)
	}
	dump(args)
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "uploadMDatas",{table.concat(args,",")})
	g_sdk_uploadDatasByServer(str)
end

function sdk_showUserCenter()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "showUserCenter")
end

function sdk_showService()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "showService",{""})
end

function sdk_finishTaskUpload()
	if FAXINGNAME ~= "shandian" then
		return
	end
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "finishTask",{"9zhuip"})
end


function sdk_createRoleUpload()
	if FAXINGNAME ~= "shandian" then
		return
	end
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "createRoleUpload",{"mul942"})
end

function sdk_fbshare()
	if FAXINGNAME == "moya" then
		luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "showFB", {g_player.id..'_'..g_serverid})
	end
end
-- 五星好评
function sdk_activitytoFiveStar()
	GameUserDefault.setString("fivestar_"..g_player.id,"true")
	if g_manager:find("UIFiveStar") then
		g_manager:find("UIFiveStar"):isgetawrad()
	end

end


function sdk_save_userdata()
	GameUserDefault.saveLocalData("UserDataCacheInfo",UserDataCache.playinfo)
end


function sdk_pause_all_Sound( ... )
	AudioUtils.pauseAll()
	if g_manager and g_manager:find("UIHook") then
		g_is_game_back_in = true
		g_manager:find("UIHook"):paseBgAciton()
	end
end

function sdk_resumeAll_Sound( ... )
	AudioUtils.resumeAll()
	if g_manager and g_manager:find("UIHook") then
		g_is_game_back_in = false
		g_manager:find("UIHook"):gameBackIn()
	end
end


function getIsLiuhaiping()
	-- luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "iPhoneIsLiuhai")
	sdk_initBangs()
end

function setIsLiuhaiping(isliuhaiping)
	-- if isliuhaiping == "isliuhaiping" then
	-- 	isliuhaiping = true
	-- end
end

function sdk_begin_game( ... )
	release_print("开始载入游戏 界面g_openDlgWithName  logo ")
	g_openDlgWithName("Logo"):playAcitonHealthyEnd()
end

function sdk_show_service(data)
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "showService",{data.url..data.key})
end

function sdk_is_in_wifi()
	local ok ,inWifi = luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "isInWifi",{},"()Z")
	return inWifi
end

function sdk_show_no_qq( ... )
	g_showTipsById(2222)
end

function sdk_getBangsSize()
	if _bangsSize and _bangsSize == 0 then
		_bangsSize = 44
	end
	return _bangsSize or 44
end

function sdk_initBangs()
	local curVersion = '1.2.13'
	local bigVersion = g_getBigVersionId()--安装包版本
	print(bigVersion)
	local higherVersion = false
	if bigVersion and curVersion and string.utf8len(bigVersion)>0 and string.utf8len(curVersion)>0 then
		local bigVersionList = string.split(bigVersion, ".")
		local bigCurVersion = string.split(curVersion, ".")
		for i=1,3 do
			if tonumber(bigVersionList[i]) > tonumber(bigCurVersion[i]) then
				higherVersion = true
				break
			elseif tonumber(bigVersionList[i]) < tonumber(bigCurVersion[i]) then
				higherVersion = false
				break
			end
		end
	end
	print(higherVersion,"higherVersion111111111111111111111111111111")
	if higherVersion then
		-- className_ = "org/cocos2dx/lua/AppActivity"
		-- methodName_ = 'isBangs'
		-- luajava_ = require("cocos.cocos2d.luaj")
		-- signs_ = "()Z"

		-- local ok , ret =  luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "isBangs")
		-- -- luajava_.callStaticMethod(className_,methodName_,{},signs_)
		-- print(debug.traceback())
		-- print(ok,ret)
		-- if ok then
		--     isliuhaiping = ret
		--     print("isliuhaiping",isliuhaiping)
		--     if isliuhaiping then
		--         -- methodName_ = 'getBangsSize'
		--         -- signs_ = "()I"
		--         ok , ret = luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "getBangsSize")
		--         if ok then
		--             _bangsSize = ret
		--         end
		--     end
		-- end

		className_ = "org/cocos2dx/lua/AppActivity"
		methodName_ = 'isBangs'
		luajava_ = require("cocos.cocos2d.luaj")
		signs_ = "()Z"

		local ok , ret = luajava_.callStaticMethod(className_,methodName_,{},signs_)
		if ok then
			isliuhaiping = ret
			if isliuhaiping then
				methodName_ = 'getBangsSize'
				signs_ = "()I"
				ok , ret = luajava_.callStaticMethod(className_,methodName_,{},signs_)
				if ok then
					_bangsSize = ret
				end
			end
		end
	end
end


function sdk_getObbPath()
	luaj.callStaticMethod("org.cocos2dx.lua.AppActivity", "getObbPath")
	return true
end

function sdk_setObbPath(str)
	print("获得了obb地址:",str,"-----")
	dump(str)
	g_obb_path = str
	if g_checkNeedUILoadResource() then
		g_openDlgWithName("UILoadResouse")
	else
		g_getUpdateResHttpInfo()
	end
end

return SdkManager