local UIRisksDispatch = class("UIRisksDispatch",UIBase)

function UIRisksDispatch:onInit()
    self.csbPath = "res/ccs/UIRisksDispatch.csb"
    self:createNode()
    self.taskData = g_tab("TAB_AdventureMission",self._args.data.configid)
    dump(self.taskData)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_52.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.CheckBox_onekey = g_seekWidgetByName(self._root,"CheckBox_onekey",handler(self,self.CheckOnline))
    self.playSpeedScale = {1,1.4,1.8}
    self.playSpeed = 1
    self.btns = {}
    self.needCost = 1
    self.CheckBox_onekey:setSelected(false)
    if ActivityCache.isOpen1013 then
        self.needCost = 1- ActivityCache.parameters1013[1]/100
    end
    for i=1,7 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType))
        btn.index = i
        table.insert( self.btns,btn )
    end
    if not g_racetype_seven_open() then
        self.btns[7]:hide()
    end
    self.image = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
        }
    self.raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    self.type = {
        225,
        226,
        227,
        228,
        229
    }    
    self.selectHero = {}
    self.selectPage = 6
    self.isFirstIn = true
    self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
    self.ListView_use_hero = g_seekWidgetByName(self._root,"ListView_use_hero")
    self.Panel_type = g_seekWidgetByName(self._root,"Panel_type")
    self.Text_time_num = g_seekWidgetByName(self._root,"Text_time_num")
    self.Text_time_num:setString(g_getLeaveTimeH(self.taskData.LastTime * 3600))
    self.Text_risk_value_num = g_seekWidgetByName(self._root,"Text_risk_value_num")
    self.Image_risk_value_coin = g_seekWidgetByName(self._root,"Image_risk_value_coin")
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
    self.Button_battle = g_seekWidgetByName(self._root,"Button_battle",handler(self,self.battle))
    self.Text_risk_value_num:setString(ItemCache.getItemCount(self.taskData.u_NeedAdventure[1]).."/"..self.taskData.u_NeedAdventure[2]*self.needCost)
    self.Text_terms = g_seekWidgetByName(self._root,"Text_terms")
    self.Panel_heroitem = g_seekWidgetByName(self._root,"Panel_heroitem")
    self.Panel_hero_image = g_seekWidgetByName(self._root,"Panel_hero_image")
    self.Text_terms:setColor(g_convertColor("#FF0000"))
    self.heroPanel = {}
    if GAME_NAME == "xiyou" then
    else
        for i=1,4 do
            local panel = g_seekWidgetByName(self._root,"Panel_hero_"..i)
            panel.index = i
            g_seekWidgetByName(panel,"Panel_star_high"):hide()
            g_seekWidgetByName(panel,"Panel_star"):hide()
            g_seekWidgetByName(panel,"Image_race_type"):hide()
            g_seekWidgetByName(panel,"Text_lv"):hide()
            g_seekWidgetByName(panel,"Image_hero_info_bg"):hide()
            if i>#self.taskData.u_NeedRace+1 then
                panel:hide()
            end
            table.insert( self.heroPanel,panel )
        end
    end

    

    if GAME_NAME == "xiyou" then
        for i=1,4 do
            -- local panel = g_seekWidgetByName(self._root,"Panel_hero_"..i)
            -- panel.index = i
            -- g_seekWidgetByName(panel,"Panel_star_high"):hide()
            -- g_seekWidgetByName(panel,"Panel_star"):hide()
            -- g_seekWidgetByName(panel,"Image_race_type"):hide()
            -- g_seekWidgetByName(panel,"Text_lv"):hide()
            -- g_seekWidgetByName(panel,"Image_hero_info_bg"):hide()
            -- if i>#self.taskData.u_NeedRace+1 then
            --     panel:hide()
            -- end
            local Panel_hero_image = self.Panel_hero_image:clone()
            Panel_hero_image.index = i

           if i>#self.taskData.u_NeedRace+1 then
                Panel_hero_image:hide()
            end
            
            self.ListView_use_hero:pushBackCustomItem(Panel_hero_image)
            table.insert( self.heroPanel,Panel_hero_image )
        end

        local dropItem = {}
        for i,v in ipairs(g_tabSrc("TAB_Drop")) do
            if v.DropID == self.taskData.Reward then
               table.insert( dropItem, v )
            end
        end

        for i,v in ipairs(dropItem) do
            local Panel_hero_image = self.Panel_hero_image:clone()
            local Panel_image = g_seekWidgetByName(Panel_hero_image,"Panel_image")
            local itemData = {}
            itemData.configid = v.DropItemID
            itemData.count = v.MinDropNum
            itemData.star = g_tab("TAB_Item",itemData.configid,"Star")
            local nitme = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
            Panel_image:addChild(nitme)
            g_showItemTips(Panel_image,{configid = itemData.configid,netData = itemData})
            self.ListView_item:pushBackCustomItem(Panel_hero_image)
        end

 -- "<var>" = {
 --     "DropGroupID" = 1
 --     "DropID"      = 10313
 --     "DropItemID"  = 1003
 --     "DropType"    = 1
 --     "MaxDropNum"  = 1
 --     "MinDropNum"  = 1
 --     "Weight"      = 10000
 --     "id"          = 1031301
 -- }
    end
    self.allHeroId = {}
    dump(AdventureCache.AdventureList)
    for i,v in ipairs(AdventureCache.AdventureList) do
        for k,p in ipairs(v.heroId) do
           if p ~= 0 then
               table.insert( self.allHeroId,p )
           end
        end
    end
    self.allHero = table.clone(HeroCache.heroInfo)
    for i,v in ipairs(self.allHero) do
        if (not v.isUser) or (v.isUser and v.isUser == 0)then
            if table.indexOf(self.allHeroId,v.id) then
                v.isUser = 1
            else
                v.isUser = 0    
            end
        end
        
    end
    self.child = {}
    self.ListView_hero_type = g_seekWidgetByName(self._root,"ListView_hero_type")
    self.Text_mission = g_seekWidgetByName(self._root,"Text_mission")
    if GAME_NAME == "xiyou" then
        self.Text_mission:setString(self.taskData.s_Mission)
    end
    self:changeType({index = self.selectPage})
    self:drawTypeList()
    self.selectCheck = false
    if GameUserDefault.getString("RisksDispatch_"..g_player.id.."_key") == 'true' then
        self.CheckBox_onekey:setSelected(true)
        self.selectCheck = true
        self:delayFunc(function ()
            self:challenge()
        end)
    end
end

function UIRisksDispatch:CheckOnline()
    self.selectCheck = not self.selectCheck
    if self.selectCheck then
        GameUserDefault.setString("RisksDispatch_"..g_player.id.."_key","true")
        self:challenge()
    else
        GameUserDefault.setString("RisksDispatch_"..g_player.id.."_key","false")    
    end
end

function UIRisksDispatch:drawTypeList( ... )
    local panel = {}
    local type = self.taskData.u_NeedRace
    local star = self.taskData.u_NeedStar
    for i,v in ipairs(star) do
        local item = self.Panel_type:clone()
        local Image_type = g_seekWidgetByName(item,"Image_type")
        Image_type:loadTexture("star_1.png",1)
        local starNum = g_seekWidgetByName(item,"Text_star_num")
        starNum:setString(v)
        item.star = v
        table.insert( panel,item )
    end
    for i,v in ipairs(type) do
       local item = self.Panel_type:clone()
       local Image_type = g_seekWidgetByName(item,"Image_type")
       Image_type:loadTexture(self.image[v],1)
       item.type = v
       g_seekWidgetByName(item,"Text_star_num"):hide()
       table.insert( panel,item )
    end
    self.needPanel = panel
    for i,v in ipairs(panel) do
        g_gray(g_seekWidgetByName(v,"Image_type"))
        UIBase:addTouchEventListenerWithType(v,function(sender)
            if sender.star then
                g_openTips(string.format( g_getStrById(1116),sender.star ))
            end
            if sender.type then
                g_openTips(string.format( g_getStrById(1117),g_getStrById(self.type[sender.type]) ))
            end
        end)
        self.ListView_hero_type:pushBackCustomItem(v)   
    end
end

function UIRisksDispatch:drawHeroList()
    self:stopAllActions()
    self.ListView_hero:removeAllChildren()
    local datas = {}
    for i,v in ipairs(self.allHero) do
        local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
        if HeroRace == self.selectPage then
            table.insert(datas,v)
        end
        if self.selectPage == 6 then
            table.insert(datas,v)
        end
    end

    local num = 6
    if GAME_NAME == "xiyou" then
        num = 5
    end
    local boder = 0
    local itemWidth = self.Panel_hero_show:getContentSize().width
    local itemHeight = self.Panel_hero_show:getContentSize().height
    local listViewWidth = self.ListView_hero:getContentSize().width
    local layout = nil
    local userHero = {}
    local other = {}
    for i,v in ipairs(datas) do
        if v.isUser == 1 then
            table.insert( userHero,v)
        else
            table.insert( other,v)
        end
    end
    local hero = {}
    table.sort( userHero, function (a,b)
        return g_sort_table_max(a,b,{"Star","fight","isUser",})
    end )
    table.sort( other, function (a,b)
        return g_sort_table_max(a,b,{"Star","fight","isUser",})
    end )
    for i,v in ipairs(other) do
        table.insert( hero,v)
    end
    for i,v in ipairs(userHero) do
        table.insert( hero,v)
    end
    dump(self.allHeroId)
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_hero, -- 列表
        num = num, --每行多少列
        datas = hero, --所有数据
        item = self.Panel_hero_show, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #hero, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.ListView_hero:stopAllActions()
    self.ListView_hero:removeAllChildren()
    g_createListViewItemNew(args)
    -- g_createListViewItem(self,self.ListView_hero,num,hero,self.Panel_hero_show,handler(self,self.updateHero),#hero,nil,nil,nil,nil)

end

function UIRisksDispatch:updateHero(item)
    -- local _root = item
	-- local data = item.data
	-- if not _root or not data then
	-- 	return
	-- end
    -- local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    -- local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
    -- Panel_hero:addChild(nitem)
    
    -- if table.indexOf(self.allHeroId,data.id) then
    --     Image_77:show()
    --     data.isSelect = 1
    -- else
    --     data.isSelect = 0 
    -- end
    -- for k,p in ipairs(self.selectHero) do
    --     if p.id == data.id then
    --         print("----+++------+++")
    --         g_seekWidgetByName(Panel_hero,"Image_selected"):show()
    --     end
    -- end
    -- local Text_37 = g_seekWidgetByName(item,"Text_37")
    -- item.data = data
    -- UIBase:addTouchEventListenerWithType(item,handler(self,self.touchHeroFunc))
    -- -- table.insert( self.child,item )
    local _root = item
	local data = item.data
	local allDatas = item.allDatas
	-- dump(data)
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	local nitem = g_seekWidgetByName(item,"Panel_hero")
	local Panel_effect_quality_box = g_seekWidgetByName(item,"Panel_effect_quality_box")
	local Panel_effect_quality = g_seekWidgetByName(item,"Panel_effect_quality")
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Text_lv  = g_seekWidgetByName(item,"Text_lv")
	local Image_icon  = g_seekWidgetByName(item,"Image_icon")
	local Panel_star  = g_seekWidgetByName(item,"Panel_star")
	local Panel_star_high  = g_seekWidgetByName(item,"Panel_star_high")
	local Image_race_type  = g_seekWidgetByName(item,"Image_race_type")
	local Image_bg  = g_seekWidgetByName(item,"Image_bg")
	local Text_star_lv = g_seekWidgetByName(item,"Text_star_lv")
    local localData = g_tab("TAB_Hero",data.configid)
    g_seekWidgetByName(item,"Image_selected"):hide()
	local baseInfo = LocalData.getHeroBaseInfo(data.configid,data.star)
	local Quality = baseInfo.Quality or 1
    Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    if data.skinid and data.skinid > 0 then
    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..g_tab('TAB_Skin', data.skinid, 's_ModelId')..".png",self)
    else
    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
    end
    local star = data.star or localData.InitialStar
    local advancelv = data.star or 0
    star = star or 1
    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
    if ResonanceCache.isResonateHero(data.id) then
        Text_lv:setColor(cc.c3b(30, 116, 202))
    else
        Text_lv:setColor(cc.c3b(255, 255, 255))
    end
    local Image_77 = g_seekWidgetByName(item,"Image_77"):hide()
    Text_lv:setString(data.lv)
    if table.indexOf(self.allHeroId,data.id) or data.isUser == 1 then
        Image_77:show()
        data.isSelect = 1
    else
        data.isSelect = 0 
    end
    for k,p in ipairs(self.selectHero) do
        if p.id == data.id then
            g_seekWidgetByName(item,"Image_selected"):show()
        end
    end
    if data.star then
        g_setStar(Panel_star,Panel_star_high,data.star)
    else
        Text_star_lv:setString("")
        Panel_star_high:hide()
    end

    if data.star >= 10 then
    	self:drawEffect(Panel_effect_quality_box,Panel_effect_quality)
    end
	_root.allDatas = allDatas
	_root.data = data
	_root.nitem = nitem
	if data.isLine == 1 then
		Image_line:show()
	else
		Image_line:hide()
	end
	UIBase:addTouchEventListenerWithType(item,handler(self,self.touchHeroFunc), nil, 1.0)
	
end
function UIRisksDispatch:drawEffect(Panel_effect_quality_box,Panel_effect_quality)
    local effec1 = GameEffect:create(self,4,100)
    effec1:setPosition(Panel_effect_quality_box:getContentSize().width/2,Panel_effect_quality_box:getContentSize().height/2)
    effec1:setAnimation(0,"animation_1",true)
    effec1:addTo(Panel_effect_quality_box)

    local effec2 = GameEffect:create(self,4,100)
    effec2:setPosition(Panel_effect_quality:getContentSize().width/2,Panel_effect_quality:getContentSize().height/2)
    effec2:setAnimation(0,"animation_2",true)
    effec2:addTo(Panel_effect_quality)
end
function UIRisksDispatch:touchHeroFunc(sender)
    if #self.selectHero >4 then
        return 
    end
    local data = sender.data
    
    if data.isSelect == 1 then
        
        return 
    end
    if #self.selectHero == 0 then
        table.insert( self.selectHero,data )
        g_seekWidgetByName(sender,"Image_selected"):show()
    else
        for i,v in ipairs(self.selectHero) do
            if v.id == data.id then
                g_seekWidgetByName(sender,"Image_selected"):hide()
                table.remove( self.selectHero, i )
                self:drawUserHero()
                return 
            else
                   
            end
        end   
        if #self.selectHero > #self.taskData.u_NeedRace then
            return 
        end 
        g_seekWidgetByName(sender,"Image_selected"):show()    
        table.insert( self.selectHero,data )
    end
    dump(#self.selectHero)

    self:drawUserHero()
    -- self:drawSelect()
    -- self:checkTask()
end

function UIRisksDispatch:drawUserHero()
    -- self.ListView_use_hero:removeAllChildren()
    if GAME_NAME == "xiyou" then
        for i,v in ipairs(self.heroPanel) do
            local Panel_image = g_seekWidgetByName(v,"Panel_image")
            Panel_image:removeAllChildren()
            if self.selectHero[i] then
                local nitme = G_ItemAll:icon({configid = self.selectHero[i].configid,netData = self.selectHero[i]})
                Panel_image:addChild(nitme)
            end
        end
    else
	
	    for i,v in ipairs(self.heroPanel) do
	        g_seekWidgetByName(v,"Panel_hero"):removeAllChildren()
	        g_seekWidgetByName(v,"Image_no_hero"):show()
	        g_seekWidgetByName(v,"Panel_star_high"):hide()
	        g_seekWidgetByName(v,"Panel_star"):hide()
	        g_seekWidgetByName(v,"Image_race_type"):hide()
	        g_seekWidgetByName(v,"Text_lv"):hide()
	        g_seekWidgetByName(v,"Image_hero_info_bg"):hide()
	    end
	    for i,v in ipairs(self.selectHero) do
	        -- local item = self.Panel_hero_show:clone()
	        -- 
	        -- local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
	        -- local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
	        -- Panel_hero:addChild(nitem)
	        -- local Image_77 = g_seekWidgetByName(item,"Image_77"):hide()
        
	        -- local Text_37 = g_seekWidgetByName(item,"Text_37")
	        -- 
	        -- self.ListView_use_hero:pushBackCustomItem(item)
        
	        local item = self.heroPanel[i]
	        item.data = v
	        local star_hight = g_seekWidgetByName(item,"Panel_star_high"):show()
	        local star = g_seekWidgetByName(item,"Panel_star")
	        g_setStar(star,star_hight,v.star)
	        local Text_lv = g_seekWidgetByName(item,"Text_lv"):show()
	        Text_lv:setString(v.lv)
	        local Image_race_type = g_seekWidgetByName(item,"Image_race_type"):show()
	        local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
	        Image_race_type:loadTexture(self.image[HeroRace],1)
	        g_seekWidgetByName(item,"Image_no_hero"):hide()
	        local Panel_hero_model  = g_seekWidgetByName(item,"Panel_hero")
	        local RoleShapesID = LocalData.getHeroBaseInfo(v.configid, v.star).RoleShapesID
	        local hero = GameEffect.createEffect(self,0,RoleShapesID,nil,nil,false)--Hero:create({heroData = v,isFlipX = 1,parentPos = cc.p( Panel_hero_model:getContentSize().width/2,Panel_hero_model:getPositionY() ),fightUI = self})
	        if self.haveNoAllRes then
	            return
	        end
	        hero:setPosition(Panel_hero_model:getContentSize().width/2,0)
	        hero:addTo(Panel_hero_model)
	        hero:setScale(0.3)
	        hero:setAnimation(0,"holdon",true)
	        UIBase:addTouchEventListenerWithType(item,handler(self,self.touchUserHero))
        
	        local Image_hero_info_bg = g_seekWidgetByName(item,"Image_hero_info_bg"):show()
	    end
	end
    -- for i,v in ipairs(self.selectHero) do
    --     g_disGray(g_seekWidgetByName(self.needPanel[i + 1],"Image_type"))
    -- end
    -- self:challenge()
    g_gray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
    for i,v in ipairs(self.needPanel) do
        g_gray(g_seekWidgetByName(v,"Image_type"))
    end
    if  #self.selectHero ~= 0  then
        for i,v in ipairs(self.selectHero) do
            
            local hero = g_tab("TAB_Hero",v.configid)
            if  v.star >=self.taskData.u_NeedStar[1] then
                g_disGray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
                break
            end
        end
    end
    -- if  #self.selectHero ~= 0  then
        for i,v in ipairs(self.selectHero) do
            local hero = g_tab("TAB_Hero",v.configid)
            for k,p in ipairs(self.taskData.u_NeedRace) do
                -- dump(hero)
                if hero.HeroRace == p then
                    -- dump(k)
                    g_disGray(g_seekWidgetByName(self.needPanel[k + 1],"Image_type"))
                end
            end
        end
    -- end
    -- for i,v in ipairs(self.taskData.u_NeedRace) do
    --     if table.indexOf(self.taskData.u_NeedRace,hero.HeroRace) then
    --     end
    -- end
    self:drawSelect()
end

function UIRisksDispatch:touchUserHero(sender)
    local data = sender.data
    g_seekWidgetByName(sender,"Panel_hero"):removeAllChildren()
    g_seekWidgetByName(sender,"Image_no_hero"):show()
    g_seekWidgetByName(sender,"Panel_star_high"):hide()
    g_seekWidgetByName(sender,"Panel_star"):hide()
    g_seekWidgetByName(sender,"Image_race_type"):hide()
    g_seekWidgetByName(sender,"Text_lv"):hide()
    g_seekWidgetByName(sender,"Image_hero_info_bg"):hide()
    for i,v in ipairs(self.selectHero) do
        if v.id == data.id then
            table.remove( self.selectHero, i )
            break
        end
    end 
    -- self:drawUserHero()
    g_gray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
    for i,v in ipairs(self.needPanel) do
        g_gray(g_seekWidgetByName(v,"Image_type"))
    end
    if  #self.selectHero ~= 0  then
        for i,v in ipairs(self.selectHero) do
            
            local hero = g_tab("TAB_Hero",v.configid)
            if  v.star >=self.taskData.u_NeedStar[1] then
                g_disGray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
                break
            end
        end
    end
    -- if  #self.selectHero ~= 0  then
        for i,v in ipairs(self.selectHero) do
            local hero = g_tab("TAB_Hero",v.configid)
            for k,p in ipairs(self.taskData.u_NeedRace) do
                -- dump(hero)
                if hero.HeroRace == p then
                    -- dump(k)
                    g_disGray(g_seekWidgetByName(self.needPanel[k + 1],"Image_type"))
                end
            end
        end
        self:drawSelect()
end

function UIRisksDispatch:changeType(sender)
    if self.isFirstIn then
    else
        if self.selectPage == sender.index then
            return
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index 
    self:updateRaceBtns()
    self:drawHeroList()
end

function UIRisksDispatch:drawSelect()
    -- local child = self.ListView_hero:getItems()
    for i,v in ipairs(self.ListView_hero.cells) do
        if v ~= 'nil' then
            g_seekWidgetByName(v,"Image_selected"):hide()
            for k,p in ipairs(self.selectHero) do
                if v.data.id == p.id then
                    g_seekWidgetByName(v,"Image_selected"):show()
                end
            end
        end
    end
    dump(self:checkTask())
    print("++++++++++++++++++++++++++++++++++")
    local type,heroType  = self:checkTask()
    if type == 3 or (type == 2 and #heroType == 0 ) then
        self.Text_terms:setColor(g_convertColor("#FFFFFF"))
        self.isOneKey = false
    else
        self.Text_terms:setColor(g_convertColor("#FF0000"))
        if self.isOneKey then
            self.isOneKey = false
            g_openDlgWithName("UISureAgain"):setData(g_getStrById(1852),function ()
                g_openUIBySouceType(6)
            end,nil,2)
        end
    end
end

function UIRisksDispatch:updateRaceBtns()
    for i,v in ipairs(self.btns) do
        if self.selectPage == v.index then
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()
        end
    end
end

function UIRisksDispatch:challenge()
    if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver(true)
    end
    if #self.selectHero >4 then
        return 
    end
    local datas =  self.allHero
    self.selectHero = {}
    table.sort( datas, function (a,b)
        return g_sort_table_min(a,b,{"isUser","star","fight"})
    end )
    
    for i,v in ipairs(datas) do
        if v.isUser == 0 then
            local hero = g_tab("TAB_Hero",v.configid)
            if table.indexOf(self.taskData.u_NeedRace,hero.HeroRace) and v.star >=self.taskData.u_NeedStar[1] then
                table.insert( self.selectHero,v )
                g_disGray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
                break
            end
        end
    end
    if  #self.selectHero == 0  then
        for i,v in ipairs(datas) do
            if v.isUser == 0 then
                local hero = g_tab("TAB_Hero",v.configid)
                if  v.star >=self.taskData.u_NeedStar[1] then
                    table.insert( self.selectHero,v )
                    g_disGray(g_seekWidgetByName(self.needPanel[1],"Image_type"))
                    break
                end
            end
        end
    end
    for i,v in ipairs(datas) do
        if v.isUser == 0 then
            local hero = g_tab("TAB_Hero",v.configid)
            if table.indexOf(self.taskData.u_NeedRace,hero.HeroRace) and not table.indexOf(self.selectHero,v) then
                if #self.selectHero == #self.taskData.u_NeedRace + 1  then
                    break
                end
                local isInclue = false
                for k,p in ipairs(self.selectHero) do

                    local hero2 = g_tab("TAB_Hero",p.configid)
                    if hero.HeroRace == hero2.HeroRace then
                        isInclue = true
                        break
                    end
                end
                if not isInclue then
                    table.insert( self.selectHero,v )
                end
            end
        end
    end
    for i,v in ipairs(self.selectHero) do
        if self.needPanel[i + 1] then
            g_disGray(g_seekWidgetByName(self.needPanel[i + 1],"Image_type"))
        end
    end
    if g_manager:find("UIGuildTask") then
        if g_learn_id and g_tab("TAB_Guide",g_learn_id,"Type") == 12 then
            g_checkLearnTaskEnd(true)
        end
    end
    -- if self:checkTask() == 3 then
    --     self.Text_terms:setColor(g_convertColor("#FFFFFF"))
    -- else
    --     self.Text_terms:setColor(g_convertColor("#FF0000"))
    -- end
    self.isOneKey = true
    self:drawUserHero()
    -- self:drawSelect() 
end

function UIRisksDispatch:checkTask()
    
    local incle = 0
    local star = false
    local _type = {}
    local _star = {}
    local race = {}
    for i,v in ipairs(self.selectHero) do
        local hero = g_tab("TAB_Hero",v.configid)
        for k,p in ipairs(self.taskData.u_NeedRace) do
            if p == hero.HeroRace then
                incle = incle + 1
            else
                   
            end
        end
        table.insert( race, hero.HeroRace )
        for k,p in ipairs(self.taskData.u_NeedStar) do
            if v.star >= p then
                star = true
            else
                table.insert(_star,p)     
            end
        end
    end
    for i,v in ipairs(self.taskData.u_NeedRace) do
        if table.indexOf(race,v) then
        else    
            table.insert( _type, v)
        end
    end
    if not star then
        -- g_showFloatText(968)
        -- g_openTips(string.format( g_getStrById(1116),_star[1] ))
        print("++++++++++++++++++++")
        return 1,_star
    end
    -- dump(self.taskData.u_NeedRace)
    if incle ~= #self.taskData.u_NeedRace then
        -- g_showFloatText(968)
        -- g_openTips(string.format(g_getStrById(1117),g_getStrById(self.type[_type[1]]) ))
        print("----------------------")
        return 2,_type
    end
    return 3
end

function UIRisksDispatch:battle()
    -- MSGID_ADVENTURE_START_REQ
   
    local type,heroType  = self:checkTask()
    dump(type)
    dump(heroType)
    if #self.selectHero == 0 then
        g_showTipsById(1118)
        return 
    end
    if type ~= 3   then
        if (type == 2 and #heroType ~= 0) or type == 1 then
            if type == 1 then
                -- print("")
                g_openTips(string.format( g_getStrById(1116),heroType[1] ))
                return
            end
            if type == 2 then
                g_openTips(string.format(g_getStrById(1117),g_getStrById(self.type[heroType[1]]) ))
                return
            end
            return 
        end
        
    end
    
    local reader = adventure_pb.MSG_ADVENTURE_START_REQ()
    reader.id = self._args.data.id
    -- reader.heroid = 
    local heroId = {}
    for i,v in ipairs(self.selectHero) do
        reader.heroid:append(v.id)
        table.insert( heroId,v.id )
    end
    for i,v in ipairs(self.allHero) do
        if table.indexOf(heroId,v.id) then
            v.isUser = 1
        else
            v.isUser = 0    
        end
    end
    if g_manager:find("UIGuildTask") then
        if g_learn_id and g_tab("TAB_Guide",g_learn_id,"Type") == 12 then
            g_checkLearnTaskEnd(true)
        end
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_START_REQ,reader)
    NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_LIST_REQ)             --请求冒险
end

function UIRisksDispatch:onMessage(msgId,reader)
    if msg_pb.MSGID_ADVENTURE_START_RESP == msgId then
        -- printLog(reader)
        
        self:closeUI()
        if g_manager:find("UIWeakGuide") then
            g_checkWeakGuideOver(true)
        end
    end

end

function UIRisksDispatch:closeUI()
    self.ListView_hero:removeAllChildren()
    self:close()
end

return UIRisksDispatch