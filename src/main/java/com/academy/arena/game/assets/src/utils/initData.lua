local data = {}
local A = {}
local B = {}
g_nf1 = -1 -- 原始的  字段文件 {[1] = "i_mapid"}
g_nf2 = -2 -- 转换为map 字段文件 {"i_mapid" = 1} 
local G = _G 

local function addRequire(path,isA,ignorePrint)
    local l = string.split(path, ".")
    local name = l[#l]
    if isA then 
        A[name] = true 
    end
    if ignorePrint then 
        B[name] = true 
    end 
    data[name] = table.concat(l,"/")
end  

function memoize (f)
    local mem = {} -- 缓存化表
    setmetatable(mem, {__mode = "kv"}) -- 设为弱表
    return function (x) -- ‘f’缓存化后的新版本
        local r = mem[x]
        if r == nil then --没有之前记录的结果？
            r = f(x) --调用原函数
            mem[x] = r --储存结果以备重用
        end
        return r
    end
end 

loadstring = memoize(loadstring)


local function printTableError(tabName,str)
    if not B[tabName] then 
        print("data init  printTableError  "..str)
    end 
end 

-- 数组 转 map 
function tabToMap(t)
    local m = {}
    for i,v in ipairs(t) do 
        m[v] = i
    end 
    return m 
end

local function changeData(name)
    local d = G[name]
    if d and not d[g_nf2] then 
        d[g_nf2] = tabToMap(d[g_nf1])
    end 
end 

local function addData(name)
    local path = data[name]
    if path then  
        data[name] = nil 
        g_requireDataByDecode(path)
    end 
    changeData(name)
end 

-- 通过加载多个表格 获得完整表格数据 
local function loadCompleteT(name,index,isYield)

    local path = data[name] 

    if not path then
        print("loadCompleteT=path==",name)

        return 
    end 

    if not index then 
        index = 1 
    end 
    path = path.."_"..index
    local isPath = g_isFileExist(path..".luac")
    if not isPath then
        isPath = g_isFileExist(path..".lua")
    end
    if NODECODE and cc.FileUtils:getInstance().isDataFileExist then
        isPath = cc.FileUtils:getInstance():isDataFileExist(path..".lua")
    end
    if isPath then 
        index = index or 0 
        g_requireDataByDecode(path)  
     
        if isYield then 
            --print_t({"loadCompleteT  --------------",path})
            coroutine.yield()
        end 

        return loadCompleteT(name,index+1,isYield) 
    end

    --[[if not index then 
        return loadCompleteT(name,1) 
    end]]
    

    data[name] = nil 
    changeData(name)
end 

function g_tabInit()
    local time = socket:gettime()
    for name,_ in pairs(data) do 
        if A[name] then 
            A[name] = nil 
            loadCompleteT(name,nil,true)
            coroutine.yield()
        end 
    end 
end

local function g_findTableIsValue(...)
    local args = {...}
    local t = args[1]
    local value = nil
    table.remove(args,1)
    -- local max = #args
    if t then
        for i,v in ipairs(args) do
            value = t[v]
            if not value then
                return nil
            end
            t = value
        end
    end
    return value
end
local function indexData(tabName,index) 

    local data = G[tabName]
    local iData = g_findTableIsValue(data,index) 
    if iData then 
        if iData[1] then -- 判断是否为 list 类型表 转为 key 表 
            local _nameField = data[g_nf1]
            local newList = {}--clone(data[-1])
            local k = nil 
            for i,v in ipairs(iData) do
                k = _nameField[i]
                newList[k] = v 
            end 
            iData = nil 
            data[index] = nil 
            data[index] = newList
        end
        local value = data[index] 
        return value 
    end 

    -- if index ~= 0 then
    --     print(tabName.."表，找不到id"..index)
    --     print(debug.traceback())
    -- end
    return 
end

local function tabField(tabName,index,nField)

    local iData = indexData(tabName,index)
    if not iData then 
        -- if index ~= 0 then
        --     print(tabName.."表，找不到id"..index)
        --     print(debug.traceback())
        -- end
        return 
    end 

    local value = iData[nField]
    if not value then 
        local str = string.format("配置表问题,table=%s,ID=(%s),没有字段名%s,请检测配置表",tabName,index,nField)
        printTableError(tabName,str)
        print(debug.traceback())
    end 

    return value 
end 

function g_tab(tabName,index,nField,_type) 
    g_readyload_tabs = g_readyload_tabs or {}
    
    if not g_readyload_tabs[tabName] then
        g_readyload_tabs[tabName] = 1
        if _type then
            loadLocalTabToKeyTab(tabName)
        else
            loadTabToKeyTab(tabName)
        end
    end
    -- loadCompleteT(tabName) 
    if index and type(index) == "number" and index<0 then
        return nil 
    end 
    if index and nField then  -- 获得一个具体的字段
        return tabField(tabName,index,nField)
    elseif index then -- 获得这一行的数据 
        return indexData(tabName,index) 
    else -- 获得表 
        local data = G[tabName]
        return data
    end 
end


--遍历表 创建有效序列数据表 返回值为数组表 [大表慎用]
function g_tabSrc(tabName, mode,_type)	--mode = 1转出来的是key表 否则转出来的是数组 表
    tabName = tabName
    g_readyload_tabs = g_readyload_tabs or {}
    if not g_readyload_tabs[tabName] then
        g_readyload_tabs[tabName] = 1
         if _type then
            loadLocalTabToKeyTab(tabName)
        else
            loadTabToKeyTab(tabName)
        end
    end
    if mode == nil then
        if LocalData and LocalData.myLocalDatas[tabName] and LocalData.myLocalDatas[tabName][0] then
            return LocalData.myLocalDatas[tabName][0]
        end
    else
        if LocalData and LocalData.myLocalDatas[tabName] and LocalData.myLocalDatas[tabName][1] then
            return LocalData.myLocalDatas[tabName][1]
        end
    end

	local tbRes = {}
	local tbSrc = g_tab(tabName)
    if not tbSrc then
        print("tabName========",tabName)
    end    
	for k, v in pairs(tbSrc) do
		if k > 0 then
			local dt = g_tab(tabName, k)
            dt.id = k
			if mode == 1 then
				tbRes[k] = dt
			else
				table.insert(tbRes, dt)
			end
		end
	end
    if mode ~= 1 then
        table.sort(tbRes,function (a,b)
            return a.id < b.id
        end)
    end
    LocalData.myLocalDatas[tabName] = LocalData.myLocalDatas[tabName] or {}
    if mode == nil then
        if LocalData and not LocalData.myLocalDatas[tabName][0] then
            LocalData.myLocalDatas[tabName][0] = tbRes
        end
    else
        if LocalData and not LocalData.myLocalDatas[tabName][1] then
            LocalData.myLocalDatas[tabName][1] = tbRes
        end
    end
            
	return tbRes
end


function g_dataField(data,index,nField)
    local nameField = data[g_nf2]
    return g_findTableIsValue(data,index,nameField[nField])
end 

-- 获取全路径
function g_getFullPathForFilename(fileName) 
    return cc.FileUtils:getInstance():fullPathForFilename(fileName)
end 

-- 是否有正确的文件在路径里面
function g_isFullPathForFilename(fileName)
    if not fileName or fileName=="" then 
        return false
    end
    local fullPath = g_getFullPathForFilename(fileName) 
    if fullPath=="" then 
        return false 
    end 
    return true,fullPath 
end 

function loadTabToKeyTab(name)
    local path = "src.data." .. name
    local pathDir ="src/data/"..name 
    g_language = g_language or device.language
    if g_language ~= "cn" then
        path = "src.data"..g_language.."." .. name
        pathDir = "src/data"..g_language.."/"..name  
    end
    if G_DATA_PATH and G_DATA_PATH ~= "" then
        path = string.gsub(path,"data",G_DATA_PATH.."data")
        pathDir = string.gsub(pathDir,"data",G_DATA_PATH.."data")
    end
    if g_is_ios_check then
        path = "src.datai." .. name
        pathDir = "src/datai/" .. name
    end
    if NODECODE and not cc.FileUtils:getInstance():isFileExist(pathDir..'_1.lua') and cc.FileUtils:getInstance():isDataFileExist(pathDir..'_1.lua') then
        local tabName = name
        print("loadTabToKeyTab ..." .. path)
        addRequire(path)  --路径表
        loadCompleteT(tabName)
        return
    end
    if not g_isFileExist(pathDir..'_1.lua') then
        path = "src.data." .. name
        pathDir = "src/data/"..name 
    end

    local tabName = name
    print("loadTabToKeyTab ..." .. path)
    addRequire(path)  --路径表
    loadCompleteT(tabName)
end

function loadLocalTabToKeyTab(name)
    local path = "src.local." .. name
    local tabName = name
    print("loadLocalTabToKeyTab ..." .. path)
    addRequire(path)  --路径表
    loadCompleteT(tabName)
end

function initLocalDatasTab()
 --    loadTabToKeyTab("Monster")
 --    loadTabToKeyTab("Hero")
 --    loadTabToKeyTab("Skill")
 --    loadTabToKeyTab("Effect")
 --    loadTabToKeyTab("ShakeScreen")
 --    loadTabToKeyTab("Item")
 --    loadTabToKeyTab("RoleExp")
 --    loadTabToKeyTab("Describe")
 --    loadTabToKeyTab("Level")
 --    loadTabToKeyTab("Chapter")
 --    loadTabToKeyTab("GlobleValue")
 --    loadTabToKeyTab("Drop")
 --    loadTabToKeyTab("OpenFunction")
 --    loadTabToKeyTab("HeroExp")
 --    loadTabToKeyTab("RestraintRelationship")
 --    loadTabToKeyTab("Error")
 --    loadTabToKeyTab("BreakThrough")
 --    loadTabToKeyTab("Character")
 --    loadTabToKeyTab("Lot")
 --    loadTabToKeyTab("Attribute")
 --    loadTabToKeyTab("Advance")
 --    loadTabToKeyTab("Star")
 --    loadTabToKeyTab("Rune")
 --    loadTabToKeyTab("RuneStar")
 --    loadTabToKeyTab("Evolution")
 --    loadTabToKeyTab("Color")
 --    loadTabToKeyTab("Shop")
 --    loadTabToKeyTab("GuildAuthority")
 --    loadTabToKeyTab("Guild")
 --    loadTabToKeyTab("WildCatch")
 --    loadTabToKeyTab("RandomName")
 --    loadTabToKeyTab("Role")
 --    loadTabToKeyTab("GuildBuild")
 --    loadTabToKeyTab("HuntMain")
 --    loadTabToKeyTab("HuntPM")
 --    loadTabToKeyTab("Instance")
 --    loadTabToKeyTab("ArenaAwardEveryday")
 --    loadTabToKeyTab("Loading")
 --    loadTabToKeyTab("SimpleShop")
 --    loadTabToKeyTab("Source")    
 --    loadTabToKeyTab("GuildLevel")
 --    loadTabToKeyTab("WildCatchPetDiscover")
	-- loadTabToKeyTab("HandBook")
 --    loadTabToKeyTab("GoldCoin")
 --    loadTabToKeyTab("ClimbTower")
 --    loadTabToKeyTab("GuildWarCraft")
 --    loadTabToKeyTab("GuildRank")
 --    loadTabToKeyTab("GuildScore")
 --    loadTabToKeyTab("StrongerBecome")
 --    loadTabToKeyTab("StrongerClass")
 --    loadTabToKeyTab("MythBoss")
 --    loadTabToKeyTab("OpenSystem")
 --    loadTabToKeyTab("GuildSkill")
 --    loadTabToKeyTab("SearchRocket")
 --    loadTabToKeyTab("DailyMission")
	-- loadTabToKeyTab("Achievement")     
 --    loadTabToKeyTab("RookieGuide")    
 --    loadTabToKeyTab("ResourcesCombat")    
 --    loadTabToKeyTab("Medal")     
 --    loadTabToKeyTab("MedalChallenge")  
 --    loadTabToKeyTab("DailyActive")  
 --    loadTabToKeyTab("RookieGuideSpecial")  
	-- loadTabToKeyTab("FirstFightDialogue")  
 --    loadTabToKeyTab("FirstFightHero")  
 --    loadTabToKeyTab("FirstFightPlay")  
 --    loadTabToKeyTab("FirstFightBubble")  
 --    loadTabToKeyTab("AdventureMission")  
 --    loadTabToKeyTab("AdventureType")
 --    loadTabToKeyTab("AdventureStarDrop")
 --    loadTabToKeyTab("Vip")
 --    loadTabToKeyTab("CampJump")
 --    loadTabToKeyTab("RookieGuidLv")
 --    loadTabToKeyTab("Music")
 --    loadTabToKeyTab("ActivityClientRule")
 --    loadTabToKeyTab("ActivityDescribe")
 --    loadTabToKeyTab("SigninReward")
 --    loadTabToKeyTab("ActivityClassify")
 --    loadTabToKeyTab("ActivityOpen")
 --    loadTabToKeyTab("ActivityStar")
 --    loadTabToKeyTab("CharacterImage")
 --    loadTabToKeyTab("HeadPortrait")
 --    loadTabToKeyTab("Protagonist")
 --    loadTabToKeyTab("ActivitySevendays")
 --    loadTabToKeyTab("LoadingPic")
 --    loadTabToKeyTab("ChatFace")
 --    loadTabToKeyTab("Rule")
 --    loadTabToKeyTab("Currency") 
 --    loadTabToKeyTab("ScreenWord") 
 --    loadTabToKeyTab("Mark")    
 --    loadTabToKeyTab("PvpRank")
 --    loadTabToKeyTab("PvpScore")    
 --    loadTabToKeyTab("PvpScorenet")  
 --    loadTabToKeyTab("GuildPikaReward")
 --    loadTabToKeyTab("GiftPop")    
 --    loadTabToKeyTab("ActivityJump")    
 --    loadTabToKeyTab("WildCatchLucky")    
 --    loadTabToKeyTab("LuckyTurnTimes")    
 --    loadTabToKeyTab("LuckyTurnbox")    
 --    loadTabToKeyTab("HangupTime")    
 --    loadTabToKeyTab("LuckyTurntable")  
 --    loadTabToKeyTab("Rank")  
 --    loadTabToKeyTab("Crisis")
 --    loadTabToKeyTab("Wish")
 --    loadTabToKeyTab("WishTotal")
 --    loadTabToKeyTab("WishShop")    
 --    loadTabToKeyTab("VictoryPath")
 --    loadTabToKeyTab("CollectLv")
 --    loadTabToKeyTab("CollectStar")
 --    loadTabToKeyTab("Collect")
 --    loadTabToKeyTab("VipPrivilege")    
 --    loadTabToKeyTab("Vip")
 --    loadTabToKeyTab("VictoryLayout")
 --    loadTabToKeyTab("VictorySkill")
 --    loadTabToKeyTab("ActivityFinite")
 --    loadTabToKeyTab("Signet")
 --    loadTabToKeyTab("SignetRandom")
 --    loadTabToKeyTab("SignetResolve")
 --    loadTabToKeyTab("SignetShow")
 --    loadTabToKeyTab("SignetCost")
 --    loadTabToKeyTab("SignetQuality")
 --    loadTabToKeyTab("Relic")
 --    loadTabToKeyTab("RelicSearch")
 --    loadTabToKeyTab("VictoryShop")
 --    loadTabToKeyTab("EffectShow")
 --    loadTabToKeyTab("OpenShow")
 --    loadTabToKeyTab("VictoryChallenger")
 --    loadTabToKeyTab("ColorName")
 --    loadTabToKeyTab("VictoryBag")
    -- loadTabToKeyTab("Tower")
    -- loadTabToKeyTab("Level")
    -- loadTabToKeyTab("Attribute")
    -- loadTabToKeyTab("Skill")
    -- loadTabToKeyTab("Effect")
    -- loadTabToKeyTab("Monster")

    if g_is_ios_check then
        if FAXINGNAME == "kaibu2" then
            g_animation_config = g_requireByDecode("src.animation_config")
        else
            g_animation_config = g_requireByDecode("src.animation_configi")
        end
    else
        g_animation_config = g_requireByDecode("src.animation_config")
    end
    -- local datas = {
    --     "equip",
    --     "attributes",
    --     "attribute_add",
    --     "streng_config",
    --     "create_role_dec",
    --     "create_role_select",
    --     "city",
    --     "monster",
    --     "npc"
    -- }
    -- print("开始载入数据表...")
    -- for i,v in ipairs(datas) do
    --     loadTabToKeyTab(v)
    -- end
    -- g_tab_equip = g_tabSrc("equip")
    -- g_tab_attributes = g_tabSrc("attributes")
    -- g_tab_attribute_add = g_tabSrc("attribute_add")
    -- g_tab_streng_config = g_tabSrc("streng_config")
    -- g_tab_create_role_dec = g_tabSrc("create_role_dec")
    -- g_tab_create_role_select = g_tabSrc("create_role_select")
    -- g_tab_city = g_tabSrc("city",1)
    -- g_tab_monster = g_tabSrc("monster")
    -- g_tab_npc = g_tabSrc("npc")
    -- print("数据表载入完毕...")
end

