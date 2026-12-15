local UILoadResouse = class("UILoadResouse",UIBase)

function UILoadResouse:onInit()
	print("create className: UILoadResouse")
	g_is_ios_check = true
	loadTabToKeyTab("TAB_Update")
	self.logoImage = ccui.ImageView:create(g_getdecode("res/images/login_bg2.png"))
	self.logoImage:setContentSize(display.width, display.height)
	self.logoImage:setPosition(cc.p(display.width/2, display.height/2))
	self:addChild(self.logoImage)

	local text = ccui.Text:create()
	text:setFontName(g_getdecode("res/font/fangzheng.ttf"))
	text:setString(g_tab("TAB_Update",4, "s_Describe_cn"))
	text:setPosition(display.width/2,160)
	text:setFontSize(20)
	self:addChild(text)

	self.textPercent = ccui.Text:create()
	self.textPercent:setFontName(g_getdecode("res/font/fangzheng.ttf"))
	self.textPercent:setAnchorPoint(1, 0.5)
	self.textPercent:setString("0%")
	self.textPercent:setPosition(615,87)
	self.textPercent:setFontSize(20)
	self:addChild(self.textPercent)

	self.loadingImg = g_createImage("res/icon/UIUpdate/update_1.png")
	self.loadingImg:setPosition(display.width/2,120)
	self:addChild(self.loadingImg)

	self.loading = ccui.LoadingBar:create(g_getdecode("res/icon/UIUpdate/update_2.png"),0,0)
	self.loading:setPosition(display.width/2,120)
	self:addChild(self.loading)

	-- if g_is_ios_check then
	-- 	self.loadingImg:hide()
	-- 	self.loading:hide()
	-- 	self.textPercent:hide()
	-- 	text:hide()
	-- end
	self.loadingMax = 0
	self.nowLoading = 0

	self.loadingMax =  self.loadingMax + 100

	--解压上次热更没有解压的包
	self:delayFunc(handler(self,self.beginObbZip))
	
end

function UILoadResouse:beginObbZip( ... )
	if device.platform == "android" and FAXINGNAME ~= 'moya' and FAXINGNAME ~= "xmttw2" then
		if g_obb_path then
			local writablePath = cc.FileUtils:getInstance():getWritablePath()
			-- local obbEnZipPath = cc.FileUtils:getInstance():getWritablePath().."obbrpack"
			-- local obbDeZipPath = cc.FileUtils:getInstance():getWritablePath().."obbtemp.zip"
			if string.find(g_obb_path,"obb") then
				-- release_print("========解压缩路径",g_obb_path)
				-- release_print("========释放路径",writablePath)
				local zipb = cc.ZipUtils:unCompressObb(g_obb_path,writablePath)
				-- dump(zipb)			
			end
		    release_print("isEnterLoading----------")
			self.isEnterLoading = true
			self.nowLoading = self.nowLoading + 100
			self:updateLoadingBar()
			self:beginLoading()
		end
	else
		self.isEnterLoading = true
		self.nowLoading = self.nowLoading + 100
		self:updateLoadingBar()
		self:beginLoading()
	end
end

function UILoadResouse:zipLast()
	local writablePath = cc.FileUtils:getInstance():getWritablePath()
    if cc.FileUtils:getInstance():isFileExist("cocos2dx-update-temp-package.zip") then
        cc.ZipUtils:unCompress(writablePath.."cocos2dx-update-temp-package.zip","")
    end

	g_scheduleNodeAction(self,function ( ... )
		g_getUpdateResHttpInfo()
	end)
end

function UILoadResouse:beginLoading()
	print("--os.clock(",socket.gettime())
	self:checkAllPngAndPlist()
	if device.platform == "windows" or device.platform == "android" then
		self.pngPaths = {}
	else
		self.pngPaths = {}
	end
	self.loadingMax = self.loadingMax + 100 + #self.needReplaceRes + #self.pngPaths


	print("--os.clock(",socket.gettime(),#self.needReplaceRes)

	-- if g_is_ios_check then
	-- 	for i,info in ipairs(self.needReplaceRes) do
	-- 		if cc.FileUtils:getInstance():isFileExist(info.now) then
	-- 		else
	-- 			self:checkHaveFileCreate(info.now)
	--             if cc.FileUtils:getInstance():isFileExist(info.new) then
	-- 	        	cc.ZipUtils:DecryptStrFile(info.new,cc.FileUtils:getInstance():getWritablePath()..info.now,AllKEY,info.twoKey)
	--             end
	-- 	    end
	-- 	end
	-- 	self:zipLast()
	-- else
		self.nowLoading = self.nowLoading + 100
		self:updateLoadingBar()
		local func = function (index)
			for i=index,index + 50 do
				local info = self.needReplaceRes[i]
				if not info then
					break
				end

				if cc.FileUtils:getInstance():isFileExist(info.now) then
				else
					self:checkHaveFileCreate(info.now)
		            if cc.FileUtils:getInstance():isFileExist(info.new) then
			        	cc.ZipUtils:DecryptStrFile(info.new,cc.FileUtils:getInstance():getWritablePath()..info.now,AllKEY,info.twoKey)
		            end
			    end
			end
	        self.nowLoading = self.nowLoading + 50
		end

		if device.platform == "windows" then
			self:delayFunc(handler(self,self.beginLoadingPng))
		elseif device.platform == "android" and (FAXINGNAME == 'moya' or FAXINGNAME == "xmttw2") then 
			g_loadingFunc(self,self.needReplaceRes,1,func,handler(self,self.updateLoadingBar),handler(self,self.zipLast),50)
		elseif device.platform == "android" then
			self:delayFunc(handler(self,self.beginLoadingPng))
		else
			g_loadingFunc(self,self.needReplaceRes,1,func,handler(self,self.updateLoadingBar),handler(self,self.zipLast),50)
		end
	-- end

end


function UILoadResouse:beginLoadingPng()
	local func = function (index)
		for i=index,index + 10 do
			local info = self.pngPaths[i]
			if not info then
				break
			end
			display.loadImage(self.pngPaths[i].now)
		end
        self.nowLoading = self.nowLoading + 10
	end
	g_loadingFunc(self,self.pngPaths,1,func,handler(self,self.updateLoadingBar),handler(self,self.zipLast),10)
	
end

function UILoadResouse:updateLoadingBar()
	local percent = math.min(100,self.nowLoading*100/self.loadingMax)
	self.loading:setPercent(percent)
	self.textPercent:setString(string.format("%0.2f",percent).."%")
end

function UILoadResouse:checkHaveFileCreate(path)
    local pathToSave = cc.FileUtils:getInstance():getWritablePath()
    local dirPath = pathToSave
    local datas = string.split(path,"/")
    for i,v in ipairs(datas) do
        if i == 1 then
            dirPath = dirPath..v
        else
            dirPath = dirPath.."/"..v
        end
        if i ==#datas then
            break
        end
        if cc.FileUtils:getInstance():isFileExist(dirPath) then
        else
            cc.FileUtils:getInstance():createDirectory(dirPath)
        end
    end
end


function UILoadResouse:checkAllPngAndPlist()
	self.needReplaceRes = {}
 	for i,v in ipairs(g_duizhaobiao) do
        if cc.FileUtils:getInstance():isFileExist(v.now) then

 		elseif string.find(v.now,"res/icon/ItemSmall/") then
 			table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/plist/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/common_bg/") then
            table.insert(self.needReplaceRes,v)
        -- elseif string.find(v.now,"res/ccs/") then
        --     table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/icon/ActivitySkin/") then
        	table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/icon/HeroQuality/") then
        	table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/Support/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/TipsQuality/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIActivityBg/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIActivityNewHero/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIAttribute/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIChampion/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIContest/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIFight/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIGuild/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIIsland/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIMain/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIMaze/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UISeverFightMain/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UISvip/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITitle/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITower/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITowerChoice/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITreasureSuit/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITowerPur/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UITreasure/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIUpdate/") then
			table.insert(self.needReplaceRes,v)
		elseif string.find(v.now,"res/icon/UIWarMain/") then
       		table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/firstfight/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/imagesi/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/plisti/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/common_bgi/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/ccsi/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/iconi/") then
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/fnt/") then 
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/slizhi/") then 
            table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/images/") then
        	table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/maps/") then
        	table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"res/mapsi/") then
        	table.insert(self.needReplaceRes,v)
        elseif string.find(v.now,"src/") then 
        	if string.find(v.now,"src/data/") then 
	        elseif string.find(v.now,"src/datai/") then 
	        elseif string.find(v.now,"src/version") then
	        elseif string.find(v.now,"src/main") then
	        else
        		table.insert(self.needReplaceRes,v)
        	end
        end
    end
    
	g_checkResNeedReplay("res/uieffect/uieffect_1_1.png")
	g_checkResNeedReplay("res/uieffect/uieffect_119_1.png")
	g_checkResNeedReplay("res/uieffect/uieffect_98_1.png")
	g_checkResNeedReplay("res/uieffect/uieffect_134_1.png")

end

return UILoadResouse