
cc.FileUtils:getInstance():setPopupNotify(false)

cc.FileUtils:getInstance():addSearchPath("src/")
cc.FileUtils:getInstance():addSearchPath("res/")
cc.FileUtils:getInstance():addSearchPath("./src/")
cc.FileUtils:getInstance():addSearchPath("./res/")

local writablePath = cc.FileUtils:getInstance():getWritablePath()
local searchPaths = cc.FileUtils:getInstance():getSearchPaths()
local searchPathsNew = {}



table.insert(searchPathsNew,writablePath.."src/")
table.insert(searchPathsNew,writablePath.."res/")
table.insert(searchPathsNew,writablePath)
table.insert(searchPathsNew,writablePath)

for i,v in ipairs(searchPaths) do
	table.insert(searchPathsNew,v)
end

cc.FileUtils:getInstance():setSearchPaths(searchPathsNew)

cc.FileUtils:getInstance():addSearchPath(writablePath.."resource/res/")
cc.FileUtils:getInstance():addSearchPath(writablePath.."resource/src/")
cc.FileUtils:getInstance():addSearchPath(writablePath.."resource/")

function msplit(input, delimiter)
    input = tostring(input)
    delimiter = tostring(delimiter)
    if (delimiter=='') then return false end
    local pos,arr = 0, {}
    -- for each divider found
    for st,sp in function() return string.find(input, delimiter, pos, true) end do
        table.insert(arr, string.sub(input, pos, st - 1))
        pos = sp + 1
    end
    table.insert(arr, string.sub(input, pos))
    return arr
end

function checkHaveFileCreate(path)
    local pathToSave = cc.FileUtils:getInstance():getWritablePath()
    local dirPath = pathToSave
    local datas = msplit(path,"/")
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

function checkResNeedReplay(path)
    if cc.FileUtils:getInstance():isFileExist(path) then
        return
    end
    if not g_duizhaobiao then
        return
    end
    for i,v in ipairs(g_duizhaobiao) do
        if string.find(v.now,path) then
            checkHaveFileCreate(v.now)
            if cc.FileUtils:getInstance():isFileExist(v.new) then
                cc.ZipUtils:DecryptStrFile(v.new,cc.FileUtils:getInstance():getWritablePath()..v.now,AllKEY,v.twoKey)
            end
            return
        end
    end
    
    
end


function g_module(path)
    local fullpaths = msplit(path,".")
    fullpaths = table.concat( fullpaths, "/")
    fullpaths = fullpaths ..".lua"
    checkResNeedReplay(fullpaths)
    if cc.FileUtils:getInstance():isFileExist(fullpaths) then
        return module (path)
    end

    local tab = msplit(path,".")
    local str = {}
    for i,v in ipairs(tab) do
        if v == "src" then
            table.insert(str,"src")
        elseif v == "res" then
            table.insert(str,"res")
        else

            if string.find(v,"%l") then
                table.insert(str,cc.ZipUtils:EncryptStr(v,AESKEY))
            else
                table.insert(str,v)
            end
        end
    end
    
    local newStr = table.concat( str, ".")
    return module (newStr)

end

function g_requireDataByDecode(path)
    local fullpaths = path..".lua"
    checkResNeedReplay(fullpaths)
    if cc.FileUtils:getInstance():isFileExist(fullpaths) then
        return require (path)
    end

    local tab = msplit(path,"/")
    local str = {}
    for i,v in ipairs(tab) do
        if v == "src" then
            table.insert(str,"src")
        elseif v == "res" then
            table.insert(str,"res")
        else

            if string.find(v,"%l") then
                table.insert(str,cc.ZipUtils:EncryptStr(v,AESKEY))
            else
                table.insert(str,v)
            end
        end
    end
    
    local newStr = table.concat( str, ".")
    print("path",path)
    return require (newStr)
end

function g_requireByDecode(path)
    local fullpaths = msplit(path,".")
    fullpaths = table.concat( fullpaths, "/")
    fullpaths = fullpaths ..".lua"
    checkResNeedReplay(fullpaths)
    if g_is_ios_check and string.find(fullpaths, "app/") then
        local rplurl = string.gsub(fullpaths,"app/","appi/")
        checkResNeedReplay(rplurl)
        if cc.FileUtils:getInstance():isFileExist(rplurl) then
            return require (rplurl)
        end
    end
	if cc.FileUtils:getInstance():isFileExist(fullpaths) then
		return require (path)
	end

    local tab = msplit(path,".")
    local str = {}
    for i,v in ipairs(tab) do
        if v == "src" then
            table.insert(str,"src")
        elseif v == "res" then
            table.insert(str,"res")
        else

            if string.find(v,"%l") then
                table.insert(str,cc.ZipUtils:EncryptStr(v,AESKEY))
            else
                table.insert(str,v)
            end
        end
    end
    
    local newStr = table.concat( str, ".")
    print("path",path)
    return require (newStr)
end

function g_packageloadedBydecode(path)
    local tab = msplit(path,".")
    local str = {}
    for i,v in ipairs(tab) do
        if v == "src" then
            table.insert(str,"src")
        elseif v == "res" then
            table.insert(str,"res")
        else
            if string.find(v,"%l") then
                table.insert(str,cc.ZipUtils:EncryptStr(v,AESKEY))
            else
                table.insert(str,v)
            end
        end
    end
    
    local newStr = table.concat( str, ".")
    package.loaded[path] = nil
    package.loaded[newStr] = nil
end

AllKEY = "NVUIFHGAERWOBT"
YINGSHENAME = "GBAOWSEBOT"
cc.ZipUtils:setAesKey(AESKEY)

if cc.FileUtils:getInstance():isFileExist("src/duizhaobiao") then
else
    cc.FileUtils:getInstance():createDirectory(cc.FileUtils:getInstance():getWritablePath().."src")
    cc.ZipUtils:DecryptStrFile("src/"..YINGSHENAME,cc.FileUtils:getInstance():getWritablePath().."src/duizhaobiao",AllKEY,"")
end
g_duizhaobiao = cc.FileUtils:getInstance():getStringFromFile("src/duizhaobiao")
if g_duizhaobiao ~= nil and g_duizhaobiao ~= "" then
    g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
else
    g_duizhaobiao = {}
end
if #g_duizhaobiao == 0 then
	cc.ZipUtils:DecryptStrFile("src/"..YINGSHENAME,cc.FileUtils:getInstance():getWritablePath().."src/duizhaobiao",AllKEY,"")
	g_duizhaobiao = cc.FileUtils:getInstance():getStringFromFile("src/duizhaobiao")
	g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
	if g_duizhaobiao ~= nil and g_duizhaobiao ~= "" then
	    g_duizhaobiao = loadstring("return " .. g_duizhaobiao)()
	else
	    g_duizhaobiao = {}
	end

end

g_requireByDecode "src.config"
g_requireByDecode "src.cocos.init"




local function main()
	local function rmdir(path)
	    if CCFileUtils:getInstance():isDirectoryExist(path) then
	        local function _rmdir(path)
	            local iter, dir_obj = lfs.dir(path)
	            while true do
	                local dir = iter(dir_obj)
	                if dir == nil then break end
	                if dir ~= "." and dir ~= ".." then
	                    local curDir = path..dir
	                    local mode = lfs.attributes(curDir, "mode") 
	                    if mode == "directory" then
	                        _rmdir(curDir.."/")
	                    elseif mode == "file" then
	                        os.remove(curDir)
	                    end
	                end
	            end
	            local succ, des = os.remove(path)
	            if des then print(des) end
	            return succ
	        end
	        _rmdir(path)
	    end
	    return true
	end


	local function isBigVersion(bigVersion, curVersion)
	    if bigVersion and curVersion and string.utf8len(bigVersion)>0 and string.utf8len(curVersion)>0 then
	        local bigVersionList = msplit(bigVersion, ".")
	        local bigCurVersion = msplit(curVersion, ".")

	        for i=1,3 do
	            if tonumber(bigVersionList[i]) > tonumber(bigCurVersion[i]) then
	                return true
	            elseif tonumber(bigVersionList[i]) < tonumber(bigCurVersion[i]) then
	                return false
	            end
	        end
	    end
	    return false
	end
    
    if device.platform == "ios" then
    else

        local curVersion = cc.FileUtils:getInstance():getStringFromFile("version")
        local bigVersion = 0
        if cc.FileUtils:getInstance():isFileExist("src/version_big") then
            bigVersion = cc.FileUtils:getInstance():getStringFromFile("version_big")
        else
            bigVersion = cc.FileUtils:getInstance():getStringFromFile(cc.ZipUtils:EncryptStr("version_big",AESKEY))
        end
    	print("-----to isBigVe-----",isBigVersion(bigVersion, curVersion),bigVersion,curVersion)
        if isBigVersion(bigVersion, curVersion) then   --todo删除缓存
            local pathToSave = cc.FileUtils:getInstance():getWritablePath()
            rmdir(pathToSave.."src/")
            rmdir(pathToSave.."res/")
            print("----11---移除本地缓存")
            g_versonByRemove = bigVersion
            cc.UserDefault:getInstance():setStringForKey("GameBigVersion",bigVersion)
            cc.UserDefault:getInstance():setStringForKey("current-version-codezd",bigVersion)
        end

        if  bigVersion ~= cc.UserDefault:getInstance():getStringForKey("GameBigVersion") and cc.UserDefault:getInstance():getStringForKey("GameBigVersion") ~= "" then
            local pathToSave = cc.FileUtils:getInstance():getWritablePath()
            rmdir(pathToSave.."src/")
            rmdir(pathToSave.."res/")
            print("----222---移除本地缓存",bigVersion)
            g_versonByRemove = bigVersion
            cc.UserDefault:getInstance():setStringForKey("current-version-codezd",bigVersion)
        end

        cc.UserDefault:getInstance():setStringForKey("GameBigVersion",bigVersion)
    end
	cc.Director:getInstance():setDisplayStats(CC_SHOW_FPS)
    cc.Director:getInstance():setAnimationInterval(1/55)
	g_requireByDecode("app.MyApp"):create():run()
end

local status, msg = xpcall(main, __G__TRACKBACK__)
if not status then
    realase_print(msg)
end
