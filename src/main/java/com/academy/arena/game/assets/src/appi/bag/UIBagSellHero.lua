local UIBagSellHero = class("UIBagSellHero",UIBase)

function UIBagSellHero:onInit()
    self.csbPath = "res/ccs/UIBagSellHero.csb"
    self:createNode()
    self.data = {}
    for i,v in ipairs(self._args) do
        if v.type == 3 then
            table.insert( self.data, v )
        end
    end

    for i,v in ipairs(self.data) do
        local heroData = g_tab("TAB_Item",v.configid)
        if v.count>=heroData.u_ComposeID[2] then
            v.sort = 100
        else
            v.sort = 0  
        end
        v.Sequence = heroData.Sequence
    end
    table.sort(self.data,function(a,b)
        if a.sort ~= b.sort then
            return  a.sort < b.sort
        end
        if a.Sequence ~= b.Sequence then
            return a.Sequence > b.Sequence
        end
    end )

    self.selectRaceTypeHero = self._args.selectRaceTypeHero or 6
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

   g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_2.png",self)
    self.ListView_herochip = g_seekWidgetByName(self._root,"ListView_herochip")
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
    self.selectNum = 0
    self.Button_max = g_seekWidgetByName(self._root,"Button_max",handler(self,self.selectMax))
    self.Button_reduce = g_seekWidgetByName(self._root,"Button_reduce",handler(self,self.reduce))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.add))
    self.Text_number = g_seekWidgetByName(self._root,"Text_number")
    self.Button_resolve = g_seekWidgetByName(self._root,"Button_resolve",handler(self,self.resolve))
    self.Image_no_hero = g_seekWidgetByName(self._root,"Image_no_hero")
    self.Button_types = {}
    for i=1,6 do
        local btn =  g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectRaceTypeFunc))
        btn.raceType = i
        btn.Image_select = g_seekWidgetByName(btn,"Image_select")
        table.insert( self.Button_types,btn )
    end
    self:setBtnStateAndNum()
    self:updateRaceBtns()
end

function UIBagSellHero:selectRaceTypeFunc(sender)
    self.selectData = nil
    self.selectItem = nil
	if sender.raceType == self.selectRaceTypeHero then
		return
	end
	self.selectRaceTypeHero = sender.raceType 		
	
	self:updateRaceBtns()
end

function UIBagSellHero:updateRaceBtns()
	local selectRaceType = 0
	
	selectRaceType = self.selectRaceTypeHero
	
	for i,v in ipairs(self.Button_types) do
		if v.raceType == selectRaceType then
			v.Image_select:show()
		else
			v.Image_select:hide()
		end
	end
	self:drawListView()
end

function UIBagSellHero:drawListView()
    self:stopAllActions()
    self.ListView_herochip:removeAllChildren()
    self.Image_no_hero:hide()
    local datas = {}
    if not   self.data or #self.data == 0 then
        self.Image_no_hero:show()
        return 
    end
    for i,v in ipairs(self.data) do
        local HeroRace = g_tab("TAB_Item",v.configid,"HeroRace")
        if HeroRace == self.selectRaceTypeHero then
            table.insert(datas,v)
        end
        if self.selectRaceTypeHero == 6 then
            table.insert(datas,v)
        end
    end
    
    -- dump(datas)
		
	g_createListViewItem(self,self.ListView_herochip,4,datas,self.Panel_shards,handler(self,self.updateHero),#datas,nil,nil,nil,nil)
    if #datas ~= 0 then
        self.selectNum = 1

        self:itemTouch(self.ListView_herochip.cells[1])
    else
        self.selectNum = 0
        self:setBtnStateAndNum()
    end
end

function UIBagSellHero:updateHero(item)
    local data  = item.data
    if not data then
        return 
    end
    local Text_heroshards_num = g_seekWidgetByName(item,"Text_heroshards_num")
    local LoadingBar_num = g_seekWidgetByName(item,"LoadingBar_num")
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem")
    Panel_heroitem:addChild(nitem)
    Panel_heroitem.data = data
    -- nitem:setPositionY(20)
    local select = g_seekWidgetByName(item,"select"):hide()
    local heroData = g_tab("TAB_Item",data.configid)
    
    Text_heroshards_num:setString(data.count.."/"..heroData.u_ComposeID[2])
    LoadingBar_num:setPercent(100*data.count/heroData.u_ComposeID[2])
    UIBase:addTouchEventListenerWithType(item,handler(self,self.itemTouch))
end

function UIBagSellHero:itemTouch(sender)
    
    g_seekWidgetByName(sender,"select"):show()
    if self.selectItem == sender then
        g_seekWidgetByName(self.selectItem,"select"):hide()
        self.selectItem = nil
        self.selectData = nil
        self.selectNum = 0
        self:setBtnStateAndNum()
        return 
    end
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"select"):hide()
    end
    self.selectItem = sender
    self.selectData = sender.data
    self.selectNum = 1
    self.maxnum = sender.data.count
    self:setBtnStateAndNum()
end

function UIBagSellHero:selectMax()
    
    self.selectNum = self.maxnum
    
    self:setBtnStateAndNum()
end

function UIBagSellHero:add( ... )
    self.selectNum = self.selectNum + 1
    if self.selectNum >= self.maxnum then
        self.selectNum = self.maxnum
    end
    self:setBtnStateAndNum()
end

function UIBagSellHero:reduce( ... )
    self.selectNum = self.selectNum - 1
    if self.selectNum <= 0 then
        self.selectNum = 0
    end
    self:setBtnStateAndNum()
end


function UIBagSellHero:setBtnStateAndNum()
    if  not self.selectItem then
        self.Text_number:setString(self.selectNum)
        g_gray(self.Button_add)
        g_gray(self.Button_reduce)
        g_gray(self.Button_max)
        return
    end    
    g_disGray(self.Button_add)
    g_disGray(self.Button_reduce)
    g_disGray(self.Button_max)
   if not self.selectData  then
        g_gray(self.Button_add)
        g_gray(self.Button_reduce)
        g_gray(self.Button_max)
   else
        if  self.selectNum <= 1 then
            print("11111")
            g_gray(self.Button_reduce)
            g_disGray(self.Button_add)
        elseif  self.selectNum < self.maxnum and self.selectNum > 1 then
            g_disGray(self.Button_reduce)
            g_disGray(self.Button_add)
            print("22222")
        elseif self.selectNum >=   self.maxnum  then
            g_disGray(self.Button_reduce)
            g_gray(self.Button_add)
            print("333333")
        end       
   end
   self.Text_number:setString(self.selectNum)
end

--分解
function UIBagSellHero:resolve()
    if not self.selectData then
        g_showTipsById(746)
        return 
    end
    local data = g_tab("TAB_Item",self.selectData.configid)
    -- dump(self.selectData)
    if #data.u_Decompose[1] == 0 then
        return 
    end
    local func = function()
        -- g_showFloatText(161)
        local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
        -- dump(self.selectData.data.id)
        reader.itemid = self.selectData.data.id
        reader.count = self.selectNum 
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader)
    end
    self.itemData = g_tab("TAB_Item",self.selectData.configid)
    -- g_openDlgWithName("UISureAgain",nil,{_type = 1}):setData(string.format(g_getStrById(813),data.u_Decompose[1][1], data.u_Decompose[1][2]*self.selectNum ),function ()
    --    if self.itemData.Quality >=4 then
    --         g_openDlgWithName("UISureAgain"):setData(g_getStrById(1359),function ()
    --             func()    
    --         end,nil,1)    
    --     else
    --         func()    
    --    end
    -- end,nil,1)
    print("===========")
    g_openDlgWithName("UITipsResolve",DlgManager._border,{num = self.selectNum,data = self.selectData})


end
function UIBagSellHero:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            -- g_award(reader)
            -- self:close()
            self.data = {}
            for i,v in ipairs(table.clone(ItemCache.itemInfo)) do
                -- print(i, v)
                local data = g_tab("TAB_Item",v.configid)
                -- print('ItemCache.getItemInfo(v.id).heroid, data.ButtonType, v.type')
                -- print(ItemCache.getItemInfo(v.id).heroid, data.ButtonType, v.type)
                if ItemCache.getItemInfo(v.id).heroid ~= 0  then
                else	
                    if data.ButtonType == 3 then
                        local t = {score = v.score, configid = v.configid,Quality = data.Quality,ItemType = data.ItemType, star = data.Star,type = data.ButtonType,count = v.count,data = v}
                        table.insert( self.data,t )
                    end
                end
            end
            for i,v in ipairs(self.data) do
                local heroData = g_tab("TAB_Item",v.configid)
                if v.count>=heroData.u_ComposeID[2] then
                    v.sort = 100
                else
                    v.sort = 0  
                end
                v.Sequence = heroData.Sequence
            end
            table.sort(self.data,function(a,b)
                if a.sort ~= b.sort then
                    return  a.sort < b.sort
                end
                if a.Sequence ~= b.Sequence then
                    return a.Sequence > b.Sequence
                end
            end )
            self.selectItem = nil
            self:drawListView()
        end
    end
end
return UIBagSellHero