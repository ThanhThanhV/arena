local UIResonanceIncrease = class("UIResonanceIncrease",UIBase)

function UIResonanceIncrease:onInit()
	self.csbPath = 'res/ccs/UIResonanceIncrease.csb'
	self:createNode()
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	local data = g_tabSrc("TAB_ResonanceLevel")
    self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.nodes.Text_des_2,string.format(g_getStrById(3937),ResonanceCache.lv , ResonanceCache.maxlv,data[#data].id))
	-- self:drawUI()
	NetWorkManager.sendMsg(msg_pb.MSGID_RESONATE_HISTORY_REQ)
end	

function UIResonanceIncrease:onMessage( msgid,reader )
	if msgid == msg_pb.MSGID_RESONATE_HISTORY_RESP and reader.returncode == 0 then
		-- ResonanceCache.towerHistory = {}
		print(reader)
		-- for i,v in ipairs(reader.list) do
		-- 	local data = {}
		-- 	data.configid = v.congfigid
		-- 	data.star = v.star
		-- 	data.lv = v.lv
		-- 	data.break_lv = data.break_lv
		-- 	table.insert(ResonanceCache.towerHistory,data)
		-- end
		self:drawUI()
	end	
end

function UIResonanceIncrease:drawUI()
	-- for i,v in ipairs(ResonanceCache.towerHistory) do
		
	-- end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_1, -- 列表
	    num = 5, --每行多少列
	    datas = ResonanceCache.towerHistory, --所有数据
	    item = self.nodes.Panel_heroitem, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #ResonanceCache.towerHistory, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIResonanceIncrease:updateHero(item)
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
	local name = g_seekWidgetByName(item,"Text_hero_name")
	local localData = g_tab("TAB_Hero",data.configid)
	local baseInfo = LocalData.getHeroBaseInfo(data.configid,data.star)
	local Quality = baseInfo.Quality or 1
    Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    

    print("Quality",Quality)
	if GAME_NAME == "xiyou" then
		name:setString(localData.s_Name)
		g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..".png",self)
	    if data.skinid and data.skinid > 0 then
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..g_tab('TAB_Skin', data.skinid, 's_ModelId')..".png",self)
	    else
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHeadBig/heroheadbig_"..baseInfo.Icon..".png",self)
	    end
	    local Image_quality_frame = g_seekWidgetByName(item,"Image_quality_frame")
		g_loadTextureByCode(Image_quality_frame,"res/icon/HeroQuality/quality_frame_"..Quality..".png",self)
		g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_"..Quality..".png",self)
	else
		
	    if data.skinid and data.skinid > 0 then
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..g_tab('TAB_Skin', data.skinid, 's_ModelId')..".png",self)
	    else
	    	g_loadTextureByCode(Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
	    end
	end	
	
    local star = data.star or localData.InitialStar
    local advancelv = data.star or 0
    star = star or 1
    Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
    if ResonanceCache.isResonateHero(data.id) then
        Text_lv:setColor(cc.c3b(30, 116, 202))
    -- else
    --     Text_lv:setColor(cc.c3b(255, 255, 255))
    end
    if GAME_NAME == "xiyou" then
    	Text_lv:setString(data.lv..g_getStrById(53))
    else
    	Text_lv:setString(data.lv)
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
	
end

function UIResonanceIncrease:drawEffect(Panel_effect_quality_box,Panel_effect_quality,animation_key)
    local effec1 = GameEffect:create(self,4,100)
    effec1:setPosition(Panel_effect_quality_box:getContentSize().width/2,Panel_effect_quality_box:getContentSize().height/2)
    if animation_key then
    	effec1:setAnimation(0,animation_key,true)
    else
    	effec1:setAnimation(0,"animation_1",true)
    end
    effec1:addTo(Panel_effect_quality_box)

    local effec2 = GameEffect:create(self,4,100)
    effec2:setPosition(Panel_effect_quality:getContentSize().width/2,Panel_effect_quality:getContentSize().height/2)
    effec2:setAnimation(0,"animation_2",true)
    effec2:addTo(Panel_effect_quality)
end

return UIResonanceIncrease