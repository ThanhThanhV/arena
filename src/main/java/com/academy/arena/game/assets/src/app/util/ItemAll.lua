local ItemAll = class("ItemAll")

function ItemAll:ctor()
    
end
function ItemAll:getInstance()
    if self.instance == nil then
        self.instance = ItemAll.new()
    end
    return self.instance
end

function ItemAll:icon(data)
    local configid = data.configid
    local linetype = data.linetype
    local reliefer = data.reliefer
    local uiFrom = data.uiFrom
    local netData = data.netData or {}
    local monster = data.monster
    local itemtype = g_tab("TAB_Item",configid)
    local tabdata = data.tabdata or {}
    local _type = 1
    -- dump(itemtype)
    if not  itemtype or monster then
        itemtype = g_tab("TAB_Monster",self.configid)
        if not itemtype then
            itemtype = g_tab("TAB_MonsterEX",self.configid)
        end    
        monster = true
        _type = 2
    end
    if itemtype.ItemType == GameConst.IT_HERO_ITEM then
        itemtype = g_tab("TAB_Hero",itemtype.HeroID)
        _type = 2
    end
    if tabdata and next(tabdata) then
        itemtype = tabdata.localData
        _type = 2
    end
    
    g_itemnodes_reatain = g_itemnodes_reatain or {
        Panel_item      = {ret = {}, num = 10},
        ItemDuelCard    = {ret = {}, num = 10},
        ItemEquip       = {ret = {}, num = 10},
        ItemGoldEquip   = {ret = {}, num = 10},
        ItemHero        = {ret = {}, num = 25},
        ItemShards      = {ret = {}, num = 10},
        ItemShow        = {ret = {}, num = 25},
        Panel_skill     = {ret = {}, num = 10},
        ItemImprint     = {ret = {}, num = 10},
    }
    -- dump(tabdata)
    -- print(_type)
    self.item = nil
    self.ret = nil
    -- dump(itemtype)
    if _type == 2 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData,tabdata = tabdata,linetype = linetype, reliefer = reliefer,monster = monster})
    elseif itemtype.ItemType == 10000 and itemtype.ButtonType == 0 and itemtype.Star ~= 0  then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData,uiFrom = uiFrom})  
    elseif itemtype.ItemType == 12001 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ItemType == 5001 or itemtype.ItemType == 1023 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData,tabdata = tabdata,linetype = linetype, reliefer = reliefer})
    elseif itemtype.ButtonType == 1 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ButtonType == 2 or itemtype.ButtonType == 0 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ButtonType == 3 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ButtonType == 4 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ButtonType == 5 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    elseif itemtype.ButtonType == 6 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData,uiFrom = uiFrom})
    elseif itemtype.ButtonType == 7 then
        self.item, self.ret = self:getItem(_type, itemtype, {configid = configid,netData = netData})
    end
    if self.ret then
    else
        -- if #g_itemnodes_reatain[self.item.__cname].ret < g_itemnodes_reatain[self.item.__cname].num then
        --     self.item:retain()
        --     table.insert(g_itemnodes_reatain[self.item.__cname].ret, self.item)
        -- end
    end
    return self.item
end

function ItemAll:getItem(_type, itemtype, data)
    local _iname
    if _type == 2 then
        _iname = 'ItemHero'
    elseif itemtype.ItemType == 10000 and itemtype.ButtonType == 0 and itemtype.Star ~= 0  then
        _iname = 'ItemGoldEquip'
    elseif itemtype.ItemType == 12001 then
        _iname = 'ItemDuelCard'
    elseif itemtype.ItemType == 5001 or itemtype.ItemType == 1023 then
        _iname = 'ItemHero'
    elseif itemtype.ButtonType == 1 then
        _iname = 'ItemEquip'
    elseif itemtype.ButtonType == 2 or itemtype.ButtonType == 0 or itemtype.ButtonType == 7 then
        _iname = 'ItemShow'
    elseif itemtype.ButtonType == 3 then
        _iname = 'ItemShards'
    elseif itemtype.ButtonType == 4 then
        _iname = 'ItemImprint'
    elseif itemtype.ButtonType == 5 then
        _iname = 'ItemPet'
    elseif itemtype.ButtonType == 6 then
        _iname = 'ItemGoldEquip'
    end
    if _iname then
        for i,v in ipairs(g_itemnodes_reatain[_iname].ret) do
            if v:getReferenceCount() == 1 then
                v:onInitArg(data)
                return v, true
            end
        end
    end
    if _type == 2 then
        return ItemHero:create(data)
    elseif itemtype.ItemType == 10000 and itemtype.ButtonType == 0 and itemtype.Star ~= 0  then
        return ItemGoldEquip:create(data)
    elseif itemtype.ItemType == 12001 then
        return ItemDuelCard:create(data)
    elseif itemtype.ItemType == 5001 or itemtype.ItemType == 1023 then
        return ItemHero:create(data)
    elseif itemtype.ButtonType == 1 then
        return ItemEquip:create(data)
    elseif itemtype.ButtonType == 2 or itemtype.ButtonType == 0 or itemtype.ButtonType == 7 then
        return ItemShow:create(data)
    elseif itemtype.ButtonType == 3 then
        return ItemShards:create(data)
    elseif itemtype.ButtonType == 4 then
        return ItemImprint:create(data)
    elseif itemtype.ButtonType == 5 then
        return ItemPet:create(data)
    elseif itemtype.ButtonType == 6 then
        return ItemGoldEquip:create(data)
    end
end

function ItemAll:setLocked()
    self.item:show()
end

function ItemAll:hidLocked()
    self.item:hide()
end

function ItemAll:getLocked()
    return self.item.Image_line:isVisible()
end

function ItemAll:setSelect(select)
	self.item:setVisible(select)
end

function ItemAll:getSelect()
	return self.item.Image_selected:isVisible()
end

function ItemAll:setGray()
    g_gray(self.item.Image_icon)
end

function ItemAll:hidBack()
    self.item.Image_bg:hide()
end

function ItemAll:resetTextCol()
    self.item.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function ItemAll:hide_Image_lock( ... )
    self.item.Image_lock_0:hide()
end
function ItemAll:show_Image_lock( ... )
    self.item.Image_lock_0:show()
end

function ItemAll:hideUse()
    self.item.Image_use:hide()
end

function ItemAll:showDead()
    self.item.Image_dead:show()
end

function ItemAll:setCount(cur, max)
    self.item.Text_num:setString(g_getBigNumString(cur).."/"..g_getBigNumString(max))
end

function ItemAll:setCountStr(str)
    self.item.Text_num:setString(str)
end

return ItemAll