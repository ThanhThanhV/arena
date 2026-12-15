local UIActivityHeroChose = class("UIActivityHeroChose",UIBase)

function UIActivityHeroChose:onInit()
    self.csbPath = "res/ccs/UIBackOffChoice.csb"
    self:createNode()

    for i,v in ipairs(HeroCache.heroInfo) do
        if UISureAgainUnloads:GcheckSureAgain({v.id}) then
            v.lineSort = 1000
        else
            v.lineSort = 100 
        end
        v.race = g_tab("TAB_Hero",v.configid,"HeroRace")
        
        if v.star >= 10  then
            local data = v
            if UISureAgainUnloads:GcheckSureAgain({v.id}) then
                data.isLine = 1
            else
                data.isLine = 0    
            end
            data._type = 1
            table.insert( self.data,data )
        end    
        
    end

    local temp = {}
	temp._type = 2
    temp.id = 0
    temp.isLine = 2   

    table.sort(self.data,function (a,b )
        return g_sort_table_min(a,b,{"lock","lineSort","race","configid","lv"})
    end)
    table.insert(self.data,temp)

    self.Text_des = g_seekWidgetByName(self._root,"Text_des")
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
    self.Text_select_num = g_seekWidgetByName(self._root,"Text_select_num")
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Button_choose = g_seekWidgetByName(self._root,"Button_choose",handler(self,self.chose))

    self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1) 
    if self.datas then
        self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1) 
    end
    self.Text_des:setString(g_getStrById(1412)) 

     local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_hero, -- 列表
        num = 5, --每行多少列
        datas = self.data, --所有数据
        item = self.Panel_shards, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }

     g_createListViewItemNew(args)


end

function UIActivityHeroChose:updateItem(item)
    local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem",handler(self,self.touchHero))
    Panel_heroitem.data = item.data
    local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
	local Image_addbg = g_seekWidgetByName(item,"Image_addbg")
	local Button_add = g_seekWidgetByName(item,"Button_add",handler(self,self.showItemSourceFrom))
	local Text_heroname = g_seekWidgetByName(item,"Text_heroname")
	local nitem = nil
	if item.data._type == 1  then
		local heroData = HeroCache.getHeroInfo(item.data.id)
		Image_addbg:hide()
		Text_heroname:setString(g_tab("TAB_Hero",heroData.configid,"s_Name"))
		if Panel_heroitem.nitem then
		else
			nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
			Panel_heroitem.nitem = nitem
			Panel_heroitem:addChild(nitem)
		end
		
		if UISureAgainUnloads:GcheckSureAgain({item.data.id}) then
			Panel_heroitem.nitem:setLocked()
        end
        if self.datas == item.data then
            g_seekWidgetByName(nitem,"Image_selected"):show()
            self.selectItem = Panel_heroitem
        end
       
        
	elseif item.data._type == 2 then
		Image_addbg:show()
        Text_heroname:setString("")
        
	end
	if UISureAgainUnloads:GcheckSureAgain({item.data.id}) and nitem  then
		g_seekWidgetByName(nitem,"Image_lock_0"):show()
    end
    if Panel_heroitem.data.lock == 1 and nitem  then
		g_seekWidgetByName(nitem,"Image_lock_0"):show()
	end
end

function UIActivityHeroChose:touchHero( sender )
    if sender.data.lock == 1 then
        g_showListTips(1724)
        return 
    end
    local func = function ()
       
            g_seekWidgetByName(sender.nitem,"Image_selected"):show()
            -- self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
            

            if self.selectItem and self.selectItem.nitem then
                if self.selectItem == sender then
                    g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
                    self.selectItem = nil
                else
                    g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
                        
                    self.selectItem = sender
                end
                
            else
                self.selectItem = sender  
            end
            g_seekWidgetByName(sender.nitem,"Image_lock_0"):hide()
            g_seekWidgetByName(sender.nitem,"Image_line"):hide()
            if self.selectItem then
                self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
            else
                self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1)    
            end  

    end
    if UISureAgainUnloads:GcheckSureAgain({sender.data.id}) then
        
        g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
            g_showListTips(1660)
            func()
        end})
		return
    end
    
    func()
    
    
	
	
end

function UIActivityHeroChose:chose( )
    
    self.ListView_hero:removeAllChildren()
    self:close()
end

return UIActivityHeroChose    