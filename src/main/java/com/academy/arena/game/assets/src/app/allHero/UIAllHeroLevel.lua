local UIAllHeroLevel = class("UIAllHeroLevel",UIBase)

function UIAllHeroLevel:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroLevel.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Panel_hall_item = g_seekWidgetByName(self._root,"Panel_hall_item")
    self.Image_level_item = g_seekWidgetByName(self._root,"Image_level_item")
    self.Text_9 = g_seekWidgetByName(self._root,"Text_9")
    self.Text_num_1 = g_seekWidgetByName(self._root,"Text_num_1")
    self.Text_num_2 = g_seekWidgetByName(self._root,"Text_num_2")
    self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
    self.Image_people = g_seekWidgetByName(self._root,"Image_people")
    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8042,"Icon")..".png",self)

    self.Text_num_1:setString(CompetitionCache.myScoreInfo.num)
    
    local data = g_tab("TAB_NationalArena",CompetitionCache.myScoreInfo.rank)
    self.Text_9:setString(data.s_Name)
    g_loadTextureByCode(self.Image_level_item,"res/icon/UIAllHeroFight/allherofight_"..data.ShowPic..".png",self)
    g_loadTextureByCode(self.Image_people,"res/icon/UIAllHeroFight/allherofight_chair_"..data.ShowBox..".png",self)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
    self.Text_num_2:setString(data.u_RankLv[1].."~"..data.u_RankLv[2])
    self.ListView_hall_main_item = g_seekWidgetByName(self._root,"ListView_hall_main_item")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    if #CompetitionCache.rankList == 0 then
        self.Image_no_list:show()
    else
        local args = {
            parentUI = self, -- 父节点
            listView = self.ListView_hall_main_item, -- 列表
            num = 1, --每行多少列
            datas = CompetitionCache.rankList, --所有数据
            item = self.Panel_hall_item, -- 需要多次创建的控件
            updateFunc = handler(self,self.setItems), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #CompetitionCache.rankList, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        self.ListView_hall_main_item:stopAllActions()
        self.ListView_hall_main_item:removeAllChildren()
        g_createListViewItemNew(args)
    end
    

end

function UIAllHeroLevel:setItems(item)
    local data = item.data
    local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
    local Text_fu = g_seekWidgetByName(item,"Text_fu")
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Text_act_0 = g_seekWidgetByName(item,"Text_act_0")
    local Image_2 = g_seekWidgetByName(item,"Image_2")
    local Text_act_num = g_seekWidgetByName(item,"Text_act_num")
    g_loadTextureByCode(Image_2,"res/icon/Item/item_"..g_tab("TAB_Item",8042,"Icon")..".png",self)

    g_setPlayerIcon(self,Panel_hero, data.actor.headid, data.actor.frameid, nil, data.actor.lv)
    Text_name:setString(string.format( g_getStrById(1220) ,data.serverid, data.actor.name))
    Text_act_num:setString(data.score)
end

return UIAllHeroLevel